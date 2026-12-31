--!strict
-- Разрыв, через который Меченого выбрасывает из Зоны: воронка в воздухе (hole) и полёт сквозь неё (tunnel).
-- Рисунки воронки те же, что у порталов финала (FinaleController).
local Fx = require(script.Parent.Fx)
local Motion = require(script.Parent.Motion)

local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromRGB
local smooth = Motion.smooth

local SWIRL = "rbxassetid://139140004696270"
local RING = "rbxassetid://125681057452086"
local WARM, COLD = rgb(255, 226, 164), rgb(96, 226, 206) -- дорога домой и свет лаборатории

export type Hole = { set: (size: number, flash: number, clock: number) -> (), burst: (count: number) -> () }
export type Tunnel = { step: (t: number, share: number) -> (), centre: CFrame }

local Rift = { WARM = WARM, COLD = COLD }

local function ghost(parent: Instance, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.CFrame, p.Size, p.Transparency = cf, size, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

local function disc(parent: Instance, image: string, color: Color3, z: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Image, i.ImageColor3 = image, color
	i.BackgroundTransparency = 1
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.fromScale(0.5, 0.5)
	i.Size = UDim2.fromScale(0.01, 0.01)
	i.ZIndex = z
	i.Parent = parent
	return i
end

-- Воронка в воздухе: at — середина, лицом по −Z. size 0 закрыта, 1 открыта.
function Rift.hole(parent: Instance, at: CFrame, side: number, bright: number): Hole
	type Leaf = { image: ImageLabel, spin: number, share: number }
	local leaves: { Leaf } = {}
	for layer = 1, 3 do
		local sheet = ghost(parent, at * CF(0, 0, (layer - 2) * 0.3), V(side, side, 0.05))
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face, gui.CanvasSize = face, Vector2.new(512, 512)
			gui.LightInfluence, gui.Brightness, gui.MaxDistance = 0, bright, 600
			gui.Parent = sheet
			local way = if face == Enum.NormalId.Front then 1 else -1
			if layer == 2 then
				table.insert(leaves, { image = disc(gui, Fx.GLOW, rgb(255, 240, 206), 1), spin = 0, share = 1 })
			end
			local image = disc(gui, if layer == 3 then RING else SWIRL, if layer == 1 then WARM:Lerp(Color3.new(1, 1, 1), 0.45) else WARM, 2)
			image.ImageTransparency = if layer == 2 then 0.2 else 0.05
			table.insert(leaves, { image = image, spin = way * (if layer == 1 then 150 elseif layer == 2 then 85 else -26), share = if layer == 1 then 0.8 elseif layer == 2 then 0.98 else 1 })
		end
	end
	local core = ghost(parent, at, V(side * 0.5, side * 0.6, 0.4))
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = WARM, 34, 0, true
	light.Parent = core
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = Fx.SPARK
	sparks.Color = ColorSequence.new(WARM:Lerp(Color3.new(1, 1, 1), 0.3))
	sparks.LightEmission, sparks.LightInfluence = 1, 0
	sparks.Lifetime, sparks.Speed = NumberRange.new(0.5, 1.4), NumberRange.new(2, 9)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0) })
	sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
	sparks.Rate = 0
	sparks.Parent = core
	return {
		set = function(size, flash, clock)
			local wave = 1 + 0.03 * math.sin(clock * 2.6)
			for _, leaf in leaves do
				local s = math.max(0.001, size * leaf.share * wave * (1 + flash * 0.25))
				leaf.image.Size = UDim2.fromScale(s, s)
				leaf.image.Rotation = (clock * leaf.spin) % 360
				leaf.image.Visible = size > 0.004
			end
			light.Brightness = size * (2.2 + 0.4 * math.sin(clock * 9)) + flash * 9
			sparks.Rate = if size > 0.3 then 34 else 0
		end,
		burst = function(count)
			sparks:Emit(count)
		end,
	}
end

-- Полёт: камера стоит в at и смотрит по −Z, стены воронки несутся на неё. share 0..1 — сколько пройдено.
function Rift.tunnel(parent: Instance, at: CFrame): Tunnel
	local LONG = 300
	local rng = Random.new(5)
	-- чёрная коробка, чтобы не было видно неба
	for _, q in { { V(0, 70, -120), V(150, 2, 420) }, { V(0, -70, -120), V(150, 2, 420) }, { V(70, 0, -120), V(2, 150, 420) }, { V(-70, 0, -120), V(2, 150, 420) }, { V(0, 0, -325), V(150, 150, 2) }, { V(0, 0, 60), V(150, 150, 2) } } do
		local p = ghost(parent, at * CF(q[1]), q[2])
		p.Transparency, p.Material, p.Color = 0, Enum.Material.Neon, Color3.new()
	end
	type Streak = { part: Part, turn: number, r: number, z: number, long: number, speed: number }
	local streaks: { Streak } = {}
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for i = 1, 90 do
		local long = rng:NextNumber(10, 34)
		local thin = rng:NextNumber(0.05, 0.16)
		local p = ghost(parent, at, V(thin, thin, long))
		p.Transparency, p.Material = rng:NextNumber(0, 0.4), Enum.Material.Neon
		p.Color = if i % 3 == 0 then COLD:Lerp(Color3.new(), 0.3) else WARM:Lerp(rgb(190, 110, 50), rng:NextNumber(0, 0.8))
		streaks[i] = { part = p, turn = rng:NextNumber(0, 6.28), r = rng:NextNumber(7, 24), z = rng:NextNumber(0, LONG), long = long, speed = rng:NextNumber(150, 280) }
		parts[i] = p
	end
	type Ring = { sheet: Part, image: ImageLabel, z: number, spin: number }
	local rings: { Ring } = {}
	local COUNT = 9
	for i = 1, COUNT do
		local sheet = ghost(parent, at, V(56, 56, 0.05))
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.CanvasSize, gui.LightInfluence, gui.Brightness, gui.MaxDistance = Enum.NormalId.Back, Vector2.new(512, 512), 0, 1.5, 900
		gui.Parent = sheet
		local image = disc(gui, if i % 3 == 0 then RING else SWIRL, WARM, 1)
		image.Size = UDim2.fromScale(1, 1)
		rings[i] = { sheet = sheet, image = image, z = i / COUNT * LONG, spin = if i % 2 == 0 then 60 else 95 }
		parts[90 + i] = sheet
	end
	-- свет в конце
	local far = ghost(parent, at * CF(0, 0, -290), V(120, 120, 0.05))
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.CanvasSize, gui.LightInfluence, gui.Brightness, gui.MaxDistance = Enum.NormalId.Back, Vector2.new(256, 256), 0, 3, 1200
	gui.Parent = far
	local glow = disc(gui, Fx.GLOW, rgb(255, 244, 218), 1)
	return {
		centre = at,
		step = function(t, share)
			local rush = 0.6 + 0.9 * share
			for i, s in streaks do
				local z = (s.z + t * s.speed * rush) % LONG
				local turn = s.turn + t * 0.5
				frames[i] = at * A(0, 0, turn) * CF(0, s.r, 30 - LONG + z)
			end
			for i, r in rings do
				local z = (r.z + t * 95 * rush) % LONG
				frames[90 + i] = at * CF(0, 0, 12 - LONG + z)
				r.image.Rotation = (t * r.spin) % 360
				-- вдали проступает, у самой камеры растворяется
				r.image.ImageTransparency = 1 - 0.75 * smooth(z, 0, 90) * (1 - smooth(z, LONG - 70, LONG - 20))
				r.image.ImageColor3 = COLD:Lerp(WARM, math.clamp(share * 1.6 - 0.2, 0, 1))
			end
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
			local s = 0.25 + 1.6 * share * share
			glow.Size = UDim2.fromScale(s, s)
			glow.ImageTransparency = 0.35 * (1 - share)
		end,
	}
end

return Rift
