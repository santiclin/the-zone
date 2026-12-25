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
local FactionService = require(script.Parent.FactionService)
local WorldEventService = require(script.Parent.WorldEventService)

local ALifeService = {}

local C = Config.ALife
local rng = Random.new()

local world: ALife.World? = nil
local members: { [string]: { AIService.Npc } } = {}
local squadOf: { [string]: string } = {} -- id NPC -> id отряда
local refillAt: { [string]: number } = {}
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

local function spawnMember(sq: ALife.Squad, list: { AIService.Npc }, archetype: Npcs.Archetype, center: Vector3): boolean
	local offset = Vector3.new(rng:NextNumber(-7, 7), 0, rng:NextNumber(-7, 7))
	local npc = AIService.spawn(archetype, center + offset, {
		faction = sq.def.faction,
		radius = C.SquadRadius,
		fromSky = true,
		onRemoved = function(npc, died)
			squadOf[npc.id] = nil
			local i = table.find(list, npc)
			if i then
				table.remove(list, i)
				if died then
					ALife.lose(sq, 1)
				end
			end
		end,
	})
	if npc == nil then
		return false
	end
	table.insert(list, npc)
	squadOf[npc.id] = sq.def.id
	return true
end

local function goOnline(w: ALife.World, sq: ALife.Squad)
	local archetype = Npcs.get(sq.def.archetype)
	if archetype == nil or onlineCount() + sq.size > C.MaxOnlineNpcs then
		return
	end
	if AIService.count() + sq.size > Config.AI.MaxActiveNpcs then
		return
	end
	local center = squadPosition(w, sq)
	for _, s in PlayerService.all() do
		local root = s.root
		if
			root
			and FactionService.isHostile(s, sq.def.faction)
			and (root.Position - center).Magnitude < C.OfflineRadius
			and (
				os.clock() - s.lastShot < C.FightGrace
				or AIService.hostilesNear(s, root.Position, C.FoesRadius) + sq.size > C.MaxFoes
			)
		then
			return
		end
	end
	local list: { AIService.Npc } = {}
	members[sq.def.id] = list
	for _ = 1, sq.size do
		spawnMember(sq, list, archetype, center)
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

type Status = { distance: number, engaged: boolean, foes: { [string]: boolean } }

-- Состояние online-отряда: расстояние до игрока считается от самих бойцов, а не от точки маршрута.
local function inspect(sq: ALife.Squad): Status
	local status: Status = { distance = math.huge, engaged = false, foes = {} }
	local list: { AIService.Npc } = members[sq.def.id] or {}
	for _, npc in list do
		status.distance = math.min(status.distance, nearestPlayer(npc.root.Position))
		status.engaged = status.engaged or AIService.inCombat(npc)
		local foeSquad = if npc.foe then squadOf[npc.foe.id] else nil
		if foeSquad and foeSquad ~= sq.def.id then
			status.foes[foeSquad] = true
		end
	end
	return status
end

local function updateOnline(w: ALife.World, sq: ALife.Squad, engaged: boolean, distance: number)
	local list = members[sq.def.id]
	sq.engaged = engaged
	-- бой доигрывается настоящими NPC, пока игрок не ушёл совсем далеко
	local limit = if engaged then C.OfflineRadius * 1.5 else C.OfflineRadius
	if list == nil or #list == 0 or distance > limit then
		goOffline(sq)
		return
	end
	-- боец пропал без смерти (провалился): вернуть его, как только игрок не увидит появления
	local archetype = Npcs.get(sq.def.archetype)
	local center = squadPosition(w, sq)
	if #list < sq.size and archetype and os.clock() >= (refillAt[sq.def.id] or 0) then
		if nearestPlayer(center) > C.MinSpawnDistance then
			refillAt[sq.def.id] = os.clock() + 10
			spawnMember(sq, list, archetype, center)
		end
	end
	-- «дом» бойцов едет по маршруту отряда, патруль сам держится рядом
	local home = Markers.ground(center, { workspace:FindFirstChild("ZoneNpcs") })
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
					else "Радиоперехват: %s — бой. Потери несёт отряд «%s», противник: «%s»"
				for _, s in PlayerService.all() do
					if s.loaded then
						PlayerService.notify(s.player, "Radio", text:format(region.name, loser.name, winner.name), 7)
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
	local statuses: { [string]: Status } = {}
	local distances: { [string]: number } = {}
	local links: { [string]: { [string]: boolean } } = {}
	for _, id in w.order do
		if w.squads[id].online then
			local status = inspect(w.squads[id])
			statuses[id] = status
			distances[id] = status.distance
			links[id] = status.foes
		end
	end
	-- тот, кого атакуют, тоже в бою, даже если сам ещё не ответил
	for _, foes in links do
		for other in foes do
			if statuses[other] then
				statuses[other].engaged = true
			end
		end
	end
	local grouped = ALife.groupDistances(distances, links)
	for _, id in w.order do
		local sq = w.squads[id]
		local status = statuses[id]
		if status then
			updateOnline(w, sq, status.engaged, grouped[id])
		elseif sq.size > 0 then
			local distance = nearestPlayer(squadPosition(w, sq))
			if distance < C.OnlineRadius and distance > C.MinSpawnDistance then
				goOnline(w, sq)
			end
		end
	end
	news(events)
end

-- Мир принадлежит одному игроку: тому, кто вошёл первым. Гости его не меняют и к себе не сохраняют.
local owner: PlayerService.Session? = nil
local available: { [string]: boolean } = {}

local function rebuild(s: PlayerService.Session?)
	if world then
		for _, sq in world.squads do
			if sq.online then
				goOffline(sq)
			end
		end
	end
	local w = ALife.new(available, function()
		return rng:NextNumber()
	end)
	leftovers = if s then ALife.restore(w, s.profile.alife) else {}
	world = w
end

local function claim(s: PlayerService.Session)
	if owner and owner.loaded and owner.player.Parent then
		return
	end
	owner = s
	if world then
		rebuild(s)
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
	PlayerService.Loaded:Connect(claim)
	-- игра одиночная: Зона хранится в профиле игрока. Снимок берётся в момент сохранения.
	PlayerService.onBeforeSave(function(s)
		if world and s == owner then
			s.profile.alife = ALife.merge(world, leftovers)
		end
	end)
end

function ALifeService.start()
	if not C.Enabled then
		return
	end
	for _, inst in Markers.all(Tags.RegionVolume) do
		local id = Markers.str(inst, "RegionId")
		if id then
			available[id] = true
		end
	end
	-- владелец мог войти раньше, чем построен граф
	rebuild(owner)
	local count = #(world :: ALife.World).order
	print(("[Zone] симуляция: отрядов %d"):format(count))
	task.spawn(function()
		while true do
			local dt = task.wait(C.OfflineTick)
			local ok, err = (pcall :: any)(tick, world, dt)
			if not ok then
				warn("[Zone] alife error: " .. tostring(err))
			end
		end
	end)
end

return ALifeService
