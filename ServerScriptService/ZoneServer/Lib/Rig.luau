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
	single: boolean?, -- в покое держат одной рукой, вторая помогает только при стрельбе
	muzzle: Vector3,
	aim: CFrame,
	ready: CFrame,
}
local function pose(x: number, y: number, z: number, pitch: number, yaw: number, roll: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), math.rad(roll or 0))
end
-- Прицел: приклад у плеча, щека рядом с ним. reach — насколько оружие вынесено вперёд, зависит от длины приклада.
local function shouldered(reach: number): CFrame
	return pose(-0.2, 0.4, -reach, 0, 3)
end
-- Наготове: приклад под мышкой, ствол опущен влево.
local LOW = pose(-0.44, -0.54, -0.8, -20, 46, 8)
local HOLDS: { [string]: Hold } = {
	pistol_vektor = {
		right = Vector3.new(0, -0.29, 0.28),
		left = Vector3.new(-0.08, -0.33, 0.18),
		palm = false,
		single = true,
		muzzle = Vector3.new(0, 0.08, -0.45),
		aim = pose(-0.42, 0.5, -1.5, 0, 0),
		ready = pose(0.36, -1.55, -0.55, -68, 0),
	},
	smg_kestrel = {
		right = Vector3.new(0, -0.34, 0.5),
		left = Vector3.new(0, -0.18, -0.42),
		palm = true,
		muzzle = Vector3.new(0, 0.045, -0.8),
		aim = shouldered(1.25),
		ready = LOW,
	},
	shotgun_hound = {
		right = Vector3.new(0, -0.1, 0.44),
		left = Vector3.new(0, -0.16, -0.62),
		palm = true,
		muzzle = Vector3.new(0, 0.05, -1.45),
		aim = shouldered(1.35),
		ready = pose(-0.58, -0.56, -0.95, -20, 46, 8),
	},
	rifle_kvr = {
		right = Vector3.new(0, -0.42, 0.2),
		left = Vector3.new(0, -0.24, -0.9),
		palm = true,
		muzzle = Vector3.new(0, -0.09, -1.98),
		aim = shouldered(1.08),
		ready = LOW,
	},
	dmr_lance = {
		right = Vector3.new(0, -0.42, 0.22),
		left = Vector3.new(0, -0.26, -0.93),
		palm = true,
		muzzle = Vector3.new(0, -0.06, -2.7),
		aim = shouldered(1.14),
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
	handle:SetAttribute("Single", spec.single == true)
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
	model:SetAttribute("ZoneWeapon", weaponId) -- клиент ждёт, пока придут руки и оружие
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

-- Отпустить суставы, чтобы тело упало само. push — куда летела пуля. false: у модели нет шарниров, падать нечему.
function Rig.collapse(model: Model, humanoid: Humanoid, root: BasePart, push: Vector3?, headshot: boolean?): boolean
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
	local away = if push then push else -root.CFrame.LookVector
	root.AssemblyLinearVelocity = speed * 0.6 + away * (if push then 7 else 3)
	-- верх тела уходит по направлению пули
	root.AssemblyAngularVelocity = Vector3.yAxis:Cross(away) * (if push then 4 else 2.5)
	local head = model:FindFirstChild("Head")
	if push and headshot and head and head:IsA("BasePart") then
		head:ApplyImpulse(push * head.AssemblyMass * 6)
	end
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

-- Модель без шарниров (звери): подбросить от пули и завалить на бок.
function Rig.topple(model: Model, root: BasePart, ground: Vector3, push: Vector3?)
	root.Anchored = true
	local from = root.CFrame
	local flat = if push then push * Vector3.new(1, 0, 1) else Vector3.zero
	local side = if flat:Dot(from.RightVector) >= 0 then -1 else 1
	local rest = CFrame.new(ground + Vector3.new(0, math.min(root.Size.X, root.Size.Y) / 2, 0) + flat * 1.2) * from.Rotation
	local TIME = 0.42
	task.spawn(function()
		local t = 0
		while t < TIME and model.Parent do
			t = math.min(TIME, t + task.wait())
			local k = t / TIME
			local fall = k * k -- заваливается с ускорением
			local hop = math.sin(k * math.pi) * 0.5
			model:PivotTo((from:Lerp(rest, k) + Vector3.new(0, hop, 0)) * CFrame.Angles(0, 0, math.rad(90) * side * fall))
		end
	end)
end

return Rig
