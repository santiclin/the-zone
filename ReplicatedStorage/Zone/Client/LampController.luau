--!strict
-- Нагрудный фонарь игрока: конус света по направлению взгляда. Видит его только сам игрок,
-- а сервер знает, что фонарь горит (атрибут ZoneLamp), и NPC замечают игрока издалека.

local SWAY = 14 -- луч слегка отстаёт от поворота головы

local function new(): { set: (boolean) -> (), update: (Camera, number) -> () }
	local body = Instance.new("Part")
	body.Name = "ZoneLamp"
	body.Size = Vector3.new(0.1, 0.1, 0.1)
	body.Transparency = 1
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.CastShadow = false

	local function beam(angle: number, range: number, brightness: number, shadows: boolean): SpotLight
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Angle = angle
		light.Range = range
		light.Brightness = brightness
		light.Color = Color3.fromRGB(255, 240, 214)
		light.Shadows = shadows
		light.Enabled = false
		light.Parent = body
		return light
	end
	-- яркое пятно в середине и слабый рассеянный свет вокруг
	local core = beam(38, 60, 5, true)
	local spill = beam(105, 38, 1.7, false)

	local on = false
	local aim: CFrame? = nil
	local function set(value: boolean)
		if on == value then
			return
		end
		on = value
		core.Enabled = value
		spill.Enabled = value
		aim = nil
	end
	local function update(camera: Camera, dt: number)
		if not on then
			return
		end
		if body.Parent ~= workspace then
			body.Parent = workspace
		end
		local wanted = camera.CFrame
		local before = aim
		local rotation = if before then before:Lerp(wanted.Rotation, 1 - math.exp(-SWAY * dt)) else wanted.Rotation
		aim = rotation
		-- сбоку от оружия, иначе светится только оно
		body.CFrame = rotation + (wanted * CFrame.new(-0.7, -0.5, -0.9)).Position
	end
	return { set = set, update = update }
end

return { new = new }
