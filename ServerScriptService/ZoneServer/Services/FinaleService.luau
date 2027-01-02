--!strict
-- Концовки. Канонический финал: разговор за пультом, бой с О-Сознанием по всей ЧАЭС, капсулы и последняя сцена.
-- Ещё шесть не требуют боя: согласиться у пульта (joined) или загадать желание Монолиту (Core/Wish).
-- Шаг финала берётся из журнала (Core/Finale). Порталы ведут друг в друга, из них же выходят бойцы.
-- Перед любой из них пишется слепок «finale»: после сцены игрок снова стоит там, где решал, и может выбрать иначе.
-- Кроме отказа: О-Сознания больше нет, капсулы остаются разбитыми, игра идёт дальше из лагеря.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local Finale = require(ServerStorage.ZoneServer.Core.Finale)
local Wish = require(ServerStorage.ZoneServer.Core.Wish)
local Dialog = require(ServerStorage.ZoneServer.Core.Dialog)
local Dialogs = require(ServerStorage.ZoneServer.Data.Dialogs)
local Endings = require(ServerStorage.ZoneServer.Data.Endings)
local Leaders = require(ServerStorage.ZoneServer.Data.Leaders)
local Lines = require(ServerStorage.ZoneServer.Data.FinaleLines)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)
local Quests = require(ServerStorage.ZoneServer.Data.Quests)
local Traders = require(ServerStorage.ZoneServer.Data.Traders)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local Net = require(Lib.Net)
local AIService = require(script.Parent.AIService)
local CombatService = require(script.Parent.CombatService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local FactionService = require(script.Parent.FactionService)
local PlayerService = require(script.Parent.PlayerService)
local QuestService = require(script.Parent.QuestService)
local RespawnService = require(script.Parent.RespawnService)
local SaveService = require(script.Parent.SaveService)
local ThrowService = require(script.Parent.ThrowService)
local TraderService = require(script.Parent.TraderService)
local WorldEventService = require(script.Parent.WorldEventService)

type Session = PlayerService.Session
type Capsule = { inst: Model, order: number, whole: Instance?, broken: Instance?, health: number, at: Vector3 }

local FinaleService = {}

local C = Config.Finale
local HALL = "choir_capsules"
local rng = Random.new()

local foes: { [AIService.Npc]: number } = {} -- боец и с какого времени он далеко от игрока
local allies: { [AIService.Npc]: number } = {} -- бродяга, пришедший на помощь, и когда он последний раз был рядом
local sent: { [number]: boolean } = {} -- на каких участках помощь уже пришла
local calledAt: { [AIService.Npc]: number } = setmetatable({}, { __mode = "k" }) :: any -- когда ему указали на игрока: сам он его ещё не видел
local capsules: { Capsule } = {}
local shown = -1 -- сколько капсул сейчас разбито на карте
local nextFoe = 0
local steppedAt = 0 -- последний переход: из портала не возвращает обратно в тот же миг
local ending: { [Player]: boolean } = {}
local replaying = false -- каноничная концовка показывает расстрел капсул заново: пока она идёт, они снова целы

local function quest(): Types.QuestDef
	return Quests.get(Finale.Quest) :: Types.QuestDef
end

-- Места одной роли по порядку. Перёд детали смотрит туда, куда из портала выходят.
local function points(role: string): { BasePart }
	local out: { BasePart } = {}
	for _, inst in Markers.all(Tags.FinalePoint) do
		if inst:IsA("BasePart") and Markers.str(inst, "Role") == role then
			table.insert(out, inst)
		end
	end
	table.sort(out, function(a, b)
		return Markers.num(a, "Order", 0) < Markers.num(b, "Order", 0)
	end)
	return out
end

-- Поле боя — вокруг порталов: регион ЧАЭС уже двора станции, за его краем бой обрывался.
local function onYard(at: Vector3): boolean
	if at.Y < 0 then
		return false
	end
	for _, inst in points("Portal") do
		if (inst.Position - at).Magnitude < C.YardReach then
			return true
		end
	end
	return false
end

local function setOpen(list: { BasePart }, open: boolean)
	for _, inst in list do
		if (inst:GetAttribute("Open") == true) ~= open then
			inst:SetAttribute("Open", open)
		end
	end
end

-- Клиент показывает вспышку в портале, через который кто-то прошёл.
local function pulse(inst: BasePart)
	inst:SetAttribute("Pulse", workspace:GetServerTimeNow())
end

local function outOf(inst: BasePart): CFrame
	local at = inst.CFrame
	local flat = at.LookVector * Vector3.new(1, 0, 1)
	local spot = at.Position + flat.Unit * C.StepOut
	local floor = Markers.below(spot, { workspace:FindFirstChild("ZoneNpcs") }) or spot
	local base = floor + Vector3.new(0, 4, 0)
	return CFrame.lookAt(base, base + flat)
end

local function clearFoes()
	for npc in table.clone(foes) do
		npc.onRemoved = nil
		AIService.despawn(npc)
	end
	table.clear(foes)
end

local function clearAllies()
	for npc in table.clone(allies) do
		npc.onRemoved = nil
		AIService.despawn(npc)
	end
	table.clear(allies)
	table.clear(sent)
end

-- ============================================================ капсулы

local function show(c: Capsule, whole: boolean)
	if c.whole then
		c.whole.Parent = if whole then c.inst else nil
	end
	if c.broken then
		c.broken.Parent = if whole then nil else c.inst
	end
	c.inst:SetAttribute("Broken", not whole)
	c.health = C.CapsuleHealth
end

-- После загрузки разбитыми считаются первые по порядку: важно число, а не место.
local function setBroken(count: number)
	if shown == count then
		return
	end
	local have = 0
	for _, c in capsules do
		if c.inst:GetAttribute("Broken") == true then
			have += 1
		end
	end
	if have ~= count then
		for i, c in capsules do
			show(c, i > count)
		end
	end
	shown = count
end

local function strike(s: Session, c: Capsule, damage: number)
	if c.inst:GetAttribute("Broken") == true or Finale.stage(s.profile.quests, quest()) ~= "Capsules" then
		return
	end
	c.health -= damage
	c.inst:SetAttribute("Struck", workspace:GetServerTimeNow())
	if c.health > 0 then
		return
	end
	show(c, false)
	shown += 1
	QuestService.recordEvent(s, Finale.Capsules)
	local line = Lines.capsules[shown]
	if line then
		PlayerService.notify(s.player, "Radio", line, 7)
	end
end

local function capsuleOf(part: Instance): Capsule?
	for _, c in capsules do
		if part:IsDescendantOf(c.inst) then
			return c
		end
	end
	return nil
end

-- ============================================================ пульт и Монолит

local function view(voice: string, node: string, log: Types.QuestLog): Types.DialogView
	local tree = Dialogs.get(voice) :: Dialog.Tree
	local text, choices = Dialog.view(tree, node, log)
	return {
		giverId = voice,
		name = Traders.displayName(voice),
		faction = "Choir",
		greeting = text,
		choices = choices,
		questOffers = {},
		questTurnIns = {},
		questActive = {},
	}
end

-- У пульта говорят с теми, кто дошёл до него по заданию, сколько бы раз игрок ни возвращался.
local function console(s: Session, at: Vector3): boolean
	local log = s.profile.quests
	if Finale.over(log) then
		PlayerService.notify(
			s.player,
			"Info",
			"Пульт обесточен. С той стороны больше никого нет"
		)
		return true
	end
	if not QuestService.did(s, Finale.Console) or log.active[Finale.Quest] then
		return false
	end
	s.interaction = { kind = "Dialog", id = Finale.Voice, position = at, node = "root" }
	Net.send(s.player, "DialogOpen", view(Finale.Voice, "root", log))
	return true
end

-- Монолит отвечает любому, кто до него дошёл. Пока над станцией идёт бой, он молчит.
local function stone(s: Session, at: Vector3): boolean
	local log = s.profile.quests
	if log.active[Finale.Quest] or Finale.over(log) then
		PlayerService.notify(s.player, "Info", "Камень молчит")
		return true
	end
	s.interaction = { kind = "Dialog", id = Wish.Voice, position = at, node = "root" }
	Net.send(s.player, "DialogOpen", view(Wish.Voice, "root", log))
	return true
end

-- Последняя реплика прочитана: разговор закрыт, к этому месту игрок потом вернётся. false: он погиб или уже решил.
local function decided(s: Session): boolean
	task.wait(C.Farewell)
	if PlayerService.alive(s.player) ~= s or ending[s.player] or s.profile.quests.active[Finale.Quest] then
		return false
	end
	s.interaction = nil
	Net.send(s.player, "InteractionClosed")
	SaveService.keep(s, "finale")
	return true
end

local function refuse(s: Session)
	if not decided(s) then
		return
	end
	QuestService.begin(s, Finale.Quest)
	nextFoe = os.clock() + C.Calm
	local start = points("Start")[1]
	if start then
		Net.send(s.player, "FinaleStep", "Thrown")
		task.wait(0.35)
		PlayerService.teleport(s, outOf(start))
	end
	PlayerService.notify(s.player, "Radio", Lines.start, 8)
end

-- ============================================================ бой

-- Портал, из которого сейчас лучше выйти: рядом с игроком и на его высоте.
local function nearGate(gates: { BasePart }, at: Vector3): number?
	local spots: { Vector3 } = {}
	for i, inst in gates do
		spots[i] = inst.Position
	end
	return Finale.gate(spots, at, C.SpawnNear, rng:NextNumber(), C.LevelReach)
end

local function release(s: Session, gates: { BasePart }, at: Vector3, fallen: number, exo: number)
	local index = nearGate(gates, at)
	local a = Npcs.get(if (fallen + 1) % exo == 0 then "choir_exo" else "military_patrol")
	if index == nil or a == nil then
		return
	end
	local out = outOf(gates[index])
	local npc = AIService.spawn(a, out.Position, {
		faction = "Choir",
		radius = 40,
		anchor = out.Position,
		must = true,
		onRemoved = function(npc)
			foes[npc] = nil
		end,
	})
	if npc then
		foes[npc] = os.clock()
		pulse(gates[index])
		AIService.sic(npc, s.player, at)
		calledAt[npc] = os.clock()
	end
end

local falls = 0 -- сколько раз игрок погиб на этом участке
local greeted = 0 -- участок, где бродяги уже поздоровались

-- Бродяги выходят из того же портала и держатся рядом с игроком.
local function reinforce(s: Session, gates: { BasePart }, at: Vector3, count: number, phase: number)
	local index = nearGate(gates, at)
	local a = Npcs.get("veteran_drifter")
	if index == nil or a == nil or FactionService.isHostile(s, "Drifters") then
		return
	end
	local out = outOf(gates[index])
	local have = 0
	for _ in allies do
		have += 1
	end
	local came = 0
	-- на том же участке приходит столько, скольких не хватает
	for i = 1, math.min(if greeted == phase then count - have else count, C.MaxAllies - have) do
		local side = out.RightVector * (i - (count + 1) / 2) * 3
		local npc = AIService.spawn(a, out.Position + side, {
			faction = "Drifters",
			radius = 14,
			anchor = out.Position,
			must = true,
			sworn = true,
			onRemoved = function(npc)
				allies[npc] = nil
			end,
		})
		if npc then
			allies[npc] = os.clock()
			came += 1
		end
	end
	if came > 0 then
		pulse(gates[index])
		local line = Lines.allies[phase]
		if line and greeted ~= phase then
			greeted = phase
			PlayerService.notify(s.player, "Radio", line, 7)
		end
	end
end

local function rally(phase: number): BasePart?
	for _, inst in points("Rally") do
		if Markers.num(inst, "Order", 0) == phase then
			return inst
		end
	end
	return nil
end

-- Игрок далеко от участка, на который О-Сознание сейчас давит.
local function aside(at: Vector3, phase: number): boolean
	local place = rally(phase)
	return phase < #C.Phases and place ~= nil and (place.Position - at).Magnitude > C.SectorReach
end

local entered = 0 -- участок, о котором игроку уже сказали
local wasDead = false
local told = -1
local fought = false -- бой шёл в этой игре: по нему видно, что он только что кончился
local function battle(s: Session, fallen: number, total: number)
	local gates = points("Portal")
	local root = s.root :: BasePart
	local at = root.Position
	local now = os.clock()
	local line = Lines.battle[fallen]
	if line and told ~= fallen then
		PlayerService.notify(s.player, "Radio", line, 7)
	end
	told = fallen
	local phase, before = Finale.phase(C.Phases, fallen)
	local plan = C.Phases[phase]
	if wasDead then -- игрок очнулся: сначала пусть осмотрится. Помощь приходит снова
		wasDead = false
		falls += 1
		sent[phase] = nil
		for npc in allies do
			allies[npc] = 0 -- кто остался не там, где очнулся игрок, уходит сразу
		end
		clearFoes()
		nextFoe = now + C.Breather
	end
	if entered ~= phase then
		falls = 0
		if entered ~= 0 then
			nextFoe = math.max(nextFoe, now + C.Breather)
			RespawnService.supply(s)
		end
		PlayerService.notify(s.player, "Quest", Lines.phases[phase], 11)
		entered = phase
	end
	local away = aside(at, phase)
	for npc, since in allies do
		if Finale.beside(npc.root.Position, at, C.AllyLost) then
			allies[npc] = now
		elseif now - since > C.LoseTime then
			AIService.despawn(npc)
			sent[phase] = nil
		end
	end
	if plan.allies > 0 and not sent[phase] and not away and (fallen - before >= 2 or falls > 0) and #gates > 0 then
		sent[phase] = true
		reinforce(s, gates, at, plan.allies, phase)
	end
	for npc in allies do
		if npc.foe == nil and (npc.root.Position - at).Magnitude > C.AllyReach then
			npc.home = at
			npc.slot = at + Vector3.new(rng:NextNumber(-9, 9), 0, rng:NextNumber(-9, 9))
		end
	end
	-- охрана станции, вышедшая на шум, идёт в общий счёт тех, кто напал сразу
	local guards = 0
	for _, npc in AIService.all() do
		if npc.alive and npc.faction == "Choir" and npc.target == s.player and foes[npc] == nil then
			guards += 1
		end
	end
	local count = 0
	for npc, since in foes do
		count += 1
		if npc.target == nil then
			AIService.sic(npc, s.player, at)
			calledAt[npc] = now
		end
		-- застрявший за забором или потерявший игрока бой не держит: счёт стоял на последнем бойце
		if
			(npc.root.Position - at).Magnitude < C.LoseRange
			and npc.lastSeen > (calledAt[npc] or 0) + 0.5
			and now - npc.lastSeen < 2
		then
			foes[npc] = now
		elseif now - since > C.LoseTime then
			AIService.despawn(npc) -- ушёл в портал: выйдет ближе к игроку
		end
	end
	local most = math.max(1, Finale.foes(plan, falls, C.FewestFoes) - guards)
	-- кто ушёл с участка, того почти не трогают: бой ждёт его там, куда указывает метка
	local limit = if away then math.min(C.AsideFoes, most) else most
	if count < math.min(limit, total - fallen) and now >= nextFoe and #gates > 0 then
		nextFoe = now + C.SpawnEvery * (if away then 2 else 1)
		release(s, gates, at, fallen + count, plan.exo)
	end
end

-- Кто вошёл в открытый портал, выходит из следующего.
local function travel(s: Session, stage: Finale.Stage)
	local root = s.root
	if root == nil or os.clock() - steppedAt < C.PortalPause then
		return
	end
	local list = points(if stage == "Battle" then "Portal" else "Final")
	for i, inst in list do
		local gap = inst.CFrame:PointToObjectSpace(root.Position)
		if math.abs(gap.Z) > 2.2 or math.abs(gap.X) > inst.Size.X / 2 or math.abs(gap.Y) > inst.Size.Y / 2 + 2 then
			continue
		end
		steppedAt = os.clock()
		local to: BasePart? = if stage == "Battle" then list[Finale.exit(i, #list)] else points("Hall")[1]
		if not to then
			return
		end
		Net.send(s.player, "FinaleStep", "Portal")
		pulse(inst)
		pulse(to)
		PlayerService.teleport(s, outOf(to))
		if stage ~= "Battle" then
			QuestService.recordEvent(s, Finale.Portal)
			PlayerService.notify(s.player, "Radio", Lines.hall, 8)
		end
		return
	end
end

-- ============================================================ последняя сцена

-- «Восьмой» идёт в зале капсул и у дома Доктора, отказ начинается в том же зале: далеко от пульта.
-- Пока сцена идёт, карта грузится и там.
local function lend(player: Player, id: string): { BasePart }
	local out: { BasePart } = {}
	if id ~= "joined" and id ~= "refusal" then
		return out
	end
	local hall = points("Hall")[1]
	local spots: { Vector3 } = if hall then { hall.Position } else {}
	for _, inst in Markers.all(Tags.QuestGiver) do
		local at = if Markers.str(inst, "GiverId") == "giver_doctor" then Markers.position(inst) else nil
		if at and id == "joined" then
			table.insert(spots, at)
		end
	end
	for _, at in spots do
		local part = Instance.new("Part")
		part.Name = "ZoneSceneFocus"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency = 1
		part.Position = at
		part.Parent = workspace
		pcall(function()
			player:AddReplicationFocus(part)
		end)
		table.insert(out, part)
	end
	return out
end

-- Игрок смотрит сцену, а игра уже стоит там, где продолжится, с записанным итогом: выйти посреди сцены не страшно.
local function finish(s: Session, id: string)
	local player = s.player
	if ending[player] then
		return
	end
	ending[player] = true
	s.staged = true
	local def = Endings.get(id) :: Endings.EndingDef
	local far = lend(player, id)
	Net.send(player, "EndingScene", { id = def.id, title = def.title, text = def.text })
	task.wait(C.FadeOut)
	if player.Parent == nil then
		ending[player] = nil
		return
	end
	if def.id == "refusal" then
		replaying = true
		SaveService.conclude(s, def.id)
	else
		SaveService.rewind(s, "finale", def.id)
	end
	local limit = os.clock() + C.SceneLimit
	while ending[player] and player.Parent and os.clock() < limit do
		task.wait(0.5)
	end
	replaying = false
	ending[player] = nil
	s.staged = false
	for _, part in far do
		pcall(function()
			player:RemoveReplicationFocus(part)
		end)
		part:Destroy()
	end
end

function FinaleService.wish(s: Session): string
	return Wish.grant(Leaders.alive(s.profile.fallen), s.profile.inventory.money, s.profile.karma)
end

-- Показать концовку с того места, где игрок стоит.
function FinaleService.play(s: Session, id: string)
	if Endings.get(id) and decided(s) then
		finish(s, id)
	end
end

-- ============================================================ часы

local function regionOf(s: Session): string
	local root = s.root
	local region = if root then EnvironmentService.regionAt(root.Position) else nil
	return if region then region.id else ""
end

local function step(s: Session)
	local stage, done, total = Finale.stage(s.profile.quests, quest())
	setOpen(points("Portal"), stage == "Battle")
	setOpen(points("Final"), stage == "Portal" or stage == "Capsules")
	local over = stage == "Done" or Finale.over(s.profile.quests)
	setBroken(if replaying then 0 elseif stage == "Capsules" then done elseif over then #capsules else 0)
	if stage ~= "Battle" and next(foes) then
		clearFoes()
	end
	if stage ~= "Battle" then
		entered, falls, greeted = 0, 0, 0
		if stage == nil and (next(allies) or next(sent)) then
			clearAllies()
		end
	end
	if stage == "Portal" and fought then
		PlayerService.notify(s.player, "Radio", Lines.portal, 9)
	end
	fought = stage == "Battle"
	if stage == "Done" and not ending[s.player] then
		task.spawn(finish, s, "refusal")
	end
	local alive = PlayerService.alive(s.player) == s
	if stage == "Battle" then
		local root = s.root
		if s.dead then
			wasDead = true
		end
		if alive and root and onYard(root.Position) then
			battle(s, done, total)
		elseif next(foes) and not s.dead then
			clearFoes() -- ушёл со станции: вернётся, и бой пойдёт с того же счёта
		end
	end
end

function FinaleService.init()
	Markers.each(Tags.FinalePoint, function(inst)
		if not inst:IsA("Model") or Markers.str(inst, "Role") ~= "Capsule" then
			return
		end
		local c: Capsule = {
			inst = inst,
			order = Markers.num(inst, "Order", 0),
			whole = inst:FindFirstChild("Whole"),
			broken = inst:FindFirstChild("Broken"),
			health = C.CapsuleHealth,
			at = Markers.position(inst) or inst:GetPivot().Position,
		}
		table.insert(capsules, c)
		table.sort(capsules, function(a, b)
			return a.order < b.order
		end)
		show(c, true)
		shown = -1
	end)
	QuestService.talks[Finale.Console] = console
	QuestService.talks[Wish.Stone] = stone
	RespawnService.staged = function(s)
		local stage, done = Finale.stage(s.profile.quests, quest())
		if stage == nil or stage == "Done" then
			return nil
		end
		-- в бою игрок приходит в себя на том участке, где шёл бой
		local at = if stage == "Battle" then rally((Finale.phase(C.Phases, done))) else nil
		at = at or points(if stage == "Capsules" then "Hall" else "Start")[1]
		return if at then outOf(at) else nil
	end
	TraderService.acts.refuse = function(s)
		task.spawn(refuse, s)
	end
	TraderService.acts.join = function(s)
		task.spawn(FinaleService.play, s, "joined")
	end
	TraderService.acts.wish = function(s)
		task.spawn(FinaleService.play, s, FinaleService.wish(s))
	end
	QuestService.spots[Finale.Battle] = function()
		-- ушедшему с участка метка показывает участок, остальным самих бойцов
		local place = rally(math.max(1, entered))
		for _, s in PlayerService.all() do
			if place and s.root and aside(s.root.Position, math.max(1, entered)) then
				return { place.Position }
			end
		end
		local out: { Vector3 } = {}
		for npc in foes do
			table.insert(out, npc.root.Position)
		end
		if #out == 0 and place then
			table.insert(out, place.Position)
		end
		return out
	end
	QuestService.spots[Finale.Portal] = function()
		local final = points("Final")[1]
		return if final then { final.Position } else {}
	end
	QuestService.spots[Finale.Capsules] = function()
		local final = points("Final")[1]
		return if final then { final.Position } else {}
	end
	table.insert(CombatService.struck, function(s, part, damage)
		local c = capsuleOf(part)
		if c then
			strike(s, c, damage)
			return true
		end
		return false
	end)
	ThrowService.burst:Connect(function(player, position, radius, damage)
		local s = if player then PlayerService.alive(player) else nil
		if s == nil then
			return
		end
		for _, c in capsules do
			if (c.at - position).Magnitude < radius then
				strike(s, c, damage)
			end
		end
	end)
	-- в счёт идут и те, кто вышел из порталов, и прежняя охрана станции
	AIService.NpcKilled:Connect(function(_, _, faction, position)
		if faction ~= "Choir" or not onYard(position) then
			return
		end
		for _, s in PlayerService.all() do
			if s.loaded and Finale.stage(s.profile.quests, quest()) == "Battle" then
				QuestService.recordEvent(s, Finale.Battle)
			end
		end
	end)
	AIService.merciless = function(position)
		if not onYard(position) then
			return false
		end
		for _, s in PlayerService.all() do
			if s.loaded and s.profile.quests.active[Finale.Quest] then
				return true
			end
		end
		return false
	end
	EnvironmentService.hushed = function(s)
		return s.profile.quests.active[Finale.Quest] ~= nil
	end
	WorldEventService.quiet = function()
		for _, s in PlayerService.all() do
			if s.loaded and s.profile.quests.active[Finale.Quest] then
				return true
			end
		end
		return false
	end
	Net.onEvent("EndingDone", 1, 2, function(player)
		ending[player] = nil
	end)
	PlayerService.Reset:Connect(function()
		clearFoes()
		clearAllies()
		shown = -1
		told = -1
		entered, falls, greeted = 0, 0, 0
		wasDead = false
	end)
	PlayerService.Removing:Connect(function(s)
		ending[s.player] = nil
		clearFoes()
		clearAllies()
	end)
end

function FinaleService.start()
	task.spawn(function()
		local slow = 0
		while true do
			task.wait(0.1)
			slow += 1
			for _, s in PlayerService.all() do
				if not s.loaded then
					continue
				end
				local stage: Finale.Stage? = Finale.stage(s.profile.quests, quest())
				if
					stage
					and stage ~= ("Done" :: Finale.Stage)
					and PlayerService.alive(s.player) == s
					and regionOf(s) ~= HALL
				then
					travel(s, stage)
				end
				if slow % 5 == 0 then
					step(s)
				end
			end
		end
	end)
end

return FinaleService
