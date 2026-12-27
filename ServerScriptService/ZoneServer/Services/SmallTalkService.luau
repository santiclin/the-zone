--!strict
-- Разговор с любым мирным человеком Зоны: бойцы точек и отрядов, посетители баров и арены.
-- Окно и ход разговора ведёт TraderService, здесь только подсказки и сами собеседники.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Tags = require(ReplicatedStorage.Zone.Shared.Tags)
local SmallTalk = require(ServerStorage.ZoneServer.Data.SmallTalk)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local AIService = require(script.Parent.AIService)
local ALifeService = require(script.Parent.ALifeService)
local TraderService = require(script.Parent.TraderService)

type Session = PlayerService.Session

local SmallTalkService = {}

local REACH = 7 -- ближе, чем у торговцев: подсказки прохожих не должны перебивать прилавок
local NOTICE = 26 -- дальше подсказка не нужна
local TICK = 0.3
local NEWS = 3

local prompts: { [string]: ProximityPrompt } = {} -- NpcId -> подсказка

local function context(position: Vector3, name: string, resting: boolean): SmallTalk.Context
	local region = EnvironmentService.regionAt(position)
	local hour = Lighting.ClockTime
	return {
		region = if region then region.id else nil,
		news = ALifeService.rumours(SmallTalk.seed(name) + math.floor(os.clock() / 240), NEWS),
		night = hour < 6 or hour >= 21,
		resting = resting,
	}
end

local function open(player: Player, npc: AIService.Npc)
	local s = PlayerService.alive(player)
	if s == nil or s.held or not AIService.sociable(npc, s) then
		return
	end
	local at = npc.root.Position
	TraderService.chat(player, npc.id, {
		name = npc.name,
		faction = npc.faction,
		look = Markers.str(npc.model, "Look"),
		tree = SmallTalk.build(npc.faction, npc.name, context(at, npc.name, npc.state == "Rest")),
		where = function()
			return if AIService.sociable(npc, s) then npc.root.Position else nil
		end,
	})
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
		return -- у него свой разговор (CaptiveService)
	end
	local name = Markers.str(inst, "DisplayName", "Бродяга") or "Бродяга"
	local faction = Markers.str(inst, "Faction", "Drifters") or "Drifters"
	local prompt =
		Markers.prompt(inst, { kind = "Talk", action = "Поговорить", object = name, distance = REACH })
	if prompt == nil then
		return
	end
	Markers.triggered(prompt, function(player)
		local at = Markers.position(inst)
		if at == nil then
			return
		end
		TraderService.chat(player, "guest_" .. inst.Name, {
			name = name,
			faction = faction,
			look = Markers.str(inst, "Look"),
			-- имя у гостей общее, характер берётся по модели
			tree = SmallTalk.build(faction, inst.Name, context(at, inst.Name, false)),
			where = function()
				return Markers.position(inst)
			end,
		})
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
				local it = s.interaction
				local npc = if it then AIService.get(it.id) else nil
				if npc then
					AIService.listen(npc, s.player, TICK * 4)
				end
			end
		end
	end)
end

return SmallTalkService
