--!strict
-- Враги бросают гранату в игрока, который засел в одном укрытии. Сам полёт и взрыв считает ThrowService.
-- Один из бойцов остаётся на месте и ждёт; перед броском кричит. Убьёшь его до броска, гранаты не будет.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Zone.Shared.Config)
local Tags = require(ReplicatedStorage.Zone.Shared.Tags)

local Grenades = require(ServerStorage.ZoneServer.Core.Grenades)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Markers = require(Lib.Markers)
local AIService = require(script.Parent.AIService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local PlayerService = require(script.Parent.PlayerService)
local ThrowService = require(script.Parent.ThrowService)

local C = Config.EnemyGrenade
local TIMES = { 0.65, 0.8, 1, 1.2 } -- время полёта: чем дольше, тем выше дуга
local STEPS = 12
local BYSTANDERS = { Tags.QuestGiver, Tags.Trader, Tags.Captive, Tags.Actor }

local GrenadeService = {}

local dens: { [Player]: Grenades.Den } = {}
local winding: { [any]: number } = {} -- кто замахнулся и до какого времени
local waiting: { [Player]: { npc: any, till: number } } = {} -- кто из бойцов ждёт

-- Рядом с местом взрыва никого лишнего: ни своих, ни заказчиков, ни лагеря.
local function clear(at: Vector3): boolean
	for _, npc in AIService.within(at, C.Clear) do
		if npc.archetype.kind == "Human" then
			return false
		end
	end
	for _, tag in BYSTANDERS do
		for _, inst in CollectionService:GetTagged(tag) do
			local place = Markers.position(inst)
			if place and (place - at).Magnitude < C.Clear then
				return false
			end
		end
	end
	for _, side in { Vector3.zero, Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		if EnvironmentService.isCombatDisabled(at + side * C.Clear) then
			return false
		end
	end
	return true
end

-- Самая низкая дуга, которая проходит над укрытием. nil: мешает стена или потолок.
local function aim(npc: AIService.Npc, goal: Vector3): (Vector3?, Vector3?, number)
	local root = npc.root
	local flat = (goal - root.Position) * Vector3.new(1, 0, 1)
	if flat.Magnitude < 1 then
		return nil, nil, 0
	end
	local from = root.Position + Vector3.new(0, root.Size.Y * 0.6, 0) + flat.Unit
	local to = goal - Vector3.new(0, 2, 0)
	local ignore: { any } = { npc.model, Workspace:FindFirstChild("ZoneNpcs"), Workspace:FindFirstChild("ZoneThrown") }
	for _, s in PlayerService.all() do
		if s.character then
			table.insert(ignore, s.character)
		end
	end
	for _, time in TIMES do
		local velocity = Grenades.velocity(from, to, time, Workspace.Gravity)
		local last, free = from, true
		for i = 1, STEPS do
			local at = Grenades.point(from, velocity, time * i / STEPS, Workspace.Gravity)
			local hit = Markers.raycast(last, at - last, ignore)
			if hit then
				free = (hit.Position - to).Magnitude < C.Miss
				break
			end
			last = at
		end
		if free then
			return from, velocity, time
		end
	end
	return nil, nil, 0
end

local function release(npc: AIService.Npc, goal: Vector3)
	winding[npc] = nil
	if not npc.alive then
		return -- не успел
	end
	local from, velocity, time = aim(npc, goal)
	if from and velocity then
		ThrowService.toss(
			from,
			velocity,
			time,
			{ kind = "Grenade", damage = C.Damage, radius = C.Radius, fuse = C.Fuse }
		)
	end
end

-- Зовёт AIService для стрелка, у которого есть цель. true: он занят гранатой и должен стоять.
local function consider(
	npc: AIService.Npc,
	s: PlayerService.Session,
	goal: Vector3,
	visible: boolean,
	now: number
): boolean
	local till = winding[npc]
	if till then
		return now < till
	end
	local root = s.root
	if root == nil then
		return false
	end
	local den = dens[s.player]
	if den == nil then
		den = Grenades.den(root.Position, now)
		dens[s.player] = den
	end
	Grenades.track(den, root.Position, now, visible)
	if visible or not npc.archetype.grenades or npc.bout or npc.sworn then
		return false
	end
	local choice = Grenades.decide(den, now, (goal - npc.root.Position).Magnitude)
	if choice == nil then
		return false
	end
	local other = waiting[s.player]
	if other and other.npc ~= npc and other.npc.alive and now < other.till then
		return false -- ждёт уже другой, остальные идут вперёд
	end
	waiting[s.player] = { npc = npc, till = now + 1 }
	if choice == "Wait" then
		return true
	end
	if not clear(goal) or aim(npc, goal) == nil then
		den.nextAt = now + C.Retry
		return false
	end
	den.nextAt = now + C.Pause
	winding[npc] = now + C.Windup
	npc.lastSeen = now -- после броска идёт проверить, а не забывает про игрока
	Net.sendAll("GrenadeOut", npc.model)
	task.delay(C.Windup, release, npc, goal)
	return true
end

function GrenadeService.init()
	AIService.lob = consider
	PlayerService.Removing:Connect(function(s)
		dens[s.player] = nil
		waiting[s.player] = nil
	end)
end

function GrenadeService.start() end

return GrenadeService
