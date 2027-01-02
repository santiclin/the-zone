--!strict
-- Дело отряда: кого послать, куда, и на каком он шаге. Отряд идёт обычной дорогой симуляции (Squad.order).
-- Чистая логика: эфир, учёного и прилавок добавляет ALifeService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local ALife = require(ServerStorage.ZoneServer.Core.ALife)
local Jobs = require(ServerStorage.ZoneServer.Data.Jobs)
local Config = require(ReplicatedStorage.Zone.Shared.Config)
local C = Config.Jobs

-- Что нельзя трогать: звери, которые нужны игроку для задания.
export type Spared = (ALife.Squad) -> boolean
export type Errand = {
	kind: Jobs.Kind,
	squad: string,
	from: string,
	to: string,
	target: string?, -- Clear: чьё логово
	stage: "Go" | "Work" | "Back",
	work: number, -- сколько ещё работать на месте
	left: number, -- потом отряд бросает дело
}
-- Worked — на месте всё сделано, осталось вернуться. Dropped — отряд отозвали или не успел.
export type Result = "Worked" | "Done" | "Lost" | "Dropped"

local Errands = {}

local HOLD = 30
local KINDS: { Jobs.Kind } = { "Clear", "Fetch", "Escort" }

local function lair(world: ALife.World, region: string, spared: Spared): string?
	for _, id in world.order do
		local sq = world.squads[id]
		if
			sq.def.faction == "Mutants"
			and sq.size > 0
			and sq.region == region
			and sq.to == nil
			and not sq.online
			and not spared(sq)
		then
			return id
		end
	end
	return nil
end

local function free(world: ALife.World, sq: ALife.Squad): boolean
	return Jobs.Teams[sq.def.faction] == true
		and sq.order == nil
		and sq.to == nil
		and not sq.engaged
		and sq.state == "Patrol"
		and ALife.fit(sq)
		and ALife.canTrade(world, sq, sq.region)
end

-- Найти дело. nil: сейчас некого или некуда послать.
function Errands.pick(world: ALife.World, gate: string?, spared: Spared, want: Jobs.Kind?): Errand?
	local options: { Errand } = {}
	for _, id in world.order do
		local sq = world.squads[id]
		if not free(world, sq) then
			continue
		end
		for to, region in world.graph do
			local step, count = ALife.route(world, sq, to, gate)
			if step == nil or count > C.Reach or region.safe then
				continue
			end
			for _, kind in KINDS do
				local target = if kind == "Clear" then lair(world, to, spared) else nil
				local fits = if kind == "Clear"
					then target ~= nil
					else region.tier >= Config.ALife.SearchTier and (kind ~= "Escort" or sq.size >= 2)
				if fits and (want == nil or want == kind) then
					table.insert(options, {
						kind = kind,
						squad = id,
						from = sq.region,
						to = to,
						target = target,
						stage = "Go",
						work = C.Work,
						left = C.Life,
					})
				end
			end
		end
	end
	if #options == 0 then
		return nil
	end
	-- граф обходится в любом порядке: для одинакового броска нужен одинаковый список
	table.sort(options, function(a, b)
		return a.squad .. a.to .. a.kind < b.squad .. b.to .. b.kind
	end)
	return options[math.min(#options, 1 + math.floor(world.rng() * #options))]
end

local function release(sq: ALife.Squad, result: Result): Result
	sq.order = nil
	return result
end

-- Шаг дела после шага симуляции. nil — ещё идут или работают.
function Errands.step(world: ALife.World, e: Errand, dt: number, spared: Spared): Result?
	local sq = world.squads[e.squad]
	if sq == nil or sq.size <= 0 then
		return "Lost"
	end
	local den = if e.target then world.squads[e.target] else nil
	if den and den.size > 0 and den.to == nil then
		den.timer = math.max(den.timer, HOLD) -- звери сидят в логове, пока за ними идут
	end
	local goal = if e.stage == "Back" then e.from else e.to
	if sq.order ~= nil and sq.order ~= goal then
		return "Dropped" -- позвали на войну, приказ теперь чужой
	end
	e.left -= dt
	if e.left <= 0 then
		return release(sq, "Dropped")
	end
	sq.order = goal
	sq.goal = if e.kind == "Clear" then "Hunt" else "Search"
	if sq.to ~= nil or sq.region ~= goal then
		sq.timer = math.min(sq.timer, Config.War.OffensiveHalt)
		return nil
	end
	if e.stage == "Back" then
		return release(sq, "Done")
	end
	e.stage = "Work"
	if den and den.size > 0 and den.region == e.to and den.to == nil then
		if den.online or sq.engaged then
			return nil -- при игроке дерутся по-настоящему
		end
	elseif den then
		return release(sq, "Done") -- добили или звери ушли сами
	end
	e.work -= dt
	if e.work > 0 then
		return nil
	end
	if den then
		if not spared(den) then
			ALife.lose(den, den.size)
		end
		return release(sq, "Done")
	end
	e.stage = "Back"
	sq.order = e.from
	sq.timer = 0
	return "Worked"
end

return Errands
