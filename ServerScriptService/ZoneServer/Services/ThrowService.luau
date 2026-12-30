--!strict
-- Метательные предметы: болт разряжает аномалию, граната взрывается по таймеру. Здесь же летят снаряды гранатомётов.
-- Клиент присылает только предмет и направление; полёт, взрыв и урон считает сервер.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Types = require(Shared.Types)

local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local Throwing = require(ServerStorage.ZoneServer.Core.Throwing)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Markers = require(Lib.Markers)
local Signal = require(Lib.Signal)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)
local VitalsService = require(script.Parent.VitalsService)
local AIService = require(script.Parent.AIService)
local AnomalyService = require(script.Parent.AnomalyService)

local ThrowService = {}

-- Взрыв: кто бросил, где, радиус и урон. Для предметов карты, которые можно разбить.
ThrowService.burst = Signal.new() :: Signal.Signal<Player?, Vector3, number, number>

local T = Config.Throwing
local folder: Folder

-- player: кто взорвал. nil: граната врага, она бьёт всех игроков.
local function blast(
	player: Player?,
	position: Vector3,
	damage: number,
	radius: number,
	penetration: number,
	source: string
)
	-- центр чуть выше земли, чтобы неровность пола не закрывала цель
	local center = position + Vector3.new(0, 1, 0)
	local npcFolder = Workspace:FindFirstChild("ZoneNpcs")

	local victims = AIService.within(center, radius)
	local characters: { any } = { folder, npcFolder }
	for _, s in PlayerService.all() do
		if s.character then
			table.insert(characters, s.character)
		end
	end
	local function reaches(target: Vector3): boolean
		return Markers.raycast(center, target - center, characters) == nil
	end

	-- бросивший мог выйти, пока горел запал
	local attacker = if player and player.Parent then player else nil
	local hits: { Types.HitInfo } = {}
	for _, npc in victims do
		local at = npc.root.Position
		if reaches(at) then
			local amount = damage * Throwing.blastFactor((at - center).Magnitude, radius)
			local applied, killed = AIService.damage(npc, amount, "Bullet", attacker, penetration)
			table.insert(hits, {
				position = at,
				targetId = npc.id,
				damage = math.floor(applied * 10) / 10,
				headshot = false,
				killed = killed,
			})
		end
	end
	for _, s in PlayerService.all() do
		if s.loaded and not s.dead and s.root and (player == nil or s.player == player or Config.Combat.AllowPvP) then
			local at = s.root.Position
			local factor = Throwing.blastFactor((at - center).Magnitude, radius)
			if factor > 0 and reaches(at) then
				VitalsService.damage(s.player, damage * factor, "Bullet", {
					source = source,
					sourcePosition = center,
					penetration = penetration,
				})
			end
		end
	end
	ThrowService.burst:Fire(attacker, center, radius, damage)
	if player then
		AIService.noise(center, T.BlastNoise, player)
	end
	Net.sendAll("Explosion", center, radius)
	if #hits > 0 and attacker then
		Net.send(attacker, "HitConfirm", -1, hits)
	end
end

-- Вид предмета: модель из ViewWeapons.Thrown, приваренная к невидимому телу. Нет модели: видно само тело.
local function dress(part: BasePart, kind: string)
	local zone = ReplicatedStorage:FindFirstChild("Zone")
	local assets = zone and zone:FindFirstChild("WorldAssets")
	local weapons = assets and assets:FindFirstChild("ViewWeapons")
	local thrown = weapons and weapons:FindFirstChild("Thrown")
	local look = thrown and thrown:FindFirstChild(kind)
	if not look then
		return
	end
	part.Transparency = 1
	for _, piece in look:GetChildren() do
		if piece:IsA("BasePart") then
			local clone = piece:Clone()
			clone.CFrame = part.CFrame * piece.CFrame
			clone.Anchored = false
			clone.Massless = true
			clone.Parent = part
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = clone
			weld.Parent = clone
		end
	end
end

local function launch(
	player: Player?,
	id: string,
	origin: Vector3,
	velocity: Vector3,
	stats: Types.ThrowableStats
): BasePart
	local part = Instance.new("Part")
	part.Name = "Thrown_" .. id
	part.Size = if stats.kind == "Bolt" then Vector3.new(0.36, 0.17, 0.17) else Vector3.new(0.42, 0.5, 0.42)
	part.Color = if stats.kind == "Bolt" then Color3.fromRGB(150, 140, 125) else Color3.fromRGB(70, 80, 55)
	part.Material = Enum.Material.Metal
	part.CanQuery = false
	part.CFrame = CFrame.lookAt(origin, origin + velocity)
	part:SetAttribute("Hostile", player == nil)
	dress(part, stats.kind)
	part.Parent = folder
	part:SetNetworkOwner(nil)
	part.AssemblyAngularVelocity = Vector3.new(math.random(-14, 14), math.random(-14, 14), math.random(-14, 14))
	part.AssemblyLinearVelocity = velocity

	task.spawn(function()
		local deadline = os.clock() + (if stats.kind == "Bolt" then T.BoltLifetime else stats.fuse or 3)
		local discharged = false
		while os.clock() < deadline and part.Parent do
			if stats.kind == "Bolt" and not discharged then
				discharged = AnomalyService.discharge(part.Position)
			end
			task.wait(0.05)
		end
		local at = if part.Parent then part.Position else nil
		part:Destroy()
		if at and stats.kind == "Grenade" then
			blast(player, at, stats.damage or 0, stats.radius or 0, T.BlastPenetration, "Граната")
		end
	end)
	return part
end

-- Граната врага: летит time секунд до цели и там остаётся, а не укатывается.
function ThrowService.toss(origin: Vector3, velocity: Vector3, time: number, stats: Types.ThrowableStats)
	local part = launch(nil, "grenade_burr", origin, velocity, stats)
	part.CustomPhysicalProperties = PhysicalProperties.new(7, 1, 0.05, 100, 100)
	task.delay(time, function()
		if part.Parent then
			part.AssemblyLinearVelocity *= 0.15
			part.AssemblyAngularVelocity *= 0.15
		end
	end)
end

-- Дым и огонь за ракетой. Картинки те же, что в Client/Fx.
local function exhaust(part: BasePart)
	local tail = Instance.new("Attachment")
	tail.Position = Vector3.new(0, 0, part.Size.Z / 2)
	tail.Orientation = Vector3.new(90, 0, 0)
	tail.Parent = part
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxassetid://92007036909249"
	smoke.Color = ColorSequence.new(Color3.fromRGB(196, 190, 180), Color3.fromRGB(120, 118, 112))
	smoke.Size = NumberSequence.new(0.7, 3.4)
	smoke.Transparency = NumberSequence.new(0.35, 1)
	smoke.Lifetime = NumberRange.new(0.7, 1.3)
	smoke.Rate = 90
	smoke.Speed = NumberRange.new(2, 5)
	smoke.SpreadAngle = Vector2.new(14, 14)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.Parent = tail
	local flame = Instance.new("ParticleEmitter")
	flame.Texture = "rbxassetid://130758610459516"
	flame.Color = ColorSequence.new(Color3.fromRGB(255, 232, 180), Color3.fromRGB(255, 130, 50))
	flame.Size = NumberSequence.new(1.1, 0.2)
	flame.Transparency = NumberSequence.new(0.1, 1)
	flame.Lifetime = NumberRange.new(0.05, 0.09)
	flame.Rate = 70
	flame.LightEmission = 1
	flame.LockedToPart = true
	flame.Parent = tail
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 180, 100)
	light.Range = 18
	light.Brightness = 3
	light.Parent = part
end

ThrowService.ARM = 8 -- ближе снаряд не взводится, поэтому в упор не стреляют
local FLIGHT = 6 -- секунд, потом снаряд рвётся сам

-- Мешает ли что-то сразу перед стволом.
function ThrowService.blocked(origin: Vector3, direction: Vector3, ignore: { Instance }): boolean
	local hit = Markers.raycast(origin, direction * ThrowService.ARM, ignore)
	return hit ~= nil
end

-- Выстрел гранатомёта: видимое тело летит физикой, попадание сервер ищет лучом между кадрами.
function ThrowService.fire(
	player: Player,
	weaponId: string,
	name: string,
	damage: number,
	launch: Types.LaunchStats,
	origin: Vector3,
	direction: Vector3,
	ignore: { Instance }
)
	local part = Instance.new("Part")
	part.Name = "Shell_" .. launch.kind
	part.Size = if launch.kind == "Rocket" then Vector3.new(0.29, 0.29, 1.4) else Vector3.new(0.14, 0.14, 0.3)
	part.Color = Color3.fromRGB(70, 80, 55)
	part.Material = Enum.Material.Metal
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CFrame = CFrame.lookAt(origin, origin + direction)
	part:SetAttribute("Speed", launch.speed) -- по ним клиент сам ведёт видимый снаряд
	part:SetAttribute("Gravity", launch.gravity)
	-- вид снаряда: сетка магазина самого гранатомёта
	local weapons = ReplicatedStorage.Zone:FindFirstChild("WorldAssets")
	weapons = weapons and weapons:FindFirstChild("ViewWeapons")
	local gun = weapons and weapons:FindFirstChild(weaponId)
	local round = gun and gun:FindFirstChild("mag")
	if round and round:IsA("BasePart") then
		part.Transparency = 1
		local look = round:Clone()
		look.CFrame = part.CFrame * round.CFrame.Rotation
		look.Anchored = false
		look.Massless = true
		look.Parent = part
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = part
		weld.Part1 = look
		weld.Parent = look
	end
	local center = Instance.new("Attachment")
	center.Parent = part
	local lift = Instance.new("VectorForce")
	lift.Attachment0 = center
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.ApplyAtCenterOfMass = true
	lift.Parent = part
	if launch.kind == "Rocket" then
		exhaust(part)
	end
	part.Parent = folder
	lift.Force = Vector3.yAxis * part.AssemblyMass * Workspace.Gravity * (1 - launch.gravity)
	part:SetNetworkOwner(nil)
	part.AssemblyLinearVelocity = direction * launch.speed

	local skip = table.clone(ignore)
	table.insert(skip, folder)
	local last, deadline = origin, os.clock() + FLIGHT
	local flying: RBXScriptConnection
	flying = RunService.PostSimulation:Connect(function()
		local alive = part.Parent ~= nil
		local now = if alive then part.Position else last
		local path = now - last
		local hit = if path.Magnitude > 0.01 then Markers.raycast(last, path, skip) else nil
		if hit or not alive or os.clock() > deadline then
			flying:Disconnect()
			part:Destroy()
			blast(
				player,
				if hit then hit.Position + hit.Normal * 0.4 else now,
				damage,
				launch.radius,
				launch.penetration,
				name
			)
			return
		end
		last = now
		-- нос смотрит по дуге
		local velocity = part.AssemblyLinearVelocity
		if velocity.Magnitude > 1 then
			part.AssemblyAngularVelocity = part.CFrame.LookVector:Cross(velocity.Unit) * 20
		end
	end)
end

local function throw(player: Player, itemId: any, direction: any)
	if not Net.isString(itemId) or not Net.isVector(direction) then
		return
	end
	local dir = direction :: Vector3
	if dir.Magnitude < 0.5 or dir.Magnitude > 1.5 then
		return
	end
	dir = dir.Unit
	local s = PlayerService.alive(player)
	local def = Items.get(itemId)
	local stats = def and def.throwable
	if s == nil or stats == nil or s.reloading or os.clock() < s.busyUntil then
		return
	end
	local head = (s.head or s.root) :: BasePart
	local origin = head.Position + dir * 2.5
	if Markers.raycast(head.Position, dir * 3, { s.character :: any, folder }) then
		PlayerService.notify(player, "Warning", "Слишком близко к препятствию", 2)
		return
	end
	if not InventoryCore.removeById(s.profile.inventory, itemId, 1) then
		return
	end
	s.busyUntil = os.clock() + T.Cooldown
	InventoryService.changed(s)
	launch(player, itemId, origin, dir * T.Speed + Vector3.new(0, T.Lift, 0), stats)
end

function ThrowService.init()
	local f = Instance.new("Folder")
	f.Name = "ZoneThrown"
	f.Parent = Workspace
	folder = f
	Net.onEvent("ThrowItem", 2, 2, throw)
end

function ThrowService.start() end

return ThrowService
