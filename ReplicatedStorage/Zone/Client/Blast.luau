--!strict
-- Взрыв: вспышка, огонь, дым, пыль по земле, искры, комья. И толчок камеры тем, кто рядом.
-- Текстуры огня и клубов рисует scripts/fx/anomaly_textures.py.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Blast = {}
local FLAME = "rbxassetid://108791908556756" -- 8×8 кадров
local WISP = "rbxassetid://125864055746086" -- 4×4 клуба
local SHAKE_RANGE = 110
local SHAKE_TIME = 0.7
local LIFE = 6

-- Сила толчка камеры: 1 вплотную, 0 дальше SHAKE_RANGE.
function Blast.force(distance: number): number
	return math.clamp(1 - distance / SHAKE_RANGE, 0, 1) ^ 1.6
end

local function seq(...: number): NumberSequence
	local v = { ... }
	local keys = {}
	for i = 1, #v, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(v[i], v[i + 1]))
	end
	return NumberSequence.new(keys)
end

function Blast.new(parent: Instance)
	local jolt, joltAt = 0, 0

	-- ground: удар по земле, только пыль и комья, без огня
	local function burst(position: Vector3, radius: number, ground: boolean?)
		local k = math.clamp(radius / 20, 0.6, 1.8)
		local base = Instance.new("Part")
		base.Name = "Blast"
		base.Anchored = true
		base.CanCollide = false
		base.CanTouch = false
		base.CanQuery = false
		base.CastShadow = false
		base.Transparency = 1
		base.Size = Vector3.new(2, 0.4, 2) * k
		base.CFrame = CFrame.new(position)

		local function emit(count: number, texture: string, setup: (ParticleEmitter) -> ())
			local e = Instance.new("ParticleEmitter")
			e.Enabled = false
			e.Texture = texture
			e.EmissionDirection = Enum.NormalId.Top
			e.Rotation = NumberRange.new(0, 360)
			if texture == WISP then
				e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
				e.FlipbookMode = Enum.ParticleFlipbookMode.Random
				e.FlipbookStartRandom = true
				e.FlipbookFramerate = NumberRange.new(0)
				e.LightInfluence = 1
			elseif texture == FLAME then
				e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
				e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
				e.LightInfluence = 0
			end
			setup(e)
			e.Parent = base
			return function()
				e:Emit(count)
			end
		end

		local fire = {
			emit(3, "rbxasset://textures/particles/explosion01_core_main.dds", function(e) -- вспышка
				e.Color = ColorSequence.new(Color3.fromRGB(255, 236, 196), Color3.fromRGB(255, 160, 70))
				e.Size = seq(0, 5 * k, 1, 13 * k)
				e.Transparency = seq(0, 0, 0.5, 0.2, 1, 1)
				e.Lifetime = NumberRange.new(0.09, 0.16)
				e.Speed = NumberRange.new(0)
				e.LightEmission = 1
				e.LightInfluence = 0
				e.ZOffset = 2
			end),
			emit(14, FLAME, function(e)
				e.Color = ColorSequence.new(Color3.fromRGB(255, 214, 150), Color3.fromRGB(214, 84, 30))
				e.Size = seq(0, 2.5 * k, 0.25, 7 * k, 1, 9 * k)
				e.Transparency = seq(0, 0.05, 0.6, 0.25, 1, 1)
				e.Lifetime = NumberRange.new(0.3, 0.6)
				e.Speed = NumberRange.new(5 * k, 20 * k)
				e.SpreadAngle = Vector2.new(80, 80)
				e.Drag = 5
				e.LightEmission = 0.8
				e.ZOffset = 1
			end),
			emit(34, "rbxasset://textures/particles/sparkles_main.dds", function(e) -- искры
				e.Color = ColorSequence.new(Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 96, 24))
				e.Size = seq(0, 0.34, 1, 0.05)
				e.Lifetime = NumberRange.new(0.35, 0.95)
				e.Speed = NumberRange.new(26 * k, 66 * k)
				e.SpreadAngle = Vector2.new(75, 75)
				e.Acceleration = Vector3.new(0, -60, 0)
				e.Drag = 1.4
				e.Squash = NumberSequence.new(1.8)
				e.Orientation = Enum.ParticleOrientation.VelocityParallel
				e.LightEmission = 1
				e.LightInfluence = 0
			end),
			emit(26, "rbxasset://textures/particles/smoke_main.dds", function(e) -- комья земли
				e.Color = ColorSequence.new(Color3.fromRGB(38, 32, 25))
				e.Size = seq(0, 0.55, 1, 0.3)
				e.Transparency = seq(0, 0, 0.8, 0.1, 1, 1)
				e.Lifetime = NumberRange.new(0.8, 1.5)
				e.Speed = NumberRange.new(20 * k, 48 * k)
				e.SpreadAngle = Vector2.new(50, 50)
				e.Acceleration = Vector3.new(0, -75, 0)
				e.LightInfluence = 1
			end),
			emit(20, WISP, function(e) -- столб дыма
				e.Color = ColorSequence.new(Color3.fromRGB(58, 52, 46), Color3.fromRGB(104, 100, 92))
				e.Size = seq(0, 3 * k, 0.25, 8 * k, 1, 15 * k)
				e.Transparency = seq(0, 0.2, 0.35, 0.45, 1, 1)
				e.Lifetime = NumberRange.new(2.2, 4.4)
				e.Speed = NumberRange.new(6 * k, 24 * k)
				e.SpreadAngle = Vector2.new(48, 48)
				e.Drag = 3
				e.Acceleration = Vector3.new(0.6, 1.6, 0)
				e.RotSpeed = NumberRange.new(-16, 16)
			end),
			emit(22, WISP, function(e) -- пыль вдоль земли
				e.Shape = Enum.ParticleEmitterShape.Cylinder
				e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
				e.Color = ColorSequence.new(Color3.fromRGB(112, 100, 82))
				e.Size = seq(0, 1.6 * k, 0.3, 5 * k, 1, 9 * k)
				e.Transparency = seq(0, 0.4, 0.4, 0.65, 1, 1)
				e.Lifetime = NumberRange.new(1.2, 2.4)
				e.Speed = NumberRange.new(18 * k, 40 * k)
				e.Drag = 4.5
				e.RotSpeed = NumberRange.new(-20, 20)
			end),
		}
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 176, 96)
		light.Range = math.min(60, radius * 2.6)
		light.Brightness = 10
		light.Enabled = not ground
		light.Parent = base
		base.Parent = parent
		for i, go in fire do
			if not ground or i == 4 or i == 6 then
				go()
			end
		end
		TweenService:Create(light, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
		Debris:AddItem(base, LIFE)

		local camera = workspace.CurrentCamera
		local force = if camera then Blast.force((camera.CFrame.Position - position).Magnitude) else 0
		if force > 0 then
			jolt, joltAt = math.max(force, Blast.left(jolt, os.clock() - joltAt)), os.clock()
		end
	end

	-- Поворот камеры от недавнего взрыва.
	local function shake(): CFrame
		local power = Blast.left(jolt, os.clock() - joltAt)
		if power <= 0.002 then
			return CFrame.identity
		end
		local t = os.clock() * 17
		local a = power * 0.055
		return CFrame.Angles(math.noise(t, 1) * a * 2, math.noise(t, 7) * a * 1.4, math.noise(t, 13) * a * 2)
	end

	return { burst = burst, shake = shake }
end

-- Сколько толчка осталось через age секунд.
function Blast.left(force: number, age: number): number
	return force * math.clamp(1 - age / SHAKE_TIME, 0, 1) ^ 2
end

return Blast
