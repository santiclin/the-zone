--!strict
-- Обычные мирные люди Зоны: бойцы точек и отрядов, посетители баров и арены.
-- Игрок обращается, человек говорит одну фразу. Окна разговора нет: оно только у торговцев и заказчиков.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Tags = require(ReplicatedStorage.Zone.Shared.Tags)
local SmallTalk = require(ServerStorage.ZoneServer.Data.SmallTalk)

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
local PAUSE = 2 -- один человек не тараторит
local LOOK = 4 -- столько секунд он смотрит на игрока

local rng = Random.new()
local prompts: { [string]: ProximityPrompt } = {} -- NpcId -> подсказка
local last: { [Instance]: { text: string, at: number } } = setmetatable({}, { __mode = "k" }) :: any

-- Человек говорит фразу вслух: клиент показывает её над головой.
function SmallTalkService.speak(player: Player, who: Instance, list: { string })
	local before = last[who]
	local now = os.clock()
	if before and now - before.at < PAUSE and (#list > 1 or before.text == list[1]) then
		return
	end
	local text = SmallTalk.pick(list, if before then before.text else nil, rng:NextNumber())
	last[who] = { text = text, at = now }
	Net.send(player, "Phrase", who, text)
end

local function context(resting: boolean): SmallTalk.Context
	local hour = Lighting.ClockTime
	return { night = hour < 6 or hour >= 21, resting = resting }
end

local function open(player: Player, npc: AIService.Npc)
	local s = PlayerService.alive(player)
	if s == nil or s.held or not AIService.sociable(npc, s) then
		return
	end
	AIService.listen(npc, player, LOOK)
	SmallTalkService.speak(player, npc.model, SmallTalk.phrases(npc.faction, context(npc.state == "Rest")))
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
				{ kind = "Talk", action = "Поговорить", object = npc.name, distance = REACH }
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
		SmallTalkService.speak(player, inst, SmallTalk.phrases(faction, context(false)))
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
