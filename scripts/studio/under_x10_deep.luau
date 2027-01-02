-- ART:under_x10_deep
-- Лаборатория Х-10, ярусы Б и В (подземелья больше в 3 раза, решение владельца 02.01.2027). Верхний ярус ставит under_x10.luau.
-- Б (-114): тамбур, длинный тёмный коридор, казарма, душевая, столовая с кухней, склад, красный уголок со святилищем, гермодверь.
-- В (-154): дизельная с балконом, склад топлива, кабельный тоннель, антенный зал с излучателем и пультом, подъёмник в верхнюю пультовую.
-- Запуск: Edit, world_kit + lab_kit + этот скрипт, после under_x10.luau, hatches.luau и hard_places.luau. Можно повторять.
local ID, QUEST = "lab_x10", "side_radar_burner"
local K = deepKit("LabX10", ID, -475, -1236)
local g, G, P, D, R, lamp, sign, pipe, block = K.g, K.G, K.P, K.D, K.R, K.lamp, K.sign, K.pipe, K.block
local A = WORLD.Regions.LabX10.Architecture
local YA, YB, YC = -74.2, -114.2, -154.2
local rng = Random.new(1010)
local RUST, IRON, COPPER = C(112, 84, 64), C(74, 78, 74), C(150, 92, 58)
local function down(folder: string, x: number, y: number, z: number, turn: number) body(g, "NPCModels", folder, P(x, y + 0.9, z) * CFrame.Angles(-math.pi / 2, 0, turn)) end
local function V(x: number, y: number, z: number): Vector3 return P(x, y, z).Position end
-- закрытая гермодверь: плита, рёбра, штурвал; cf: середина порога, лицо в +Z
local function hermo(cf: CFrame, text: string)
	part(g, cf * CF(0, 4.8, 0.2), V3(9, 9.6, 0.6), M.CorrodedMetal, C(92, 100, 92), true)
	for _, s in { -1, 1 } do part(g, cf * CF(s * 4.9, 5, 0.3), V3(0.9, 10.2, 1.3), M.CorrodedMetal, RUST, true); for _, v in { 2, 5, 8 } do part(g, cf * CF(s * 3.9, v, 0.7), V3(1.5, 0.7, 0.5), M.Metal, IRON, false) end end
	part(g, cf * CF(0, 10, 0.3), V3(10.6, 0.9, 1.3), M.CorrodedMetal, RUST, true)
	for _, v in { 1.2, 3.4, 6.6, 8.6 } do part(g, cf * CF(0, v, 0.6), V3(7.4, 0.4, 0.3), M.CorrodedMetal, C(74, 80, 74), false) end
	for i = 0, 2 do part(g, cf * CF(0, 5, 1.1) * CFrame.Angles(0, 0, i * math.pi / 3), V3(2.6, 0.22, 0.22), M.Metal, C(160, 48, 36), false) end
	for i = 0, 11 do local t = i * math.pi / 6; part(g, cf * CF(math.cos(t) * 1.3, 5 + math.sin(t) * 1.3, 1.1) * CFrame.Angles(0, 0, t), V3(0.2, 0.74, 0.24), M.Metal, C(160, 48, 36), false) end
	rod(g, (cf * CF(0, 5, 0.5)).Position, (cf * CF(0, 5, 1.2)).Position, 0.5, M.Metal, IRON)
	for i = -3, 3 do part(g, cf * CF(i * 1.2, 0.4, 0.54), V3(0.62, 0.7, 0.06), M.Metal, if i % 2 == 0 then C(190, 150, 40) else C(34, 34, 32), false) end
	plate(g, text, cf * CF(0, 10, 1), 7, 0.7, C(150, 132, 74), C(28, 26, 22))
end

-- ============================================================ Ярус А: пультовая получает дверь вниз и подъёмник
do
	local old = A:FindFirstChild("Control")
	if old then old:Destroy() end
	local S = { D(0, 32, "z", "gate", { flip = true }), D(-22, 10, "x", "steel", { flip = true }) }
	room(g, YA, S, -497, -1236, -453, -1204, 13, "lab", { name = "ControlTop" })
	doorway(g, S[2], YA)
	sign("НИЖНИЕ ЯРУСЫ", -21.1, YA + 9.4, 10, 90, 4); sign("УПРАВЛЕНИЕ ПЕРЕДАНО НА ЯРУС В", 0, YA + 8.4, 0.9, 0, 8, 0.9, true)
end
K.well(-46, 2, YA, 13, { D(-22, 10, "x", "steel", { up = 40 }), D(-46, 10, "x", "steel") }, true, "StairAB")
task.wait()

-- ============================================================ Ярус Б
local B = {
	D(-46, 10, "x", "steel", { flip = true }), D(-58, 22, "z", "gate"), D(-64, 44, "x", "steel", { flip = true }), D(-88, 66, "z", "frame"), D(-64, 78, "x", "steel", { flip = true }), D(-64, 108, "x", "breach"),
	D(-52, 48, "x", "frame"), D(0, 56, "x", "frame"), D(-52, 96, "x", "gate"), D(-20, 70, "z", "steel"), D(-58, 132, "z", "frame"),
}
for _, d in B do doorway(g, d, YB) end
do
	local Y = YB
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	local ta = R(Y, B, -70, -2, -46, 22, 11, "concrete", "Lobby")
	furn(g, "Sandbags", at(-60, 12, 10)); furn(g, "Sandbags", at(-52.6, 15.4, -8)); prop(g, "ArmyCrate", at(-66.6, 2, 6)); prop(g, "ArmyCrate", at(-66.4, 2.2, -10, 2.6)); put(g, "Fusebox", at(-69.1, 14, 90, 1.8)); down("Military_Trooper", -60, Y, 5, 0.6)
	sign("ЯРУС Б · ЖИЛОЙ БЛОК", -58, Y + 9.9, 21.1, 180, 7, 1); lamp("bulb", -56, Y + 11, 6, ORANGE, 1.7, 28, 2.6); litter(g, ta, rng, { rubble = 2, paper = 3, puddle = 1 })

	-- коридор: лампы через одну мертвы
	local co = R(Y, B, -64, 22, -52, 132, 10.5, "dark", "MainCorridor")
	for i, z in { 30, 46, 62, 78, 94, 110, 126 } do
		if i % 2 == 1 then lamp("cage", if i % 4 == 1 then -52.9 else -63.1, Y + 7.6, z + 4, if i == 5 then RED else ORANGE, 1.3, 22, if i % 4 == 1 then -90 else 90) else put(g, "CageLamp", at(-52.9, z + 6, -90, 7.6), { off = true }) end
		put(g, "PipeRun", at(-63.1, z + 2, 90, 5.4))
	end
	for i, q in { { -54.4, 36, 12 }, { -61.8, 60, -20 }, { -54.6, 84, 70 }, { -61.6, 120, 15 } } do if i % 2 == 0 then prop(g, "WoodCrate", at(q[1], q[2], q[3])) else furn(g, "Rubble", at(q[1], q[2], q[3], -0.15), { solid = false, scale = 0.6 }) end end
	put(g, "Gurney", at(-60.8, 88, 8)); down("Researcher_Scientist", -56.4, Y, 72, 2.4); furn(g, "Sandbags", at(-60, 104, 5)); down("Military_Trooper", -56, Y, 101, -0.5)
	for i, q in { { "КАЗАРМА", 44, -63.1, 90 }, { "СТОЛОВАЯ", 48, -52.9, -90 }, { "ДУШЕВАЯ", 78, -63.1, 90 }, { "СКЛАД", 96, -52.9, -90 }, { "КРАСНЫЙ УГОЛОК", 108, -63.1, 90 } } do sign(q[1] :: any, q[3] :: any, Y + 9.5, (q[2] :: any) + (if i == 5 then 0 else 0), q[4] :: any, if i == 5 then 4.4 else 3, 0.7) end
	sign("ГЕРМОДВЕРЬ № 3", -58, Y + 9.5, 131.1, 180, 4.4, 0.8, true); litter(g, co, rng, { puddle = 7, rubble = 5, paper = 4 })
	task.wait()

	-- казарма: койки в два яруса, стол дежурного с пропуском
	local ka = R(Y, B, -110, 26, -64, 66, 12, "concrete", "Barracks")
	for i = 0, 5 do for j = 0, 1 do
		local x, z = -105 + i * 6.2, if j == 0 then 33 else 45
		furn(g, "Bed", at(x, z, if j == 0 then 0 else 180)); furn(g, "Bed", at(x, z, if j == 0 then 0 else 180, 3.9), { solid = false })
		for _, sx in { -1.5, 1.5 } do for _, sz in { -3, 3 } do pipe(x + sx, Y, z + sz, x + sx, Y + 6.6, z + sz, 0.2, IRON) end end
		if (i + j) % 2 == 0 then furn(g, "Locker", at(x + 3, if j == 0 then 28.2 else 50, if j == 0 then 0 else 180)) end
	end end
	for i = 0, 4 do furn(g, "Locker", at(-108, 54 + i * 2.35, 90)) end; furn(g, "Rack", at(-98, 63.4, 180), { scale = 0.9 })
	furn(g, "Desk", at(-76, 60, 180)); put(g, "Chair", at(-76, 63, 180)); den(g, "Lamp", at(-78, 60.2, 200, 3), { solid = false }); den(g, "Mug", at(-74.4, 60.6, 0, 3), { solid = false }); furn(g, "Papers", at(-77, 59.6, 30, 3.02), { solid = false }); down("Military_Trooper", -71, Y, 57, 1.1)
	den(g, "Bench", at(-92, 56)); furn(g, "Guitar", at(-84, 48.6, 40), { solid = false }); furn(g, "Can", at(-90, 53), { solid = false }); put(g, "Blackboard", at(-76, 64.5, 180, 3.8))
	sign("РОТА, ПОДЪЁМ!", -88, Y + 10, 26.9, 0, 5, 1); sign("ДЕЖУРНЫЙ", -76, Y + 9.6, 65.1, 180, 3); lamp("bulb", -100, Y + 12, 39, ORANGE, 1.3, 28, 2.6); lamp("bulb", -74, Y + 12, 56, WARM, 1.9, 28, 3); lamp("bulb", -80, Y + 12, 38, TEAL, 0.9, 26, 2.6); litter(g, ka, rng, { paper = 6, rubble = 3, puddle = 2 })

	-- душевая
	local du = R(Y, B, -110, 66, -64, 90, 11, "tile", "Showers")
	for i = 0, 5 do
		local x = -106 + i * 6
		if i > 0 then block(x - 3, Y, 85.6, 0.4, 6.6, 7, M.CeramicTiles, C(96, 128, 120)) end
		pipe(x, Y + 3, 88.7, x, Y + 8, 88.7, 0.24, C(150, 150, 140)); pipe(x, Y + 8, 88.7, x, Y + 8, 86.8, 0.24, C(150, 150, 140)); pipe(x, Y + 8, 86.8, x, Y + 7.6, 86.8, 0.8, C(150, 150, 140)); pipe(x, Y + 0.04, 85, x, Y + 0.1, 85, 1.2, C(40, 42, 40))
		for _, s in { -0.5, 0.5 } do pipe(x + s, Y + 4, 88.6, x + s, Y + 4, 88.2, 0.5, if s < 0 then C(50, 80, 130) else C(150, 44, 34)) end
	end
	block(-88 - 14, Y, 68.4, 12, 3, 2, M.CeramicTiles, C(150, 158, 148)); for i = 0, 3 do pipe(-106.6 + i * 3, Y + 3, 68.4, -106.6 + i * 3, Y + 4.4, 68.4, 0.2, C(150, 150, 140)); pipe(-106.6 + i * 3, Y + 3.02, 68.5, -106.6 + i * 3, Y + 3.06, 68.5, 1.5, C(60, 70, 66)) end
	local mirror = part(g, at(-102, 66.95, 0, 6), V3(11, 2.6, 0.06), M.Glass, C(120, 138, 132), false); mirror.Transparency, mirror.Reflectance = 0.2, 0.25
	den(g, "Bench", at(-74, 84, 90)); down("Drifter_Gasmask", -94, Y, 80, 1.7); sign("МОЙСЯ БЫСТРЕЕ. ВОДА ПО НОРМЕ", -76, Y + 9.4, 89.1, 180, 7); lamp("tube", -96, Y + 11, 77, TEAL, 1.3, 28, 0); lamp("tube", -74, Y + 11, 77, TEAL, 0.9, 24, 0); litter(g, du, rng, { puddle = 7, shard = 24 })
	task.wait()

	-- столовая и кухня
	local st = R(Y, B, -52, 26, 0, 70, 13, "orange", "Canteen")
	for i = 0, 3 do for j = 0, 1 do
		local x, z = -42 + i * 9.6, 38 + j * 18
		if i == 2 and j == 1 then
			part(g, at(x + 2, z, 20, 1.5) * CFrame.Angles(0, 0, 1.2), V3(3, 0.3, 11), M.Wood, C(122, 96, 70), true)
		else
			block(x, Y + 2.7, z, 3.2, 0.3, 11, M.Wood, C(122, 96, 70)); for _, s in { -4.4, 4.4 } do block(x, Y, z + s, 2.6, 2.7, 0.3, M.Metal, IRON) end
			for _, s in { -2.9, 2.9 } do block(x + s, Y + 1.5, z, 1.2, 0.25, 10.4, M.Wood, C(110, 84, 60), nil, false); block(x + s, Y, z, 0.9, 1.5, 9.4, M.Metal, IRON) end
			for k = 1, 4 do if rng:NextNumber() > 0.35 then local bx = x + rng:NextNumber(-0.9, 0.9); pipe(bx, Y + 3, z - 5 + k * 2.2, bx, Y + 3.18, z - 5 + k * 2.2, 0.9, C(150, 152, 146), false, M.Metal) end end
		end
	end end
	block(-4.4, Y, 40, 2.6, 3.2, 20, M.Metal, C(140, 144, 136)); block(-4.4, Y + 3.2, 40, 3.2, 0.2, 20.4, M.Metal, C(160, 162, 154)); for i = 0, 3 do pipe(-4.4, Y + 3.3, 33 + i * 4, -4.4, Y + 4.5, 33 + i * 4, 2, C(120, 124, 116), false, M.Metal) end
	sign("СТОЛОВАЯ", -26, Y + 11, 26.9, 0, 5, 1.2); sign("ХЛЕБА К ОБЕДУ В МЕРУ БЕРИ", -26, Y + 9, 69.1, 180, 8); down("Military_Trooper", -37, Y, 46, 0.2); down("Military_Trooper", -12, Y, 58, 2.1)
	lamp("bulb", -38, Y + 13, 47, WARM, 1.7, 32, 4); lamp("bulb", -14, Y + 13, 47, ORANGE, 1.5, 32, 4); litter(g, st, rng, { paper = 4, rubble = 3, puddle = 3, shard = 12 })
	local ku = R(Y, B, 0, 26, 26, 70, 11, "tile", "Kitchen")
	for i = 0, 2 do -- плиты с котлами
		local z = 33 + i * 9
		block(23.4, Y, z, 4, 3.2, 7.6, M.Metal, C(112, 116, 108)); for _, s in { -1.9, 1.9 } do pipe(23.2, Y + 3.2, z + s, 23.2, Y + (if i == 1 then 5.6 else 4.8), z + s, 2.8, C(136, 138, 130), false, M.Metal) end
		block(23.8, Y + 8, z, 3.4, 1.6, 8, M.Metal, C(96, 100, 94), nil, false); pipe(24, Y + 9.6, z, 24, Y + 11, z, 1.4)
	end
	block(11, Y, 42, 4, 3, 12, M.Metal, C(140, 144, 136)); for i = 0, 2 do put(g, "Shelving", at(3 + i * 6.4, 28.2)) end; prop(g, "Barrel", at(3, 66.6)); prop(g, "WoodCrate", at(22.4, 65.6, 12)); prop(g, "WoodCrate", at(18.6, 66.4, -8)); furn(g, "Cabinet", at(1.6, 48, 90))
	sign("КОТЛОПУНКТ", 13, Y + 9.3, 69.1, 180, 4); lamp("tube", 13, Y + 11, 42, COLD, 1.4, 28, 90); lamp("cage", 0.9, Y + 7.6, 62, RED, 1.1, 18, 90); litter(g, ku, rng, { puddle = 4, shard = 14, rubble = 2, liquid = C(44, 34, 22) })
	task.wait()

	-- склад: стеллажи в два роста
	local sk = R(Y, B, -52, 70, 10, 118, 16, "concrete", "Warehouse")
	for i = 0, 2 do for j = 0, 2 do
		local x, z = -38 + i * 17, 80 + j * 14
		if i == 1 and j == 1 then continue end
		for _, v in { 4, 8.4 } do block(x, Y + v, z, 12, 0.4, 4.4, M.CorrodedMetal, C(96, 76, 62), nil, false) end
		for _, sx in { -5.8, 5.8 } do for _, sz in { -2, 2 } do pipe(x + sx, Y, z + sz, x + sx, Y + 12, z + sz, 0.5, C(104, 82, 66)) end end
		local w = block(x, Y, z, 12.2, 12, 4.4, M.Metal, IRON); w.Name, w.Transparency, w.CastShadow = "Solid", 1, false
		for v = 0, 2 do for k = -1, 1 do if rng:NextNumber() > 0.22 then
			local n = ({ "WoodCrate", "ArmyCrate", "WoodCrateIron", "Barrel" })[rng:NextInteger(1, 4)]
			prop(g, n, at(x + k * 3.9, z + rng:NextNumber(-0.4, 0.4), rng:NextNumber(-12, 12), ({ 0, 4.2, 8.6 })[v + 1]), nil, false)
		end end end
	end end
	furn(g, "Pallets", at(-20, 94, 20)); furn(g, "Spool", at(-26, 97)); furn(g, "Spool", at(6, 112, 40)); for i = -1, 1, 2 do part(g, at(-20 + i * 1.5, 73.2, 0, 0.1), V3(0.2, 0.2, 5), M.CorrodedMetal, RUST, false) end
	for i, x in { -44, -24, -4 } do pipe(x, Y + 15, 71, x, Y + 15, 117, 0.9, C(104, 82, 66)); if i == 2 then pipe(x, Y + 15, 100, x, Y + 9, 100, 0.12, IRON); block(x, Y + 8, 100, 1.2, 1.2, 1.2, M.CorrodedMetal, C(160, 120, 40), nil, false) end end
	sign("СКЛАД № 2", -20, Y + 13, 117.1, 180, 5, 1.2); sign("НЕ КУРИТЬ", 9.1, Y + 8, 94, -90, 3.4, 0.9, true); lamp("bulb", -29, Y + 16, 87, ORANGE, 1.8, 36, 4); lamp("bulb", -4, Y + 16, 101, TEAL, 1.5, 34, 4); lamp("cage", -40, Y + 8, 117.1, RED, 1.2, 20, 180); litter(g, sk, rng, { rubble = 5, paper = 4, puddle = 3 })
	task.wait()

	-- красный уголок: стулья, сцена, а на сцене уже не бюст
	local kr = R(Y, B, -110, 90, -64, 128, 13, "office", "Shrine")
	K.slab(-109.2, 92, -98, 126, Y + 1.6, 1.6, C(96, 70, 50), M.WoodPlanks); block(-97.6, Y, 109, 0.9, 0.8, 34, M.Wood, C(84, 60, 42))
	put(g, "Monolith", at(-103.6, 109, 90, 1.6), { scale = 0.55 }); local core = part(g, at(-103.6, 109, 0, 6), V3(0.4, 0.4, 0.4), M.Neon, C(120, 196, 206), false); core.Transparency = 1; light(core, C(120, 200, 226), 2.6, 34, 0.2)
	part(g, at(-109.05, 109, 0, 7.4), V3(0.1, 8, 26), M.Fabric, C(112, 32, 28), false); put(g, "Emblem", at(-108.9, 109, 90, 9.4), { scale = 0.9 })
	for i = 0, 3 do for j = 0, 5 do local x, z = -91 + i * 5, 96.5 + j * 5; if not (i == 1 and j == 2) then put(g, "Chair", at(x + rng:NextNumber(-0.3, 0.3), z, -90 + rng:NextNumber(-8, 8))) end end end
	for i = 0, 12 do -- свечи у края сцены
		local z, x = 95 + i * 2.3 + rng:NextNumber(-0.5, 0.5), -99.2 - rng:NextNumber(0, 1.6)
		local h = rng:NextNumber(0.3, 0.9)
		pipe(x, Y + 1.6, z, x, Y + 1.6 + h, z, 0.26, C(214, 206, 180), false, M.SmoothPlastic); local f = part(g, at(x, z, 0, 1.7 + h), V3(0.1, 0.24, 0.1), M.Neon, C(255, 168, 80), false); f.CastShadow = false; if i % 6 == 3 then light(f, ORANGE, 1.1, 12) end
	end
	for i, q in { { -93, 107.6, 1.57 }, { -94, 112.4, 1.4 }, { -92.6, 103, 1.8 } } do down(if i == 2 then "Military_Exo" else "Military_Trooper", q[1], Y, q[2], q[3]) end
	sign("К НЕМУ ИДУТ МОЛЧА", -80, Y + 9.6, 127.1, 180, 6, 1, true); lamp("bulb", -74, Y + 13, 109, ORANGE, 1.1, 26, 4); litter(g, kr, rng, { paper = 6, rubble = 2 })

	-- шлюз с гермодверью № 3
	local ge = R(Y, B, -76, 132, -40, 156, 13, "steel", "GateHall")
	hermo(at(-40.8, 144, -90), "ГЕРМОДВЕРЬ № 3"); put(g, "Fusebox", at(-41.1, 136.6, -90, 1.8)); put(g, "Console", at(-60, 153.4, 180)); furn(g, "Sandbags", at(-54, 138.6, 80)); furn(g, "Sandbags", at(-52, 150, 110)); prop(g, "ArmyCrate", at(-72.6, 152, 8)); prop(g, "ArmyCrate", at(-72.6, 148.6, -5)); down("Military_Exo", -48, Y, 143, 1.3)
	sign("ЯРУС В. ПРОПУСК В РАЗВЁРНУТОМ ВИДЕ", -58, Y + 10.6, 154.5, 180, 9, 1); lamp("bulb", -58, Y + 13, 144, ORANGE, 1.9, 32, 3.4); lamp("cage", -41.1, Y + 11.6, 144, RED, 1.6, 20, -90); litter(g, ge, rng, { rubble = 2, paper = 2, puddle = 2 })
end
K.well(-40, 136, YB, 13, { D(-16, 144, "x", "steel") }, false, "StairBC")
task.wait()

-- ============================================================ Ярус В
local C3 = { D(-16, 144, "x", "steel", { flip = true }), D(12, 144, "x", "gate"), D(76, 128, "x", "steel"), D(44, 110, "z", "gate", { flip = true }), D(82, 34, "x", "frame") }
for _, d in C3 do doorway(g, d, YC) end
do
	local Y = YC
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	local pr = R(Y, C3, -16, 130, 12, 158, 11, "concrete", "Switchboard")
	for i = 0, 4 do put(g, "Mainframe", at(-11 + i * 4.3, 155.6, 180)) end; for i = 0, 3 do put(g, "Fusebox", at(-10 + i * 4, 130.9, 0, 1.8)) end; put(g, "Office", at(6, 134, 200)); put(g, "Chair", at(5, 137, 190)); den(g, "ArmyRadio", at(7, 134, 190, 3), { solid = false })
	sign("МАШИННЫЙ ЗАЛ", 11.1, Y + 10.2, 144, -90, 4.4, 0.8); lamp("bulb", -2, Y + 11, 144, WARM, 1.6, 28, 2.6); lamp("cage", -15.1, Y + 7.6, 152, RED, 1, 16, 90); litter(g, pr, rng, { paper = 4, puddle = 2 })

	-- дизельная: три машины, балкон с пультом
	local di = R(Y, C3, 12, 110, 76, 158, 20, "steel", "Diesels", { noPipe = true })
	for i, x in { 25, 44, 63 } do
		block(x, Y, 131, 11, 0.7, 23, M.Concrete, C(104, 102, 94)); put(g, "Generator", at(x, 131, 90, 0.7), { scale = 1.9 })
		for k = -2, 2 do pipe(x + 1.4, Y + 9, 131 + k * 2.6, x + 1.4, Y + 10.8, 131 + k * 2.6, 1, IRON); end
		pipe(x + 1.4, Y + 10.8, 124.6, x + 1.4, Y + 10.8, 137.4, 1.5, C(128, 78, 56)); pipe(x + 1.4, Y + 10.8, 131, x + 1.4, Y + 20, 131, 1.9, C(128, 78, 56))
		sign("Д-" .. tostring(i), x, Y + 2, 119.4, 180, 1.8, 1)
		for _, s in { -5.8, 5.8 } do part(g, at(x + s, 131, 0, 0.03), V3(0.4, 0.06, 24), M.Concrete, C(178, 144, 50), false) end
		local hot = part(g, at(x, 131, 0, 5), V3(0.3, 0.3, 0.3), M.Neon, ORANGE, false); hot.Transparency = 1; light(hot, ORANGE, if i == 2 then 1.9 else 1.2, 24)
	end
	K.slab(30, 149.6, 58, 157.2, Y + 7, 0.6, C(92, 92, 86), M.DiamondPlate); for _, x in { 31, 44, 57 } do pipe(x, Y, 150.2, x, Y + 6.4, 150.2, 0.9, C(104, 82, 66), true) end
	K.stairs(V(16.5, Y, 153.6), V(30, Y + 7, 153.6), 5, M.DiamondPlate, C(100, 100, 94)); K.rail(V(30.2, Y + 7, 149.8), V(57.8, Y + 7, 149.8)); K.rail(V(57.8, Y + 7, 149.8), V(57.8, Y + 7, 157)); K.rail(V(30.2, Y + 7, 149.8), V(30.2, Y + 7, 151), 1.2)
	put(g, "Console", at(44, 152, 180, 7)); put(g, "Mainframe", at(53, 155.6, 180, 7)); put(g, "Chair", at(38, 154, 130, 7)); put(g, "Fusebox", at(36, 157.1, 180, 8.8)); down("Military_Trooper", 50, Y + 7, 153, 0.9)
	sign("НЕ ОСТАНАВЛИВАТЬ НИКОГДА", 44, Y + 15, 157.1, 180, 9, 1.3, true); sign("К АНТЕННЕ", 44, Y + 10.4, 110.9, 0, 4); sign("ТОПЛИВО", 75.1, Y + 9.5, 128, -90, 3); lamp("bulb", 34, Y + 20, 146, WARM, 1.7, 36, 5); lamp("bulb", 54, Y + 20, 118, ORANGE, 1.7, 36, 6); lamp("cage", 12.9, Y + 9, 124, RED, 1.3, 22, 90); lamp("bulb", 44, Y + 20, 155, WARM, 1.9, 24, 7)
	prop(g, "Barrel", at(15, 113)); prop(g, "Barrel", at(17.4, 112.6, 30)); furn(g, "Spool", at(72, 154, 30)); prop(g, "WoodCrateIron", at(71.6, 148, 5)); furn(g, "Locker", at(15, 117.6, 90)); litter(g, di, rng, { puddle = 9, rubble = 3, paper = 2, liquid = C(22, 20, 16) })
	task.wait()

	-- склад топлива
	local fu = R(Y, C3, 76, 110, 100, 146, 13, "dark", "Fuel")
	for i, z in { 117, 130, 141 } do pipe(95, Y + 4.6, z - 4, 95, Y + 4.6, z + 4, 7.6, C(120, 84, 60), true); for _, s in { -2.6, 2.6 } do block(95, Y, z + s, 6.4, 1.6, 0.8, M.Concrete, C(92, 90, 84)) end; pipe(91, Y + 2.6, z, 88.6, Y + 2.6, z, 0.5, C(150, 44, 34)); sign("Т-" .. tostring(i), 91.1, Y + 5.6, z, -90, 1.5, 0.8) end
	for i, q in { { 79.6, 112.6 }, { 82.2, 113 }, { 80.6, 115.4 }, { 79.4, 143 }, { 82, 142.6 } } do prop(g, "Barrel", at(q[1], q[2], i * 50)) end
	sign("ОГНЕОПАСНО", 88, Y + 9, 110.9, 0, 4, 1, true); lamp("bulb", 86, Y + 13, 128, ORANGE, 1.6, 28, 3); litter(g, fu, rng, { puddle = 6, liquid = C(22, 20, 16), rubble = 2 })

	-- кабельный тоннель и дверь на магнитах
	local ca = R(Y, C3, 38, 72, 50, 110, 11, "dark", "CableTunnel", { noPipe = true })
	for i, c in { C(36, 36, 34), C(96, 40, 32), C(40, 40, 44), C(110, 84, 40), C(34, 34, 32) } do for _, s in { -1, 1 } do pipe(44 + s * 4.9, Y + 2 + i * 1.3, 73, 44 + s * 4.9, Y + 2 + i * 1.3, 109, 0.6, c, false, M.Rubber) end end
	for z = 76, 106, 10 do for _, s in { -1, 1 } do block(44 + s * 4.95, Y + 2.4, z, 0.6, 7, 0.4, M.CorrodedMetal, RUST, nil, false) end end
	hermo(at(44, 72.8), "АНТЕННЫЙ ЗАЛ"); sign("МАГНИТНЫЙ ЗАМОК. ПИТАНИЕ ОТ ДИЗЕЛЕЙ", 49.1, Y + 9.9, 84, -90, 8, 0.8, true); lamp("cage", 49.1, Y + 8.6, 78, RED, 1.5, 20, -90); lamp("cage", 38.9, Y + 8.8, 96, ORANGE, 1.4, 20, 90); litter(g, ca, rng, { puddle = 4, rubble = 2 })
	task.wait()

	-- антенный зал
	local AX, AZ = 44, 32
	local an = R(Y, C3, 6, -6, 82, 70, 34, "concrete", "AntennaHall", { noPipe = true })
	hermo(at(44, 69.2, 180), "К ДИЗЕЛЬНОЙ")
	pipe(AX, Y, AZ, AX, Y + 0.5, AZ, 30, C(96, 96, 90), true, M.Concrete); pipe(AX, Y + 0.5, AZ, AX, Y + 2.4, AZ, 16, C(84, 86, 80), true, M.Concrete); pipe(AX, Y + 2.4, AZ, AX, Y + 2.8, AZ, 16.8, C(104, 82, 66), false)
	pipe(AX, Y + 2.8, AZ, AX, Y + 31, AZ, 3.4, C(108, 112, 106), true, M.Metal); pipe(AX, Y + 31, AZ, AX, Y + 34, AZ, 6, C(92, 74, 62))
	for i = 1, 6 do -- медные кольца вокруг мачты, к середине шире
		local r, y = ({ 4.4, 6.4, 7.8, 7.8, 6.4, 4.4 })[i], Y + 4.6 + i * 3.8
		for k = 0, 15 do local t = k * math.pi / 8; part(g, P(AX + math.cos(t) * r, y, AZ + math.sin(t) * r) * CFrame.Angles(0, -t, 0), V3(0.9, 0.9, 2 * r * math.tan(math.pi / 16) + 0.3), M.Metal, COPPER, false) end
		for k = 0, 3 do local t = k * math.pi / 2 + i * 0.4; pipe(AX + math.cos(t) * 1.6, y, AZ + math.sin(t) * 1.6, AX + math.cos(t) * r, y, AZ + math.sin(t) * r, 0.5, C(206, 200, 184), false, M.SmoothPlastic) end
		if i % 2 == 0 then pipe(AX, y - 1.4, AZ, AX, y + 1.4, AZ, 3.7, C(120, 196, 206), false, M.Neon) end
	end
	for _, v in { 10, 24 } do local b = part(g, at(AX, AZ, 0, v), V3(0.3, 0.3, 0.3), M.Neon, C(130, 204, 226), false); b.Transparency = 1; light(b, C(130, 204, 226), 2.8, 46, 0.25) end
	for k = 0, 7 do -- ноги-изоляторы и кабели к стенам
		local t = k * math.pi / 4 + math.pi / 8
		local a, b = V(AX + math.cos(t) * 13, Y + 0.5, AZ + math.sin(t) * 13), V(AX + math.cos(t) * 2, Y + 15, AZ + math.sin(t) * 2)
		rod(g, a, b, 0.7, M.CorrodedMetal, RUST); for n = 1, 4 do local m = a:Lerp(b, 0.16 + n * 0.05); rod(g, m, m + (b - a).Unit * 0.5, 1.9, M.SmoothPlastic, C(120, 66, 44)) end
		rod(g, V(AX + math.cos(t) * 1.6, Y + 30, AZ + math.sin(t) * 1.6), V(AX + math.cos(t) * 36, Y + 27, AZ + math.sin(t) * 36), 0.3, M.Rubber, C(34, 34, 32))
		part(g, P(AX + math.cos(t) * 26, Y + 0.12, AZ + math.sin(t) * 26) * CFrame.Angles(0, -t, 0), V3(22, 0.24, 1.6), M.Rubber, C(30, 30, 30), false)
	end
	for i = 0, 31 do if i % 2 == 0 then local t = i * math.pi / 16; part(g, P(AX + math.cos(t) * 17.4, Y + 0.03, AZ + math.sin(t) * 17.4) * CFrame.Angles(0, -t, 0), V3(0.7, 0.06, 3), M.Concrete, C(178, 144, 50), false) end end
	for _, x in { 11, 77 } do for _, z in { -1, 65 } do block(x, Y, z, 4, 34, 4, M.Concrete, C(112, 110, 102)); block(x, Y, z, 5.4, 1.4, 5.4, M.Concrete, C(92, 90, 84)) end end
	for _, q in { { 6.9, 20, 90 }, { 6.9, 46, 90 }, { 81.1, 52, -90 }, { 81.1, 14, -90 } } do put(g, "Duct", at(q[1], q[2], q[3], 20), { scale = 2 }); pipe(q[1] + (if q[3] > 0 then 1 else -1), Y, q[2] + 5, q[1] + (if q[3] > 0 then 1 else -1), Y + 34, q[2] + 5, 1.6, RUST, true) end
	-- площадка с пультом у южной стены
	K.slab(24, -5.2, 64, 5, Y + 8, 0.8, C(96, 96, 90), M.DiamondPlate); for _, x in { 25, 38, 50, 63 } do pipe(x, Y, 4.2, x, Y + 7.2, 4.2, 1.1, C(104, 82, 66), true) end
	K.stairs(V(9.5, Y, 2), V(24, Y + 8, 2), 5, M.DiamondPlate, C(100, 100, 94)); K.stairs(V(78.5, Y, 2), V(64, Y + 8, 2), 5, M.DiamondPlate, C(100, 100, 94)); K.rail(V(24.2, Y + 8, 4.8), V(63.8, Y + 8, 4.8)); for _, x in { 24.2, 63.8 } do K.rail(V(x, Y + 8, -5), V(x, Y + 8, -0.9), 2) end
	for i = -1, 1 do put(g, "Console", at(44 + i * 10.2, 2.2, 180, 8)) end; for i = 0, 6 do put(g, "Mainframe", at(30.5 + i * 4.5, -3.6, 0, 8)) end; put(g, "Chair", at(40, -0.8, 20, 8)); down("Military_Exo", 52, Y + 8, -0.6, 0.4)
	sign("ПСИ-УСТАНОВКА. ОСТАНОВ ТОЛЬКО ПО ПРИКАЗУ", 44, Y + 19, -5.1, 0, 14, 1.5, true); sign("НЕ СТОЯТЬ У МАЧТЫ", 7.5, Y + 10, 32, 90, 7, 1.2, true); sign("ПОДЪЁМНИК", 81.1, Y + 9.4, 34, -90, 4)
	for _, q in { { 16, 58, ORANGE, 1.6 }, { 72, 58, ORANGE, 1.6 }, { 18, 10, ORANGE, 1.3 }, { 72, 12, WARM, 1.4 } } do lamp("bulb", q[1] :: any, Y + 34, q[2] :: any, q[3] :: any, q[4] :: any, 40, 16) end; lamp("bulb", 44, Y + 34, 1, WARM, 1.9, 30, 14)
	for i, q in { { 14, 30, 0.9 }, { 20, 62, 0.7 }, { 76, 46, 0.8 }, { 66, 64, 0.6 } } do furn(g, "Rubble", at(q[1], q[2], i * 70, -0.15), { solid = false, scale = q[3] }) end; for i, q in { { 30, 56, 0.4 }, { 60, 14, 2 }, { 22, 22, 1.2 } } do down(if i == 2 then "Military_Exo" else "Military_Trooper", q[1], Y, q[2], q[3]) end
	prop(g, "ArmyCrate", at(70, 66, 8)); prop(g, "ArmyCrate", at(67, 66.6, -4)); furn(g, "Sandbags", at(34, 64, 10)); furn(g, "Sandbags", at(54, 64, -10)); litter(g, an, rng, { puddle = 6, rubble = 4, paper = 3 })

	local li = R(Y, C3, 82, 24, 106, 44, 12, "concrete", "LiftHall")
	prop(g, "WoodCrate", at(86, 41, 12)); furn(g, "Pallets", at(93, 27, 0)); lamp("bulb", 93, Y + 12, 34, WARM, 1.8, 26, 2.8); litter(g, li, rng, { rubble = 2, paper = 2 })
end
-- клеть подъёмника: рама, сетка, трос
local function lift(cf: CFrame, title: string, bare: boolean?)
	part(g, cf * CF(0, 4.4, -0.1), V3(7.6, 8.8, 0.3), M.Metal, C(26, 28, 26), true)
	for _, s in { -1, 1 } do part(g, cf * CF(s * 3.9, 4.6, 0.3), V3(0.7, 9.2, 1.2), M.CorrodedMetal, RUST, true) end
	part(g, cf * CF(0, 9.3, 0.3), V3(8.5, 0.8, 1.2), M.CorrodedMetal, RUST, true)
	for i = -5, 5 do rod(g, (cf * CF(i * 0.68, 0.3, 0.4)).Position, (cf * CF(i * 0.68, 8.9, 0.4)).Position, 0.14, M.CorrodedMetal, C(120, 96, 76)) end
	for _, v in { 0.5, 3.2, 6, 8.6 } do part(g, cf * CF(0, v, 0.42), V3(7.2, 0.26, 0.2), M.CorrodedMetal, C(104, 82, 66), false) end
	plate(g, title, cf * CF(0, 9.3, 0.96), 6, 0.7, C(150, 132, 74), C(28, 26, 22))
	if not bare then put(g, "Fusebox", cf * CF(6, 2.6, 0), { scale = 0.6 }) end
end
lift(P(105.1, YC, 34, -90), "ПОДЪЁМНИК · ПУЛЬТОВАЯ А"); lift(P(21.1, YA, 26.2, -90), "ПОДЪЁМНИК · ЯРУС В", true)
task.wait()

-- ============================================================ Метки
region("Region_LabX10", -586, -366, -1244, -1060, YC - 5, YA + 30)
shift("LabX10", "Shelter_LabX10", CF(-476, (YC + YA) / 2 + 12, -1152), V3(220, 118, 184))
K.lever("Quest_x10_pass", P(-76.8, YB + 3.5, 60), "take_x10_pass", QUEST, "Пропуск оператора", "Взять")
K.lever("Quest_x10_diesel", P(44, YC + 10.9, 152.8), "cut_x10_diesel", QUEST, "Пульт дизельной", "Заглушить дизели")
shift("LabX10", "Quest_radar_console", P(44, YC + 11.7, 1.2))
mutant("LabX10", "x10_gnawers_01", "MutantSpawn_X10Canteen", -475 - 24, YB, -1236 + 47, "Gnawer", 3, 18, 4, 600)
mutant("LabX10", "x10_crawlers_01", "MutantSpawn_X10Showers", -475 - 86, YB, -1236 + 78, "Crawler", 2, 14, 4, 600)
mutant("LabX10", "x10_shade_03", "MutantSpawn_X10Warehouse", -475 - 21, YB, -1236 + 104, "Shade", 1, 20, 4, 600)
for i, q in { { 34, 116 }, { 83, 129 } } do
	copy(G, "NpcSpawn_WellLost1", "NpcSpawn_X10Lost" .. tostring(i), P(q[1], YC + 2, q[2]), { SpawnId = "x10_lost_0" .. tostring(i), RegionId = ID, Count = 1, DangerTier = 4, PatrolRadius = 5 })
end
copy(G, "Anomaly_well_psi_01", "Anomaly_x10_psi_01", P(44, YC + 2.2, 32), { AnomalyId = "x10_psi_01", RegionId = ID, Radius = 15, ArtifactSpawnChance = 0 })
copy(G, "Anomaly_vil_electro_01", "Anomaly_x10_arc_01", P(-100, YB + 2.2, 82), { AnomalyId = "x10_arc_01", RegionId = ID, Radius = 4, Damage = 24, ArtifactSpawnChance = 0.5, ArtifactTier = 4 })
copy(G, "Anomaly_fac_burner_01", "Anomaly_x10_burner_01", P(86, YC + 2.2, 136), { AnomalyId = "x10_burner_01", RegionId = ID, Radius = 4, Damage = 22, ArtifactSpawnChance = 0.5, ArtifactTier = 4 })
K.box("Loot_x10_barracks", P(-106.4, YB, 51, 90), "x10_barracks_01", "Сундук каптёрщика", "military_armory", 4)
K.box("Loot_x10_warehouse", P(6.6, YB, 103, -90), "x10_warehouse_01", "Ящик со склада", "military_armory", 4)
K.box("Loot_x10_shrine", P(-106, YB + 1.6, 122, 90), "x10_shrine_01", "Подношения", "lab_classified", 4)
K.box("Loot_x10_diesel", P(54.6, YC + 7, 152, 0), "x10_diesel_01", "Ящик механика", "factory_industrial", 4)
K.box("Loot_x10_antenna", P(102.6, YC, 40.6, -90), "x10_antenna_01", "Ящик охраны антенны", "military_armory", 5)
local LOCK3, MAGNET = "Дверь просит пропуск оператора. Смена спала в казарме, на этом же ярусе", "Замок держат магниты. Пока стучат дизели, дверь не открыть"
K.gate("Portal_X10GateOuter", "Открыть", "Спуск на ярус В", "portal_x10_gate_outer", "portal_x10_gate_inner", P(-42, YB + 5, 144), V3(1, 9, 8), P(-48, YB + 3.6, 144, 90), "take_x10_pass", LOCK3)
K.gate("Portal_X10GateInner", "Открыть", "Жилой блок", "portal_x10_gate_inner", "portal_x10_gate_outer", P(-38.4, YB + 5, 144), V3(0.6, 9, 8), P(-36.4, YB + 3.6, 140.4, -90), "take_x10_pass", LOCK3)
K.gate("Portal_X10AntennaOuter", "Открыть", "Антенный зал", "portal_x10_antenna_outer", "portal_x10_antenna_inner", P(44, YC + 5, 74.2), V3(8, 9, 1), P(44, YC + 3.6, 80, 180), "cut_x10_diesel", MAGNET)
K.gate("Portal_X10AntennaInner", "Открыть", "Дизельная", "portal_x10_antenna_inner", "portal_x10_antenna_outer", P(44, YC + 5, 67.8), V3(8, 9, 1), P(44, YC + 3.6, 61, 0), "cut_x10_diesel", MAGNET)
K.gate("Portal_X10LiftLow", "Подняться", "Верхняя пультовая", "portal_x10_lift_low", "portal_x10_lift_top", P(104, YC + 4.4, 34), V3(1.4, 8.4, 7), P(97, YC + 3.6, 34, 90), "stop_radar_console", "Клеть обесточена: всё питание уходит в антенну. Сначала остановите пульт")
K.gate("Portal_X10LiftTop", "Спуститься", "Антенный зал", "portal_x10_lift_top", "portal_x10_lift_low", P(20, YA + 4.4, 26.2), V3(1.4, 8.4, 7), P(13.4, YA + 3.6, 26.2, 90), "stop_radar_console", "Клеть внизу, питания нет. Вниз ведёт лестница за западной дверью")
hermo(P(-39.2, YB, 144, 90), "ГЕРМОДВЕРЬ № 3")
return ("Х-10: новая площадь %d, деталей %d"):format(K.area, #g:GetDescendants())
