--!strict
-- Выбросы и ночная охота. Остальные события ведёт EventService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)

local Night = require(ServerStorage.ZoneServer.Core.Night)
local Rating = require(ServerStorage.ZoneServer.Core.Rating)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local WorldBridge = require(Lib.WorldBridge)
local PlayerService = require(script.Parent.PlayerService)
local VitalsService = require(script.Parent.VitalsService)
local AnomalyService = require(script.Parent.AnomalyService)
local AIService = require(script.Parent.AIService)
local QuestService = require(script.Parent.QuestService)
local RatingService = require(script.Parent.RatingService)

type Session = PlayerService.Session

local WorldEventService = {}

local E = Config.Emission
local N = Config.Night
local rng = Random.new()

local emission: Types.WorldEventSnapshot = {
	kind = "Emission",
	phase = "Calm",
	startedAt = 0,
	endsAt = 0,
}
local forceEmission = false
local survivors: { [Player]: boolean } = {}
-- Погибшие во время этого выброса: у костра укрыться негде, и выброс убивал их снова
-- при каждом появлении, вместе с остатками вещей. Второй раз он их не трогает.
local spared: { [Player]: boolean } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function setPhase(phase: Types.WorldEventPhase, duration: number, message: string?)
	emission = {
		kind = "Emission",
		phase = phase,
		startedAt = now(),
		endsAt = now() + duration,
		message = message,
	}
	local zone = ReplicatedStorage.Zone
	zone:SetAttribute("EmissionPhase", phase)
	AIService.setEmission(phase == "Warning" or phase == "Active", phase == "Active")
	zone:SetAttribute("EmissionEndsAt", emission.endsAt)
	Net.sendAll("WorldEvent", emission)
end

function WorldEventService.emissionPhase(): Types.WorldEventPhase
	return emission.phase
end

-- Секунд до конца текущей фазы.
function WorldEventService.emissionLeft(): number
	return math.max(0, emission.endsAt - now())
end

-- Запустить выброс сейчас (отладка).
function WorldEventService.triggerEmission()
	forceEmission = true
end

local calmUntil = 0 -- os.clock, когда начнётся следующий выброс

-- Пока идёт сюжетная сцена, выброс не начинается: до него всегда не меньше минуты.
WorldEventService.quiet = nil :: (() -> boolean)?

local function waitOrForce(seconds: number)
	calmUntil = os.clock() + seconds
	while os.clock() < calmUntil and not forceEmission do
		task.wait(1)
		local quiet = WorldEventService.quiet
		if quiet and calmUntil - os.clock() < 60 and quiet() then
			calmUntil = os.clock() + 120
			emission.endsAt = now() + 120
			ReplicatedStorage.Zone:SetAttribute("EmissionEndsAt", emission.endsAt)
			Net.sendAll("WorldEvent", emission)
		end
	end
end

-- Игрок проспал seconds: выброс стал ближе, но не настигает его спящим.
function WorldEventService.skip(seconds: number)
	if emission.phase ~= "Calm" then
		return
	end
	local left = calmUntil - os.clock()
	local rest = math.max(math.min(left, Config.Night.MinEmissionLeft), left - seconds)
	calmUntil = os.clock() + rest
	emission.endsAt = now() + rest
	ReplicatedStorage.Zone:SetAttribute("EmissionEndsAt", emission.endsAt)
	Net.sendAll("WorldEvent", emission)
end

local function damageUnsheltered()
	for _, s in PlayerService.all() do
		if s.loaded and s.dead then
			survivors[s.player] = nil
			spared[s.player] = true
		elseif s.loaded and s.root then
			if s.inShelter or spared[s.player] then
				continue
			end
			survivors[s.player] = nil
			VitalsService.damage(s.player, E.DamagePerSecond, "Emission", {
				source = "Выброс",
				bleed = 0,
			})
		end
	end
end

local function runEmission()
	setPhase("Warning", E.WarningDuration, "Приближается выброс! Найдите укрытие")
	WorldBridge.triggerBlowout(E.WarningDuration, E.ActiveDuration)
	for _, s in PlayerService.all() do
		if s.loaded then
			PlayerService.notify(
				s.player,
				"Danger",
				"Приближается выброс! Срочно найдите укрытие",
				8
			)
		end
	end
	task.wait(E.WarningDuration)

	survivors = {}
	spared = {}
	for _, s in PlayerService.all() do
		if s.loaded and not s.dead then
			survivors[s.player] = true
		end
	end
	setPhase("Active", E.ActiveDuration, "Выброс!")
	local deadline = os.clock() + E.ActiveDuration
	while os.clock() < deadline do
		damageUnsheltered()
		AIService.scorch(1)
		task.wait(1)
	end

	setPhase("Aftermath", E.AftermathDuration, "Выброс закончился")
	for player in survivors do
		local s = PlayerService.alive(player)
		if s then
			QuestService.recordEvent(s, "EmissionSurvived")
			RatingService.add(s, Rating.Emission)
			PlayerService.notify(
				player,
				"Success",
				"Вы пережили выброс. Аномалии сместились и породили новые артефакты",
				6
			)
		end
	end
	survivors = {}
	spared = {}
	AnomalyService.shift()
	AnomalyService.respawnArtifacts(E.ArtifactRespawnMultiplier)
	task.wait(E.AftermathDuration)
end

-- ============================================================ ночная охота

local PACK: { [string]: boolean } = { mut_howler = true, mut_gnawer = true }

-- Кого сейчас можно выследить: игрок под открытым небом и уже не новичок.
local function trackable(s: Session): boolean
	return s.loaded
		and not s.dead
		and s.root ~= nil
		and (s.root :: BasePart).Position.Y > -30
		and s.profile.quests.completed[N.HuntAfterQuest] ~= nil
		and not s.inShelter
		and not s.inSafeZone
end

local outside: { [Player]: number } = {} -- сколько секунд игрок бродит в темноте

-- Псы и грызуны из окрестных логовищ выходят на след игрока. Возвращает, сколько их пришло.
function WorldEventService.nightHunt(s: Session): number
	local root = s.root
	if root == nil then
		return 0
	end
	local n = #AIService.hunt(PACK, root.Position, N.HuntNear, N.HuntFar, N.HuntPack, N.HuntLifetime)
	if n > 0 then
		PlayerService.notify(s.player, "Danger", "Вой в темноте. Стая взяла ваш след", 6)
	end
	return n
end

local function prowl(dt: number)
	if not Night.is(Lighting.ClockTime) or emission.phase ~= "Calm" then
		table.clear(outside)
		return
	end
	for _, s in PlayerService.all() do
		if not trackable(s) then
			continue -- под крышей и в лагере след остывает не сразу, но время не идёт
		end
		local t = (outside[s.player] or (N.HuntEvery - N.HuntFirst)) + dt
		if t >= N.HuntEvery and AIService.hunted(s.player) then
			t = N.HuntEvery - 20 -- посреди чужой погони стая не выходит
		elseif t >= N.HuntEvery then
			t = if WorldEventService.nightHunt(s) > 0 then 0 else N.HuntEvery - 20
		end
		outside[s.player] = t
	end
end

function WorldEventService.init()
	PlayerService.registerSnapshot("WorldEvent", "WorldEvent", function()
		return emission
	end, 1)
	ReplicatedStorage.Zone:SetAttribute("EmissionPhase", "Calm")
	ReplicatedStorage.Zone:SetAttribute("EmissionEndsAt", 0)
end

function WorldEventService.start()
	if E.Enabled then
		task.spawn(function()
			local first = Workspace:GetAttribute("ZoneEmissionFirstDelay")
			local delay = if type(first) == "number" then first else E.FirstDelay
			setPhase("Calm", delay)
			waitOrForce(delay)
			while true do
				forceEmission = false
				local ok, err = (pcall :: any)(runEmission)
				if not ok then
					warn("[Zone] emission error: " .. tostring(err))
				end
				local interval = rng:NextNumber(E.IntervalMin, E.IntervalMax)
				setPhase("Calm", interval)
				waitOrForce(interval)
			end
		end)
	end
	if Config.Events.Enabled then
		task.spawn(function()
			while true do
				task.wait(5)
				local ok, err = (pcall :: any)(prowl, 5)
				if not ok then
					warn("[Zone] night hunt error: " .. tostring(err))
				end
			end
		end)
	end
end

return WorldEventService
