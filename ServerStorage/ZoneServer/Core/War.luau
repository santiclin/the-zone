--!strict
-- Чистая логика войны за точки: осада гарнизона отрядами, захват опустевшей точки отрядом или игроком.
-- Настоящие бойцы гарнизона живут в AIService: сервис перед шагом сообщает их число, а после — забирает потери.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Zone.Shared.Config)
local Factions = require(ReplicatedStorage.Zone.Shared.Factions)
local ALife = require(script.Parent.ALife)
local Points = require(ServerStorage.ZoneServer.Data.Points)

type Squad = ALife.Squad

export type Point = {
	def: Points.PointDef,
	owner: string,
	guard: number, -- живых бойцов гарнизона
	live: boolean, -- гарнизон сейчас из настоящих NPC: бой за него ведут они, а не жребий
	taker: string?, -- кто занимает опустевшую точку
	progress: number, -- 0..1
}

export type Event = {
	kind: "GuardLost" | "SquadLost" | "Wiped" | "Taking" | "Captured",
	point: string,
	faction: string, -- GuardLost — чей боец погиб; Taking и Captured — кто занимает; SquadLost и Wiped — чей отряд
	from: string, -- прежний хозяин точки
	byPlayer: boolean?,
}

export type Saved = { [string]: string } -- точка -> хозяин

local War = {}

local C = Config.War

function War.new(available: { [string]: boolean }, saved: Saved?): { Point }
	local out: { Point } = {}
	for _, def in Points.all() do
		if available[def.region] then
			table.insert(out, {
				def = def,
				owner = if saved and saved[def.id] then saved[def.id] else def.owner,
				guard = 0,
				live = false,
				taker = nil,
				progress = 0,
			})
		end
	end
	return out
end

function War.hostile(a: string, b: string): boolean
	return Factions.relation(a, b) < 0
end

-- Регион -> кто держит в нём точку. По этой карте отряды выбирают, куда наступать.
function War.fronts(points: { Point }): { [string]: string }
	local out: { [string]: string } = {}
	for _, p in points do
		out[p.def.region] = p.owner
	end
	return out
end

-- Отряд стоит в регионе точки и готов драться за неё.
local function present(sq: Squad, p: Point): boolean
	return sq.region == p.def.region
		and sq.to == nil
		and sq.size > 0
		and sq.state ~= "Shelter"
		and Points.troop(sq.def.faction) ~= nil
end

local function siege(world: ALife.World, p: Point, sq: Squad, dt: number, events: { Event })
	if world.rng() >= 1 - math.exp(-C.SiegePerSecond * dt) then
		return
	end
	local troop = Points.troop(p.owner)
	local each = Config.ALife.Strength[troop or ""] or 1
	local theirs, ours = p.guard * each * C.GuardBonus, ALife.strength(sq)
	if world.rng() < ours / (ours + theirs) then
		p.guard -= 1
		table.insert(events, { kind = "GuardLost", point = p.def.id, faction = p.owner, from = p.owner })
	else
		local wiped = ALife.lose(sq, 1)
		table.insert(events, {
			kind = if wiped then "Wiped" else "SquadLost",
			point = p.def.id,
			faction = sq.def.faction,
			from = p.owner,
		})
	end
end

-- players — за какую группировку стоит игрок на точке (id точки -> фракция).
function War.step(points: { Point }, world: ALife.World, dt: number, players: { [string]: string }): { Event }
	local events: { Event } = {}
	for _, p in points do
		local defended = false
		local rivals: { Squad } = {}
		for _, id in world.order do
			local sq = world.squads[id]
			if present(sq, p) then
				if War.hostile(sq.def.faction, p.owner) then
					table.insert(rivals, sq)
				elseif Factions.relation(sq.def.faction, p.owner) > 0 then
					defended = true
				end
			end
		end
		-- пока рядом свой отряд, до гарнизона не добраться: отряды дерутся между собой
		if p.guard > 0 or defended then
			p.taker = nil
			p.progress = 0
			if not defended and not p.live then
				for _, sq in rivals do
					if
						p.guard > 0
						and sq.size > 0
						and not sq.online
						and sq.state ~= "Rest"
						and not C.Waits[sq.def.faction]
						and (sq.order ~= nil or ALife.fit(sq)) -- поредевший отряд сам на пост не лезет
					then
						siege(world, p, sq, dt, events)
					end
				end
			end
			continue
		end
		-- игрок на точке важнее отрядов: он её и зачистил
		local taker: string? = players[p.def.id]
		local byPlayer = true
		if taker == nil or not War.hostile(taker, p.owner) then
			taker, byPlayer = if rivals[1] then rivals[1].def.faction else nil, false
		end
		if taker == nil then
			p.taker = nil
			p.progress = 0
			continue
		end
		if p.taker ~= taker then
			p.taker = taker
			p.progress = 0
			table.insert(
				events,
				{ kind = "Taking", point = p.def.id, faction = taker :: string, from = p.owner, byPlayer = byPlayer }
			)
		end
		p.progress += dt / (if byPlayer then C.PlayerHold else C.SquadHold)
		if p.progress >= 1 then
			local from = p.owner
			p.owner = taker :: string
			p.taker = nil
			p.progress = 0
			table.insert(
				events,
				{ kind = "Captured", point = p.def.id, faction = p.owner, from = from, byPlayer = byPlayer }
			)
		end
	end
	return events
end

-- ============================================================ наступления

export type Offensive = {
	faction: string,
	from: string, -- кто держит точку
	point: string,
	region: string,
	left: number, -- секунд до отхода
}

local function force(sq: Squad, faction: string): boolean
	return sq.def.faction == faction and sq.size > 0 and ALife.fit(sq)
end

-- Группировка, которой хватает сил, выбирает чужую точку в пределах нескольких переходов. gate — кто держит мост.
function War.plan(points: { Point }, world: ALife.World, gate: string?): Offensive?
	type Option = { faction: string, point: Point, weight: number }
	local options: { Option } = {}
	local total = 0
	for _, p in points do
		local power: { [string]: number } = {}
		for _, id in world.order do
			local sq = world.squads[id]
			local faction = sq.def.faction
			if
				C.Waits[faction]
				or Points.troop(faction) == nil
				or not War.hostile(faction, p.owner)
				or not force(sq, faction)
			then
				continue
			end
			local step, count = ALife.route(world, sq, p.def.region, gate)
			if sq.region == p.def.region or (step ~= nil and count <= C.OffensiveReach) then
				power[faction] = (power[faction] or 0) + ALife.strength(sq)
			end
		end
		for faction, weight in power do
			table.insert(options, { faction = faction, point = p, weight = weight })
		end
	end
	-- порядок обхода словаря не важен для игры, но важен для повторяемости тестов
	table.sort(options, function(a, b)
		return a.point.def.id .. a.faction < b.point.def.id .. b.faction
	end)
	for _, o in options do
		total += o.weight
	end
	local roll = world.rng() * total
	for _, o in options do
		roll -= o.weight
		if roll <= 0 then
			return {
				faction = o.faction,
				from = o.point.owner,
				point = o.point.def.id,
				region = o.point.def.region,
				left = C.OffensiveTime,
			}
		end
	end
	return nil
end

-- Поднять отряды, которым есть дорога: к выступлению они в полном составе.
function War.march(world: ALife.World, plan: Offensive, gate: string?)
	for _, id in world.order do
		local sq = world.squads[id]
		local step, count = ALife.route(world, sq, plan.region, gate)
		local reach = sq.region == plan.region or (step ~= nil and count <= C.OffensiveReach)
		if force(sq, plan.faction) and reach then
			sq.order = plan.region
			sq.timer = 0
			if not sq.online then
				sq.size = sq.def.size
				sq.supplies = math.max(sq.supplies, 0.8)
			end
		end
	end
end

function War.standDown(world: ALife.World)
	for _, sq in world.squads do
		sq.order = nil
	end
end

-- Чем кончилось наступление. nil — ещё идёт.
function War.verdict(points: { Point }, world: ALife.World, plan: Offensive, dt: number): "Won" | "Lost" | nil
	plan.left -= dt
	for _, p in points do
		if p.def.id == plan.point and p.owner == plan.faction then
			return "Won"
		elseif p.def.id == plan.point and p.owner ~= plan.from then
			return "Lost" -- точку успел занять кто-то третий
		end
	end
	if plan.left <= 0 then
		return "Lost"
	end
	for _, sq in world.squads do
		if sq.order == plan.region and sq.size > 0 then
			return nil
		end
	end
	return "Lost"
end

-- Силы группировок для сводки: точки, отряды в строю, люди в них.
export type Side = { id: string, points: number, squads: number, people: number }
function War.sides(points: { Point }, world: ALife.World): { Side }
	local by: { [string]: Side } = {}
	local out: { Side } = {}
	local function side(id: string): Side
		local s = by[id]
		if s == nil then
			s = { id = id, points = 0, squads = 0, people = 0 }
			by[id] = s
			table.insert(out, s)
		end
		return s
	end
	for _, p in points do
		side(p.owner).points += 1
		side(p.owner).people += p.guard
	end
	for _, id in world.order do
		local sq = world.squads[id]
		if sq.size > 0 and Points.troop(sq.def.faction) then
			side(sq.def.faction).squads += 1
			side(sq.def.faction).people += sq.size
		end
	end
	table.sort(out, function(a, b)
		if a.points ~= b.points then
			return a.points > b.points
		end
		return if a.people ~= b.people then a.people > b.people else a.id < b.id
	end)
	return out
end

function War.save(points: { Point }): Saved
	local out: Saved = {}
	for _, p in points do
		out[p.def.id] = p.owner
	end
	return out
end

-- Очистка данных из DataStore: только известные точки и группировки, которые умеют их держать.
function War.sanitize(raw: any): Saved?
	if type(raw) ~= "table" then
		return nil
	end
	local out: Saved = {}
	for _, def in Points.all() do
		local owner = raw[def.id]
		if type(owner) == "string" and Points.troop(owner) then
			out[def.id] = owner
		end
	end
	return out
end

return War
