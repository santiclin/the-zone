--!strict
-- Слепки игры: ручное сохранение и автосохранение, возврат к ним из меню и с экрана смерти.
-- Слепок хранит всё: рюкзак, задания, отряды и логова Зоны, пустые ящики, место и время суток.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Types = require(Shared.Types)

local Finale = require(ServerStorage.ZoneServer.Core.Finale)
local Profile = require(ServerStorage.ZoneServer.Core.Profile)
local Quests = require(ServerStorage.ZoneServer.Data.Quests)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local LootService = require(script.Parent.LootService)
local AIService = require(script.Parent.AIService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local WorldEventService = require(script.Parent.WorldEventService)
local RespawnService = require(script.Parent.RespawnService)

type Session = PlayerService.Session

local SaveService = {}

local readyAt: { [Player]: number } = {}
local storeAt: { [Player]: number } = {} -- раньше этого в хранилище не пишем
local storing: { [Player]: boolean } = {}
local loading: { [Player]: boolean } = {}

-- Меню узнаёт о слепках из атрибутов игрока.
local function publish(s: Session)
	local saves: { [string]: Types.SaveSlot } = s.profile.saves or {}
	for _, kind in Profile.Slots do
		local slot = saves[kind]
		local name = "ZoneSave_" .. kind -- ZoneSave_manual1At, ZoneSave_autoPlace…
		s.player:SetAttribute(name .. "At", if slot then slot.at else 0)
		s.player:SetAttribute(name .. "Place", if slot then slot.place or "" else "")
	end
end

-- Записать слепок. Стоять можно где угодно: место проверяется при загрузке.
local function take(s: Session, kind: string)
	local root = s.root
	local pos: { number }? = nil
	local place: string? = nil
	if root and s.held == nil then
		local at = root.Position
		pos = { math.floor(at.X * 10) / 10, math.floor(at.Y * 10) / 10, math.floor(at.Z * 10) / 10 }
		local region = EnvironmentService.regionAt(at)
		place = if region then region.name else nil
	end
	local data = PlayerService.capture(s)
	if kind == "finale" then
		data.ending = nil
	end
	local kept: { [string]: Types.SaveSlot } = s.profile.saves or {}
	local saves = table.clone(kept)
	saves[kind] = { at = os.time(), place = place, pos = pos, hour = Lighting.ClockTime, data = data }
	s.profile.saves = saves
	publish(s)
end

-- Автосохранение не должно запирать игрока в бою или под выбросом.
local function calm(s: Session): boolean
	return PlayerService.alive(s.player) == s
		and s.held == nil
		and not loading[s.player]
		and s.profile.introSeen
		and s.profile.stats.health >= Config.Data.AutoHealth
		and not AIService.hunted(s.player)
		and (WorldEventService.emissionPhase() ~= "Active" or s.inShelter)
end

local function auto(s: Session)
	if calm(s) then
		take(s, "auto")
	end
end

-- Быстрый слепок уже в памяти, загрузить его можно сразу. В хранилище он уходит, как только можно.
local function storeLater(s: Session)
	local player = s.player
	if storing[player] then
		return
	end
	storing[player] = true
	task.delay(math.max(0, (storeAt[player] or 0) - os.clock()), function()
		storing[player] = nil
		if player.Parent == nil or not s.loaded then
			return -- при выходе профиль записывает PlayerService
		end
		storeAt[player] = os.clock() + Config.Data.ManualCooldown
		if not PlayerService.save(s, false) then
			PlayerService.notify(
				player,
				"Warning",
				"Быстрое сохранение пока только в памяти: хранилище не ответило"
			)
		end
	end)
end

local function saveGame(player: Player, kind: any)
	if not Net.isString(kind) or kind == "auto" or kind == "finale" or table.find(Profile.Slots, kind) == nil then
		return Net.fail("INVALID_ARGS")
	end
	local s = PlayerService.ready(player)
	if s == nil then
		return Net.fail("NOT_READY", "Загрузка профиля…")
	end
	if PlayerService.alive(player) ~= s or loading[player] then
		return Net.fail("DEAD", "Сейчас сохраниться нельзя")
	end
	local now = os.clock()
	if now < (readyAt[player] or 0) then
		return Net.fail("RATE_LIMITED", "Подождите несколько секунд")
	end
	if kind == "quick" then
		readyAt[player] = now + Config.Data.QuickCooldown
		take(s, kind)
		storeLater(s)
		return Net.ok(nil, "Быстрое сохранение")
	end
	if now < (storeAt[player] or 0) then
		return Net.fail("RATE_LIMITED", "Подождите несколько секунд")
	end
	storeAt[player] = now + Config.Data.ManualCooldown
	take(s, kind)
	if not PlayerService.save(s, false) then
		return Net.fail("SAVE_FAILED", "Сохранить не удалось. Попробуйте позже")
	end
	return Net.ok(nil, "Сохранено")
end

-- Пол под сохранённым местом. nil: пола нет, выйти надо у костра.
local function standing(pos: { number }?): CFrame?
	if pos == nil then
		return nil
	end
	local at = Vector3.new(pos[1], pos[2], pos[3])
	local floor = Markers.below(at, { workspace:FindFirstChild("ZoneNpcs") })
	return if floor and at.Y - floor.Y < 12 then CFrame.new(floor) else nil
end

-- Сценарный слепок: пишется в тот момент, когда его просят, даже посреди боя.
function SaveService.keep(s: Session, kind: string)
	take(s, kind)
	storeLater(s)
end

-- Вернуть игру к слепку. change правит профиль до того, как он станет текущим.
local function restore(s: Session, slot: Types.SaveSlot, change: ((Types.ProfileData) -> ())?): (boolean, any)
	local saves = s.profile.saves
	return (pcall :: any)(function()
		local profile = Profile.open(slot, Quests.get, os.time())
		profile.saves = saves
		if change then
			change(profile)
		end
		LootService.rewind(slot.at)
		AIService.clearBodies(slot.at)
		if slot.hour then
			Lighting.ClockTime = slot.hour
		end
		PlayerService.adopt(s, profile)
		PlayerService.spawnCharacter(s, standing(slot.pos) or RespawnService.spawnPoint(s))
		Net.send(s.player, "Respawned")
	end)
end

-- Сюжет кончился: игра возвращается к слепку, а концовка остаётся записанной.
function SaveService.rewind(s: Session, kind: string, ending: string)
	local saves: { [string]: Types.SaveSlot } = s.profile.saves or {}
	local slot = saves[kind]
	if slot == nil then
		s.profile.ending = ending
		s.profile.quests.active = {}
		PlayerService.adopt(s, s.profile)
		return
	end
	local ok, err = restore(s, slot, function(profile)
		profile.ending = ending
	end)
	if not ok then
		warn("[Zone] ending error: " .. tostring(err))
	end
	storeLater(s)
end

-- История закончена по-настоящему: возвращаться не к чему. Игра идёт дальше с того, что есть у игрока,
-- сам он приходит в себя на своём ночлеге. Переиграть развязку можно только из слепка «Перед финалом».
function SaveService.conclude(s: Session, ending: string)
	take(s, "auto")
	local slot = (s.profile.saves :: { [string]: Types.SaveSlot }).auto
	slot.pos, slot.place = nil, nil
	local ok, err = restore(s, slot, function(profile)
		profile.ending = ending
		Finale.close(profile.quests, ending)
		local st = profile.stats
		st.health, st.stamina = st.maxHealth, Config.Survival.MaxStamina
		st.radiation, st.bleeding = 0, 0
	end)
	if not ok then
		warn("[Zone] ending error: " .. tostring(err))
	end
	SaveService.keep(s, "auto")
end

local function loadGame(player: Player, kind: any)
	local s = PlayerService.ready(player)
	if s == nil then
		return Net.fail("NOT_READY", "Загрузка профиля…")
	end
	if not Net.isString(kind) or table.find(Profile.Slots, kind) == nil then
		return Net.fail("INVALID_ARGS")
	end
	local saves = s.profile.saves
	local slot = if saves then saves[kind] else nil
	if slot == nil then
		return Net.fail("NOT_FOUND", "Такого сохранения нет")
	end
	local now = os.clock()
	if loading[player] or now < (readyAt[player] or 0) then
		return Net.fail("RATE_LIMITED", "Подождите несколько секунд")
	end
	loading[player] = true
	local ok, err = restore(s, slot)
	loading[player] = nil
	readyAt[player] = os.clock() + Config.Data.LoadCooldown
	if not ok then
		warn("[Zone] load slot error: " .. tostring(err))
		return Net.fail("LOAD_FAILED", "Загрузить не удалось")
	end
	storeLater(s)
	return Net.ok(nil, "Загружено")
end

function SaveService.init()
	Net.onInvoke("SaveGame", saveGame)
	Net.onInvoke("LoadGame", loadGame)
	PlayerService.beforeAutosave = auto
	RespawnService.rested = auto
	PlayerService.Loaded:Connect(publish)
	PlayerService.Reset:Connect(publish)
	PlayerService.CharacterSpawned:Connect(function(s)
		-- начало игры и первые минуты после обновления: вернуться должно быть куда
		if s.profile.saves == nil or s.profile.saves.auto == nil then
			task.delay(8, function()
				if s.profile.saves == nil or s.profile.saves.auto == nil then
					auto(s)
				end
			end)
		end
	end)
	PlayerService.Removing:Connect(function(s)
		readyAt[s.player] = nil
		storeAt[s.player] = nil
		storing[s.player] = nil
		loading[s.player] = nil
	end)
end

function SaveService.start() end

return SaveService
