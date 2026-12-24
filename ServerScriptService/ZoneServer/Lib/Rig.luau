--!strict
-- Работа с моделями персонажей: оружие в руке и падение тела.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rig = {}

-- Оружие персонажей, в осях самого оружия (-Z вперёд по стволу).
-- aim и ready: положение относительно правого плеча. left: опора левой кисти, palm: ладонь снизу или обхват.
type Hold = {
	right: Vector3,
	left: Vector3,
	palm: boolean,
	muzzle: Vector3,
	aim: CFrame,
	ready: CFrame,
}
local function pose(x: number, y: number, z: number, pitch: number, yaw: number, roll: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), math.rad(roll or 0))
end
local LONG = pose(-0.3, 0.14, -1.05, 0, 3)
local LOW = pose(-0.42, -0.62, -0.92, -24, 38, 8)
local HOLDS: { [string]: Hold } = {
	pistol_vektor = {
		right = Vector3.new(0, -0.25, 0.24),
		left = Vector3.new(-0.08, -0.3, 0.16),
		palm = false,
		muzzle = Vector3.new(0, 0.08, -0.45),
		aim = pose(-0.55, 0.2, -1.65, 0, 2),
		ready = pose(-0.55, -0.75, -1.05, -38, 8),
	},
	smg_kestrel = {
		right = Vector3.new(0, -0.26, 0.32),
		left = Vector3.new(0, -0.28, -0.42),
		palm = false,
		muzzle = Vector3.new(0, 0.03, -0.9),
		aim = LONG,
		ready = LOW,
	},
	shotgun_hound = {
		right = Vector3.new(0, -0.12, 0.42),
		left = Vector3.new(0, -0.16, -0.5),
		palm = true,
		muzzle = Vector3.new(0, 0.05, -1.45),
		aim = LONG,
		ready = LOW,
	},
	rifle_kvr = {
		right = Vector3.new(0, -0.3, 0.4),
		left = Vector3.new(0, -0.14, -0.62),
		palm = true,
		muzzle = Vector3.new(0, 0.02, -2.02),
		aim = LONG,
		ready = LOW,
	},
	dmr_lance = {
		right = Vector3.new(0, -0.28, 0.44),
		left = Vector3.new(0, -0.15, -0.62),
		palm = true,
		muzzle = Vector3.new(0, 0.03, -2.76),
		aim = LONG,
		ready = LOW,
	},
}
local SCALE = 0.92 -- в руках игрока оружие чуть крупнее настоящего
local SETTLE = 4 -- секунд до того, как упавшее тело замирает

local function point(handle: BasePart, name: string, at: CFrame)
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = at
	attachment.Parent = handle
end

-- Дать оружие. Оно крепится к корпусу у плеча, а кисти к нему подводит клиент (ActorAnimator).
-- Модель должна стоять в исходной позе. Нет сеток оружия или рук R15: ничего не делать.
function Rig.giveWeapon(model: Model, root: BasePart, weaponId: string?)
	local spec = if weaponId then HOLDS[weaponId] else nil
	local torso = model:FindFirstChild("UpperTorso")
	local shoulder = torso and torso:FindFirstChild("RightShoulderRigAttachment", true)
	local zone = ReplicatedStorage:FindFirstChild("Zone")
	local assets = zone and zone:FindFirstChild("WorldAssets")
	local weapons = assets and assets:FindFirstChild("ViewWeapons")
	local source = if weapons and weaponId then weapons:FindFirstChild(weaponId) else nil
	if not (spec and source and torso and torso:IsA("BasePart") and shoulder and shoulder:IsA("Attachment")) then
		return
	end
	local origin = CFrame.new(shoulder.WorldPosition) * root.CFrame.Rotation
	local function mount(at: CFrame): CFrame
		return torso.CFrame:ToObjectSpace(origin * at)
	end
	local holder = Instance.new("Model")
	holder.Name = "Weapon"
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.18, 0.3, math.max(0.7, -spec.muzzle.Z * 1.2)) * SCALE
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanTouch = false
	handle.CanQuery = false
	handle.Massless = true
	handle.CFrame = origin * spec.ready
	handle:SetAttribute("Ready", mount(spec.ready))
	handle:SetAttribute("Aim", mount(spec.aim))
	point(handle, "Muzzle", CFrame.new(spec.muzzle * SCALE))
	point(handle, "Right", CFrame.new(spec.right * SCALE) * CFrame.Angles(math.rad(18), 0, 0))
	point(
		handle,
		"Left",
		CFrame.new(spec.left * SCALE)
			* (
				if spec.palm
					then CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.new(-0.87, 0, -0.5), Vector3.new(-0.5, 0, 0.87))
					else CFrame.Angles(math.rad(22), math.rad(-32), 0)
			)
	)
	handle.Parent = holder
	for _, piece in source:GetChildren() do
		if piece:IsA("BasePart") then
			local part = piece:Clone()
			part.Size = piece.Size * SCALE
			part.CFrame = handle.CFrame * (CFrame.new(piece.Position * SCALE) * piece.CFrame.Rotation)
			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = true
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
			part.Parent = holder
		end
	end
	local motor = Instance.new("Motor6D")
	motor.Name = "WeaponMount"
	motor.Part0 = torso
	motor.Part1 = handle
	motor.C0 = mount(spec.ready)
	motor.Parent = handle
	holder.Parent = model
end

local function handleOf(model: Model): BasePart?
	local holder = model:FindFirstChild("Weapon")
	local handle = holder and holder:FindFirstChild("Handle")
	return if handle and handle:IsA("BasePart") then handle else nil
end

-- Дульный срез вскинутого оружия.
function Rig.muzzle(model: Model): Vector3?
	local handle = handleOf(model)
	local torso = model:FindFirstChild("UpperTorso")
	local aim = handle and handle:GetAttribute("Aim")
	local tip = handle and handle:FindFirstChild("Muzzle")
	if typeof(aim) == "CFrame" and tip and tip:IsA("Attachment") and torso and torso:IsA("BasePart") then
		return (torso.CFrame * aim * tip.CFrame).Position
	end
	return nil
end

-- Отпустить суставы, чтобы тело упало само. false: у модели нет шарниров, падать нечему.
function Rig.collapse(model: Model, humanoid: Humanoid, root: BasePart): boolean
	local sockets = 0
	local joints: { AnimationConstraint } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BallSocketConstraint") or d:IsA("HingeConstraint") then
			sockets += 1
		elseif d:IsA("AnimationConstraint") and d.Name ~= "Root" then
			table.insert(joints, d)
		end
	end
	if sockets < 8 or #joints < 8 then
		return false
	end
	humanoid.EvaluateStateMachine = false
	humanoid.AutoRotate = false
	local speed = root.AssemblyLinearVelocity
	for _, joint in joints do
		joint.Enabled = false
	end
	local handle = handleOf(model)
	local mount = handle and handle:FindFirstChild("WeaponMount")
	if mount then
		mount:Destroy() -- оружие выпадает из рук
	end
	local limbs: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = d == handle or (d ~= root and d.Parent == model)
			d.Massless = not d.CanCollide
			table.insert(limbs, d)
		end
	end
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	root.AssemblyLinearVelocity = speed * 0.6 - root.CFrame.LookVector * 3
	root.AssemblyAngularVelocity = root.CFrame.RightVector * 2.5
	task.delay(SETTLE, function()
		for _, part in limbs do
			if part.Parent then
				part.Anchored = true
				part.CanCollide = false
			end
		end
	end)
	return true
end

return Rig
