--!strict
-- Сессии игроков: загрузка/сохранение профиля, персонаж, синхронизация снимков с клиентом.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)
local Difficulty = require(Shared.Difficulty)
local Prefs = require(Shared.Prefs)

local Core = ServerStorage.ZoneServer.Core
local InventoryCore = require(Core.Inventory)
local Profile = require(Core.Profile)
local QuestsData = require(ServerStorage.ZoneServer.Data.Quests)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Signal = require(Lib.Signal)
local DataService = require(script.Parent.DataService)

export type Interaction = {
	kind: "Trader" | "Dialog",
	id: string,
	position: Vector3,
	node: string?, -- где сейчас разговор (Data/Dialogs)
}

export type Session = {
	player: Player,
	profile: Types.ProfileData,
	loaded: boolean,
	dead: boolean,
	character: Model?,
	humanoid: Humanoid?,
	root: BasePart?,
	head: BasePart?,

	sprintRequested: boolean,
	sprinting: boolean,
	crouching: boolean,
	moving: boolean,
	staminaIdle: number,

	-- окружение (заполняет EnvironmentService / AnomalyService)
	inSafeZone: boolean,
	inShelter: boolean,
	safeHeal: number,
	safeRadClear: number,
	envRadiation: number,
	region: string?,

	-- бой
	lastShot: number,
	lastMelee: number,
	reloadToken: number,
	reloading: boolean,
	jammed: { [string]: boolean },
	lastNoise: number,

	busyUntil: number,
	using: { id: string }?, -- лечится, ест или пьёт: вещь спишется в конце
	interaction: Interaction?,
	dirty: { [string]: boolean },
	lastSent: { [string]: number },
	joinedAt: number,
	lastDamageBy: string?,
	-- на арене дерутся выданным снаряжением: свои вещи и самочувствие ждут здесь
	held: { inventory: Types.Inventory, stats: Types.SurvivalStats }?,
	burden: boolean, -- тащит тело: медленно, без бега и прыжков, оружие убрано
	staged: boolean, -- идёт последняя сцена: для мира игрока сейчас нет
	god: boolean, -- чит-код GOD: урон не проходит, силы не кончаются. Живёт до выхода из игры
	leaseToken: string?, -- какой арендой профиля владеет эта сессия
	life: number, -- растёт при смене профиля: отложенное возрождение прежней жизни не сработает
}

local PlayerService = {}

PlayerService.Loaded = Signal.new() :: Signal.Signal<Session>
PlayerService.Reset = Signal.new() :: Signal.Signal<Session> -- профиль сменился: новая игра или загрузка
PlayerService.CharacterSpawned = Signal.new() :: Signal.Signal<Session>
PlayerService.Removing = Signal.new() :: Signal.Signal<Session>

local sessions: { [Player]: Session } = {}

-- Построители снимков: ключ -> (имя события, функция). Другие сервисы регистрируют свои.
type Builder = { event: string, build: (Session) -> any, minInterval: number }
local builders: { [string]: Builder } = {}

function PlayerService.registerSnapshot(key: string, event: string, build: (Session) -> any, minInterval: number?)
	builders[key] = { event = event, build = build, minInterval = minInterval or 0 }
end

function PlayerService.get(player: Player): Session?
	return sessions[player]
end

-- Сессия, готовая к игре (профиль загружен).
function PlayerService.ready(player: Player): Session?
	local s = sessions[player]
	if s and s.loaded then
		return s
	end
	return nil
end

-- Сессия живого игрока с персонажем.
function PlayerService.alive(player: Player): Session?
	local s = sessions[player]
	if s and s.loaded and not s.dead and not s.staged and s.character and s.root and s.humanoid then
		return s
	end
	return nil
end

function PlayerService.all(): { [Player]: Session }
	return sessions
end

function PlayerService.markDirty(session: Session, key: string)
	session.dirty[key] = true
	if key == "Inventory" then
		session.dirty.Quests = true -- цели Collect зависят от инвентаря
		session.dirty.State = true -- вес
	end
end

function PlayerService.notify(player: Player, kind: Types.NotifyKind, text: string, duration: number?)
	local n: Types.Notification = { kind = kind, text = text, duration = duration }
	Net.send(player, "Notify", n)
end

function PlayerService.flush(session: Session, force: boolean?)
	local now = os.clock()
	for key in session.dirty do
		local b = builders[key]
		if b then
			if not force and now - (session.lastSent[key] or 0) < b.minInterval then
				continue
			end
			session.dirty[key] = nil
			session.lastSent[key] = now
			local ok, payload = pcall(b.build, session)
			if ok then
				Net.send(session.player, b.event, payload)
			else
				warn("[Zone] snapshot " .. key .. " failed: " .. tostring(payload))
			end
		else
			session.dirty[key] = nil
		end
	end
end

function PlayerService.buildSnapshot(session: Session, key: string): any
	local b = builders[key]
	return if b then b.build(session) else nil
end

-- ============================================================ встроенные снимки

local function stateSnapshot(s: Session): Types.StateSnapshot
	local st = s.profile.stats
	local inv = s.profile.inventory
	return {
		health = math.floor(st.health * 10 + 0.5) / 10,
		maxHealth = st.maxHealth,
		food = math.floor(st.food * 10) / 10,
		water = math.floor(st.water * 10) / 10,
		stamina = math.floor(st.stamina),
		maxStamina = Config.Survival.MaxStamina,
		radiation = math.floor(st.radiation),
		maxRadiation = Config.Survival.MaxRadiation,
		bleeding = math.floor(st.bleeding * 10) / 10,
		weight = InventoryCore.weight(inv),
		maxWeight = InventoryCore.maxWeight(inv),
		hardWeight = InventoryCore.hardWeight(inv),
		sprinting = s.sprinting,
		crouching = s.crouching,
		dead = s.dead,
		inShelter = s.inShelter,
		reloading = s.reloading,
	}
end

-- ============================================================ персонаж

local function activeWeaponId(s: Session): string
	local item = InventoryCore.activeWeapon(s.profile.inventory)
	return if item then item.id else ""
end

function PlayerService.refreshCharacterAttributes(s: Session)
	local char = s.character
	if char then
		char:SetAttribute("ZoneActiveWeapon", activeWeaponId(s))
		char:SetAttribute("ZoneSprinting", s.sprinting)
		char:SetAttribute("ZoneStance", if s.crouching then "Crouch" else "Stand")
		char:SetAttribute("ZoneInShelter", s.inShelter)
		char:SetAttribute("ZoneInSafeZone", s.inSafeZone)
		char:SetAttribute("ZoneReloading", s.reloading)
		local gun = InventoryCore.activeWeapon(s.profile.inventory)
		char:SetAttribute("ZoneJammed", gun ~= nil and s.jammed[gun.uid] == true)
	end
end

local function setupCharacter(s: Session, char: Model)
	s.character = char
	local humanoid = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	local head = char:WaitForChild("Head", 10)
	if not (humanoid and humanoid:IsA("Humanoid") and root and root:IsA("BasePart")) then
		warn("[Zone] character without humanoid/root for " .. s.player.Name)
		return
	end
	s.humanoid = humanoid
	s.root = root
	s.head = if head and head:IsA("BasePart") then head else root

	-- регенерацию Roblox отключаем: здоровьем управляет сервер
	local function killRegen(child: Instance)
		if child.Name == "Health" and child:IsA("Script") then
			child:Destroy()
		end
	end
	for _, c in char:GetChildren() do
		killRegen(c)
	end
	char.ChildAdded:Connect(killRegen)

	humanoid.MaxHealth = s.profile.stats.maxHealth
	humanoid.Health = math.max(1, s.profile.stats.health)
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = Config.Movement.JumpHeight
	humanoid.WalkSpeed = Config.Movement.WalkSpeed
	humanoid.BreakJointsOnDeath = false
	PlayerService.refreshCharacterAttributes(s)
	PlayerService.CharacterSpawned:Fire(s)
end

function PlayerService.streamAround(player: Player, position: Vector3)
	if Workspace.StreamingEnabled then
		pcall(function()
			player:RequestStreamAroundAsync(position, 10)
		end)
	end
end

-- Закрепить персонажа на мгновение после телепорта, пока клиент догружает окружение.
function PlayerService.freezeBriefly(char: Model)
	local root = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 5)
	if root and root:IsA("BasePart") then
		root.Anchored = true
		task.delay(1.5, function()
			if root.Parent then
				root.Anchored = false
			end
		end)
	end
end

-- Безопасный телепорт персонажа (порталы, отладка).
function PlayerService.teleport(s: Session, cf: CFrame)
	local char = s.character
	if char == nil then
		return
	end
	PlayerService.streamAround(s.player, cf.Position)
	char:PivotTo(cf)
	PlayerService.freezeBriefly(char)
end

-- Загрузить персонажа и поставить в точку cf.
function PlayerService.spawnCharacter(s: Session, cf: CFrame)
	local player = s.player
	if player.Parent == nil then
		return
	end
	-- При StreamingEnabled клиент должен получить землю вокруг точки до появления персонажа,
	-- иначе персонаж (физикой владеет клиент) проваливается сквозь ещё не загруженную карту.
	PlayerService.streamAround(player, cf.Position)
	local conn: RBXScriptConnection? = nil
	conn = player.CharacterAdded:Connect(function(char)
		if conn then
			conn:Disconnect()
		end
		char:PivotTo(cf + Vector3.new(0, 3, 0))
		PlayerService.freezeBriefly(char)
	end)
	-- LoadCharacterAsync — новое API; на старых версиях откатываемся на LoadCharacter
	local ok = pcall(function()
		(player :: any):LoadCharacterAsync()
	end)
	if not ok and player.Parent then
		(player :: any):LoadCharacter()
	end
	-- Roblox сам ставит персонажа на SpawnLocation, иногда уже после CharacterAdded.
	-- Персонаж ещё закреплён (freezeBriefly), поэтому сместить его мог только движок.
	local target = cf + Vector3.new(0, 3, 0)
	local deadline = os.clock() + 1
	repeat
		local char = player.Character
		if char and (char:GetPivot().Position - target.Position).Magnitude > 2 then
			char:PivotTo(target)
		end
		task.wait(0.1)
	until os.clock() > deadline or not player:IsDescendantOf(game)
end

-- ============================================================ загрузка и сохранение

local function snapshotProfile(s: Session): any
	-- в DataStore уходит копия без ссылок на живые структуры
	local profile = s.profile
	if s.held then
		profile = table.clone(profile)
		profile.inventory = s.held.inventory
		profile.stats = s.held.stats
	end
	return Profile.sanitize(profile, QuestsData.get, s.profile.createdAt)
end

-- Вызывается синхронно перед каждым сохранением: сервис дописывает в профиль своё состояние.
local beforeSave: { (Session) -> () } = {}

function PlayerService.onBeforeSave(fn: (Session) -> ())
	table.insert(beforeSave, fn)
end

-- Дописать в профиль состояние остальных сервисов и время в игре.
local function gather(s: Session)
	for _, fn in beforeSave do
		local ok, err = (pcall :: any)(fn, s)
		if not ok then
			warn("[Zone] beforeSave error: " .. tostring(err))
		end
	end
	s.profile.playTime += os.clock() - s.joinedAt
	s.joinedAt = os.clock()
end

-- Полная копия игры без слепков внутри: из неё делается новый слепок.
function PlayerService.capture(s: Session): any
	gather(s)
	local data = snapshotProfile(s)
	data.saves = nil
	data.prefs = nil
	return data
end

-- Перед автосохранением: SaveService обновляет слепок, если игроку сейчас ничего не грозит.
PlayerService.beforeAutosave = nil :: ((Session) -> ())?

function PlayerService.save(s: Session, release: boolean): boolean
	if not s.loaded then
		return false
	end
	gather(s)
	local ok = DataService.save(s.player.UserId, snapshotProfile(s), release)
	if ok then
		s.player:SetAttribute("ZoneSavedAt", Workspace:GetServerTimeNow())
		s.player:SetAttribute("ZonePlayTime", math.floor(s.profile.playTime))
	end
	return ok
end

-- Сменить профиль в той же сессии: новая игра или загрузка слепка. Аренда сохранения остаётся за ней.
function PlayerService.adopt(s: Session, profile: Types.ProfileData)
	profile.prefs = s.profile.prefs
	s.profile = profile
	s.life += 1
	s.held = nil
	s.dead = false
	s.player:SetAttribute("ZoneDead", false)
	s.player:SetAttribute("ZoneNewGame", not profile.introSeen)
	s.player:SetAttribute("ZoneDifficulty", profile.difficulty)
	s.player:SetAttribute("ZoneEnding", profile.ending or "")
	s.player:SetAttribute("ZonePlayTime", math.floor(profile.playTime))
	s.joinedAt = os.clock()
	s.reloadToken += 1
	s.reloading = false
	s.jammed = {}
	s.busyUntil = 0
	s.using = nil
	s.interaction = nil
	s.sprintRequested = false
	s.sprinting = false
	s.crouching = false
	s.lastDamageBy = nil
	for key in builders do
		s.dirty[key] = true
	end
	PlayerService.Reset:Fire(s)
end

function PlayerService.resetProfile(s: Session, difficulty: string?)
	local profile = Profile.new(os.time())
	profile.difficulty = Difficulty.get(difficulty or s.profile.difficulty).id
	local kept = s.profile.saves
	if kept then
		-- записанное вручную переживает новую игру, автосохранение начинается заново
		kept = table.clone(kept);
		(kept :: any).auto = nil
		profile.saves = kept
	end
	PlayerService.adopt(s, profile)
end

local function newSession(player: Player): Session
	return {
		player = player,
		profile = Profile.new(os.time()),
		loaded = false,
		dead = false,
		character = nil,
		humanoid = nil,
		root = nil,
		head = nil,
		sprintRequested = false,
		sprinting = false,
		crouching = false,
		moving = false,
		staminaIdle = 10,
		inSafeZone = false,
		inShelter = false,
		safeHeal = 0,
		safeRadClear = 0,
		envRadiation = 0,
		region = nil,
		lastShot = 0,
		lastMelee = 0,
		reloadToken = 0,
		reloading = false,
		jammed = {},
		lastNoise = 0,
		busyUntil = 0,
		interaction = nil,
		dirty = {},
		lastSent = {},
		joinedAt = os.clock(),
		lastDamageBy = nil,
		held = nil,
		staged = false,
		god = false,
		burden = false,
		leaseToken = nil,
		life = 0,
	}
end

local closing = false -- сервер закрывается: новые профили не захватываем

local function onPlayerAdded(player: Player)
	local s = newSession(player)
	sessions[player] = s
	player:SetAttribute("ZoneLoaded", false)

	local ok, raw = DataService.load(player.UserId, function()
		return closing or player.Parent == nil
	end)
	if closing or player.Parent == nil then
		sessions[player] = nil
		if ok then
			DataService.release(player.UserId)
		end
		return
	end
	if not ok then
		player:Kick(
			if raw == "LOCKED"
				then "Прошлая сессия ещё сохраняется. Зайдите через несколько минут."
				else "Не удалось загрузить сохранение. Попробуйте зайти позже."
		)
		sessions[player] = nil
		return
	end
	if Profile.isNewer(raw) then
		sessions[player] = nil
		DataService.release(player.UserId)
		player:Kick(
			"Сохранение создано более новой версией игры. Зайдите на обновлённый сервер."
		)
		return
	end
	if raw == nil then
		s.profile = Profile.new(os.time())
	else
		s.profile = Profile.sanitize(raw, QuestsData.get, os.time())
	end
	s.leaseToken = DataService.token(player.UserId)
	s.loaded = true
	s.joinedAt = os.clock()
	player:SetAttribute("ZonePlayTime", math.floor(s.profile.playTime))
	player:SetAttribute("ZoneNewGame", not s.profile.introSeen)
	player:SetAttribute("ZoneDifficulty", s.profile.difficulty)
	player:SetAttribute("ZoneLoaded", true)
	player:SetAttribute("ZoneDead", false)
	player.CharacterAdded:Connect(function(char)
		setupCharacter(s, char)
	end)
	for key in builders do
		s.dirty[key] = true
	end
	PlayerService.Loaded:Fire(s)
end

local function onPlayerRemoving(player: Player)
	local s = sessions[player]
	if s == nil then
		return
	end
	PlayerService.Removing:Fire(s)
	if s.loaded then
		PlayerService.save(s, true)
	end
	sessions[player] = nil
end

function PlayerService.fullSync(s: Session): Types.FullSync
	return {
		state = PlayerService.buildSnapshot(s, "State"),
		inventory = PlayerService.buildSnapshot(s, "Inventory"),
		quests = PlayerService.buildSnapshot(s, "Quests"),
		reputation = PlayerService.buildSnapshot(s, "Reputation"),
		worldEvent = PlayerService.buildSnapshot(s, "WorldEvent"),
		war = PlayerService.buildSnapshot(s, "War"),
		ladder = PlayerService.buildSnapshot(s, "Ladder"),
		zone = PlayerService.buildSnapshot(s, "Zone"),
		stashes = PlayerService.buildSnapshot(s, "Stashes"),
		prefs = Prefs.sanitize(s.profile.prefs),
		serverTime = Workspace:GetServerTimeNow(),
		contractVersion = Config.ContractVersion,
	}
end

function PlayerService.init()
	Players.CharacterAutoLoads = false
	DataService.onLeaseLost = function(userId, token)
		local player = Players:GetPlayerByUserId(userId)
		local s = if player then sessions[player] else nil
		if player and s and s.leaseToken == token then
			s.loaded = false -- все обработчики запросов сразу отказывают
			player:SetAttribute("ZoneLoaded", false)
			player:Kick(
				"Ваше сохранение открыто на другом сервере. Зайдите в игру ещё раз."
			)
		end
	end
	PlayerService.registerSnapshot("State", "StateSync", stateSnapshot, 0.1)
	PlayerService.registerSnapshot("Inventory", "InventorySync", function(s: Session)
		return InventoryCore.snapshot(s.profile.inventory)
	end, 0.15)

	Net.onEvent("SavePrefs", 2, 6, function(player: Player, raw: any)
		local s = PlayerService.ready(player)
		if s then
			s.profile.prefs = Prefs.sanitize(raw)
		end
	end)
	Net.onInvoke("RequestFullSync", function(player: Player)
		local s = PlayerService.ready(player)
		if s == nil then
			return Net.fail("NOT_READY", "Загрузка профиля…")
		end
		return Net.ok(PlayerService.fullSync(s))
	end)
end

function PlayerService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end

	-- отправка изменений и периодический StateSync
	local stateTimer = 0
	RunService.Heartbeat:Connect(function(dt)
		stateTimer += dt
		local periodic = stateTimer >= Config.Survival.SyncInterval
		if periodic then
			stateTimer = 0
		end
		for _, s in sessions do
			if s.loaded then
				if periodic then
					s.dirty.State = true
				end
				if next(s.dirty) ~= nil then
					PlayerService.flush(s)
				end
			end
		end
	end)

	-- автосейв
	task.spawn(function()
		while true do
			task.wait(Config.Data.AutosaveInterval)
			for _, s in sessions do
				if s.loaded then
					if PlayerService.beforeAutosave then
						local ok, err = (pcall :: any)(PlayerService.beforeAutosave, s)
						if not ok then
							warn("[Zone] autosave error: " .. tostring(err))
						end
					end
					task.spawn(PlayerService.save, s, false)
				end
			end
		end
	end)

	game:BindToClose(function()
		closing = true
		local pending = 0
		for _, s in sessions do
			if s.loaded then
				pending += 1
				task.spawn(function()
					PlayerService.save(s, true)
					pending -= 1
				end)
			end
		end
		local deadline = os.clock() + 25
		while (pending > 0 or DataService.busy()) and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
end

return PlayerService
