--!strict
-- Двухуровневая симуляция Зоны. Offline: записи отрядов в Core/ALife. Online: рядом с игроком
-- отряд получает настоящих NPC, а потери в бою возвращаются в запись.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local Factions = require(Shared.Factions)
local Tags = require(Shared.Tags)

local ALife = require(ServerStorage.ZoneServer.Core.ALife)
local War = require(ServerStorage.ZoneServer.Core.War)
local Errands = require(ServerStorage.ZoneServer.Core.Errands)
local Jobs = require(ServerStorage.ZoneServer.Data.Jobs)
local People = require(ServerStorage.ZoneServer.Core.People)
local Rating = require(ServerStorage.ZoneServer.Core.Rating)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)
local Points = require(ServerStorage.ZoneServer.Data.Points)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local AIService = require(script.Parent.AIService)
local FactionService = require(script.Parent.FactionService)
local TraderService = require(script.Parent.TraderService)
local WorldEventService = require(script.Parent.WorldEventService)
local QuestService = require(script.Parent.QuestService)
local RatingService = require(script.Parent.RatingService)
local RadioService = require(script.Parent.RadioService)

local ALifeService = {}

local C = Config.ALife
local rng = Random.new()

local world: ALife.World? = nil
local members: { [string]: { AIService.Npc } } = {}
local squadOf: { [string]: string } = {} -- id NPC -> id отряда
local refillAt: { [string]: number } = {}
local leftovers: ALife.Saved = {} -- отряды из сохранения, для которых на карте нет места

local function roll(): number
	return rng:NextNumber()
end

-- Люди отрядов поимённо: кто в рейтинге, кто погиб.
local people: People.State = { list = {}, graves = {} }

local function crews(w: ALife.World): { People.Crew }
	local out: { People.Crew } = {}
	for _, id in w.order do
		local sq = w.squads[id]
		table.insert(out, { id = id, faction = sq.def.faction, size = sq.size })
	end
	return out
end

local function factionName(id: string): string
	local def = Factions.get(id)
	return if def then def.name else id
end

local TOP = 20

-- Человек отряда убит на глазах у игрока или им самим.
local function mourn(npc: AIService.Npc)
	local person = People.find(people, npc.name)
	if person == nil then
		return
	end
	local slayer = npc.slayer
	local killer = if slayer then RatingService.You else npc.slayerName
	local place = People.bury(people, person, killer)
	local s = if slayer then PlayerService.ready(slayer) else nil
	if s then
		RatingService.add(s, person.score * Rating.Head)
		if place <= TOP then
			PlayerService.notify(
				s.player,
				"Success",
				("%s мёртв. Он был на %d-м месте рейтинга сталкеров"):format(
					person.name,
					place
				),
				7
			)
		end
	elseif place <= TOP then
		RadioService.say(
			("Погиб %s («%s»), %d-е место в рейтинге сталкеров"):format(
				person.name,
				factionName(person.faction),
				place
			)
		)
	end
	RatingService.refresh()
end

-- Имена и счёт после шага симуляции: погибшие, новички и чьи-то удачи.
local function census(w: ALife.World, events: { ALife.Event })
	for _, e in events do
		if e.by and (e.kind == "Skirmish" or e.kind == "Wiped") then
			People.gain(people, e.by, if e.faction == "Mutants" then 10 elseif e.kind == "Wiped" then 40 else 20, roll)
		elseif e.kind == "Traded" and (e.finds or 0) > 0 then
			People.gain(people, e.squad, (e.finds or 0) * 8, roll)
			People.share(people, e.faction, (e.finds or 0) * 4, roll)
		end
	end
	local changes = People.reconcile(people, crews(w), roll)
	for _, c in changes do
		if c.kind == "Died" and c.place <= TOP then
			RadioService.say(
				("Погиб %s («%s»), %d-е место в рейтинге сталкеров"):format(
					c.person.name,
					factionName(c.person.faction),
					c.place
				)
			)
		end
	end
	if #changes > 0 or #events > 0 then
		RatingService.refresh()
	end
end

-- Кто из людей отряда ещё не вышел к игроку: сильные идут первыми.
local function nextPerson(squad: string, list: { AIService.Npc }): People.Person?
	local best: People.Person? = nil
	for _, p in People.crew(people, squad) do
		local out = false
		for _, npc in list do
			out = out or npc.name == p.name
		end
		if not out and (best == nil or p.score > best.score) then
			best = p
		end
	end
	return best
end

local function nearestPlayer(position: Vector3): number
	local best = math.huge
	for _, s in PlayerService.all() do
		if s.loaded and s.root then
			best = math.min(best, (s.root.Position - position).Magnitude)
		end
	end
	return best
end

-- Война за точки
local points: { War.Point } = {}
local garrisons: { [string]: AIService.Garrison } = {}

local function pointAt(p: War.Point): Vector3
	return Vector3.new(p.def.x, p.def.y, p.def.z)
end

-- Точка, у которой стоит отряд: своя или та, которую он отбивает.
local function pointOf(sq: ALife.Squad): War.Point?
	if sq.to ~= nil or sq.def.faction == "Mutants" then
		return nil
	end
	for _, p in points do
		if p.def.region == sq.region then
			local own = p.owner == sq.def.faction
			if
				own
				or (
					sq.state == "Patrol"
					and War.hostile(sq.def.faction, p.owner)
					and (p.guard == 0 or not Config.War.Waits[sq.def.faction])
				)
			then
				return p
			end
		end
	end
	return nil
end

-- Костры карты. owner — фракция поста, который у костра уже сидит.
type Camp = { region: string, fire: Instance, at: Vector3, owner: string?, point: string? }
local camps: { Camp } = {}

local function findCamps()
	local posts: { { at: Vector3, faction: string } } = {}
	for _, inst in Markers.all(Tags.NpcSpawn) do
		local at = Markers.position(inst)
		local archetype = Npcs.resolve(Markers.str(inst, "NpcArchetype"))
		local faction = Factions.resolve(Markers.str(inst, "Faction")) or (if archetype then archetype.faction else nil)
		if at and faction then
			table.insert(posts, { at = at, faction = faction })
		end
	end
	for _, fire in Markers.all(Tags.Campfire) do
		local at, region = Markers.position(fire), Markers.str(fire, "RegionId")
		if at and region then
			local owner: string? = nil
			local best = 45
			for _, post in posts do
				local d = (post.at - at).Magnitude
				if d < best then
					best, owner = d, post.faction
				end
			end
			local point: string? = nil
			for _, def in Points.all() do
				if (Vector3.new(def.x, def.y, def.z) - at).Magnitude < 45 then
					point = def.id
				end
			end
			table.insert(camps, { region = region, fire = fire, at = at, owner = owner, point = point })
		end
	end
end

-- Костёр, у которого отряд стоит, пока он в регионе: ближний к середине, горящий и не чужой.
-- Середина региона бывает на крыше или в стене, и бойцы топтались у неё.
local function campOf(w: ALife.World, sq: ALife.Squad): Vector3?
	if sq.to ~= nil or sq.def.faction == "Mutants" then
		return nil
	end
	local x, _, z = ALife.position(w, sq)
	local best: Vector3? = nil
	local bestDist = C.CampFireRange
	for _, camp in camps do
		local owner = camp.owner
		for _, p in points do
			if p.def.id == camp.point then
				owner = p.owner
			end
		end
		local d = Vector3.new(camp.at.X - x, 0, camp.at.Z - z).Magnitude
		if
			camp.region == sq.region
			and d < bestDist
			and camp.fire:GetAttribute("IsLit") ~= false
			and (owner == nil or Factions.relation(sq.def.faction, owner) >= 0)
		then
			best, bestDist = camp.at, d
		end
	end
	return best
end

local function squadPosition(w: ALife.World, sq: ALife.Squad): Vector3
	local camp = campOf(w, sq)
	if camp then
		return camp
	end
	local front = pointOf(sq)
	if front then
		return pointAt(front)
	end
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

local function spawnMember(
	sq: ALife.Squad,
	list: { AIService.Npc },
	archetype: Npcs.Archetype,
	center: Vector3
): boolean
	-- у костра отряд появляется вокруг огня, а не в нём
	local angle = rng:NextNumber() * math.pi * 2
	local offset = if sq.to == nil
		then Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(8, 12)
		else Vector3.new(rng:NextNumber(-7, 7), 0, rng:NextNumber(-7, 7))
	local person = nextPerson(sq.def.id, list)
	local npc = AIService.spawn(archetype, center + offset, {
		faction = sq.def.faction,
		name = if person then person.name else nil,
		score = if person then person.score else nil,
		radius = C.SquadRadius,
		fromSky = true,
		onRemoved = function(npc, died)
			squadOf[npc.id] = nil
			local i = table.find(list, npc)
			if i then
				table.remove(list, i)
				if died then
					ALife.lose(sq, 1)
					if npc.down == nil then
						mourn(npc) -- раненый ещё жив: его помянут, если умрёт
					end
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

-- Дело, которым сейчас занят один из отрядов, и учёный, которого он ведёт.
local errand: Errands.Errand? = nil
local nextErrand = 0 -- os.clock
local helped = false -- игрок убил кого-то рядом с отрядом
local scholar: AIService.Npc? = nil
local scholarDied = false

local function meetScholar(center: Vector3)
	local archetype = Npcs.get("scientist")
	if archetype == nil or scholar or scholarDied or AIService.count() >= Config.AI.MaxActiveNpcs then
		return
	end
	scholar = AIService.spawn(archetype, center + Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4)), {
		name = Jobs.Scholar,
		radius = 6,
		fromSky = true,
		onRemoved = function(npc, died)
			if scholar == npc then
				scholar = nil
				scholarDied = died
			end
		end,
	})
end

local function partScholar()
	local npc = scholar
	scholar = nil
	if npc then
		AIService.despawn(npc)
	end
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
	-- к логову уже пришёл отряд: стая выходит на него, а не прячется из-за игрока
	local e = errand
	local hunted = e ~= nil and e.target == sq.def.id and e.stage == "Work" and w.squads[e.squad].online
	for _, s in PlayerService.all() do
		local root = s.root
		if
			not hunted
			and root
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
	if errand and errand.squad == sq.def.id and errand.kind == "Escort" then
		meetScholar(center)
	end
end

local function goOffline(sq: ALife.Squad)
	local list = members[sq.def.id]
	members[sq.def.id] = nil
	sq.online = false
	sq.engaged = false
	if errand and errand.squad == sq.def.id then
		partScholar()
	end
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
	local camping = sq.state == "Rest" and campOf(w, sq) ~= nil
	for _, npc in list do
		npc.home = home
		if camping and not npc.camping then
			npc.nextRestAt = 0
		end
		npc.camping = camping
	end
	if scholar and errand and errand.squad == sq.def.id then
		scholar.home = home
	end
end

-- Отряд сдал находки: прилавок торговца меняется, а рядом с игроком один боец и правда идёт к нему.
local function trade(w: ALife.World, e: ALife.Event): string?
	local sq = w.squads[e.squad]
	local name, seller = TraderService.squadVisit(e.region, e.faction, e.finds or 0, sq.size)
	local list = members[e.squad]
	if seller and list and list[1] and not AIService.inCombat(list[1]) then
		AIService.send(list[1], seller)
	end
	return name
end

local function news(events: { ALife.Event }, deal: string?)
	for _, e in events do
		if e.enemy and (e.kind == "Wiped" or e.kind == "Skirmish") then
			local w = world :: ALife.World
			local loser, winner = Factions.get(e.faction), Factions.get(e.enemy)
			local region = w.graph[e.region]
			if loser and winner and region then
				-- «отряд „Мутанты“» по радио не скажут
				if e.faction == "Mutants" then
					RadioService.say(("%s: «%s» отбились от зверья"):format(region.name, winner.name))
					return
				elseif e.enemy == "Mutants" then
					RadioService.say(
						("%s: зверьё напало на отряд «%s»%s"):format(
							region.name,
							loser.name,
							if e.kind == "Wiped" then ", не выжил никто" else ", есть погибшие"
						)
					)
					return
				end
				local text = if e.kind == "Wiped"
					then "%s — отряд «%s» уничтожен, противник: «%s»"
					else "%s — бой. Потери несёт отряд «%s», противник: «%s»"
				RadioService.say(text:format(region.name, loser.name, winner.name))
				return
			end
		end
	end
	if deal then
		RadioService.say(deal)
	end
end

-- За кого стоит на точке игрок: за бродяг, пока они ему не враги.
local function holders(): { [string]: string }
	local out: { [string]: string } = {}
	for player, s in PlayerService.all() do
		local root = s.root
		if root and PlayerService.alive(player) and not FactionService.isHostile(s, "Drifters") then
			for _, p in points do
				if (root.Position - pointAt(p)).Magnitude < Config.War.PlayerRadius then
					out[p.def.id] = "Drifters"
				end
			end
		end
	end
	return out
end

local function syncWar()
	for _, s in PlayerService.all() do
		PlayerService.markDirty(s, "War")
	end
end

-- ============================================================ наступления

local offensive: War.Offensive? = nil
local nextOffensive = 0 -- os.clock
local slain: { [string]: number } = {} -- чьих бойцов игрок убил у точки за это наступление

local function standDown(w: ALife.World)
	offensive = nil
	table.clear(slain)
	War.standDown(w)
	RadioService.drop("offensive")
	nextOffensive = os.clock() + Config.War.OffensiveEvery * rng:NextNumber(0.8, 1.3)
end

local function attack(w: ALife.World): boolean
	local plan = War.plan(points, w, AIService.gateKeeper())
	local def = if plan then Points.get(plan.point) else nil
	if plan == nil or def == nil then
		return false
	end
	offensive = plan
	table.clear(slain)
	War.march(w, plan, AIService.gateKeeper())
	local text = ("%s: наступление. «%s» против «%s»"):format(
		def.name,
		factionName(plan.faction),
		factionName(plan.from)
	)
	RadioService.put({
		id = "offensive",
		title = "Наступление: " .. def.name,
		text = text .. ". Можно помочь любой стороне: победители запомнят",
		glyph = "shield",
		x = def.x,
		z = def.z,
		endsAt = workspace:GetServerTimeNow() + plan.left,
		danger = true,
	})
	RadioService.say(text, true)
	return true
end

-- Благодарность тем, кому игрок помог у точки.
local function thank(faction: string)
	if Factions.isAlwaysHostile(faction) then
		return -- от Хора благодарности не ждут
	end
	for player, s in PlayerService.all() do
		if s.loaded and PlayerService.alive(player) then
			FactionService.change(s, faction, Config.War.OffensiveReputation)
			RatingService.add(s, Rating.Point)
			PlayerService.notify(
				player,
				"Success",
				("В группировке «%s» запомнили, кто им помог"):format(
					factionName(faction)
				),
				6
			)
		end
	end
end

local function campaign(w: ALife.World, dt: number)
	local plan = offensive
	if plan == nil then
		if os.clock() >= nextOffensive then
			nextOffensive = os.clock() + 60
			local quiet = WorldEventService.quiet
			if WorldEventService.emissionPhase() == "Calm" and not (quiet and quiet()) then
				attack(w)
			end
		end
		return
	end
	local verdict = War.verdict(points, w, plan, dt)
	if verdict == nil then
		return
	end
	local def = Points.get(plan.point)
	local place = if def then def.name else plan.point
	-- о взятой точке эфир уже сказал (Captured)
	if verdict == "Lost" then
		RadioService.say(
			("%s: наступление группировки «%s» захлебнулось"):format(
				place,
				factionName(plan.faction)
			),
			true
		)
	end
	if verdict == "Won" and (slain[plan.from] or 0) > 0 then
		thank(plan.faction)
	elseif verdict == "Lost" and (slain[plan.faction] or 0) > 0 then
		thank(plan.from)
	end
	standDown(w)
end

-- ============================================================ дела отрядов

local function jobWords(w: ALife.World, e: Errands.Errand): { [string]: string }
	local from, to = w.graph[e.from], w.graph[e.to]
	return {
		team = factionName(w.squads[e.squad].def.faction),
		from = if from then from.name else e.from,
		where = if to then to.name else e.to,
	}
end

local function endErrand()
	errand = nil
	partScholar()
	RadioService.drop("errand")
	nextErrand = os.clock() + rng:NextNumber(Config.Jobs.EveryMin, Config.Jobs.EveryMax)
end

-- Зверей, которые нужны игроку для задания, отряды не трогают.
local function spared(sq: ALife.Squad): boolean
	for _, s in PlayerService.all() do
		if s.loaded then
			for _, q in QuestService.quarry(s) do
				if q.target == sq.def.archetype or q.target == "faction:" .. sq.def.faction then
					return true
				end
			end
		end
	end
	return false
end

local function startErrand(w: ALife.World, kind: Jobs.Kind?): boolean
	local e = Errands.pick(w, AIService.gateKeeper(), spared, kind)
	if e == nil then
		return false
	end
	errand, helped, scholarDied = e, false, false
	local def, words, place = Jobs.defs[e.kind], jobWords(w, e), w.graph[e.to]
	local text = Jobs.fill(def.start, words)
	RadioService.put({
		id = "errand",
		title = def.title,
		text = text .. ". " .. def.hint,
		glyph = def.glyph,
		x = place.x,
		z = place.z,
		endsAt = workspace:GetServerTimeNow() + e.left,
		danger = def.danger,
	})
	RadioService.say(text, true)
	return true
end

-- Дело сделано: вещь на прилавок, имена в рейтинг, спасибо игроку. Возвращает новость для эфира.
local function reward(w: ALife.World, e: Errands.Errand): string
	local story = Jobs.defs[e.kind].done
	local sq = w.squads[e.squad]
	local faction = sq.def.faction
	People.gain(people, e.squad, 40, roll)
	if e.kind == "Fetch" then
		if not TraderService.deliver(e.from, faction, Jobs.Artifacts[rng:NextInteger(1, #Jobs.Artifacts)]) then
			story = Jobs.Kept
		end
	end
	if not helped then
		return story
	end
	for player, s in PlayerService.all() do
		if s.loaded and PlayerService.alive(player) then
			FactionService.change(s, faction, Config.Jobs.Reputation)
			RatingService.add(s, Config.Jobs.Score)
			PlayerService.notify(player, "Success", Jobs.fill(Jobs.Thanks, jobWords(w, e)), 6)
		end
	end
	return story
end

local function jobTick(w: ALife.World, dt: number)
	local e = errand
	if e == nil then
		if os.clock() >= nextErrand then
			nextErrand = os.clock() + 30
			local quiet = WorldEventService.quiet
			if
				offensive == nil
				and WorldEventService.emissionPhase() == "Calm"
				and not ALife.isNight(Lighting.ClockTime)
				and not (quiet and quiet())
			then
				startErrand(w)
			end
		end
		return
	end
	local def, words = Jobs.defs[e.kind], jobWords(w, e)
	local result = Errands.step(w, e, dt, spared)
	if result == "Lost" then
		RadioService.say(Jobs.fill(def.lost, words), true)
		endErrand()
	elseif scholarDied then
		RadioService.say(Jobs.fill(Jobs.ScholarLost, words), true)
		w.squads[e.squad].order = nil
		endErrand()
	elseif result == "Done" then
		RadioService.say(Jobs.fill(reward(w, e), words), true)
		endErrand()
	elseif result == "Dropped" then
		endErrand()
	end
end

local function warTick(w: ALife.World, dt: number)
	for _, p in points do
		local garrison = garrisons[p.def.id]
		p.guard = if garrison then garrison.count() else 0
		p.live = garrison ~= nil and garrison.awake()
	end
	local held = holders()
	local before: { [string]: string? } = {}
	for _, p in points do
		before[p.def.id] = p.taker
	end
	for _, e in War.step(points, w, dt, held) do
		local def = Points.get(e.point)
		local faction, from = Factions.get(e.faction), Factions.get(e.from)
		if def == nil or faction == nil or from == nil then
			continue
		end
		local garrison = garrisons[e.point]
		if e.kind == "GuardLost" and garrison then
			garrison.lose()
		elseif e.kind == "Taking" and e.byPlayer then
			for _, s in PlayerService.all() do
				PlayerService.notify(
					s.player,
					"Info",
					("%s: точка пуста. Удержите её %d секунд, и её займут бродяги"):format(
						def.name,
						Config.War.PlayerHold
					),
					7
				)
			end
		elseif e.kind == "Captured" then
			local archetype = Npcs.get(Points.troop(e.faction) or "")
			if garrison and archetype then
				-- смену бродягам присылает лагерь, а чужой отряд оставляет на точке своих (settle)
				garrison.take(e.faction, archetype, e.byPlayer == true)
			end
			for _, sq in w.squads do
				if not e.byPlayer and sq.def.faction == e.faction and sq.region == def.region then
					People.gain(people, sq.def.id, 60, roll)
				end
			end
			if e.byPlayer then
				for _, s in PlayerService.all() do
					if held[e.point] then
						FactionService.change(s, e.faction, Config.War.PlayerReputation)
						RatingService.add(s, Rating.Point)
						PlayerService.notify(
							s.player,
							"Success",
							("%s теперь за бродягами. Смена уже идёт"):format(def.name),
							7
						)
					end
				end
			else
				RadioService.say(
					("%s теперь под контролем группировки «%s». Выбиты: «%s»"):format(
						def.name,
						faction.name,
						from.name
					),
					offensive ~= nil and offensive.point == e.point
				)
			end
		end
	end
	local fronts = War.fronts(points)
	local changed = false
	for _, p in points do
		changed = changed or before[p.def.id] ~= p.taker or w.fronts[p.def.region] ~= p.owner
	end
	w.fronts = fronts
	if changed then
		syncWar()
	end
	campaign(w, dt)
end

-- Регион, к которому относится точка карты: ближайший по середине.
local regionOf: { [string]: string } = {}
local function regionFor(w: ALife.World, v: AIService.Vacancy): string
	local known = regionOf[v.id]
	if known then
		return known
	end
	local best, bestDist = "", math.huge
	for id, r in w.graph do
		local d = Vector3.new(r.x - v.at.X, 0, r.z - v.at.Z).Magnitude
		if d < bestDist then
			best, bestDist = id, d
		end
	end
	regionOf[v.id] = best
	return best
end

-- Отряд дошёл до места, где всех перебили: часть бойцов остаётся там жить.
local function settle(w: ALife.World, dt: number)
	local chance = 1 - math.exp(-dt / C.SettleTime)
	local free: { AIService.Vacancy }? = nil
	for _, id in w.order do
		local sq = w.squads[id]
		-- занятые делом и те, за кем пришли, не расселяются
		local busy = errand ~= nil and (errand.squad == id or errand.target == id)
		if busy or ALife.spare(sq) <= 0 or rng:NextNumber() >= chance then
			continue
		end
		local list = free or AIService.vacancies()
		free = list
		for i, v in list do
			local fits = if v.human then v.faction == sq.def.faction else v.archetype == sq.def.archetype
			if fits and regionFor(w, v) == sq.region and AIService.settle(v.id) then
				People.leave(people, sq.def.id)
				ALife.lose(sq, 1)
				table.remove(list, i)
				break
			end
		end
	end
end

local function matcher(target: string): AIService.Match
	return function(archetypeId, faction)
		return archetypeId == target or "faction:" .. faction == target
	end
end

-- Мёртвые не возвращаются, а задание «убить» выполнить можно всегда: чего не осталось, то засчитывается.
-- За добычей с туши звери придут сами, только раньше срока.
local function quarry(w: ALife.World): { [string]: boolean }
	local wanted: { [string]: boolean } = {}
	for _, s in PlayerService.all() do
		if not s.loaded then
			continue
		end
		for _, q in QuestService.quarry(s) do
			local match = matcher(q.target)
			local left = AIService.population(match)
			for _, sq in w.squads do
				if not sq.online and match(sq.def.archetype, sq.def.faction) then
					left += sq.size
				end
			end
			if left < q.left then
				if q.trophy then
					wanted[q.target] = true
				else
					QuestService.credit(s, q, q.left - left)
				end
			end
		end
	end
	return wanted
end

-- Регионы, у середины которых сейчас игрок.
local function crowded(w: ALife.World): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for id, r in w.graph do
		if nearestPlayer(Vector3.new(r.x, r.y, r.z)) < C.NewcomersDistance then
			out[id] = true
		end
	end
	return out
end

local lastPhase = "Calm"

local function tick(w: ALife.World, dt: number)
	local phase = WorldEventService.emissionPhase()
	local surge = lastPhase == "Active" and phase ~= "Active"
	lastPhase = phase
	local events = ALife.step(w, dt, {
		hour = Lighting.ClockTime,
		emission = phase,
		gate = AIService.gateKeeper(),
		surge = surge,
		avoid = crowded(w),
		wanted = quarry(w),
	})
	if surge then
		RadioService.say(
			"Выброс выгнал мутантов из глубины Зоны. Занимают пустые логова",
			true
		)
	end
	settle(w, dt)
	warTick(w, dt)
	jobTick(w, dt)
	census(w, events)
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
	local deal: string? = nil
	for _, e in events do
		if e.kind == "Traded" then
			local name = trade(w, e)
			local faction, region = Factions.get(e.faction), w.graph[e.region]
			if name and faction and region and (e.finds or 0) > 0 then
				deal = ("%s — отряд «%s» сдал находки. Торговец: %s"):format(
					region.name,
					faction.name,
					name
				)
			end
		end
	end
	news(events, deal)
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
	end, TraderService.markets())
	leftovers = if s then ALife.restore(w, s.profile.alife) else {}
	points = War.new(available, if s then s.profile.points else nil)
	for _, p in points do
		local garrison: AIService.Garrison? = garrisons[p.def.id]
		local archetype = Npcs.get(Points.troop(p.owner) or "")
		if garrison and archetype then
			garrison.restore(p.owner, archetype)
		end
	end
	AIService.populate(if s then s.profile.nests else nil)
	local known = if s then People.sanitize(s.profile.people) else nil
	people = known or People.new(crews(w), roll)
	People.reconcile(people, crews(w), roll) -- в старых сохранениях имён нет, а число бойцов есть
	standDown(w)
	nextOffensive = os.clock() + Config.War.OffensiveFirst
	endErrand()
	nextErrand = os.clock() + Config.Jobs.First
	w.fronts = War.fronts(points)
	world = w
	syncWar()
	RatingService.refresh()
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
		table.insert(
			lines,
			("%s x%d %s/%s %s припасы %d%% находок %d%s"):format(
				id,
				sq.size,
				sq.state,
				sq.goal,
				route,
				sq.supplies * 100,
				sq.finds,
				if sq.online then " [online]" else ""
			)
		)
	end
	for _, p in points do
		table.insert(
			lines,
			("%s: %s, бойцов %d%s"):format(
				p.def.name,
				p.owner,
				p.guard,
				if p.taker then (", занимает %s %d%%"):format(p.taker, p.progress * 100) else ""
			)
		)
	end
	if errand then
		table.insert(
			lines,
			("дело: %s, %s, %s→%s, %s"):format(errand.kind, errand.squad, errand.from, errand.to, errand.stage)
		)
	end
	local alive, places = AIService.census()
	table.insert(lines, ("на точках карты живых %d из %d"):format(alive, places))
	local thin: { string } = {}
	for id, left in AIService.nests() do
		table.insert(thin, id .. "=" .. left)
	end
	table.sort(thin)
	table.insert(lines, "поредели: " .. table.concat(thin, ", "))
	return table.concat(lines, "\n")
end

-- Отладка (/war): начать наступление сейчас.
function ALifeService.offensive(): boolean
	local w = world
	if w == nil then
		return false
	end
	standDown(w)
	return attack(w)
end

-- Отладка (/job вид): послать отряд на дело сейчас.
function ALifeService.job(kind: string): boolean
	local w = world
	if w == nil then
		return false
	end
	if errand then
		w.squads[errand.squad].order = nil
		endErrand()
	end
	return startErrand(w, if (Jobs.defs :: any)[kind] then kind :: any else nil)
end

-- Кто держит точки и кто на кого идёт: об этом говорят у костров.
function ALifeService.rumours(): { owner: string?, place: string?, best: string?, job: { [string]: string }? }
	local job: { [string]: string }? = nil
	if errand and world then
		job = jobWords(world, errand);
		(job :: any).job = Jobs.defs[errand.kind].talk
	end
	local p = if #points > 0 then points[rng:NextInteger(1, #points)] else nil
	local best: People.Person? = nil
	for _, person in people.list do
		if best == nil or person.score > best.score then
			best = person
		end
	end
	return {
		owner = if p then factionName(p.owner) else nil,
		place = if p then p.def.name else nil,
		best = if best then best.name else nil,
		job = job,
	}
end

-- Поставить отряд в регион с находками и запасом (/squad, только отладка).
function ALifeService.place(id: string, region: string, finds: number, supplies: number): boolean
	local w = world
	local sq = if w then w.squads[id] else nil
	if w == nil or sq == nil or w.graph[region] == nil then
		return false
	end
	if sq.online and sq.region == region and sq.to == nil then
		sq.finds, sq.supplies = finds, supplies -- отряд уже на месте: меняется только рюкзак
		return true
	elseif sq.online then
		goOffline(sq)
	end
	sq.size, sq.region, sq.to, sq.progress = sq.def.size, region, nil, 0
	sq.state, sq.timer = "Patrol", C.StayMax
	sq.finds, sq.supplies = finds, supplies
	return true
end

-- Отладка: истребить вид целиком, вместе с отрядами в пути.
function ALifeService.cull(target: string): number
	local w = world
	if w == nil then
		return 0
	end
	local match = matcher(target)
	local n = AIService.cull(match)
	for _, sq in w.squads do
		if not sq.online and match(sq.def.archetype, sq.def.faction) then
			n += sq.size
			sq.size = 0
		end
	end
	return n
end

local function warSnapshot(): Types.WarSnapshot
	local out: { Types.PointView } = {}
	for _, p in points do
		table.insert(
			out,
			{ id = p.def.id, name = p.def.name, x = p.def.x, z = p.def.z, owner = p.owner, taker = p.taker }
		)
	end
	return { points = out, sides = if world then War.sides(points, world) else {} }
end

function ALifeService.init()
	AIService.known = function(name)
		return People.find(people, name) ~= nil
	end
	RatingService.people = function()
		return if world then people else nil
	end
	AIService.Perished:Connect(mourn)
	AIService.NpcKilled:Connect(function(killer, _, faction, position)
		local e, w = errand, world
		if e and w and killer then
			local sq = w.squads[e.squad]
			if
				Factions.relation(faction, sq.def.faction) < 0
				and (squadPosition(w, sq) - position).Magnitude < Config.Jobs.HelpRange
			then
				helped = true
			end
		end
		local plan = offensive
		local def = if plan and killer then Points.get(plan.point) else nil
		if def and (Vector3.new(def.x, def.y, def.z) - position).Magnitude < Config.War.OffensiveNear then
			slain[faction] = (slain[faction] or 0) + 1
		end
	end)
	QuestService.trails = function(target)
		local out: { Vector3 } = {}
		local w = world
		if w then
			local match = matcher(target)
			for _, sq in w.squads do
				if sq.size > 0 and match(sq.def.archetype, sq.def.faction) then
					table.insert(out, squadPosition(w, sq))
				end
			end
		end
		return out
	end
	PlayerService.registerSnapshot("War", "WarSync", warSnapshot, 0.5)
	PlayerService.Loaded:Connect(claim)
	PlayerService.Reset:Connect(function(s)
		if s == owner and world then
			rebuild(s) -- новая игра или загрузка: отряды, точки и логова оттуда же
		end
	end)
	-- игра одиночная: Зона хранится в профиле игрока. Снимок берётся в момент сохранения.
	PlayerService.onBeforeSave(function(s)
		if world and s == owner then
			s.profile.alife = ALife.merge(world, leftovers)
			s.profile.nests = AIService.nests()
			s.profile.people = People.save(people)
			local kept: War.Saved = s.profile.points or {}
			for id, holder in War.save(points) do
				kept[id] = holder
			end
			s.profile.points = kept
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
	findCamps()
	for _, def in Points.all() do
		local garrison = if available[def.region]
			then AIService.garrison(Vector3.new(def.x, def.y, def.z), Config.War.Radius)
			else nil
		if garrison then
			garrisons[def.id] = garrison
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
