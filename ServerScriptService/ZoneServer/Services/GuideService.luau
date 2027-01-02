--!strict
-- Проводники: за деньги доводят до лагеря, где игрок уже был. Экран гаснет, время идёт вперёд.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Tags = require(Shared.Tags)
local Types = require(Shared.Types)

local Guides = require(ServerStorage.ZoneServer.Data.Guides)
local Quests = require(ServerStorage.ZoneServer.Data.Quests)
local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local Trek = require(ServerStorage.ZoneServer.Core.Trek)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local Metrics = require(Lib.Metrics)
local Net = require(Lib.Net)
local AIService = require(script.Parent.AIService)
local CaptiveService = require(script.Parent.CaptiveService)
local PassageService = require(script.Parent.PassageService)
local PlayerService = require(script.Parent.PlayerService)
local RespawnService = require(script.Parent.RespawnService)
local TraderService = require(script.Parent.TraderService)
local WorldEventService = require(script.Parent.WorldEventService)

type Session = PlayerService.Session
type Offer = { camp: Guides.Camp, to: CFrame, price: number, hours: number }

local GuideService = {}

local C = Config.Guide
local HOW = 100 -- номер вопроса «как ты ходишь»
local spawns: { [string]: Instance } = {}

local function at(id: string): Vector3?
	local inst = spawns[id]
	return if inst then Markers.position(inst) else nil
end

-- Где игрок окажется: у костра лагеря, лицом к тамошнему проводнику.
local function arrival(camp: Guides.Camp): CFrame
	local cf = RespawnService.spawnCFrame(spawns[camp.id])
	for _, inst in Markers.all(Tags.QuestGiver) do
		local there = if Markers.str(inst, "GiverId") == camp.guide then Markers.position(inst) else nil
		if there then
			local way = (there - cf.Position) * Vector3.new(1, 0, 1)
			return if way.Magnitude > 1 then CFrame.lookAt(cf.Position, cf.Position + way) else cf
		end
	end
	return cf
end

local function past(s: Session): Trek.Past
	local done: { [string]: boolean } = {}
	for id in s.profile.quests.completed do
		local def = Quests.get(id)
		if def then
			done[def.giver] = true
		end
	end
	return { camps = s.profile.camps, respawnPoint = s.profile.respawnPoint, done = done }
end

local function offers(s: Session, guide: string): { Offer }
	local home = Guides.home(guide)
	local from = if home then at(home.id) else nil
	local out: { Offer } = {}
	if home == nil or from == nil then
		return out
	end
	local was = past(s)
	for _, camp in Guides.Camps do
		local to = at(camp.id)
		if camp ~= home and to and Trek.known(camp, was) then
			local distance = (to - from).Magnitude
			table.insert(out, {
				camp = camp,
				to = arrival(camp),
				price = Trek.price(distance),
				hours = Trek.hours(distance),
			})
		end
	end
	return out
end

local function view(s: Session, guide: string, text: string?): (string, { Types.DialogChoice })
	local list = offers(s, guide)
	local choices: { Types.DialogChoice } = {}
	for i, o in list do
		table.insert(choices, {
			index = i,
			text = ("Отведи меня %s (%d руб., %d ч)"):format(o.camp.into, o.price, o.hours),
		})
	end
	table.insert(choices, { index = HOW, text = Guides.How })
	return text or (if #list > 0 then Guides.Ask else Guides.Nowhere), choices
end

-- Почему сейчас не поведёт. nil — можно идти.
local function refusal(s: Session, o: Offer): string?
	local R = Guides.Refusals
	local inv = s.profile.inventory
	local here = if s.root then s.root.Position else Vector3.zero
	if RespawnService.staged(s) then
		return R.Finale
	elseif WorldEventService.emissionPhase() ~= "Calm" then
		return R.Emission
	elseif s.profile.stats.bleeding > 0 then
		return R.Bleeding
	elseif InventoryCore.weight(inv) > InventoryCore.maxWeight(inv) then
		return R.Weight
	elseif CaptiveService.leads(s) then
		return R.Escort
	elseif AIService.hostilesNear(s, here, C.Quiet) > 0 then
		return R.Hostiles
	elseif AIService.besieged(s, o.to.Position) then
		return R.Besieged
	elseif inv.money < o.price then
		return R.Money:format(o.price)
	end
	return nil
end

local function go(s: Session, o: Offer)
	local player = s.player
	s.interaction = nil
	Net.send(player, "InteractionClosed")
	local inv = s.profile.inventory
	inv.money -= o.price
	Metrics.money(player, -o.price, inv.money, "Shop", "guide")
	PlayerService.markDirty(s, "Inventory")
	local from = if s.root then s.root.Position else o.to.Position
	PassageService.go(s, nil, o.camp.name, from, o.to, o.hours, function()
		-- мир перематывается, пока экран чёрный
		Lighting.ClockTime = (Lighting.ClockTime + o.hours) % 24
		WorldEventService.skip(o.hours * Config.Night.SecondsPerHour)
		Trek.walk(s.profile.stats, o.hours)
		PlayerService.markDirty(s, "State")
	end)
end

local function choose(s: Session, guide: string, index: number): (string?, { Types.DialogChoice })
	if index == HOW then
		return view(s, guide, Guides.Habits[guide])
	end
	local o = offers(s, guide)[index]
	if o == nil or PassageService.busy(s.player) then
		return nil, {}
	end
	local why = refusal(s, o)
	if why then
		return view(s, guide, why)
	end
	task.spawn(go, s, o)
	return Guides.Gone, {}
end

function GuideService.init()
	for _, camp in Guides.Camps do
		TraderService.scripts[camp.guide] = { view = view, choose = choose }
	end
	Markers.each(Tags.PlayerSpawn, function(inst)
		local id = Markers.str(inst, "SpawnId")
		if id and Guides.camp(id) then
			spawns[id] = inst
		end
	end)
end

-- Дошёл сам: дорогу теперь знают и проводники.
function GuideService.start()
	task.spawn(function()
		while true do
			task.wait(C.Tick)
			for _, s in PlayerService.all() do
				if not s.loaded or s.dead or s.staged or s.root == nil then
					continue
				end
				for id in spawns do
					local place = at(id)
					local camps = s.profile.camps
					if place and (place - s.root.Position).Magnitude < C.Near and not (camps and camps[id]) then
						local known = camps or {}
						known[id] = true
						s.profile.camps = known
					end
				end
			end
		end
	end)
end

return GuideService
