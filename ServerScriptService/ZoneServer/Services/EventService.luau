--!strict
-- События Зоны (Data/Events): выбирает время и место (Core/Director), ставит людей, зверей и груз, раздаёт награды.
-- Участники появляются, когда игрок подошёл: издалека их всё равно не видно, а предел NPC не резиновый.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Tags = require(Shared.Tags)

local Events = require(ServerStorage.ZoneServer.Data.Events)
local Regions = require(ServerStorage.ZoneServer.Data.Regions)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)
local Director = require(ServerStorage.ZoneServer.Core.Director)
local Night = require(ServerStorage.ZoneServer.Core.Night)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local AIService = require(script.Parent.AIService)
local FactionService = require(script.Parent.FactionService)
local LootService = require(script.Parent.LootService)
local AnomalyService = require(script.Parent.AnomalyService)
local WorldEventService = require(script.Parent.WorldEventService)
local RatingService = require(script.Parent.RatingService)
local RadioService = require(script.Parent.RadioService)

type Session = PlayerService.Session
type Npc = AIService.Npc

local EventService = {}

local C = Config.Events
-- Здесь не дерутся: в деревне живут новички, а на базе любого чужого сразу расстреляет охрана.
local CALM: { [string]: boolean } = { drifters_camp = true, military_base = true }
local PACK: { [string]: boolean } = { mut_howler = true, mut_gnawer = true }

type Live = {
	key: string,
	def: Events.EventDef,
	spot: Director.Spot?,
	at: Vector3?,
	endsAt: number, -- os.clock
	awake: boolean, -- участники на месте
	friends: { Npc },
	foes: { Npc },
	finds: { Instance }, -- артефакты всплеска
	props: { Instance }, -- обломки
	chased: Session?, -- за кем охотятся
	over: number?, -- когда всё решилось: дальше только уборка
}

local rng = Random.new()
local live: { Live } = {}
local last: { [string]: number } = {}
local previous: string? = nil
local serial = 0
local nextAt = math.huge

local function roll(): number
	return rng:NextNumber()
end

-- ============================================================ места

local function spots(def: Events.EventDef): { Director.Spot }
	local out: { Director.Spot } = {}
	if def.sites then
		for _, site in def.sites do
			local r = Regions.get(site.region)
			table.insert(out, {
				name = site.name,
				region = site.region,
				tier = if r then r.tier else 0,
				x = site.x,
				y = site.y,
				z = site.z,
			})
		end
		return out
	end
	for _, inst in Markers.all(Tags.EventPoint) do
		local at = Markers.position(inst)
		local r = Regions.get(Markers.str(inst, "RegionId", "") or "")
		local peaceful = def.kind == "Drop" or def.kind == "Surge"
		if at and r and (peaceful or not CALM[r.id]) then -- места без региона (автопарк) заняты заданиями
			table.insert(out, { name = r.name, region = r.id, tier = r.tier, x = at.X, y = at.Y, z = at.Z })
		end
	end
	return out
end

local function busy(): { Director.Spot }
	local out: { Director.Spot } = {}
	for _, e in live do
		if e.spot then
			table.insert(out, e.spot)
		end
	end
	return out
end

local function nearest(at: Vector3): (Session?, number)
	local best: Session?, dist = nil, math.huge
	for player, s in PlayerService.all() do
		local root = s.root
		if root and PlayerService.alive(player) then
			local d = (root.Position - at).Magnitude
			if d < dist then
				best, dist = s, d
			end
		end
	end
	return best, dist
end

-- ============================================================ участники

local function standing(list: { Npc }): number
	local n = 0
	for _, npc in list do
		if npc.alive then
			n += 1
		end
	end
	return n
end

local function crew(sides: { Events.Side }, center: Vector3, spread: number): { Npc }
	local out: { Npc } = {}
	for _, side in sides do
		local archetype = Npcs.get(side.archetype)
		if archetype == nil then
			continue
		end
		for _ = 1, side.count do
			local angle = roll() * math.pi * 2
			local npc = AIService.spawn(
				archetype,
				center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (spread * (0.4 + 0.6 * roll())),
				{ faction = side.faction, radius = 16, fromSky = true }
			)
			if npc then
				table.insert(out, npc)
			end
		end
	end
	return out
end

local function pick<T>(list: { T }?): T?
	return if list and #list > 0 then list[rng:NextInteger(1, #list)] else nil
end

-- Обломки вертолёта: копия того, что стоит на военной базе (scripts/studio/crashed_mi24.luau).
-- Нос модели смотрит в -Z, точка отсчёта на земле под винтом. Возвращает место по обе стороны корпуса, где лежит груз.
local function wreck(e: Live, at: Vector3): { Vector3 }
	local world = Workspace:FindFirstChild("ZoneWorld")
	local source = if world then world:FindFirstChild("WreckedMi8_Helicopter", true) else nil
	local skin = if source then source:FindFirstChild("Skin") else nil
	if skin == nil or not skin:IsA("Model") then
		return { at }
	end
	local ground = Markers.ground(at)
	local turn = CFrame.new(ground) * CFrame.Angles(0, roll() * math.pi * 2, 0)
	-- корпус ложится по уклону земли: от носа до ниш колёс и от борта до борта
	local function height(x: number, z: number): number
		return math.clamp(Markers.ground((turn * CFrame.new(x, 0, z)).Position).Y - ground.Y, -5, 5)
	end
	local nose, back = height(0, -17), height(0, 9)
	local tilt = math.clamp(math.atan2(height(7, -4) - height(-7, -4), 14), -0.2, 0.2)
	local model = skin:Clone()
	model.Name = "EventWreck"
	model:PivotTo(
		turn
			* CFrame.new(0, nose + (back - nose) * 17 / 26 - C.WreckSink, 0)
			* CFrame.Angles(math.atan2(nose - back, 26), 0, tilt)
	)
	-- место огня: издалека корпус у клиента ещё не подгружен, а дым уже должен быть виден
	model:SetAttribute("Fire", (model:GetPivot() * CFrame.new(0, 7, 1)).Position)
	model:AddTag(Tags.EventWreck) -- дым и огонь рисует клиент
	table.insert(e.props, model)
	-- груз ложится раньше корпуса, иначе ящики окажутся на винте
	task.defer(function()
		model.Parent = Workspace
	end)
	return { (turn * CFrame.new(14, 0, 5)).Position, (turn * CFrame.new(-14, 0, -6)).Position }
end

local function stash(e: Live, at: Vector3, label: string)
	local tableName = e.def.loot
	if tableName then
		local drops = LootService.roll(tableName) -- деньги дают только задания
		LootService.createStash(at, drops, 0, { kind = "Supply", label = label, lifetime = 10 * 60 })
	end
end

-- Игрок рядом: расставить всех по местам.
local function wake(e: Live, at: Vector3)
	e.awake = true
	local def = e.def
	local foes = pick(def.foes)
	if def.kind == "Clash" then
		e.friends = crew(def.friends or {}, at, 8)
		if foes then
			local angle = roll() * math.pi * 2
			e.foes = crew(foes, at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 38, 10)
		end
	elseif def.kind == "Raid" and foes then
		local angle = roll() * math.pi * 2
		e.foes = crew(foes, at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 75, 12)
		for _, npc in e.foes do
			npc.home = at
			npc.goal = nil
		end
	elseif def.kind == "Drop" or def.kind == "Surge" then
		if foes and roll() < (def.rivals or 0) then
			e.foes = crew(foes, at, 16)
		end
	elseif foes then
		e.foes = crew(foes, at, 16)
	end
end

local function dismiss(e: Live)
	for _, list in { e.friends, e.foes } do
		for _, npc in list do
			if npc.alive then
				AIService.despawn(npc)
			end
		end
	end
	for _, inst in e.props do
		inst:Destroy()
	end
	for _, inst in e.finds do
		inst:Destroy()
	end
end

-- ============================================================ развязка

-- Пока идёт событие, свои ли там ещё есть. У налёта это жильцы самого поста.
local function defended(e: Live, at: Vector3): boolean
	if e.def.kind == "Clash" then
		return standing(e.friends) > 0
	end
	for _, npc in AIService.all() do
		if npc.alive and npc.faction == "Drifters" and (npc.root.Position - at).Magnitude < 60 then
			return true
		end
	end
	return false
end

local function reward(e: Live, s: Session)
	local def = e.def
	RatingService.add(s, def.score)
	local reputation: { [string]: number } = def.reputation or {}
	for faction, delta in reputation do
		FactionService.change(s, faction, delta)
	end
	FactionService.deed(s, def.deed or 0)
	if def.gift then
		local left, got = LootService.transfer(s, (LootService.roll(def.gift)), 0)
		if got ~= "" then
			PlayerService.notify(s.player, "Success", "Вам отдали: " .. got, 7)
		end
		if #left > 0 and s.root then
			LootService.createStash(s.root.Position, left, 0, { kind = "Drop", lifetime = 10 * 60 })
		end
	end
end

local function finish(e: Live, won: boolean)
	if e.over then
		return
	end
	e.over = os.clock()
	RadioService.drop(e.key)
	local def = e.def
	local helped = false
	if won then
		for player, s in PlayerService.all() do
			local root = s.root
			local here = e.at == nil or (root ~= nil and (root.Position - e.at).Magnitude < C.HelpRange)
			if here and PlayerService.alive(player) then
				helped = true
				reward(e, s)
			end
		end
	end
	if won and def.kind == "Lair" and e.at then
		stash(e, e.at, "Рюкзак погибшего")
	end
	local text = if won then def.done else def.failed
	if text == nil then
		return
	end
	if helped then
		for _, s in PlayerService.all() do
			PlayerService.notify(s.player, "Success", text, 7)
		end
	else
		RadioService.say(if e.spot then e.spot.name .. ": " .. text else text)
	end
end

-- ============================================================ начало

local function begin(def: Events.EventDef, spot: Director.Spot?, at: Vector3?, target: Session?): Live
	serial += 1
	local e: Live = {
		key = def.id .. serial,
		def = def,
		spot = spot,
		at = at,
		endsAt = os.clock() + def.life,
		awake = false,
		friends = {},
		foes = {},
		finds = {},
		props = {},
		chased = target,
		over = nil,
	}
	table.insert(live, e)
	last[def.id] = os.clock()
	previous = def.id
	return e
end

local function announce(e: Live)
	local def, spot, at = e.def, e.spot, e.at
	local text = if spot then def.text:format(spot.name) else def.text
	RadioService.put({
		id = e.key,
		title = def.title,
		text = (if spot then spot.name .. ". " else "") .. def.hint,
		glyph = def.glyph,
		x = if at then at.X else nil,
		z = if at then at.Z else nil,
		endsAt = Workspace:GetServerTimeNow() + def.life,
		danger = def.foes ~= nil or def.kind == "Pack",
	})
	RadioService.say(text, true)
end

-- Можно ли сейчас отвлекать игрока от его дел.
local function exposed(s: Session): boolean
	return not s.inSafeZone and not s.inShelter and s.root ~= nil and (s.root :: BasePart).Position.Y > -30
end

-- Начать событие. force — место не важно, лишь бы было (отладка). false: сейчас негде или не с кем.
function EventService.launch(def: Events.EventDef, s: Session, force: boolean?): boolean
	local root = s.root
	if root == nil then
		return false
	end
	local here = root.Position
	if def.kind == "Pack" then
		if not exposed(s) then
			return false
		end
		local pack = AIService.hunt(PACK, here, 60, Config.Night.HuntFar, 5, def.life)
		if #pack == 0 then
			return false
		end
		local e = begin(def, nil, pack[1].root.Position, s)
		e.awake = true
		e.foes = pack
		announce(e)
		return true
	elseif def.kind == "Hunters" then
		if not exposed(s) or not FactionService.isHostile(s, "Scavengers") then
			return false
		end
		local angle = roll() * math.pi * 2
		local from = here + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(130, 170)
		local e = begin(def, nil, nil, s)
		e.awake = true
		e.foes = crew(pick(def.foes) or {}, from, 10)
		if #e.foes == 0 then
			table.remove(live, table.find(live, e) :: number)
			return false
		end
		announce(e)
		return true
	end
	local score = if force then math.huge else s.profile.rating
	local spot = Director.place(def, spots(def), here.X, here.Z, score, busy(), roll)
	if spot == nil then
		return false
	end
	local at = Vector3.new(spot.x, spot.y, spot.z)
	if def.kind == "Surge" then
		local center, finds = AnomalyService.surge(at, rng:NextInteger(2, 3))
		if center == nil or #finds == 0 then
			return false
		end
		local e = begin(def, spot, center, nil)
		e.finds = finds
		announce(e)
		return true
	end
	local e = begin(def, spot, at, nil)
	if def.kind == "Drop" then
		stash(e, at, "Сброшенный контейнер")
	elseif def.kind == "Crash" then
		for _, place in wreck(e, at) do
			stash(e, place, "Ящик с вертолёта")
		end
	end
	announce(e)
	return true
end

-- Отладка: /event id.
function EventService.force(id: string, s: Session): boolean
	local def = Events.get(id)
	return def ~= nil and EventService.launch(def, s, true)
end

-- ============================================================ ход события

local function taken(e: Live): (number, number)
	local left = 0
	for _, inst in e.finds do
		if inst.Parent then
			left += 1
		end
	end
	return #e.finds - left, left
end

local function step(e: Live, now: number): boolean -- true: событие можно забыть
	local at = e.at
	local s, distance = nil :: Session?, math.huge
	if at then
		s, distance = nearest(at)
	end
	if e.over then
		-- уцелевшие стоят ещё немного и уходят, когда на них не смотрят
		if now - e.over < C.Linger or (distance < C.WakeRange and now - e.over < 10 * 60) then
			return false
		end
		dismiss(e)
		return true
	end
	local kind = e.def.kind
	if kind == "Pack" then
		if now >= e.endsAt or standing(e.foes) == 0 then
			finish(e, standing(e.foes) == 0)
			e.foes = {} -- это жители карты: дальше они живут сами
		end
		return false
	elseif kind == "Hunters" then
		local prey = e.chased
		local root = if prey and PlayerService.alive(prey.player) then prey.root else nil
		if standing(e.foes) == 0 then
			finish(e, true)
		elseif now >= e.endsAt or root == nil then
			finish(e, false)
			dismiss(e)
		elseif prey then
			for _, npc in e.foes do
				if npc.alive and npc.target == nil and npc.foe == nil then
					AIService.sic(npc, prey.player, (root :: BasePart).Position)
				end
			end
		end
		return false
	end
	if at == nil then
		return true
	end
	if not e.awake then
		if distance < C.WakeRange and s then
			wake(e, at)
		elseif now >= e.endsAt then
			finish(e, false)
			if kind ~= "Drop" then
				dismiss(e)
			end
			return kind == "Drop"
		end
		return false
	end
	if distance > C.LeaveRange then
		finish(e, false)
		dismiss(e)
		return true
	end
	local foes = standing(e.foes)
	if kind == "Clash" or kind == "Raid" then
		if not defended(e, at) then
			finish(e, false)
		elseif foes == 0 then
			finish(e, true)
		end
	elseif kind == "Lair" or kind == "Crash" then
		if foes == 0 then
			finish(e, true)
		end
	elseif kind == "Surge" then
		local got, left = taken(e)
		if left == 0 or (now >= e.endsAt and got > 0) then
			finish(e, true)
		end
	elseif kind == "Drop" and now >= e.endsAt then
		finish(e, true)
	end
	-- срок вышел, но бой, в который ввязался игрок, доводится до конца
	if e.over == nil and now >= e.endsAt and (kind == "Surge" or distance > C.HelpRange) then
		finish(e, false)
	end
	return false
end

local function owner(): Session?
	for player, s in PlayerService.all() do
		if PlayerService.alive(player) and s.held == nil then
			return s
		end
	end
	return nil
end

local function plan(now: number)
	local s = owner()
	local quiet = WorldEventService.quiet
	if s == nil or WorldEventService.emissionPhase() ~= "Calm" or (quiet and quiet()) then
		nextAt = now + 30
		return
	end
	local running: { [string]: boolean } = {}
	local n = 0
	for _, e in live do
		if e.over == nil then
			running[e.def.kind] = true
			n += 1
		end
	end
	if n >= C.Most then
		nextAt = now + 30
		return
	end
	local situation: Director.Situation = {
		now = now,
		night = Night.is(Lighting.ClockTime),
		score = s.profile.rating,
		completed = s.profile.quests.completed,
		last = last,
		previous = previous,
		running = running,
	}
	-- выпавшему событию может не найтись места: тогда следующее
	for _ = 1, 4 do
		local def = Director.choose(Events.all(), situation, roll)
		if def == nil then
			break
		end
		if EventService.launch(def, s) then
			nextAt = now + rng:NextNumber(C.IntervalMin, C.IntervalMax)
			return
		end
		running[def.kind] = true
	end
	nextAt = now + 60
end

local function clear()
	for _, e in live do
		if e.def.kind ~= "Pack" then
			dismiss(e)
		end
	end
	table.clear(live)
	table.clear(last)
	previous = nil
	RadioService.clear()
	nextAt = os.clock() + C.First
end

-- Идёт ли что-то прямо сейчас: об этом говорят у костров.
function EventService.current(): { Events.EventDef }
	local out: { Events.EventDef } = {}
	for _, e in live do
		if e.over == nil then
			table.insert(out, e.def)
		end
	end
	return out
end

function EventService.init()
	PlayerService.Loaded:Connect(function()
		nextAt = math.min(nextAt, os.clock() + C.First)
	end)
	PlayerService.Reset:Connect(clear)
end

function EventService.start()
	if not C.Enabled then
		return
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = (pcall :: any)(function()
				local now = os.clock()
				for i = #live, 1, -1 do
					if step(live[i], now) then
						RadioService.drop(live[i].key)
						table.remove(live, i)
					end
				end
				if now >= nextAt then
					plan(now)
				end
			end)
			if not ok then
				warn("[Zone] event error: " .. tostring(err))
			end
		end
	end)
end

return EventService
