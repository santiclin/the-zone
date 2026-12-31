-- ART:rail_gaps
-- Три прохода через железнодорожную насыпь, кроме моста с блокпостом:
--   запад  (x ≈ -335): талая вода с болот размыла насыпь, рельсы висят над промоиной;
--   центр  (x = -58):  старый тоннель разобран от завала, внутри бьёт электра;
--   восток (x ≈ 480):  водопропускная труба под насыпью между свалкой и лагерем «Свободы».
-- Запуск: Edit, world_kit.luau впереди, ПОСЛЕ rail_embankment (после его повторного запуска удалить ZoneWorldAssets.RailBefore).
-- Можно повторять: забор, стены и путь каждый раз берутся из снимка.
local T = workspace.Terrain
local ARCH = WORLD.Regions.RailwayStation.Architecture
local E = ARCH.Embankment
local rng = Random.new(1986)
local function num(a: number, b: number): number return rng:NextNumber(a, b) end
local CREST, SIDE = 31, 8.6
local RUST, CONC, WOOD = C(98, 78, 66), C(128, 126, 118), C(84, 70, 56)

local before = (ASSETS :: any):FindFirstChild("RailBefore")
if not before then
	before = Instance.new("Folder")
	before.Name = "RailBefore"
	for _, m in { E.Barrier, E.Fence, E.TunnelCollapse, ARCH.RailwayTracks } do m:Clone().Parent = before end
	before.Parent = ASSETS
end
for _, name in { "Barrier", "Fence", "TunnelCollapse", "RailwayTracks" } do
	local home: Instance = if name == "RailwayTracks" then ARCH else E
	local now = home:FindFirstChild(name)
	if now then now:Destroy() end
	before[name]:Clone().Parent = home
end
local G = fresh(E, "Gaps")

-- ось пути: тот же сплайн, что в rail_embankment
local KEY = { V3(-820, 0, -262), V3(-748, 0, -250), V3(-660, 0, -235), V3(-600, 0, -222), V3(-520, 0, -212), V3(-400, 0, -213), V3(-330, 0, -236), V3(-260, 0, -285), V3(-195, 0, -326), V3(-130, 0, -340), V3(-60, 0, -340),
	V3(0, 0, -340), V3(60, 0, -340), V3(130, 0, -340), V3(200, 0, -356), V3(270, 0, -395), V3(340, 0, -428), V3(420, 0, -440), V3(560, 0, -438), V3(660, 0, -432), V3(748, 0, -430), V3(820, 0, -430) }
local fine: { Vector3 } = {}
for i = 2, #KEY - 2 do
	local a, b, c, d = KEY[i - 1], KEY[i], KEY[i + 1], KEY[i + 2]
	for s = 0, 19 do
		local t = s / 20
		fine[#fine + 1] = 0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
	end
end
fine[#fine + 1] = KEY[#KEY - 1]
local axis, left = { fine[1] }, 12
for i = 1, #fine - 1 do
	local a, b = fine[i], fine[i + 1]
	local len, at = (b - a).Magnitude, 0
	while len - at >= left do
		at += left
		left = 12
		axis[#axis + 1] = a:Lerp(b, at / len)
	end
	left -= len - at
end
local function near(x: number): number
	local best = 1
	for i, p in axis do if math.abs(p.X - x) < math.abs(axis[best].X - x) then best = i end end
	return best
end
-- система отсчёта прохода: X вдоль пути на восток, Z на юг
local function frame(i: number): CFrame
	local dir = (axis[i + 1] - axis[i - 1]).Unit
	return CFrame.fromMatrix(axis[i], dir, Vector3.yAxis, V3(-dir.Z, 0, dir.X))
end
-- дыра в невидимой стене: half в обе стороны; roof: сверху стена остаётся
local function hole(at: Vector3, half: number, roof: number?)
	for _, b in E.Barrier:GetChildren() do
		if not b:IsA("BasePart") then continue end
		local rel = b.CFrame:PointToObjectSpace(V3(at.X, b.Position.Y, at.Z))
		local onX = b.Size.X > b.Size.Z
		local s, d, len = if onX then rel.X else rel.Z, if onX then rel.Z else rel.X, if onX then b.Size.X else b.Size.Z
		if math.abs(d) > 3 or math.abs(s) > len / 2 + half then continue end
		local low, high = b.Position.Y - b.Size.Y / 2, b.Position.Y + b.Size.Y / 2
		if roof and low >= roof then continue end
		local function piece(from: number, to: number, y0: number, y1: number)
			if to - from < 0.3 or y1 - y0 < 0.3 then return end
			local c = b:Clone() :: BasePart
			local m = (from + to) / 2
			c.Size = if onX then V3(to - from, y1 - y0, b.Size.Z) else V3(b.Size.X, y1 - y0, to - from)
			c.CFrame = b.CFrame * CF(if onX then m else 0, (y0 + y1) / 2 - b.Position.Y, if onX then 0 else m)
			c.Parent = b.Parent
		end
		local a, z = math.max(s - half, -len / 2), math.min(s + half, len / 2)
		piece(-len / 2, a, low, high)
		piece(z, len / 2, low, high)
		if roof then piece(a, z, roof, high) end
		b:Destroy()
	end
end
-- деревья и камни: из прохода убрать, рядом опустить вместе с землёй
local function green(name: string): boolean
	return name:match("^Prop_%a+Tree$") ~= nil or name:match("^Boulder") ~= nil or VEG:FindFirstChild(name) ~= nil
end
local function terrain(x0: number, x1: number, z0: number, z1: number, shape: (number, number, number) -> (number, Enum.Material?), clear: (number, number) -> boolean)
	local list: { { any } } = {}
	local function look(m: Instance)
		if m:IsA("PVInstance") and green(m.Name) then
			local p = m:GetPivot().Position
			if p.X > x0 and p.X < x1 and p.Z > z0 and p.Z < z1 and p.Y > 0 then table.insert(list, { m, p, (ground(p.X, p.Z)) }) end
		end
	end
	for _, region in WORLD.Regions:GetChildren() do for _, g in region:GetChildren() do for _, m in g:GetChildren() do look(m) end end end
	for _, m in WORLD.Undergrowth:GetChildren() do look(m) end
	for _, b in WORLD.Wilds:GetChildren() do for _, m in b:GetChildren() do look(m) end end
	sculpt(x0, x1, z0, z1, shape, function() return true end)
	for _, q in list do
		local m, p, was = q[1] :: PVInstance, q[2] :: Vector3, q[3] :: number
		if m.Parent == nil then continue end
		if clear(p.X, p.Z) then
			m:Destroy()
		elseif not VEG:FindFirstChild(m.Name) then -- растения из набора двигает сам sculpt
			local dy = ground(p.X, p.Z) - was
			if math.abs(dy) > 0.05 then m:PivotTo(m:GetPivot() + V3(0, dy, 0)) end
		end
	end
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local stone: Model? = nil
for _, m in WORLD.Undergrowth:GetChildren() do
	if m.Name:match("^Boulder") and m:IsA("Model") then stone = m break end
end
local function rock(x: number, z: number, k: number, sink: number)
	if not stone then return end
	local c = stone:Clone()
	c:ScaleTo(c:GetScale() * k)
	local _, size = c:GetBoundingBox()
	c:PivotTo(CF(x, ground(x, z), z) * CFrame.Angles(num(-0.4, 0.4), num(0, 6), num(-0.4, 0.4)))
	local box = c:GetBoundingBox()
	c:PivotTo(c:GetPivot() + V3(0, ground(x, z) + size.Y * (0.5 - sink) - box.Position.Y, 0))
	c.Parent = G
end
local function rubble(cf: CFrame, s: number)
	part(G, cf * CFrame.Angles(num(0, 3), num(0, 3), num(0, 3)), V3(s, s * 0.6, s * 1.2), M.Concrete, C(118, 115, 106))
end

-- ============================================================ 1. Промоина
do
	local i = near(-335)
	local F = frame(i)
	local c = F.Position
	local function floor(d: number): number return 13.4 + (8.2 - 13.4) * smooth((d + 30) / 62) end
	local function shape(x: number, z: number, was: number): (number, Enum.Material?)
		local p = F:PointToObjectSpace(V3(x, 0, z))
		if math.abs(p.Z) > 48 or math.abs(p.X) > 34 then return was, nil end
		local wide = 6 + math.noise(p.Z / 9, 4.2) * 3 + math.max(0, p.Z - 8) * 0.12
		local out = math.max(0, math.abs(p.X + math.noise(p.Z / 13, 9.1) * 4) - wide)
		local h = floor(p.Z) + out * (1.25 + math.noise(x / 7, z / 7, 2) * 0.5) + math.noise(x / 6, z / 6, 1.7) * 0.7
		if h >= was - 0.2 then return was, nil end
		local n = math.noise(x / 8, z / 8, 6)
		return h, if out < 0.5 then (if p.Z > 4 then M.Mud else M.Ground) elseif n > 0.25 then M.Rock else M.Ground
	end
	terrain(c.X - 52, c.X + 52, c.Z - 60, c.Z + 60, shape, function(x, z)
		local p = F:PointToObjectSpace(V3(x, 0, z))
		return math.abs(p.X) < 15 and math.abs(p.Z) < 50
	end)
	-- забор: пролёты над промоиной упали, крайние повисли
	for _, m in E.Fence:GetChildren() do
		local p = F:PointToObjectSpace(m:GetPivot().Position)
		if m:IsA("BasePart") then p = F:PointToObjectSpace(m.Position) end
		if math.abs(p.Z - SIDE) > 6 then continue end
		if math.abs(p.X) < 21 then
			m:Destroy()
		elseif math.abs(p.X) < 29 and m:IsA("Model") then
			local s = math.sign(p.X)
			local foot = F * CF(p.X + s * 4.8, CREST, SIDE)
			m:PivotTo(foot * CFrame.Angles(math.rad(s * 5), 0, math.rad(s * 9)) * foot:Inverse() * m:GetPivot() - V3(0, 0.6, 0))
		end
	end
	for _, q in { { -11, 15, 40 }, { 10, 24, -65 } } do -- лежат внизу, по склону
		local at = F * V3(q[1], 0, q[2])
		local up = (F.Rotation * yaw(q[3])).UpVector:Cross((F.Rotation * yaw(q[3])).RightVector).Unit
		local right = (F.Rotation * yaw(q[3])).RightVector
		local function spot(u: number, r: number): Vector3
			local p = at + up * u + right * r
			return V3(p.X, (ground(p.X, p.Z)), p.Z)
		end
		local along, across = (spot(4, 0) - spot(-4, 0)).Unit, (spot(0, 4) - spot(0, -4)).Unit
		local out = across:Cross(along).Unit
		local mid = (spot(4, 0) + spot(-4, 0) + spot(0, 4) + spot(0, -4)) / 4
		place(G, "Fence", CFrame.fromMatrix(mid - along * 4.5 + out * 0.1, along:Cross(out), along, out), { name = "FallenPanel" })
	end
	hole(F * V3(0, 0, SIDE), 21, nil)
	-- путь: четыре звена без насыпи, рельсы провисли
	local rails = ARCH.RailwayTracks
	local a, b = axis[i - 2], axis[i + 2]
	for _, p in rails:GetChildren() do
		local q = F:PointToObjectSpace((p :: BasePart).Position)
		if math.abs(q.X) < 23 and math.abs(q.Z) < 12 then p:Destroy() end
	end
	local N = 12
	for k, side in { -2.6, 2.6 } do
		local sag = if k == 1 then 3.4 else 4.3
		local last: Vector3? = nil
		for n = 0, N do
			local t = n / N
			local f = i - 2 + t * 4
			local j = math.min(math.floor(f), i + 1)
			local on = axis[j]:Lerp(axis[j + 1], f - j)
			local dir = (axis[j + 1] - axis[j]).Unit
			local p = V3(on.X, 32.1 - sag * 4 * t * (1 - t), on.Z) + V3(-dir.Z, 0, dir.X) * side
			if last then
				part(rails, CFrame.lookAt(last:Lerp(p, 0.5), p), V3(0.35, 0.55, (p - last).Magnitude + 0.12), M.CorrodedMetal, C(112, 82, 64)).CastShadow = false
			end
			last = p
		end
	end
	for n = 1, 9 do -- шпалы: часть держится на костылях, часть внизу
		local t = n / 10
		local f = i - 2 + t * 4
		local j = math.min(math.floor(f), i + 1)
		local on = axis[j]:Lerp(axis[j + 1], f - j)
		local dir = (axis[j + 1] - axis[j]).Unit
		if rng:NextNumber() < 0.62 then
			local y = 31.72 - 3.85 * 4 * t * (1 - t)
			part(rails, CFrame.lookAt(V3(on.X, y, on.Z), V3(on.X, y, on.Z) + dir) * CFrame.Angles(0, 0, math.rad(-3.5) * 4 * t * (1 - t)) * yaw(num(-7, 7)), V3(9.2, 0.34, 1), M.Wood, WOOD, false)
		else
			local x, z = on.X + num(-3, 3), on.Z + num(-3, 7)
			part(G, CF(x, ground(x, z) + 0.2, z) * CFrame.Angles(num(-0.3, 0.3), num(0, 3), num(-0.2, 0.2)), V3(9.2, 0.5, 1), M.Wood, WOOD)
		end
	end
	for _, q in { { -9, 6, 0.75 }, { 9.5, -8, 0.9 }, { -8.5, -20, 0.6 }, { 8, 21, 0.7 }, { 11, 33, 1 }, { -12, 36, 0.8 } } do
		local at = F * V3(q[1], 0, q[2])
		rock(at.X, at.Z, q[3], 0.3)
	end
	for _ = 1, 16 do -- щебень с пути осыпался вниз
		local at = F * V3(num(-9, 9), 0, num(-14, 16))
		local s = num(0.4, 1.1)
		part(G, CF(at.X, ground(at.X, at.Z) + s * 0.15, at.Z) * CFrame.Angles(num(0, 3), num(0, 3), num(0, 3)), V3(s, s * 0.7, s), M.Rock, C(104, 98, 90), false)
	end
	for _ = 1, 9 do
		local at = F * V3(num(-1, 1) * 12, 0, num(-36, 38))
		plant(G, if rng:NextNumber() < 0.5 then "Tuft1" else "Bush1", at.X, at.Z, num(0.7, 1.1), rng)
	end
end
task.wait()

-- ============================================================ 2. Старый тоннель
do
	local X = -58
	local region = Region3.new(V3(X - 10, 8, -364), V3(X + 10, 24, -316)) -- -68..-48
	local mm, oo = T:ReadVoxels(region, 4)
	for a = 1, #mm do
		for b = 1, #mm[1] do
			for c = 1, #mm[1][1] do mm[a][b][c], oo[a][b][c] = M.Air, 0 end
		end
	end
	T:WriteVoxels(region, 4, mm, oo)
	-- спуски к порталам
	terrain(X - 24, X + 24, -392, -360, function(x, z, was)
		local d = -361 - z
		local h = 12.6 + math.max(0, d - 2) * 0.16 + math.max(0, math.abs(x - X) - 6.5) * 0.9 + math.noise(x / 6, z / 6, 3) * 0.3
		if d < 0 or h >= was - 0.1 then return was, nil end
		return h, M.Ground
	end, function(x, z) return math.abs(x - X) < 8 and z > -390 end)
	terrain(X - 24, X + 24, -320, -296, function(x, z, was)
		local d = z + 319
		local h = 12.6 + math.max(0, d - 2) * 0.16 + math.max(0, math.abs(x - X) - 6.5) * 0.9 + math.noise(x / 6, z / 6, 3) * 0.3
		if d < 0 or h >= was - 0.1 then return was, nil end
		return h, M.Ground
	end, function(x, z) return math.abs(x - X) < 12 end)
	E.TunnelCollapse:Destroy()
	for _, s in { -1, 1 } do -- оголовки
		local z = -340 + s * 21.4
		part(G, CF(X, 25, z), V3(17, 4.6, 2), M.Concrete, CONC)
		part(G, CF(X, 27.6, z), V3(18, 0.8, 2.8), M.Concrete, C(108, 106, 100))
		for _, k in { -1, 1 } do
			part(G, CF(X + k * 7.4, 17.4, z), V3(2.2, 12.6, 2), M.Concrete, CONC)
			part(G, CF(X + k * 10.6, 18, z + s * 2.4) * yaw(-k * s * 38), V3(7, 13, 1.4), M.Concrete, C(116, 114, 106))
		end
	end
	-- завал разобран до половины: у западной стены осталась груда
	for _ = 1, 15 do rubble(CF(num(-63.4, -60.6), 12.4 + num(0, 1.7), num(-352, -345)), num(1.2, 2.6)) end
	for _, q in { { -61.6, -349, 0.5 }, { -60.4, -346.6, 0.8 } } do part(G, CF(q[1], 15.6, q[2]) * CFrame.Angles(0.5, 0.3, q[3]), V3(0.4, 7, 0.4), M.CorrodedMetal, RUST) end
	for _, q in { { -54.6, -350 }, { -54, -347 }, { -62, -324 } } do rubble(CF(q[1], 12.7, q[2]), num(0.7, 1.1)) end
	for _, q in { { -56.4, -353, 12 }, { -57.6, -326, -20 } } do
		part(G, CF(q[1], 12.42, q[2]) * yaw(q[3]), V3(0.9, 0.25, 8), M.WoodPlanks, WOOD)
	end
	hole(V3(X, 0, -340 + SIDE), 6.4, 25)
end
task.wait()

-- ============================================================ 3. Водопропускная труба
do
	local i = near(480)
	local F = frame(i)
	local c = F.Position
	local FLOOR, REACH = 14.5, 17 -- дно трубы и половина её длины
	local function shape(x: number, z: number, was: number): (number, Enum.Material?)
		local p = F:PointToObjectSpace(V3(x, 0, z))
		local d = math.abs(p.Z)
		if d < REACH + 0.5 or d > 48 or math.abs(p.X) > 26 then return was, nil end
		local out = math.max(0, math.abs(p.X + math.noise(p.Z / 11, 2.7) * 2.4 * smooth((d - 22) / 10)) - 4.6)
		local h = FLOOR - 0.3 + math.max(0, d - 27) * 0.24 + out * 0.95 + math.noise(x / 6, z / 6, 8) * 0.35
		if h >= was - 0.2 then return was, nil end
		return h, if out < 1 then M.Mud elseif math.noise(x / 8, z / 8, 6) > 0.2 then M.LeafyGrass else M.Ground
	end
	terrain(c.X - 34, c.X + 34, c.Z - 52, c.Z + 52, shape, function(x, z)
		local p = F:PointToObjectSpace(V3(x, 0, z))
		return math.abs(p.X) < 9 and math.abs(p.Z) < 46
	end)
	-- вынуть землю под трубу
	local x0, z0 = math.floor((c.X - 8) / 4 + 0.5) * 4, math.floor((c.Z - REACH - 1) / 4) * 4
	local region = Region3.new(V3(x0, 8, z0), V3(x0 + 16, 24, math.ceil((c.Z + REACH + 1) / 4) * 4))
	local mm, oo = T:ReadVoxels(region, 4)
	for a = 1, #mm do
		for b = 1, #mm[1] do
			for k = 1, #mm[1][1] do mm[a][b][k], oo[a][b][k] = M.Air, 0 end
		end
	end
	T:WriteVoxels(region, 4, mm, oo)
	local base = CF(V3(x0 + 8, 0, c.Z)) * F.Rotation
	local R, MID = 4.3, FLOOR + 3.4
	local sides = 12
	local wide = 2 * (R + 0.7) * math.tan(math.pi / sides) + 0.05
	for q = 0, 3 do -- звенья разошлись на стыках
		local len = (2 * REACH) / 4
		local ring = base * CF(num(-0.12, 0.12), MID + num(-0.1, 0.06), -REACH + len * (q + 0.5))
		for k = 0, sides - 1 do
			local s = part(G, ring * CFrame.Angles(0, 0, k * 2 * math.pi / sides) * CF(0, R + 0.35, 0), V3(wide, 0.7, len - 0.12), M.Concrete, C(112, 111, 104))
			s.Name = "Pipe"
		end
	end
	for _, s in { -1, 1 } do -- оголовки: стена с круглым проёмом набрана из балок
		local z = s * (REACH + 0.2)
		local col = C(122, 120, 112)
		part(G, base * CF(0, MID + R + 1.6, z), V3(21, 2.6, 1.6), M.Concrete, col)
		part(G, base * CF(0, MID + R + 3.1, z), V3(22, 0.6, 2.2), M.Concrete, C(106, 104, 98))
		for _, k in { -1, 1 } do
			part(G, base * CF(k * (R + 3.3), MID - 0.4, z), V3(6, 11, 1.6), M.Concrete, col)
			for _, u in { -1, 1 } do -- углы проёма
				part(G, base * CF(k * (R - 0.35), MID + u * (R - 0.35), z) * CFrame.Angles(0, 0, -k * u * math.pi / 4), V3(3.6, 1.7, 1.5), M.Concrete, col)
			end
			part(G, base * CF(k * 11.6, MID - 1.6, z + s * 2.6) * yaw(-k * s * 42), V3(8, 10.6, 1.2), M.Concrete, C(114, 112, 104))
		end
		part(G, base * CF(0, FLOOR - 0.75, z + s * 2.6), V3(9.6, 0.9, 6), M.Concrete, C(104, 102, 95)) -- лоток
	end
	local silt = part(G, base * CF(0, FLOOR - 0.12, 0), V3(5.4, 0.5, 2 * REACH + 5), M.Mud, C(70, 60, 46))
	silt.Name = "Silt"
	local wet = part(G, base * CF(0, FLOOR + 0.15, 0), V3(3.4, 0.05, 2 * REACH + 4.6), M.SmoothPlastic, C(52, 50, 42), false)
	wet.Reflectance, wet.CastShadow = 0.14, false
	-- решётку выломали и бросили рядом
	for _, q in { { -1, 11, 24.5, 8, 74 } } do
		local at = base * CF(q[2], 0, q[3])
		local y = ground(at.X, at.Z)
		local g = CF(at.X, y + 2.2, at.Z) * F.Rotation * yaw(q[4]) * CFrame.Angles(math.rad(q[5] - 90), 0, 0)
		for k = -3, 3 do part(G, g * CF(k * 1.15, 0, 0), V3(0.22, 7.4, 0.22), M.CorrodedMetal, RUST, false) end
		for _, k in { -2.4, 2.4 } do part(G, g * CF(0, k, 0), V3(7.6, 0.3, 0.3), M.CorrodedMetal, RUST, false) end
	end
	for k = -3, 3 do -- обрезки прутьев над входом
		if k ~= 0 then part(G, base * CF(k * 1.15, MID + math.sqrt(R * R - (k * 1.15) ^ 2) - 0.35, REACH + 0.6) * CFrame.Angles(num(-0.3, 0.3), 0, num(-0.2, 0.2)), V3(0.2, num(0.7, 1.5), 0.2), M.CorrodedMetal, RUST, false) end
	end
	for _, q in { { 7.4, 30, 0.7 }, { -8, -27, 0.8 }, { 8, -34, 0.6 }, { -8.4, 36, 0.9 } } do
		local at = F * V3(q[1], 0, q[2])
		rock(at.X, at.Z, q[3], 0.3)
	end
	for _ = 1, 10 do
		local at = F * V3((if rng:NextNumber() < 0.5 then -1 else 1) * num(7, 12), 0, (if rng:NextNumber() < 0.5 then -1 else 1) * num(24, 44))
		plant(G, if rng:NextNumber() < 0.6 then "Tuft2" else "Tuft1", at.X, at.Z, num(0.7, 1.2), rng)
	end
	hole(base * V3(0, 0, SIDE), 4.6, MID + R + 0.6)
end
return ("проходы готовы: деталей %d, стен %d, пролётов забора %d"):format(#G:GetDescendants(), #E.Barrier:GetChildren(), #E.Fence:GetChildren())
