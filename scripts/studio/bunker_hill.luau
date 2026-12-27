-- ART:bunker_hill
-- Бункер Пидоровича в холме у южного забора: портал, три марша вниз с двумя поворотами налево, внизу прежняя комната.
-- Старая яма у дороги засыпается. Запуск: Studio, режим Edit; можно повторно (земля и кусты берутся из снимка до холма).
-- После запуска сохранить место.
local T = workspace.Terrain
local M = Enum.Material
local C = Color3.fromRGB
local V = Vector3.new
local store = game.ServerStorage.ZoneWorldAssets
local camp = workspace.ZoneWorld:FindFirstChild("DriftersCamp", true)
local bunker = camp:FindFirstChild("TraderBunker_Yakov", true)
local hooks = camp.GameplayHooks
local rng = Random.new(41)
local out = {}

-- ============================================================ 1. земля
local X0, Y0, Z0, X1, Y1, Z1 = -112, -32, 20, 8, 44, 112
local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
local saved = store:FindFirstChild("BunkerHillBefore")
if saved then
	T:PasteRegion(saved, corner, true)
else
	saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
	saved.Name = "BunkerHillBefore"
	saved.Parent = store
end
local region = Region3.new(V(X0, Y0, Z0), V(X1, Y1, Z1))
local mats, occ = T:ReadVoxels(region, 4)
local NX, NY, NZ = (X1 - X0) / 4, (Y1 - Y0) / 4, (Z1 - Z0) / 4
local function smooth(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function hill(x, z)
	local d = math.sqrt(((x + 62) / 36) ^ 2 + ((z - 86) / 21) ^ 2)
	local f = 1 - smooth((d - 0.3) / 0.7)
	return f * (16.5 + math.noise(x * 0.09, z * 0.09, 3) * 1.6)
end
-- высота поверхности: центр верхней непустой ячейки + 4 × её заполнение
local before, after = {}, {}
for ix = 1, NX do
	before[ix], after[ix] = {}, {}
	for iz = 1, NZ do
		local h = 14
		for iy = NY, 1, -1 do
			local o = occ[ix][iy][iz]
			if o > 0.02 and mats[ix][iy][iz] ~= M.Water then
				h = Y0 + iy * 4 - 2 + 4 * o
				break
			end
		end
		before[ix][iz] = h
		after[ix][iz] = math.max(h, 14)
	end
end
-- засыпанная яма и подход к порталу: прежние бугры и борта выглаживаются
local function centre(ix, iz) return X0 + ix * 4 - 2, Z0 + iz * 4 - 2 end
local function pit(x, z) return x > -84 and x < -10 and z > 24 and z < 68 end
for _ = 1, 14 do
	local copy = {}
	for ix = 2, NX - 1 do
		copy[ix] = {}
		for iz = 2, NZ - 1 do
			local x, z = centre(ix, iz)
			if pit(x, z) then copy[ix][iz] = (after[ix - 1][iz] + after[ix + 1][iz] + after[ix][iz - 1] + after[ix][iz + 1] + after[ix][iz] * 2) / 6 end
		end
	end
	for ix, row in copy do for iz, h in row do after[ix][iz] = h end end
end
for ix = 1, NX do
	for iz = 1, NZ do
		local x, z = centre(ix, iz)
		local h, goal = before[ix][iz], after[ix][iz] + hill(x, z)
		if x > -76 and x < -64 and z > 52 and z < 72 then
			goal = if z > 60 then 13.9 else goal + (14.1 - goal) * (z - 48) / 12
		end
		after[ix][iz] = goal
		if pit(x, z) or math.abs(goal - h) > 0.05 then
			local leaf = math.noise(x * 0.07, z * 0.07, 9) > 0.18
			for iy = 7, NY do
				local c = Y0 + iy * 4 - 2
				local o = math.clamp((goal - c) / 4, 0, 1)
				if o < 0.02 then
					occ[ix][iy][iz], mats[ix][iy][iz] = 0, M.Air
				else
					occ[ix][iy][iz] = o
					mats[ix][iy][iz] = if goal - c > 5 then M.Ground elseif leaf then M.LeafyGrass else M.Grass
				end
			end
		end
	end
end
local function heights(x, z)
	local ix, iz = math.clamp(math.floor((x - X0) / 4) + 1, 1, NX), math.clamp(math.floor((z - Z0) / 4) + 1, 1, NZ)
	return before[ix][iz], after[ix][iz]
end

-- ходы: пол и потолок по длине хода; ячейки берутся с запасом, чтобы земля не вылезла сквозь стены
local TOP, A, B, LOW = 14.4, 6.4, -1.6, -9.6
local CLEAR = 8
local function along(t, t0, t1, y0, y1) return y0 + (y1 - y0) * math.clamp((t - t0) / (t1 - t0), 0, 1) end
local function carve(x0, x1, z0, z1, span)
	for ix = (x0 - X0) / 4 + 1, (x1 - X0) / 4 do
		for iz = (z0 - Z0) / 4 + 1, (z1 - Z0) / 4 do
			local lo, hi = span(X0 + ix * 4 - 4, Z0 + iz * 4 - 4)
			local b, t = math.floor((lo - 2) / 4) * 4, if hi == math.huge then Y1 else math.ceil((hi + 2) / 4) * 4
			for iy = math.max((b - Y0) / 4 + 1, 1), math.min((t - Y0) / 4, NY) do
				occ[ix][iy][iz], mats[ix][iy][iz] = 0, M.Air
			end
		end
	end
end
carve(-76, -64, 72, 96, function(_, z)
	return along(z + 4, 76, 88, TOP, A), if z < 80 then math.huge else along(z, 76, 88, 22, A + CLEAR)
end)
carve(-76, -44, 84, 96, function(x) return along(x + 4, -67, -55, A, B), along(x, -67, -55, A + CLEAR, B + CLEAR) end)
carve(-60, -44, 68, 96, function(_, z) return along(z, 76, 88, LOW, B), along(z + 4, 76, 88, LOW + CLEAR, B + CLEAR) end)
carve(-64, -36, 40, 72, function() return LOW, -0.9 end)
-- тропа от дороги к порталу
local ROUTE = { Vector2.new(-14, 40), Vector2.new(-36, 47), Vector2.new(-58, 52), Vector2.new(-70, 64) }
for ix = 1, NX do
	for iz = 1, NZ do
		local p, best = Vector2.new(X0 + ix * 4 - 2, Z0 + iz * 4 - 2), 99
		for i = 1, #ROUTE - 1 do
			local a, d = ROUTE[i], ROUTE[i + 1] - ROUTE[i]
			best = math.min(best, (p - a - d * math.clamp((p - a):Dot(d) / d:Dot(d), 0, 1)).Magnitude)
		end
		if best < 3.4 + math.noise(p.X * 0.2, p.Y * 0.2, 1) * 2 then
			for iy = 10, NY do
				if occ[ix][iy][iz] > 0 then mats[ix][iy][iz] = M.Ground end
			end
		end
	end
end
T:WriteVoxels(region, 4, mats, occ)

-- ============================================================ 2. комната переезжает целиком
local MOVE = CFrame.new(-13.4, -13.7, 105) * CFrame.Angles(0, -math.pi / 2, 0)
local GONE = { "^Step%d", "^StairTop$", "^StairLanding$", "^StairCurb", "^StairHood", "^StairWall", "^EarthCap$", "^EarthSkirt" }
local function ground(x, z) return select(2, heights(x, z)) end
if not bunker:GetAttribute("InHill") then
	for _, d in bunker:GetChildren() do
		local gone = false
		for _, p in GONE do gone = gone or d.Name:match(p) ~= nil end
		if gone then
			d:Destroy()
		elseif d.Name == "BunkerSign" then
			d.CFrame = CFrame.new(-70, 22.4, 69.2) * CFrame.Angles(0, math.pi / 2, 0) * d.CFrame.Rotation
		elseif d:IsA("PVInstance") then
			d:PivotTo(MOVE * d:GetPivot())
		end
	end
	bunker.Trader_Yakov:SetAttribute("FloorY", LOW)
	bunker:SetAttribute("InHill", true)
end
bunker.VentStack.CFrame = CFrame.new(-56, ground(-56, 80) + 2.2, 80) * bunker.VentStack.CFrame.Rotation
bunker.VentCap.CFrame = CFrame.new(-56, ground(-56, 80) + 5.8, 80)

-- ============================================================ 3. бетон
local old = bunker:FindFirstChild("Descent")
if old then old:Destroy() end
local set = Instance.new("Folder")
set.Name = "Descent"
local WALL, SLAB, DARK, BAND, IRON = C(122, 122, 112), C(116, 114, 106), C(150, 150, 138), C(92, 112, 92), C(104, 94, 82)
local function part(name, size, cf, mat, color, solid)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.CFrame = name, true, size, cf
	p.Material, p.Color, p.CanCollide, p.CanTouch = mat, color, solid ~= false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = set
	return p
end
local function box(name, x0, x1, y0, y1, z0, z1, mat, color, solid)
	return part(name, V(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), mat or M.Concrete, color or WALL, solid)
end
-- наклонная плита: a и b — середины нижней кромки
local function slope(name, a, b, width, height, mat, color, solid)
	local cf = CFrame.lookAt((a + b) / 2, b)
	return part(name, V(width, height, (b - a).Magnitude), cf * CFrame.new(0, height / 2, 0), mat or M.Concrete, color or WALL, solid)
end
local function rod(name, a, b, d, mat, color)
	local p = part(name, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), mat or M.CorrodedMetal, color or IRON, false)
	p.Shape = Enum.PartType.Cylinder
	return p
end
-- стены
box("WallWest", -74.5, -73, 3, 23.2, 70, 95.5)
box("WallEast", -67, -65.5, 3, 23.2, 70, 88)
box("WallSouth", -73, -47.5, -4, 16, 93.7, 95.5)
box("WallMid", -65.5, -55, -4, 16, 86.5, 88)
box("WallShaftE", -49, -47.5, -11.2, 8, 70, 94)
box("WallShaftW", -56.5, -55, -11.2, 8, 70, 86.5)
-- полы и площадки
box("FloorPortal", -73, -67, 13.1, TOP, 69.4, 76, nil, SLAB)
box("LandingA", -73, -67, 4.9, A, 88, 94, nil, SLAB)
box("LandingB", -55, -49, -3.1, B, 88, 94, nil, SLAB)
box("Vestibule", -55, -49, -11.1, LOW, 70, 76, nil, SLAB)
box("Apron", -73.6, -66.4, 13.2, TOP + 0.04, 61.5, 69.4, nil, SLAB)
for i = 1, 10 do
	local s = (i - 1) * 1.2
	local edge = if i == 1 then C(146, 122, 58) else SLAB
	box("StepA" .. i, -73, -67, TOP - 0.8 * i - 1.4, TOP - 0.8 * i, 76 + s, 77.25 + s, nil, SLAB)
	box("StepB" .. i, -67 + s, -65.75 + s, A - 0.8 * i - 1.4, A - 0.8 * i, 88, 94, nil, SLAB)
	box("StepC" .. i, -55, -49, B - 0.8 * i - 1.4, B - 0.8 * i, 86.75 - s, 88 - s, nil, SLAB)
	-- стальной уголок на кромке
	box("NoseA", -72.9, -67.1, TOP - 0.8 * i + 0.72, TOP - 0.8 * i + 0.81, 75.88 + s, 76.06 + s, M.CorrodedMetal, if i == 1 then edge else IRON, false)
	box("NoseB", -67.12 + s, -66.94 + s, A - 0.8 * i + 0.72, A - 0.8 * i + 0.81, 88.1, 93.9, M.CorrodedMetal, if i == 1 then edge else IRON, false)
	box("NoseC", -54.9, -49.1, B - 0.8 * i + 0.72, B - 0.8 * i + 0.81, 87.94 - s, 88.12 - s, M.CorrodedMetal, if i == 1 then edge else IRON, false)
end
-- потолки
slope("CeilA", V(-70, 22, 75.6), V(-70, A + CLEAR, 88.1), 6.4, 1.4)
box("CeilLandingA", -73.2, -66.9, A + CLEAR, A + CLEAR + 1.5, 88, 94.2)
slope("CeilB", V(-67.1, A + CLEAR, 91), V(-54.9, B + CLEAR, 91), 6.4, 1.4)
box("CeilLandingB", -55.1, -48.8, B + CLEAR, B + CLEAR + 1.5, 88, 94.2)
slope("CeilC", V(-52, B + CLEAR, 88.1), V(-52, LOW + CLEAR, 75.9), 6.4, 1.4)
box("CeilVestibule", -55.2, -48.8, LOW + CLEAR, LOW + CLEAR + 1.5, 70, 76)
-- портал
box("HoodRoof", -75.3, -64.7, 22, 23.8, 69.4, 82.5, nil, DARK)
box("Lintel", -73.4, -66.6, 21, 23.9, 69.1, 70.7, nil, DARK)
box("JambW", -75.4, -73, 12.6, 23.9, 69.1, 70.7, nil, DARK)
box("JambE", -67, -64.6, 12.6, 23.9, 69.1, 70.7, nil, DARK)
box("Canopy", -75.6, -64.4, 23.9, 24.5, 67.6, 71.2, nil, DARK)
for _, w in { { -76.3, -73.6 }, { -66.4, -63.7 } } do
	box("WingHigh", w[1], w[2], 12, 19.6, 66, 69.1, nil, DARK)
	box("WingLow", w[1], w[2], 12, 17, 62, 66, nil, DARK)
	box("WingCapHigh", w[1] - 0.15, w[2] + 0.15, 19.6, 19.95, 65.8, 69.1, nil, SLAB)
	box("WingCapLow", w[1] - 0.15, w[2] + 0.15, 17, 17.35, 61.8, 65.8, nil, SLAB)
end

-- ============================================================ 4. отделка
-- масляная краска понизу
-- на марше верх полосы идёт по клину, а низ прячется под ступени: торцы остаются вертикальными
local function band(a, b, side)
	a, b = a + side, b + side
	local flat = V(b.X, a.Y, b.Z)
	local run, fall = (flat - a).Magnitude, a.Y - b.Y
	local mid = (a + flat) / 2
	local face = CFrame.lookAt(V(mid.X, b.Y, mid.Z), V(flat.X, b.Y, flat.Z))
	part("Paint", V(0.07, 3.3, run), face * CFrame.new(0, 1.65, 0), M.Plaster, BAND, false)
	if fall > 0.1 then
		local w = Instance.new("WedgePart")
		w.Name, w.Anchored, w.CanCollide, w.CanTouch = "PaintWedge", true, false, false
		w.Size, w.CFrame, w.Material, w.Color = V(0.07, fall, run), face * CFrame.new(0, 3.3 + fall / 2, 0), M.Plaster, BAND
		w.Parent = set
	end
	slope("PaintLine", a + V(0, 3.24, 0), b + V(0, 3.24, 0), 0.09, 0.12, M.Plaster, C(42, 48, 42), false)
end
local function flight(a, b, side)
	band(a, b, side)
	band(a, b, -side)
end
flight(V(-70, TOP, 70.8), V(-70, TOP, 76), V(2.98, 0, 0))
flight(V(-70, TOP, 76), V(-70, A, 88), V(2.98, 0, 0))
band(V(-72.98, A, 88), V(-72.98, A, 94), Vector3.zero)
band(V(-73, A, 93.68), V(-67, A, 93.68), Vector3.zero)
band(V(-67, A, 88.02), V(-55, B, 88.02), Vector3.zero)
band(V(-67, A, 93.68), V(-55, B, 93.68), Vector3.zero)
band(V(-55, B, 93.68), V(-49, B, 93.68), Vector3.zero)
band(V(-49.02, B, 94), V(-49.02, B, 88), Vector3.zero)
flight(V(-52, B, 88), V(-52, LOW, 76), V(2.98, 0, 0))
flight(V(-52, LOW, 76), V(-52, LOW, 70), V(2.98, 0, 0))
-- поручень по внешней стене и трубы под потолком
local function chain(name, pts, d, color)
	for i = 1, #pts - 1 do
		rod(name, pts[i], pts[i + 1], d, nil, color)
		if i > 1 then
			local j = part(name .. "Joint", V(d, d, d) * 1.25, CFrame.new(pts[i]), M.CorrodedMetal, color, false)
			j.Shape = Enum.PartType.Ball
		end
	end
end
local rail = { V(-72.6, TOP + 3, 75), V(-72.6, TOP + 3, 76), V(-72.6, A + 3, 88), V(-72.6, A + 3, 93.3), V(-67, A + 3, 93.3), V(-55, B + 3, 93.3), V(-49.4, B + 3, 93.3), V(-49.4, B + 3, 88), V(-49.4, LOW + 3, 76), V(-49.4, LOW + 3, 71) }
chain("Handrail", rail, 0.2, C(110, 92, 70))
for i = 1, #rail - 1 do
	local a, b = rail[i], rail[i + 1]
	for k = 0, math.floor((b - a).Magnitude / 5) do
		local at = a:Lerp(b, (k + 0.5) / (math.floor((b - a).Magnitude / 5) + 1))
		local side = if math.abs(b.X - a.X) > math.abs(b.Z - a.Z) then V(0, 0, 0.42) elseif a.X < -60 then V(-0.42, 0, 0) else V(0.42, 0, 0)
		rod("RailBracket", at, at + side - V(0, 0.15, 0), 0.12)
	end
end
for n, off in { 0.9, 1.45 } do
	local lift = CLEAR - off
	local pipe = { V(-67.4, 22 - off, 70.8), V(-67.4, 22 - off, 76), V(-67.4, A + lift, 87.7), V(-67, A + lift, 88.4), V(-55.4, B + lift, 88.4), V(-54.6, B + lift, 87.7), V(-54.6, LOW + lift, 76), V(-54.6, LOW + lift, 70.2) }
	chain("Pipe", pipe, if n == 1 then 0.42 else 0.24, if n == 1 then C(96, 88, 76) else C(120, 74, 52))
end
-- лампы: такие же, как в комнате
local bulb, shade = bunker:FindFirstChild("CeilingBulb"), nil
for _, k in bunker:GetChildren() do
	if k.Name == "ZoneSkin" and (k:GetPivot().Position - bulb.Position).Magnitude < 3 and k:FindFirstChild("Plastic") and k:FindFirstChild("Metal") then shade = k end
end
local function lamp(at, range, power)
	local b = bulb:Clone()
	b.Name = "StairBulb"
	local move = CFrame.new(at) * bulb.CFrame.Rotation
	if shade then
		local s = shade:Clone()
		s.Name = "StairShade"
		s:PivotTo(move * bulb.CFrame:ToObjectSpace(shade:GetPivot()))
		s.Parent = set
	end
	b.CFrame = move
	b.Parent = set
	local l = b:FindFirstChildOfClass("PointLight")
	l.Range, l.Brightness = range, power
end
local drop = bunker.Ceiling.Position.Y - 0.9 - bulb.Position.Y
lamp(V(-70, 22 - drop, 73), 16, 0.35)
lamp(V(-70, A + CLEAR - drop, 91), 24, 0.6)
lamp(V(-52, B + CLEAR - drop, 91), 24, 0.6)
lamp(V(-52, LOW + CLEAR - drop, 73), 18, 0.45)
-- распахнутая дверь портала: копия двери комнаты
for _, k in bunker:GetChildren() do
	if k.Name == "ZoneSkin" and (k:GetPivot().Position - bunker.BlastDoor.Position).Magnitude < 3 then
		local d = k:Clone()
		d.Name = "PortalDoor"
		local size = d:GetExtentsSize()
		d:PivotTo(CFrame.new(-66.2, TOP + 3.75, 65.9) * CFrame.Angles(0, math.rad(8), 0) * (bunker.BlastDoor.CFrame.Rotation:Inverse() * k:GetPivot().Rotation))
		local at, s = d:GetBoundingBox()
		d:PivotTo(d:GetPivot() + V(-66.9 - (at.X - s.X / 2) - s.X, TOP + 0.1 - (at.Y - s.Y / 2), 65.9 - at.Z))
		d.Parent = set
		table.insert(out, "дверь " .. tostring(size))
	end
end
-- антенна на козырьке
rod("Mast", V(-74.2, 24.4, 71), V(-74.2, 35, 71), 0.22)
for i, l in { 3.4, 2.6, 1.8 } do rod("MastArm", V(-74.2 - l / 2, 30 + i * 1.5, 71), V(-74.2 + l / 2, 30 + i * 1.5, 71), 0.1) end
rod("MastStay", V(-74.2, 31, 71), V(-68, 24.4, 70.6), 0.05)
rod("MastStay", V(-74.2, 31, 71), V(-74.6, 24, 81), 0.05)
set.Parent = bunker

-- ============================================================ 5. маркеры
local function mark(name, cf, size, yaw)
	local p = hooks[name]
	if p:IsA("BasePart") then
		p.CFrame = cf
		if size then p.Size = size end
	else
		p:PivotTo(cf)
	end
	if yaw then p:SetAttribute("FacingYaw", yaw) end
end
mark("PlayerSpawn_BunkerInside", CFrame.new(-51.4, LOW + 0.4, 65.6), nil, 0) -- перед окном: каморку ставит trader_den.luau
mark("PlayerSpawn_BunkerEntrance", CFrame.new(-70, 15.4, 58), nil, 0)
mark("Shelter_TraderBunker", CFrame.new(-51.4, -5, 59), V(21, 10, 27)) 
mark("SafeZone_DriftersCamp", CFrame.new(-11.25, 13.5, 3.25), V(177.5, 67, 201.5))
local stash = hooks.Loot_vil_stash_bunkerroof03
stash:SetAttribute("DisplayName", "Тайник у вентиляции бункера")
stash:PivotTo(CFrame.new(-60.4, ground(-60.4, 80) + 0.15, 80) * stash:GetPivot().Rotation)

-- ============================================================ 6. деревья и кусты
local lifted, moved = 0, 0
local function plants(root)
	for _, d in root:GetChildren() do
		if d:IsA("Folder") then
			plants(d)
		elseif d:IsA("PVInstance") and d.Name ~= "SouthernPerimeterFence" then
			local home = d:GetAttribute("BeforeHill") or d:GetPivot()
			local p = home.Position
			if p.X > X0 and p.X < -14 and p.Z > 56 and p.Z < 110 then
				local a, b = heights(p.X, p.Z)
				local x, z = p.X, p.Z
				if x > -78 and x < -62 and z > 56 and z < 83 then -- на портале и перед ним расти нечему
					x = if x < -70 then x - 9 else x + 9
					b = ground(x, z)
					moved += 1
				end
				if d:GetAttribute("BeforeHill") then d:PivotTo(home) end
				if math.abs(b - a) > 0.05 or x ~= p.X then
					d:SetAttribute("BeforeHill", home)
					d:PivotTo(home + V(x - p.X, b - a, 0))
					lifted += 1
				end
			end
		end
	end
end
plants(camp.Foliage)
for _, n in { "Undergrowth", "Roadside" } do
	local f = workspace.ZoneWorld:FindFirstChild(n)
	if f then plants(f) end
end
local green = workspace.ZoneWorld:FindFirstChild("Undergrowth")
local extra = camp.Foliage:FindFirstChild("HillGreen")
if extra then extra:Destroy() end
extra = Instance.new("Folder")
extra.Name = "HillGreen"
local kinds = {}
for _, d in green:GetDescendants() do
	if d:IsA("Model") and (d.Name:match("^Bush") or d.Name:match("^Tuft")) and #kinds < 12 then table.insert(kinds, d) end
end
local grown = 0
for _ = 1, 400 do
	if grown >= 34 or #kinds == 0 then break end
	local onHill = grown < 24
	local x = if onHill then rng:NextNumber(-94, -30) else rng:NextNumber(-62, -26)
	local z = if onHill then rng:NextNumber(70, 104) else rng:NextNumber(24, 44)
	local clear = not (x > -79 and x < -61 and z < 84) and (Vector2.new(x, z) - Vector2.new(-57, 80)).Magnitude > 5
	if clear and (not onHill or hill(x, z) > 1) then
		local src = kinds[rng:NextInteger(1, #kinds)]
		local p = src:GetPivot()
		local box0, size = src:GetBoundingBox()
		local low = box0.Position.Y - size.Y / 2
		local c = src:Clone()
		c:SetAttribute("BeforeHill", nil)
		c:PivotTo(CFrame.new(x, ground(x, z) + (p.Position.Y - low) - 0.35, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * p.Rotation)
		c.Parent = extra
		grown += 1
	end
end
extra.Parent = camp.Foliage
table.insert(out, ("поднято %d, отодвинуто %d, посажено %d; верх холма %.1f"):format(lifted, moved, grown, ground(-62, 86)))
return table.concat(out, "\n")
