--!strict
-- Падение убитых. Сервер замораживает модель и вешает тег Zone_Corpse, а здесь её подменяет копия в той же позе,
-- которая падает по законам физики. Копия есть только у клиента, поэтому тело не дёргается от сети.
-- Люди: шарниры R15. Звери: невидимые бруски вместо туловища и лап, кости сетки следуют за ними.
local Run = game:GetService("RunService")

type Driven = { bone: Bone, proxy: BasePart, offset: CFrame }
type Skin = { mesh: BasePart, top: Bone, driven: { [Bone]: Driven }, trunk: BasePart, offset: CFrame }
type Muscle = { joint: AnimationConstraint, time: number, torque: number }
type Fallen = {
	model: Model,
	copy: Model,
	parts: { BasePart }, -- то, что движется
	center: BasePart,
	weapon: BasePart?,
	muscles: { Muscle },
	skin: Skin?,
	born: number,
	calmSince: number?,
	still: boolean,
	nudges: number, -- сколько раз подтолкнули сложившееся пополам тело
	watch: { RBXScriptConnection },
	grip: AlignPosition?, -- тело тащат: за что его тянет
}

local Ragdoll = {}

local GROUP = "ZoneBody" -- регистрирует сервер: тело не толкает живых NPC
local HEAVY = PhysicalProperties.new(1.4, 0.95, 0, 5, 1)
local fallen: { [Model]: Fallen } = {}
local folder: Folder

local function ownBones(root: Instance): { Bone }
	local list: { Bone } = {}
	for _, d in root:GetDescendants() do
		if d:IsA("Bone") then
			table.insert(list, d)
		end
	end
	return list
end

local function box(copy: Model, name: string, at: CFrame, size: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = at
	part.Transparency = 1
	part.CastShadow = false
	part.CustomPhysicalProperties = HEAVY
	part.Parent = copy
	return part
end

-- Шарнир между двумя брусками в точке at. Ось конуса смотрит вдоль axis.
local function socket(a: BasePart, b: BasePart, at: Vector3, axis: Vector3, angle: number, twist: number)
	local across = if math.abs(axis.Unit.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
	local frame = CFrame.fromMatrix(at, axis.Unit, axis:Cross(across).Unit)
	local one, two = Instance.new("Attachment"), Instance.new("Attachment")
	one.Parent, two.Parent = a, b
	one.WorldCFrame, two.WorldCFrame = frame, frame
	local joint = Instance.new("BallSocketConstraint")
	joint.Attachment0, joint.Attachment1 = one, two
	joint.LimitsEnabled = true
	joint.UpperAngle = angle
	joint.TwistLimitsEnabled = true
	joint.TwistLowerAngle, joint.TwistUpperAngle = -twist, twist
	joint.MaxFrictionTorque = 5
	joint.Parent = a
	local free = Instance.new("NoCollisionConstraint")
	free.Part0, free.Part1 = a, b
	free.Parent = a
end

-- Брусок от точки к точке.
local function between(from: Vector3, to: Vector3, up: Vector3): CFrame
	local dir = to - from
	if dir.Magnitude < 0.05 then
		dir = -Vector3.yAxis * 0.1
	end
	local side = if math.abs(dir.Unit:Dot(up)) > 0.95 then Vector3.xAxis else up
	return CFrame.lookAt((from + to) / 2, to, side)
end

-- Зверь: туловище из двух половин, голова и лапы по две части.
local function beast(copy: Model, root: BasePart): (Skin?, { BasePart })
	local parts: { BasePart } = {}
	local top: Bone? = nil
	local neck: Bone? = nil
	local legs: { Bone } = {}
	for _, bone in ownBones(copy) do
		local role = bone:GetAttribute("GaitRole")
		if bone.Name == "RigRoot" then
			top = bone
		elseif role == "Bite" then
			neck = bone
		elseif role == "Leg" then
			local parent = bone.Parent
			local x = math.abs(root.CFrame:PointToObjectSpace(bone.WorldPosition).X)
			local above = if parent and parent:IsA("Bone") and parent:GetAttribute("GaitRole") == "Leg"
				then math.abs(root.CFrame:PointToObjectSpace(parent.WorldPosition).X)
				else 0
			if x > 0.25 and above <= 0.25 then
				table.insert(legs, bone)
			end
		end
	end
	local mesh = if top then top:FindFirstAncestorWhichIsA("BasePart") else nil
	if not (top and neck and mesh) or #legs < 4 then
		return nil, parts
	end
	local frame = root.CFrame.Rotation
	local size = root.Size
	local rear, front = top.WorldPosition, neck.WorldPosition
	local middle = rear:Lerp(front, 0.45)
	-- кость посередине спины: от неё гнётся корпус
	local spine: Bone? = nil
	local step: Instance? = neck.Parent
	while step and step:IsA("Bone") and step ~= top do
		if spine == nil or (step.WorldPosition - middle).Magnitude < (spine.WorldPosition - middle).Magnitude then
			spine = step
		end
		step = step.Parent
	end
	local driven: { [Bone]: Driven } = {}
	local function drive(bone: Bone, proxy: BasePart)
		driven[bone] = { bone = bone, proxy = proxy, offset = proxy.CFrame:ToObjectSpace(bone.WorldCFrame) }
	end
	local bulk = Vector3.new(size.X * 0.72, size.Y * 0.72, 0)
	local drop = frame.UpVector * size.Y * -0.12
	local length = (front - rear).Magnitude
	local hip = box(copy, "Hip", CFrame.new(rear:Lerp(front, 0.16) + drop) * frame, bulk + Vector3.new(0, 0, length * 0.62))
	local chest = box(copy, "Chest", CFrame.new(rear:Lerp(front, 0.74) + drop) * frame, bulk * 1.05 + Vector3.new(0, 0, length * 0.58))
	drive(top, hip)
	if spine then
		drive(spine, chest)
	end
	socket(hip, chest, middle, frame.LookVector, 22, 20)
	local ahead = front + frame.LookVector * size.Z * 0.24 + frame.UpVector * size.Y * 0.06
	local head = box(copy, "Head", between(front, ahead, frame.UpVector), Vector3.new(size.X * 0.42, size.Y * 0.42, (ahead - front).Magnitude * 1.3))
	drive(neck, head)
	socket(chest, head, front, frame.LookVector, 45, 30)
	table.insert(parts, hip)
	table.insert(parts, chest)
	table.insert(parts, head)
	for _, bone in legs do
		local chain: { Bone } = { bone }
		while true do
			local nextBone = chain[#chain]:FindFirstChildWhichIsA("Bone")
			if not nextBone then
				break
			end
			table.insert(chain, nextBone)
		end
		if #chain < 3 then
			continue
		end
		local from, to = bone.WorldPosition, chain[#chain].WorldPosition
		local half = (from + to) / 2
		local knee = 2
		for i = 2, #chain - 1 do
			if math.abs(chain[i].WorldPosition.Y - half.Y) < math.abs(chain[knee].WorldPosition.Y - half.Y) then
				knee = i
			end
		end
		local bend = chain[knee].WorldPosition
		local thick = size.X * 0.17
		local upper = box(copy, "Upper", between(from, bend, frame.LookVector), Vector3.new(thick * 1.3, thick * 1.3, (bend - from).Magnitude))
		local lower = box(copy, "Lower", between(bend, to, frame.LookVector), Vector3.new(thick, thick, (to - bend).Magnitude + thick))
		drive(bone, upper)
		drive(chain[knee], lower)
		local body = if root.CFrame:PointToObjectSpace(from).Z < 0 then chest else hip
		socket(body, upper, from, bend - from, 50, 15)
		socket(upper, lower, bend, to - bend, 55, 10)
		local free = Instance.new("NoCollisionConstraint")
		free.Part0, free.Part1 = body, lower
		free.Parent = lower
		table.insert(parts, upper)
		table.insert(parts, lower)
	end
	mesh.Anchored = true
	mesh.CanCollide = false
	for _, d in mesh:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("JointInstance") then
			d:Destroy()
		end
	end
	return { mesh = mesh, top = top, driven = driven, trunk = hip, offset = hip.CFrame:ToObjectSpace(mesh.CFrame) }, parts
end

-- Расставить кости по брускам. Кости без бруска сохраняют свой изгиб.
local function pull(bone: Bone, parent: CFrame, driven: { [Bone]: Driven })
	local at = driven[bone]
	local world: CFrame
	local rest = parent * bone.CFrame
	if at then
		world = at.proxy.CFrame * at.offset
		bone.Transform = rest:ToObjectSpace(world)
	else
		world = rest * bone.Transform
	end
	for _, child in bone:GetChildren() do
		if child:IsA("Bone") then
			pull(child, world, driven)
		end
	end
end

local function follow(skin: Skin)
	skin.mesh.CFrame = skin.trunk.CFrame * skin.offset
	local above = skin.top.Parent
	local parent = skin.mesh.CFrame
	if above and above:IsA("Bone") then
		parent = parent * above.CFrame * above.Transform
	end
	pull(skin.top, parent, skin.driven)
end

-- Человек: распустить суставы. Мышцы слабеют не сразу, поэтому тело оседает, а не складывается мгновенно.
local function person(copy: Model, headshot: boolean): ({ BasePart }, { Muscle })
	local parts: { BasePart }, muscles: { Muscle } = {}, {}
	for _, d in copy:GetDescendants() do
		if d:IsA("AnimationConstraint") then
			local legs = d.Name:find("Hip") or d.Name:find("Knee") or d.Name:find("Ankle")
			d.IsKinematic = false
			d.MaxForce = 0
			local torque = if legs then 260 else 180
			d.MaxTorque = torque
			table.insert(muscles, {
				joint = d,
				torque = torque,
				time = (if headshot then 0.12 elseif legs then 0.32 else 0.5) * (0.8 + math.random() * 0.4),
			})
		elseif d:IsA("BallSocketConstraint") then
			d.LimitsEnabled = true
			d.MaxFrictionTorque = 2.5
		elseif d:IsA("BasePart") and d.Parent == copy then
			d.Massless = false
			d.CanCollide = true
			d.CustomPhysicalProperties = HEAVY
			table.insert(parts, d)
		end
	end
	return parts, muscles
end

local function conceal(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		elseif d:IsA("Decal") then
			d.LocalTransparencyModifier = 1
		elseif d:IsA("Light") then
			d.Enabled = false
		elseif d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
end

function Ragdoll.forget(model: Model)
	local body = fallen[model]
	if body then
		fallen[model] = nil
		for _, connection in body.watch do
			connection:Disconnect()
		end
		body.copy:Destroy()
	end
end

-- Тело тащат (атрибут ZoneDragger ставит BodyService): копия снова мягкая и тянется за настоящей моделью.
local LIFT = Vector3.new(0, 1.5, 0) -- держат за ворот, выше земли

local function shift(body: Fallen, delta: Vector3)
	body.copy:PivotTo(body.copy:GetPivot() + delta)
end

local function grab(body: Fallen)
	if body.grip or body.skin then
		return
	end
	local root = body.model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local center = body.center
	local gun = body.weapon
	if gun and gun.Parent then
		-- ствол едет вместе с хозяином
		gun.CFrame = center.CFrame * CFrame.new(0, 0, -center.Size.Z / 2 - 0.25) * CFrame.Angles(0, math.rad(90), 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = center, gun
		weld.Parent = gun
	end
	for _, d in body.copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = table.find(body.parts, d) ~= nil
		end
	end
	local at = Instance.new("Attachment")
	at.Name = "Grip"
	at.Position = Vector3.new(0, center.Size.Y * 0.45, 0)
	at.Parent = center
	local grip = Instance.new("AlignPosition")
	grip.Mode = Enum.PositionAlignmentMode.OneAttachment
	grip.Attachment0 = at
	grip.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	grip.MaxForce = 1e5
	grip.MaxVelocity = 24
	grip.Responsiveness = 18
	grip.Position = root.Position + LIFT
	grip.Parent = center
	body.grip = grip
	body.still = false
end

local function letGo(body: Fallen)
	local grip = body.grip
	if grip == nil then
		return
	end
	body.grip = nil
	if grip.Attachment0 then
		grip.Attachment0:Destroy()
	end
	grip:Destroy()
	body.born = os.clock()
	body.calmSince = nil
	body.nudges = 0
end

local function carry(body: Fallen, grip: AlignPosition)
	local root = body.model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		grip.Position = root.Position + LIFT
		local gap = grip.Position - body.center.Position
		if gap.Magnitude > 9 then
			shift(body, gap) -- застряло за углом
		end
	end
end

-- velocity — скорость тела в момент смерти. fresh: только что убит, а не найден уже лежащим.
function Ragdoll.fall(model: Model, velocity: Vector3, fresh: boolean)
	if fallen[model] then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	model.Archivable = true
	local copy = model:Clone()
	for _, tag in copy:GetTags() do
		copy:RemoveTag(tag)
	end
	local base = copy:FindFirstChild("HumanoidRootPart") :: BasePart
	local at = base.CFrame
	local tall = base.Size.Y / 2
	for _, d in copy:GetDescendants() do
		if
			d:IsA("Humanoid")
			or d:IsA("AnimationController")
			or d:IsA("ProximityPrompt")
			or d:IsA("LayerCollector")
			or d:IsA("AlignOrientation")
			or d:IsA("LuaSourceContainer")
			or d.Name == "WeaponMount"
		then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.LocalTransparencyModifier = 0
		end
	end
	copy.Name = "Body"
	copy.Parent = folder
	local direction = model:GetAttribute("ZoneFall")
	local place = model:GetAttribute("ZoneFallAt")
	local headshot = model:GetAttribute("ZoneFallHead") == true
	local parts: { BasePart }, muscles: { Muscle }, skin: Skin? = {}, {}, nil
	if model:GetAttribute("Gait") == "Beast" then
		skin, parts = beast(copy, base)
	elseif copy:FindFirstChild("UpperTorso") and copy:FindFirstChildWhichIsA("BallSocketConstraint", true) then
		parts, muscles = person(copy, headshot)
		local index = table.find(parts, base)
		if index then
			table.remove(parts, index)
		end
	end
	if #parts > 0 then
		base:Destroy()
	else
		parts = { base } -- модель без суставов падает целиком
		base.CanCollide = true
	end
	local weapon = copy:FindFirstChild("Weapon")
	local handle = weapon and weapon:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		handle.CanCollide = true
		handle.CollisionGroup = GROUP
		handle.CustomPhysicalProperties = HEAVY
		handle.AssemblyLinearVelocity = velocity * 0.7 + Vector3.new(math.random() * 3 - 1.5, 1, math.random() * 3 - 1.5)
		handle.AssemblyAngularVelocity = Vector3.new(math.random() * 4 - 2, math.random() * 4 - 2, math.random() * 4 - 2)
	end
	local center = parts[1]
	local nearest, gap = parts[1], math.huge
	for _, part in parts do
		part.CollisionGroup = GROUP
		if part.Name == "UpperTorso" or part.Name == "Chest" then
			center = part
		end
		if typeof(place) == "Vector3" then
			local distance = (part.Position - place).Magnitude - part.Size.Magnitude / 2
			if distance < gap then
				nearest, gap = part, distance
			end
		end
	end
	-- всё тело получает толчок, а место попадания — рывок
	local push = if typeof(direction) == "Vector3" and direction.Magnitude > 0.1 then direction.Unit else nil
	for _, part in parts do
		local high = math.clamp((part.Position.Y - at.Position.Y) / 2, -1, 1) -- верх уходит дальше ног
		local speed = velocity
		if push and fresh then
			speed += push * (3 + 2.5 * high) * (if headshot then 0.6 else 1)
		elseif fresh then
			speed += at.LookVector * (1.5 + 1.5 * high)
		end
		part.AssemblyLinearVelocity = speed
	end
	if push and fresh then
		local target = if headshot then copy:FindFirstChild("Head") else nearest
		local struck = if target and target:IsA("BasePart") then target else nearest
		struck.AssemblyLinearVelocity += push * (if skin then 7 else 10)
	end
	-- зверя валит на бок: в сторону пули или в случайную
	if skin then
		local side = if push and math.abs(push:Dot(at.RightVector)) > 0.2 then math.sign(push:Dot(at.RightVector)) elseif math.random() < 0.5 then -1 else 1
		for _, part in parts do
			local arm = part.Position - at.Position + at.UpVector * tall
			local spin = at.LookVector * side * (if fresh then 5.5 else 4)
			part.AssemblyAngularVelocity = spin
			part.AssemblyLinearVelocity += spin:Cross(arm)
		end
	end
	conceal(model)
	local body: Fallen = {
		model = model,
		copy = copy,
		parts = parts,
		center = center,
		weapon = if handle and handle:IsA("BasePart") then handle else nil,
		muscles = muscles,
		skin = skin,
		born = os.clock(),
		calmSince = nil,
		still = false,
		nudges = 0,
		watch = {},
		grip = nil,
	}
	fallen[model] = body
	local function held()
		if model:GetAttribute("ZoneDragger") ~= nil then
			grab(body)
		else
			letGo(body)
		end
	end
	table.insert(body.watch, model:GetAttributeChangedSignal("ZoneDragger"):Connect(held))
	held()
	-- оружие подобрали — у копии оно тоже пропадает
	table.insert(body.watch, model.DescendantRemoving:Connect(function(d)
		if d.Name == "Weapon" and d:IsA("Model") and weapon then
			weapon:Destroy()
			body.weapon = nil
		end
	end))
	table.insert(body.watch, model.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end))
	table.insert(body.watch, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			Ragdoll.forget(model)
		end
	end))
end

-- Подсказки «Обыскать» и «Подобрать» висят на настоящей модели: держать её там, где лежит тело.
local function align(body: Fallen)
	local root = body.model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and root.Anchored then
		root.CFrame = CFrame.new(body.center.Position) * root.CFrame.Rotation
	end
	local weapon = body.model:FindFirstChild("Weapon")
	local handle = weapon and weapon:FindFirstChild("Handle")
	if body.weapon and handle and handle:IsA("BasePart") then
		local mount = handle:FindFirstChild("WeaponMount")
		if mount and mount:IsA("Motor6D") then
			mount.Enabled = false
		end
		handle.Anchored = true
		handle.CFrame = body.weapon.CFrame
	end
end

-- Тело сложилось пополам и стоит тазом кверху: толкнуть его вбок, чтобы легло.
local function propped(body: Fallen): boolean
	local hips = body.copy:FindFirstChild("LowerTorso")
	if body.skin or body.nudges >= 3 or not (hips and hips:IsA("BasePart")) then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder :: Instance, body.model.Parent :: Instance }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(hips.Position, Vector3.new(0, -6, 0), params)
	if not hit or hit.Distance < 1.25 then
		return false
	end
	body.nudges += 1
	local side = hips.CFrame.RightVector * Vector3.new(1, 0, 1)
	local push = (if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis) * (if body.nudges % 2 == 1 then 9 else -9)
	for _, part in body.parts do
		if part.Name == "LowerTorso" or string.find(part.Name, "UpperLeg") then
			part.AssemblyLinearVelocity += push
		end
	end
	return true
end

function Ragdoll.start()
	folder = Instance.new("Folder")
	folder.Name = "ZoneBodies"
	folder.Parent = workspace
	Run.PreSimulation:Connect(function()
		local now = os.clock()
		for _, body in fallen do
			for i = #body.muscles, 1, -1 do
				local muscle = body.muscles[i]
				local left = 1 - (now - body.born) / muscle.time
				if left <= 0 then
					muscle.joint.Enabled = false
					table.remove(body.muscles, i)
				else
					muscle.joint.MaxTorque = muscle.torque * left * left
				end
			end
		end
	end)
	Run.PostSimulation:Connect(function()
		local now = os.clock()
		for _, body in fallen do
			if body.still then
				continue
			end
			if body.grip then
				carry(body, body.grip)
				continue
			end
			if body.skin then
				follow(body.skin)
			end
			local fastest = 0
			for _, part in body.parts do
				fastest = math.max(fastest, part.AssemblyLinearVelocity.Magnitude)
			end
			local age = now - body.born
			if fastest > 0.6 then
				body.calmSince = nil
			elseif not body.calmSince then
				body.calmSince = now
			end
			local calm = body.calmSince
			local calmed = age > 1.2 and calm ~= nil and now - calm > 0.35
			if calmed and age < 7 and propped(body) then
				body.calmSince = nil
			elseif age > 9 or calmed then
				body.still = true
				for _, d in body.copy:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				align(body)
			end
		end
	end)
end

return Ragdoll
