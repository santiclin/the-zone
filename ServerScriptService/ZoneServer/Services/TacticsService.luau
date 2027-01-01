--!strict
-- Как люди и звери ведут себя в бою. Решает Core/Tactics, здесь то, для чего нужна карта: где укрытие,
-- из-за какого угла выглянуть, куда обойти, где искать пропавшего. Двигает и стреляет AIService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Zone.Shared.Config)

local Tactics = require(ServerStorage.ZoneServer.Core.Tactics)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local AIService = require(script.Parent.AIService)

type Npc = AIService.Npc
type Contact = AIService.Contact
type Order = AIService.Order

local C = Config.Tactics
local A = Config.AI
local FLAT = Vector3.new(1, 0, 1)
local EYE = 1.7 -- на столько голова выше корпуса

type Phase = "Go" | "Hide" | "Peek" | "Stand"
type Mind = {
	id: any, -- с кем бой
	skill: number,
	nerve: number,
	best: number,
	plan: Tactics.Plan?,
	phase: Phase,
	since: number,
	till: number,
	spot: Vector3?, -- куда идёт или где стоит
	peek: Vector3?, -- откуда стреляет, выглянув
	leg: Vector3?, -- промежуточная точка обхода
	cycles: number,
	bold: boolean, -- стреляет на бегу, а не просто бежит
	retired: boolean, -- уже отходил: второй раз за бой не отступает
	side: number,
	seenFor: number, -- сколько подряд секунд его видно в укрытии
	at: Vector3, -- где был, когда последний раз продвинулся
	movedAt: number,
	tick: number,
	bad: { { at: Vector3, till: number } },
}
type Hunt = {
	center: Vector3,
	till: number,
	index: number,
	step: number,
	goal: Vector3?,
	lookAt: Vector3,
	lookTill: number,
	setAt: number,
}
type Dart = { till: number, to: Vector3, strikes: number }

local TacticsService = { enabled = true } -- выключает только DevService, для сравнения

local rng = Random.new()
local minds: { [Npc]: Mind } = setmetatable({}, { __mode = "k" }) :: any
local hunts: { [Npc]: Hunt } = setmetatable({}, { __mode = "k" }) :: any
local darts: { [Npc]: Dart } = setmetatable({}, { __mode = "k" }) :: any
local boards: { [any]: { at: Vector3, seenAt: number } } = setmetatable({}, { __mode = "k" }) :: any -- где противника видели свои
local sides = 0

local function gap(a: Vector3, b: Vector3): number
	return ((a - b) * FLAT).Magnitude
end

local function folder(): Instance?
	return Workspace:FindFirstChild("ZoneNpcs")
end

-- ============================================================ места

-- Можно ли там стоять: пол на разумной высоте, не аномалия, не занято своим.
local function footing(npc: Npc, mind: Mind, point: Vector3, now: number): Vector3?
	local skip = { folder() }
	local height = npc.root.Size.Y / 2 + npc.standHip
	local floor = Markers.below(point + Vector3.new(0, 3, 0), skip)
	if floor == nil then
		return nil
	end
	local at = floor + Vector3.new(0, height, 0)
	if math.abs(at.Y - npc.root.Position.Y) > 4 + gap(at, npc.root.Position) * 0.5 then
		return nil
	end
	local sp = npc.spawner
	if sp and sp.post and gap(at, npc.home) > A.PostRange then
		return nil
	end
	for _, h in npc.hazards do
		if gap(at, Vector3.new(h.x, 0, h.z)) < h.radius + A.HazardMargin + 1 then
			return nil
		end
	end
	for _, bad in mind.bad do
		if now < bad.till and gap(bad.at, at) < 4 then
			return nil
		end
	end
	for other, m in minds do
		if other ~= npc and other.alive then
			local spot = m.spot
			if (spot and gap(spot, at) < 5) or gap(other.root.Position, at) < 4 then
				return nil
			end
		end
	end
	return at
end

-- Закрывает ли что-нибудь точку от взгляда из threat.
local function hidden(at: Vector3, threat: Vector3): boolean
	local hit = Markers.raycast(at, threat - at, { folder() })
	return hit ~= nil and (hit.Position - threat).Magnitude > 4
end

-- Места за предметом: за небольшим ровно позади, у большого по углам.
local function behind(part: BasePart, threat: Vector3): { Vector3 }
	local cf, size = part.CFrame, part.Size
	-- оси детали, которые лежат в плане: стена бывает повёрнута и набок
	local axes: { { dir: Vector3, half: number } } = {}
	local all: { { dir: Vector3, length: number } } = {
		{ dir = cf.RightVector, length = size.X },
		{ dir = cf.UpVector, length = size.Y },
		{ dir = cf.LookVector, length = size.Z },
	}
	for _, one in all do
		local dir, length = one.dir, one.length
		if math.abs(dir.Y) < 0.5 then
			table.insert(axes, { dir = (dir * FLAT).Unit, half = length / 2 })
		end
	end
	local out: { Vector3 } = {}
	local center = part.Position
	local away = (center - threat) * FLAT
	if away.Magnitude < 1 or #axes < 2 then
		return out
	end
	away = away.Unit
	local a, b = axes[1], axes[2]
	if math.max(a.half, b.half) <= 4.5 then
		local reach = math.abs(away:Dot(a.dir)) * a.half + math.abs(away:Dot(b.dir)) * b.half
		table.insert(out, center + away * (reach + 1.9))
		return out
	end
	for _, one in { { a, b }, { b, a } } do
		local along, across = one[1], one[2]
		for _, s in { 1, -1 } do
			-- у угла: чуть внутрь вдоль стены и снаружи от неё, с дальней от противника стороны
			local outward = across.dir * (if across.dir:Dot(away) > 0 then 1 else -1)
			local inset = math.min(2.2, along.half)
			table.insert(out, center + along.dir * s * (along.half - inset) + outward * (across.half + 1.9))
		end
	end
	return out
end

-- Шаг, после которого противник виден. nil: из этого места не выглянуть.
local function opening(npc: Npc, mind: Mind, at: Vector3, threat: Vector3, now: number): Vector3?
	local to = (threat - at) * FLAT
	if to.Magnitude < 1 then
		return nil
	end
	local side = to.Unit:Cross(Vector3.yAxis) * (if rng:NextNumber() < 0.5 then 1 else -1)
	for _, step in { side * 3, -side * 3, side * 4.6, -side * 4.6 } do
		if Markers.raycast(at, step * 1.15, { folder() }) == nil then
			local q = footing(npc, mind, at + step, now)
			if q and math.abs(q.Y - at.Y) < 2.5 and not hidden(q + Vector3.new(0, EYE, 0), threat) then
				return q
			end
		end
	end
	return nil
end

local function solid(part: BasePart, level: number): boolean
	local size = part.Size
	return part.CanCollide
		and part ~= (Workspace.Terrain :: any)
		and math.max(size.X, size.Z, size.Y) >= 4
		and part.Position.Y + size.Magnitude / 2 > level + 1
end

-- Укрытие рядом. far: отступает, выглядывать необязательно.
local function findSpot(npc: Npc, mind: Mind, threat: Vector3, far: boolean, now: number): (Vector3?, Vector3?)
	local from = npc.root.Position
	local reach = if far then C.Far else C.Find
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder() :: any }
	params.MaxParts = 260
	params.RespectCanCollide = true
	local parts: { BasePart } = {}
	for _, part in Workspace:GetPartBoundsInRadius(from, reach, params) do
		if solid(part, from.Y) and part:FindFirstAncestorWhichIsA("Accessory") == nil then
			table.insert(parts, part)
		end
	end
	-- не всегда ближайшие: одно и то же укрытие каждый раз предсказуемо
	local order: { [BasePart]: number } = {}
	for _, part in parts do
		order[part] = (part.Position - from).Magnitude + rng:NextNumber(0, 9)
	end
	table.sort(parts, function(x, y)
		return order[x] < order[y]
	end)
	local points: { Vector3 } = {}
	for i = 1, math.min(#parts, C.Parts) do
		for _, p in behind(parts[i], threat) do
			table.insert(points, Vector3.new(p.X, from.Y, p.Z))
		end
	end
	for _ = 1, C.Tries do
		local angle = rng:NextNumber(0, math.pi * 2)
		table.insert(points, from + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(4, reach))
	end
	local best: Vector3?, bestPeek: Vector3?, bestScore = nil, nil, -math.huge
	for _, point in points do
		local walk = gap(point, from)
		if walk > reach or gap(point, threat) < C.Closest then
			continue
		end
		if far and gap(point, threat) < gap(from, threat) - 2 then
			continue -- отступают от противника, а не мимо него
		end
		local at = footing(npc, mind, point, now)
		if at == nil or not hidden(at, threat) then
			continue
		end
		local whole = hidden(at + Vector3.new(0, EYE, 0), threat)
		if not whole and not far then
			continue
		end
		local straight = Markers.raycast(from, at - from, { folder() }) == nil
		local score = Tactics.rate({
			walk = walk,
			dist = gap(at, threat),
			best = mind.best,
			whole = whole,
			straight = straight,
			far = far,
		}) + rng:NextNumber(0, 3)
		if score > bestScore then
			local peek = if far then nil else opening(npc, mind, at, threat, now)
			if peek or far then
				best, bestPeek, bestScore = at, peek, score
			end
		end
	end
	return best, bestPeek
end

-- Перебежка без укрытия: вбок, понемногу приближаясь или отходя к удобной дистанции.
local function sidestep(npc: Npc, mind: Mind, threat: Vector3, now: number): Vector3?
	local from = npc.root.Position
	local to = (threat - from) * FLAT
	if to.Magnitude < 1 then
		return nil
	end
	local lean = math.clamp((to.Magnitude - mind.best) / 20, -0.8, 0.8)
	if rng:NextNumber() < 0.3 then
		mind.side = -mind.side -- не маятник: иногда дважды в одну сторону
	end
	for _, side in { mind.side, -mind.side } do
		local dir = (to.Unit:Cross(Vector3.yAxis) * side + to.Unit * lean).Unit
		local step = dir * rng:NextNumber(C.StepMin, C.StepMax)
		if Markers.raycast(from, step * 1.2, { folder() }) == nil then
			local at = footing(npc, mind, from + step, now)
			if at then
				mind.side = -side
				return at
			end
		end
	end
	return nil
end

-- Обход: дуга в две точки, чтобы заходить сбоку, а не бежать мимо противника.
local function flankRoute(npc: Npc, mind: Mind, threat: Vector3, now: number): (Vector3?, Vector3?)
	local from = npc.root.Position
	local dist = gap(from, threat)
	-- с той стороны, где своих меньше
	local balance = 0
	for other, m in minds do
		if other ~= npc and other.alive and m.id == mind.id and m.plan == "Flank" then
			balance += m.side
		end
	end
	sides = 1 - sides
	local first = if balance > 0 then -1 elseif balance < 0 then 1 elseif sides == 0 then 1 else -1
	for _, side in { first, -first } do
		for _ = 1, 3 do
			local angle = rng:NextNumber(60, 120)
			local radius = math.clamp(dist * rng:NextNumber(0.55, 0.85), 14, mind.best)
			local goal = footing(npc, mind, Tactics.around(from, threat, angle, side, radius), now)
			local leg =
				footing(npc, mind, Tactics.around(from, threat, angle * 0.45, side, math.max(dist, radius) * 1.05), now)
			if goal then
				mind.side = side
				return goal, leg
			end
		end
	end
	return nil, nil
end

-- Есть ли линия огня к углу, за которым противник.
local function sprayPoint(npc: Npc, threat: Vector3): Vector3?
	local eye = npc.root.Position + Vector3.new(0, npc.root.Size.Y * 0.4, 0)
	local to = threat + Vector3.new(0, 1, 0) - eye
	local hit = Markers.raycast(eye, to, { folder() })
	if hit == nil then
		return threat
	end
	return if (hit.Position - threat).Magnitude < C.SprayGap then hit.Position else nil
end

-- ============================================================ решение

local function enter(mind: Mind, phase: Phase, now: number, seconds: number)
	mind.phase = phase
	mind.since = now
	mind.till = now + seconds
	mind.seenFor = 0
	mind.movedAt = now
end

local function count(npc: Npc, mind: Mind): (number, number, number, number)
	local mates, flanking, pushing, pinning = 0, 0, 0, 0
	for other, m in minds do
		if
			other ~= npc
			and other.alive
			and m.id == mind.id
			and other.faction == npc.faction
			and AIService.inCombat(other)
		then
			mates += 1
			if m.plan == "Flank" then
				flanking += 1
			elseif m.plan == "Push" then
				pushing += 1
			elseif m.plan == "Suppress" then
				pinning += 1
			end
		end
	end
	return mates, flanking, pushing, pinning
end

-- Можно ли уходить далеко: часовой держит пост, на арене некуда.
local function roams(npc: Npc): boolean
	local sp = npc.spawner
	return npc.bout == nil and not (sp and sp.post)
end

local begin: (npc: Npc, mind: Mind, plan: Tactics.Plan, c: Contact, now: number) -> ()

function begin(npc: Npc, mind: Mind, plan: Tactics.Plan, c: Contact, now: number)
	mind.plan = plan
	mind.spot, mind.peek, mind.leg = nil, nil, nil
	mind.cycles = 0
	mind.bold = rng:NextNumber() < 0.5 + mind.nerve * 0.4
	mind.at = npc.root.Position
	if plan == "Cover" then
		mind.spot, mind.peek = findSpot(npc, mind, c.at, false, now)
		if mind.spot == nil then
			begin(npc, mind, if c.visible then "Strafe" else "Hold", c, now)
			return
		end
		enter(mind, "Go", now, C.Travel)
	elseif plan == "Fallback" then
		mind.spot = findSpot(npc, mind, c.at, true, now)
		if mind.spot == nil then
			begin(npc, mind, "Cover", c, now)
			return
		end
		mind.retired = true
		enter(mind, "Go", now, C.Travel)
	elseif plan == "Flank" then
		mind.spot, mind.leg = flankRoute(npc, mind, c.at, now)
		if mind.spot == nil then
			begin(npc, mind, if c.visible then "Strafe" else "Hold", c, now)
			return
		end
		enter(mind, "Go", now, C.Travel * 1.7)
	elseif plan == "Push" then
		-- не в лоб: чуть сбоку и ближе, чем удобно оружию
		local near = if c.visible then math.max(9, mind.best * 0.45) else 3
		local side = if rng:NextNumber() < 0.5 then 1 else -1
		mind.spot = footing(
			npc,
			mind,
			Tactics.around(npc.root.Position, c.at, if c.visible then rng:NextNumber(8, 34) else 0, side, near),
			now
		) or c.at
		enter(mind, "Go", now, C.Travel)
	elseif plan == "Strafe" then
		mind.spot = sidestep(npc, mind, c.at, now)
		if mind.spot then
			enter(mind, "Go", now, 2.5)
		else
			enter(mind, "Stand", now, rng:NextNumber(C.StandMin, C.StandMax))
		end
	elseif plan == "Suppress" then
		if sprayPoint(npc, c.at) == nil then
			begin(npc, mind, "Hold", c, now)
			return
		end
		enter(mind, "Stand", now, rng:NextNumber(C.SprayMin, C.SprayMax))
	else
		enter(mind, "Stand", now, rng:NextNumber(C.HoldMin, C.HoldMax))
	end
end

local function decide(npc: Npc, mind: Mind, c: Contact, unseen: number, now: number)
	local mates, flanking, pushing, pinning = count(npc, mind)
	local atk = npc.archetype.attack
	local plan = Tactics.choose({
		visible = c.visible,
		unseen = unseen,
		dist = c.dist,
		best = mind.best,
		health = npc.health / npc.maxHealth,
		hurt = now - npc.hurtAt < 1,
		busy = c.busy,
		mates = mates,
		flanking = flanking,
		pushing = pushing,
		pinning = pinning,
		automatic = atk.cooldown < A.BurstCooldown,
		free = roams(npc),
		retired = mind.retired,
		skill = mind.skill,
		nerve = mind.nerve,
	}, rng:NextNumber())
	begin(npc, mind, plan :: any, c, now)
end

local function spoil(mind: Mind, now: number)
	local spot = mind.spot
	if spot then
		table.insert(mind.bad, { at = spot, till = now + C.Bad })
		if #mind.bad > 6 then
			table.remove(mind.bad, 1)
		end
	end
end

local function new(npc: Npc, id: any, now: number): Mind
	local a = npc.archetype
	return {
		id = id,
		skill = math.clamp((C.Skill[a.id] or 0.5) + rng:NextNumber(-0.15, 0.15), 0, 1),
		nerve = math.clamp((C.Nerve[a.id] or 0.5) + rng:NextNumber(-0.25, 0.25), 0, 1),
		best = Tactics.best(a.attack.range),
		plan = nil,
		phase = "Stand",
		since = now,
		till = now,
		spot = nil,
		peek = nil,
		leg = nil,
		cycles = 0,
		bold = false,
		retired = false,
		side = if rng:NextNumber() < 0.5 then 1 else -1,
		seenFor = 0,
		at = npc.root.Position,
		movedAt = now,
		tick = now,
		bad = {},
	}
end

-- Что делать прямо сейчас. nil: слишком далеко, пусть просто сближается.
local function direct(npc: Npc, c: Contact, now: number): Order?
	if not TacticsService.enabled then
		return nil
	end
	local board = boards[c.id]
	if c.visible then
		if board == nil then
			board = { at = c.at, seenAt = now }
			boards[c.id] = board
		else
			board.at, board.seenAt = c.at, now
		end
	elseif board and now - board.seenAt < 20 and board.seenAt > npc.lastSeen + C.ShareDelay then
		-- видит товарищ: показал, куда смотреть
		for other, m in minds do
			if
				other ~= npc
				and other.alive
				and m.id == c.id
				and other.faction == npc.faction
				and other.lastSeen >= board.seenAt - 0.5
			then
				if gap(other.root.Position, npc.root.Position) < C.Share then
					c.at = board.at
					if npc.target == c.id then
						npc.lastKnown = board.at
						npc.lastSeen = board.seenAt - C.ShareDelay
					end
					break
				end
			end
		end
	end
	if c.dist > math.min(C.Range, npc.archetype.attack.range) then
		minds[npc] = nil
		return nil
	end
	local mind = minds[npc]
	if mind == nil or mind.id ~= c.id or now - mind.tick > 3 then
		mind = new(npc, c.id, now)
		minds[npc] = mind
		hunts[npc] = nil
	end
	local step = now - mind.tick
	mind.tick = now
	local unseen = if board then now - board.seenAt else 0
	local pos = npc.root.Position

	if mind.plan == nil then
		decide(npc, mind, c, unseen, now)
	end
	mind.seenFor = if c.visible then mind.seenFor + step else 0

	-- идёт к месту
	if mind.phase == "Go" then
		if gap(pos, mind.at) > 1.5 then
			mind.at, mind.movedAt = pos, now
		end
		local plan = mind.plan
		local shot = npc.hurtAt > mind.since and now - npc.hurtAt < 0.4
		local goal = mind.leg or mind.spot
		if goal and gap(pos, goal) < (if mind.leg then 5 else C.Arrive) then
			if mind.leg then
				mind.leg = nil
			elseif plan == "Cover" then
				enter(mind, "Hide", now, if c.busy then 0.2 else rng:NextNumber(C.HideMin, C.HideMax))
			elseif plan == "Fallback" then
				enter(mind, "Stand", now, C.Retreat * rng:NextNumber(0.7, 1.2))
			elseif plan == "Strafe" then
				enter(mind, "Stand", now, rng:NextNumber(C.StandMin, C.StandMax))
			else
				decide(npc, mind, c, unseen, now) -- зашёл сбоку или подошёл: дальше по обстановке
			end
		elseif now > mind.till or now - mind.movedAt > C.Stall then
			spoil(mind, now)
			decide(npc, mind, c, unseen, now)
		elseif
			(plan == "Flank" or plan == "Push")
			and shot
			and c.visible
			and rng:NextNumber() < 0.35 + mind.skill * 0.4
		then
			begin(npc, mind, "Cover", c, now) -- заметили на подходе
		elseif
			plan == "Flank"
			and c.visible
			and mind.leg == nil
			and mind.seenFor > 0.4
			and c.dist < mind.best * 0.7
		then
			begin(npc, mind, "Strafe", c, now) -- уже сбоку и видит: пора стрелять
		elseif plan == "Push" and c.visible and c.dist < math.max(9, mind.best * 0.4) then
			begin(npc, mind, "Strafe", c, now)
		end
	elseif mind.phase == "Hide" then
		if mind.seenFor > 0.5 then
			spoil(mind, now) -- укрытие больше не прячет: противник сменил место
			decide(npc, mind, c, unseen, now)
		elseif now > mind.till or (c.busy and now - mind.since > 0.3) then
			enter(mind, "Peek", now, rng:NextNumber(C.PeekMin, C.PeekMax))
		end
	elseif mind.phase == "Peek" then
		local stung = npc.hurtAt > mind.since and now - npc.hurtAt < 0.5
		if now > mind.till or (stung and now - mind.since > 0.35 and not c.busy) then
			mind.cycles += 1
			if mind.cycles >= C.Cycles or (stung and rng:NextNumber() < 0.35) then
				spoil(mind, now)
				decide(npc, mind, c, unseen, now)
			else
				enter(mind, "Hide", now, rng:NextNumber(C.HideMin, C.HideMax) * (if stung then 1.4 else 1))
			end
		elseif not c.visible and now - mind.since > 1.6 then
			decide(npc, mind, c, unseen, now) -- выглянул, а там никого
		end
	else -- Stand
		local plan = mind.plan
		if now > mind.till then
			if plan == "Strafe" and c.visible and mind.cycles < C.Cycles and rng:NextNumber() < 0.65 then
				local cycles = mind.cycles + 1
				begin(npc, mind, "Strafe", c, now)
				mind.cycles = cycles
			else
				decide(npc, mind, c, unseen, now)
			end
		elseif plan == "Strafe" and c.visible and now - npc.hurtAt < 0.4 and now - mind.since > 0.2 then
			decide(npc, mind, c, unseen, now) -- попали: на месте не стоят
		elseif (plan == "Hold" or plan == "Suppress") and mind.seenFor > 1.2 then
			decide(npc, mind, c, unseen, now)
		elseif plan == "Suppress" and sprayPoint(npc, c.at) == nil then
			begin(npc, mind, "Hold", c, now)
		end
	end

	-- приказ
	local plan, phase = mind.plan, mind.phase
	local run, jog = npc.archetype.runSpeed, math.min(npc.archetype.runSpeed, A.JogSpeed)
	if phase == "Go" then
		local goal = mind.leg or mind.spot
		local firing = c.visible
			and (
				plan == "Strafe"
				or plan == "Push"
				or (mind.bold and goal ~= nil and gap(pos, goal) > C.Sprint and now - npc.hurtAt > 0.8)
			)
		return {
			go = goal,
			pace = if firing then jog else run,
			look = if firing then c.at else nil,
			fire = firing,
			spray = nil,
			state = if firing then "Attack" else "Chase",
		}
	elseif phase == "Peek" then
		return { go = mind.peek, pace = jog, look = c.at, fire = true, spray = nil, state = "Attack" }
	elseif phase == "Hide" then
		return { go = mind.spot, pace = jog, look = c.at, fire = mind.seenFor > 0.2, spray = nil, state = "Cover" }
	end
	return {
		go = nil,
		pace = jog,
		look = c.at,
		fire = true,
		spray = if plan == "Suppress" and not c.visible then sprayPoint(npc, c.at) else nil,
		state = if plan == "Strafe" or plan == "Suppress" or c.visible then "Attack" else "Cover",
	}
end

-- ============================================================ поиск

-- Противник пропал: люди расходятся по секторам вокруг места, где его видели.
local function lost(npc: Npc, at: Vector3, now: number)
	if not TacticsService.enabled then
		return
	end
	local index = 0
	for other, hunt in hunts do
		if other ~= npc and other.alive and gap(hunt.center, at) < 20 and now < hunt.till then
			index += 1
		end
	end
	minds[npc] = nil
	hunts[npc] = {
		center = at,
		till = now + C.Search * rng:NextNumber(0.8, 1.2),
		index = index + rng:NextInteger(0, 1) * 7,
		step = 0,
		goal = nil,
		lookAt = at,
		lookTill = 0,
		setAt = now,
	}
end

-- Куда идти или, стоя, куда смотреть.
local function comb(npc: Npc, now: number): (Vector3?, Vector3?)
	local hunt = hunts[npc]
	if hunt == nil then
		return nil, nil
	end
	if now > hunt.till then
		hunts[npc] = nil
		return nil, nil
	end
	local pos = npc.root.Position
	if now < hunt.lookTill then
		return nil, hunt.lookAt
	end
	local goal = hunt.goal
	if goal and gap(goal, pos) > 3 and now - hunt.setAt < 7 then
		return goal, nil
	end
	if goal then
		hunt.goal = nil
		hunt.lookTill = now + rng:NextNumber(C.GlanceMin, C.GlanceMax)
		local angle = rng:NextNumber(0, math.pi * 2)
		hunt.lookAt = pos + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 12
		return nil, hunt.lookAt
	end
	hunt.step += 1
	hunt.setAt = now
	local mind = new(npc, nil, now)
	local first = if hunt.step == 1 and hunt.index == 0
		then hunt.center
		else Tactics.search(hunt.center, hunt.index, hunt.step)
	hunt.goal = footing(npc, mind, first, now) or pos
	return hunt.goal, nil
end

-- ============================================================ звери

-- Точка, в которую зверь бежит вместо прямой дороги к добыче.
local function prowl(npc: Npc, id: any, at: Vector3, now: number): Vector3
	local a = npc.archetype
	local pos = npc.root.Position
	local dart = darts[npc]
	if C.Dart[a.id] then
		if dart == nil then
			dart = { till = 0, to = at, strikes = npc.strikes }
			darts[npc] = dart
		end
		if dart.strikes ~= npc.strikes then
			dart.strikes = npc.strikes
			-- удар ещё должен дойти: отскок после замаха
			if rng:NextNumber() < C.DartChance then
				local side = if rng:NextNumber() < 0.5 then 1 else -1
				dart.to = Tactics.around(pos, at, rng:NextNumber(70, 130), side, C.DartStep)
				dart.till = now + (a.attack.windup or 0) + C.DartTime
			end
		end
		if now < dart.till and now > dart.till - C.DartTime then
			return dart.to
		end
	end
	if C.Straight[a.id] or gap(pos, at) < C.PackNear or hidden(pos, at) then
		return at
	end
	local index = 0
	for _, other in AIService.within(pos, 60) do
		if other ~= npc and other.archetype.kind == "Mutant" and other.target == id and other.id < npc.id then
			index += 1
		end
	end
	return Tactics.pack(pos, at, index)
end

-- Отскакивает прямо сейчас: не бить и не останавливаться.
local function darting(npc: Npc, now: number): boolean
	local dart = darts[npc]
	return dart ~= nil and now < dart.till and now > dart.till - C.DartTime
end

-- Для проверок: чем занят боец.
function TacticsService.plan(npc: Npc): (string?, string?)
	local mind = minds[npc]
	if mind then
		return mind.plan, mind.phase
	end
	return if hunts[npc] then "Search" else nil, nil
end

function TacticsService.init()
	AIService.tactics = direct
	AIService.lost = lost
	AIService.comb = comb
	AIService.prowl = prowl
	AIService.darting = darting
	AIService.Died:Connect(function(npc: Npc)
		minds[npc] = nil
		hunts[npc] = nil
		darts[npc] = nil
	end)
end

function TacticsService.start() end

return TacticsService
