--!strict
-- Тела людей. Свой, увидевший убитого, подходит и осматривается, соседи минуту настороже: не садятся
-- отдыхать и глядят по сторонам. Стрелять никто не начинает, пока сам не увидит врага.
-- Тело можно оттащить: сервер двигает настоящую модель, а копию на экране тянет за ней Client/Ragdoll.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Zone.Shared.Config)
local Tags = require(ReplicatedStorage.Zone.Shared.Tags)
local Types = require(ReplicatedStorage.Zone.Shared.Types)

local Bodies = require(ServerStorage.ZoneServer.Core.Bodies)
local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local Night = require(ServerStorage.ZoneServer.Core.Night)
local Lines = require(ServerStorage.ZoneServer.Data.BodyLines)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Markers = require(Lib.Markers)
local AIService = require(script.Parent.AIService)
local CombatService = require(script.Parent.CombatService)
local InventoryService = require(script.Parent.InventoryService)
local LootService = require(script.Parent.LootService)
local PlayerService = require(script.Parent.PlayerService)
local SmallTalkService = require(script.Parent.SmallTalkService)

local BodyService = {}

local C = Config.Bodies
local rng = Random.new()

type Body = { npc: AIService.Npc, at: number, known: { [AIService.Npc]: boolean } }
type Search = { at: Vector3, till: number, reached: boolean }
type Gaze = { first: Vector3, step: number, turnAt: number }

local bodies: { Body } = {}
local searches: { [AIService.Npc]: Search } = {}
local gazes: { [AIService.Npc]: Gaze } = {}
local corpses: { [Instance]: Model? } = {} -- корень тела человека -> модель
local hauled: { [Player]: Model? } = {} -- кто какое тело тащит

-- Людей и сами тела взгляд обходит.
local function blockers(): { any }
	local list: { any } = { Workspace:FindFirstChild("ZoneNpcs") }
	for _, s in PlayerService.all() do
		if s.character then
			table.insert(list, s.character)
		end
	end
	return list
end

local function calm(npc: AIService.Npc): boolean
	return npc.alive
		and npc.nearPlayer
		and npc.archetype.kind == "Human"
		and not npc.archetype.mindless
		and npc.bout == nil
		and not npc.sworn
		and not npc.spared
		and not AIService.inCombat(npc)
end

local function sees(npc: AIService.Npc, at: Vector3, range: number, skip: { any }): boolean
	local eye = npc.root.Position + Vector3.new(0, npc.root.Size.Y * 0.4, 0)
	local to = at + Vector3.new(0, 0.6, 0) - eye
	return Bodies.inView(npc.root.CFrame.LookVector, to, npc.archetype.fov, range)
		and Markers.raycast(eye, to, skip) == nil
end

local function found(npc: AIService.Npc, at: Vector3, now: number)
	searches[npc] = { at = at, till = now + C.Trip, reached = false }
	gazes[npc] = nil
	for _, other in AIService.within(at, C.Neighbours) do
		if other.faction == npc.faction and calm(other) then
			other.waryUntil = now + C.Wary
		end
	end
	npc.waryUntil = now + C.Wary
	for _, s in PlayerService.all() do
		if s.root and not s.dead and (s.root.Position - npc.root.Position).Magnitude < C.Hear then
			SmallTalkService.speak(s.player, npc.model, Lines.found, true)
		end
	end
end

local function scan(now: number)
	local skip = blockers()
	local range = C.See * Night.sight("Human", Night.darkness(Lighting.ClockTime), false)
	for i = #bodies, 1, -1 do
		local body = bodies[i]
		local dead = body.npc
		if dead.model.Parent == nil then
			table.remove(bodies, i)
			continue
		end
		if now - body.at < C.Settle then
			continue -- ещё падает
		end
		local at = dead.root.Position
		for _, npc in AIService.within(at, range) do
			if npc.faction ~= dead.faction or body.known[npc] or not calm(npc) or not sees(npc, at, range, skip) then
				continue
			end
			body.known[npc] = true
			if not Bodies.expected(body.at, math.max(npc.lastSeen, npc.foeLastSeen, npc.hurtAt)) then
				table.remove(bodies, i) -- второй раз то же тело никого не поднимает
				found(npc, at, now)
				break
			end
		end
	end
end

local function gaze(npc: AIService.Npc, first: Vector3, now: number): Vector3
	local g = gazes[npc]
	if g == nil then
		g = { first = first, step = 0, turnAt = now + C.Glance }
		gazes[npc] = g
	elseif now > g.turnAt then
		g.step += 1
		g.turnAt = now + C.Glance * rng:NextNumber(0.7, 1.4)
	end
	return npc.root.Position + Bodies.glance(g.first, g.step) * 20
end

-- Зовёт AIService для того, кому не с кем драться. Возвращает, куда идти или куда смотреть стоя.
local function wary(npc: AIService.Npc, now: number): (Vector3?, Vector3?)
	local search: Search? = searches[npc]
	if search and now > search.till then
		searches[npc] = nil
		gazes[npc] = nil
		search = nil
	end
	if search then
		local to = search.at - npc.root.Position
		if not search.reached then
			if (to * Vector3.new(1, 0, 1)).Magnitude > C.Reach then
				return search.at, nil
			end
			search.reached = true
			search.till = now + C.Look
		end
		return nil, gaze(npc, to, now)
	end
	if now < npc.waryUntil then
		local goal = npc.goal
		local walking = goal ~= nil and ((goal - npc.root.Position) * Vector3.new(1, 0, 1)).Magnitude > C.Arrived
		if goal and not (walking and now < npc.nextMoveAt + C.Pause) then
			npc.goal = nil
			npc.nextMoveAt = now + C.Pause
		end
		if npc.goal == nil and now < npc.nextMoveAt then
			return nil, gaze(npc, npc.root.CFrame.LookVector, now)
		end
	end
	gazes[npc] = nil
	return nil, nil
end

-- ============================================================ перетаскивание

local function prompts(model: Model, on: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			d.Enabled = on
		end
	end
end

local function release(player: Player)
	local model = hauled[player]
	if model == nil then
		return
	end
	hauled[player] = nil
	model:SetAttribute("ZoneDragger", nil)
	prompts(model, true)
	player:SetAttribute("ZoneDragging", nil)
	local s = PlayerService.get(player)
	if s then
		s.burden = false
	end
end

-- Подтянуть тело к игроку: не сквозь стену и по земле.
local function pull(root: BasePart, holder: Vector3)
	local goal = Bodies.trail(root.Position, holder, C.Rope)
	if goal == nil then
		return
	end
	local skip = blockers()
	local way = goal - holder
	local hit = Markers.raycast(holder, way, skip)
	if hit then
		goal = holder + way.Unit * math.max(0, hit.Distance - 1)
	end
	local ground = Markers.below(goal, skip) or goal
	root.CFrame = CFrame.new(ground + Vector3.new(0, 0.6, 0)) * root.CFrame.Rotation
end

local function haul(player: Player, model: Model, root: BasePart)
	while hauled[player] == model do
		local s = PlayerService.alive(player)
		if
			s == nil
			or s.root == nil
			or s.staged
			or s.held
			or model.Parent == nil
			or InventoryCore.activeWeapon(s.profile.inventory) ~= nil -- достал оружие
			or (s.root.Position - root.Position).Magnitude > C.Lost
		then
			release(player)
			return
		end
		pull(root, s.root.Position)
		task.wait(C.Follow)
	end
end

local function take(player: Player, root: Instance?): Types.ActionResult
	local s = PlayerService.alive(player)
	local model = root and corpses[root]
	if s == nil or s.held or s.staged or hauled[player] or model == nil or not (root and root:IsA("BasePart")) then
		return Net.fail("TOO_FAR", "Отсюда уже не достать")
	end
	if model:GetAttribute("ZoneDragger") then
		return Net.fail("LOCKED", "Его уже тащат")
	end
	hauled[player] = model
	s.burden = true
	InventoryService.stopUse(s)
	CombatService.holster(s)
	prompts(model, false)
	model:SetAttribute("ZoneDragger", player.UserId)
	player:SetAttribute("ZoneDragging", true)
	Net.send(player, "InteractionClosed")
	task.spawn(haul, player, model, root)
	return Net.ok(nil, "")
end

-- Обыскивать больше нечего: окна нет, за тело берутся прямо подсказкой.
local function offer(root: Instance)
	if corpses[root] == nil or root.Parent == nil then
		return
	end
	local prompt = Markers.prompt(root, { kind = "Drag", action = "Тащить тело", distance = 9 })
	if prompt then
		Markers.triggered(prompt, function(player)
			take(player, root)
		end)
	end
end

function BodyService.init()
	Net.onInvoke("DragBody", function(player: Player, on: any): Types.ActionResult
		if on == true then
			return take(player, LootService.searched(player))
		end
		release(player)
		return Net.ok(nil, "")
	end)
	PlayerService.Removing:Connect(function(s)
		release(s.player)
	end)
	CollectionService:GetInstanceRemovedSignal(Tags.Stash):Connect(offer)
	AIService.wary = wary
	AIService.Died:Connect(function(npc)
		searches[npc] = nil
		gazes[npc] = nil
		if npc.archetype.kind == "Human" and npc.bout == nil then
			local root = npc.root
			corpses[root] = npc.model
			npc.model.Destroying:Connect(function()
				corpses[root] = nil
			end)
			if not CollectionService:HasTag(root, Tags.Stash) then
				offer(root)
			end
		end
		if npc.archetype.kind == "Human" and npc.bout == nil and not npc.sworn then
			table.insert(bodies, { npc = npc, at = os.clock(), known = {} })
		end
	end)
	PlayerService.Reset:Connect(function(s)
		table.clear(searches)
		release(s.player)
	end)
end

function BodyService.start()
	task.spawn(function()
		while true do
			task.wait(C.Tick)
			scan(os.clock())
			for _, list in { searches, gazes } :: { { [AIService.Npc]: any } } do
				for npc in list do
					if not npc.alive or npc.model.Parent == nil then
						list[npc] = nil
					end
				end
			end
		end
	end)
end

return BodyService
