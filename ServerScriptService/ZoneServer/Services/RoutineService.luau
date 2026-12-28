--!strict
-- Распорядок неподвижных персонажей карты: торговцы и квестодатели ходят между своими местами и чем-то заняты.
-- Места стоят на карте: тег Zone_ActorPost, атрибуты Actor (имя модели), Order, Act, Stay. Перёд маркера — куда смотреть.
-- Между соседними по порядку местами должна быть прямая дорога без мебели.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Tags = require(ReplicatedStorage.Zone.Shared.Tags)
local Markers = require(script.Parent.Parent.Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)

local RoutineService = {}

local PACE = 4.6 -- шаг вразвалку, studs/с
local TURN = 3.4 -- рад/с
local NOTICE, FORGET = 8, 13 -- ближе первого персонаж замечает игрока, дальше второго забывает
local GREET = 5 -- сколько смотрит на подошедшего, с
local ACTIVE = 160 -- дальше от игрока никто не ходит
local FLAT = Vector3.new(1, 0, 1)

type Post = { at: Vector3, look: Vector3, act: string, stay: number, order: number }
type Actor = {
	model: Model,
	id: string?,
	root: BasePart,
	humanoid: Humanoid,
	posts: { Post },
	index: number,
	walking: boolean,
	leaving: boolean, -- место уже выбрано, осталось повернуться и пойти
	deadline: number,
	leaveAt: number,
	greeted: boolean,
	greetUntil: number,
	act: string,
}
local actors: { Actor } = {}
local rng = Random.new()

local function setAct(a: Actor, act: string)
	if a.act ~= act then
		a.act = act
		a.model:SetAttribute("ZoneAct", act)
	end
end

local function stop(a: Actor)
	if a.walking then
		a.walking = false
		a.root.AssemblyLinearVelocity = Vector3.zero
		a.root.Anchored = true
	end
end

-- true — уже смотрит туда
local function face(a: Actor, direction: Vector3, dt: number): boolean
	local flat = direction * FLAT
	if flat.Magnitude < 0.05 then
		return true
	end
	local look = a.root.CFrame.LookVector
	local wanted = math.atan2(-flat.X, -flat.Z)
	local yaw = math.atan2(-look.X, -look.Z)
	local left = (wanted - yaw + math.pi) % (2 * math.pi) - math.pi
	if math.abs(left) < 0.03 then
		return true
	end
	a.root.CFrame = CFrame.new(a.root.Position) * CFrame.Angles(0, yaw + math.clamp(left, -TURN * dt, TURN * dt), 0)
	return false
end

local function arrive(a: Actor, now: number)
	stop(a)
	a.leaveAt = now + a.posts[a.index].stay * rng:NextNumber(0.75, 1.35)
end

local function step(a: Actor, dt: number, now: number)
	local position = a.root.Position
	local near: Vector3?, best = nil, ACTIVE
	local talking = false
	for _, s in PlayerService.all() do
		local root = s.root
		if root and not s.dead then
			local distance = (root.Position - position).Magnitude
			local mine = a.id ~= nil and s.interaction ~= nil and s.interaction.id == a.id
			if mine or (distance < best and not talking) then
				near, best = root.Position, distance
				talking = mine
			end
		end
	end
	if near == nil then
		if a.walking then
			a.leaving = true
		end
		stop(a)
		return
	end
	if best > FORGET then
		a.greeted = false
	elseif best < NOTICE and not a.greeted then
		a.greeted = true
		a.greetUntil = now + GREET
	end
	if talking or now < a.greetUntil then
		if a.walking then
			a.leaving = true
		end
		stop(a)
		setAct(a, "")
		face(a, near - position, dt)
		a.leaveAt = math.max(a.leaveAt, now + 1.5)
		return
	end
	local post = a.posts[a.index]
	if a.walking then
		if ((post.at - position) * FLAT).Magnitude < 0.6 or now > a.deadline then
			arrive(a, now)
		end
		return
	end
	if now >= a.leaveAt and #a.posts > 1 and not a.leaving then
		setAct(a, "")
		a.index = a.index % #a.posts + 1
		a.leaving = true
		post = a.posts[a.index]
	end
	local offset = (post.at - position) * FLAT
	if a.leaving and offset.Magnitude > 0.8 then
		-- сначала повернуться, потом идти
		if face(a, offset, dt) then
			a.walking = true
			a.leaving = false
			a.deadline = now + offset.Magnitude / PACE + 3
			a.root.Anchored = false
			pcall(function()
				a.root:SetNetworkOwner(nil)
			end)
			a.humanoid:MoveTo(Vector3.new(post.at.X, position.Y, post.at.Z))
		end
		return
	end
	if a.leaving then -- место рядом, идти не нужно
		a.leaving = false
		arrive(a, now)
	end
	if face(a, post.look, dt) then
		setAct(a, post.act)
	end
end

local function register(model: Model, posts: { Post })
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) then
		return
	end
	table.sort(posts, function(x, y)
		return x.order < y.order
	end)
	humanoid.WalkSpeed = PACE
	humanoid.BreakJointsOnDeath = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	table.insert(actors, {
		model = model,
		id = Markers.str(model, "TraderId") or Markers.str(model, "GiverId") or "guest_" .. model.Name,
		root = root,
		humanoid = humanoid,
		posts = posts,
		index = 1,
		walking = false,
		leaving = false,
		deadline = 0,
		leaveAt = os.clock() + rng:NextNumber(4, 10),
		greeted = false,
		greetUntil = 0,
		act = "",
	})
end

function RoutineService.init() end

function RoutineService.start()
	local byActor: { [string]: { Post } } = {}
	for _, inst in Markers.all(Tags.ActorPost) do
		local name = Markers.str(inst, "Actor")
		if name and inst:IsA("BasePart") then
			local list = byActor[name] or {}
			byActor[name] = list
			table.insert(list, {
				at = inst.Position,
				look = inst.CFrame.LookVector,
				act = Markers.str(inst, "Act", "") :: string,
				stay = Markers.num(inst, "Stay", 12),
				order = Markers.num(inst, "Order", #list + 1),
			})
		end
	end
	for _, inst in Markers.all(Tags.Actor) do
		local posts = byActor[inst.Name]
		if posts and inst:IsA("Model") then
			register(inst, posts)
		end
	end
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for _, a in actors do
			if a.model.Parent and a.model:GetAttribute("Absent") ~= true then -- убитого командира на карте нет
				step(a, dt, now)
			end
		end
	end)
end

return RoutineService
