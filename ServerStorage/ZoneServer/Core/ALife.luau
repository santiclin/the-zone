--!strict
-- Чистая фоновая симуляция Зоны (offline-уровень): отряды ходят между регионами, отдыхают по расписанию,
-- прячутся от выброса, воюют и гибнут. Когда игрок рядом, ALifeService переводит отряд в online:
-- бой ведёт AIService, а здесь продолжается только маршрут.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Types = require(ReplicatedStorage.Zone.Shared.Types)
local Factions = require(ReplicatedStorage.Zone.Shared.Factions)
local Config = require(ReplicatedStorage.Zone.Shared.Config)
local Regions = require(ServerStorage.ZoneServer.Data.Regions)
local Squads = require(ServerStorage.ZoneServer.Data.Squads)

type RegionDef = Regions.RegionDef
type SquadDef = Squads.SquadDef

export type SquadState = "Rest" | "Patrol" | "Travel" | "Shelter" | "Dead"

-- Зачем отряд идёт: просто обход, охота, поиск артефактов, торговля, домой или на войну.
export type Goal = "Wander" | "Hunt" | "Search" | "Trade" | "Home" | "War"

export type Squad = {
	def: SquadDef,
	goal: Goal,
	order: string?, -- регион, куда группировка послала отряд (наступление)
	size: number,
	region: string,
	to: string?,
	progress: number, -- 0..1 между region и to
	state: SquadState,
	timer: number,
	online: boolean,
	engaged: boolean, -- online-отряд ведёт бой: маршрут стоит
	supplies: number, -- 0..1, еда и патроны
	finds: number, -- находки на продажу
	lull: number, -- столько секунд после стычки отряд отходит и в новую не ввязывается
}

export type Event = {
	kind: "Arrived" | "Skirmish" | "Wiped" | "Returned" | "Traded" | "Shared",
	squad: string,
	faction: string,
	region: string,
	enemy: string?, -- фракция противника
	finds: number?, -- Traded: сколько находок продано
	partner: string?, -- Shared: отряд, который поделился
	by: string?, -- Skirmish и Wiped: отряд, который победил
}

export type Conditions = {
	hour: number, -- 0..24
	emission: string, -- WorldEventPhase
	surge: boolean?, -- выброс только что кончился: Зона выгоняет новых мутантов
	avoid: { [string]: boolean }?, -- регионы, где сейчас игрок: пришлые у него на глазах не появляются
	wanted: { [string]: boolean }?, -- архетипы, без которых не выполнить задание
	gate: string?, -- фракция, которая держит проход под мостом: враждебные ей отряды ждут на своей стороне
}

export type World = {
	fronts: { [string]: string }, -- регион -> группировка, которая держит в нём точку (Core/War)
	graph: { [string]: RegionDef },
	squads: { [string]: Squad },
	order: { string },
	rng: () -> number,
	markets: { [string]: { string } }, -- регион -> фракции торговцев в нём
}

local ALife = {}

local C = Config.ALife

local function isMutant(sq: Squad): boolean
	return sq.def.faction == "Mutants"
end

function ALife.isNight(hour: number): boolean
	return hour >= C.NightFrom or hour < C.NightTo
end

-- Время отдыха отряда: люди ночью, ночные мутанты днём.
function ALife.isRestTime(sq: Squad, hour: number): boolean
	local night = ALife.isNight(hour)
	if isMutant(sq) then
		return sq.def.nocturnal == true and not night
	end
	return night
end

local function freshSquad(def: SquadDef, rng: () -> number): Squad
	return {
		def = def,
		goal = "Wander",
		order = nil,
		size = def.size,
		region = def.home,
		to = nil,
		progress = 0,
		state = "Patrol",
		timer = C.StayMin + rng() * (C.StayMax - C.StayMin),
		online = false,
		engaged = false,
		supplies = 1,
		finds = 0,
		lull = 0,
	}
end

-- available: какие регионы есть на карте. Отряды без дома на этой карте не создаются.
function ALife.new(available: { [string]: boolean }, rng: () -> number, markets: { [string]: { string } }?): World
	local graph: { [string]: RegionDef } = {}
	for id, r in Regions.all() do
		if available[id] then
			graph[id] = r
		end
	end
	local world: World = { fronts = {}, graph = graph, squads = {}, order = {}, rng = rng, markets = markets or {} }
	for _, def in Squads do
		if graph[def.home] then
			world.squads[def.id] = freshSquad(def, rng)
			table.insert(world.order, def.id)
		end
	end
	table.sort(world.order)
	return world
end

function ALife.canEnter(world: World, sq: Squad, regionId: string): boolean
	local r = world.graph[regionId]
	if r == nil or r.tier > sq.def.maxTier then
		return false
	end
	if r.safe and Factions.relation(sq.def.faction, "Drifters") < 0 then
		return false
	end
	if r.keeper and Factions.relation(sq.def.faction, r.keeper) < 0 then
		return false
	end
	return true
end

-- Куда отряд может пойти из текущего региона.
function ALife.destinations(world: World, sq: Squad): { string }
	local out: { string } = {}
	local here = world.graph[sq.region]
	if here then
		for _, id in here.links do
			if ALife.canEnter(world, sq, id) then
				table.insert(out, id)
			end
		end
	end
	return out
end

-- Есть ли в регионе торговец, который станет говорить с этим отрядом.
function ALife.canTrade(world: World, sq: Squad, regionId: string): boolean
	if isMutant(sq) then
		return false
	end
	local factions: { string } = world.markets[regionId] or {}
	for _, faction in factions do
		if Factions.relation(sq.def.faction, faction) >= 0 then
			return true
		end
	end
	return false
end

-- Точку региона держит враг этого отряда.
function ALife.contests(world: World, sq: Squad, regionId: string): boolean
	local holder = world.fronts[regionId]
	return holder ~= nil
		and not isMutant(sq)
		and not Config.War.Waits[sq.def.faction]
		and Factions.relation(sq.def.faction, holder) < 0
end

-- Хватает ли людей и припасов, чтобы наступать.
function ALife.fit(sq: Squad): boolean
	return not isMutant(sq) and sq.size * 3 >= sq.def.size * 2 and sq.supplies >= C.LowSupplies
end

-- Открыта ли отряду дорога из одного региона в соседний.
local function passable(world: World, sq: Squad, from: string, to: string, gate: string?): boolean
	return ALife.canEnter(world, sq, to)
		and not (
			gate ~= nil
			and Factions.relation(sq.def.faction, gate) < 0
			and Regions.throughGate(world.graph[from], world.graph[to])
		)
end

-- Первый переход кратчайшей дороги к региону to и сколько всего переходов. nil: туда не пройти.
function ALife.route(world: World, sq: Squad, to: string, gate: string?): (string?, number)
	if world.graph[sq.region] == nil or sq.region == to then
		return nil, 0
	end
	local first: { [string]: string } = {}
	local queue: { { id: string, steps: number } } = { { id = sq.region, steps = 0 } }
	local seen: { [string]: boolean } = { [sq.region] = true }
	local head = 1
	while head <= #queue do
		local here = queue[head]
		head += 1
		for _, id in world.graph[here.id].links do
			if seen[id] or world.graph[id] == nil or not passable(world, sq, here.id, id, gate) then
				continue
			end
			seen[id] = true
			first[id] = first[here.id] or id
			if id == to then
				return first[id], here.steps + 1
			end
			table.insert(queue, { id = id, steps = here.steps + 1 })
		end
	end
	return nil, 0
end

local function filter(list: { string }, fits: (string) -> boolean): { string }
	local out: { string } = {}
	for _, id in list do
		if fits(id) then
			table.insert(out, id)
		end
	end
	return out
end

-- В регионе есть звери, на которых отряд может пойти.
local function prey(world: World, regionId: string): boolean
	for _, id in world.order do
		local other = world.squads[id]
		if isMutant(other) and other.size > 0 and other.region == regionId and other.to == nil then
			return true
		end
	end
	return false
end

-- Чем заняться, когда нет ни приказа, ни нужды.
local function errand(world: World, sq: Squad): Goal
	if isMutant(sq) then
		return "Wander"
	end
	local calling, roll = sq.def.calling, world.rng()
	if calling and roll < C.CallingChance then
		return calling :: Goal
	elseif roll < C.CallingChance + (1 - C.CallingChance) / 3 then
		return "Hunt"
	elseif roll < C.CallingChance + (1 - C.CallingChance) * 2 / 3 then
		return "Search"
	end
	return "Wander"
end

-- Куда отряд пойдёт: с пустыми рюкзаками — к торговцу или домой, если они по соседству.
local function choose(world: World, sq: Squad, gate: string?): string?
	local options = filter(ALife.destinations(world, sq), function(id)
		return passable(world, sq, sq.region, id, gate)
	end)
	if sq.order then
		if sq.region == sq.order then
			return nil -- пришли: стоят, пока приказ не снят
		end
		local step = ALife.route(world, sq, sq.order, gate)
		if step then
			sq.goal = "War"
			return step
		end
		sq.order = nil
	end
	sq.goal = "Wander"
	if not isMutant(sq) and sq.supplies < C.LowSupplies then
		local refill: { string } = {}
		for _, id in options do
			if id == sq.def.home or ALife.canTrade(world, sq, id) then
				table.insert(refill, id)
			end
		end
		if #refill > 0 then
			options = refill
			sq.goal = if table.find(refill, sq.def.home) then "Home" else "Trade"
		end
	end
	if #options == 0 then
		return nil
	end
	-- отряд в силе идёт отбивать чужую точку
	if ALife.fit(sq) and world.rng() < Config.War.Bias then
		local targets: { string } = {}
		for _, id in options do
			if ALife.contests(world, sq, id) then
				table.insert(targets, id)
			end
		end
		if #targets > 0 then
			options = targets
			sq.goal = "War"
		end
	end
	if sq.goal ~= "War" then
		local goal: Goal = errand(world, sq)
		sq.goal = goal
		if goal == "Hunt" then
			local lairs = filter(options, function(id)
				return prey(world, id)
			end)
			if #lairs > 0 and ALife.fit(sq) then
				options = lairs
			else
				sq.goal = "Wander"
			end
		elseif goal == "Search" then
			-- артефакты там, где опаснее
			local wild = filter(options, function(id)
				return world.graph[id].tier >= C.SearchTier
			end)
			if #wild > 0 then
				options = wild
			else
				sq.goal = "Wander"
			end
		end
	end
	return options[math.min(#options, 1 + math.floor(world.rng() * #options))]
end

-- Припасы тратятся, на обходе попадаются находки; у торговца и дома запас восполняется.
local function provision(world: World, sq: Squad, dt: number, events: { Event })
	if isMutant(sq) then
		return
	end
	sq.supplies = math.max(0, sq.supplies - dt / C.SupplyTime)
	if sq.to ~= nil or sq.state == "Shelter" or sq.engaged then
		return
	end
	if ALife.canTrade(world, sq, sq.region) then
		if sq.finds > 0 or sq.supplies < C.TradeSupplies then
			table.insert(events, {
				kind = "Traded",
				squad = sq.def.id,
				faction = sq.def.faction,
				region = sq.region,
				finds = sq.finds,
			})
			sq.finds = 0
			sq.supplies = 1
		end
		return
	end
	if sq.region == sq.def.home or world.fronts[sq.region] == sq.def.faction then
		sq.supplies = 1
		if not sq.online and sq.size < sq.def.size and world.rng() < 1 - math.exp(-dt / Config.War.RecruitTime) then
			sq.size += 1
		end
	end
	local pace = if sq.goal == "Search" then C.SearchPace else 1
	if sq.state == "Patrol" and sq.finds < C.MaxFinds and world.rng() < 1 - math.exp(-dt * pace / C.FindTime) then
		sq.finds += 1
	end
end

local function leg(p: { number }, q: { number }): number
	return math.sqrt((p[1] - q[1]) ^ 2 + (p[3] - q[3]) ^ 2)
end

-- Длина пути между соседями: в обход насыпи, а не по прямой.
local function distance(a: RegionDef, b: RegionDef): number
	local path, sum = Regions.path(a, b), 0
	for i = 2, #path do
		sum += leg(path[i - 1], path[i])
	end
	return sum
end

-- Точка отряда на карте (x, y, z); y — приблизительная, землю находит сервис.
function ALife.position(world: World, sq: Squad): (number, number, number)
	local a = world.graph[sq.region]
	local b = if sq.to then world.graph[sq.to] else nil
	if b == nil then
		return a.x, a.y, a.z
	end
	local path = Regions.path(a, b)
	local left = sq.progress * distance(a, b)
	for i = 2, #path do
		local p, q = path[i - 1], path[i]
		local len = leg(p, q)
		if left <= len then
			local t = left / math.max(len, 1e-6)
			return p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t
		end
		left -= len
	end
	return b.x, b.y, b.z
end

local function isDanger(cond: Conditions): boolean
	return cond.emission == "Warning" or cond.emission == "Active"
end

local function stay(world: World, sq: Squad, cond: Conditions)
	if isDanger(cond) and not isMutant(sq) then
		sq.state = "Shelter"
	else
		sq.state = if ALife.isRestTime(sq, cond.hour) then "Rest" else "Patrol"
	end
	sq.timer = C.StayMin + world.rng() * (C.StayMax - C.StayMin)
	if sq.order and sq.region ~= sq.order then
		sq.timer = Config.War.OffensiveHalt -- идут в бой: по дороге не рассиживаются
	end
	sq.to = nil
	sq.progress = 0
end

-- Где появится замена: дома, а если там игрок и звери нужны ему для задания, то в соседнем месте.
local function comeback(world: World, sq: Squad, cond: Conditions, needed: boolean): string?
	local avoid = cond.avoid or {}
	local home = sq.def.home
	if not avoid[home] then
		return home
	end
	local r = world.graph[home]
	if needed and r then
		for _, id in r.links do
			if world.graph[id] and not avoid[id] and ALife.canEnter(world, sq, id) then
				return id
			end
		end
	end
	return nil
end

local function advance(world: World, sq: Squad, dt: number, cond: Conditions, events: { Event })
	if sq.size <= 0 then
		sq.state = "Dead"
		-- тех же бойцов уже не будет: людей сменяет другая группа с окраины, мутантов приводит выброс
		local needed = cond.wanted ~= nil and cond.wanted[sq.def.archetype] == true
		if needed then
			sq.timer = math.min(sq.timer, C.NewcomersWanted)
		end
		if isMutant(sq) and cond.surge then
			sq.timer = 0
		elseif needed or not isMutant(sq) then
			sq.timer = math.max(0, sq.timer - dt)
		end
		local at = if sq.timer <= 0 then comeback(world, sq, cond, needed) else nil
		if at then
			sq.size = sq.def.size
			sq.region = at
			sq.supplies = 1
			sq.finds = 0
			stay(world, sq, cond)
			table.insert(events, { kind = "Returned", squad = sq.def.id, faction = sq.def.faction, region = sq.region })
		end
		return
	end
	if sq.engaged then
		return
	end
	local danger = isDanger(cond)
	if danger and not isMutant(sq) and sq.to == nil then
		sq.state = "Shelter"
		return
	end
	if sq.state == "Shelter" then
		stay(world, sq, cond)
	end

	local target = sq.to
	if target then
		local a, b = world.graph[sq.region], world.graph[target]
		sq.state = "Travel"
		-- перед выбросом отряд в пути торопится к цели
		local speed = C.TravelSpeed * (if danger then 1.5 else 1)
		sq.progress += dt * speed / math.max(1, distance(a, b))
		if sq.progress >= 1 then
			sq.region = target
			stay(world, sq, cond)
			table.insert(events, { kind = "Arrived", squad = sq.def.id, faction = sq.def.faction, region = sq.region })
		end
		return
	end

	local resting = ALife.isRestTime(sq, cond.hour)
	sq.state = if resting then "Rest" else "Patrol"
	sq.timer -= dt
	if sq.timer > 0 or resting then
		return
	end
	if sq.order == sq.region then
		sq.timer = 1 -- ждут, чем кончится наступление
		return
	end
	-- осаду не бросают, пока есть кем воевать
	local goal = if ALife.fit(sq) and ALife.contests(world, sq, sq.region) then nil else choose(world, sq, cond.gate)
	if goal == nil then
		stay(world, sq, cond)
		return
	end
	sq.to = goal
	sq.progress = 0
	sq.state = "Travel"
end

-- Боец остаётся жить на пустом месте. Последний из людей не остаётся: отряду ещё ходить.
function ALife.spare(sq: Squad): number
	return if sq.online
			or sq.to ~= nil
			or sq.engaged
			or sq.state == "Shelter"
		then 0
		elseif isMutant(sq) then sq.size
		else math.max(0, sq.size - 1)
end

-- Снять бойцов с отряда. Возвращает true, если отряд уничтожен.
function ALife.lose(sq: Squad, count: number): boolean
	if sq.size <= 0 then
		return false
	end
	sq.size = math.max(0, sq.size - count)
	if sq.size == 0 then
		sq.state = "Dead"
		sq.timer = C.NewcomersAfter
		sq.to = nil
		sq.progress = 0
		sq.engaged = false
		sq.order = nil
		sq.goal = "Wander"
		return true
	end
	return false
end

function ALife.strength(sq: Squad): number
	return sq.size * (C.Strength[sq.def.archetype] or 1) * (C.HungryStrength + (1 - C.HungryStrength) * sq.supplies)
end

local function meet(world: World, a: Squad, b: Squad): boolean
	if a.region == b.region and a.to == nil and b.to == nil then
		return true
	end
	local ax, _, az = ALife.position(world, a)
	local bx, _, bz = ALife.position(world, b)
	return (ax - bx) ^ 2 + (az - bz) ^ 2 <= C.MeetRadius ^ 2
end

local function skirmishes(world: World, dt: number, events: { Event })
	-- вероятность не зависит от частоты шага симуляции
	local chance = 1 - math.exp(-C.SkirmishPerSecond * dt)
	for i = 1, #world.order do
		local a = world.squads[world.order[i]]
		for j = i + 1, #world.order do
			local b = world.squads[world.order[j]]
			if a.online or b.online or a.size <= 0 or b.size <= 0 then
				continue
			end
			if a.state == "Shelter" or b.state == "Shelter" or a.lull > 0 or b.lull > 0 then
				continue
			end
			if Factions.relation(a.def.faction, b.def.faction) >= 0 or not meet(world, a, b) then
				continue
			end
			if world.rng() >= chance then
				continue
			end
			local pa, pb = ALife.strength(a), ALife.strength(b)
			local loser, winner = a, b
			if world.rng() < pa / (pa + pb) then
				loser, winner = b, a
			end
			-- проигравший отходит, а последний из людей часто успевает уйти живым
			loser.lull = C.Breather
			if loser.size == 1 and not isMutant(loser) and world.rng() < C.EscapeChance then
				continue
			end
			local wiped = ALife.lose(loser, 1)
			table.insert(events, {
				kind = if wiped then "Wiped" else "Skirmish",
				squad = loser.def.id,
				faction = loser.def.faction,
				region = loser.region,
				enemy = winner.def.faction,
				by = winner.def.id,
			})
		end
	end
end

-- Встретились свои: у кого припасов больше, делится.
local function share(world: World, events: { Event })
	for i = 1, #world.order do
		local a = world.squads[world.order[i]]
		for j = i + 1, #world.order do
			local b = world.squads[world.order[j]]
			if a.size <= 0 or b.size <= 0 or isMutant(a) or isMutant(b) or a.engaged or b.engaged then
				continue
			end
			if
				math.abs(a.supplies - b.supplies) < C.ShareGap
				or Factions.relation(a.def.faction, b.def.faction) < 0
				or not meet(world, a, b)
			then
				continue
			end
			local poor, rich = a, b
			if a.supplies > b.supplies then
				poor, rich = b, a
			end
			local half = (a.supplies + b.supplies) / 2
			a.supplies, b.supplies = half, half
			table.insert(events, {
				kind = "Shared",
				squad = poor.def.id,
				faction = poor.def.faction,
				region = poor.region,
				partner = rich.def.id,
			})
		end
	end
end

function ALife.step(world: World, dt: number, cond: Conditions): { Event }
	local events: { Event } = {}
	for _, id in world.order do
		local sq = world.squads[id]
		sq.lull = math.max(0, sq.lull - dt)
		advance(world, sq, dt, cond, events)
		if sq.size > 0 then
			provision(world, sq, dt, events)
		end
	end
	share(world, events)
	skirmishes(world, dt, events)
	return events
end

-- Отряды, связанные боем, уходят в фон вместе: каждому достаётся наименьшее расстояние по группе.
function ALife.groupDistances(
	distances: { [string]: number },
	links: { [string]: { [string]: boolean } }
): { [string]: number }
	local out = table.clone(distances)
	local changed = true
	while changed do
		changed = false
		for a, others in links do
			for b in others do
				local da, db = out[a], out[b]
				if da and db and da ~= db then
					local least = math.min(da, db)
					out[a], out[b] = least, least
					changed = true
				end
			end
		end
	end
	return out
end

-- ============================================================ сохранение

export type SavedSquad = Types.SavedSquad
export type Saved = { [string]: SavedSquad }

function ALife.save(world: World): Saved
	local out: Saved = {}
	for id, sq in world.squads do
		out[id] = {
			size = sq.size,
			region = sq.region,
			to = sq.to,
			progress = sq.progress,
			timer = sq.timer,
			supplies = sq.supplies,
			finds = sq.finds,
			goal = sq.goal,
		}
	end
	return out
end

local function num(v: any, min: number, max: number, default: number): number
	if type(v) ~= "number" or v ~= v then
		return default
	end
	return math.clamp(v, min, max)
end

local GOALS: { [string]: boolean } =
	{ Wander = true, Hunt = true, Search = true, Trade = true, Home = true, War = true }

-- Очистка сырых данных из DataStore без привязки к карте.
function ALife.sanitize(raw: any): Saved?
	if type(raw) ~= "table" then
		return nil
	end
	local out: Saved = {}
	for _, def in Squads do
		local r = raw[def.id]
		if type(r) == "table" and type(r.region) == "string" and Regions.get(r.region) then
			out[def.id] = {
				size = math.floor(num(r.size, 0, def.size, def.size)),
				region = r.region,
				to = if type(r.to) == "string" and Regions.get(r.to) then r.to else nil,
				progress = num(r.progress, 0, 1, 0),
				timer = num(r.timer, 0, math.max(C.NewcomersAfter, C.StayMax), 0),
				supplies = num(r.supplies, 0, 1, 1),
				finds = math.floor(num(r.finds, 0, C.MaxFinds, 0)),
				goal = if type(r.goal) == "string" and GOALS[r.goal] then r.goal else nil,
			}
		end
	end
	return out
end

-- Применить сохранение. Записи, которым нет места на этой карте, возвращаются вызывающему:
-- их надо сохранить обратно без изменений (ALife.merge), а сам отряд из мира убирается.
function ALife.restore(world: World, saved: Saved?): Saved
	local leftover: Saved = {}
	if saved == nil then
		return leftover
	end
	for id, r in saved do
		local sq = world.squads[id]
		local lostRoute = r.to ~= nil and world.graph[r.to] == nil
		if sq == nil or lostRoute or not ALife.canEnter(world, sq, r.region) then
			leftover[id] = r
			world.squads[id] = nil
			local i = table.find(world.order, id)
			if i then
				table.remove(world.order, i)
			end
			continue
		end
		sq.size = r.size
		sq.region = r.region
		sq.timer = r.timer
		sq.supplies = r.supplies or 1
		sq.finds = r.finds or 0
		sq.goal = (r.goal or "Wander") :: Goal
		sq.order = nil
		sq.to = nil
		sq.progress = 0
		sq.engaged = false
		sq.state = if r.size <= 0 then "Dead" else "Patrol"
		if r.size > 0 and r.to and table.find(ALife.destinations(world, sq), r.to) then
			sq.to = r.to
			sq.progress = r.progress
			sq.state = "Travel"
		end
	end
	return leftover
end

-- Снимок мира вместе с записями, которые эта карта не смогла разместить.
function ALife.merge(world: World, leftover: Saved): Saved
	local out = ALife.save(world)
	for id, r in leftover do
		if out[id] == nil then
			out[id] = r
		end
	end
	return out
end

return ALife
