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
	local camping = sq.state == "Rest" and campOf(w, sq) ~= nil
	for _, npc in list do
		npc.home = home
		if camping and not npc.camping then
			npc.nextRestAt = 0
		end
		npc.camping = camping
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

local function tell(text: string)
	lastNews = os.clock()
	for _, s in PlayerService.all() do
		if s.loaded then
			PlayerService.notify(s.player, "Radio", text, 7)
		end
	end
end

local function news(events: { ALife.Event }, deal: string?)
	if os.clock() - lastNews < C.NewsInterval then
		return
	end
	for _, e in events do
		if e.enemy and (e.kind == "Wiped" or e.kind == "Skirmish") then
			local w = world :: ALife.World
			local loser, winner = Factions.get(e.faction), Factions.get(e.enemy)
			local region = w.graph[e.region]
			if loser and winner and region then
				local text = if e.kind == "Wiped"
					then "Радиоперехват: %s — отряд «%s» уничтожен, противник: «%s»"
					else "Радиоперехват: %s — бой. Потери несёт отряд «%s», противник: «%s»"
				tell(text:format(region.name, loser.name, winner.name))
				return
			end
		end
	end
	if deal then
		tell(deal)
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
			if e.byPlayer then
				for _, s in PlayerService.all() do
					if held[e.point] then
						FactionService.change(s, e.faction, Config.War.PlayerReputation)
						PlayerService.notify(
							s.player,
							"Success",
							("%s теперь за бродягами. Смена уже идёт"):format(def.name),
							7
						)
					end
				end
			else
				tell(
					("Радиоперехват: «%s» выбили «%s» с точки: %s"):format(
						faction.name,
						from.name,
						def.name
					)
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
		if ALife.spare(sq) <= 0 or rng:NextNumber() >= chance then
			continue
		end
		local list = free or AIService.vacancies()
		free = list
		for i, v in list do
			local fits = if v.human then v.faction == sq.def.faction else v.archetype == sq.def.archetype
			if fits and regionFor(w, v) == sq.region and AIService.settle(v.id) then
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
		tell(
			"Радиоперехват: выброс выгнал мутантов из глубины Зоны. Занимают пустые логова"
		)
	end
	settle(w, dt)
	warTick(w, dt)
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
				deal = ("Радиоперехват: %s — отряд «%s» сдал находки. Торговец: %s"):format(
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
	w.fronts = War.fronts(points)
	world = w
	syncWar()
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
			("%s x%d %s %s припасы %d%% находок %d%s"):format(
				id,
				sq.size,
				sq.state,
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

local KINDS: { [string]: string } = {
	mut_gnawer = "грызуны",
	mut_howler = "псы",
	mut_bloater = "пузыри",
	mut_tusker = "секачи",
	mut_crawler = "ползуны",
	mut_shade = "кровососы",
	mut_puppeteer = "кукловоды",
	mut_behemoth = "бегемоты",
	zombie = "зомбированные",
	deserter = "дезертиры",
}

-- string.lower не знает кириллицы
local FOLK: { [string]: string } = {
	Drifters = "бродяги",
	Garrison = "солдаты Гарнизона",
	Bulwark = "бойцы Заслона",
	Researchers = "учёные",
	Scavengers = "падальщики",
	Choir = "люди Хора",
	Mutants = "мутанты",
}

-- Что люди рассказывают о Зоне: правда, прямо из симуляции. seed выбирает, с чего начать.
function ALifeService.rumours(seed: number, most: number): { string }
	local w = world
	if w == nil then
		return {}
	end
	local all: { string } = {}
	for _, id in w.order do
		local sq = w.squads[id]
		local region = w.graph[sq.region]
		if region == nil then
			continue
		end
		local beasts = KINDS[sq.def.archetype]
		local faction = Factions.get(sq.def.faction)
		local who = beasts or (if faction then FOLK[faction.id] else "люди")
		local next_ = if sq.to then w.graph[sq.to] else nil
		if sq.size <= 0 then
			if not beasts then
				table.insert(
					all,
					("%s: целый отряд полёг. Пока новые соберутся, долго ждать."):format(
						if faction then faction.name else "Люди"
					)
				)
			end
		elseif next_ then
			table.insert(
				all,
				("Видели на тропе: %s, голов %d. Шли так: %s, дальше %s."):format(
					who,
					sq.size,
					region.name,
					next_.name
				)
			)
		elseif beasts then
			table.insert(
				all,
				("%s. Там сейчас %s, штук %d. Идёшь туда — заряди ствол заранее."):format(
					region.name,
					who,
					sq.size
				)
			)
		else
			table.insert(
				all,
				("%s. Там сейчас стоят %s, человек %d."):format(region.name, who, sq.size)
			)
		end
	end
	for _, p in points do
		local owner = Factions.get(p.owner)
		if p.taker then
			local taker = Factions.get(p.taker)
			table.insert(
				all,
				("Слышал стрельбу? %s: туда лезут %s. Чем кончится, не знаю."):format(
					p.def.name,
					if taker then FOLK[taker.id] else "чужие"
				)
			)
		elseif owner then
			table.insert(all, ("%s. Точку держат %s."):format(p.def.name, FOLK[owner.id]))
		end
	end
	local out: { string } = {}
	local step = 7
	while #all > 0 and #out < most do
		table.insert(out, table.remove(all, seed % #all + 1) :: string)
		seed += step
	end
	return out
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
	return { points = out }
end

function ALifeService.init()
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
