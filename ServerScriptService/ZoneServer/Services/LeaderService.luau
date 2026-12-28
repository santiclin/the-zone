--!strict
-- Командиры группировок (Data/Leaders). Пока их задание не закрыто, пули их не берут. Потом первый же выстрел
-- поднимает вместо стоящего на карте человека настоящего бойца с тем же лицом: он дерётся и может погибнуть.
-- Гибель записывается в Profile.fallen: от неё зависит желание, которое исполнит Монолит.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Config = require(Shared.Config)
local Leaders = require(ServerStorage.ZoneServer.Data.Leaders)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local AIService = require(script.Parent.AIService)
local CombatService = require(script.Parent.CombatService)
local FactionService = require(script.Parent.FactionService)
local PlayerService = require(script.Parent.PlayerService)
local ThrowService = require(script.Parent.ThrowService)

type Session = PlayerService.Session
type Post = {
	def: Leaders.LeaderDef,
	model: Model,
	root: BasePart,
	place: CFrame, -- где он стоит на карте
	npc: AIService.Npc?,
	quietSince: number, -- с какого времени он никого не видит
	toldAt: number,
}

local LeaderService = {}

local C = Config.Leaders
local AWAY = Vector3.new(0, 1500, 0) -- метки карты не удаляются, поэтому тело прячется вне мира
local posts: { Post } = {}

-- Стоит ли на карте тот, с кем говорят.
local function show(p: Post, here: boolean)
	if (p.model:GetAttribute("Absent") == true) ~= here then
		return
	end
	if not here then
		p.place = p.root.CFrame
	end
	p.model:SetAttribute("Absent", if here then nil else true)
	p.root.Anchored = true
	p.root.AssemblyLinearVelocity = Vector3.zero
	p.root.CFrame = if here then p.place else p.place + AWAY
end

local function recall(p: Post)
	local npc = p.npc
	p.npc = nil
	if npc then
		npc.onRemoved = nil
		AIService.despawn(npc)
	end
end

local function restore(s: Session)
	local fallen = s.profile.fallen or {}
	for _, p in posts do
		recall(p)
		show(p, not fallen[p.def.id])
	end
end

local function fell(p: Post)
	for _, s in PlayerService.all() do
		if not s.loaded then
			continue
		end
		local fallen = table.clone(s.profile.fallen or {})
		fallen[p.def.id] = true
		s.profile.fallen = fallen
		PlayerService.notify(s.player, "Danger", p.def.fallen, 8)
		FactionService.deed(s, C.Murder)
	end
end

local function provoke(s: Session, p: Post, damage: number)
	if p.npc or p.model:GetAttribute("Absent") == true then
		return
	end
	if s.profile.quests.completed[p.def.quest] == nil then
		if os.clock() - p.toldAt > 6 then
			p.toldAt = os.clock()
			PlayerService.notify(
				s.player,
				"Info",
				p.def.name .. " вам ещё нужен: его задание не закрыто"
			)
		end
		return
	end
	local a = Npcs.get(p.def.archetype)
	if a == nil then
		return
	end
	local floor = p.root.Position
	local npc = AIService.spawn(a, floor, {
		faction = p.def.faction,
		assetHint = p.def.look,
		name = p.def.name,
		score = C.Score,
		radius = 10,
		anchor = floor,
		must = true,
		onRemoved = function(_, died)
			p.npc = nil
			if died then
				fell(p)
			else
				show(p, true) -- отстал: снова стоит на своём месте
			end
		end,
	})
	if npc == nil then
		return
	end
	p.npc = npc
	p.quietSince = os.clock()
	show(p, false)
	FactionService.change(s, p.def.faction, C.Betrayal)
	AIService.damage(npc, damage, "Bullet", s.player)
end

local function register(inst: Instance)
	local def = Leaders.get(Markers.str(inst, "GiverId"))
	local root = inst:FindFirstChild("HumanoidRootPart")
	if def == nil or not inst:IsA("Model") or not (root and root:IsA("BasePart")) then
		return
	end
	for _, p in posts do
		if p.model == inst then
			return
		end
	end
	table.insert(posts, {
		def = def,
		model = inst,
		root = root,
		place = root.CFrame,
		npc = nil,
		quietSince = 0,
		toldAt = 0,
	})
end

function LeaderService.init()
	Markers.each(Tags.QuestGiver, register)
	table.insert(CombatService.struck, function(s, part, damage)
		for _, p in posts do
			if part:IsDescendantOf(p.model) then
				provoke(s, p, damage)
				return true
			end
		end
		return false
	end)
	ThrowService.burst:Connect(function(player, position, radius, damage)
		local s = if player then PlayerService.alive(player) else nil
		if s == nil then
			return
		end
		for _, p in posts do
			if (p.root.Position - position).Magnitude < radius * 0.7 then
				provoke(s, p, damage * 0.5)
			end
		end
	end)
	PlayerService.Loaded:Connect(restore)
	PlayerService.Reset:Connect(restore)
end

function LeaderService.start()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, p in posts do
				local npc = p.npc
				if npc == nil then
					continue
				end
				if npc.target or npc.foe then
					p.quietSince = os.clock()
				elseif os.clock() - p.quietSince > C.Calm then
					AIService.despawn(npc)
				end
			end
		end
	end)
end

return LeaderService
