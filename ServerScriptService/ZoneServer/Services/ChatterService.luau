--!strict
-- Люди разговаривают между собой: анекдоты, байки, новости. Игрок только слушает.
-- Говорят те, кто и так стоит рядом: бойцы у костров, отряды на привале, посетители баров.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Config = require(Shared.Config)
local Ranks = require(Shared.Ranks)

local Recorded = require(ReplicatedStorage.Zone.Client.PasserLines) -- длина записанных фраз
local Chatter = require(ServerStorage.ZoneServer.Data.Chatter)
local Conversation = require(ServerStorage.ZoneServer.Core.Conversation)
local Night = require(ServerStorage.ZoneServer.Core.Night)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local Net = require(Lib.Net)
local PlayerService = require(script.Parent.PlayerService)
local AIService = require(script.Parent.AIService)
local FactionService = require(script.Parent.FactionService)
local ALifeService = require(script.Parent.ALifeService)
local EventService = require(script.Parent.EventService)
local WorldEventService = require(script.Parent.WorldEventService)
local SmallTalkService = require(script.Parent.SmallTalkService)

type Session = PlayerService.Session

local ChatterService = {}

local C = Config.Chatter
local rng = Random.new()

type Speaker = { inst: Instance, npc: AIService.Npc?, faction: string, at: Vector3 }

local guests: { Instance } = {}
local heard: { [string]: number } = {}
local count = 0
local nextAt: { [Player]: number } = {}
local talking: { [Player]: boolean } = {}

local function fits(s: Session, speaker: Speaker): boolean
	local npc = speaker.npc
	if SmallTalkService.talking(speaker.inst) then
		return false -- ещё договаривает игроку
	end
	if npc then
		return AIService.sociable(npc, s) and npc.listen == nil
	end
	return speaker.inst:IsDescendantOf(workspace) and not FactionService.isHostile(s, speaker.faction)
end

local function speakers(s: Session, here: Vector3): { Speaker }
	local out: { Speaker } = {}
	for _, npc in AIService.all() do
		if npc.archetype.kind == "Human" and (npc.root.Position - here).Magnitude < C.Hear then
			local one: Speaker = { inst = npc.model, npc = npc, faction = npc.faction, at = npc.root.Position }
			if fits(s, one) then
				table.insert(out, one)
			end
		end
	end
	for _, inst in guests do
		local at = Markers.position(inst)
		if at and (at - here).Magnitude < C.Hear then
			local one: Speaker =
				{ inst = inst, npc = nil, faction = Markers.str(inst, "Faction", "Drifters") or "Drifters", at = at }
			if fits(s, one) then
				table.insert(out, one)
			end
		end
	end
	table.sort(out, function(a, b)
		return (a.at - here).Magnitude < (b.at - here).Magnitude
	end)
	return out
end

-- Ближайший к игроку человек и те, кто стоит рядом с ним.
local function circle(list: { Speaker }): { Speaker }
	for _, first in list do
		local group = { first }
		for _, other in list do
			if other ~= first and #group < 4 and (other.at - first.at).Magnitude < C.Circle then
				table.insert(group, other)
			end
		end
		if #group >= 2 then
			return group
		end
	end
	return {}
end

local function perform(s: Session, group: { Speaker }, talk: Chatter.Talk, words: { [string]: string })
	for _, line in talk.lines do
		local who = group[line.who]
		local root = s.root
		if root == nil or s.interaction ~= nil or AIService.hunted(s.player) then
			return
		end
		local near = false
		for _, one in group do
			local at = if one.npc then one.npc.root.Position else one.at
			near = near or (at - root.Position).Magnitude < C.Hear * 1.3
			if not fits(s, one) then
				return
			end
		end
		if not near then
			return
		end
		local text = Conversation.fill(line.text, words)
		local seconds = Conversation.seconds(text, Recorded.talk_a[text] or Recorded.talk_b[text])
		for _, one in group do
			if one.npc then
				-- слушают говорящего, говорящий смотрит на соседа
				local other = if one == who then group[if line.who == 1 then 2 else 1] else who
				local at = if other.npc then other.npc.root.Position else other.at
				AIService.converse(one.npc, at, seconds + 1.5)
			end
		end
		SmallTalkService.occupy(who.inst, text, seconds)
		Net.send(s.player, "Overheard", who.inst, text, seconds)
		task.wait(seconds + C.Pause)
	end
end

local function try(s: Session)
	local root = s.root
	if root == nil then
		return
	end
	local group = circle(speakers(s, root.Position))
	if #group < 2 then
		return
	end
	local events: { [string]: boolean } = {}
	for _, def in EventService.current() do
		events[def.kind] = true
	end
	local rumours = ALifeService.rumours()
	local rank, index = Ranks.of(s.profile.rating)
	local words: { [string]: string } = { rank = rank.low }
	if rumours.best then
		words.best = rumours.best
	end
	if rumours.place and rumours.owner then
		words.place, words.owner = rumours.place, rumours.owner
	end
	if rumours.job then
		words.team, words.where, words.job = rumours.job.team, rumours.job.where, rumours.job.job
	end
	local factions: { string } = {}
	for _, one in group do
		table.insert(factions, one.faction)
	end
	local scene: Conversation.Scene = {
		factions = factions,
		night = Night.is(Lighting.ClockTime),
		events = events,
		completed = s.profile.quests.completed,
		rank = index,
		words = words,
		heard = heard,
	}
	local talk = Conversation.choose(Chatter.all(), scene, function()
		return rng:NextNumber()
	end)
	local cast = if talk then Conversation.cast(talk, scene) else nil
	if talk == nil or cast == nil then
		return
	end
	local roles: { Speaker } = {}
	for _, i in cast do
		table.insert(roles, group[i])
	end
	count += 1
	heard[talk.id] = count
	talking[s.player] = true
	local ok, err = (pcall :: any)(perform, s, roles, talk, words)
	talking[s.player] = nil
	nextAt[s.player] = os.clock() + rng:NextNumber(C.EveryMin, C.EveryMax)
	if not ok then
		warn("[Zone] chatter error: " .. tostring(err))
	end
end

function ChatterService.init()
	Markers.each(Tags.Actor, function(inst)
		-- у торговцев, заказчиков и пленных свои разговоры
		if
			inst:IsA("Model")
			and Markers.str(inst, "TraderId") == nil
			and Markers.str(inst, "GiverId") == nil
			and not Markers.hasTag(inst, Tags.Captive)
		then
			table.insert(guests, inst)
		end
	end)
	PlayerService.Removing:Connect(function(s)
		nextAt[s.player] = nil
		talking[s.player] = nil
	end)
end

function ChatterService.start()
	task.spawn(function()
		while true do
			task.wait(1)
			if WorldEventService.emissionPhase() ~= "Calm" then
				continue
			end
			for player in PlayerService.all() do
				local s = PlayerService.alive(player)
				if s == nil or s.held or s.interaction or talking[player] then
					continue
				end
				local due = nextAt[player]
				if due == nil then
					nextAt[player] = os.clock() + C.First
				elseif os.clock() >= due then
					nextAt[player] = os.clock() + 3 -- рядом никого: скоро проверим снова
					task.spawn(try, s)
				end
			end
		end
	end)
end

return ChatterService
