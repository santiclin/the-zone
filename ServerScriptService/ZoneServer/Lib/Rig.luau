--!strict
-- Работа с моделями персонажей: оружие в руке и тело убитого.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Zone.Shared.Items)

local Rig = {}

-- Оружие персонажей, в осях самого оружия (-Z вперёд по стволу).
-- aim и ready: положение относительно правого плеча. left: опора левой кисти, palm: ладонь снизу или обхват.
type Hold = {
	right: Vector3,
	trigger: Vector3?, -- где спуск. nil: там же, где у автоматов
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
local PISTOL_GRIP = Vector3.new(0.03, -0.36, 0.13) -- рукоять у всех автоматов на одном месте
local TRIGGER = Vector3.new(-0.02, -0.31, -0.15)
local HOLDS: { [string]: Hold } = {
	pistol_vektor = {
		right = Vector3.new(0.02, -0.24, 0.23),
		trigger = Vector3.new(-0.02, -0.13, -0.03),
		left = Vector3.new(-0.08, -0.36, 0.2),
		palm = false,
		single = true,
		muzzle = Vector3.new(0, 0.098, -0.47),
		aim = pose(-0.42, 0.5, -1.5, 0, 0),
		ready = pose(0.36, -1.55, -0.55, -68, 0),
	},
	smg_kestrel = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.18, -0.9),
		palm = true,
		muzzle = Vector3.new(0, 0, -1.55),
		aim = shouldered(1.14),
		ready = LOW,
	},
	shotgun_hound = {
		right = Vector3.new(0.02, -0.1, 0.31),
		trigger = Vector3.new(-0.02, -0.18, 0.02),
		left = Vector3.new(0, -0.16, -0.62),
		palm = true,
		muzzle = Vector3.new(0, 0.05, -1.45),
		aim = shouldered(1.35),
		ready = pose(-0.58, -0.56, -0.95, -20, 46, 8),
	},
	rifle_kvr = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.18, -0.95),
		palm = true,
		muzzle = Vector3.new(0, 0.01, -2.33),
		aim = shouldered(1.1),
		ready = LOW,
	},
	rifle_val = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.22, -0.92),
		palm = true,
		muzzle = Vector3.new(0, 0.03, -2.05),
		aim = shouldered(1.1),
		ready = LOW,
	},
	shotgun_chaser = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.23, -1.02),
		palm = true,
		muzzle = Vector3.new(0, 0.065, -2.16),
		aim = shouldered(1.12),
		ready = LOW,
	},
	rifle_vintar = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.22, -0.92),
		palm = true,
		muzzle = Vector3.new(0, 0.03, -2.05),
		aim = shouldered(1.1),
		ready = LOW,
	},
	rifle_tr301 = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.15, -0.9),
		palm = true,
		muzzle = Vector3.new(0, 0.02, -1.94),
		aim = shouldered(1.1),
		ready = LOW,
	},
	rifle_aks74u = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.21, -0.82),
		palm = true,
		muzzle = Vector3.new(0, 0.02, -1.7),
		aim = shouldered(1.14),
		ready = LOW,
	},
	rifle_gauss = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.26, -0.95),
		palm = true,
		muzzle = Vector3.new(0, 0, -2.32),
		aim = shouldered(1.1),
		ready = LOW,
	},
	mg_pkm = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.21, -1.02),
		palm = true,
		muzzle = Vector3.new(0, 0.045, -2.4),
		aim = shouldered(1.1),
		ready = LOW,
	},
	launcher_rg6 = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.36, -1.08),
		palm = false,
		muzzle = Vector3.new(0, 0.075, -1.54),
		aim = shouldered(1.16),
		ready = LOW,
	},
	launcher_rpg7 = {
		right = PISTOL_GRIP,
		left = Vector3.new(0, -0.1, -0.68),
		palm = true,
		muzzle = Vector3.new(0, 0.02, -1.18),
		aim = shouldered(0.95),
		ready = LOW,
	},
	pistol_hawk = {
		right = Vector3.new(0.02, -0.24, 0.23),
		trigger = Vector3.new(-0.02, -0.13, -0.03),
		left = Vector3.new(-0.08, -0.33, 0.18),
		palm = false,
		single = true,
		muzzle = Vector3.new(0, 0.095, -0.52),
		aim = pose(-0.42, 0.5, -1.5, 0, 0),
		ready = pose(0.36, -1.55, -0.55, -68, 0),
	},
	dmr_lance = {
		right = Vector3.new(0.03, -0.34, 0.02),
		trigger = Vector3.new(-0.02, -0.3, -0.31),
		left = Vector3.new(0, -0.26, -0.93),
		palm = true,
		muzzle = Vector3.new(0, -0.06, -2.7),
		aim = shouldered(1.14),
		ready = LOW,
	},
}
local SCALE = 0.92 -- в руках игрока оружие чуть крупнее настоящего

local function point(handle: BasePart, name: string, at: CFrame)
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = at
	attachment.Parent = handle
end

-- Дать оружие. Оно крепится к корпусу у плеча, а кисти к нему подводит клиент (ActorAnimator).
-- Модель должна стоять в исходной позе. Нет сеток оружия или рук R15: ничего не делать.
function Rig.giveWeapon(model: Model, root: BasePart, weaponId: string?)
	local spec = if weaponId then HOLDS[Items.base(weaponId)] else nil
	local torso = model:FindFirstChild("UpperTorso")
	local shoulder = torso and torso:FindFirstChild("RightShoulderRigAttachment", true)
	local zone = ReplicatedStorage:FindFirstChild("Zone")
	local assets = zone and zone:FindFirstChild("WorldAssets")
	local weapons = assets and assets:FindFirstChild("ViewWeapons")
	local source = if weapons and weaponId
		then weapons:FindFirstChild(weaponId) or weapons:FindFirstChild(Items.base(weaponId))
		else nil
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
	point(handle, "Trigger", CFrame.new((spec.trigger or TRIGGER) * SCALE))
	handle:SetAttribute("Palm", spec.palm)
	point(
		handle,
		"Left",
		CFrame.new(spec.left * SCALE)
			* (
				if spec.palm
					then CFrame.fromMatrix(
						Vector3.zero,
						Vector3.yAxis,
						Vector3.new(-0.87, 0, -0.5),
						Vector3.new(-0.5, 0, 0.87)
					)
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

-- Убитый: модель замирает, а падение считает клиент (Client/Ragdoll). На сервере остаётся точка для обыска:
-- через полсекунды, когда клиент уже подменил тело, она опускается к земле.
function Rig.lay(model: Model, humanoid: Humanoid, root: BasePart, ground: Vector3)
	humanoid.EvaluateStateMachine = false
	humanoid.AutoRotate = false
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	root.Anchored = true
	task.delay(0.6, function()
		if model.Parent then
			model:PivotTo(model:GetPivot() + Vector3.new(0, ground.Y + 0.6 - root.Position.Y, 0))
		end
	end)
end

return Rig
