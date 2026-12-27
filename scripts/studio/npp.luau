-- ART:npp
-- ЧАЭС по снимкам владельца: саркофаг уступами, труба, машзал, третий блок, химводоочистка, баки, эстакады, пути, АБК, огонь на крышах.
-- Портал, задание, враги и аномалии у саркофага стоят на прежних местах. Запуск: Edit, впереди world_kit.luau и npp_kit.luau. Можно повторять.
-- Цвет земли на площадке свой: отдельные ячейки материалов рельефа (Terrain:SetMaterialSlot). Paint/sculpt по площадке после этого не запускать.
local R = WORLD.Regions.CentralZone
local A, H = fresh(R.Architecture, "Station"), R.GameplayHooks
local rng = Random.new(1986)
local Y = 28
local B = Y - 0.6 -- низ зданий утоплен в землю
local FAR = { far = true }

-- 1. Главный корпус: саркофаг у входа, машзал уходит на восток, третий блок за ним
station(A, "Sarc4", CF(0, B, -1430), FAR)
station(A, "Stack2", CF(-12, B + 114, -1463), { far = true, tint = { Metal = C(186, 184, 176), Plaster = C(158, 82, 68), CorrodedMetal = C(84, 72, 64) } })
for i, x in { 98, 158, 218 } do station(A, if i % 2 == 0 then "HallB" else "HallA", CF(x, B, -1477), FAR) end
for _, x in { 38, -22, -82 } do station(A, "HallBack", CF(x, B, -1477), FAR) end
station(A, "HallEnd", CF(248, B, -1477), FAR)
station(A, "Unit3b", CF(122, B, -1503), FAR)
station(A, "DarkBlock", CF(-196, B, -1500), { far = true, tint = { Plaster = C(150, 149, 142) } })
station(A, "Office", CF(182, B, -1290) * yaw(180), FAR)
station(A, "Works", CF(180, B, -1354), FAR)
station(A, "RoofCrane", CF(132, B + 112, -1503) * yaw(24), { far = true, scale = 0.8 })
station(A, "RoofCrane", CF(-94, B + 54, -1484) * yaw(160), { far = true })
station(A, "GuyMast", CF(86, B, -1366), FAR)
place(A, "NppSign", CF(-70, ground(-70, -1250) - 0.4, -1250), { tint = { Metal = C(150, 144, 124) }, far = true })
task.wait()

-- 2. Тёмный пролом: стены тоннеля и балки вокруг портала
do
	local m = Instance.new("Model")
	m.Name = "Breach"
	m.Parent = A
	part(m, CF(0, Y + 27.4, -1406), V3(28, 1, 30), M.CorrodedMetal, C(54, 44, 38))
	part(m, CF(0, Y + 13.5, -1420), V3(28, 28, 1), M.Concrete, C(30, 30, 29))
	for _, s in { -1, 1 } do
		part(m, CF(s * 13.6, Y + 13.5, -1406), V3(0.8, 28, 30), M.Concrete, C(58, 57, 53))
		part(m, CF(s * 7, Y + 22, -1391.6) * CFrame.Angles(0, 0, s * 0.7), V3(1, 15, 1), M.CorrodedMetal, C(84, 62, 50))
	end
	for i = 1, 22 do
		local x, z = rng:NextNumber(-13, 13), rng:NextNumber(-1404, -1386)
		if math.abs(x) > 5 then
			part(m, CF(x, Y + 0.4, z) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)), V3(rng:NextNumber(1, 3.4), rng:NextNumber(0.5, 1.4), rng:NextNumber(0.8, 2.4)), M.Concrete, C(104, 102, 96), false)
		end
	end
end

-- 3. Земля: пожухлая оливковая трава, бурый грунт, тёмный асфальт с бордюрами
local G = fresh(A, "Yard")
local ROADS: { { any } } = {
	{ 17, V3(18, 0, -1250), V3(18, 0, -1386) },
	{ 14, V3(-226, 0, -1284), V3(-110, 0, -1296), V3(18, 0, -1296), V3(130, 0, -1319), V3(228, 0, -1319) },
	{ 12, V3(-108, 0, -1296), V3(-106, 0, -1340), V3(-108, 0, -1470) },
	{ 12, V3(228, 0, -1319), V3(228, 0, -1396), V3(76, 0, -1396) },
	{ 12, V3(-226, 0, -1284), V3(-229, 0, -1340), V3(-229, 0, -1540) },
}
local function toRoad(x: number, z: number): (number, number)
	local best, at = 1e9, 0
	for i, r in ROADS do
		for j = 2, #r - 1 do
			local a, b = r[j] :: Vector3, r[j + 1] :: Vector3
			local d, w = b - a, V3(x, 0, z) - a
			local far = (w - d * math.clamp(w:Dot(d) / d:Dot(d), 0, 1)).Magnitude - r[1] / 2
			if far < best then best, at = far, i end
		end
	end
	return best, at
end
do
	local T = workspace.Terrain
	local slots: { [string]: number } = {}
	for name, q in {
		grass = { M.Grass, "ZoneGrass", C(98, 98, 72) },
		weeds = { M.LeafyGrass, "ZoneLeafyGrass", C(84, 80, 60) },
		soil = { M.Ground, "ZoneGround", C(94, 86, 72) },
		road = { M.Asphalt, "ZoneAsphalt", C(84, 84, 82) },
		slab = { M.Concrete, "ZoneConcrete", C(112, 111, 104) },
	} :: any do
		for i = 23, 63 do
			local mat, variant, tint = T:GetMaterialSlot(i)
			if mat == nil or (mat == q[1] and variant == q[2] and typeof(tint) == "Color3" and tint:ToHex() == q[3]:ToHex()) then
				if mat == nil then T:SetMaterialSlot(i, q[1], q[2], q[3]) end
				slots[name] = i
				break
			end
		end
	end
	for x0 = -304, 256, 80 do
		local r = Region3.new(V3(x0, 4, -1712), V3(math.min(x0 + 80, 296), 72, -1232))
		local v = T:ReadVoxelChannels(r, 4, { "SolidMaterialIndex", "SolidOccupancy" })
		local idx, occ = v.SolidMaterialIndex, v.SolidOccupancy
		for i = 1, #idx do
			for k = 1, #idx[1][1] do
				local x, z = x0 + i * 4 - 2, -1712 + k * 4 - 2
				local n, n2 = math.noise(x / 34, z / 34, 3), math.noise(x / 9, z / 9, 7)
				-- к краям района новый цвет переходит в общий пятнами
				local edge = math.min((x + 304) / 46, (296 - x) / 46, (z + 1712) / 90, (-1232 - z) / 14)
				local d = toRoad(x, z)
				local flat = x > -240 and x < 250 and z > -1580 and z < -1240
				local pick = if n + n2 * 0.4 > 0.28 then "soil" elseif n < -0.2 then "weeds" else "grass"
				if flat and d < 0.6 then
					pick = "road"
				elseif flat and x > -74 and x < 64 and z < -1372 and z > -1400 and d > 0.6 then
					pick = "slab"
				end
				if edge > 1 or math.noise(x / 13, z / 13, 21) + 0.5 < edge then
					for j = 1, #idx[1] do
						if occ[i][j][k] > 0 and idx[i][j][k] > 1 then idx[i][j][k] = slots[pick] end
					end
				end
			end
		end
		T:WriteVoxelChannels(r, 4, { SolidMaterialIndex = idx, SolidOccupancy = occ })
		task.wait()
	end
end
for i, r in ROADS do -- бордюры прерываются на перекрёстках
	for j = 2, #r - 1 do
		local a, b = r[j] :: Vector3, r[j + 1] :: Vector3
		local n = math.floor((b - a).Magnitude / 16)
		local side = (b - a).Unit:Cross(Vector3.yAxis)
		for q = 0, n - 1 do
			for _, s in { -1, 1 } do
				local p = a:Lerp(b, (q + 0.5) / n) + side * s * (r[1] / 2 + 1.4)
				local d = toRoad(p.X, p.Z)
				if d > 0.9 and p.Z > -1470 and p.Z < -1262 and rng:NextNumber() > 0.08 then
					station(G, "Curb", CFrame.lookAt(V3(p.X, Y - 0.35, p.Z), V3(p.X, Y - 0.35, p.Z) + side))
				end
			end
		end
	end
end
task.wait()

-- 4. Пути: ветка к химводоочистке и ветка вдоль саркофага к машзалу
local function track(points: { Vector3 })
	local carry = 0
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local len = (b - a).Magnitude
		local t = carry
		while t < len do
			local p = a:Lerp(b, t / len)
			station(G, "RailTrack", CFrame.lookAt(V3(p.X, Y + 0.2, p.Z), V3(p.X, Y + 0.2, p.Z) + (b - a):Cross(Vector3.yAxis)))
			t += 15.4
		end
		carry = t - len
	end
end
local function arc(cx: number, cz: number, r: number, a0: number, a1: number, n: number): { Vector3 }
	local out = {}
	for i = 0, n do
		local a = math.rad(a0 + (a1 - a0) * i / n)
		table.insert(out, V3(cx + math.cos(a) * r, 0, cz - math.sin(a) * r))
	end
	return out
end
do
	local west = { V3(-236, 0, -1352), V3(-186, 0, -1352) }
	for _, p in arc(-186, -1412, 60, 90, 0, 8) do table.insert(west, p) end
	table.insert(west, V3(-126, 0, -1536))
	track(west)
	local short = {}
	for _, p in arc(-236, -1392, 40, 78, 0, 6) do table.insert(short, p) end
	table.insert(short, V3(-196, 0, -1392))
	table.insert(short, V3(-196, 0, -1470))
	track(short)
	local cars = WORLD.Regions.RailwayStation.Architecture
	for _, q in { { "Boxcar_GreenRust", -126, -1436, 90, 0 }, { "Boxcar_EastDerail", -126, -1474, 90, 0 }, { "TankerWagon_Irradiated", -196, -1424, 90, 0 }, { "Boxcar_GreenRust", -208, -1344, 8, 0.1 } } do
		local c = cars[q[1]]:Clone()
		c:PivotTo(CF(q[2], Y + 1.75 + c:GetExtentsSize().Y / 2 - (if q[5] > 0 then 1.3 else 0), q[3]) * yaw(q[4]) * CFrame.Angles(q[5], 0, 0))
		c.Parent = G
	end
end

-- 5. Баки, эстакады, сараи, мачты
for _, z in { -1396, -1432 } do station(A, "Tank", CF(-161, B, z) * yaw(if z == -1396 then 0 else 200), FAR) end
for i = 0, 4 do station(A, "Silo2", CF(-214, B, -1398 - i * 14.5) * yaw(i * 30), FAR) end
for i = 0, 10 do
	if i < 5 or i > 7 then station(G, if i == 4 or i == 9 then "RackBroken" else "Rack", CF(-128 + i * 24, B, -1330), FAR) end
end
station(G, "RackDown", CF(-20, B, -1330)) -- у ворот эстакада обрывается вниз, чтобы не закрывать вид на саркофаг
station(G, "RackDown", CF(52, B, -1330) * yaw(180))
station(G, "RackDown", CF(124, B, -1330))
station(G, "RackBend", CF(-146, B, -1330) * yaw(-90))
station(G, "Rack", CF(-146, B, -1348) * yaw(90), FAR)
station(G, "RackDown", CF(-146, B, -1360) * yaw(90))
for i, q in { { 96, -1410, 0 }, { 112, -1409, 4 }, { 206, -1408, -3 } } do station(G, "Shed", CF(q[1], B, q[2]) * yaw(q[3]), FAR) end
for _, q in { { -40, -1366, 0 }, { -66.4, -1366, 0 }, { -86.8, -1366, 2 }, { 44, -1372, 0 }, { 72, -1372, -3 } } do station(G, "LowWall", CF(q[1], B, q[2]) * yaw(q[3])) end
-- прожекторные мачты: часть ещё горит
for i, q in { { -30, -1300, 20 }, { 62, -1352, -30 }, { -146, -1300, 60 }, { 142, -1388, 180 }, { -176, -1466, 0 } } do
	local at = CF(q[1], B, q[2]) * yaw(q[3])
	local m = station(G, "FloodPole", at, FAR)
	if i ~= 3 then
		local lens = part(m, at * CF(0, 41.6, 2.6), V3(7, 1, 0.2), M.SmoothPlastic, C(230, 238, 240), false)
		lens.Name, lens.Transparency = "Lens", 1
		local l = Instance.new("SpotLight")
		l.Face, l.Angle, l.Range, l.Brightness, l.Color, l.Shadows = Enum.NormalId.Back, 80, 60, 3, C(214, 230, 240), false
		l.Parent = lens
		local glare = Instance.new("ParticleEmitter")
		glare.Name, glare.Texture = "Glare", "rbxassetid://95185583421280"
		glare.Size, glare.Transparency, glare.Color = NumberSequence.new(9), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) }), ColorSequence.new(C(206, 226, 240))
		glare.Rate, glare.Lifetime, glare.Speed, glare.LightEmission, glare.LightInfluence, glare.ZOffset = 2, NumberRange.new(1.4, 1.8), NumberRange.new(0), 1, 0, 2
		glare.Parent = lens
	end
end
task.wait()

-- 6. Огонь на крышах: пламя, дым и отсвет
local F = Instance.new("Model")
F.Name, F.ModelStreamingMode, F.Parent = "RoofFires", Enum.ModelStreamingMode.Persistent, A
local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
local function fire(x: number, y: number, z: number, size: number)
	local p = part(F, CF(x, y, z), V3(size, 1, size * 0.6), M.CorrodedMetal, C(30, 24, 20), false)
	p.Name, p.Transparency, p.CastShadow = "RoofFire", 1, false
	local e = Instance.new("ParticleEmitter")
	e.Name, e.Texture = "Flame", "rbxassetid://108791908556756"
	e.FlipbookLayout, e.FlipbookMode = Enum.ParticleFlipbookLayout.Grid8x8, Enum.ParticleFlipbookMode.OneShot
	e.Color = ColorSequence.new(C(255, 196, 104), C(222, 78, 22))
	e.Size = NS({ NK(0, size * 0.55), NK(0.35, size * 0.9), NK(1, size * 0.35) })
	e.Transparency = NS({ NK(0, 1), NK(0.12, 0.15), NK(0.65, 0.35), NK(1, 1) })
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(0.9, 1.6), 16, NumberRange.new(size * 0.35, size * 0.6)
	e.SpreadAngle, e.LightEmission, e.LightInfluence = Vector2.new(12, 12), 0.8, 0
	e.Parent = p
	local s = Instance.new("ParticleEmitter")
	s.Name, s.Texture = "SmokeRise", "rbxassetid://92007036909249"
	s.Color = ColorSequence.new(C(26, 25, 25), C(46, 46, 47))
	s.Size = NS({ NK(0, size * 0.6), NK(1, size * 3.4) })
	s.Transparency = NS({ NK(0, 1), NK(0.15, 0.62), NK(0.6, 0.8), NK(1, 1) })
	s.Lifetime, s.Rate, s.Speed = NumberRange.new(7, 11), 5, NumberRange.new(6, 9)
	s.Acceleration, s.SpreadAngle = V3(1.6, 0.3, 0.5), Vector2.new(10, 10)
	s.Rotation, s.RotSpeed, s.LightInfluence, s.ZOffset = NumberRange.new(0, 360), NumberRange.new(-10, 10), 0, -2
	s.Parent = p
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = C(255, 140, 60), 60, 3, false
	l.Parent = p
end
fire(-21, B + 115, -1449, 17)
fire(2, B + 115, -1452, 12)
fire(30, B + 107, -1450, 13)
fire(-206, B + 107, -1482, 16)
fire(-188, B + 107, -1496, 12)
fire(102, B + 93, -1478, 14)
fire(196, B + 71, -1450, 15)
fire(-60, B + 61, -1420, 6)

-- 7. Подстанция: над трансформаторами ходят разряды до самых туч
for i = 0, 5 do
	local x, z = -206 + (i % 3) * 22, -1322 + (i // 3) * 16
	part(G, CF(x, Y + 0.3, z), V3(12, 1, 9), M.Concrete, C(104, 103, 96))
	local t = prop(G, "Transformer", CF(x, Y + 0.8, z), C(92, 98, 94))
	t.Size *= 1.35
	t.CFrame += V3(0, 1, 0)
end
for _, x in { -219, -151 } do
	for _, z in { -1331, -1297 } do part(G, CF(x, Y + 11, z), V3(1, 22, 1), M.CorrodedMetal, C(86, 74, 66)) end
	part(G, CF(x, Y + 21, -1314), V3(0.8, 0.8, 36), M.CorrodedMetal, C(86, 74, 66))
end
for i = 0, 4 do part(G, CF(-185, Y + 21.2, -1329 + i * 7.5), V3(68, 0.14, 0.14), M.Metal, C(40, 40, 38), false).CastShadow = false end
do
	local p = part(F, CF(-184, Y + 40, -1314), V3(26, 1, 14), M.SmoothPlastic, C(120, 170, 220), false)
	p.Name, p.Transparency, p.CastShadow = "Discharge", 1, false
	local e = Instance.new("ParticleEmitter")
	e.Name, e.Texture = "Arc", "rbxassetid://95185583421280"
	e.Orientation, e.Squash = Enum.ParticleOrientation.FacingCameraWorldUp, NS(3)
	e.Size, e.Color = NS({ NK(0, 3), NK(1, 5) }), ColorSequence.new(C(120, 176, 240))
	e.Transparency = NS({ NK(0, 0.55), NK(0.4, 0.75), NK(1, 1) })
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(0.5, 1.4), 9, NumberRange.new(30, 90)
	e.SpreadAngle, e.LightEmission, e.LightInfluence = Vector2.new(4, 4), 1, 0
	e.Parent = p
	local g = Instance.new("ParticleEmitter")
	g.Name, g.Texture = "Haze", "rbxassetid://95185583421280"
	g.Size, g.Color, g.Transparency = NS(34), ColorSequence.new(C(70, 112, 170)), NS({ NK(0, 1), NK(0.5, 0.86), NK(1, 1) })
	g.Lifetime, g.Rate, g.Speed, g.LightEmission, g.LightInfluence = NumberRange.new(2, 3), 2, NumberRange.new(16, 30), 1, 0
	g.Parent = p
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = C(110, 170, 240), 60, 2, false
	l.Parent = p
end

-- 8. ЛЭП уходит на юго-запад, последняя опора упала
local towers = { V3(-196, 0, -1262), V3(-238, 0, -1090), V3(-268, 0, -925) }
for i, t in towers do towers[i] = V3(t.X, ground(t.X, t.Z) - 0.6, t.Z) end
for i, t in towers do
	local nextAt = towers[i + 1] or (t * 2 - towers[i - 1])
	place(A, "Pylon", CFrame.lookAt(t, t + (nextAt - t) * V3(1, 0, 1)), FAR)
end
for i = 1, #towers - 1 do
	local a, b = towers[i], towers[i + 1]
	local side = ((b - a) * V3(1, 0, 1)).Unit:Cross(Vector3.yAxis)
	for _, q in { { 20, 58.4 }, { 26, 69.4 }, { 17, 80.4 } } do
		for _, s in { -1, 1 } do
			local prev = a + side * s * q[1] + V3(0, q[2], 0)
			for k = 1, 8 do
				local u = k / 8
				local p = a:Lerp(b, u) + side * s * q[1] + V3(0, q[2] - 15 * 4 * u * (1 - u), 0)
				part(G, CFrame.lookAt((prev + p) / 2, p), V3(0.16, 0.16, (p - prev).Magnitude), M.Metal, C(34, 34, 34), false).CastShadow = false
				prev = p
			end
		end
	end
end
place(A, "Pylon", CF(-318, ground(-318, -800) + 7, -800) * yaw(28) * CFrame.Angles(math.rad(86), 0, 0), { name = "FallenPylon" })
task.wait()

-- 9. Забор с проломами
local function fence(x0: number, z0: number, x1: number, z1: number, gaps: { { number } })
	local a, b = V3(x0, 0, z0), V3(x1, 0, z1)
	local n = math.round((b - a).Magnitude / 10)
	for i = 0, n - 1 do
		local p = a:Lerp(b, (i + 0.5) / n)
		local skip = rng:NextNumber() < 0.06
		for _, q in gaps do if i >= q[1] and i <= q[2] then skip = true end end
		if not skip then
			local y = ground(p.X, p.Z)
			place(G, "Fence", CFrame.lookAt(V3(p.X, y - 0.5, p.Z), V3(p.X, y - 0.5, p.Z) + (b - a):Cross(Vector3.yAxis)) * CFrame.Angles(0, 0, if rng:NextNumber() < 0.1 then 0.07 else 0), { tint = { Concrete = C(112, 111, 104) } })
		end
	end
end
fence(-236, -1259, 232, -1259, { { 24, 27 } }) -- ворота у дороги, x 4..44
fence(238, -1259, 238, -1420, { { 9, 11 } })
fence(-238, -1262, -238, -1540, { { 8, 9 }, { 19, 20 } })
for _, s in { 2, 46 } do part(G, CF(s, Y + 5, -1259), V3(2.4, 11, 2.4), M.Concrete, C(112, 110, 102)) end
for _, q in { { 6, -1284, 25 }, { 32, -1278, -14 }, { 33, -1310, 5 } } do
	part(G, CF(q[1], Y + 1.4, q[2]) * yaw(q[3]), V3(9, 3, 3), M.Concrete, C(108, 106, 98))
end

-- 10. Техника и мелочи
prop(G, "Helicopter", CF(-97, Y - 3, -1351) * yaw(84) * CFrame.Angles(0.06, 0, 0.16), C(84, 88, 74))
prop(G, "Helicopter", CF(-95, B + 28.6, -1414) * yaw(96) * CFrame.Angles(0, 0, -0.1), C(78, 82, 70), false).Name = "RoofHelicopter"
prop(G, "APC", CF(52, Y, -1306) * yaw(200), C(80, 86, 68))
prop(G, "Truck", CF(118, Y, -1346) * yaw(80), C(90, 90, 76))
prop(G, "Truck", CF(-122, Y, -1272) * yaw(-20), C(80, 86, 70))
for i, q in { { 142, -1268, 0 }, { 132, -1282, 10 }, { 100, -1290, 80 } } do prop(G, "Car", CF(q[1], Y, q[2]) * yaw(q[3]), ({ C(104, 92, 76), C(80, 94, 98), C(112, 60, 50) })[i % 3 + 1]) end
place(G, "Bus", CF(126, Y, -1298) * yaw(74), { tint = { Metal = C(132, 122, 88) } })
for i = 1, 40 do
	local x, z = rng:NextNumber(-220, 226), rng:NextNumber(-1384, -1270)
	if math.abs(x - 18) > 22 and toRoad(x, z) > 3 and free(x, Y, z, 4) then
		furn(G, if i % 3 == 0 then "Pallets" elseif i % 7 == 0 then "Spool" else "Rubble", CF(x, Y - 0.1, z) * yaw(rng:NextNumber(0, 360)), { scale = rng:NextNumber(0.8, 1.8), solid = i % 3 == 0 })
	end
end
for i = 0, 7 do
	local x = -200 + i * 56
	if math.abs(x - 18) > 12 then place(G, "Lamp", CF(x, Y, if x < 18 then -1306 else -1310) * yaw(180)) end
end

-- 11. Метки: воронка и тайник ушли с градирни к бакам; номера прежние
copy(H, "Anomaly_cen_vortex_01", "Anomaly_cen_vortex_02", CF(-222, Y + 2.2, -1374), { AnomalyId = "cen_vortex_02" })
copy(H, "ArtifactSpawn_cen_vortex_01", "ArtifactSpawn_cen_vortex_02", CF(-216.5, Y + 2.2, -1368.5), { SpawnId = "art_cen_vortex_02" })
H.ArtifactSpawn_cen_vortex_01:PivotTo(CF(5.5, Y + 2.2, -1326.5)) -- рука достаёт на 8: взять можно, не входя в воронку
copy(H, "Loot_cen_stash_core", "Loot_cen_stash_cooling", CF(-164, B + 22.6, -1400) * yaw(30), { ContainerId = "cen_stash_cooling", DisplayName = "Тайник на баке" })
copy(H, "Loot_prip_lobby_01", "Loot_cen_abk_01", CF(146, Y, -1284), { ContainerId = "cen_abk_01", RegionId = "central_zone", Tier = 5, LootTable = "lab_classified", DisplayName = "Ящик у АБК" })
copy(H, "Loot_prip_lobby_01", "Loot_cen_heli_01", CF(-86, Y, -1340), { ContainerId = "cen_heli_01", RegionId = "central_zone", Tier = 5, LootTable = "military_armory", DisplayName = "Груз с вертолёта" })
do -- по сварной лестнице бака можно подняться
	local climb = Instance.new("TrussPart")
	climb.Name, climb.Anchored, climb.Transparency, climb.CastShadow = "LadderClimb", true, 1, false
	climb.Size = V3(2, 24, 2)
	climb.CFrame = CF(-161, B + 12, -1396 + 16.4)
	climb.Parent = G
end
task.wait()

-- 12. Мёртвая зелень
local V = fresh(A, "Greenery")
local count = 0
for i = 1, 560 do
	local x, z = rng:NextNumber(-300, 292), rng:NextNumber(-1640, -1236)
	local y, _, n = ground(x, z)
	local yard = x > -236 and x < 248 and z > -1560 and z < -1258
	if n.Y > 0.75 and toRoad(x, z) > 2 and free(x, y, z, if yard then 2 else 5) then
		if yard then
			plant(V, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.2), rng, C(104, 100, 72))
		else
			plant(V, if i % 2 == 0 then "Dead" .. rng:NextInteger(1, 3) else "Pine" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.6, 1), rng, C(86, 82, 62))
		end
		count += 1
	end
	if i % 60 == 0 then task.wait() end
end
-- в доте у вертолёта (укрытие от выброса) было темно даже днём
do
	local F = fresh(A, "ShelterLamp")
	local function part(size: Vector3, at: Vector3, color: Color3, mat: Enum.Material)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Size, p.CFrame, p.Color, p.Material = size, CF(at), color, mat
		p.Parent = F
		return p
	end
	local at, iron = V3(-57, Y + 9.9, -1340), C(74, 70, 64)
	part(V3(0.9, 0.16, 0.9), at + V3(0, 1.42, 0), iron, Enum.Material.CorrodedMetal)
	part(V3(0.12, 1.1, 0.12), at + V3(0, 0.85, 0), iron, Enum.Material.CorrodedMetal)
	part(V3(0.8, 0.14, 0.8), at + V3(0, 0.33, 0), iron, Enum.Material.CorrodedMetal)
	for _, s in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		part(V3(0.06, 0.62, 0.06), at + V3(s[1] * 0.24, 0, s[2] * 0.24), iron, Enum.Material.CorrodedMetal).CastShadow = false
	end
	local glass = part(V3(0.34, 0.5, 0.34), at, C(255, 196, 120), Enum.Material.Neon)
	glass.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = C(255, 184, 110), 24, 1.6, true
	l.Parent = glass
end
-- фонит сам пролом, а не весь двор: иначе любой бой у ворот кончается смертельной дозой
do
	local rad = H.RadZone_CentralCore
	rad.Size, rad.CFrame = V3(90, 50, 50), CF(0, 48, -1374)
	rad:SetAttribute("FalloffRadius", 40)
	rad:SetAttribute("RadPerSec", 40)
	-- охрана не успевает вернуться, пока игрок внутри реактора: иначе она ждёт его у самого выхода
	for _, name in { "MutantSpawn_CentralShade", "NpcSpawn_CentralChoir", "NpcSpawn_CentralGate", "NpcSpawn_CentralExo" } do
		H[name]:SetAttribute("RespawnSeconds", 900)
	end
	-- оклик слышно на 80: посты разведены, чтобы у ворот не собиралась вся охрана разом
	H.NpcSpawn_CentralGate:SetAttribute("Count", 2)
	H.NpcSpawn_CentralGate:SetAttribute("PatrolRadius", 28)
	H.NpcSpawn_CentralChoir:PivotTo(CF(-52, Y + 2, -1312))
	H.NpcSpawn_CentralChoir:SetAttribute("PatrolRadius", 30)
	H.NpcSpawn_CentralExo:SetAttribute("PatrolRadius", 12)
	-- пси-поле не достаёт до самого пролома: выйти из реактора и обойти его можно вдоль стены
	H.Anomaly_cen_psi_01:PivotTo(CF(0, Y + 2.2, -1366))
	H.ArtifactSpawn_cen_psi_01:PivotTo(CF(4, Y + 2.2, -1363))
end
local v = WORLD.WorldMarkers.Region_CentralZone
v:SetAttribute("DisplayName", "ЧАЭС")
v.Size, v.CFrame = V3(480, 260, 330), CF(0, 100, -1400)
return "ЧАЭС: растений " .. count .. ", деталей " .. #A:GetDescendants()
