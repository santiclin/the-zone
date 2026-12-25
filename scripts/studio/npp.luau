-- ART:npp
-- ЧАЭС: саркофаг с контрфорсами, вентиляционная труба, третий блок, машинный зал, АБК, градирня, подстанция и ЛЭП.
-- Портал, задание и аномалии стоят на прежних местах: пролом в саркофаге раскрыт на них. Запуск: Edit, world_kit.luau впереди. Можно повторять.
local R = WORLD.Regions.CentralZone
local A, H = fresh(R.Architecture, "Station"), R.GameplayHooks
local rng = Random.new(1986)
local Y = 28
local glow = R.Architecture:FindFirstChild("Central_SilentReactor") and R.Architecture.Central_SilentReactor:FindFirstChild("CoreBreachGlow")
for _, n in { "Central_SilentReactor", "RuinedCoolingTower" } do
	local m = R.Architecture:FindFirstChild(n)
	if m and not m:FindFirstChild("Solid") then
		if n == "Central_SilentReactor" and glow then glow.Parent = R.Architecture end
		m:Destroy()
	end
end

-- 1. Главный корпус
local PALE = { Concrete = C(126, 125, 118), Metal = C(112, 118, 116) }
place(A, "Sarc", CF(0, Y - 0.6, -1430), { far = true, tint = { Concrete = C(118, 117, 110), Metal = C(108, 106, 98), CorrodedMetal = C(104, 78, 62) } })
place(A, "Stack", CF(79, Y - 0.6, -1440), { far = true, tint = { Plaster = C(150, 58, 46), Metal = C(168, 166, 158) } })
place(A, "Unit3", CF(144, Y - 0.6, -1430), { far = true, tint = PALE })
for i = 0, 5 do place(A, "Turbohall", CF(-95 + i * 60, Y - 0.6, -1505), { far = true, tint = PALE }) end
place(A, "School", CF(172, Y - 0.6, -1290), { name = "AdminBlock", far = true })
place(A, "Cooling", CF(-180, Y - 0.6, -1470), { far = true, tint = { Concrete = C(140, 138, 130) } })
place(A, "NppSign", CF(-70, ground(-70, -1250) - 0.4, -1250), { tint = { Metal = C(158, 146, 110) }, far = true })
task.wait()

-- 2. Тёмный пролом: стены тоннеля и балки вокруг портала
do
	local m = Instance.new("Model")
	m.Name = "Breach"
	m.Parent = A
	part(m, CF(0, Y + 27.4, -1414), V3(28, 1, 40), M.CorrodedMetal, C(74, 56, 46))
	for _, s in { -1, 1 } do
		part(m, CF(s * 13.6, Y + 13.5, -1414), V3(0.8, 28, 44), M.Concrete, C(82, 80, 74))
		part(m, CF(s * 12.4, Y + 13, -1391), V3(2, 27, 2.4), M.CorrodedMetal, C(98, 66, 50))
		part(m, CF(s * 7, Y + 22, -1390.6) * CFrame.Angles(0, 0, s * 0.7), V3(1, 15, 1), M.CorrodedMetal, C(98, 66, 50))
	end
	part(m, CF(0, Y + 25.6, -1391), V3(27, 2.4, 2.4), M.CorrodedMetal, C(98, 66, 50))
	for i = 1, 22 do
		local x, z = rng:NextNumber(-13, 13), rng:NextNumber(-1404, -1386)
		if math.abs(x) > 5 then part(m, CF(x, Y + 0.4, z) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)), V3(rng:NextNumber(1, 3.4), rng:NextNumber(0.5, 1.4), rng:NextNumber(0.8, 2.4)), M.Concrete, C(104, 102, 96)) end
	end
end

-- 3. Площадка: плиты, рельсы к машзалу, трубопровод на эстакаде
local G = fresh(A, "Yard")
paint({ V3(18, 0, -1262), V3(18, 0, -1300), V3(6, 0, -1340) }, 18, M.Asphalt)
paint({ V3(18, 0, -1284), V3(110, 0, -1306), V3(215, 0, -1330), V3(215, 0, -1460) }, 13, M.Asphalt)
paint({ V3(18, 0, -1284), V3(-120, 0, -1296), V3(-180, 0, -1400) }, 13, M.Asphalt)
for i = 0, 8 do -- эстакада труб от АБК к градирне вдоль фасада
	local x = 60 - i * 28
	local z = -1312
	if math.abs(x) > 12 then
		for _, s in { -1, 1 } do part(G, CF(x, Y + 7, z + s * 2.4), V3(0.9, 14, 0.9), M.CorrodedMetal, C(98, 78, 64)) end
	end
	part(G, CF(x, Y + 14, z), V3(1, 0.9, 6.4), M.CorrodedMetal, C(98, 78, 64))
	if i < 8 then
		for j, s in { -1.7, 0, 1.7 } do
			if not (i == 5 and j == 3) then
				local p = part(G, CF(x - 14, Y + 15.2, z + s), V3(28, 1.5, 1.5), M.Metal, ({ C(120, 118, 108), C(110, 88, 70), C(134, 128, 104) })[j])
				p.Shape = Enum.PartType.Cylinder
			end
		end
	end
end
-- подстанция
for i = 0, 5 do
	local x, z = -205 + (i % 3) * 22, -1322 + (i // 3) * 22
	part(G, CF(x, Y + 0.3, z), V3(12, 1, 9), M.Concrete, C(120, 118, 110))
	local t = prop(G, "Transformer", CF(x, Y + 0.8, z), C(108, 116, 110))
	t.Size *= 1.35
	t.CFrame += V3(0, 1, 0)
end
for _, x in { -218, -150 } do
	for _, z in { -1334, -1288 } do part(G, CF(x, Y + 11, z), V3(1, 22, 1), M.CorrodedMetal, C(102, 88, 76)) end
	part(G, CF(x, Y + 21, -1311), V3(0.8, 0.8, 47), M.CorrodedMetal, C(102, 88, 76))
end
for i = 0, 4 do
	local w = part(G, CF(-184, Y + 21.2, -1330 + i * 9.5), V3(68, 0.14, 0.14), M.Metal, C(40, 40, 38), false)
	w.CastShadow = false
end
-- ЛЭП уходит на юго-запад, последняя опора упала
local towers = { V3(-196, 0, -1262), V3(-238, 0, -1090), V3(-268, 0, -925) }
for i, t in towers do towers[i] = V3(t.X, ground(t.X, t.Z) - 0.6, t.Z) end
for i, t in towers do
	local nextAt = towers[i + 1] or (t * 2 - towers[i - 1])
	local d = (nextAt - t) * V3(1, 0, 1)
	place(A, "Pylon", CFrame.lookAt(t, t + d), { far = true })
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
				local w = part(G, CFrame.lookAt((prev + p) / 2, p), V3(0.16, 0.16, (p - prev).Magnitude), M.Metal, C(34, 34, 34), false)
				w.CastShadow = false
				prev = p
			end
		end
	end
end
do
	local x, z = -318, -800
	place(A, "Pylon", CF(x, ground(x, z) + 7, z) * yaw(28) * CFrame.Angles(math.rad(86), 0, 0), { name = "FallenPylon" })
end
task.wait()

-- 4. Забор с проломами
local function fence(x0: number, z0: number, x1: number, z1: number, gaps: { { number } })
	local a, b = V3(x0, 0, z0), V3(x1, 0, z1)
	local n = math.round((b - a).Magnitude / 10)
	for i = 0, n - 1 do
		local p = a:Lerp(b, (i + 0.5) / n)
		local skip = rng:NextNumber() < 0.06
		for _, q in gaps do if i >= q[1] and i <= q[2] then skip = true end end
		if not skip then
			local y = ground(p.X, p.Z)
			place(G, "Fence", CFrame.lookAt(V3(p.X, y - 0.5, p.Z), V3(p.X, y - 0.5, p.Z) + (b - a):Cross(Vector3.yAxis)) * CFrame.Angles(0, 0, if rng:NextNumber() < 0.1 then 0.07 else 0))
		end
	end
end
fence(-228, -1259, 232, -1259, { { 23, 26 } }) -- ворота у дороги, x 2..42
fence(236, -1259, 236, -1555, { { 9, 11 } })
fence(-230, -1262, -230, -1420, { { 7, 8 } })
for _, s in { 0, 44 } do part(G, CF(s, Y + 5, -1259), V3(2.4, 11, 2.4), M.Concrete, C(126, 124, 114)) end
for _, q in { { 4, -1284, 25 }, { 32, -1278, -14 }, { 22, -1322, 5 } } do -- бетонные блоки на въезде
	part(G, CF(q[1], Y + 1.4, q[2]) * yaw(q[3]), V3(9, 3, 3), M.Concrete, C(122, 120, 110))
end

-- 5. Техника и мелочи
prop(G, "Helicopter", CF(-96, Y - 3, -1356) * yaw(40) * CFrame.Angles(0.06, 0, 0.16), C(98, 100, 84))
prop(G, "APC", CF(48, Y, -1300) * yaw(200), C(92, 98, 76))
prop(G, "Truck", CF(112, Y, -1336) * yaw(80), C(104, 104, 86))
prop(G, "Truck", CF(-120, Y, -1300) * yaw(-20), C(92, 98, 80))
for i, q in { { 142, -1262, 0 }, { 156, -1268, 10 }, { 180, -1266, 4 }, { 92, -1284, 80 } } do prop(G, "Car", CF(q[1], Y, q[2]) * yaw(q[3]), ({ C(120, 104, 84), C(92, 108, 112), C(132, 66, 52) })[i % 3 + 1]) end
place(G, "Bus", CF(96, Y, -1362) * yaw(64), { tint = { Metal = C(150, 138, 96) } })
for i = 1, 26 do
	local x, z = rng:NextNumber(-110, 220), rng:NextNumber(-1382, -1270)
	if math.abs(x - 18) > 22 and free(x, Y, z, 4) then furn(G, if i % 3 == 0 then "Pallets" else "Rubble", CF(x, Y - 0.1, z) * yaw(rng:NextNumber(0, 360)), { scale = rng:NextNumber(0.8, 1.8), solid = i % 3 == 0 }) end
end
for i = 0, 6 do place(G, "Lamp", CF(-100 + i * 48, Y, if i == 2 then -1330 else -1326) * yaw(if i % 2 == 0 then 0 else 180)) end

-- 6. Градирня внутри: вода, обломки, своя аномалия
do
	local c = CF(-180, Y, -1470)
	local p = part(A.Cooling, c * CF(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2), V3(0.4, 80, 80), M.Mud, C(70, 66, 52))
	p.Shape = Enum.PartType.Cylinder
	for i = 1, 26 do
		local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(10, 36)
		furn(A.Cooling, "Rubble", c * CF(math.cos(a) * r, 0.2, math.sin(a) * r) * yaw(i * 40), { scale = rng:NextNumber(0.8, 2), solid = false })
	end
	copy(H, "Anomaly_cen_vortex_01", "Anomaly_cen_vortex_02", c * CF(0, 2.4, 0), { AnomalyId = "cen_vortex_02" })
	copy(H, "ArtifactSpawn_cen_vortex_01", "ArtifactSpawn_cen_vortex_02", c * CF(4, 2.4, 3), { SpawnId = "art_cen_vortex_02" })
	copy(H, "Loot_cen_stash_core", "Loot_cen_stash_cooling", c * CF(-28, 0.2, -12), { ContainerId = "cen_stash_cooling", DisplayName = "Тайник в градирне" })
end
copy(H, "Loot_prip_lobby_01", "Loot_cen_abk_01", CF(140, Y, -1274), { ContainerId = "cen_abk_01", RegionId = "central_zone", Tier = 5, LootTable = "lab_classified", DisplayName = "Ящик у АБК" })
copy(H, "Loot_prip_lobby_01", "Loot_cen_heli_01", CF(-78, Y, -1342), { ContainerId = "cen_heli_01", RegionId = "central_zone", Tier = 5, LootTable = "military_armory", DisplayName = "Груз с вертолёта" })
mark(H, "Zone_NpcSpawn", "NpcSpawn_CentralGate", CF(60, Y + 2, -1290), V3(2, 1, 2), { SpawnId = "cen_choir_02", RegionId = "central_zone", Faction = "Choir", NpcArchetype = "military_patrol", Count = 3, RespawnSeconds = 420, PatrolRadius = 50, PatrolRouteId = "", DangerTier = 5 })
task.wait()

-- 7. Мёртвая зелень на склонах
local V = fresh(A, "Greenery")
local count = 0
for i = 1, 420 do
	local x, z = rng:NextNumber(-300, 292), rng:NextNumber(-1590, -1236)
	local y, mat, n = ground(x, z)
	local yard = x > -236 and x < 240 and z > -1560 and z < -1258
	if n.Y > 0.75 and mat ~= M.Asphalt and free(x, y, z, 5) then
		if yard then
			if i % 2 == 0 then plant(V, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.1), rng, C(110, 100, 62)) count += 1 end
		else
			plant(V, if i % 3 == 0 then "Dead" .. rng:NextInteger(1, 3) else "Pine" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.6, 1), rng, C(112, 78, 46))
			count += 1
		end
	end
	if i % 60 == 0 then task.wait() end
end
local v = WORLD.WorldMarkers.Region_CentralZone
v:SetAttribute("DisplayName", "ЧАЭС")
v.Size, v.CFrame = V3(480, 260, 330), CF(0, 100, -1400)
return "ЧАЭС: растений " .. count .. ", деталей " .. #A:GetDescendants()
