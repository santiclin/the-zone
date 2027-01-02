-- ART:under_well_deep
-- Колодец «Янтаря», ярусы Б и В (подземелья больше в 3 раза, решение владельца 02.01.2027). Верхний ярус ставит lake.luau.
-- Б (-114): узел, водоводы с проломленной трубой, фильтровальная с отстойниками, химлаборатория, хлораторная, дежурная, шлюз.
-- В (-154): стоянка группы Круглова, галерея замеров, зал «Колокол», камера, где сидит Призрак, трап в мастерскую.
-- Запуск: Edit, world_kit + lab_kit + этот скрипт, после lake.luau, hatches.luau и yantar_camp.luau. Можно повторять.
local ID, QUEST = "yantar_well", "main_lake"
local OX, OZ = -664, 184
local K = deepKit("YantarWell", ID, OX, OZ)
local g, G, P, D, R, lamp, sign, pipe, block = K.g, K.G, K.P, K.D, K.R, K.lamp, K.sign, K.pipe, K.block
local A = WORLD.Regions.YantarWell.Architecture
local YA, YB, YC = -74.2, -114.2, -154.2
local rng = Random.new(1211)
local RUST, IRON, SILT, GREY = C(112, 84, 64), C(74, 78, 74), C(46, 50, 36), C(128, 130, 120)
local STEEL = { Metal = C(104, 116, 108) }
local function down(folder: string, x: number, y: number, z: number, turn: number) body(g, "NPCModels", folder, P(x, y + 0.9, z) * CFrame.Angles(-math.pi / 2, 0, turn)) end
local function V(x: number, y: number, z: number): Vector3 return P(x, y, z).Position end

-- ============================================================ Ярус А: насосный зал получает дверь вниз
do
	local old = A:FindFirstChild("PumpHall")
	if old then old:Destroy() end
	local S = { D(28, 44, "z", "gate"), D(56, 22, "x", "steel"), D(0, 36, "x", "steel") }
	room(g, YA, S, OX, OZ, OX + 56, OZ + 44, 16, "tile", { name = "PumpHallTop" })
	doorway(g, S[3], YA)
	sign("ВОДОВОДЫ. ЯРУС Б", 0.9, YA + 9.6, 36, 90, 5); lamp("cage", 0.9, YA + 8, 29, ORANGE, 1.5, 22, 90)
end
K.well(-24, 28, YA, 16, { D(0, 36, "x", "steel", { up = 40 }), D(-24, 36, "x", "steel") }, true, "StairAB")
task.wait()

-- труба, по которой можно пройти: кольцо из плит вдоль X
local function bigPipe(x0: number, x1: number, y: number, z: number, r: number, color: Color3, skip: { [number]: boolean }?)
	local n = 12
	for k = 0, n - 1 do
		local t = k * 2 * math.pi / n - math.pi / 2
		for x = x0, x1 - 0.1, 6 do
			local w = math.min(6, x1 - x)
			if not (skip and skip[k] and x > x0 + 6 and x < x1 - 12) then
				part(g, P(x + w / 2, y + math.sin(t) * r, z + math.cos(t) * r) * CFrame.Angles(math.pi / 2 - t, 0, 0), V3(w - 0.06, 0.4, 2 * r * math.tan(math.pi / n) + 0.24), M.CorrodedMetal, color, true)
			end
		end
		for _, x in { x0, x1 } do part(g, P(x, y + math.sin(t) * (r + 0.3), z + math.cos(t) * (r + 0.3)) * CFrame.Angles(math.pi / 2 - t, 0, 0), V3(0.9, 0.9, 2 * (r + 0.3) * math.tan(math.pi / n) + 0.3), M.CorrodedMetal, C(88, 70, 58), false) end
	end
end

-- ============================================================ Ярус Б
local B = {
	D(-24, 36, "x", "steel", { flip = true }), D(-36, 48, "z", "frame"), D(-24, 80, "x", "gate"), D(12, 56, "z", "steel", { flip = true }),
	D(32, 66, "x", "steel"), D(32, 86, "x", "steel"), D(-12, 96, "z", "gate"),
}
for _, d in B do doorway(g, d, YB) end
do
	local Y = YB
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	local lo = R(Y, B, -48, 24, -24, 48, 11, "concrete", "Junction")
	put(g, "Fusebox", at(-47.1, 32, 90, 1.8)); put(g, "PipeRun", at(-36, 24.9, 0, 5.6)); prop(g, "Barrel", at(-45.4, 26.6), C(98, 92, 74)); prop(g, "WoodCrate", at(-45, 45, 12)); furn(g, "Locker", at(-46.6, 38, 90)); down("Drifter_Gasmask", -40, Y, 30, 0.7)
	sign("ЯРУС Б · ВОДОПОДГОТОВКА", -36, Y + 9.9, 46.9, 180, 7, 1); lamp("bulb", -36, Y + 11, 36, ORANGE, 1.7, 28, 2.6); litter(g, lo, rng, { puddle = 5, rubble = 2, paper = 2, liquid = SILT })

	-- водоводы: две целые трубы и одна проломленная, внутрь которой можно зайти
	local wa = R(Y, B, -68, 48, -24, 88, 18, "concrete", "Conduits", { noPipe = true })
	for i, z in { 55.5, 65.5 } do
		if i == 1 then
			pipe(-67.4, Y + 11.4, z, -24.6, Y + 11.4, z, 6.4, C(104, 92, 74), true)
			for x = -64, -28, 9 do block(x, Y + 7.4, z, 0.9, 1, 7.4, M.CorrodedMetal, RUST, nil, false); pipe(x, Y + 15, z, x, Y + 18, z, 0.5, RUST); for _, s in { -0.4, 0.4 } do pipe(x + s, Y + 11.4, z, x + s + 0.3, Y + 11.4, z, 7.2, C(84, 70, 58)) end end
		else
			pipe(-67.4, Y + 4.4, z, -34, Y + 4.4, z, 6.8, C(96, 104, 92), true); pipe(-34.4, Y + 4.4, z, -33.6, Y + 4.4, z, 8, C(84, 70, 58), true)
			for x = -64, -38, 8.5 do block(x, Y, z, 2, 2.4, 7.4, M.Concrete, C(104, 104, 96)); pipe(x + 4, Y + 4.4, z, x + 4.8, Y + 4.4, z, 7.7, C(84, 70, 58)) end
			for k = 0, 5 do local t = k * math.pi / 3; pipe(-33.5, Y + 4.4, z, -33.2, Y + 4.4 + math.sin(t) * 1.9, z + math.cos(t) * 1.9, 0.26, C(150, 48, 36)) end
		end
	end
	bigPipe(-67.2, -39, Y + 5.3, 79.6, 5.1, C(110, 92, 72), { [7] = true, [8] = true })
	for x = -64, -44, 6.6 do for _, s in { -1, 1 } do block(x, Y, 79.6 + s * 4.4, 1.6, 2, 1.6, M.Concrete, C(104, 104, 96)) end end
	K.water(-66.8, 77.4, -39.2, 81.8, Y + 0.46, 0.3, SILT); furn(g, "Mattress", at(-62, 80.6, 84, 0.5), { solid = false }); furn(g, "Lantern", at(-58.6, 78.6, 0, 0.5), { solid = false }); furn(g, "Can", at(-59, 81, 0, 0.5), { solid = false })
	prop(g, "Transformer", at(-28, 52, -90)); furn(g, "Spool", at(-28.6, 70, 30)); prop(g, "Barrel", at(-34, 84, 20), C(112, 104, 60)); prop(g, "Barrel", at(-31.6, 85.2), C(98, 92, 74)); furn(g, "Sandbags", at(-32, 74.4, 15))
	sign("К ФИЛЬТРАМ", -24.9, Y + 10.6, 80, -90, 4); sign("НЕ ВХОДИТЬ ПРИ ПОДАЧЕ", -46, Y + 12.6, 87.1, 180, 7, 1, true); lamp("bulb", -30, Y + 18, 60, ORANGE, 1.8, 32, 6); lamp("bulb", -50, Y + 18, 72.6, TEAL, 1.6, 34, 6); lamp("cage", -67.1, Y + 8, 72.6, RED, 1.3, 20, 90); lamp("cage", -30, Y + 9, 87.1, ORANGE, 1.3, 20, 180); litter(g, wa, rng, { puddle = 9, rubble = 5, liquid = SILT })
	task.wait()

	-- фильтровальная: три отстойника, мостки, штурвал сброса
	local fi = R(Y, B, -24, 56, 32, 96, 16, "tile", "Filters", { noPipe = true })
	for i, x0 in { -17, -3, 11 } do
		local x1, z0, z1 = x0 + 11, 62, 84
		for _, q in { { (x0 + x1) / 2, z0 + 0.4, 11, 0.8 }, { (x0 + x1) / 2, z1 - 0.4, 11, 0.8 }, { x0 + 0.4, 73, 0.8, 20.4 }, { x1 - 0.4, 73, 0.8, 20.4 } } do block(q[1], Y, q[2], q[3], 4.2, q[4], M.Concrete, C(134, 134, 124)); block(q[1], Y + 4.2, q[2], q[3] + (if q[3] > 1 then 0 else 0.3), 0.3, q[4] + (if q[4] > 1 then 0 else 0.3), M.CeramicTiles, C(108, 128, 118), nil, false) end
		if i == 2 then
			K.slab(x0 + 0.8, z0 + 0.8, x1 - 0.8, z1 - 0.8, Y + 0.5, 0.5, C(92, 84, 60), M.Sand); down("Researcher_Scientist", 2, Y + 0.5, 72, 0.8); furn(g, "Rubble", at(4.6, 66, 40, 0.4), { solid = false, scale = 0.6 }); furn(g, "Rubble", at(0.4, 79, 110, 0.4), { solid = false, scale = 0.5 })
		else
			K.water(x0 + 0.8, z0 + 0.8, x1 - 0.8, z1 - 0.8, Y + 3.5, 0.14, if i == 1 then C(54, 66, 34) else C(40, 48, 40))
			for _ = 1, 7 do local px, pz = x0 + rng:NextNumber(2.4, 8.6), z0 + rng:NextNumber(3, 19); pipe(px, Y + 3.44, pz, px, Y + 3.54, pz, rng:NextNumber(1, 2.6), C(88, 98, 52), false, M.Grass) end
		end
		pipe(x0 + 5.5, Y + 16, 66, x0 + 5.5, Y + 6, 66, 1.5, C(104, 112, 104)); pipe(x0 + 5.5, Y + 6.4, 66, x0 + 5.5, Y + 5.6, 66, 2.4, RUST); sign("ОТСТОЙНИК " .. tostring(i), x0 + 5.5, Y + 2.4, 61.5, 180, 4, 0.9)
	end
	pipe(-22, Y + 13.4, 66, 30, Y + 13.4, 66, 1.8, C(104, 112, 104)); for _, x in { -20, 2, 27 } do pipe(x, Y + 13.4, 66, x, Y + 16, 66, 0.3, IRON) end
	K.slab(-17, 84, 22, 88, Y + 4.8, 0.4, C(100, 100, 94), M.DiamondPlate); for _, x in { -16.6, -3, 8, 21.6 } do pipe(x, Y, 87.6, x, Y + 4.4, 87.6, 0.6, RUST, true) end
	K.stairs(V(30, Y, 86), V(22, Y + 4.8, 86), 3.6, M.DiamondPlate, C(100, 100, 94)); K.rail(V(-17, Y + 4.8, 87.8), V(21.8, Y + 4.8, 87.8)); K.rail(V(-16.8, Y + 4.8, 84.2), V(-16.8, Y + 4.8, 87.8), 2)
	-- штурвал сброса
	pipe(-14.6, Y, 84.6, -14.6, Y + 8, 84.6, 0.9, C(104, 112, 104)); for k = 0, 11 do local t = k * math.pi / 6; part(g, at(-14.6 + math.cos(t) * 1.3, 85.4, 0, 8 + math.sin(t) * 1.3) * CFrame.Angles(0, 0, t), V3(0.24, 0.74, 0.24), M.Metal, C(170, 52, 38), false) end
	for k = 0, 2 do part(g, at(-14.6, 85.4, 0, 8) * CFrame.Angles(0, 0, k * math.pi / 3), V3(2.6, 0.2, 0.2), M.Metal, C(170, 52, 38), false) end; pipe(-14.6, Y + 8, 84.6, -14.6, Y + 8, 85.6, 0.5, IRON); sign("СБРОС", -14.6, Y + 10.2, 84.9, 0, 2.4, 0.9, true)
	prop(g, "Barrel", at(28.6, 59), C(96, 74, 58)); prop(g, "WoodCrateIron", at(29.8, 76, 3)); den(g, "Bench", at(27, 93.6)); down("Drifter_Gasmask", 6, Y, 92, 2.2); furn(g, "Sandbags", at(-3, 91.6, 85))
	sign("ФИЛЬТРОВАЛЬНАЯ", 4, Y + 12, 95.1, 180, 7, 1.2); sign("ШЛЮЗ", -12, Y + 10.6, 95.1, 180, 2.6); sign("ХЛОР", 31.1, Y + 9.6, 66, -90, 2.4, 0.9, true); sign("ДЕЖУРНЫЙ", 31.1, Y + 9.6, 86, -90, 3.4)
	lamp("tube", -12, Y + 16, 78, COLD, 1.5, 34, 90); lamp("tube", 18, Y + 16, 78, TEAL, 1.4, 34, 90); lamp("bulb", -14.6, Y + 16, 90, WARM, 1.8, 24, 4); lamp("cage", -23.1, Y + 8, 64, ORANGE, 1.2, 20, 90); litter(g, fi, rng, { puddle = 7, rubble = 3, shard = 24, paper = 3, liquid = SILT })
	task.wait()

	-- химлаборатория
	local la = R(Y, B, 0, 32, 24, 56, 11, "lab", "WaterLab")
	for i = 0, 1 do put(g, "LabBench", at(6 + i * 9, 34.6)); put(g, if i == 0 then "Glassware" else "Microscope", at(6 + i * 9, 35, 0, 3.1)) end; put(g, "FumeHood", at(21.4, 48, -90)); put(g, "Shelving", at(3, 53.8, 180), { tint = STEEL }); put(g, "MedCabinet", at(1.8, 44, 90)); put(g, "Blackboard", at(23, 40, -90, 4)); put(g, "Chair", at(7, 38.6, 170))
	for i = 0, 7 do pipe(1.4 + i * 0.5, Y + 3.1, 35.8, 1.4 + i * 0.5, Y + 3.9, 35.8, 0.34, ({ C(96, 120, 64), C(120, 104, 52), C(70, 96, 100) })[i % 3 + 1], false, M.Glass) end
	sign("ПРОБЫ БРАТЬ КАЖДЫЙ ЧАС", 12, Y + 9.3, 55.1, 180, 6); down("Researcher_Scientist", 14, Y, 46, 1.9); lamp("tube", 12, Y + 11, 42, COLD, 1.5, 28, 0); litter(g, la, rng, { paper = 5, shard = 14, puddle = 2 })

	-- хлораторная
	local hl = R(Y, B, 32, 56, 52, 76, 11, "orange", "Chlorine")
	for i = 0, 3 do for j = 0, 1 do
		local z = 58.6 + i * 2.3
		if not (i == 2 and j == 1) then pipe(44 + j * 3.4, Y, z, 44 + j * 3.4, Y + 5.6, z, 1.9, C(150, 146, 62), true, M.Metal); pipe(44 + j * 3.4, Y + 5.6, z, 44 + j * 3.4, Y + 6.3, z, 0.7, IRON) end
	end end
	pipe(38, Y + 1, 73.4, 43.6, Y + 1, 74.2, 1.9, C(150, 146, 62), true, M.Metal); pipe(50.6, Y + 7, 57, 50.6, Y + 7, 75, 0.6, C(150, 146, 62)); put(g, "Duct", at(42, 75.1, 180, 7.6)); put(g, "MedCabinet", at(33.8, 59, 90))
	sign("ХЛОР. БЕЗ МАСКИ НЕ ВХОДИТЬ", 42, Y + 9.4, 56.9, 0, 7, 1, true); lamp("cage", 51.1, Y + 7.8, 66, C(190, 210, 90), 1.6, 26, -90); lamp("bulb", 38, Y + 11, 66, ORANGE, 1, 20, 2.6); litter(g, hl, rng, { puddle = 3, rubble = 2, liquid = C(96, 104, 40) })

	-- дежурная
	local du = R(Y, B, 32, 76, 52, 96, 10, "office", "Duty")
	furn(g, "Bed", at(49, 82)); put(g, "Office", at(44, 93.2, 180)); put(g, "Chair", at(44, 90, 10)); den(g, "ArmyRadio", at(45.6, 93.4, 190, 3), { solid = false }); furn(g, "Cabinet", at(33.8, 79, 90)); furn(g, "Locker", at(50.6, 92, -90)); put(g, "Files", at(37, 94.2, 180), { tint = STEEL }); put(g, "Fusebox", at(42, 76.9, 0, 1.8)); down("Drifter_Gasmask", 40, Y, 84, 0.3)
	lamp("bulb", 42, Y + 10, 86, WARM, 1.7, 26, 2.4); litter(g, du, rng, { paper = 6, puddle = 1 })

	-- шлюз
	local ga = R(Y, B, -24, 96, 0, 114, 12, "steel", "FloodGate")
	K.hermo(at(-23.2, 105, 90), "ЯРУС В · ЗАТОПЛЕН"); put(g, "Console", at(-6, 111.6, 180)); put(g, "Fusebox", at(-0.9, 101, -90, 1.8)); prop(g, "ArmyCrate", at(-20, 98.4, 8), C(92, 98, 76)); for i, x in { -18, -15.6, -13.2 } do pipe(x, Y, 113, x, Y + 12, 113, 1.3, if i == 2 then C(150, 48, 36) else C(104, 112, 104), true) end
	lamp("bulb", -11, Y + 12, 105, ORANGE, 1.8, 28, 3); lamp("cage", -23.1, Y + 11, 105, RED, 1.4, 18, 90); litter(g, ga, rng, { puddle = 5, rubble = 2, liquid = SILT })
end
K.well(-48, 97, YB, 12, { D(-48, 105, "x", "steel") }, true, "StairBC")
K.hermo(P(-24.8, YB, 105, -90), "ФИЛЬТРОВАЛЬНАЯ")
task.wait()

-- ============================================================ Ярус В
local C3 = { D(-48, 105, "x", "steel", { flip = true }), D(-61, 93, "z", "frame"), D(-54, 42, "x", "gate"), D(-12, 33, "z", "steel", { flip = true }) }
for _, d in C3 do doorway(g, d, YC) end
do
	local Y = YC
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	-- стоянка людей Круглова
	local po = R(Y, C3, -68, 93, -48, 117, 11, "concrete", "Camp")
	for i, q in { { -66, 104, 0 }, { -66, 111, 0 }, { -58, 114.6, 90 } } do furn(g, "Mattress", at(q[1], q[2], q[3]), { solid = false }); if i < 3 then prop(g, "Backpack", at(q[1] + 2.6, q[2] - 2, i * 70), nil, false) end end
	furn(g, "Desk", at(-51, 97.4, -90)); furn(g, "Papers", at(-51.2, 96.6, 30, 3.02), { solid = false }); den(g, "Lamp", at(-50.4, 99.4, -60, 3), { solid = false }); den(g, "Mug", at(-51.6, 95, 0, 3), { solid = false }); prop(g, "WoodCrate", at(-54.6, 97.4, 15)); furn(g, "Lantern", at(-61.6, 107, 0), { solid = false }); for i = 0, 2 do furn(g, "Can", at(-60 + i * 1.1, 109.4 - i * 0.6, i * 50), { solid = false }) end
	prop(g, "ArmyCrate", at(-52, 114.4, 4), C(92, 98, 76)); den(g, "ArmyRadio", at(-52, 114.4, 190, 2.6), { solid = false }); down("Researcher_Scientist", -62, Y, 100, 1.2)
	sign("ГРУППА КРУГЛОВА. ДЕНЬ 9", -58, Y + 8.6, 115.5, 180, 6, 0.9); lamp("bulb", -57, Y + 11, 105, WARM, 1.9, 28, 3); litter(g, po, rng, { paper = 7, puddle = 4, liquid = SILT })

	-- галерея замеров: окна на колокол, вдоль стены приборы
	local WIN = { { "x", OX - 54, OZ + 58, 10, 3, 5 }, { "x", OX - 54, OZ + 74, 10, 3, 5 } }
	local gl = R(Y, C3, -68, 33, -54, 93, 11, "dark", "Gallery", { windows = WIN })
	for i, z in { 58, 74 } do K.glass(-54, Y + 3, z, 10, 5, 90, i == 2) end
	for i = 0, 2 do put(g, "Mainframe", at(-65.9, 82 - i * 4.4, 90)) end; put(g, "Console", at(-65.4, 62, 90)); put(g, "Scope", at(-65.8, 52, 90, 3.1)); put(g, "LabBench", at(-65.6, 51, 90)); put(g, "Chair", at(-61.6, 62, -80)); put(g, "Blackboard", at(-66.6, 42, 90, 4)); furn(g, "Cabinet", at(-61, 34.8)); down("Researcher_Scientist", -58, Y, 68, 2.6); prop(g, "Backpack", at(-57, 84, 40), nil, false)
	for i = 0, 2 do pipe(-54.8, Y + 1 + i * 0.5, 90, -54.8, Y + 1 + i * 0.5, 66, 0.3, ({ C(36, 36, 34), C(110, 84, 40), C(96, 40, 32) })[i + 1], false, M.Rubber) end
	sign("СЛУШАТЬ, НЕ ОТВЕЧАТЬ", -66.9, Y + 9.6, 72, 90, 6, 1, true); sign("ЗАЛ «КОЛОКОЛ»", -54.9, Y + 10, 42, -90, 4); lamp("tube", -61, Y + 11, 80, COLD, 1.1, 24, 0); lamp("cage", -67.1, Y + 8.4, 47, ORANGE, 1.4, 22, 90); lamp("cage", -67.1, Y + 8.4, 67, RED, 1.1, 20, 90); litter(g, gl, rng, { paper = 9, puddle = 5, rubble = 2, shard = 14, liquid = SILT })
	task.wait()

	-- зал «Колокол»: круглый бассейн, над водой бронзовый колокол, вокруг гидрофоны
	local BX, BZ = -28, 59
	local ha = R(Y, C3, -54, 33, -2, 85, 26, "concrete", "BellHall", { noPipe = true, windows = WIN })
	pipe(BX, Y, BZ, BX, Y + 3.4, BZ, 28, C(118, 118, 108), true, M.Concrete); pipe(BX, Y + 3.3, BZ, BX, Y + 3.45, BZ, 29, C(96, 92, 80), false, M.Concrete)
	local w = pipe(BX, Y + 3.3, BZ, BX, Y + 3.52, BZ, 26.4, C(26, 40, 42), false, M.SmoothPlastic); w.Reflectance = 0.16
	local prof = { { 0, 7.5 }, { 0.05, 7.2 }, { 0.14, 6.4 }, { 0.3, 5.7 }, { 0.55, 5.2 }, { 0.74, 4.9 }, { 0.86, 4.3 }, { 0.94, 3.3 }, { 1, 1.8 } }
	local function bellAt(t: number): number -- радиус колокола на доле высоты t
		for i = 2, #prof do
			if t <= prof[i][1] then return prof[i - 1][2] + (prof[i][2] - prof[i - 1][2]) * (t - prof[i - 1][1]) / (prof[i][1] - prof[i - 1][1]) end
		end
		return prof[#prof][2]
	end
	for i = 0, 31 do -- тонкие слои, поэтому силуэт гладкий
		local band = i == 1 or i == 8 or i == 9 or i == 22
		local c = pipe(BX, Y + 6.4 + i * 0.35, BZ, BX, Y + 6.78 + i * 0.35, BZ, 2 * bellAt((i + 0.5) / 32) + (if band then 0.35 else 0), if band then C(150, 120, 68) else C(112 - i % 3 * 4, 90 - i % 3 * 3, 54), false, M.SmoothPlastic)
		c.Reflectance = 0.06
	end
	pipe(BX, Y + 17.4, BZ, BX, Y + 26, BZ, 0.9, IRON); for _, s in { -1, 1 } do pipe(BX + s * 1.4, Y + 17.4, BZ, BX + s * 9, Y + 26, BZ, 0.3, IRON); pipe(BX, Y + 17.4, BZ + s * 1.4, BX, Y + 26, BZ + s * 9, 0.3, IRON) end
	for _, z in { 50, 68 } do part(g, at(BX, z, 0, 25), V3(50, 1.6, 1.2), M.CorrodedMetal, RUST, false) end
	local core = part(g, at(BX, BZ, 0, 5), V3(0.4, 0.4, 0.4), M.Neon, TEAL, false); core.Transparency = 1; light(core, C(110, 196, 190), 2.6, 34, 0.25)
	for k = 0, 11 do -- гидрофоны: стойка у борта, штанга над водой, кабель
		local t = k * math.pi / 6 + math.pi / 12
		local cx, cz = math.cos(t), math.sin(t)
		pipe(BX + cx * 15, Y, BZ + cz * 15, BX + cx * 15, Y + 6.4, BZ + cz * 15, 0.4, GREY); pipe(BX + cx * 15, Y + 6.3, BZ + cz * 15, BX + cx * 10.4, Y + 6.3, BZ + cz * 10.4, 0.26, GREY); pipe(BX + cx * 10.4, Y + 6.3, BZ + cz * 10.4, BX + cx * 10.4, Y + 3.5, BZ + cz * 10.4, 0.1, C(34, 34, 32)); pipe(BX + cx * 10.4, Y + 4, BZ + cz * 10.4, BX + cx * 10.4, Y + 4.8, BZ + cz * 10.4, 0.5, C(160, 120, 40))
		pipe(BX + cx * 15, Y + 0.14, BZ + cz * 15, BX + cx * 21, Y + 0.14, BZ + cz * 21, 0.26, C(34, 34, 32), false, M.Rubber)
	end
	for k = 0, 23 do if k % 2 == 0 then local t = k * math.pi / 12; part(g, P(BX + math.cos(t) * 16.8, Y + 0.03, BZ + math.sin(t) * 16.8) * CFrame.Angles(0, -t, 0), V3(0.6, 0.06, 2.8), M.Concrete, C(178, 144, 50), false) end end
	for _, x in { -50, -6 } do for _, z in { 36.6, 81 } do if not (x == -6 and z == 81) then block(x, Y, z, 2.6, 26, 2.6, M.Concrete, C(112, 110, 102)) end end end
	-- пост слухача за стеклом
	K.partX(Y, -18, -2.4, 74.6, 10, { { 3, 4 } }, C(128, 126, 116), M.Concrete); K.partZ(Y, -18, 74.6, 84.6, 10, { { 5, 6, 3, 4.4 } }, C(128, 126, 116), M.Concrete); K.slab(-18.4, 74.2, -2.4, 84.6, Y + 10.4, 0.4, C(104, 102, 94)); K.glass(-18, Y + 3, 79.6, 6, 4.4, 90)
	put(g, "Console", at(-9.4, 82.6, 180)); put(g, "Scope", at(-4, 78, -90, 3.1)); put(g, "Office", at(-4.2, 78.4, -90)); put(g, "Chair", at(-9, 79.4, 15)); lamp("bulb", -10, Y + 10, 79.6, WARM, 1.6, 18, 2.4); sign("ПОСТ СЛУХАЧА", -8, Y + 9, 74.1, 180, 4)
	sign("К ВОДЕ НЕ ПОДХОДИТЬ", -28, Y + 12, 84.1, 180, 8, 1.3, true); sign("КАМЕРА ТИШИНЫ", -12, Y + 9.9, 33.9, 0, 5); for _, q in { { -46, 78, ORANGE, 1.5 }, { -46, 40, ORANGE, 1.6 }, { -8, 42, TEAL, 1.6 }, { -6, 66, TEAL, 1.1 } } do lamp("bulb", q[1] :: any, Y + 26, q[2] :: any, q[3] :: any, q[4] :: any, 34, 12) end
	down("Drifter_Gasmask", -44, Y, 74, 0.4); down("Researcher_Scientist", -20, Y, 39, 2.3); prop(g, "ArmyCrate", at(-34, 82.4, 5), C(92, 98, 76)); furn(g, "Spool", at(-43, 36.8, 30)); furn(g, "Rubble", at(-7, 50, 60, -0.15), { solid = false, scale = 0.8 }); litter(g, ha, rng, { puddle = 9, paper = 4, rubble = 2, liquid = SILT })
	task.wait()

	-- камера тишины: стены в войлоке, у дальней стены Призрак
	local ka = R(Y, C3, -26, 11, -2, 33, 10, "dark", "SilentRoom", { noPipe = true })
	for i = 0, 4 do for v = 0, 1 do for _, s in { -1, 1 } do part(g, at(-14 + s * 11.05, 14 + i * 4, 0, 2.6 + v * 3.9), V3(0.5, 3.6, 3.7), M.Fabric, if (i + v) % 2 == 0 then C(70, 62, 52) else C(82, 72, 58), false) end; if not (v == 1 and i == 2) then part(g, at(-23.4 + i * 4.7, 11.95, 0, 2.6 + v * 3.9), V3(4.4, 3.6, 0.5), M.Fabric, if (i + v) % 2 == 0 then C(82, 72, 58) else C(70, 62, 52), false) end end end
	put(g, "Scope", at(-22.6, 20, 90, 3.1)); put(g, "LabBench", at(-22.4, 20, 90)); put(g, "Chair", at(-18.6, 21, -70)); furn(g, "Can", at(-9.6, 15), { solid = false }); furn(g, "Can", at(-8.8, 16.2, 40), { solid = false }); lamp("cage", -14, Y + 7.6, 12.3, WARM, 1.7, 24, 0); litter(g, ka, rng, { paper = 5, puddle = 1 })
	K.ladder(at(-5, 22.4, -90), 10); lamp("cage", -5.6, Y + 7.6, 32.1, ORANGE, 1.1, 14, 180)
end
K.ladder(P(24, YA, 119.6, 180), 0, true)

-- Призрак и его вещи переезжают в камеру: тот же разворот, что в насосном зале
do
	local was, now = CF(-645, YA, 186.4) * yaw(180), P(-14, YC, 14.4, 180)
	local T = now * was:Inverse()
	for _, m in A:GetChildren() do
		local q = m:GetPivot().Position
		if (m.Name == "Ghost" or m.Name == "Backpack" or m.Name == "Lantern") and not m:GetAttribute("Below") and (q - was.Position).Magnitude < 6 then
			for _, d in if m:IsA("BasePart") then { m } else m:GetDescendants() do if d:IsA("BasePart") then d.CFrame = T * d.CFrame end end
			m:SetAttribute("Below", true)
		end
	end
end

-- ============================================================ Метки
region("Region_YantarWell", -737, -584, 180, 308, YC - 5, YA + 22)
shift("YantarWell", "Shelter_YantarWell", CF(-660, (YC + YA) / 2 + 8, 244), V3(154, 108, 130))
shift("YantarWell", "Quest_ghost_record", P(-12.2, YC + 0.3, 16.2, 20))
K.lever("Quest_well_drain", P(-14.6, YB + 8, 85.6), "open_well_drain", QUEST, "Штурвал сброса", "Открыть")
K.lever("Quest_well_log", P(-51.2, YC + 3.4, 96.8), "read_well_log", QUEST, "Журнал группы Круглова", "Прочитать")
mutant("YantarWell", "well_crawlers_01", "MutantSpawn_WellConduits", OX - 46, YB, OZ + 72.6, "Crawler", 2, 14, 3, 600)
for i, q in { { 24, YB, 90 }, { -60, YC, 78 }, { -42, YC, 40 }, { -40, YC, 78 } } do
	copy(G, "NpcSpawn_WellLost1", "NpcSpawn_WellLost" .. tostring(i + 3), P(q[1], q[2] + 2, q[3]), { SpawnId = "well_lost_0" .. tostring(i + 3), RegionId = ID, Count = 1, PatrolRadius = 5, DangerTier = 3 })
end
copy(G, "Anomaly_well_psi_01", "Anomaly_well_psi_03", P(-28, YC + 2.2, 59), { AnomalyId = "well_psi_03", RegionId = ID, Radius = 16, ArtifactSpawnChance = 0 })
copy(G, "Anomaly_vil_acid_01", "Anomaly_well_acid_01", P(38.6, YB + 2.2, 70), { AnomalyId = "well_acid_01", RegionId = ID, Radius = 4, Damage = 18, ArtifactSpawnChance = 0.5, ArtifactTier = 3 })
copy(G, "Anomaly_vil_electro_01", "Anomaly_well_arc_01", P(-61, YB + 2.2, 72.6), { AnomalyId = "well_arc_01", RegionId = ID, Radius = 4, Damage = 20, ArtifactSpawnChance = 0.5, ArtifactTier = 3 })
K.box("Loot_well_pipe", P(-64.6, YB + 0.5, 79.6, 90), "yantar_well_02", "Схрон в трубе", "military_armory", 3)
K.box("Loot_well_lab", P(20, YB, 53.6, 180), "yantar_well_03", "Ящик с пробами", "lab_classified", 3)
K.box("Loot_well_chlorine", P(36.4, YB, 74, 180), "yantar_well_04", "Ящик хлораторщика", "factory_industrial", 3)
K.box("Loot_well_post", P(-15.4, YC, 82.4, 180), "yantar_well_05", "Ящик слухача", "lab_classified", 4)
local FLOOD = "За дверью вода, слышно, как она давит. Сначала откройте сброс в фильтровальной"
K.gate("Portal_WellGateOuter", "Открыть", "Спуск на ярус В", "portal_well_gate_outer", "portal_well_gate_inner", P(-22, YB + 5, 105), V3(1, 9, 8), P(-16, YB + 3.6, 105, -90), "open_well_drain", FLOOD)
K.gate("Portal_WellGateInner", "Открыть", "Фильтровальная", "portal_well_gate_inner", "portal_well_gate_outer", P(-25.6, YB + 5, 105), V3(0.6, 9, 8), P(-27.6, YB + 3.6, 101.4, 90), "open_well_drain", FLOOD)
K.gate("Portal_WellLadderLow", "Подняться", "Мастерская", "portal_well_ladder_low", "portal_well_ladder_top", P(-5.6, YC + 4, 22.4), V3(1.4, 8, 4), P(-10, YC + 3.6, 22.4, 90), "find_ghost_record", "Лестница цела. Но вы пришли за Призраком, без его записи уходить рано")
K.gate("Portal_WellLadderTop", "Спуститься", "Камера тишины", "portal_well_ladder_top", "portal_well_ladder_low", P(24, YA + 1.6, 118.4), V3(4, 3, 4), P(24, YA + 3.6, 112, 0), "find_ghost_record", "Крышка заперта снизу. Вниз ведёт лестница из насосного зала")
return ("Колодец: новая площадь %d, деталей %d"):format(K.area, #g:GetDescendants())
