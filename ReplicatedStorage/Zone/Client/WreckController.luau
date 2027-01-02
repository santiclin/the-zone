--!strict
-- Упавший вертолёт из события (тег Zone_EventWreck): огонь у обломков и столб дыма, видный издалека.
local Collection = game:GetService("CollectionService")
local Fx = require(script.Parent.Fx)

local TAG = "Zone_EventWreck"

local function range(a: number, b: number): NumberRange
	return NumberRange.new(a, b)
end

local function curve(...: number): NumberSequence
	local flat = { ... }
	local points: { NumberSequenceKeypoint } = {}
	for i = 1, #flat, 2 do
		table.insert(points, NumberSequenceKeypoint.new(flat[i], flat[i + 1]))
	end
	return NumberSequence.new(points)
end

local function burn(model: Instance): Instance?
	local at = model:GetAttribute("Fire")
	if typeof(at) ~= "Vector3" or not model:IsDescendantOf(workspace) then
		return nil
	end
	-- источник — невидимая деталь на месте огня (атрибут Fire)
	local source = Instance.new("Part")
	source.Name = "WreckFire"
	source.Anchored, source.CanCollide, source.CanQuery, source.CanTouch = true, false, false, false
	source.Transparency = 1
	source.Size = Vector3.new(5, 1, 5)
	source.CFrame = CFrame.new(at)

	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = Fx.PUFF
	smoke.Color = ColorSequence.new(Color3.fromRGB(34, 32, 30), Color3.fromRGB(78, 76, 72))
	smoke.Size = curve(0, 5, 0.4, 14, 1, 30)
	smoke.Transparency = curve(0, 1, 0.08, 0.35, 0.6, 0.6, 1, 1)
	smoke.Lifetime = range(9, 13)
	smoke.Rate = 6
	smoke.Speed = range(8, 12)
	smoke.SpreadAngle = Vector2.new(7, 7)
	smoke.Acceleration = Vector3.new(0.9, 0.3, 0)
	smoke.Rotation = range(0, 360)
	smoke.RotSpeed = range(-14, 14)
	smoke.LightInfluence = 1
	smoke.Parent = source

	local fire = Instance.new("ParticleEmitter")
	fire.Texture = Fx.GLOW
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(190, 50, 16))
	fire.Size = curve(0, 2.6, 0.5, 2, 1, 0.3)
	fire.Transparency = curve(0, 0.5, 0.7, 0.65, 1, 1)
	fire.Lifetime = range(0.4, 0.9)
	fire.Rate = 30
	fire.Speed = range(4, 8)
	fire.SpreadAngle = Vector2.new(16, 16)
	fire.LightEmission = 0.8
	fire.LightInfluence = 0
	fire.Parent = source

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 150, 70)
	light.Range = 34
	light.Brightness = 2.2
	light.Parent = source
	source.Parent = workspace
	return source
end

local function start()
	local fires: { [Instance]: Instance } = {}
	local function add(model: Instance)
		if not fires[model] and model.Parent then
			local source = burn(model)
			if source then
				fires[model] = source
			end
		end
	end
	Collection:GetInstanceAddedSignal(TAG):Connect(add)
	Collection:GetInstanceRemovedSignal(TAG):Connect(function(model)
		local source = fires[model]
		fires[model] = nil
		if source then
			source:Destroy()
		end
	end)
	for _, model in Collection:GetTagged(TAG) do
		task.spawn(add, model)
	end
end

return { start = start }
