--!strict
-- Стреляные гильзы и рикошеты. Только картинка и звук на экране игрока: урона и шума для врагов не создают.
-- Гильзу ведёт сам клиент по дуге с лучами, физика движка не нужна: лежащая гильза ничего не стоит.
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local Clips = require(script.Parent.Clips)
local Arsenal = require(script.Parent.ArsenalSounds)
local Fx = require(script.Parent.Fx)
local Items = require(script.Parent.Parent.Shared.Items)

local Brass = {}
Brass.MOST = 60 -- гильз в мире одновременно
Brass.LIE = 20 -- столько секунд гильза лежит
Brass.NEAR = 70 -- чужие гильзы дальше не видны

export type Look = {
	long: number,
	wide: number,
	color: Color3,
	port: Vector3, -- окно выброса в координатах ствола (ViewModels)
	plastic: boolean?, -- пластиковая гильза с латунным донцем
	wait: number?, -- вылетает, когда передёрнуто цевьё
}

local YELLOW = Color3.fromRGB(196, 152, 72)
local GREEN = Color3.fromRGB(98, 104, 72) -- лакированная сталь
local RED = Color3.fromRGB(150, 38, 30)
local function case(long: number, wide: number, color: Color3, x: number, y: number, z: number): Look
	return { long = long, wide = wide, color = color, port = Vector3.new(x, y, z) }
end

-- У обреза гильзы достают при перезарядке, у гранатомётов и гаусс-пушки их нет.
local LOOKS: { [string]: Look } = {
	pistol_vektor = case(0.1, 0.05, YELLOW, 0.08, 0.13, -0.08),
	pistol_hawk = case(0.12, 0.062, YELLOW, 0.08, 0.13, -0.1),
	smg_kestrel = case(0.1, 0.05, YELLOW, 0.12, 0.05, -0.3),
	rifle_kvr = case(0.19, 0.054, GREEN, 0.14, 0.06, -0.3),
	rifle_aks74u = case(0.19, 0.054, GREEN, 0.14, 0.06, -0.3),
	rifle_tr301 = case(0.21, 0.054, YELLOW, 0.13, 0.03, -0.28),
	rifle_val = case(0.18, 0.066, GREEN, 0.14, 0.05, -0.28),
	rifle_vintar = case(0.18, 0.066, GREEN, 0.14, 0.05, -0.28),
	dmr_lance = case(0.26, 0.07, GREEN, 0.14, 0.02, -0.5),
	mg_pkm = case(0.26, 0.07, GREEN, -0.18, -0.02, -0.3), -- у ПКМ гильзы летят влево
	shotgun_chaser = case(0.26, 0.11, RED, 0.13, 0.02, -0.2),
}
LOOKS.shotgun_chaser.plastic = true
LOOKS.shotgun_chaser.wait = 0.26
Brass.looks = LOOKS

local M = Enum.Material
local HARD: { [Enum.Material]: boolean } = {
	[M.Metal] = true,
	[M.CorrodedMetal] = true,
	[M.DiamondPlate] = true,
	[M.Foil] = true,
	[M.Concrete] = true,
	[M.Plaster] = true,
	[M.Brick] = true,
	[M.Cobblestone] = true,
	[M.Pavement] = true,
	[M.Asphalt] = true,
	[M.Slate] = true,
	[M.Granite] = true,
	[M.Marble] = true,
	[M.Basalt] = true,
	[M.Limestone] = true,
	[M.Rock] = true,
	[M.CeramicTiles] = true,
}
local SHARP = 0.5 -- синус угла к поверхности: пологих тридцати градусов и меньше

function Brass.hard(material: Enum.Material): boolean
	return HARD[material] == true
end

-- Куда отскочит пуля. nil: вошла в стену. roll 0..1 — удача: чем положе удар, тем чаще отскок.
function Brass.glance(direction: Vector3, normal: Vector3, roll: number): Vector3?
	local d = direction.Unit
	local steep = -d:Dot(normal)
	if steep <= 0 or steep > SHARP or roll > 1.15 - steep * 1.9 then
		return nil
	end
	return (d + normal * steep * 2).Unit
end

-- Отскок гильзы: половину скорости забирает удар.
function Brass.hop(velocity: Vector3, normal: Vector3): Vector3
	local into = velocity:Dot(normal)
	return (velocity - normal * into) * 0.6 - normal * into * 0.36
end

type Case = {
	part: Part,
	rim: Part,
	velocity: Vector3,
	spin: Vector3,
	hits: number,
	age: number,
	turn: number,
	flying: boolean,
	loud: boolean,
}

local GRAVITY = 60 -- легче земной: гильзу видно в полёте
local ALONG = CFrame.Angles(0, math.pi / 2, 0) -- цилиндр Roblox лежит вдоль X

-- Кусок звонкой части записи: начало щелчка отрезано.
local function tail(region: NumberRange, from: number, long: number): NumberRange
	return NumberRange.new(region.Min + from, math.min(region.Max, region.Min + from + long))
end
local pistol = Arsenal.hands.pistol_vektor
local RING = { tail(pistol.ready, 0.06, 0.16), tail(pistol.slide, 0.235, 0.083), tail(pistol.magOut, 0.07, 0.14) }

function Brass.new(parent: Instance)
	local function piece(name: string): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		return part
	end
	local pool: { Case } = {}
	local nextCase = 0
	local function take(): Case
		nextCase = nextCase % Brass.MOST + 1
		local c = pool[nextCase]
		if not c then
			local part, rim = piece("Case"), piece("Rim")
			part.Shape, rim.Shape = Enum.PartType.Cylinder, Enum.PartType.Cylinder
			rim.Material, rim.Color = M.Metal, YELLOW
			c = {
				part = part,
				rim = rim,
				velocity = Vector3.zero,
				spin = Vector3.zero,
				hits = 0,
				age = 0,
				turn = 0,
				flying = false,
				loud = false,
			}
			pool[nextCase] = c
		end
		return c
	end

	local points: { { part: Part, voice: Clips.Voice } } = {}
	for i = 1, 5 do
		local part = piece("Ring")
		part.Transparency = 1
		part.Size = Vector3.one * 0.1
		part.Parent = parent
		points[i] = { part = part, voice = Clips.even(part) }
		points[i].voice.preload(Clips.ARSENAL)
	end
	local nextPoint = 0
	local function play(at: Vector3, region: NumberRange, volume: number, speed: number)
		nextPoint = nextPoint % #points + 1
		local p = points[nextPoint]
		p.part.Position = at
		p.voice.play(Clips.ARSENAL, region, volume, speed)
	end

	local rays = RaycastParams.new()
	rays.RespectCanCollide = true
	local function ignoring()
		rays.FilterDescendantsInstances = { parent, workspace.CurrentCamera :: Instance }
	end

	local function put(c: Case, frame: CFrame)
		c.part.CFrame = frame
		if c.rim.Parent then
			c.rim.CFrame = frame * CFrame.new(-c.part.Size.X / 2, 0, 0)
		end
	end
	local function drop(c: Case)
		c.flying = false
		c.turn += 1
		c.part.Parent = nil
		c.rim.Parent = nil
	end
	local function settle(c: Case, at: Vector3, normal: Vector3)
		c.flying = false
		local yaw = CFrame.Angles(0, math.random() * 2 * math.pi, 0)
		local side = normal:Cross(yaw.LookVector)
		local flat = if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis
		put(c, CFrame.fromMatrix(at + normal * c.part.Size.Y / 2, flat, normal))
		local mine = c.turn
		task.delay(Brass.LIE, function()
			if c.turn ~= mine then
				return
			end
			Tween:Create(c.part, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			c.rim.Parent = nil
			task.wait(0.7)
			if c.turn == mine then
				drop(c)
			end
		end)
	end
	local function chime(c: Case, at: Vector3, material: Enum.Material)
		local camera = workspace.CurrentCamera
		if not c.loud or not camera or not HARD[material] and material ~= M.Wood and material ~= M.WoodPlanks then
			return -- в траву и грязь падает беззвучно
		end
		local gap = (at - camera.CFrame.Position).Magnitude
		if gap > 35 then
			return
		end
		local speed = (if c.part.Size.Y > 0.1 then 0.8 else 1.3) + math.random() * 0.25 - c.part.Size.X * 0.8
		play(at, RING[math.random(#RING)], 0.22 / c.hits / (1 + gap / 9), speed)
	end

	local link: RBXScriptConnection? = nil
	local function step(dt: number)
		ignoring()
		local flying = false
		for _, c in pool do
			if not c.flying then
				continue
			end
			flying = true
			c.age += dt
			if c.age > 4 then
				drop(c)
				continue
			end
			c.velocity -= Vector3.yAxis * GRAVITY * dt
			local move = c.velocity * dt
			local frame = c.part.CFrame
			local hit = workspace:Raycast(frame.Position, move, rays)
			if not hit then
				local turn = c.spin * dt
				put(c, CFrame.new(frame.Position + move) * (frame.Rotation * CFrame.Angles(turn.X, turn.Y, turn.Z)))
				continue
			end
			if hit.Material == M.Water then
				drop(c)
				continue
			end
			c.hits += 1
			chime(c, hit.Position, hit.Material)
			c.velocity = Brass.hop(c.velocity, hit.Normal)
			c.spin *= 0.6
			if hit.Normal.Y > 0.6 and (c.hits >= 4 or c.velocity.Magnitude < 3.5 or not HARD[hit.Material]) then
				settle(c, hit.Position, hit.Normal)
			else
				put(c, CFrame.new(hit.Position + hit.Normal * (c.part.Size.Y / 2 + 0.01)) * frame.Rotation)
			end
		end
		if not flying and link then
			link:Disconnect()
			link = nil
		end
	end

	-- frame: окно выброса, вперёд по стволу. carry: скорость стрелка.
	local function throw(look: Look, frame: CFrame, carry: Vector3, loud: boolean)
		local c = take()
		c.turn += 1
		c.hits, c.age, c.flying, c.loud = 0, 0, true, loud
		c.part.Size = Vector3.new(look.long, look.wide, look.wide)
		c.part.Color = look.color
		c.part.Material = if look.plastic then M.SmoothPlastic else M.Metal
		c.part.Transparency = 0
		c.part.Parent = parent
		if look.plastic then
			c.rim.Size = Vector3.new(0.06, look.wide * 1.06, look.wide * 1.06)
			c.rim.Parent = parent
		else
			c.rim.Parent = nil
		end
		local side = if look.port.X < 0 then -1 else 1
		c.velocity = carry
			+ frame.RightVector * side * (6 + math.random() * 3)
			+ frame.UpVector * (5 + math.random() * 3)
			- frame.LookVector * (0.5 + math.random() * 1.5)
		c.spin = Vector3.new(math.random() * 8, (12 + math.random() * 14) * side, math.random() * 10 - 5)
		put(c, frame * ALONG)
		if not link then
			link = Run.PreRender:Connect(step)
		end
	end

	-- Свой выстрел. breech возвращает ствольную коробку в этот миг: дробовик выбрасывает гильзу позже.
	local function eject(weapon: string, breech: () -> CFrame?, carry: Vector3, loud: boolean)
		local look = LOOKS[Items.base(weapon)]
		if not look then
			return
		end
		local function out()
			local frame = breech()
			if frame then
				throw(look, frame * CFrame.new(look.port), carry, loud)
			end
		end
		if look.wait then
			task.delay(look.wait, out)
		else
			out()
		end
	end

	-- Чужой выстрел: сервер присылает дуло, коробка чуть позади.
	local function others(weapon: string, origin: Vector3, direction: Vector3, loud: boolean)
		local camera = workspace.CurrentCamera
		local look = LOOKS[Items.base(weapon)]
		if not look or not camera or (origin - camera.CFrame.Position).Magnitude > Brass.NEAR then
			return
		end
		if math.abs(direction.Unit.Y) < 0.98 then
			throw(look, CFrame.lookAlong(origin, direction) * CFrame.new(look.port), Vector3.zero, loud)
		end
	end

	local spot = piece("Ricochet")
	spot.Transparency = 1
	spot.Size = Vector3.one * 0.1
	spot.Parent = parent
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = Fx.SPARK
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 232, 176), Color3.fromRGB(255, 120, 36))
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Brightness = 4
	sparks.Size = NumberSequence.new(0.22, 0.05)
	sparks.Transparency = NumberSequence.new(0, 1)
	sparks.Lifetime = NumberRange.new(0.12, 0.35)
	sparks.Speed = NumberRange.new(12, 34)
	sparks.SpreadAngle = Vector2.new(24, 24)
	sparks.Acceleration = Vector3.new(0, -50, 0)
	sparks.EmissionDirection = Enum.NormalId.Front
	sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
	sparks.Squash = NumberSequence.new(1.6)
	sparks.Enabled = false
	sparks.Parent = spot
	local whistled = 0

	-- Пуля прошла от origin к tip. Возвращает, был ли отскок.
	local function deflect(origin: Vector3, tip: Vector3, own: Instance?, show: boolean, loud: boolean): boolean
		local camera = workspace.CurrentCamera
		local path = tip - origin
		if not camera or path.Magnitude < 3 then
			return false
		end
		ignoring()
		if own then
			rays:AddToFilter(own)
		end
		local hit = workspace:Raycast(origin, path + path.Unit * 1.5, rays)
		if not hit or not HARD[hit.Material] then
			return false
		end
		local gap = (hit.Position - camera.CFrame.Position).Magnitude
		local away = if gap < 200 then Brass.glance(path, hit.Normal, math.random()) else nil
		if not away then
			return false
		end
		if show then
			spot.CFrame = CFrame.lookAlong(hit.Position + hit.Normal * 0.05, away)
			sparks:Emit(9)
			local long = 5 + math.random() * 6
			local line = piece("Trace")
			line.Material = M.Neon
			line.Color = Color3.fromRGB(255, 206, 128)
			line.Transparency = 0.2
			line.Size = Vector3.new(0.05, 0.05, long)
			line.CFrame = spot.CFrame * CFrame.new(0, 0, -long / 2)
			line.Parent = parent
			Tween:Create(line, TweenInfo.new(0.1), { Transparency = 1 }):Play()
			game:GetService("Debris"):AddItem(line, 0.12)
		end
		local now = os.clock()
		if loud and now - whistled > 0.14 then
			whistled = now
			local region = Arsenal.whiz[math.random(#Arsenal.whiz)]
			play(hit.Position, region, 0.55 / (1 + gap / 40), 1.3 + math.random() * 0.45)
		end
		return true
	end

	return { eject = eject, others = others, deflect = deflect }
end

return Brass
