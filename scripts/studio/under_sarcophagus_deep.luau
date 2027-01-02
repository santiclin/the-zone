-- ART:under_sarcophagus_deep
-- Под реактором, ярусы Б и В (подземелья больше в 3 раза, решение владельца 02.01.2027). Верхний ярус ставят under_sarcophagus.luau и
-- monolith_hall.luau, их этот скрипт не трогает: Исполнитель желаний остаётся на месте.
-- Б (-134): санпропускник, подреакторная с нижней плитой, барботёр, паросбросный коридор, «слоновья нога», насосная, стоянка ликвидаторов, лаборатория проб.
-- В (-174): тоннели Хора: перрон, тоннель, зал под Монолитом с проектором, кельи, арсенал, груз, зал обращения, клеть в щитовую.
-- Запуск: Edit, world_kit + lab_kit + этот скрипт, после under_sarcophagus.luau, monolith_hall.luau и hatches.luau. Можно повторять.
local ID, QUEST = "silent_reactor_interior", "side_reactor_heart"
local OX, OZ = 0, -1500
local K = deepKit("SilentReactorInterior", ID, OX, OZ)
local g, G, P, D, R, lamp, sign, pipe, block = K.g, K.G, K.P, K.D, K.R, K.lamp, K.sign, K.pipe, K.block
local A = WORLD.Regions.SilentReactorInterior.Architecture
local YA, YB, YC = -94.2, -134.2, -174.2
local rng = Random.new(1986)
local RUST, IRON, CONC, RUBBER, OIL, CORIUM = C(112, 84, 64), C(74, 78, 74), C(104, 102, 94), C(34, 34, 32), C(24, 20, 16), C(44, 36, 32)
local HOT, EMBER, PALE = C(232, 110, 40), C(150, 44, 12), C(150, 214, 240)
local function down(folder: string, x: number, y: number, z: number, turn: number) body(g, "NPCModels", folder, P(x, y + 0.9, z) * CFrame.Angles(-math.pi / 2, 0, turn)) end
local function V(x: number, y: number, z: number): Vector3 return P(x, y, z).Position end
local function ring(cf: CFrame, r: number, n: number, w: number, h: number, mat: Enum.Material, color: Color3, solid: boolean?, skip: { [number]: boolean }?)
	for k = 0, n - 1 do if not (skip and skip[k]) then part(g, cf * CFrame.Angles(0, k * 2 * math.pi / n, 0) * CF(r, 0, 0), V3(w, h, 2 * (r + w / 2) * math.tan(math.pi / n) + 0.04), mat, color, solid == true) end end
end
local function glowAt(x: number, y: number, z: number, color: Color3, b: number, range: number, flick: number?) local s = part(g, P(x, y, z), V3(0.3, 0.3, 0.3), M.Neon, color, false); s.Transparency = 1; light(s, color, b, range, flick) end
local function candle(x: number, y: number, z: number, h: number) pipe(x, y, z, x, y + h, z, 0.26, C(214, 206, 180), false, M.SmoothPlastic); part(g, P(x, y + h + 0.12, z), V3(0.1, 0.24, 0.1), M.Neon, C(255, 168, 80), false).CastShadow = false end
-- рельсы вдоль X
local function rails(y: number, x0: number, x1: number, z: number) for _, s in { -1.6, 1.6 } do block((x0 + x1) / 2, y + 0.2, z + s, x1 - x0, 0.35, 0.3, M.CorrodedMetal, C(92, 70, 56), nil, false) end; for x = x0 + 1, x1 - 1, 3 do block(x, y, z, 0.9, 0.2, 5, M.WoodPlanks, C(70, 56, 44), nil, false) end end

-- ============================================================ Ярус А: лестница под складом «Монолита»
do
	for _, n in { "Warehouse", "WarehouseTop" } do local old = A:FindFirstChild(n); if old then old:Destroy() end end
	local S = { D(-60, 92, "x", "gate", { flip = true }), D(-96.6, 60, "z", "steel") }
	local w = room(g, YA, S, OX - 104, OZ + 60, OX - 60, OZ + 112, 20, "concrete", { name = "WarehouseTop" })
	doorway(g, S[2], YA)
	sign("НИЖНИЕ ЯРУСЫ", -96.6, YA + 8.9, 61, 0, 3.6, 0.7); lamp("cage", -91.6, YA + 6.4, 61.2, ORANGE, 1.3, 18, 0)
end
K.well(-100, 44, YA, 11, { D(-96.6, 60, "z", "steel", { up = 40 }), D(-76, 52, "x", "steel") }, false, "StairAB")
task.wait()

-- ============================================================ Ярус Б
local B = {
	D(-76, 52, "x", "steel"), D(-40, 58, "x", "gate"), D(-58, 40, "z", "steel"), D(-58, -4, "z", "steel"), D(-40, -30, "x", "steel"),
	D(40, 45, "x", "breach"), D(-24, 0, "z", "steel"), D(40, -30, "x", "steel"), D(56, 42, "x", "breach"), D(56, 87, "x", "gate"),
}
for _, d in B do doorway(g, d, YB) end
do
	local Y = YB
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	local ch = R(Y, B, -76, 40, -40, 76, 12, "orange", "Checkpoint")
	for i = 0, 4 do furn(g, "Locker", at(-73 + i * 2.35, 74, 180)) end; den(g, "Bench", at(-68, 69)); furn(g, "Sandbags", at(-50, 66, 70)); put(g, "Bars", at(-60, 74, 0), { solid = false }); prop(g, "Barrel", at(-43, 73)); put(g, "Gurney", at(-66, 46, 10)); put(g, "Shelving", at(-46, 42)); down("Military_Trooper", -54, Y, 52, 1.2)
	sign("ЯРУС Б · ПОДРЕАКТОРНЫЕ ПОМЕЩЕНИЯ", -56, Y + 10, 74.9, 180, 9, 1); sign("ВРЕМЯ РАБОТЫ 40 СЕКУНД", -41.1, Y + 11, 58, -90, 6, 1, true); lamp("bulb", -58, Y + 12, 58, ORANGE, 1.9, 32, 3); lamp("cage", -75.1, Y + 8, 60, RED, 1.1, 18, 90); litter(g, ch, rng, { shard = 20, shardColor = C(170, 150, 116), paper = 3, puddle = 2 })

	-- подреакторная: крест под нижней плитой, водяные трубы, разорванная шахта, застывшее топливо
	local su = R(Y, B, -40, 0, 40, 90, 34, "dark", "SubReactor", { noPipe = true })
	local Z = 45
	for _, q in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do block(q[1] * 12, Y, Z + q[2] * 12, if q[1] ~= 0 then 16 else 3, 10, if q[2] ~= 0 then 16 else 3, M.Concrete, CONC) end
	pipe(0, Y, Z, 0, Y + 10, Z, 8, CONC, true, M.Concrete)
	local tilt = P(0, Y + 11.6, Z) * CFrame.Angles(0.03, 0, 0.05)
	local plateD = part(g, tilt * CFrame.Angles(0, 0, math.pi / 2), V3(3, 46, 46), M.CorrodedMetal, C(92, 74, 62), true); plateD.Shape = Enum.PartType.Cylinder
	ring(tilt, 22.8, 36, 1.2, 3.6, M.Metal, IRON); ring(tilt * CF(0, 1.8, 0), 20, 32, 0.8, 0.8, M.CorrodedMetal, RUST)
	for ix = -6, 6 do for iz = -6, 6 do -- трубы нижних водяных коммуникаций; в одной четверти всё выплавлено
		local x, z = ix * 3, iz * 3
		local r = math.sqrt(x * x + z * z)
		if r < 6 or r > 19 or math.abs(x) < 2.4 or math.abs(z) < 2.4 or (x > 0 and z < 0) then continue end
		local bend = 1 + rng:NextNumber(-0.3, 0.6)
		pipe(x, Y + 10.4, Z + z, x, Y + 4, Z + z, 0.55, C(112, 92, 76), true); pipe(x, Y + 4, Z + z, x * (1 + 0.1 * bend), Y, Z + z * (1 + 0.1 * bend), 0.55, C(104, 84, 70), true)
	end end
	ring(P(0, Y + 24, Z), 21, 28, 2.4, 20, M.Concrete, C(92, 90, 84), true, { [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [13] = true, [20] = true, [21] = true })
	for k = 0, 27 do local t = k * 2.4; local r = 3 + (k % 7) * 2.3; pipe(math.cos(t) * r, Y + 13, Z + math.sin(t) * r, math.cos(t) * r + rng:NextNumber(-1, 1), Y + rng:NextNumber(20, 33), Z + math.sin(t) * r, 0.8, if k % 3 == 0 then C(64, 54, 48) else C(104, 92, 82), false, M.Metal) end
	glowAt(0, Y + 18, Z, HOT, 2.6, 40, 0.15); glowAt(9, Y + 5, Z - 9, HOT, 2, 26, 0.1)
	for i, q in { { 9, -8, 1.5, 0 }, { 14, -15, 1.3, 0 }, { 10, -10, 1, 1.5 }, { 8, -7, 0.7, 2.8 }, { 20, -20, 0.9, 0 }, { 24, -12, 0.7, 0 } } do furn(g, "Crust", at(q[1], Z + q[2], i * 63, q[4]), { scale = q[3], solid = false, tint = { Slate = CORIUM } }) end
	for i, q in { { 8, -7, 1.2 }, { 11, -10, 0.9 }, { 6.6, -11, 0.7 } } do pipe(q[1], Y + 10.6, Z + q[2], q[1] + 0.6, Y + 1, Z + q[2] - 0.4, q[3] * 1.8, CORIUM, false, M.Slate); pipe(q[1] + 0.3, Y + 10, Z + q[2] - q[3], q[1] + 0.8, Y + 2, Z + q[2] - q[3] - 0.3, 0.16, EMBER, false, M.Neon) end
	for _, q in { { -36, 20, 60, 0.45 }, { 31, 78, 20, 1 }, { -32, 82, 130, 0.8 }, { 30, 12, 200, 0.7 } } do furn(g, "Rubble", at(q[1], q[2], q[3], -0.2), { scale = q[4] * 1.5 }) end
	for _, q in { { -34, 4, 86, -16, 30, 74 }, { 36, 2, 72, 24, 28, 60 } } do pipe(q[1], Y + q[2], q[3], q[4], Y + q[5], q[6], 1.4, RUST, true) end
	down("Military_Exo", 27, Y, 46, 2.1); down("Researcher_Scientist", -28, Y, 50, 0.6); prop(g, "WoodCrateIron", at(-36, 44, 8)); put(g, "Pump", at(-35, 30, 90)); put(g, "FuelRods", at(27, 28, 40), { scale = 0.8 })
	sign("СХЕМА «ОР». НИЖЕ НИЧЕГО НЕТ", 0, Y + 15, 88.3, 180, 10, 1.3, true); sign("БАРБОТЁР", -24, Y + 9.6, 1, 0, 3.4); lamp("bulb", -30, Y + 34, 66, TEAL, 1.6, 40, 14); lamp("bulb", 30, Y + 34, 68, ORANGE, 1.6, 40, 14); lamp("bulb", -28, Y + 34, 16, ORANGE, 1.6, 40, 14); lamp("bulb", 30, Y + 34, 14, TEAL, 1.5, 40, 14); lamp("cage", 39, Y + 11, 54, ORANGE, 1.4, 24, -90); litter(g, su, rng, { rubble = 8, puddle = 5, paper = 2 })
	task.wait()

	-- барботёр: вода, колонны, паросбросные трубы
	local po = R(Y, B, -40, -70, 40, 0, 18, "concrete", "Bubbler", { noPipe = true })
	K.water(-39.2, -69.2, 39.2, -0.8, Y + 0.5, 0.2, C(24, 36, 34))
	K.slab(-39.2, -33, 39.2, -27, Y + 0.7, 0.5, C(84, 84, 78), M.DiamondPlate); K.slab(-27, -27, -21, -0.8, Y + 0.7, 0.5, C(84, 84, 78), M.DiamondPlate); K.slab(10, -62, 16, -33, Y + 0.7, 0.5, C(84, 84, 78), M.DiamondPlate)
	for _, x in { -32, -12, 12, 32 } do for _, z in { -60, -42, -18 } do if (x == 12 and z ~= -18) then continue end; block(x, Y, z, 3, 18, 3, M.Concrete, CONC); block(x, Y, z, 3.5, 1.6, 3.5, M.Concrete, C(64, 62, 56)) end end
	for ix = 0, 8 do for iz = 0, 5 do
		local x, z = -36 + ix * 9, -66 + iz * 11
		if math.abs(z + 30) < 5 or (math.abs(x + 24) < 4 and z > -30) or (math.abs(x - 13) < 4.4 and z < -30) then continue end
		for _, px in { -32, -12, 12, 32 } do for _, pz in { -60, -42, -18 } do if math.abs(x - px) < 3 and math.abs(z - pz) < 3 then x += 4 end end end
		if x > 38 then continue end
		local cut = if rng:NextNumber() < 0.16 then 8 else 0
		pipe(x, Y + 0.3 + cut, z, x, Y + 18, z, 1.5, if (ix + iz) % 4 == 0 then C(120, 84, 62) else C(98, 106, 100), true); pipe(x, Y + 13, z, x, Y + 13.6, z, 2, RUST)
	end end
	down("Drifter_Gasmask", 13, Y + 0.6, -52, 0.3); prop(g, "ArmyCrate", at(13, -58, 14, 0.7)); sign("ПРОБОК НЕТ. КЛАПАН ОТКРЫЛИ ТРОЕ", -24, Y + 11, -68.3, 0, 10, 1.3, true); sign("ПАРОСБРОС", 39, Y + 9.6, -30, -90, 3.4); sign("ПРОБЫ", -39, Y + 9.6, -30, 90, 2.4)
	for _, q in { { -22, -46, TEAL }, { 22, -50, ORANGE }, { -4, -14, TEAL }, { 26, -12, ORANGE } } do lamp("bulb", q[1] :: any, Y + 18, q[2] :: any, q[3] :: any, 1.6, 34, 5) end; litter(g, po, rng, { rubble = 3 })
	task.wait()

	-- паросбросный коридор
	local st = R(Y, B, 40, -44, 56, 110, 13, "concrete", "SteamWay", { noPipe = true })
	pipe(48, Y + 10.4, -43, 48, Y + 10.4, 109, 2.6, C(104, 112, 104), false, M.Metal); for z = -38, 104, 12 do pipe(48, Y + 10.4, z - 0.4, 48, Y + 10.4, z + 0.4, 3.1, RUST); pipe(48, Y + 11.6, z, 48, Y + 13, z, 0.4, IRON) end
	for _, z in { -10, 18, 66, 102 } do put(g, "PipeRun", at(55, z, -90, 5)) end; put(g, "Pump", at(53, -8, -90)); prop(g, "Barrel", at(42.6, 20)); prop(g, "Barrel", at(42.8, 22.8), C(120, 60, 46)); furn(g, "Pallets", at(44, 104, 80)); furn(g, "Rubble", at(52, 24, 30, -0.2), { solid = false }); down("Military_Trooper", 46, Y, 66, 2.6)
	K.hermo(at(55.2, -28, -90), "ТОННЕЛИ · ЯРУС В"); sign("ШЛЮЗ ОТКРЫВАЕТСЯ ПО ЖУРНАЛУ СМЕН", 48, Y + 8, -42.3, 0, 9, 1.1, true); sign("НАСОСНАЯ", 55, Y + 11, 87, -90, 3.4)
	for i, z in { -36, -12, 10, 32, 56, 78, 100 } do lamp("cage", 41.1, Y + 7.6, z, if i == 4 then RED else ORANGE, 1.4, 24, 90) end; litter(g, st, rng, { puddle = 6, rubble = 5, paper = 3 })

	-- «слоновья нога»
	local fo = R(Y, B, 56, 20, 92, 64, 14, "dark", "Foot", { noPipe = true })
	for i, q in { { 76, 42, 1.7, 0 }, { 77, 42, 1.35, 1.6 }, { 76.4, 41.4, 1.05, 3 }, { 77, 42, 0.8, 4.2 }, { 76.6, 42, 0.56, 5.2 }, { 82, 51, 0.8, 0 }, { 70, 34, 0.7, 0 } } do furn(g, "Crust", at(q[1], q[2], i * 51, q[4]), { scale = q[3], solid = i < 4, tint = { Slate = if i % 2 == 0 then CORIUM else C(58, 48, 42) } }) end
	pipe(77, Y + 5, 42, 78, Y + 14, 43, 3.4, CORIUM, true, M.Slate); pipe(75.4, Y + 6, 41.4, 76.6, Y + 14, 42.4, 1.5, C(58, 48, 42), false, M.Slate); pipe(78.8, Y + 5.6, 41.6, 79.4, Y + 14, 42.6, 1.1, C(36, 30, 28), false, M.Slate)
	for k = 0, 8 do local t = k * 0.7; local r = 2 + k % 3; pipe(76.6 + math.cos(t) * r, Y + 5 - r * 0.9, 42 + math.sin(t) * r, 76.6 + math.cos(t + 0.3) * (r + 1.6), Y + 3.6 - r * 0.9, 42 + math.sin(t + 0.3) * (r + 1.6), 0.1, EMBER, false, M.Neon) end
	glowAt(74, Y + 7, 38, HOT, 2.2, 30, 0.15); prop(g, "Detector", at(64, 50, 40)); down("Researcher_Scientist", 64, Y, 36, 2.4)
	sign("ПРИБОР ЗАШКАЛИЛ. УХОДИ", 74, Y + 11, 62.3, 180, 7, 1.1, true); lamp("cage", 57, Y + 9, 54, RED, 1.2, 22, 90); lamp("bulb", 64, Y + 14, 30, ORANGE, 1.4, 26, 4); litter(g, fo, rng, { rubble = 4, paper = 2 })
	task.wait()

	-- насосная
	local pu = R(Y, B, 56, 64, 92, 110, 16, "steel", "MainPumps")
	for i = 0, 1 do local x = 66 + i * 15; pipe(x, Y, 80, x, Y + 2, 80, 10, CONC, true, M.Concrete); pipe(x, Y + 2, 80, x, Y + 7, 80, 7, C(92, 104, 96), true, M.Metal); pipe(x, Y + 7, 80, x, Y + 8, 80, 8, RUST, false); pipe(x, Y + 8, 80, x, Y + 13, 80, 5, C(104, 96, 78), true, M.Metal); ring(P(x, Y + 7.5, 80), 4.2, 14, 0.4, 1.2, M.Metal, IRON); pipe(x, Y + 4.4, 76.6, x, Y + 4.4, 65, 3, C(104, 112, 104), true, M.Metal); pipe(x, Y + 13, 80, x, Y + 16, 80, 1, IRON) end
	put(g, "Console", at(74, 107, 180)); for i = 0, 2 do put(g, "Fusebox", at(91.1, 92 + i * 4.4, -90, 1.8)) end; prop(g, "Barrel", at(88.6, 106)); prop(g, "WoodCrate", at(60, 106, 12)); prop(g, "Transformer", at(88, 72, -90)); down("Military_Trooper", 70, Y, 97, 0.8)
	sign("ГЛАВНЫЕ НАСОСЫ. ОСТАНОВЛЕНЫ 01:23", 74, Y + 12, 108.3, 180, 9, 1.1, true); lamp("bulb", 74, Y + 16, 94, ORANGE, 1.9, 34, 4.4); lamp("cage", 91.1, Y + 9, 84, TEAL, 1.2, 20, -90); litter(g, pu, rng, { puddle = 5, liquid = OIL, rubble = 2 })

	-- стоянка ликвидаторов: свинцовые фартуки, журнал смен
	local ca = R(Y, B, -76, -4, -40, 40, 12, "concrete", "Liquidators")
	for i = 0, 3 do furn(g, "Bed", at(-72.4, 4 + i * 6, 90)) end; for i = 0, 3 do furn(g, "Locker", at(-42, 8 + i * 2.35, -90)) end
	block(-56, Y + 2.7, 18, 9, 0.3, 4, M.Wood, C(122, 96, 70)); for _, s in { -3.6, 3.6 } do block(-56 + s, Y, 18, 0.4, 2.7, 3, M.Metal, IRON) end; den(g, "Bench", at(-56, 14.6)); den(g, "Bench", at(-56, 21.4)); den(g, "Lamp", at(-59, 18, 30, 3), { solid = false }); den(g, "Receiver", at(-53, 18, 180, 3), { solid = false }); furn(g, "Papers", at(-55.6, 17.6, 20, 3), { solid = false })
	for i, ax in { -73, -70, -67, -50, -47, -44 } do pipe(ax, Y + 7.6, 38.9, ax, Y + 7.9, 38.1, 0.2, IRON); block(ax, Y + 3.4, 38.3, 1.9, 4.2, 0.35, M.Metal, if i % 2 == 0 then C(88, 90, 92) else C(104, 104, 100), nil, false) end
	furn(g, "Cabinet", at(-42, 30, -90)); for i = 0, 2 do prop(g, "ArmyCrate", at(-46 + i * 0.4, 1 + i * 3.2, 90 + i * 8)) end; down("Drifter_Grey", -62, Y, 28, 2.9); down("Researcher_Scientist", -48, Y, 25, 0.4)
	sign("НАС БЫЛО СОРОК. СМЕНА 40 СЕКУНД", -58, Y + 9.6, -2.3, 0, 9, 1.1, true); lamp("bulb", -56, Y + 12, 18, WARM, 1.9, 32, 3); lamp("cage", -75, Y + 8, 32, ORANGE, 1.1, 18, 90); litter(g, ca, rng, { paper = 8, puddle = 1, rubble = 2 })

	-- лаборатория проб: горячая камера за стеклом
	local la = R(Y, B, -76, -50, -40, -4, 12, "lab", "Samples")
	K.partX(Y, -76, -40, -34, 12, { { 6, 5 }, { 22, 16, 3, 5 } }, C(150, 150, 134)); K.glass(-54, Y + 3, -34, 16, 5, 0)
	put(g, "LabBench", at(-62, -6.6, 180)); put(g, "Glassware", at(-61, -7, 180, 3.1)); put(g, "LabBench", at(-50, -6.6, 180)); put(g, "Scope", at(-51, -7, 180, 3.1)); put(g, "FumeHood", at(-73.6, -16, 90)); put(g, "FumeHood", at(-73.6, -24, 90)); put(g, "MedCabinet", at(-42, -16, -90)); put(g, "Console", at(-54, -29.6, 0), { scale = 0.8 }); put(g, "Chair", at(-54, -25.6, 190)); put(g, "Bookcase", at(-42.2, -10, -90))
	put(g, "OpTable", at(-56, -42, 90)); furn(g, "Crust", at(-56, -42, 0, 3.6), { scale = 0.34, solid = false, tint = { Slate = CORIUM } }); glowAt(-56, Y + 6, -42, HOT, 1.8, 22, 0.1); put(g, "FuelRods", at(-47, -44, 0), { scale = 0.5 }); put(g, "Shelving", at(-62, -48)); down("Researcher_Scientist", -64, Y, -20, 1.7)
	sign("ГОРЯЧАЯ КАМЕРА", -54, Y + 9.4, -33.2, 0, 4.6, 0.9, true); lamp("tube", -58, Y + 12, -18, COLD, 1.6, 30, 0); litter(g, la, rng, { paper = 7, shard = 16, puddle = 2 })
end
K.well(56, -36, YB, 13, { D(76.6, -20, "z", "steel") }, false, "StairBC")
K.hermo(P(56.8, YB, -28, 90), "ЯРУС Б")
task.wait()

-- ============================================================ Ярус В: тоннели Хора
local C3 = {
	D(76.6, -20, "z", "steel"), D(20, 0, "x", "none", { w = 14, h = 11 }), D(-60, 0, "x", "gate"), D(0, 9, "z", "none", { w = 10, h = 10 }), D(0, 20, "z", "none", { w = 10, h = 10 }), D(-66, 20, "z", "steel"),
	D(-58, 64, "z", "steel"), D(-40, 50, "x", "steel"), D(66, 20, "z", "gate"), D(40, 34, "x", "steel"), D(58, 64, "z", "steel"), D(-40, 88, "x", "gate"), D(40, 80, "x", "steel"),
}
for _, d in C3 do doorway(g, d, YC) end
do
	local Y = YC
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	-- перрон
	local pl = R(Y, C3, 20, -20, 92, 20, 16, "concrete", "Platform", { noPipe = true })
	rails(Y, 20, 91, 0); for _, x in { 32, 50, 84 } do for _, s in { -7.5, 7.5 } do block(x, Y, s, 2, 16, 2, M.Concrete, CONC) end end
	block(44, Y + 1.5, 0, 12, 0.5, 5.4, M.DiamondPlate, C(84, 76, 66)); for _, dx in { -4, 4 } do for _, s in { -1.6, 1.6 } do pipe(44 + dx, Y + 1, s - 0.25, 44 + dx, Y + 1, s + 0.25, 1.5, IRON, false, M.Metal) end end; prop(g, "ArmyCrate", at(40.6, 0, 90, 2)); prop(g, "WoodCrateIron", at(44.4, 0.3, 88, 2)); put(g, "Mainframe", at(47.8, 0, 90, 2), { scale = 0.7 })
	block(90, Y, 0, 1.4, 3, 6, M.CorrodedMetal, RUST); furn(g, "Sandbags", at(28, -13, 90)); furn(g, "Sandbags", at(56, 12, 10)); prop(g, "ArmyCrate", at(87, 16)); prop(g, "ArmyCrate", at(87, 12.6, 8)); prop(g, "Barrel", at(23, 17)); furn(g, "Pallets", at(36, 15.6, 90)); down("Drifter_Gasmask", 62, Y, -8, 1.6)
	sign("ДОРОГА К НЕМУ", 21.7, Y + 12.6, 0, 90, 6, 1.2, true); sign("ОБРАЩЕНИЕ", 66, Y + 11.4, 19, 180, 4); for _, x in { 32, 56, 80 } do lamp("bulb", x, Y + 16, if x == 56 then -5 else 5, if x == 56 then TEAL else ORANGE, 1.7, 32, 4) end; lamp("cage", 76.6, Y + 9.6, -19, ORANGE, 1.2, 18, 0); litter(g, pl, rng, { rubble = 3, paper = 4, puddle = 3 })

	local tu = R(Y, C3, -60, -9, 20, 9, 12, "dark", "Tunnel", { noPipe = true })
	rails(Y, -60, 20, 0); for i, c in { RUBBER, C(92, 42, 34), C(110, 84, 40) } do pipe(-59, Y + 4 + i * 1.2, -8, 19, Y + 4 + i * 1.2, -8, 0.6, c, false, M.Rubber) end; for x = -54, 14, 17 do part(g, P(x, Y + 6, -8.4), V3(0.4, 5.4, 0.9), M.CorrodedMetal, RUST, false) end
	for i, x in { -46, -24, 10 } do lamp("cage", x, Y + 8.6, 8.1, if i == 2 then RED else ORANGE, 1.4, 24, 180) end; for i = 0, 7 do local x = -52 + i * 8.6; if math.abs(x) > 7 then candle(x, Y, 7.4, 0.4 + (i % 3) * 0.3) end end; prop(g, "WoodCrate", at(-54, -6, 10)); furn(g, "Rubble", at(-34, -6.4, 20, -0.2), { solid = false, scale = 0.5 }); sign("ОН ВИДИТ ТЕБЯ СНИЗУ", -22, Y + 9.8, -7.3, 0, 7, 1.1, true); litter(g, tu, rng, { puddle = 5, rubble = 2 })
	R(Y, C3, -10, 9, 10, 20, 12, "dark", "Porch", { noPipe = true }); for _, s in { -1, 1 } do for k = 0, 3 do candle(s * (7.6 + (k % 2) * 0.7), Y, 11.5 + k * 2, 0.5 + (k % 3) * 0.3) end end; glowAt(0, Y + 7, 14.5, ORANGE, 1.4, 18, 0.2)
	task.wait()

	-- зал под Монолитом: проектор, который рисует картинку наверху
	local ca = R(Y, C3, -40, 20, 40, 100, 34, "dark", "UnderStone", { noPipe = true })
	local Z = 62
	pipe(0, Y, Z, 0, Y + 0.8, Z, 34, CONC, true, M.Concrete); pipe(0, Y + 0.8, Z, 0, Y + 1.6, Z, 26, C(84, 82, 76), true, M.Concrete); pipe(0, Y + 1.6, Z, 0, Y + 5, Z, 11, C(84, 92, 86), true, M.Metal); ring(P(0, Y + 5, Z), 5.4, 20, 0.7, 0.9, M.CorrodedMetal, RUST)
	local lens = pipe(0, Y + 5, Z, 0, Y + 5.6, Z, 9, PALE, false, M.Neon); lens.CastShadow = false
	local beam = pipe(0, Y + 5.6, Z, 0, Y + 34, Z, 7, PALE, false, M.Neon); beam.Transparency, beam.CastShadow, beam.CanQuery = 0.9, false, false
	for i, q in { { 12, 7 }, { 19, 6.2 }, { 26, 5.4 } } do ring(P(0, Y + q[1], Z), q[2], 24, 0.9, 1.1, M.Metal, C(150, 104, 66)); local l = pipe(0, Y + q[1] - 0.2, Z, 0, Y + q[1] + 0.2, Z, q[2] * 2 - 1, C(170, 214, 230), false, M.Glass); l.Transparency, l.CastShadow = 0.66, false; if i == 2 then glowAt(0, Y + q[1] + 3, Z, PALE, 2.8, 48, 0.2) end end
	for k = 0, 5 do -- шесть дуг держат линзы
		local t = k * math.pi / 3 + 0.3
		local function q(r: number, h: number): Vector3 return V(math.cos(t) * r, Y + h, Z + math.sin(t) * r) end
		rod(g, q(11.5, 1.6), q(12, 12), 1.1, M.CorrodedMetal, C(92, 76, 64), true); rod(g, q(12, 12), q(9.4, 21), 0.9, M.CorrodedMetal, C(92, 76, 64)); rod(g, q(9.4, 21), q(6, 30), 0.8, M.CorrodedMetal, C(92, 76, 64)); rod(g, q(12, 12), q(7.4, 12), 0.5, M.Metal, IRON); rod(g, q(10, 19), q(6.6, 19), 0.5, M.Metal, IRON); rod(g, q(7.5, 26), q(5.8, 26), 0.5, M.Metal, IRON)
		rod(g, q(16, 1), q(5.6, 3.4), 0.6, M.Rubber, RUBBER)
	end
	ring(P(0, Y + 33, Z), 7, 24, 2, 2, M.CorrodedMetal, RUST); glowAt(0, Y + 8, Z, PALE, 2.4, 40, 0.2)
	for k = 0, 4 do local t = math.pi * 1.5 + (k - 2) * 0.5 + math.pi; local cf = P(math.cos(t) * 24, Y, Z + math.sin(t) * 24); put(g, "Mainframe", CFrame.lookAt(cf.Position, V(0, Y, Z)) * yaw(180)) end
	put(g, "Console", at(0, 48, 180)); for row = 0, 2 do for k = -4, 4 do -- коврики в три ряда лицом к столбу
		local t = -math.pi / 2 + k * 0.19
		local r = 20 + row * 5
		if math.abs(k) < 1 or (row == 0 and math.abs(k) == 1) then continue end
		local x, z = math.cos(t) * r, Z + math.sin(t) * r
		if z < 23 then continue end
		local cf = CFrame.lookAt(V(x, Y + 0.06, z), V(0, Y + 0.06, Z)); part(g, cf, V3(2.4, 0.12, 4), M.Fabric, if (k + row) % 2 == 0 then C(108, 38, 30) else C(92, 74, 40), false); if (k * 3 + row) % 2 == 0 then candle(x + 1.7, Y, z, 0.5) end
	end end
	for _, q in { { -33, 92 }, { 33, 92 }, { -33, 27 }, { 33, 27 } } do put(g, "Monolith", at(q[1], q[2], q[1] * 3), { scale = 0.5 }); glowAt(q[1] * 0.92, Y + 6, q[2] + (if q[2] > 60 then -3 else 3), PALE, 1.5, 22, 0.15) end
	down("Military_Trooper", -24, Y, 74, 1); down("Drifter_Gasmask", 25, Y, 52, 2.8); sign("НЕ КАМЕНЬ", 0, Y + 14, 98.3, 180, 6, 1.6, true); for _, q in { { -28, 62 }, { 28, 70 } } do lamp("bulb", q[1], Y + 34, q[2], ORANGE, 1.4, 38, 15) end; litter(g, ca, rng, { rubble = 5, paper = 4, puddle = 3 })
	task.wait()

	-- кельи
	local ce = R(Y, C3, -92, 20, -40, 64, 11, "dark", "Cells", { noPipe = true })
	K.partZ(Y, -76, 20, 64, 11, { { 5.5, 4.6 }, { 16.5, 4.6 }, { 27.5, 4.6 }, { 38.5, 4.6 } }, C(104, 100, 90), M.Concrete); for _, z in { 31, 42, 53 } do K.partX(Y, -92, -76, z, 11, {}, C(104, 100, 90), M.Concrete) end
	for i = 0, 3 do local z = 25.5 + i * 11; furn(g, "Mattress", at(-88, z - 2, 90 + i * 8)); part(g, P(-91.1, Y + 6, z), V3(0.1, 3, 3), M.Fabric, if i % 2 == 0 then C(88, 34, 30) else C(54, 70, 74), false); for k = 0, 2 do candle(-90 + k * 0.7, Y, z + 3 + k * 0.5, 0.4 + k * 0.2) end; if i % 2 == 1 then glowAt(-87, Y + 3, z + 2, ORANGE, 1.1, 14, 0.25) end end
	block(-58, Y + 2.7, 42, 14, 0.3, 4, M.Wood, C(122, 96, 70)); for _, s in { -5.6, 5.6 } do block(-58 + s, Y, 42, 0.4, 2.7, 3, M.Metal, IRON) end; den(g, "Bench", at(-61, 38.6)); den(g, "Bench", at(-54, 38.6)); den(g, "Bench", at(-61, 45.4)); den(g, "Bench", at(-54, 45.4)); for k = 0, 3 do pipe(-62 + k * 2.7, Y + 3, 41.4 + k % 2, -62 + k * 2.7, Y + 3.2, 41.4 + k % 2, 1, C(150, 152, 146), false, M.Metal) end
	furn(g, "StoveFront", at(-48, 22, 0), { scale = 1.6 }); furn(g, "Cabinet", at(-43, 60, -90)); sign("ТИШЕ. ОН ГОВОРИТ", -58, Y + 9, 62.3, 180, 5, 1, true); lamp("bulb", -58, Y + 11, 34, WARM, 1.7, 28, 2.6); lamp("bulb", -56, Y + 11, 54, ORANGE, 1.5, 26, 2.6); litter(g, ce, rng, { paper = 5, puddle = 2, rubble = 1 })

	-- арсенал
	local ar = R(Y, C3, -92, -20, -60, 20, 12, "steel", "Arsenal")
	for i = 0, 3 do furn(g, "Rack", at(-90.6, -14 + i * 7.6, 90)) end; for i = 0, 2 do prop(g, "ArmyCrate", at(-86 + i * 5, -17, i * 7)); prop(g, "WoodCrateIron", at(-84 + i * 5, 17, i * 9)) end; prop(g, "ArmyCrate", at(-82, -16.4, 20, 2.3)); block(-76, Y + 2.6, 0, 10, 0.3, 4, M.Metal, IRON); for _, s in { -4, 4 } do block(-76 + s, Y, 0, 0.4, 2.6, 3, M.Metal, RUST) end
	sign("ПАТРОНЫ НЕ СЧИТАТЬ", -61.7, Y + 9.8, 11, -90, 5, 1, true); lamp("bulb", -76, Y + 12, 0, ORANGE, 1.9, 32, 3); litter(g, ar, rng, { paper = 2, puddle = 2 })

	-- склад груза
	local cg = R(Y, C3, -92, 64, -40, 104, 16, "concrete", "Cargo")
	for i = 0, 2 do for k = 0, 2 do if i == 2 and k == 0 then continue end; local x, z = -86 + i * 9, 78 + k * 9; prop(g, if (i + k) % 2 == 0 then "ArmyCrate" else "WoodCrateIron", at(x, z, i * 4 - k * 6)); prop(g, if (i + k) % 3 == 0 then "WoodCrate" else "ArmyCrate", at(x + 0.3, z, k * 9, 2.3)); prop(g, "WoodCrate", at(x + 3.4, z + 0.4, 6)) end end
	vat(g, at(-52, 73, 0), nil, nil, 0.9); furn(g, "Pallets", at(-46, 100, 10)); furn(g, "Pallets", at(-54, 99, 90)); prop(g, "Barrel", at(-43, 68)); for z = 70, 98, 9 do pipe(-91, Y + 14, z, -41, Y + 14, z, 0.9, RUST) end; pipe(-66, Y + 13, 71, -66, Y + 13, 97, 1.2, C(178, 144, 50), false, M.Metal); pipe(-66, Y + 13, 84, -66, Y + 7, 84, 0.3, IRON)
	sign("ДЛЯ ПУЛЬТА", -42.3, Y + 11.6, 88, -90, 3.6); lamp("bulb", -70, Y + 16, 76, ORANGE, 1.8, 34, 4); lamp("bulb", -52, Y + 16, 92, TEAL, 1.5, 30, 4); litter(g, cg, rng, { rubble = 3, paper = 4, puddle = 2 })

	-- зал обращения: койки, приборы, кресло
	local co = R(Y, C3, 40, 20, 92, 64, 13, "tile", "Conversion")
	for i = 0, 3 do put(g, "OpTable", at(50 + i * 10, 54, 0)); if i % 2 == 0 then put(g, "OpLamp", at(50 + i * 10, 54, 0, 9.4)); glowAt(50 + i * 10, Y + 9, 54, COLD, 1.5, 18) end; put(g, "Mainframe", at(50 + i * 10, 62, 180), { scale = 0.9 }) end
	body(g, "NPCModels", "Drifter_Grey", at(60, 54, 0, 4) * CFrame.Angles(-math.pi / 2, 0, 0)); put(g, "BrainRig", at(82, 34, 0), { scale = 0.6 }); put(g, "Console", at(72, 34, 90), { scale = 0.9 }); put(g, "MedCabinet", at(90, 46, -90)); put(g, "MedCabinet", at(90, 50.4, -90)); put(g, "Gurney", at(50, 42, 80)); put(g, "Shelving", at(50, 22)); down("Researcher_Scientist", 57, Y, 32, 0.9)
	sign("ТЫ ПРИШЁЛ САМ", 78, Y + 10.6, 21.1, 0, 5, 1, true); lamp("bulb", 56, Y + 13, 38, TEAL, 1.6, 30, 3.4); lamp("bulb", 80, Y + 13, 42, ORANGE, 1.5, 30, 3.4); litter(g, co, rng, { shard = 14, paper = 5, puddle = 3, liquid = C(52, 20, 16) })

	local li = R(Y, C3, 40, 64, 76, 96, 13, "concrete", "LiftHall")
	K.lift(at(58, 95.1, 180), "КЛЕТЬ · ЩИТОВАЯ"); put(g, "Generator", at(69, 72, 0)); prop(g, "Barrel", at(73, 92)); prop(g, "WoodCrate", at(43, 92, 12)); furn(g, "Spool", at(44, 69, 20)); lamp("bulb", 56, Y + 13, 80, ORANGE, 1.9, 30, 3.2); litter(g, li, rng, { puddle = 3, liquid = OIL, paper = 2 })
end
K.lift(P(60.9, YA, 59, 90), "КЛЕТЬ · ЯРУС В", true)
task.wait()

-- ============================================================ Метки
region("Region_SilentReactorInterior", -110, 100, -1574, -1354, YC - 5, YA + 62)
shift("SilentReactorInterior", "Shelter_SilentReactorInterior", CF(-4, (YC + YA) / 2 + 27, -1464), V3(208, 146, 222))
K.lever("Quest_reactor_log", P(-55.6, YB + 3.6, 17.6), "read_liquidator_log", QUEST, "Журнал смен", "Прочесть")
K.lever("Quest_reactor_source", P(0, YC + 3.9, 47.6), "see_monolith_source", QUEST, "Источник картинки", "Осмотреть")
mutant("SilentReactorInterior", "reactor_gnawers_01", "MutantSpawn_ReactorBubbler", OX + 2, YB + 0.7, OZ - 30, "Gnawer", 3, 14, 5, 600)
mutant("SilentReactorInterior", "reactor_crawlers_01", "MutantSpawn_ReactorSub", OX - 30, YB, OZ + 70, "Crawler", 2, 12, 5, 600)
mutant("SilentReactorInterior", "reactor_shade_01", "MutantSpawn_ReactorSteam", OX + 48, YB, OZ + 92, "Shade", 1, 10, 5, 600)
for i, q in { { -50, YB, 30 }, { 62, YB, 100 } } do
	copy(G, "NpcSpawn_WellLost1", "NpcSpawn_ReactorLost" .. tostring(i), P(q[1], q[2] + 2, q[3]), { SpawnId = "reactor_lost_0" .. tostring(i), RegionId = ID, Count = 1, PatrolRadius = 5, DangerTier = 5 })
end
for i, q in { { 54, 8, 2 }, { -24, 44, 2 }, { -52, 54, 1 }, { 52, 76, 1 } } do
	copy(G, "NpcSpawn_ReactorChoir", "NpcSpawn_ReactorDeep" .. tostring(i), P(q[1], YC + 1, q[2]), { SpawnId = "reactor_choir_0" .. tostring(i + 1), RegionId = ID, Count = q[3], PatrolRadius = 6, RespawnSeconds = 900 })
end
copy(G, "Anomaly_fac_burner_01", "Anomaly_reactor_burner_01", P(14, YB + 2.2, 28), { AnomalyId = "reactor_burner_01", RegionId = ID, Radius = 5, Damage = 26, ArtifactSpawnChance = 0.5, ArtifactTier = 5 })
copy(G, "Anomaly_fac_burner_01", "Anomaly_reactor_burner_02", P(70, YB + 2.2, 36), { AnomalyId = "reactor_burner_02", RegionId = ID, Radius = 5, Damage = 26, ArtifactSpawnChance = 0.6, ArtifactTier = 5 })
copy(G, "Anomaly_vil_acid_01", "Anomaly_reactor_acid_01", P(22, YB + 2.2, -50), { AnomalyId = "reactor_acid_01", RegionId = ID, Radius = 5, Damage = 24, ArtifactSpawnChance = 0.5, ArtifactTier = 4 })
copy(G, "Anomaly_well_psi_01", "Anomaly_reactor_psi_01", P(-28, YC + 2.2, 82), { AnomalyId = "reactor_psi_01", RegionId = ID, Radius = 6, Damage = 14, ArtifactSpawnChance = 0.5, ArtifactTier = 5 })
K.box("Loot_reactor_shift", P(-72, YB, 34, 90), "reactor_shift_01", "Сундук смены", "factory_industrial", 5)
K.box("Loot_reactor_samples", P(-44, YB, -47, 0), "reactor_samples_01", "Контейнер с пробами", "lab_classified", 5)
K.box("Loot_reactor_pumps", P(89, YB, 67, -90), "reactor_pumps_01", "Ящик насосной", "factory_industrial", 4)
K.box("Loot_reactor_arsenal", P(-64, YC, -16, -90), "reactor_arsenal_01", "Оружейный ящик Хора", "military_armory", 5)
K.box("Loot_reactor_cargo", P(-88, YC, 100, 90), "reactor_cargo_01", "Груз для пульта", "military_armory", 5)
K.box("Loot_reactor_conversion", P(88, YC, 60, 180), "reactor_conversion_01", "Шкаф врача", "lab_classified", 5)
local CODE, CAGE = "Шлюз заперт кодом смены. Его записывали в журнал, а журнал остался на стоянке ликвидаторов", "Клеть стоит внизу. Сначала посмотрите, что Хор прячет под камнем"
K.gate("Portal_ReactorGateOuter", "Открыть", "Тоннели Хора", "portal_reactor_gate_outer", "portal_reactor_gate_inner", P(54, YB + 5, -28), V3(1, 9, 8), P(48, YB + 3.6, -28, 90), "read_liquidator_log", CODE)
K.gate("Portal_ReactorGateInner", "Открыть", "Ярус Б", "portal_reactor_gate_inner", "portal_reactor_gate_outer", P(58, YB + 5, -28), V3(1, 9, 8), P(60.4, YB + 3.6, -28, -90), "read_liquidator_log", CODE)
K.gate("Portal_ReactorLiftLow", "Подняться", "Щитовая", "portal_reactor_lift_low", "portal_reactor_lift_top", P(58, YC + 4.4, 94), V3(7, 8.4, 1.4), P(58, YC + 3.6, 87, 0), "see_monolith_source", CAGE)
K.gate("Portal_ReactorLiftTop", "Спуститься", "Тоннели Хора", "portal_reactor_lift_top", "portal_reactor_lift_low", P(62, YA + 4.4, 59), V3(1.4, 8.4, 7), P(67, YA + 3.6, 59, -90), "see_monolith_source", CAGE)
return ("Под реактором: новая площадь %d, деталей %d"):format(K.area, #g:GetDescendants())
