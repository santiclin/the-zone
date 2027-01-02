--!strict
-- Журнал заданий: принятие, прогресс по игровым событиям, сдача, награды.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Tags = require(Shared.Tags)
local Items = require(Shared.Items)
local Factions = require(Shared.Factions)
local Reward = require(Shared.Reward)

local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local QuestLogic = require(ServerStorage.ZoneServer.Core.QuestLogic)
local Quests = require(ServerStorage.ZoneServer.Data.Quests)
local Briefs = require(ServerStorage.ZoneServer.Data.Briefs)
local Traders = require(ServerStorage.ZoneServer.Data.Traders)
local Endings = require(ServerStorage.ZoneServer.Data.Endings)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)

local Karma = require(ServerStorage.ZoneServer.Core.Karma)
local Deeds = require(ServerStorage.ZoneServer.Data.Deeds)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Metrics = require(Lib.Metrics)
local Signal = require(Lib.Signal)
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local Arena = require(ServerStorage.ZoneServer.Data.Arena)
local InventoryService = require(script.Parent.InventoryService)
local FactionService = require(script.Parent.FactionService)
local AIService = require(script.Parent.AIService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local AnomalyService = require(script.Parent.AnomalyService)

type Session = PlayerService.Session
type QuestDef = Types.QuestDef

local QuestService = {}

QuestService.Finished = Signal.new() :: Signal.Signal<Session, QuestDef> -- задание сдано

local FIRST_QUESTS = { "story_01_first_steps", "story_02_depot", "story_03_first_artifact" }

local function countFn(s: Session): QuestLogic.CountFn
	local inv = s.profile.inventory
	return function(target: string): number
		local category = string.match(target, "^category:(.+)$")
		if category then
			return InventoryCore.countOfCategory(inv, category)
		end
		return InventoryCore.countOf(inv, target)
	end
end

-- Где бродят отряды, в которых есть такая цель. Подставляет ALifeService: он зависит от этого модуля.
QuestService.trails = (function()
	return {}
end) :: (target: string) -> { Vector3 }

-- Кого игроку ещё нужно найти, и зачёт целей, которых в Зоне больше нет.
function QuestService.quarry(s: Session): { QuestLogic.Quarry }
	return QuestLogic.quarry(s.profile.quests, Quests.get, countFn(s))
end

function QuestService.credit(s: Session, q: QuestLogic.Quarry, amount: number)
	local def = Quests.get(q.quest)
	if def == nil then
		return
	end
	QuestLogic.credit(s.profile.quests, def, q.index, amount)
	PlayerService.markDirty(s, "Quests")
	PlayerService.notify(
		s.player,
		"Quest",
		("«%s»: таких в Зоне больше не осталось. Засчитано"):format(def.title),
		6
	)
end

local DEEP = -30 -- ниже этого — подземелья

-- Проходы, через которые попадают в подземное место, от него самого до люка на поверхности.
local function entrances(at: Vector3): { Vector3 }
	local start = EnvironmentService.regionAt(at)
	if start == nil then
		return {}
	end
	local portals = Markers.all(Tags.Portal)
	local seen: { [string]: boolean } = { [start.id] = true }
	local queue: { { id: string, path: { Vector3 } } } = { { id = start.id, path = {} } }
	while #queue > 0 do
		local place = table.remove(queue, 1) :: { id: string, path: { Vector3 } }
		for _, inner in portals do
			local from = Markers.position(inner)
			local region = if from then EnvironmentService.regionAt(from) else nil
			if region == nil or region.id ~= place.id then
				continue
			end
			local pair = Markers.str(inner, "TargetPortalId")
			for _, outer in portals do
				local to = if pair and Markers.str(outer, "PortalId") == pair then Markers.position(outer) else nil
				if to == nil then
					continue
				end
				local path = table.clone(place.path)
				table.insert(path, to)
				if to.Y > DEEP then
					return path
				end
				local next = EnvironmentService.regionAt(to)
				if next and not seen[next.id] then
					seen[next.id] = true
					table.insert(queue, { id = next.id, path = path })
				end
			end
		end
	end
	return {}
end

-- Где стоит торговец или заказчик.
local function personAt(id: string): Vector3?
	for _, inst in Markers.all(Tags.Trader) do
		if Traders.resolveMarker(Markers.str(inst, "TraderId"), Markers.str(inst, "InventoryPool")) == id then
			return Markers.position(inst)
		end
	end
	for _, inst in Markers.all(Tags.QuestGiver) do
		if Markers.str(inst, "GiverId") == id then
			return Markers.position(inst)
		end
	end
	return nil
end

-- Чьи места знает другой сервис: по цели Event.
QuestService.spots = {} :: { [string]: () -> { Vector3 } }

-- Места на карте, где цель можно найти. Для подземных мест сюда входят и спуски к ним.
local places: { [string]: { Vector3 } } = {}
local function spotsOf(obj: Types.QuestObjectiveDef): { Vector3 }?
	local target = if obj.kind == "Collect" then obj.source else obj.target
	if target == nil then
		return nil
	end
	local known = if obj.kind == "Event" then QuestService.spots[target] else nil
	if known then
		return known()
	end
	local post = if obj.kind == "Event" then string.match(target, "^Clear:(.+)$") else nil
	if post then
		local _, spots = AIService.holders(post)
		return spots
	end
	-- сопровождение: он сам, если отстал, и место, куда его вести
	local guest = if obj.kind == "Event" then string.match(target, "^Escort:(.+)$") else nil
	if guest then
		local spots: { Vector3 } = {}
		for _, inst in Markers.all(Tags.Captive) do
			local home = inst:GetAttribute("HomeAt")
			if Markers.str(inst, "GuestId") == guest and typeof(home) == "CFrame" then
				local at = Markers.position(inst)
				local lost = at ~= nil
				for _, s in PlayerService.all() do
					if at and s.root and (s.root.Position - at).Magnitude < 75 then
						lost = false
					end
				end
				table.insert(spots, if at and lost then at else home.Position)
			end
		end
		return spots
	end
	-- звери и люди гибнут и уходят, поэтому их места каждый раз ищутся заново
	local alive = (obj.kind == "Kill" or obj.kind == "Collect") and target ~= "anomaly"
	local key = obj.kind .. ":" .. target
	local found = places[key]
	if found then
		return found
	end
	local out: { Vector3 } = {}
	local function check(inst: Instance, matches: boolean)
		if not matches then
			return
		end
		-- MarkerAt: предмет спрятан, метка ведёт ко входу в дом, а не к нему самому
		local door = inst:GetAttribute("MarkerAt")
		local at = if typeof(door) == "Vector3" then door else Markers.position(inst)
		if at == nil then
			return
		end
		if at.Y <= DEEP then
			if obj.kind ~= "Reach" and obj.kind ~= "Interact" then
				return
			end
			for _, door in entrances(at) do
				table.insert(out, door)
			end
			if obj.kind == "Reach" then
				return
			end
		end
		table.insert(out, at)
	end
	if obj.kind == "Reach" then
		for _, inst in Markers.all(Tags.RegionVolume) do
			-- добавочный объём большого региона своей метки не даёт
			check(inst, Markers.str(inst, "RegionId") == target and not Markers.bool(inst, "Extra", false))
		end
	elseif obj.kind == "Interact" then
		for _, inst in Markers.all(Tags.QuestObject) do
			check(inst, Markers.str(inst, "ObjectiveId") == target)
		end
		for _, inst in Markers.all(Tags.Captive) do
			check(inst, Markers.str(inst, "TakeId") == target or Markers.str(inst, "FreeId") == target)
		end
	elseif obj.kind == "Talk" then
		local at = personAt(target)
		if at then
			table.insert(out, at)
		end
	elseif obj.kind == "Event" then
		for _, inst in Markers.all(Tags.BlowoutShelter) do
			check(inst, target == "EmissionSurvived")
		end
		for _, inst in Markers.all(Tags.ArenaPoint) do
			check(inst, Arena.get(target) ~= nil and Markers.str(inst, "Role") == "Gate")
		end
	elseif target == "anomaly" then
		-- только простые места: у опасных аномалий новичку делать нечего
		out = AnomalyService.easySpots()
	else
		for _, inst in Markers.all(Tags.MutantSpawn) do
			local a = Npcs.resolveMutant(Markers.str(inst, "MutantType"))
			check(
				inst,
				a ~= nil and (a.id == target or "faction:" .. a.faction == target) and AIService.inhabited(inst)
			)
		end
		for _, inst in Markers.all(Tags.NpcSpawn) do
			local a = Npcs.resolve(Markers.str(inst, "NpcArchetype"))
			local faction = Factions.resolve(Markers.str(inst, "Faction")) or (if a then a.faction else "")
			check(inst, a ~= nil and (a.id == target or "faction:" .. faction == target) and AIService.inhabited(inst))
		end
		if #out == 0 then
			out = QuestService.trails(target)
		end
	end
	if alive then
		return out
	end
	places[key] = out
	return out
end

function QuestService.view(s: Session, def: QuestDef): Types.QuestView
	local view = QuestLogic.view(def, s.profile.quests.active[def.id], countFn(s), Traders.displayName(def.giver))
	for i, objective in view.objectives do
		if not objective.done then
			objective.spots = spotsOf(def.objectives[i])
		end
	end
	if view.ready and not def.auto then
		local receiver = def.receiver or def.giver
		view.back = personAt(receiver)
		view.giver = receiver
		view.giverName = Traders.displayName(receiver)
	end
	return view
end

-- Куда идти за следующим сюжетным заданием: краткая подсказка по заказчику.
local GIVER_HINTS: { [string]: string } = {
	trader_yakov = "Бункер на юге лагеря бродяг",
	giver_wolf = "У костра в центре лагеря бродяг",
	giver_tower = "У вышки возле северных ворот лагеря",
	giver_medic = "Лазарет в лагере бродяг",
	giver_voronin = "Привал «Перекрёсток», ангар «Заслона»",
	giver_mole = "Завод «Агропром», контора на первом этаже",
	trader_lab = "Болота, полевой лагерь учёных",
	giver_lukash = "Лагерь «Свободы» у дороги в Тёмную долину",
	trader_skadovsk = "«Затон», сухогруз «Скадовск»",
	giver_doctor = "Дом Доктора на восточном берегу «Затона»",
	trader_garrison = "Военная база к северо-западу от лагеря",
	giver_tavern = "Привал «Перекрёсток», бар",
	giver_arena = "Привал «Перекрёсток», ангар «Арена»",
}

-- Какие квестовые предметы должны пропадать с карты после того, как игрок их забрал или прочёл.
local TAKEAWAY_OBJECTIVES: { [string]: boolean } = {
	find_scout_pda = true,
	read_scout_notes = true,
	find_dispatch_log = true,
	steal_institute_docs = true,
	find_pioneer_flashdrive = true,
	recover_depth_docs = true,
	find_lab_access = true,
	find_decoder_parts = true,
	take_strelok_decoder = true,
	take_strelok_file = true,
	take_psi_helmet = true,
	take_convoy_recorder = true,
	find_hot_container = true,
	find_valley_ledger = true,
	find_works_ledger = true,
	find_yantar_log = true,
	recover_x18_journal = true,
	find_barge_manifest = true,
	find_watch_pda = true,
	find_group_recorder = true,
	find_radar_roster = true,
	recover_mi8_box = true,
	recover_btr_radio = true,
}

local function storyLeads(s: Session): { Types.QuestLead }
	if s.profile.ending ~= nil then
		return {}
	end
	local out: { Types.QuestLead } = {}
	for _, id in Quests.order() do
		local def = Quests.get(id)
		if def == nil or not def.story or def.auto then
			continue
		end
		if QuestLogic.isAvailable(s.profile.quests, def, s.profile.reputation) then
			local at = personAt(def.giver)
			local giverName = Traders.displayName(def.giver)
			local where = GIVER_HINTS[def.giver]
			if where == nil and at then
				local reg = EnvironmentService.regionAt(at)
				if reg then
					where = reg.name
				end
			end
			table.insert(out, {
				id = def.id,
				title = def.title,
				giver = def.giver,
				giverName = giverName,
				at = at,
				hint = if where then giverName .. " — " .. where else "Поговорите: " .. giverName,
			})
		end
	end
	return out
end

local function snapshot(s: Session): Types.QuestSnapshot
	local active: { Types.QuestView } = {}
	for _, id in Quests.order() do
		local def = Quests.get(id)
		if def and s.profile.quests.active[id] then
			table.insert(active, QuestService.view(s, def))
		end
	end
	local completed: { string } = {}
	for id in s.profile.quests.completed do
		table.insert(completed, id)
	end
	table.sort(completed)
	local signal: Endings.EndingDef? = nil
	for _, id in completed do
		local def = Quests.get(id)
		if def and def.signal then
			signal = Endings.signal(def.signal)
		end
	end
	local ending = if s.profile.ending then Endings.get(s.profile.ending) else nil
	local leads = storyLeads(s)
	return {
		active = active,
		completed = completed,
		leads = if #leads > 0 then leads else nil,
		ending = s.profile.ending,
		endingText = if ending then ending.text else nil,
		signal = signal,
	}
end

local function briefed(view: Types.QuestView): Types.QuestView
	local b = Briefs.get(view.id)
	if b then
		view.brief = { about = b.about, where = b.where, why = b.why, danger = b.danger }
	end
	return view
end

-- Задания у NPC: доступные, готовые к сдаче и взятые, но ещё не сделанные.
function QuestService.offersFor(s: Session, giverId: string): ({ Types.QuestView }, { string }, { Types.QuestView })
	local offers: { Types.QuestView } = {}
	local turnIns: { string } = {}
	local active: { Types.QuestView } = {}
	local count = countFn(s)
	for _, def in Quests.byGiver(giverId) do
		local progress = if def.auto then nil else s.profile.quests.active[def.id]
		if progress then
			if (def.receiver or def.giver) == giverId and QuestLogic.isComplete(def, progress, count) then
				table.insert(turnIns, def.id)
			elseif def.giver == giverId then
				table.insert(active, briefed(QuestLogic.view(def, progress, count, Traders.displayName(giverId))))
			end
		elseif
			def.giver == giverId
			and not def.auto
			and QuestLogic.isAvailable(s.profile.quests, def, s.profile.reputation)
		then
			table.insert(offers, briefed(QuestLogic.view(def, nil, count, Traders.displayName(giverId))))
		end
	end
	return offers, turnIns, active
end

-- Что собеседник скажет о работе после сдачи задания. next: к кому идти дальше по сюжету. Это важнее его собственных
-- поручений: они и так видны в списке. Если туда игрок уже дошёл сам, посылать незачем.
local function afterwards(s: Session, giverId: string, brief: Briefs.Brief?): string?
	local lead = brief and brief.lead
	if brief and brief.next and lead then
		local log = s.profile.quests
		local been = false
		for _, id in lead.to do
			been = been or log.active[id] ~= nil or log.completed[id] ~= nil
		end
		if not been and (lead.after == nil or log.completed[lead.after]) then
			return brief.next
		end
	end
	local manner = Briefs.manner(giverId)
	if manner == nil then
		return nil
	end
	local offers, turnIns, active = QuestService.offersFor(s, giverId)
	if #offers > 0 or #turnIns > 0 then
		return manner.more
	end
	return if #active > 0 then manner.wait else manner.none
end

local function notifyProgress(s: Session, changed: { string })
	if #changed == 0 then
		return
	end
	PlayerService.markDirty(s, "Quests")
	local count = countFn(s)
	for _, id in changed do
		local def = Quests.get(id)
		local progress = s.profile.quests.active[id]
		if def and not def.auto and progress and QuestLogic.isComplete(def, progress, count) then
			PlayerService.notify(
				s.player,
				"Quest",
				("%s: всё готово, вас ждёт %s"):format(
					if def.title:find("«", 1, true) then def.title else "«" .. def.title .. "»",
					Traders.displayName(def.receiver or def.giver)
				)
			)
		end
	end
end

function QuestService.record(s: Session, kind: Types.QuestObjectiveKind, keys: { string }, amount: number?)
	local changed = QuestLogic.record(s.profile.quests, Quests.get, kind, keys, amount)
	notifyProgress(s, changed)
end

-- Есть ли у игрока ключ. Заслуженный заданием засчитывается, даже если в рюкзаке для него не нашлось места.
function QuestService.hasKey(s: Session, id: string): boolean
	return InventoryCore.countOf(s.profile.inventory, id) > 0
		or table.find(QuestLogic.earnedKeys(s.profile.quests, Quests.all()), id) ~= nil
end

-- Положить в рюкзак ключи, заслуженные заданиями.
local function grantEarned(s: Session)
	for _, id in QuestLogic.earnedKeys(s.profile.quests, Quests.all()) do
		if InventoryService.grantKey(s, id) then
			local def = Items.get(id)
			PlayerService.notify(s.player, "Success", "Получено: " .. (if def then def.name else id), 5)
		end
	end
end

-- Делал ли игрок этот шаг какого-нибудь задания.
function QuestService.did(s: Session, objectiveId: string): boolean
	return QuestLogic.did(s.profile.quests, Quests.all(), "Interact", objectiveId)
end

local clearTaken: (PlayerService.Session) -> ()

-- Шаг с camp: место запоминается как ночлег, впереди бой далеко от лагерей. Делает это RespawnService.
QuestService.camped = function(_s: Session) end

-- Игрок сделал что-то с предметом или человеком на карте. false: заданию это не нужно.
-- Второе значение: игра уже рассказала, что он нашёл.
function QuestService.interact(s: Session, objectiveId: string): (boolean, boolean)
	local changed = QuestLogic.record(s.profile.quests, Quests.get, "Interact", { objectiveId })
	notifyProgress(s, changed)
	if #changed > 0 then
		grantEarned(s)
		clearTaken(s)
	end
	local told = false
	for _, id in changed do
		local def = Quests.get(id)
		local objectives: { Types.QuestObjectiveDef } = if def then def.objectives else {}
		for _, obj in objectives do
			if obj.kind ~= "Interact" or obj.target ~= objectiveId then
				continue
			end
			if obj.finds then
				InventoryService.give(s, obj.finds, 1, { force = true })
			end
			if obj.camp then
				QuestService.camped(s)
			end
			if obj.note then
				PlayerService.notify(s.player, "Quest", obj.note, 14)
				told = true
			end
		end
	end
	return #changed > 0, told
end

-- Событие мира для одного игрока (например, "EmissionSurvived").
function QuestService.recordEvent(s: Session, eventId: string)
	QuestService.record(s, "Event", { eventId })
end

-- Цели «Clear:<Garrison>»: место, где никого не осталось, засчитано, даже если людей там перебили раньше.
local function checkCleared(s: Session)
	for id in s.profile.quests.active do
		local def = Quests.get(id)
		local objectives: { Types.QuestObjectiveDef } = if def then def.objectives else {}
		for _, obj in objectives do
			local post = if obj.kind == "Event" then string.match(obj.target, "^Clear:(.+)$") else nil
			if post and AIService.holders(post) == 0 then
				QuestService.record(s, "Event", { obj.target })
			end
		end
	end
end

-- Предмет, с которым можно поговорить: по ObjectiveId. true: разговор начался, подсказка не нужна.
QuestService.talks = {} :: { [string]: (Session, Vector3) -> boolean }

-- Начать задание, которое никто не выдаёт. То, что к нему привело, считается сделанным.
function QuestService.begin(s: Session, id: string)
	local def = Quests.get(id)
	if def == nil or s.profile.quests.active[id] then
		return
	end
	local log = s.profile.quests
	local requires: { string } = def.requires or {}
	for _, before in requires do
		local other = Quests.get(before)
		if other and log.active[before] then
			QuestLogic.finish(log, other)
		end
	end
	log.completed[id] = nil
	if QuestLogic.accept(log, def, s.profile.reputation, os.time()) then
		PlayerService.markDirty(s, "Quests")
		PlayerService.notify(s.player, "Quest", "Новое задание: " .. def.title)
	end
end

local report: (Session, string) -> ()

-- Разговор с NPC засчитывается в цели Talk. Авто-задания при выполнении закрываются сразу.
function QuestService.talked(s: Session, giverId: string)
	local log = s.profile.quests
	-- старое сохранение: крысы сданы, а авто-квест к Крейну ещё не выдан
	if
		giverId == "giver_wolf"
		and log.completed.story_01_first_steps
		and log.completed.story_01b_talk_wolf == nil
		and log.active.story_01b_talk_wolf == nil
	then
		QuestService.begin(s, "story_01b_talk_wolf")
	end
	local changed = QuestLogic.record(log, Quests.get, "Talk", { giverId })
	notifyProgress(s, changed)
	local count = countFn(s)
	for _, id in changed do
		local def = Quests.get(id)
		local progress = def and log.active[id]
		if def and def.auto and progress and QuestLogic.isComplete(def, progress, count) then
			QuestLogic.finish(log, def)
			QuestService.Finished:Fire(s, def)
			report(s, def.id)
			PlayerService.markDirty(s, "Quests")
			PlayerService.notify(s.player, "Quest", "Задание выполнено: " .. def.title, 4)
		end
	end
end

-- ============================================================ запросы клиента

local function atGiver(s: Session, giverId: string): boolean
	local it = s.interaction
	if it == nil or it.id ~= giverId then
		return false
	end
	local root = s.root
	return root ~= nil and (root.Position - it.position).Magnitude <= 20
end

-- После действия с квестом обновить открытое окно торговли/диалога.
QuestService.onOffersChanged = nil :: ((Session) -> ())?

local function accept(player: Player, questId: any)
	if not Net.isString(questId) then
		return Net.fail("INVALID_ARGS")
	end
	local s = PlayerService.alive(player)
	if s == nil then
		return Net.fail("DEAD", "Недоступно")
	end
	local def = Quests.get(questId)
	if def == nil then
		return Net.fail("NOT_FOUND", "Задание не найдено")
	end
	if def.auto or not atGiver(s, def.giver) then
		return Net.fail(
			"TOO_FAR",
			"Подойдите ближе. Собеседник: " .. Traders.displayName(def.giver)
		)
	end
	local ok, reason = QuestLogic.accept(s.profile.quests, def, s.profile.reputation, os.time())
	if not ok then
		return Net.fail("QUEST_UNAVAILABLE", reason)
	end
	PlayerService.markDirty(s, "Quests")
	if def.id == FIRST_QUESTS[1] then
		Metrics.onboarding(player, "FirstQuestTaken")
	end
	PlayerService.notify(player, "Quest", "Новое задание: " .. def.title)
	-- игрок уже стоит в нужном регионе: RegionEntered второй раз не придёт
	if s.region then
		QuestService.record(s, "Reach", { s.region })
	end
	checkCleared(s)
	if QuestService.onOffersChanged then
		QuestService.onOffersChanged(s)
	end
	local brief = Briefs.get(def.id)
	local outcome: Types.QuestOutcome = { text = if brief then brief.yes else nil }
	return Net.ok(outcome, "Задание принято: " .. def.title)
end

local FIRST_DONE = { "FirstQuestDone", "SecondQuestDone", "ThirdQuestDone" }

-- Сюжетные задания идут в воронку по месту в основной линии, остальные простым счётчиком.
report = function(s: Session, id: string)
	local chapter = Quests.step(id)
	if chapter then
		Metrics.story(s.player, tostring(s.profile.createdAt), chapter, "Step" .. chapter)
	end
	local first = table.find(FIRST_QUESTS, id)
	if first then
		Metrics.onboarding(s.player, FIRST_DONE[first])
	end
	Metrics.event(s.player, "QuestDone", 1, id)
end

local function turnIn(player: Player, questId: any)
	if not Net.isString(questId) then
		return Net.fail("INVALID_ARGS")
	end
	local s = PlayerService.alive(player)
	if s == nil then
		return Net.fail("DEAD", "Недоступно")
	end
	local def = Quests.get(questId)
	local progress = def and s.profile.quests.active[questId]
	if def == nil or progress == nil then
		return Net.fail("NOT_FOUND", "Задание не взято")
	end
	local receiver = def.receiver or def.giver
	if not atGiver(s, receiver) then
		return Net.fail(
			"TOO_FAR",
			"Подойдите ближе. Собеседник: " .. Traders.displayName(receiver)
		)
	end
	local count = countFn(s)
	if not QuestLogic.isComplete(def, progress, count) then
		return Net.fail("QUEST_INCOMPLETE", "Задание ещё не выполнено")
	end
	local inv = s.profile.inventory

	-- проверить место под награду до списания
	local rewards = def.rewards
	local rewardItems: { { id: string, count: number } } = rewards.items or {}
	local rewardRep: { [string]: number } = rewards.reputation or {}
	local needSlots = 0
	for _, r in rewardItems do
		local itemDef = Items.get(r.id)
		if itemDef then
			needSlots += math.ceil(r.count / itemDef.maxStack)
		end
	end
	if needSlots > InventoryCore.freeSlotCount(inv) + (if def.consumeCollected then 1 else 0) then
		return Net.fail("NO_SPACE", "Освободите место в рюкзаке")
	end

	if def.consumeCollected then
		for _, obj in def.objectives do
			if obj.kind == "Collect" then
				local category = string.match(obj.target, "^category:(.+)$")
				local ok = if category
					then InventoryCore.removeByCategory(inv, category, obj.count)
					else InventoryCore.removeById(inv, obj.target, obj.count)
				if not ok then
					return Net.fail("QUEST_INCOMPLETE", "Не хватает предметов")
				end
			end
		end
	end

	QuestLogic.finish(s.profile.quests, def)
	QuestService.Finished:Fire(s, def)
	report(s, def.id)
	-- После первых крыс Пидорович сразу, без подтверждения, даёт задание поговорить с Крейном.
	if def.id == "story_01_first_steps" then
		QuestService.begin(s, "story_01b_talk_wolf")
	end
	FactionService.deed(s, Deeds[def.id] or 0)
	if rewards.money and rewards.money > 0 then
		inv.money += rewards.money
		Metrics.money(player, rewards.money, inv.money, "Gameplay", def.id)
	end
	for _, r in rewardItems do
		InventoryCore.add(inv, r.id, r.count, { force = true })
	end
	for faction, delta in rewardRep do
		FactionService.change(s, faction, delta)
	end
	InventoryService.changed(s)
	PlayerService.markDirty(s, "Quests")
	PlayerService.notify(player, "Quest", "Задание выполнено: " .. def.title, 5)
	local signal = if def.signal then Endings.signal(def.signal) else nil
	if signal then
		PlayerService.notify(
			player,
			"Quest",
			("Судьба сигнала: «%s». %s"):format(signal.title, signal.text),
			20
		)
	end
	if QuestService.onOffersChanged then
		QuestService.onOffersChanged(s)
	end
	-- о награде объявляет разговор: строка от лица игры, затем благодарность и новая работа
	local brief = Briefs.get(def.id)
	local outcome: Types.QuestOutcome = {
		text = if brief then brief.thanks else nil,
		reward = Reward.text(rewards),
		after = afterwards(s, receiver, brief),
	}
	return Net.ok(outcome, "Задание выполнено: " .. def.title)
end

local function abandon(player: Player, questId: any)
	if not Net.isString(questId) then
		return Net.fail("INVALID_ARGS")
	end
	local s = PlayerService.ready(player)
	if s == nil then
		return Net.fail("NOT_READY")
	end
	local def = Quests.get(questId)
	if def == nil then
		return Net.fail("NOT_FOUND", "Задание не найдено")
	end
	local ok, err = QuestLogic.abandon(s.profile.quests, def)
	if not ok then
		return Net.fail(
			err or "LOCKED",
			if err == "LOCKED"
				then "Сюжетное задание нельзя бросить"
				else "Задание не взято"
		)
	end
	PlayerService.markDirty(s, "Quests")
	return Net.ok(nil, "Задание отменено")
end

-- Takeaway: взятые планшеты, документы и предметы исчезают с карты (и остаются скрыты при загрузке).
local savedVisuals: { [Instance]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any

local function setHidden(obj: Instance, hidden: boolean)
	if obj:IsA("BasePart") then
		local orig = savedVisuals[obj]
		if orig == nil then
			orig = { Transparency = obj.Transparency, CanCollide = obj.CanCollide, CanQuery = obj.CanQuery }
			savedVisuals[obj] = orig
		end
		obj.Transparency = if hidden then 1 else orig.Transparency
		obj.CanCollide = if hidden then false else orig.CanCollide
		obj.CanQuery = if hidden then false else orig.CanQuery
	elseif obj:IsA("Decal") or obj:IsA("Texture") then
		local anyObj = obj :: any
		local orig = savedVisuals[obj]
		if orig == nil then
			orig = { Transparency = anyObj.Transparency }
			savedVisuals[obj] = orig
		end
		anyObj.Transparency = if hidden then 1 else orig.Transparency
	elseif
		obj:IsA("Light")
		or obj:IsA("ParticleEmitter")
		or obj:IsA("BillboardGui")
		or obj:IsA("SurfaceGui")
		or obj:IsA("Beam")
		or obj:IsA("Trail")
		or obj:IsA("ProximityPrompt")
	then
		local anyObj = obj :: any
		local orig = savedVisuals[obj]
		if orig == nil then
			orig = { Enabled = anyObj.Enabled }
			savedVisuals[obj] = orig
		end
		anyObj.Enabled = if hidden then false else orig.Enabled
	end
end

clearTaken = function(s: PlayerService.Session)
	for _, inst in Markers.all(Tags.QuestObject) do
		local target = Markers.str(inst, "ObjectiveId")
		if target == nil then
			continue
		end
		if not (inst:GetAttribute("Takeaway") == true or TAKEAWAY_OBJECTIVES[target] == true) then
			continue
		end
		local taken = QuestLogic.did(s.profile.quests, Quests.all(), "Interact", target)
		setHidden(inst, taken)
		for _, d in inst:GetDescendants() do
			setHidden(d, taken)
		end
	end
end

function QuestService.init()
	PlayerService.registerSnapshot("Quests", "QuestSync", function(s)
		clearTaken(s)
		return snapshot(s)
	end, 0.3)
	PlayerService.Loaded:Connect(function(s)
		s.player:SetAttribute("ZoneEnding", s.profile.ending or "")
		grantEarned(s) -- сохранения до появления ключей
		-- старое сохранение, где первые крысы сданы, но Крейн ещё не начат
		local log = s.profile.quests
		if
			log.completed.story_01_first_steps
			and log.completed.story_01b_talk_wolf == nil
			and log.active.story_01b_talk_wolf == nil
			and log.completed.wolf_motor_pool == nil
			and log.active.wolf_motor_pool == nil
		then
			QuestService.begin(s, "story_01b_talk_wolf")
		end
		clearTaken(s)
	end)
	Net.onInvoke("AcceptQuest", accept)
	Net.onInvoke("TurnInQuest", turnIn)
	Net.onInvoke("AbandonQuest", abandon)

	AIService.NpcKilled:Connect(function(killer, archetypeId, faction)
		for _, s in PlayerService.all() do
			PlayerService.markDirty(s, "Quests") -- места, где искать цель, могли опустеть
			if s.loaded then
				checkCleared(s)
			end
		end
		if killer == nil then
			return
		end
		local s = PlayerService.ready(killer)
		if s == nil then
			return
		end
		s.profile.kills[archetypeId] = (s.profile.kills[archetypeId] or 0) + 1
		FactionService.deed(s, Karma.kill(FactionService.attitude(s, faction)))
		FactionService.onKill(s, faction)
		QuestService.record(s, "Kill", { archetypeId, "faction:" .. faction, "any" })
	end)

	-- на границе места название не повторяется с каждым шагом туда-обратно
	local announced: { [Player]: { id: string, at: number } } = setmetatable({}, { __mode = "k" }) :: any
	EnvironmentService.RegionEntered:Connect(function(s, regionId, displayName)
		QuestService.record(s, "Reach", { regionId })
		local last = announced[s.player]
		if last and last.id == regionId and os.clock() - last.at < 60 then
			last.at = os.clock()
			return
		end
		announced[s.player] = { id = regionId, at = os.clock() }
		PlayerService.notify(s.player, "Info", displayName, 3)
	end)

	-- Квестовые объекты на карте
	Markers.each(Tags.QuestObject, function(inst)
		local objectiveId = Markers.str(inst, "ObjectiveId")
		if objectiveId == nil then
			return
		end
		local prompt = Markers.prompt(inst, {
			kind = "Interact",
			action = Markers.str(inst, "InteractionText", "Осмотреть") or "Осмотреть",
			object = Markers.str(inst, "DisplayName", "") or "",
			holdDuration = 1.2,
			distance = Markers.num(inst, "PromptDistance", 10),
		})
		if prompt then
			Markers.triggered(prompt, function(player)
				local s = PlayerService.alive(player)
				if s == nil then
					return
				end
				local useful, told = QuestService.interact(s, objectiveId)
				local talk = QuestService.talks[objectiveId]
				if talk and talk(s, Markers.position(inst) or Vector3.zero) then
					return
				end
				if useful then
					if not told then
						PlayerService.notify(player, "Quest", "Готово")
					end
				else
					local first = QuestLogic.tooEarly(s.profile.quests, Quests.get, objectiveId)
					PlayerService.notify(
						player,
						"Info",
						if first
							then `Пока не срабатывает. Сначала: {first}`
							else "Ничего интересного"
					)
				end
			end)
		end
	end)
end

function QuestService.start() end

return QuestService
