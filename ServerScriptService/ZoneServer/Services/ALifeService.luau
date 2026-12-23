--!strict
-- Двухуровневая симуляция Зоны. Offline: записи отрядов в Core/ALife. Online: рядом с игроком
-- отряд получает настоящих NPC, а потери в бою возвращаются в запись.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Factions = require(Shared.Factions)
local Tags = require(Shared.Tags)

local ALife = require(ServerStorage.ZoneServer.Core.ALife)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local AIService = require(script.Parent.AIService)
local WorldEventService = require(script.Parent.WorldEventService)

local ALifeService = {}

local C = Config.ALife
local rng = Random.new()

local world: ALife.World? = nil
local members: { [string]: { AIService.Npc } } = {}
local leftovers: ALife.Saved = {} -- отряды из сохранения, для которых на карте нет места
local lastNews = 0

local function nearestPlayer(position: Vector3): number
	local best = math.huge
	for _, s in PlayerService.all() do
		if s.loaded and s.root then
			best = math.min(best, (s.root.Position - position).Magnitude)
		end
	end
	return best
end

local function squadPosition(w: ALife.World, sq: ALife.Squad): Vector3
	local x, y, z = ALife.position(w, sq)
	return Vector3.new(x, y, z)
end

local function onlineCount(): number
	local n = 0
	for _, list in members do
		n += #list
	end
	return n
end

local function goOnline(w: ALife.World, sq: ALife.Squad)
	local archetype = Npcs.get(sq.def.archetype)
	if archetype == nil or onlineCount() + sq.size > C.MaxOnlineNpcs then
		return
	end
	if AIService.count() + sq.size > Config.AI.MaxActiveNpcs then
		return
	end
	local list: { AIService.Npc } = {}
	members[sq.def.id] = list
	local center = squadPosition(w, sq)
	for _ = 1, sq.size do
		local offset = Vector3.new(rng:NextNumber(-7, 7), 0, rng:NextNumber(-7, 7))
		local npc = AIService.spawn(archetype, center + offset, {
			faction = sq.def.faction,
			radius = C.SquadRadius,
			fromSky = true,
			onRemoved = function(npc, died)
				local i = table.find(list, npc)
				if i then
					table.remove(list, i)
					if died then
						ALife.lose(sq, 1)
					end
				end
			end,
		})
		if npc then
			table.insert(list, npc)
		end
	end
	-- отряд появляется целиком или остаётся в фоне без потерь
	if #list < sq.size then
		members[sq.def.id] = nil
		for _, npc in table.clone(list) do
			AIService.despawn(npc)
		end
		return
	end
	sq.online = true
end

local function goOffline(sq: ALife.Squad)
	local list = members[sq.def.id]
	members[sq.def.id] = nil
	sq.online = false
	sq.engaged = false
	if list then
		for _, npc in table.clone(list) do
			AIService.despawn(npc)
		end
	end
end

local function updateOnline(w: ALife.World, sq: ALife.Squad)
	local list = members[sq.def.id]
	-- бойцы могли уйти за целью далеко от точки маршрута: считаем от них самих
	local distance = math.huge
	if list then
		for _, npc in list do
			distance = math.min(distance, nearestPlayer(npc.root.Position))
		end
	end
	local engaged = false
	if list then
		for _, npc in list do
			engaged = engaged or AIService.inCombat(npc)
		end
	end
	sq.engaged = engaged
	-- бой доигрывается настоящими NPC, пока игрок не ушёл совсем далеко
	local limit = if engaged then C.OfflineRadius * 1.5 else C.OfflineRadius
	-- боец пропал без смерти (провалился): собрать отряд заново, но не на глазах у игрока
	local incomplete = list ~= nil and #list ~= sq.size and not engaged and distance > C.MinSpawnDistance
	if list == nil or #list == 0 or distance > limit or incomplete then
		goOffline(sq)
		return
	end
	-- «дом» бойцов едет по маршруту отряда, патруль сам держится рядом
	local home = Markers.ground(squadPosition(w, sq), { workspace:FindFirstChild("ZoneNpcs") })
	for _, npc in list do
		npc.home = home
	end
end

local function news(events: { ALife.Event })
	if os.clock() - lastNews < C.NewsInterval then
		return
	end
	for _, e in events do
		if e.enemy and (e.kind == "Wiped" or e.kind == "Skirmish") then
			local w = world :: ALife.World
			local loser, winner = Factions.get(e.faction), Factions.get(e.enemy)
			local region = w.graph[e.region]
			if loser and winner and region then
				lastNews = os.clock()
				local text = if e.kind == "Wiped"
					then "Радиоперехват: %s — отряд «%s» уничтожен, противник: «%s»"
					else "Радиоперехват: %s — бой, у «%s» потери, противник: «%s»"
				for _, s in PlayerService.all() do
					if s.loaded then
						PlayerService.notify(s.player, "Info", text:format(region.name, loser.name, winner.name), 7)
					end
				end
				return
			end
		end
	end
end

local function tick(w: ALife.World, dt: number)
	local events = ALife.step(w, dt, {
		hour = Lighting.ClockTime,
		emission = WorldEventService.emissionPhase(),
	})
	for _, id in w.order do
		local sq = w.squads[id]
		if sq.online then
			updateOnline(w, sq)
		elseif sq.size > 0 then
			local distance = nearestPlayer(squadPosition(w, sq))
			if distance < C.OnlineRadius and distance > C.MinSpawnDistance then
				goOnline(w, sq)
			end
		end
	end
	news(events)
end

local function restore(s: PlayerService.Session)
	local w = world
	if w then
		leftovers = ALife.restore(w, s.profile.alife)
	end
end

-- Сводка для отладки (/alife).
function ALifeService.describe(): string
	local w = world
	if w == nil then
		return "симуляция выключена"
	end
	local lines: { string } = {}
	for _, id in w.order do
		local sq = w.squads[id]
		local route = if sq.to then ("%s→%s %d%%"):format(sq.region, sq.to, sq.progress * 100) else sq.region
		table.insert(lines, ("%s x%d %s %s%s"):format(id, sq.size, sq.state, route, if sq.online then " [online]" else ""))
	end
	return table.concat(lines, "\n")
end

function ALifeService.init()
	PlayerService.Loaded:Connect(restore)
	-- игра одиночная: Зона хранится в профиле игрока. Снимок берётся в момент сохранения.
	PlayerService.onBeforeSave(function(s)
		if world then
			s.profile.alife = ALife.merge(world, leftovers)
		end
	end)
end

function ALifeService.start()
	if not C.Enabled then
		return
	end
	local available: { [string]: boolean } = {}
	for _, inst in Markers.all(Tags.RegionVolume) do
		local id = Markers.str(inst, "RegionId")
		if id then
			available[id] = true
		end
	end
	local w = ALife.new(available, function()
		return rng:NextNumber()
	end)
	world = w
	-- профиль мог загрузиться раньше, чем построен граф
	for _, s in PlayerService.all() do
		if s.loaded then
			restore(s)
		end
	end
	print(("[Zone] симуляция: отрядов %d"):format(#w.order))
	task.spawn(function()
		while true do
			local dt = task.wait(C.OfflineTick)
			local ok, err = (pcall :: any)(tick, w, dt)
			if not ok then
				warn("[Zone] alife error: " .. tostring(err))
			end
		end
	end)
end

return ALifeService
