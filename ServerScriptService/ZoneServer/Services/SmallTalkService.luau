--!strict
-- Обычные мирные люди Зоны: бойцы точек и отрядов, посетители баров и арены.
-- Игрок обращается, человек говорит одну фразу. Окна разговора нет: оно только у торговцев и заказчиков.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Tags = require(ReplicatedStorage.Zone.Shared.Tags)
local Recorded = require(ReplicatedStorage.Zone.Client.PasserLines) -- длина записанных фраз
local Bandits = require(ReplicatedStorage.Zone.Client.BanditLines)
local SmallTalk = require(ServerStorage.ZoneServer.Data.SmallTalk)
local Conversation = require(ServerStorage.ZoneServer.Core.Conversation)
local Speech = require(ServerStorage.ZoneServer.Core.Speech)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local Net = require(Lib.Net)
local PlayerService = require(script.Parent.PlayerService)
local AIService = require(script.Parent.AIService)
local FactionService = require(script.Parent.FactionService)

type Session = PlayerService.Session

local SmallTalkService = {}

local REACH = 7 -- ближе, чем у торговцев: подсказки прохожих не должны перебивать прилавок
local NOTICE = 26 -- дальше подсказка не нужна
local TICK = 0.3
local LOOK = 4 -- не меньше стольких секунд он смотрит на игрока

local BAR_GUARD_PHRASE = { "Проходи, не задерживайся" }
local GUARD_ENTER = 14
local GUARD_LEAVE = 22

local rng = Random.new()
local prompts: { [string]: ProximityPrompt } = {} -- NpcId -> подсказка
local barGuards: { Instance } = {} -- стражи на входе в бар (повторяют свою фразу при каждом входе)
local nearGuard: { [Player]: { [Instance]: boolean } } = setmetatable({}, { __mode = "k" }) :: any
local mouths: { [Instance]: Speech.Mouth } = setmetatable({}, { __mode = "k" }) :: any

local function mouthOf(who: Instance): Speech.Mouth
	local mouth = mouths[who] or Speech.new()
	mouths[who] = mouth
	return mouth
end

-- Сколько звучит фраза. Голос выбирает клиент, поэтому берётся самая длинная запись.
local function length(text: string): number
	local longest: { from: number, to: number }? = Bandits.guard[text]
	for _, book in Recorded do
		local clip = book[text]
		if clip and (longest == nil or clip.to - clip.from > longest.to - longest.from) then
			longest = clip
		end
	end
	return Conversation.seconds(text, longest)
end

-- Говорит ли он сейчас: сам с собой, с игроком или с соседом.
function SmallTalkService.talking(who: Instance): boolean
	return Speech.talking(mouths[who], os.clock())
end

-- Занять его чужим разговором на столько секунд (ChatterService): до конца реплики другого он не скажет.
function SmallTalkService.occupy(who: Instance, text: string, seconds: number)
	Speech.reserve(mouthOf(who), os.clock(), text, seconds, true)
end

-- Замолчать и забыть, что собирался сказать.
function SmallTalkService.hush(who: Instance)
	mouths[who] = nil
end

-- Человек говорит фразу вслух: клиент играет запись и пишет субтитр внизу экрана.
-- Начатую фразу он договаривает. Важная (patient) дождётся своей очереди, обычная пропадает.
-- Возвращает, через сколько секунд он закончит; nil — промолчал.
function SmallTalkService.speak(player: Player, who: Instance, list: { string }, patient: boolean?): number?
	local mouth = mouthOf(who)
	local text = SmallTalk.pick(list, mouth.text, rng:NextNumber())
	local seconds = length(text)
	local wait = Speech.reserve(mouth, os.clock(), text, seconds, patient == true)
	if wait == nil then
		return nil
	end
	if wait == 0 then
		Net.send(player, "Phrase", who, text)
	else
		task.delay(wait, function()
			if mouths[who] == mouth and player.Parent and who:IsDescendantOf(workspace) then
				Net.send(player, "Phrase", who, text)
			end
		end)
	end
	return wait + seconds
end

local function open(player: Player, npc: AIService.Npc)
	local s = PlayerService.alive(player)
	if s == nil or s.held or not AIService.sociable(npc, s) then
		return
	end
	local seconds = SmallTalkService.speak(player, npc.model, SmallTalk.phrases())
	if seconds then
		AIService.listen(npc, player, math.max(LOOK, seconds))
	end
end

-- Рядом стоит тот, у кого есть дело или товар: прохожие ему не мешают.
local named: { Instance } = {}
local function busyWith(at: Vector3): number
	local best = math.huge
	for _, inst in named do
		local pos = Markers.position(inst)
		if pos then
			best = math.min(best, (pos - at).Magnitude)
		end
	end
	return if best < REACH + 2 then best else math.huge
end

local function update(s: Session)
	local root = s.root
	if root == nil then
		return
	end
	local important = busyWith(root.Position)
	for id, npc in AIService.all() do
		if npc.archetype.kind ~= "Human" or npc.archetype.mindless or npc.bout then
			continue
		end
		local prompt: ProximityPrompt? = prompts[id]
		local near = (npc.root.Position - root.Position).Magnitude < NOTICE
		if prompt == nil and near then
			local made = Markers.prompt(
				npc.root,
				{ kind = "Talk", action = "Поговорить", object = AIService.title(npc), distance = REACH }
			)
			if made then
				prompts[id] = made
				prompt = made
				Markers.triggered(made, function(player)
					open(player, npc)
				end)
			end
		end
		if prompt then
			local on = near
				and not s.dead
				and s.held == nil
				and AIService.sociable(npc, s)
				and important > (npc.root.Position - root.Position).Magnitude + 3
			if prompt.Enabled ~= on then
				prompt.Enabled = on
			end
		end
	end
	for id in prompts do
		if AIService.get(id) == nil then
			prompts[id] = nil -- сама подсказка исчезла вместе с телом (AIService.die)
		end
	end
	-- Страж у решётки на входе в бар «Перекрёсток»: повторяет фразу при каждом входе игрока.
	local seen = nearGuard[s.player]
	if seen == nil then
		seen = {}
		nearGuard[s.player] = seen
	end
	for _, guard in barGuards do
		local at = Markers.position(guard)
		if at == nil then
			continue
		end
		local dist = (at - root.Position).Magnitude
		if dist <= GUARD_ENTER and not seen[guard] and not s.dead and s.held == nil then
			seen[guard] = true
			local fixed = Markers.str(guard, "FixedPhrase")
			SmallTalkService.speak(s.player, guard, if fixed then { fixed } else BAR_GUARD_PHRASE)
		elseif dist >= GUARD_LEAVE and seen[guard] then
			seen[guard] = false
		end
	end
end

-- Посетители, которые просто стоят на карте: у них нет ни товара, ни заданий.
local function registerGuest(inst: Instance)
	if not inst:IsA("Model") or Markers.str(inst, "TraderId") or Markers.str(inst, "GiverId") then
		return
	end
	if Markers.hasTag(inst, Tags.Captive) then
		return -- у него свои слова (CaptiveService)
	end
	local name = Markers.str(inst, "DisplayName", "Бродяга") or "Бродяга"
	local faction = Markers.str(inst, "Faction", "Drifters") or "Drifters"
	local fixed = Markers.str(inst, "FixedPhrase")
	local isBarGuard = inst.Name == "BarGuard" or fixed ~= nil
	if isBarGuard then
		table.insert(barGuards, inst)
	end
	local prompt =
		Markers.prompt(inst, { kind = "Talk", action = "Поговорить", object = name, distance = REACH })
	if prompt == nil then
		return
	end
	Markers.triggered(prompt, function(player)
		local s = PlayerService.alive(player)
		if s == nil or s.held or FactionService.isHostile(s, faction) then
			return
		end
		local list = if isBarGuard then (if fixed then { fixed } else BAR_GUARD_PHRASE) else SmallTalk.phrases()
		SmallTalkService.speak(player, inst, list)
	end)
end

function SmallTalkService.init()
	Markers.each(Tags.Actor, registerGuest)
	for _, tag in { Tags.QuestGiver, Tags.Trader } do
		Markers.each(tag, function(inst)
			table.insert(named, inst)
		end)
	end
end

function SmallTalkService.start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, s in PlayerService.all() do
				if s.loaded then
					update(s)
				end
			end
		end
	end)
end

return SmallTalkService
