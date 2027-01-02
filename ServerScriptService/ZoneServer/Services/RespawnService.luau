--!strict
-- Смерть и возрождение: тайник с рюкзаком, точка возрождения, отдых у костра, порталы.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)
local Difficulty = require(Shared.Difficulty)
local Tags = require(Shared.Tags)
local Items = require(Shared.Items)

local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local LootCore = require(ServerStorage.ZoneServer.Core.Loot)
local Night = require(ServerStorage.ZoneServer.Core.Night)
local Keys = require(ServerStorage.ZoneServer.Data.Keys)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Metrics = require(Lib.Metrics)
local Markers = require(Lib.Markers)
local AnomalyService = require(script.Parent.AnomalyService)
local PlayerService = require(script.Parent.PlayerService)
local PassageService = require(script.Parent.PassageService)
local InventoryService = require(script.Parent.InventoryService)
local VitalsService = require(script.Parent.VitalsService)
local LootService = require(script.Parent.LootService)
local QuestService = require(script.Parent.QuestService)
local AIService = require(script.Parent.AIService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local WorldEventService = require(script.Parent.WorldEventService)

type Session = PlayerService.Session

local RespawnService = {}

-- Игрок отдохнул у костра: SaveService обновляет автосохранение.
RespawnService.rested = function(_s: Session) end

-- Место возрождения посреди финала (FinaleService): у костра за полторы тысячи метров начинать его заново незачем.
RespawnService.staged = function(_s: Session): CFrame?
	return nil
end

local D = Config.Death
local FALLBACK = CFrame.new(0, 10, 0)

local function spawnCFrame(inst: Instance): CFrame
	local pos = Markers.position(inst) or Vector3.zero
	local yaw = math.rad(Markers.num(inst, "FacingYaw", 0))
	return CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
end

RespawnService.spawnCFrame = spawnCFrame

local function findSpawn(id: string?): Instance?
	local all = Markers.all(Tags.PlayerSpawn)
	if id then
		for _, inst in all do
			if Markers.str(inst, "SpawnId") == id then
				return inst
			end
		end
	end
	for _, inst in all do
		if Markers.bool(inst, "IsDefault", false) then
			return inst
		end
	end
	return all[1]
end

-- Сохранённая точка, а если рядом с ней враги — ближайшая к ней спокойная: иначе мутанты
-- у дальнего костра убивали игрока сразу при появлении, раз за разом.
function RespawnService.spawnPoint(s: Session): CFrame
	local staged = RespawnService.staged(s)
	if staged then
		return staged
	end
	local saved = findSpawn(s.profile.respawnPoint)
	if saved == nil then
		return FALLBACK
	end
	local origin = Markers.position(saved) or Vector3.zero
	local best: Instance? = nil
	local bestDist = math.huge
	for _, inst in Markers.all(Tags.PlayerSpawn) do
		local p = Markers.position(inst)
		if p then
			local d = (p - origin).Magnitude
			-- в мирной зоне враги первыми не нападают: прохожий над бункером точку не занимает
			if d < bestDist and (EnvironmentService.isCombatDisabled(p) or not AIService.besieged(s, p)) then
				best = inst
				bestDist = d
			end
		end
	end
	return spawnCFrame(best or findSpawn(nil) or saved)
end

local function nearestSpawn(position: Vector3): Instance?
	local best: Instance? = nil
	local bestDist = math.huge
	for _, inst in Markers.all(Tags.PlayerSpawn) do
		local p = Markers.position(inst)
		if p then
			local d = (p - position).Magnitude
			if d < bestDist then
				best = inst
				bestDist = d
			end
		end
	end
	return best
end

-- ============================================================ смерть

local CAUSE_TEXT: { [string]: string } = {
	Bullet = "ранение",
	Claw = "раны от когтей",
	Melee = "удар",
	Fire = "ожоги",
	Electric = "удар током",
	Chemical = "кислота",
	Radiation = "облучение",
	Gravity = "гравитационная аномалия",
	Psi = "пси-воздействие",
	Fall = "падение",
	Starvation = "голод",
	Dehydration = "жажда",
	Bleeding = "кровопотеря",
	Emission = "выброс",
}

local wakeAt: { [Player]: number } = {} -- раньше этого у костра не очнуться

local function onDied(s: Session, cause: string, killer: string?, position: Vector3)
	local inv = s.profile.inventory
	s.profile.deaths += 1

	-- рюкзак (всё неэкипированное, кроме квестовых предметов) остаётся в тайнике
	-- в финале игрок встаёт там же посреди боя, и рюкзак остаётся при нём
	local keeps = RespawnService.staged(s) ~= nil
	local drops: { LootCore.LootDrop } = {}
	if D.DropBackpack and not keeps then
		local toRemove: { string } = {}
		for uid, item in inv.items do
			local def = Items.get(item.id)
			if def and def.category ~= "Quest" and InventoryCore.equippedSlotOf(inv, uid) == nil then
				table.insert(drops, LootCore.whole(item))
				table.insert(toRemove, uid)
			end
		end
		for _, uid in toRemove do
			InventoryCore.remove(inv, uid)
		end
	end
	local lostMoney = if keeps then 0 else math.floor(inv.money * D.MoneyLossRatio)
	inv.money -= lostMoney
	Metrics.money(s.player, -lostMoney, inv.money, "Gameplay", "death")
	local stashPos: Vector3? = nil
	if #drops > 0 or lostMoney > 0 then
		local stash = LootService.createStash(AnomalyService.outside(position), drops, lostMoney, {
			kind = "Death",
			owner = s.player,
			lifetime = D.StashLifetime,
			label = "Ваш рюкзак",
		})
		stashPos = if stash then Markers.position(stash) else nil
	end
	InventoryService.changed(s)

	local info: Types.DeathInfo = {
		cause = cause :: any,
		killer = killer,
		respawnAt = Workspace:GetServerTimeNow() + D.RespawnDelay,
		stashPosition = stashPos,
	}
	Net.send(s.player, "Death", info)
	local text = "Причина смерти: "
		.. (CAUSE_TEXT[cause] or "неизвестна")
		.. (if killer then " (" .. killer .. ")" else "")
	PlayerService.notify(s.player, "Danger", text, D.RespawnDelay)

	-- дальше решает игрок: загрузиться или очнуться у костра. Если он молчит, выбирается костёр
	local life = s.life
	wakeAt[s.player] = os.clock() + D.RespawnDelay
	task.delay(D.ChoiceTime, function()
		if s.dead and s.life == life and s.player.Parent ~= nil and PlayerService.get(s.player) == s then
			RespawnService.respawn(s)
		end
	end)
end

local function wake(player: Player)
	local s = PlayerService.get(player)
	if s and s.loaded and s.dead and os.clock() >= (wakeAt[player] or 0) then
		RespawnService.respawn(s)
	end
end

-- Кладёт вещи в рюкзак и записывает в given, что поместилось.
local function lender(inv: Types.Inventory, given: { string }): (string, number) -> ()
	return function(id, count)
		local def = Items.get(id)
		local ok, _, _, added = InventoryCore.add(inv, id, count, { force = true, partial = true })
		if ok and added > 0 and def then
			table.insert(given, def.name .. " ×" .. added)
		end
	end
end

-- Посреди финала: запас до Config.Finale.Kit (Inventory.fieldKit).
function RespawnService.supply(s: Session)
	local inv = s.profile.inventory
	local given: { string } = {}
	local lend = lender(inv, given)
	local lacks, patched = InventoryCore.fieldKit(inv, Config.Finale.Kit)
	for _, lack in lacks do
		lend(lack.id, lack.count)
	end
	if patched then
		table.insert(given, "снаряжение подлатали")
	end
	if #given > 0 then
		InventoryService.changed(s)
		PlayerService.notify(s.player, "Info", "Бродяги поделились: " .. table.concat(given, ", "))
	end
end

-- Рюкзак остался на месте смерти. С пустым пистолетом за ним не дойти, поэтому
-- в лагере дают немного патронов и бинт — только если своих нет.
local function lendKit(s: Session)
	local inv = s.profile.inventory
	local given: { string } = {}
	local lend = lender(inv, given)
	local patched = InventoryCore.patchGun(inv, D.EmergencyGun)
	local gun = if patched then Items.get(patched) else nil
	if gun then
		InventoryService.changed(s)
		PlayerService.notify(s.player, "Info", "Вам подлатали оружие: " .. gun.name)
	end
	local ammo, lack = InventoryCore.emergencyAmmo(inv)
	if ammo then
		lend(ammo, lack)
	end
	if InventoryCore.countOf(inv, "med_bandage") < D.EmergencyBandages then
		lend("med_bandage", D.EmergencyBandages - InventoryCore.countOf(inv, "med_bandage"))
	end
	if #given > 0 then
		InventoryService.changed(s)
		PlayerService.notify(
			s.player,
			"Info",
			"Вас подобрали и дали на дорогу: " .. table.concat(given, ", ")
		)
	end
end

function RespawnService.respawn(s: Session)
	s.life += 1
	local st = s.profile.stats
	st.health = D.RespawnHealth
	st.food = math.max(st.food, D.RespawnMinFoodWater)
	st.water = math.max(st.water, D.RespawnMinFoodWater)
	st.stamina = Config.Survival.MaxStamina
	st.radiation = 0
	st.bleeding = 0
	s.dead = false
	s.busyUntil = 0
	s.player:SetAttribute("ZoneDead", false)
	PlayerService.spawnCharacter(s, RespawnService.spawnPoint(s))
	Net.send(s.player, "Respawned")
	if RespawnService.staged(s) then
		RespawnService.supply(s)
	else
		lendKit(s)
	end
	PlayerService.markDirty(s, "State")
	PlayerService.markDirty(s, "Inventory")
end

-- ============================================================ костры и порталы

local restCooldown: { [Player]: number } = {}
local beds: { ProximityPrompt } = {} -- подсказки у костров: днём отдых, ночью сон

-- Сохранить точку, ближайшую к костру. true — она у самого костра: у костров рядом с врагами
-- своей точки нет, и надпись не должна обещать возрождение здесь.
local function campSpawn(s: Session, pos: Vector3): boolean
	local spawn = nearestSpawn(pos)
	local spawnId = spawn and Markers.str(spawn, "SpawnId")
	if spawn == nil or spawnId == nil then
		return false
	end
	s.profile.respawnPoint = spawnId
	return ((Markers.position(spawn) or pos) - pos).Magnitude <= D.CampfireSpawnRange
end

-- Почему сейчас не уснуть. nil — можно ложиться.
local function awakeBecause(s: Session, pos: Vector3): string?
	if WorldEventService.emissionPhase() ~= "Calm" then
		return "Идёт выброс, не до сна"
	end
	if s.profile.stats.bleeding > 0 then
		return "Сначала перевяжите рану"
	end
	if AIService.hostilesNear(s, pos, Config.Night.SleepQuiet) > 0 then
		return "Рядом враги, уснуть не получится"
	end
	return nil
end

local function sleep(s: Session, pos: Vector3, hours: number)
	local player = s.player
	local here = campSpawn(s, pos) -- уснуть не вышло, а место всё равно запомнено
	local why = awakeBecause(s, pos)
	if why then
		PlayerService.notify(
			player,
			"Warning",
			why .. (if here then ". Точка возрождения сохранена" else "")
		)
		return
	end
	local dark = Config.Night.SleepBlackout
	s.busyUntil = os.clock() + dark
	Net.send(player, "Sleep", dark, hours)
	task.wait(dark * 0.4)
	if s.dead or PlayerService.alive(player) ~= s then
		return -- не проснулся
	end
	-- мир перематывается, пока экран чёрный
	Lighting.ClockTime = Config.Night.WakeAt
	WorldEventService.skip(hours * Config.Night.SecondsPerHour)
	Night.sleep(s.profile.stats, hours)
	VitalsService.heal(s, 0)
	PlayerService.markDirty(s, "State")
	task.wait(dark * 0.6)
	if PlayerService.alive(player) ~= s then
		return
	end
	RespawnService.rested(s)
	local saved = PlayerService.save(s, false)
	PlayerService.notify(player, "Success", if saved then "Утро. Игра сохранена" else "Утро")
end

local function rest(player: Player, campfire: Instance)
	local s = PlayerService.alive(player)
	if s == nil then
		return
	end
	local now = os.clock()
	local hours = Night.sleepHours(Lighting.ClockTime)
	if hours > 0 then
		if now >= s.busyUntil then
			sleep(s, Markers.position(campfire) or Vector3.zero, hours)
		end
		return
	end
	-- перерыв касается только лечения: место запоминает каждый костёр
	local pos = Markers.position(campfire) or Vector3.zero
	local here = campSpawn(s, pos)
	if now < (restCooldown[player] or 0) then
		PlayerService.notify(
			player,
			"Info",
			if here
				then "Точка возрождения сохранена. Отдохнуть снова можно чуть позже"
				else "Вы уже отдохнули. Попробуйте позже"
		)
		return
	end
	restCooldown[player] = now + 90
	VitalsService.heal(s, 15)
	s.profile.stats.stamina = Config.Survival.MaxStamina
	RespawnService.rested(s)
	PlayerService.notify(
		player,
		"Success",
		if here
			then "Вы отдохнули у костра. Точка возрождения сохранена"
			else "Вы отдохнули у костра. Место опасное: после гибели очнётесь в ближайшем лагере"
	)
end

-- Из-под земли не видно, что наверху выброс: первый раз люк предупреждает, повторно выпускает.
local warnedAt: { [Player]: number } = {}

local function emissionAhead(s: Session, exit: Vector3): boolean
	if WorldEventService.emissionPhase() ~= "Active" or not s.inShelter then
		return false
	end
	if EnvironmentService.isSheltered(exit) then
		return false
	end
	local t = os.clock()
	if t - (warnedAt[s.player] or -math.huge) < Config.Emission.HatchWarning then
		return false
	end
	warnedAt[s.player] = t
	local left = math.max(1, math.ceil(WorldEventService.emissionLeft()))
	PlayerService.notify(
		s.player,
		"Danger",
		("Наверху выброс! Переждите здесь, осталось %d с. Открыть люк ещё раз — выйти под выброс"):format(
			left
		),
		8
	)
	return true
end

local function usePortal(player: Player, portal: Instance)
	local s = PlayerService.alive(player)
	if s == nil then
		return
	end
	-- дверь, которую открывает шаг задания: например, её замок ждёт тока
	local step = Markers.str(portal, "RequiresObjective")
	if step and not QuestService.did(s, step) then
		PlayerService.notify(
			player,
			"Warning",
			Markers.str(portal, "LockedText", "Закрыто") or "Закрыто",
			6
		)
		return
	end
	local keyId = Markers.str(portal, "RequiresKeyId")
	if keyId and not QuestService.hasKey(s, keyId) then
		local def = Items.get(keyId)
		local hint = Keys.hint(keyId)
		PlayerService.notify(
			player,
			"Warning",
			if hint ~= ""
				then "Закрыто. " .. hint
				else "Нужен ключ: " .. (if def then def.name else keyId),
			6
		)
		return
	end
	local targetId = Markers.str(portal, "TargetPortalId")
	for _, other in Markers.all(Tags.Portal) do
		if Markers.str(other, "PortalId") == targetId then
			local p = Markers.position(other)
			if p then
				-- у лестниц и ворот место прибытия задано отдельно: перед ними, лицом от них
				local mark = other:GetAttribute("Arrival")
				local to = if typeof(mark) == "CFrame" then mark else CFrame.new(p + Vector3.new(0, 4, 0))
				if emissionAhead(s, to.Position) then
					return
				end
				local from = if s.root then s.root.Position else to.Position
				PassageService.go(
					s,
					Markers.str(portal, "PortalId"),
					Markers.str(portal, "DisplayName", "") or "",
					from,
					to
				)
			end
			return
		end
	end
	PlayerService.notify(player, "Warning", "Проход завален")
end

-- ============================================================ новая игра

local menuCooldown: { [Player]: number } = {}

local function menuReady(player: Player): boolean
	local now = os.clock()
	if now < (menuCooldown[player] or 0) then
		return false
	end
	menuCooldown[player] = now + Config.Data.ManualCooldown
	return true
end

local function newGame(player: Player, difficulty: any)
	local s = PlayerService.alive(player)
	if s == nil then
		return Net.fail("DEAD", "Недоступно")
	end
	if not menuReady(player) then
		return Net.fail("RATE_LIMITED", "Подождите несколько секунд")
	end
	PlayerService.resetProfile(s, if Difficulty.valid(difficulty) then difficulty else nil)
	restCooldown[player] = nil
	PlayerService.spawnCharacter(s, RespawnService.spawnPoint(s))
	PlayerService.save(s, false)
	return Net.ok(nil, "Новая игра начата")
end

-- Сложность можно сменить и посреди игры: тот, кому не по силам, не должен начинать заново.
local function setDifficulty(player: Player, difficulty: any)
	local s = PlayerService.ready(player)
	if s == nil or not Difficulty.valid(difficulty) then
		return Net.fail("BAD_REQUEST", "Недоступно")
	end
	s.profile.difficulty = difficulty
	player:SetAttribute("ZoneDifficulty", difficulty)
	return Net.ok(nil, "Сложность выбрана")
end

-- Клиент показал или пропустил вступление: меню дальше предлагает «Продолжить».
local function introDone(player: Player)
	local s = PlayerService.ready(player)
	if s then
		local first = not s.profile.introSeen
		if first then
			Metrics.onboarding(player, "IntroDone")
		end
		s.profile.introSeen = true
		player:SetAttribute("ZoneNewGame", false)
		if first then
			RespawnService.rested(s) -- начало игры: вернуться должно быть куда
		end
	end
end

function RespawnService.init()
	Net.onEvent("IntroDone", 1, 2, introDone)
	Net.onEvent("Respawn", 2, 3, wake)
	Net.onInvoke("NewGame", newGame)
	Net.onInvoke("SetDifficulty", setDifficulty)
	VitalsService.Died:Connect(onDied)
	QuestService.camped = function(s: Session)
		if s.root then
			campSpawn(s, s.root.Position)
		end
	end
	PlayerService.Loaded:Connect(function(s)
		PlayerService.spawnCharacter(s, RespawnService.spawnPoint(s))
	end)
	PlayerService.Removing:Connect(function(s)
		restCooldown[s.player] = nil
		wakeAt[s.player] = nil
		warnedAt[s.player] = nil
		menuCooldown[s.player] = nil
	end)

	Markers.each(Tags.Campfire, function(inst)
		local prompt = Markers.prompt(
			inst,
			{ kind = "Rest", action = "Отдохнуть", object = "Костёр", holdDuration = 1.5 }
		)
		if prompt then
			-- у земли подсказка уходила за нижний край экрана, стоило подойти к огню
			local part = prompt.Parent
			if part and part:IsA("BasePart") then
				local flame = Instance.new("Attachment")
				flame.Name = "ZoneFlame"
				flame.Parent = part
				flame.WorldPosition = part.Position + Vector3.new(0, 2.5, 0)
				prompt.Parent = flame
			end
			table.insert(beds, prompt)
			Markers.triggered(prompt, function(player)
				rest(player, inst)
			end)
		end
	end)
	Markers.each(Tags.Portal, function(inst)
		local prompt = Markers.prompt(inst, {
			kind = "Portal",
			action = Markers.str(inst, "InteractionText", "Пройти") or "Пройти",
			object = Markers.str(inst, "DisplayName", "") or "",
			holdDuration = 0.5,
		})
		if prompt then
			Markers.triggered(prompt, function(player)
				usePortal(player, inst)
			end)
		end
	end)
end

function RespawnService.start()
	task.spawn(function()
		while true do
			local action = if Night.is(Lighting.ClockTime) then "Спать до утра" else "Отдохнуть"
			for _, prompt in beds do
				if prompt.ActionText ~= action then
					prompt.ActionText = action
				end
			end
			task.wait(1)
		end
	end)
end

return RespawnService
