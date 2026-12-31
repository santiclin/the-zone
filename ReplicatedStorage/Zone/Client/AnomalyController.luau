--!strict
-- Вид аномалий. Сервер ведёт урон и атрибуты IsActive и LastTriggeredAt, здесь только картинка и звук:
-- покой, срабатывание и пауза, пока аномалия разряжена (по ней видно, что можно пройти).
local Collection = game:GetService("CollectionService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Clips = require(script.Parent.Clips)
local Fx = require(script.Parent.Fx)
local Sounds = require(script.Parent.AnomalySounds)

-- Рисует scripts/fx/anomaly_textures.py
local TEX = {
	flame = "rbxassetid://108791908556756", -- 8×8 кадров
	boltA = "rbxassetid://81492549134544",
	boltB = "rbxassetid://74556895553637",
	ring = "rbxassetid://117518265757771",
	vortex = "rbxassetid://84787193856670",
	bubble = "rbxassetid://115488910126077",
	wisp = "rbxassetid://125864055746086", -- 4×4 клуба
	psi = "rbxassetid://96208688261977",
}
local SHOW, HIDE = 150, 175 -- ближе первого расстояния эффект есть, дальше второго убран
local WIDE = 60 -- с такого радиуса поле накрывает целое место
local SCAN = 0.5

type Site = { at: CFrame, radius: number, folder: Folder, light: PointLight }
-- charge: 1 — заряжена, 0 — только что разрядилась; near: 1 — игрок в центре, 0 — снаружи
type Effect = {
	update: (dt: number, now: number, charge: number, near: number) -> (),
	burst: () -> (),
}
type Live = {
	model: Instance,
	site: Site,
	effect: Effect,
	charge: number,
	kind: string,
	hum: Clips.Voice,
	watch: RBXScriptConnection,
}

local rng = Random.new()
local ZERO = Vector3.zero
local UP = Vector3.yAxis
local FLAT = CFrame.Angles(math.pi / 2, 0, 0)

local function rand(a: number, b: number): number
	return rng:NextNumber(a, b)
end
local function seq(...: number): NumberSequence
	local v = { ... }
	local keys = {}
	for i = 1, #v, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(v[i], v[i + 1]))
	end
	return NumberSequence.new(keys)
end
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local function onDisc(radius: number): Vector3
	local a, r = rand(0, math.pi * 2), radius * math.sqrt(rand(0, 1))
	return Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end

local function part(site: Site, size: Vector3, at: CFrame): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = at
	p.Parent = site.folder
	return p
end

-- Частицы из круга радиуса r у земли.
local function emitter(site: Site, r: number, lift: number, texture: string, setup: (ParticleEmitter) -> ()): ParticleEmitter
	local base = part(site, Vector3.new(r * 2, 0.2, r * 2), site.at * CFrame.new(0, lift, 0))
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Shape = Enum.ParticleEmitterShape.Cylinder
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.EmissionDirection = Enum.NormalId.Top
	e.Rotation = NumberRange.new(0, 360)
	e.SpreadAngle = Vector2.new(8, 8)
	e.LightInfluence = 0
	if texture == TEX.wisp then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.Random
		e.FlipbookStartRandom = true
		e.FlipbookFramerate = NumberRange.new(0)
	elseif texture == TEX.flame then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		e.Rotation = NumberRange.new(-8, 8)
	end
	setup(e)
	e.Parent = base
	return e
end

-- Картинка, лежащая на земле. Светится сама, если emission больше нуля.
type Disc = { beam: Beam, base: Part, size: (number) -> () }
local function disc(site: Site, texture: string, lift: number, color: Color3, emission: number): Disc
	local base = part(site, Vector3.one * 0.2, site.at * CFrame.new(0, lift, 0))
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = base, base
	local beam = Instance.new("Beam")
	beam.Texture = texture
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Segments = 1
	beam.FaceCamera = false
	beam.LightEmission = emission
	beam.LightInfluence = if emission > 0 then 0 else 1
	beam.Color = ColorSequence.new(color)
	beam.Attachment0, beam.Attachment1 = a, b
	beam.ZOffset = 1.6 -- поверх травы
	beam.Parent = base
	local function size(r: number)
		-- ширина луча идёт вдоль оси Y точки крепления: кладём её на землю
		a.CFrame, b.CFrame = CFrame.new(-r, 0, 0) * FLAT, CFrame.new(r, 0, 0) * FLAT
		beam.Width0, beam.Width1 = r * 2, r * 2
	end
	size(1)
	return { beam = beam, base = base, size = size }
end
local function fade(d: Disc, alpha: number)
	d.beam.Transparency = NumberSequence.new(1 - math.clamp(alpha, 0, 1))
	d.beam.Enabled = alpha > 0.01
end

-- Воздух, искажённый волной: стеклянный пузырь преломляет то, что за ним.
local function lens(site: Site): Part
	local p = part(site, Vector3.one, site.at)
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Glass
	p.Color = rgb(205, 212, 214)
	return p
end

-- Камешки, которые аномалия держит в воздухе.
type Pebble = { part: Part, angle: number, reach: number, height: number, turn: number, spin: Vector3 }
local function pebbles(site: Site, count: number): { Pebble }
	local list: { Pebble } = {}
	for i = 1, count do
		local s = rand(0.12, 0.5)
		local p = part(site, Vector3.new(s, s * rand(0.5, 0.9), s * rand(0.6, 1.3)), site.at)
		p.Transparency = 0
		p.Material = Enum.Material.Slate
		p.Color = rgb(72, 68, 60):Lerp(rgb(104, 96, 82), rand(0, 1))
		table.insert(list, {
			part = p,
			angle = i / count * math.pi * 2 + rand(-0.4, 0.4),
			reach = rand(0.3, 0.85),
			height = rand(0.4, 2.6),
			turn = rand(0.5, 1.1),
			spin = Vector3.new(rand(-2, 2), rand(-2, 2), rand(-2, 2)),
		})
	end
	return list
end

local KINDS: { [string]: (site: Site) -> Effect } = {}

-- ============================================================ «Горнило»: жар над землёй, потом столб огня

KINDS.Thermal = function(site)
	local r = site.radius
	local embers = emitter(site, r * 0.6, 0.2, Fx.GLOW, function(e)
		e.Color = ColorSequence.new(rgb(255, 170, 70), rgb(255, 60, 10))
		e.Size = seq(0, 0.1, 0.6, 0.07, 1, 0)
		e.Lifetime = NumberRange.new(1.4, 3)
		e.Speed = NumberRange.new(1, 3.4)
		e.Acceleration = Vector3.new(0.4, 0.8, 0)
		e.LightEmission = 1
	end)
	local haze = emitter(site, r * 0.6, 0.4, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(255, 150, 80))
		e.Size = seq(0, 1.6, 1, 4.5)
		e.Transparency = seq(0, 1, 0.3, 0.93, 1, 1)
		e.Lifetime = NumberRange.new(1.6, 2.6)
		e.Speed = NumberRange.new(1.5, 3)
		e.RotSpeed = NumberRange.new(-20, 20)
		e.LightEmission = 0.5
	end)
	local licks = emitter(site, r * 0.45, 0.45, TEX.flame, function(e)
		e.Size = seq(0, 0.9, 0.5, 2.3, 1, 0.9)
		e.Lifetime = NumberRange.new(0.6, 1)
		e.Speed = NumberRange.new(0.3, 1)
		e.LightEmission = 0.8
	end)
	local column = emitter(site, r * 0.4, 1.4, TEX.flame, function(e)
		e.Size = seq(0, 3, 0.3, 7, 1, 4.5)
		e.Lifetime = NumberRange.new(0.5, 0.95)
		e.Transparency = seq(0, 0.35, 0.6, 0.25, 1, 0.6)
		e.Speed = NumberRange.new(12, 34)
		e.Drag = 1.2
		e.SpreadAngle = Vector2.new(5, 5)
		e.LightEmission = 0.3
		e.Rate = 60
		e.Enabled = false
	end)
	local skirt = emitter(site, r * 0.75, 0.8, TEX.flame, function(e)
		e.Size = seq(0, 1.6, 0.4, 3.4, 1, 1.5)
		e.Lifetime = NumberRange.new(0.45, 0.8)
		e.Transparency = NumberSequence.new(0.35)
		e.Speed = NumberRange.new(1, 5)
		e.LightEmission = 0.3
		e.Rate = 45
		e.Enabled = false
	end)
	local soot = emitter(site, r * 0.4, 5, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(46, 40, 36))
		e.Size = seq(0, 3, 1, 9)
		e.Transparency = seq(0, 1, 0.2, 0.55, 1, 1)
		e.Lifetime = NumberRange.new(2, 3.6)
		e.Speed = NumberRange.new(4, 9)
		e.RotSpeed = NumberRange.new(-25, 25)
		e.LightInfluence = 1
		e.Enabled = false
	end)
	local wave = disc(site, TEX.ring, 0.4, rgb(255, 140, 50), 1)
	local glow = disc(site, Fx.GLOW, 0.3, rgb(255, 90, 24), 1)
	glow.size(r * 0.75)
	local fired = -10
	site.light.Color = rgb(255, 128, 48)
	return {
		update = function(_, now, charge, near)
			local t = now - fired
			local blaze = if t < 1.1 then 1 else math.clamp(1 - (t - 1.1) / 0.8, 0, 1)
			embers.Rate = 5 + 14 * charge + 90 * blaze
			haze.Rate = 12 * charge
			licks.Rate = 2 + (9 + 10 * near) * charge
			column.Enabled = t < 1.05
			skirt.Enabled = t < 0.7
			soot.Enabled = t > 0.3 and t < 1.6
			soot.Rate = 12
			local w = t / 0.45
			wave.size(math.max(0.5, r * 1.1 * math.min(w, 1)))
			fade(wave, if w < 1 then 0.9 * (1 - w) else 0)
			local flick = math.noise(now * 5, 3) * 0.5 + math.noise(now * 13, 7) * 0.3
			-- после вспышки земля остывает из белого в красный
			fade(glow, 0.2 + 0.16 * charge + 0.1 * flick + 0.3 * blaze + 0.25 * math.clamp(1 - t / 3, 0, 1))
			site.light.Brightness = 0.5 + 0.7 * charge + 0.5 * flick + 9 * blaze * (0.8 + 0.4 * flick)
			site.light.Range = 12 + 26 * blaze
		end,
		burst = function()
			fired = os.clock()
			embers:Emit(50)
		end,
	}
end

-- ============================================================ «Дуга»: разряды ползут по земле, потом бьют веером

type Bolt = { beam: Beam, from: Attachment, to: Attachment, untilAt: number, nextAt: number }
KINDS.Arc = function(site)
	local r = site.radius
	local base = part(site, Vector3.one * 0.2, site.at)
	local bolts: { Bolt } = {}
	for i = 1, 16 do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = base, base
		local beam = Instance.new("Beam")
		beam.Texture = if i % 2 == 0 then TEX.boltA else TEX.boltB
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.TextureSpeed = 0
		beam.Segments = 6
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Brightness = 3
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Enabled = false
		beam.Parent = base
		table.insert(bolts, { beam = beam, from = a, to = b, untilAt = 0, nextAt = os.clock() + rand(0, 1.5) })
	end
	local sparks = emitter(site, r * 0.7, 0.3, Fx.SPARK, function(e)
		e.Color = ColorSequence.new(rgb(225, 240, 255), rgb(90, 150, 255))
		e.Size = seq(0, 0.3, 1, 0.06)
		e.Lifetime = NumberRange.new(0.25, 0.7)
		e.Speed = NumberRange.new(5, 14)
		e.SpreadAngle = Vector2.new(60, 60)
		e.Acceleration = Vector3.new(0, -36, 0)
		e.LightEmission = 1
		e.Squash = NumberSequence.new(1.6)
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Rotation = NumberRange.new(0)
	end)
	local mist = emitter(site, r * 0.6, 0.5, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(110, 150, 255))
		e.Size = seq(0, 2, 1, 4)
		e.Transparency = seq(0, 1, 0.4, 0.93, 1, 1)
		e.Lifetime = NumberRange.new(1.5, 2.5)
		e.Speed = NumberRange.new(0.2, 0.9)
		e.LightEmission = 0.8
	end)
	local glow = disc(site, Fx.GLOW, 0.3, rgb(80, 130, 255), 1)
	glow.size(r * 0.8)
	local fired = -10
	local flash = 0
	site.light.Color = rgb(140, 180, 255)
	local function place(bolt: Bolt, a: Vector3, b: Vector3, width: number)
		bolt.from.Position, bolt.to.Position = a, b
		-- изгиб: точка выхода смотрит чуть вверх, чтобы дуга выгибалась над землёй
		local along = if (b - a).Magnitude > 0.1 then (b - a).Unit else Vector3.xAxis
		bolt.from.CFrame = CFrame.fromMatrix(a, (along + UP * rand(0, 0.9)).Unit, UP)
		bolt.to.CFrame = CFrame.fromMatrix(b, (along - UP * rand(0, 0.9)).Unit, UP)
		local bend = (b - a).Magnitude * rand(0.15, 0.4)
		bolt.beam.CurveSize0, bolt.beam.CurveSize1 = bend, bend
		bolt.beam.Width0, bolt.beam.Width1 = width, width
		bolt.beam.Enabled = true
	end
	return {
		update = function(dt, now, charge, near)
			local t = now - fired
			local storm = t < 0.65
			flash = math.max(0, flash - dt * (if storm then 6 else 9))
			for i, bolt in bolts do
				if storm then
					if now >= bolt.nextAt then
						local a = i / #bolts * math.pi * 2 + rand(-0.3, 0.3)
						local edge = Vector3.new(math.cos(a), 0, math.sin(a)) * r * rand(0.7, 1.05)
						place(bolt, Vector3.new(rand(-0.5, 0.5), rand(0.5, 4), rand(-0.5, 0.5)), edge + UP * 0.2, rand(5, 10))
						bolt.untilAt = now + rand(0.04, 0.11)
						bolt.nextAt = bolt.untilAt + rand(0, 0.03)
						flash = 1
					end
				elseif i <= 7 and now >= bolt.nextAt then
					if rand(0, 1) < charge then
						local a = onDisc(r * 0.75)
						local b = a + onDisc(1) * rand(2.5, 5)
						place(bolt, a + UP * 0.15, b + UP * rand(0.1, 1.4), rand(2.4, 4.6))
						bolt.untilAt = now + rand(0.07, 0.2)
						flash = math.max(flash, 0.35)
						if rand(0, 1) < 0.3 then
							sparks:Emit(4)
						end
					end
					bolt.nextAt = now + rand(0.08, 0.7) * (1 - 0.6 * near)
				end
				if bolt.beam.Enabled and now >= bolt.untilAt then
					bolt.beam.Enabled = false
				end
			end
			sparks.Rate = 3 * charge + (if storm then 160 else 0)
			mist.Rate = 6 * charge
			fade(glow, 0.1 + 0.14 * charge + 0.55 * flash)
			site.light.Brightness = 0.25 + 0.5 * charge + 7 * flash
			site.light.Range = 14 + (if storm then 26 else 0)
		end,
		burst = function()
			fired = os.clock()
			for _, bolt in bolts do
				bolt.nextAt = 0
			end
			sparks:Emit(70)
		end,
	}
end

-- ============================================================ «Тягун»: воронка кружит пыль и камни, сжимает и бросает

KINDS.Gravity = function(site)
	local r = site.radius
	local swirl = disc(site, TEX.vortex, 0.35, rgb(150, 142, 124), 0)
	local upper = disc(site, TEX.vortex, 2.2, rgb(170, 164, 148), 0)
	swirl.size(r * 0.95)
	upper.size(r * 0.6)
	local dust = emitter(site, r * 0.9, 0.5, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(120, 110, 92))
		e.Size = seq(0, 1.6, 1, 0.5)
		e.Transparency = seq(0, 1, 0.3, 0.72, 1, 1)
		e.Lifetime = NumberRange.new(1, 1.7)
		e.Speed = NumberRange.new(3, 6)
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		e.EmissionDirection = Enum.NormalId.Top
		e.LightInfluence = 1
		e.RotSpeed = NumberRange.new(60, 120)
	end)
	local blast = emitter(site, 1.5, 1, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(134, 124, 104))
		e.Size = seq(0, 2, 1, 7)
		e.Transparency = seq(0, 0.4, 1, 1)
		e.Lifetime = NumberRange.new(0.6, 1.3)
		e.Speed = NumberRange.new(14, 32)
		e.Drag = 3
		e.SpreadAngle = Vector2.new(85, 85)
		e.LightInfluence = 1
		e.Enabled = false
	end)
	local ball = lens(site)
	local stones = pebbles(site, 16)
	local parts, frames = {}, {}
	for i, stone in stones do
		parts[i] = stone.part :: BasePart
	end
	local fired = -10
	local turn = 0
	site.light.Color = rgb(170, 180, 200)
	return {
		update = function(dt, now, charge, near)
			local t = now - fired
			local pull = if t < 0.45 then t / 0.45 else 0 -- сжатие
			local out = if t >= 0.45 and t < 2.2 then (t - 0.45) / 1.75 else 0 -- разлёт и возврат
			local throw = if out > 0 then math.sin(math.min(1, out * 1.6) * math.pi / 2) * (1 - out) else 0
			turn += dt * (0.9 + 0.8 * near + 9 * pull) * (0.35 + 0.65 * math.max(charge, pull))
			swirl.base.CFrame = site.at * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, turn, 0)
			upper.base.CFrame = site.at * CFrame.new(0, 1.6 + 0.5 * math.sin(now), 0) * CFrame.Angles(0, turn * 1.7, 0)
			swirl.size(r * (0.95 - 0.45 * pull))
			fade(swirl, 0.25 + 0.5 * charge + 0.4 * pull)
			fade(upper, 0.05 + 0.25 * charge + 0.4 * pull)
			dust.Rate = 10 + 16 * charge + 160 * pull
			local size = if pull > 0 then r * 1.2 * (1 - 0.8 * pull) else r * (0.55 + 0.03 * math.sin(now * 2))
			ball.Size = Vector3.one * math.max(0.3, size)
			ball.CFrame = site.at * CFrame.new(0, 2.4, 0)
			ball.Transparency = if pull > 0 then 0.8 else 1 - 0.045 * charge
			for i, stone in stones do
				local a = stone.angle + turn * stone.turn * 1.2
				local reach = r * stone.reach * (1 - 0.88 * pull) + r * 1.1 * throw
				local lift = stone.height * (0.35 + 0.65 * charge) + 0.25 * math.sin(now * 1.7 + i) + 2 * pull + 3 * throw * stone.turn
				frames[i] = site.at
					* CFrame.new(math.cos(a) * reach, math.max(0.15, lift), math.sin(a) * reach)
					* CFrame.Angles(stone.spin.X * now, stone.spin.Y * now, stone.spin.Z * now)
			end
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
			site.light.Brightness = 0.15 + 2.5 * pull
		end,
		burst = function()
			fired = os.clock()
			task.delay(0.45, function()
				if blast.Parent then
					blast:Emit(46)
				end
			end)
		end,
	}
end

-- ============================================================ «Толчок»: дрожащий воздух, потом удар кольцом

KINDS.Shockwave = function(site)
	local r = site.radius
	local ripple = disc(site, TEX.ring, 0.35, rgb(196, 190, 172), 0)
	local wave = disc(site, TEX.ring, 0.6, rgb(230, 226, 214), 0.35)
	local motes = emitter(site, r * 0.7, 0.3, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(140, 130, 110))
		e.Size = seq(0, 0.5, 1, 1.6)
		e.Transparency = seq(0, 1, 0.3, 0.7, 1, 1)
		e.Lifetime = NumberRange.new(0.7, 1.4)
		e.Speed = NumberRange.new(0.5, 2)
		e.LightInfluence = 1
	end)
	local jet = emitter(site, r * 0.25, 0.6, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(150, 138, 114))
		e.Size = seq(0, 1.6, 1, 6)
		e.Transparency = seq(0, 0.3, 1, 1)
		e.Lifetime = NumberRange.new(0.6, 1.4)
		e.Speed = NumberRange.new(18, 40)
		e.Drag = 3
		e.SpreadAngle = Vector2.new(14, 14)
		e.LightInfluence = 1
		e.Enabled = false
	end)
	local skirt = emitter(site, r * 0.5, 0.4, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(140, 128, 106))
		e.Size = seq(0, 1.4, 1, 5)
		e.Transparency = seq(0, 0.4, 1, 1)
		e.Lifetime = NumberRange.new(0.5, 1.1)
		e.Speed = NumberRange.new(10, 22)
		e.Drag = 3.5
		e.SpreadAngle = Vector2.new(88, 88)
		e.LightInfluence = 1
		e.Enabled = false
	end)
	local dome = lens(site)
	local stones = pebbles(site, 12)
	local parts, frames = {}, {}
	for i, stone in stones do
		parts[i] = stone.part :: BasePart
	end
	local fired = -10
	local PERIOD = 2.4
	site.light.Color = rgb(210, 214, 220)
	return {
		update = function(_, now, charge, near)
			local t = now - fired
			-- в покое воздух «дышит»: слабые кольца расходятся, мелкие камни подпрыгивают в такт
			local beat = (now % PERIOD) / PERIOD
			ripple.size(math.max(0.5, r * beat))
			fade(ripple, (0.42 + 0.3 * near) * charge * (1 - beat))
			motes.Rate = 6 + 16 * charge
			local w = t / 0.32
			wave.size(math.max(0.5, r * 1.35 * math.min(1, w)))
			fade(wave, if w < 1.4 then 1.1 * (1 - w / 1.4) else 0)
			if w < 1 then
				dome.Size = Vector3.one * math.max(0.5, r * 2.4 * w)
				dome.Transparency = 0.72 + 0.28 * w
			else
				dome.Size = Vector3.one * r * (0.9 + 0.05 * math.sin(now * 4))
				dome.Transparency = 1 - 0.035 * charge
			end
			dome.CFrame = site.at * CFrame.new(0, 0.6, 0)
			local fly = if t < 1.5 then t else -1
			for i, stone in stones do
				local hop = math.max(0, math.sin((beat - stone.reach * 0.7) * math.pi * 4)) * 0.35 * charge
				local lift = 0.12 + (if beat > stone.reach * 0.7 and beat < stone.reach * 0.7 + 0.25 then hop else 0)
				local reach = r * stone.reach
				if fly >= 0 then
					local k = fly / 1.5
					lift += 34 * stone.turn * k * (1 - k) * 0.9
					reach += r * 0.5 * math.sin(k * math.pi)
				end
				local spin = if fly >= 0 then fly * 6 else 0
				frames[i] = site.at
					* CFrame.new(math.cos(stone.angle) * reach, lift, math.sin(stone.angle) * reach)
					* CFrame.Angles(stone.spin.X * spin + i, stone.spin.Y * spin, stone.spin.Z * spin)
			end
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
			site.light.Brightness = if w < 1 then 3 * (1 - w) else 0
		end,
		burst = function()
			fired = os.clock()
			jet:Emit(34)
			skirt:Emit(46)
		end,
	}
end

-- ============================================================ «Кислотная лужа»: светится, пузырится, парит

type Blob = { part: Part, spot: Vector3, born: number, life: number, size: number }
KINDS.Acid = function(site)
	local r = site.radius
	local pool = disc(site, Fx.GLOW, 0.35, rgb(110, 210, 50), 0.8)
	pool.size(r * 0.85)
	local ring = disc(site, TEX.psi, 0.42, rgb(170, 240, 90), 0.6)
	local vapour = emitter(site, r * 0.7, 0.4, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(150, 200, 80), rgb(96, 128, 64))
		e.Size = seq(0, 1.4, 1, 4.6)
		e.Transparency = seq(0, 1, 0.3, 0.84, 1, 1)
		e.Lifetime = NumberRange.new(2.2, 3.8)
		e.Speed = NumberRange.new(0.5, 1.5)
		e.Acceleration = Vector3.new(0.25, 0.1, 0.1)
		e.RotSpeed = NumberRange.new(-18, 18)
		e.LightEmission = 0.25
		e.LightInfluence = 0.6
	end)
	local froth = emitter(site, r * 0.72, 0.4, TEX.bubble, function(e)
		e.Color = ColorSequence.new(rgb(200, 255, 130))
		e.Size = seq(0, 0.05, 0.85, 0.42, 0.95, 0.5, 1, 0)
		e.Transparency = NumberSequence.new(0.25)
		e.Lifetime = NumberRange.new(0.5, 1.3)
		e.Speed = NumberRange.new(0.05, 0.35)
		e.Rotation = NumberRange.new(0)
		e.LightEmission = 0.35
	end)
	local drops = emitter(site, r * 0.6, 0.5, Fx.GLOW, function(e)
		e.Color = ColorSequence.new(rgb(190, 255, 90), rgb(90, 170, 40))
		e.Size = seq(0, 0.2, 1, 0.08)
		e.Lifetime = NumberRange.new(0.4, 0.8)
		e.Speed = NumberRange.new(6, 13)
		e.SpreadAngle = Vector2.new(28, 28)
		e.Acceleration = Vector3.new(0, -34, 0)
		e.LightEmission = 0.5
		e.Enabled = false
	end)
	-- крупные пузыри: надуваются и лопаются
	local blobs: { Blob } = {}
	for _ = 1, 8 do
		local p = part(site, Vector3.one * 0.1, site.at)
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.Glass
		p.Color = rgb(150, 220, 70)
		table.insert(blobs, { part = p, spot = onDisc(r * 0.65), born = os.clock() + rand(0, 2), life = rand(0.9, 2), size = rand(0.6, 1.5) })
	end
	local fired = -10
	site.light.Color = rgb(150, 230, 80)
	return {
		update = function(_, now, charge, near)
			local boil = charge * (1 + 2.2 * near)
			vapour.Rate = 5 + 9 * charge
			froth.Rate = 4 + 16 * boil
			for _, blob in blobs do
				local age = (now - blob.born) / blob.life
				if age >= 1 then
					if blob.part.Transparency < 1 then
						drops:Emit(1)
					end
					blob.spot = onDisc(r * 0.65)
					blob.born = now + rand(0.1, 1.8) / math.max(0.4, boil)
					blob.life = rand(0.9, 2)
					blob.size = rand(0.6, 1.5)
					blob.part.Transparency = 1
				elseif age > 0 and charge > 0.2 then
					local k = 1 - (1 - age) ^ 2
					local d = blob.size * k * (1 + 0.05 * math.sin(now * 16))
					blob.part.Size = Vector3.one * math.max(0.05, d)
					blob.part.CFrame = site.at * CFrame.new(blob.spot + UP * (0.25 + d * 0.12))
					blob.part.Transparency = 0.42 + 0.25 * age
				else
					blob.part.Transparency = 1
				end
			end
			local pulse = 0.5 + 0.5 * math.sin(now * 1.3)
			fade(pool, 0.22 + 0.22 * charge + 0.06 * pulse)
			local w = (now * 0.22) % 1
			ring.size(r * (0.35 + 0.5 * w))
			fade(ring, 0.3 * charge * math.sin(w * math.pi))
			local t = now - fired
			site.light.Brightness = 0.5 + 0.7 * charge + 0.2 * pulse + (if t < 0.5 then 2 * (1 - t * 2) else 0)
			site.light.Range = r * 1.6
		end,
		burst = function()
			fired = os.clock()
			drops:Emit(60)
			vapour:Emit(14)
		end,
	}
end

-- ============================================================ «Пси-поле»: кольца, взвесь и призрачный купол

KINDS.Psi = function(site)
	local r = site.radius
	if r > WIDE then
		-- поле над целым местом: издалека виден купол, внутри давит на глаза и уши
		local dome = part(site, Vector3.one * r * 2, site.at)
		dome.Shape = Enum.PartType.Ball
		dome.Material = Enum.Material.ForceField
		dome.Color = rgb(170, 110, 220)
		site.light.Enabled = false
		return {
			update = function(_, now, charge)
				dome.Transparency = 1 - (0.08 + 0.05 * math.sin(now * 0.9)) * charge
			end,
			burst = function() end,
		}
	end
	local floor = disc(site, TEX.psi, 0.4, rgb(190, 120, 235), 1)
	local rising: { Disc } = {}
	for i = 1, 3 do
		rising[i] = disc(site, TEX.ring, 0.5, rgb(214, 150, 90):Lerp(rgb(170, 110, 240), i / 3), 1)
	end
	local motes = emitter(site, r * 0.8, 1, Fx.GLOW, function(e)
		e.Color = ColorSequence.new(rgb(240, 190, 255), rgb(255, 170, 90))
		e.Size = seq(0, 0, 0.3, 0.11, 1, 0)
		e.Lifetime = NumberRange.new(3, 6)
		e.Speed = NumberRange.new(0.4, 1.6)
		e.SpreadAngle = Vector2.new(50, 50)
		e.LightEmission = 1
	end)
	local veil = emitter(site, r * 0.7, 2, TEX.wisp, function(e)
		e.Color = ColorSequence.new(rgb(150, 100, 200), rgb(210, 140, 90))
		e.Size = seq(0, 3, 1, 8)
		e.Transparency = seq(0, 1, 0.4, 0.93, 1, 1)
		e.Lifetime = NumberRange.new(3, 5)
		e.Speed = NumberRange.new(0.3, 1.2)
		e.RotSpeed = NumberRange.new(-14, 14)
		e.LightEmission = 0.6
	end)
	local dome = part(site, Vector3.one * r * 2, site.at)
	dome.Shape = Enum.PartType.Ball
	dome.Material = Enum.Material.ForceField
	dome.Color = rgb(170, 110, 220)
	local turn = 0
	local fired = -10
	site.light.Color = rgb(196, 130, 240)
	return {
		update = function(dt, now, charge, near)
			turn += dt * (0.12 + 0.5 * near)
			local pulse = 0.5 + 0.5 * math.sin(now * (1.1 + 1.6 * near))
			floor.base.CFrame = site.at * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, turn, 0)
			floor.size(r * (0.8 + 0.05 * pulse))
			fade(floor, (0.14 + 0.16 * pulse + 0.2 * near) * (0.3 + 0.7 * charge))
			for i, d in rising do
				local w = (now * 0.16 + i / 3) % 1
				d.base.CFrame = site.at * CFrame.new(0, 0.5 + w * r * 0.7, 0) * CFrame.Angles(0.06 * math.sin(now + i), turn * 2, 0)
				d.size(r * 0.75 * math.sqrt(1 - w * w * 0.9))
				fade(d, 0.22 * charge * math.sin(w * math.pi))
			end
			motes.Rate = 6 + 16 * charge
			veil.Rate = 3 + 4 * charge
			dome.Transparency = 1 - (0.05 + 0.05 * pulse) * charge
			local t = now - fired
			site.light.Brightness = 0.5 + 0.9 * charge * pulse + (if t < 0.6 then 3 * (1 - t / 0.6) else 0)
			site.light.Range = r * 1.5
		end,
		burst = function()
			fired = os.clock()
			motes:Emit(40)
		end,
	}
end

-- Временные названия с карты (CONTRACTS §5.6)
local ALIASES: { [string]: string } = {
	Electro = "Arc",
	Burner = "Thermal",
	Vortex = "Gravity",
	Springboard = "Shockwave",
	FruitPunch = "Acid",
	PsiField = "Psi",
}

local function ground(model: Instance, center: Vector3, radius: number): CFrame
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { model, workspace:FindFirstChild("ZoneAnomalyFx") :: any }
	local function at(offset: Vector3): Vector3?
		local result = workspace:Raycast(center + offset + UP * 5, -UP * 14, params)
		return result and result.Position
	end
	local middle = at(ZERO) or center
	-- наклон по четырём точкам вокруг: плоские картинки ложатся по склону
	local d = radius * 0.6
	local e, w, n, s = at(Vector3.new(d, 0, 0)), at(Vector3.new(-d, 0, 0)), at(Vector3.new(0, 0, -d)), at(Vector3.new(0, 0, d))
	-- противоположные края сходятся в центре: это склон, а не луч, попавший в машину или стену
	if e and w and n and s and math.abs((e.Y + w.Y) - (n.Y + s.Y)) < 1.6 and math.abs((e.Y + w.Y) / 2 - middle.Y) < 1 then
		local normal = (s - n):Cross(e - w)
		if normal.Magnitude > 0.1 and math.abs(normal.Unit.Y) > 0.8 then
			local up = normal.Unit * math.sign(normal.Y)
			local lift = math.max(0, (e.Y + w.Y + n.Y + s.Y) / 4 - middle.Y)
			local look = up:Cross(Vector3.xAxis).Unit
			return CFrame.fromMatrix(middle + UP * lift, look:Cross(up).Unit * -1, up)
		end
	end
	return CFrame.new(middle)
end

local function start(options: { [string]: boolean })
	local holder = Instance.new("Folder")
	holder.Name = "ZoneAnomalyFx"
	holder.Parent = workspace
	local live: { [Instance]: Live } = {}
	-- где лежали плиты до выравнивания по склону
	local laid: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
	-- пси-поле давит на глаза, пока игрок внутри
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "ZonePsi"
	tint.Enabled = false
	tint.Parent = Lighting
	local blur = Instance.new("BlurEffect")
	blur.Name = "ZonePsiBlur"
	blur.Enabled = false
	blur.Size = 0
	blur.Parent = Lighting
	local pressure = 0

	local function close(entry: Live)
		entry.watch:Disconnect()
		entry.site.folder:Destroy()
		live[entry.model] = nil
	end

	local function open(model: Instance, center: Vector3)
		local name = tostring(model:GetAttribute("AnomalyType"))
		local kind = if KINDS[name] then name else ALIASES[name]
		local build = kind and KINDS[kind]
		if not build then
			return
		end
		-- прежние искры и метка карты
		for _, d in model:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
			elseif d:IsA("PointLight") then
				d.Enabled = false
			elseif d:IsA("AudioPlayer") then
				d.Volume = 0
			end
		end
		local folder = Instance.new("Folder")
		folder.Name = kind
		folder.Parent = holder
		local radius = tonumber(model:GetAttribute("Radius")) or 8
		local at = ground(model, center, radius)
		local flat = CFrame.new(at.Position)
		local skin = model:FindFirstChild("ZoneSkin")
		local slabs: { Instance } = if skin then skin:GetChildren() else {}
		for _, slab in slabs do
			if slab:IsA("BasePart") then
				local was = laid[slab] or slab.CFrame
				laid[slab] = was
				slab.CFrame = at * flat:ToObjectSpace(was)
			end
		end
		local site: Site = { at = at, radius = radius, folder = folder, light = Instance.new("PointLight") }
		local core = part(site, Vector3.one, at * CFrame.new(0, 2, 0))
		site.light.Shadows = false
		site.light.Brightness = 0
		site.light.Range = 14
		site.light.Parent = core
		local effect = build(site)
		local clip = Sounds[kind]
		local hum = Clips.on(core, if radius > WIDE then radius * 1.3 else radius * 4.5)
		hum.play(Clips.ANOMALIES, clip.loop, 0.5, 1, true)
		local strike = Clips.on(core, 150)
		strike.preload(Clips.ANOMALIES)
		live[model] = {
			model = model,
			site = site,
			effect = effect,
			charge = if model:GetAttribute("IsActive") == false then 0 else 1,
			kind = kind,
			hum = hum,
			watch = model:GetAttributeChangedSignal("LastTriggeredAt"):Connect(function()
				local entry = live[model]
				if entry and entry.charge > 0.3 then
					entry.charge = 0
					entry.effect.burst()
					if options.sound then
						strike.play(Clips.ANOMALIES, clip.burst, 1.5, rand(0.94, 1.06))
					end
				end
			end),
		}
	end

	local nextScan = 0
	Run.Heartbeat:Connect(function(dt: number)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		local now = os.clock()
		if now >= nextScan then
			nextScan = now + SCAN
			for _, model in Collection:GetTagged("Zone_Anomaly") do
				local center = if model:IsA("PVInstance") then model:GetPivot().Position else nil
				if not center then
					continue
				end
				local reach = tonumber(model:GetAttribute("Radius")) or 0
				local distance = (center - eye).Magnitude - (if reach > WIDE then reach else 0)
				local entry = live[model]
				-- установку отключили: поле догорает и больше не появляется
				local quiet = model:GetAttribute("Quiet") == true
				if entry and (distance > HIDE or (quiet and entry.charge <= 0)) then
					close(entry)
				elseif not entry and not quiet and distance < SHOW and model:IsDescendantOf(workspace) then
					open(model, center)
				end
			end
		end
		local squeeze = 0
		for model, entry in live do
			if not model:IsDescendantOf(workspace) then
				close(entry)
				continue
			end
			local ready = model:GetAttribute("IsActive") ~= false
			entry.charge = math.clamp(entry.charge + (if ready then dt * 1.4 else -dt * 3), 0, 1)
			local near = math.clamp(1 - (eye - entry.site.at.Position).Magnitude / entry.site.radius, 0, 1)
			entry.effect.update(dt, now, entry.charge, near)
			entry.hum.volume(if options.sound then 0.15 + 0.4 * entry.charge else 0)
			if entry.kind == "Psi" and near > 0 then
				squeeze = math.max(squeeze, (0.35 + 0.65 * near) * entry.charge)
			end
		end
		pressure += (squeeze - pressure) * (1 - math.exp(-3 * dt))
		local on = pressure > 0.01 and not workspace:GetAttribute("ZoneScene")
		tint.Enabled, blur.Enabled = on, on
		if on then
			local beat = 0.5 + 0.5 * math.sin(now * 2.6)
			tint.TintColor = Color3.new(1, 1, 1):Lerp(rgb(255, 206, 160):Lerp(rgb(214, 170, 255), beat), pressure)
			tint.Saturation = -0.45 * pressure * beat
			tint.Contrast = 0.3 * pressure
			blur.Size = 7 * pressure * beat
		end
	end)
end

return { start = start }
