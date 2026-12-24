--!strict
-- Оружие в руках от первого лица: сборка по ViewModels, отдача, перезарядка, вспышка.
local RunService = game:GetService("RunService")
local Models = require(script.Parent.ViewModels)

type Mods = { [string]: string }
type Look = { color: Color3, material: Enum.Material, transparency: number? }
type Built = { part: BasePart, group: string, offset: CFrame }
type Rig = {
	spec: Models.Spec,
	parts: { BasePart },
	built: { Built },
	frames: { CFrame },
	muzzle: Vector3,
	muzzleGroup: string,
	sight: number,
	quiet: boolean,
	scope: BasePart?,
}

local LOOKS: { [string]: Look } = {
	steel = { color = Color3.fromRGB(66, 70, 68), material = Enum.Material.Metal },
	dark = { color = Color3.fromRGB(32, 34, 33), material = Enum.Material.SmoothPlastic },
	blade = { color = Color3.fromRGB(142, 146, 144), material = Enum.Material.Metal },
	wood = { color = Color3.fromRGB(74, 50, 34), material = Enum.Material.Wood },
	brass = { color = Color3.fromRGB(150, 52, 40), material = Enum.Material.SmoothPlastic },
	cloth = { color = Color3.fromRGB(72, 70, 54), material = Enum.Material.Fabric },
	sleeve = { color = Color3.fromRGB(70, 74, 54), material = Enum.Material.Fabric },
	glove = { color = Color3.fromRGB(44, 40, 35), material = Enum.Material.Fabric },
	glass = { color = Color3.fromRGB(130, 170, 160), material = Enum.Material.Glass, transparency = 0.82 },
	mark = { color = Color3.fromRGB(255, 70, 50), material = Enum.Material.Neon },
}
local ALONG = CFrame.Angles(0, math.pi / 2, 0) -- цилиндр Roblox лежит вдоль X
local DRAW = 0.35

-- Готовые сетки оружия и рук. CFrame каждой детали записан относительно начала координат оружия.
local function meshes(name: string): { BasePart }
	local zone = script.Parent and script.Parent.Parent
	local assets = zone and zone:FindFirstChild("WorldAssets")
	local weapons = assets and assets:FindFirstChild("ViewWeapons")
	local folder = weapons and weapons:FindFirstChild(name)
	local list: { BasePart } = {}
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(list, child)
			end
		end
	end
	return list
end

-- 0 → 1 → 0 на отрезке [from, to].
local function pulse(t: number, from: number, to: number): number
	return math.sin(math.pi * math.clamp((t - from) / (to - from), 0, 1))
end
-- Плавно вверх, удержание, плавно вниз.
local function hold(t: number, from: number, to: number, edge: number): number
	local x = math.clamp(math.min((t - from) / edge, (to - t) / edge), 0, 1)
	return x * x * (3 - 2 * x)
end

local function build(id: string, mods: Mods, parent: Instance): Rig?
	local spec = Models.specs[id]
	if not spec then
		return nil
	end
	local rig: Rig = {
		spec = spec,
		parts = {},
		built = {},
		frames = {},
		muzzle = spec.muzzle,
		muzzleGroup = if spec.hinge then "barrel" else "body",
		sight = spec.sight,
		quiet = false,
	}
	local function add(look: string, size: Vector3, offset: CFrame, group: string, cylinder: boolean?)
		local style = LOOKS[look]
		local part = Instance.new("Part")
		part.Name = group
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Color = style.color
		part.Material = style.material
		part.Transparency = style.transparency or 0
		if cylinder then
			part.Shape = Enum.PartType.Cylinder
		end
		part.Size = size
		part.Parent = parent
		table.insert(rig.parts, part)
		table.insert(rig.built, { part = part :: BasePart, group = group, offset = offset })
	end
	local function place(piece: Models.Piece, origin: Vector3)
		local offset = CFrame.new(origin + piece.p) * CFrame.Angles(math.rad(piece.tilt or 0), 0, 0)
		add(piece.m, piece.s, if piece.tube then offset * ALONG else offset, piece.g, piece.tube)
	end
	local function mesh(source: BasePart, offset: CFrame, group: string): BasePart
		local part = source:Clone()
		part.Name = group
		part.Parent = parent
		table.insert(rig.parts, part)
		table.insert(rig.built, { part = part, group = group, offset = offset })
		return part
	end
	local arms = meshes("Hands")
	local function hand(at: Vector3, elbow: Vector3, group: string)
		if #arms > 0 then
			local suffix = if group == "right" then "R" else "L"
			for _, piece in arms do
				if piece.Name:sub(-1) == suffix then
					mesh(piece, CFrame.new(at) * piece.CFrame, group)
				end
			end
			return
		end
		add("glove", Vector3.new(0.19, 0.2, 0.24), CFrame.new(at), group)
		local arm = CFrame.lookAt(at, elbow)
		add("sleeve", Vector3.new(0.22, 0.22, 0.95), arm * CFrame.new(0, 0, -0.58), group)
		add("glove", Vector3.new(0.235, 0.235, 0.1), arm * CFrame.new(0, 0, -0.14), group)
	end

	local drum = mods.Magazine ~= nil and Models.fittings[mods.Magazine] ~= nil and spec.mag ~= nil
	local ready = meshes(id)
	for _, piece in ready do
		local optic = piece.Name == "scope"
		if not (drum and piece.Name == "mag") and not (optic and mods.Sight) then
			local part = mesh(piece, piece.CFrame, if optic then "body" else piece.Name)
			if optic then
				rig.scope = part
			end
		end
	end
	for _, piece in spec.parts do
		if #ready == 0 and not (drum and piece.g == "mag") then
			place(piece, Vector3.zero)
		end
	end
	for _, modId in mods do
		local fitting = Models.fittings[modId]
		if not fitting then
			continue
		end
		local origin = if fitting.slot == "Muzzle"
			then spec.muzzle
			elseif fitting.slot == "Sight" then spec.rail
			else spec.mag
		if not origin then
			continue
		end
		for _, piece in fitting.parts do
			place(piece, origin)
		end
		if fitting.length then
			rig.muzzle -= Vector3.zAxis * fitting.length
		end
		if fitting.aim then
			rig.sight = origin.Y + fitting.aim
		end
		rig.quiet = rig.quiet or fitting.quiet == true
	end
	hand(spec.right, spec.right + Vector3.new(0.42, -0.55, 1), "right")
	if spec.left then
		hand(spec.left, spec.left + Vector3.new(-0.6, -0.75, 0.9), "left")
	end
	rig.frames = table.create(#rig.parts, CFrame.identity)
	return rig
end

-- Движок собирает материал детали, когда она впервые попадает в кадр, и до этого ствол белый.
-- Поэтому копии всех стволов всегда стоят в кадре: мелкие и почти прозрачные.
local function warm()
	local zone = script.Parent and script.Parent.Parent
	local assets = zone and zone:WaitForChild("WorldAssets", 30)
	local weapons = assets and assets:WaitForChild("ViewWeapons", 30)
	local camera = workspace.CurrentCamera
	if not (weapons and camera) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "ZoneWarmWeapons"
	local parts: { BasePart } = {}
	for _, source in weapons:GetDescendants() do
		if source:IsA("MeshPart") and source:FindFirstChildOfClass("SurfaceAppearance") then
			local part = source:Clone()
			part.Size = part.Size * (0.12 / math.max(part.Size.X, part.Size.Y, part.Size.Z))
			part.Transparency = 0.98
			part.CastShadow = false
			part.Parent = folder
			table.insert(parts, part)
		end
	end
	folder.Parent = camera
	local frames: { CFrame } = table.create(#parts)
	RunService.RenderStepped:Connect(function()
		local at = camera.CFrame
		for i = 1, #parts do
			frames[i] = at * CFrame.new((i - #parts / 2) * 0.14, -0.9, -2)
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

local function new()
	task.spawn(warm)
	local model = Instance.new("Model")
	model.Name = "ZoneViewModel"
	local flash = Instance.new("Part")
	flash.Name = "Flash"
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanTouch = false
	flash.CanQuery = false
	flash.CastShadow = false
	flash.Size = Vector3.one * 0.05
	flash.Transparency = 1
	flash.Parent = model
	local burst = Instance.new("ParticleEmitter")
	burst.Texture = "rbxasset://textures/particles/explosion01_core_main.dds"
	burst.Color = ColorSequence.new(Color3.fromRGB(255, 226, 168), Color3.fromRGB(255, 138, 52))
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0.5) })
	burst.Transparency = NumberSequence.new(0.1, 1)
	burst.Lifetime = NumberRange.new(0.04, 0.07)
	burst.Rotation = NumberRange.new(0, 360)
	burst.Speed = NumberRange.new(4, 9)
	burst.SpreadAngle = Vector2.new(12, 12)
	burst.EmissionDirection = Enum.NormalId.Front
	burst.LightEmission = 1
	burst.LockedToPart = true
	burst.Enabled = false
	burst.Parent = flash
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(150, 148, 142))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1.1) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.78), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(0.5, 0.9)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.Speed = NumberRange.new(1.5, 3)
	smoke.Acceleration = Vector3.new(0, 1.4, 0)
	smoke.EmissionDirection = Enum.NormalId.Front
	smoke.Enabled = false
	smoke.Parent = flash
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 120)
	light.Range = 14
	light.Brightness = 3
	light.Enabled = false
	light.Parent = flash

	local rig: Rig? = nil
	local key = ""
	local kick = 0
	local elapsed = 2
	local duration = 1.65
	local drawn = 0
	local flare = 0

	local function equip(id: string, mods: Mods)
		local names = {}
		for slot, mod in mods do
			table.insert(names, slot .. "=" .. mod)
		end
		table.sort(names)
		local wanted = id .. "|" .. table.concat(names, ",")
		if wanted == key then
			return
		end
		-- Насадку меняют в рюкзаке: заново доставать оружие нужно только при смене самого оружия.
		if key:match("^[^|]*") ~= id then
			drawn = 0
		end
		key = wanted
		if rig then
			for _, part in rig.parts do
				part:Destroy()
			end
		end
		rig = build(id, mods, model)
	end

	local function update(
		camera: Camera,
		dt: number,
		active: boolean,
		aim: number,
		sway: number,
		bob: number,
		reduced: boolean,
		id: string,
		mods: Mods
	)
		elapsed += dt
		if active then
			equip(id, mods)
		end
		local current = rig
		if not active or not current then
			model.Parent = nil
			kick, flare, drawn = 0, 0, 0
			return
		end
		if model.Parent ~= camera then
			model.Parent = camera
		end
		local spec = current.spec
		kick = math.max(0, kick - dt * (if spec.melee then 2.6 else 7))
		drawn = math.min(1, drawn + dt / DRAW)
		flare = math.max(0, flare - dt)
		local t = math.clamp(elapsed / duration, 0, 1)
		local tilt = pulse(t, 0, 1)
		local lower = (1 - drawn) ^ 2
		local shake = if reduced then 0 else kick * spec.kick

		local hip = CFrame.new(0.46 + sway, -0.49 + bob, -0.97 - spec.reach) * CFrame.Angles(0.03, 0.085, 0)
		local frame = camera.CFrame * hip:Lerp(CFrame.new(0, -current.sight, -0.84 - spec.reach * 0.6), aim)
		if spec.melee then
			local swing = pulse(1 - kick, 0, 1)
			frame *= CFrame.new(-0.42 * swing, 0.1 * swing - 0.6 * lower, -0.5 * swing)
				* CFrame.Angles(0.35 - 0.5 * swing, 0.25 + 0.75 * swing, 0.35 * swing)
		else
			frame *= CFrame.new(0, -0.12 * tilt - 0.7 * lower, 0.15 * shake)
				* CFrame.Angles(0.1 * shake - 0.6 * lower, 0.25 * tilt, (if spec.hinge then 0.25 else 0.83) * tilt)
		end

		local barrel = frame
		if spec.hinge then
			barrel = frame
				* CFrame.new(spec.hinge)
				* CFrame.Angles(-0.62 * hold(t, 0.06, 0.94, 0.16), 0, 0)
				* CFrame.new(-spec.hinge)
		end
		local out = hold(t, 0.12, 0.74, 0.2)
		local rack = math.max(pulse(t, 0.76, 0.98), if reduced or spec.melee then 0 else kick)
		local groups: { [string]: CFrame } = {
			body = frame,
			right = frame,
			barrel = barrel,
			mag = barrel * CFrame.new(spec.magMove * out),
			bolt = frame * CFrame.new(0, 0, spec.boltMove * rack),
			left = barrel * CFrame.new(spec.magMove * out * 0.7),
		}
		for i, item in current.built do
			current.frames[i] = groups[item.group] * item.offset
		end
		workspace:BulkMoveTo(current.parts, current.frames, Enum.BulkMoveMode.FireCFrameChanged)
		local lit = flare > 0
		light.Enabled = lit
		flash.CFrame = groups[current.muzzleGroup] * CFrame.new(current.muzzle)
		-- прицеливание через оптику: сама трубка не должна закрывать цель
		local scope = current.scope
		if scope then
			scope.LocalTransparencyModifier = math.clamp((aim - 0.55) * 4, 0, 1)
		end
	end

	return {
		update = update,
		busy = function(): boolean
			return elapsed < duration
		end,
		reload = function(seconds: number)
			duration = math.max(0.01, seconds)
			elapsed = if seconds > 0 then 0 else duration
		end,
		-- Возвращает высоту звука и признак глушителя.
		fire = function(bright: boolean): (number, boolean)
			kick = 1
			local current = rig
			if not current then
				return 1, false
			end
			if bright and not current.quiet and not current.spec.melee then
				flare = 0.045
				burst:Emit(5)
				smoke:Emit(2)
			end
			return current.spec.pitch, current.quiet
		end,
	}
end
return { new = new }
