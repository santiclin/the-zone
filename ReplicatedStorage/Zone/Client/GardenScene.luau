--!strict
-- Старый сад за Зоной: место каноничной концовки (HomeScene). Высокая жёлтая трава, деревья вокруг, камень, солнце за спиной сада.
-- Собирается у игрока из заготовок WorldAssets.Meadow далеко от карты и убирается после сцены. Героя и камеру ведёт HomeScene.
local Light = require(script.Parent.LightController)
local Rain = require(script.Parent.RainController)
local Fx = require(script.Parent.Fx)
local Motion = require(script.Parent.Motion)
local Lighting = game:GetService("Lighting")

local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromRGB
local noise = math.noise
local smooth = Motion.smooth

local ORIGIN = CF(0, 900, -6200)
local MID = V(0, 28.5176, -350.5445) -- середина сетки земли относительно начала
local HOUR = 7.9

local Garden = {}
Garden.SUN = V(0.919, 0, 0.39) -- откуда светит солнце, по земле
Garden.SIDE = V(-0.39, 0, 0.919) -- направо, если смотреть на солнце
Garden.BED = V(6, 0, 2.5) -- где он садится и ложится
Garden.ORIGIN = ORIGIN
local SUN, SIDE, BED = Garden.SUN, Garden.SIDE, Garden.BED

export type Garden = {
	ready: () -> boolean,
	light: (kind: string?) -> (), -- "day", "gold" (против солнца) или nil
	air: (t: number) -> (),
	dress: (gold: boolean, bed: boolean, close: boolean) -> (), -- какие пучки травы нужны этому кадру
	destroy: () -> (),
}

local DAY: Light.Look = {
	sun = 3.6, exposure = 0.1, density = 0.36, haze = 1.5, glare = 0.3, offset = 0.05, rays = 0.1, bloom = 0.6, saturation = 0.06, contrast = 0.16,
	ambient = rgb(84, 82, 64), sky = rgb(134, 138, 120), shift = rgb(110, 80, 26), air = rgb(244, 246, 234), decay = rgb(236, 238, 214),
	cloud = rgb(255, 255, 255), tint = rgb(255, 250, 232),
}
-- против солнца: небо выжжено добела, от травы одни светлые края
local GOLD: Light.Look = {
	sun = 2.6, exposure = 0.24, density = 0.35, haze = 2.5, glare = 0.35, offset = 0, rays = 0.1, bloom = 0.6, saturation = 0.05, contrast = 0.14,
	ambient = rgb(92, 84, 58), sky = rgb(150, 138, 104), shift = rgb(150, 110, 40), air = rgb(255, 250, 232), decay = rgb(255, 238, 196),
	cloud = rgb(255, 255, 255), tint = rgb(255, 246, 218),
}

-- Высота земли, та же формула, что в scripts/blender/meadow.py.
function Garden.land(x: number, z: number): number
	local h = 1.5 * math.sin(x * 0.021 + 0.6) * math.cos(z * 0.017) + 0.35 * math.sin(x * 0.07 + z * 0.05)
	h -= 17 * smooth(-z, 22, 165)
	h += 74 * smooth(-z, 270, 760) * (0.62 + 0.38 * math.sin(x * 0.0062 + 1.1)) + 9 * smooth(z, 50, 170)
	return h + 26 * smooth(math.abs(x), 150, 520) * (0.7 + 0.3 * math.sin(z * 0.011 + x * 0.004))
end
local land = Garden.land

function Garden.new(assets: Instance): Garden
	local kit = assets:FindFirstChild("Meadow") :: any
	local root = Instance.new("Folder")
	root.Name = "ZoneGardenScene"
	root.Parent = workspace
	local rng = Random.new(11)
	local dead, built = false, false
	local started = os.clock()

	local ground = kit.Ground:Clone()
	ground.CFrame = ORIGIN * CF(MID) * A(0, math.pi, 0)
	for _, s in ground:GetChildren() do
		if s:IsA("SurfaceAppearance") then
			s.Color = rgb(226, 168, 92)
		end
	end
	ground.Parent = root

	local swayParts: { BasePart } = {}
	local swayBase: { CFrame } = {}
	local swayTo: { CFrame } = {}
	-- высокая трава перед объективом против солнца; трава вокруг лежащего; та, что мешает самому близкому кадру
	local front: { BasePart }, around: { BasePart }, block: { BasePart } = {}, {}, {}
	task.spawn(function()
		local done = 0
		local function put(from: any, at: CFrame, size: number, shade: boolean, wind: boolean, tint: Color3?, group: { BasePart }?)
			local t = from:Clone()
			if t:IsA("Model") then
				t:ScaleTo(size)
			end
			t:PivotTo(ORIGIN * at)
			local parts = t:GetDescendants()
			table.insert(parts, t)
			for _, d in parts do
				if d:IsA("BasePart") then
					d.CastShadow = shade
					if group then
						table.insert(group, d)
						d.Transparency = if group == block then 0 else 1
					end
					if wind then
						table.insert(swayParts, d)
						table.insert(swayBase, d.CFrame)
					end
				elseif tint and d:IsA("SurfaceAppearance") then
					d.Color = tint
				end
			end
			t.Parent = root
			done += 1
			if done % 70 == 0 then
				task.wait()
			end
		end
		local function on(x: number, z: number, sink: number): CFrame
			return CF(x, land(x, z) - sink, z) * A(0, rng:NextNumber(0, 6.28), 0)
		end
		local grass, trees = kit.Grass, kit.Trees
		local function dry(): Color3 -- от зелёной к соломенной
			return rgb(236, 176, 84):Lerp(rgb(255, 160, 74), rng:NextNumber())
		end
		-- Где трава низкая: постель, тропа к ней и место, где он стоит.
		local function low(x: number, z: number): number
			local p = V(x, 0, z) - BED
			local along, across = p:Dot(SUN), p:Dot(SIDE)
			-- лежит головой против солнца, камера у самого лица справа от него
			local bed = math.max(math.abs(along + 1.6) / 4.4, math.abs(across - 0.5) / 2.1)
			local stand = V(x, 0, z).Magnitude / 1.6
			local lens = V(x, 0, z - 3).Magnitude / 2.4
			return math.clamp((math.min(bed, stand, lens) - 0.9) / 0.6, 0, 1)
		end
		-- Примятая трава: пучки лежат от него во все стороны, корни спрятаны под ним и под соседями.
		for ring, q in { { 0.25, 0.1, 0.44 }, { 0.95, 0.05, 0.5 } } do
			local off, up, size = q[1], q[2], q[3]
			local count = 30 + ring * 8
			for i = 1, count do
				if dead then
					return
				end
				-- точка на вытянутом овале вокруг тела
				local a = i / count * 6.28 + rng:NextNumber(-0.1, 0.1)
				local along = -1.8 + math.cos(a) * (2.5 + off) :: number
				local across = math.sin(a) * off
				local way = SUN * (math.cos(a) * (0.35 + off * 0.3)) + SIDE * math.sin(a) + SUN * rng:NextNumber(-0.55, 0.55) + SIDE * rng:NextNumber(-0.25, 0.25)
				local at = BED + SUN * along + SIDE * across
				local flat = CFrame.lookAt(Vector3.zero, way) * A(-rng:NextNumber(1.5, 1.57), 0, 0)
				put(grass[if i % 2 == 0 then "Tuft1" else "Tuft2"], CF(at.X, land(at.X, at.Z) + up, at.Z) * flat, size * rng:NextNumber(0.85, 1.1), false, false, dry(), if across > 0.05 and along < -1.9 then block else nil)
			end
		end
		for i = 1, 430 do
			if dead then
				return
			end
			local along, across = rng:NextNumber(-10.5, 6.5), rng:NextNumber(-6, 6.5)
			local body = math.max(math.abs(along + 1.6) / 3.5, math.abs(across) / 1.35)
			if body > 1 then
				local near = across > 0 and across < 3 and along > -6 and along < -1.6
				local at = BED + SUN * along + SIDE * across
				local lean = CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * A(-rng:NextNumber(0.25, if body < 1.5 then 1.45 else 1), 0, 0)
				put(grass[if i % 2 == 0 then "Tuft1" else "Tuft2"], CF(at.X, land(at.X, at.Z) - 0.04, at.Z) * lean, rng:NextNumber(0.28, if body < 1.5 then 0.42 else 0.56), false, false, dry(), if near then block else around)
			end
		end
		for i = 1, 26 do -- у камеры, которая смотрит на солнце
			local off = rng:NextNumber(-4.4, 5.2)
			local at = BED - SUN * rng:NextNumber(11.5, 14.2) + SIDE * (0.8 + off)
			put(grass[if i % 2 == 0 then "Tuft1" else "Tuft2"], on(at.X, at.Z, 0.1), rng:NextNumber(0.6, 0.8), false, false, dry(), front)
		end
		for i = 1, 1250 do
			if dead then
				return
			end
			local a, r = rng:NextNumber(0, 6.28), 15 * math.sqrt(rng:NextNumber())
			local x, z = 3 + math.cos(a) * r, 1.5 + math.sin(a) * r
			local k = low(x, z)
			if k > 0.05 then
				put(grass[if i % 3 == 0 then "Tuft2" else "Tuft1"], on(x, z, 0.12), rng:NextNumber(0.5, 0.82) * (0.35 + 0.65 * k), false, true, dry())
			end
		end
		for i = 1, 900 do
			if dead then
				return
			end
			local a, r = rng:NextNumber(0, 6.28), 15 + 36 * rng:NextNumber() ^ 1.2
			local x, z = 3 + math.cos(a) * r, 1.5 + math.sin(a) * r
			put(grass[if i % 3 == 0 then "Tuft2" else "Tuft1"], on(x, z, 0.15), rng:NextNumber(0.7, 1.15), false, false, dry())
		end
		-- камень у места, ещё один за спиной у первого кадра
		for _, q in ({ { BED - SIDE * 5.6 - SUN * 5.4, 0.62, 0.5 }, { V(3.4, 0, -9), 0.8, 2.2 }, { V(-9, 0, -7), 0.55, 1.1 } } :: { { any } }) do
			local at, size, turn = q[1] :: Vector3, q[2] :: number, q[3] :: number
			local r = kit:FindFirstChild("Rock")
			if r then
				local stone = r:Clone()
				stone.Size *= size
				stone.CFrame = ORIGIN * CF(at.X, land(at.X, at.Z) + stone.Size.Y * 0.04, at.Z) * A(0, turn, 0)
				stone.Parent = root
			end
		end
		-- Сад: деревья невысокие, с просветом туда, откуда светит солнце.
		local leaf = rgb(246, 206, 128)
		local function tree(name: string, at: Vector3, size: number)
			put(trees[name], on(at.X, at.Z, 0.5), size, true, false, leaf)
		end
		tree("Oak2", BED - SIDE * 9.5 - SUN * 7.5, 0.5)
		tree("Oak1", BED + SUN * 15 - SIDE * 10.5, 0.5)
		tree("Oak2", BED + SUN * 13 + SIDE * 11, 0.46)
		tree("Oak2", V(-7, 0, -17), 0.44)
		tree("Oak1", V(5, 0, -22), 0.42)
		tree("Oak2", V(14, 0, -19), 0.48)
		tree("Oak1", V(-17, 0, -12), 0.44)
		for i = 1, 30 do
			if dead then
				return
			end
			local a = i / 30 * 6.28 + rng:NextNumber(-0.08, 0.08)
			local way = V(math.cos(a), 0, math.sin(a))
			if way:Dot(SUN) < 0.9 then
				tree(if i % 2 == 0 then "Oak1" else "Oak2", way * rng:NextNumber(27, 40), rng:NextNumber(0.4, 0.6))
				put(trees[if i % 2 == 0 then "Bush1" else "Bush2"], on(way.X * 25 + 2, way.Z * 25, 0.3), rng:NextNumber(0.7, 1.2), true, false, leaf)
			end
		end
		local wood = { "Birch1", "Oak1", "Oak2", "Birch2", "Oak2", "Birch3" }
		for _ = 1, 120 do
			if dead then
				return
			end
			local a = rng:NextNumber(0, 6.28)
			local way = V(math.cos(a), 0, math.sin(a)) * rng:NextNumber(48, 150)
			if way.Unit:Dot(SUN) < 0.94 then
				put(trees[wood[rng:NextInteger(1, #wood)]], on(way.X, way.Z, 0.9), rng:NextNumber(0.6, 1), false, false, leaf)
			end
		end
		built = true
	end)

	local swayAt = 0
	local function sway(t: number)
		if t - swayAt < 1 / 40 and t >= swayAt then
			return
		end
		swayAt = t
		for i, base in swayBase do
			local p = base.Position
			local gust = 0.5 + 0.5 * noise(p.X * 0.04 - t * 0.3, p.Z * 0.04, 2)
			swayTo[i] = base
				* CF(0, -1, 0)
				* A((0.02 + 0.08 * gust) * math.sin(t * 1.9 + p.X * 0.5 + p.Z * 0.3), 0, 0.06 * gust * math.sin(t * 1.5 + p.Z * 0.6))
				* CF(0, 1, 0)
		end
		if #swayTo == #swayParts and #swayTo > 0 then
			workspace:BulkMoveTo(swayParts, swayTo, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end

	-- пыльца в солнечном воздухе
	local air = Instance.new("Part")
	air.Size = V(36, 7, 36)
	air.Transparency = 1
	air.Anchored, air.CanCollide, air.CanQuery, air.CanTouch, air.CastShadow = true, false, false, false, false
	air.CFrame = ORIGIN * CF(4, 4.5, 2)
	air.Parent = root
	local pollen = Instance.new("ParticleEmitter")
	pollen.Texture = Fx.GLOW
	pollen.Rate = 24
	pollen.Lifetime = NumberRange.new(6, 11)
	pollen.Speed = NumberRange.new(0.2, 0.6)
	pollen.SpreadAngle = Vector2.new(180, 180)
	pollen.Acceleration = V(0.1, 0.02, 0.05)
	pollen.Size = NumberSequence.new(0.06)
	pollen.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.25),
		NumberSequenceKeypoint.new(0.8, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	pollen.Color = ColorSequence.new(rgb(255, 246, 206))
	pollen.LightEmission = 0.4
	pollen.Parent = air

	-- ============================================================ небо и свет
	local theirs: Sky? = nil
	local mine = kit.MeadowSky:Clone()
	local weather = Light.clear()
	local now: string? = nil
	local function light(kind: string?)
		if kind == now then
			return
		end
		local first = now == nil
		now = kind
		if kind == nil then
			Light.stage(nil)
			Rain.hold(nil)
			mine.Parent = nil
			if theirs then
				theirs.Parent = Lighting
			end
			return
		end
		if first then
			theirs = Lighting:FindFirstChildOfClass("Sky")
			if theirs then
				theirs.Parent = nil
			end
			mine.Parent = Lighting
			Rain.hold("Clear")
		end
		Light.stage(function()
			return if now == "gold" then GOLD else DAY, weather, HOUR, 0
		end)
	end

	local shown = { true, true, true }
	local function dress(gold: boolean, bed: boolean, close: boolean)
		for i, q in { { front, gold }, { around, bed }, { block, bed and not close } } :: { { any } } do
			if shown[i] ~= q[2] then
				shown[i] = q[2]
				for _, d in q[1] do
					d.Transparency = if q[2] then 0 else 1
				end
			end
		end
	end

	return {
		dress = function(gold, bed, close)
			if built then
				dress(gold, bed, close)
			end
		end,
		ready = function()
			return built or os.clock() - started > 14
		end,
		light = light,
		air = sway,
		destroy = function()
			dead = true
			light(nil)
			mine:Destroy()
			root:Destroy()
		end,
	}
end

return Garden
