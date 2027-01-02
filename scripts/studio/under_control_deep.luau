-- ART:under_control_deep
-- Пульт О-Сознания, ярусы Б и В (подземелья больше в 3 раза, решение владельца 02.01.2027). Верхний ярус ставит under_control.luau.
-- Б (-174): шлюз, подготовка, зал запасных капсул с пустой восьмой, питание капсул, личные дела, зал совета, караульная.
-- В (-214): проходная, машинный зал с барабаном памяти, охлаждение, операторы, клеть прямо к пульту.
-- Запуск: Edit, world_kit + lab_kit + этот скрипт, после under_control.luau и hatches.luau. Можно повторять.
local ID, QUEST = "choir_control", "side_control_room"
local OX, OZ = 180, -1420
local K = deepKit("ChoirControl", ID, OX, OZ)
local g, G, P, D, R, lamp, sign, pipe, block = K.g, K.G, K.P, K.D, K.R, K.lamp, K.sign, K.pipe, K.block
local A = WORLD.Regions.ChoirControl.Architecture
local YA, YB, YC = -134.2, -174.2, -214.2
local rng = Random.new(8)
local RUST, IRON, CONC, RUBBER, OIL = C(112, 84, 64), C(74, 78, 74), C(104, 102, 94), C(34, 34, 32), C(24, 20, 16)
local PALE, BREW = C(140, 214, 220), C(96, 150, 130)
local function down(folder: string, x: number, y: number, z: number, turn: number) body(g, "NPCModels", folder, P(x, y + 0.9, z) * CFrame.Angles(-math.pi / 2, 0, turn)) end
local function V(x: number, y: number, z: number): Vector3 return P(x, y, z).Position end
local function ring(cf: CFrame, r: number, n: number, w: number, h: number, mat: Enum.Material, color: Color3, solid: boolean?)
	for k = 0, n - 1 do part(g, cf * CFrame.Angles(0, k * 2 * math.pi / n, 0) * CF(r, 0, 0), V3(w, h, 2 * (r + w / 2) * math.tan(math.pi / n) + 0.04), mat, color, solid == true) end
end
local function glowAt(x: number, y: number, z: number, color: Color3, b: number, range: number, flick: number?) local s = part(g, P(x, y, z), V3(0.3, 0.3, 0.3), M.Neon, color, false); s.Transparency = 1; light(s, color, b, range, flick) end

-- ============================================================ Ярус А: дверь в дизельной
do
	for _, n in { "Power", "PowerTop" } do local old = A:FindFirstChild(n); if old then old:Destroy() end end
	local S = { D(28, -24, "x", "steel"), D(58, -14, "x", "steel") }
	room(g, YA, S, OX + 28, OZ - 42, OX + 58, OZ - 8, 13, "steel", { name = "PowerTop" })
	doorway(g, S[2], YA)
	sign("РЕЗЕРВ", 56.8, YA + 9.3, -14, -90, 2.6, 0.8); lamp("cage", 57, YA + 7, -19, RED, 1.3, 18, -90)
end
K.well(58, -22, YA, 12, { D(58, -14, "x", "steel", { up = 40 }), D(82, -14, "x", "steel") }, false, "StairAB")
task.wait()

-- ============================================================ Ярус Б
local B = {
	D(82, -14, "x", "steel"), D(96, -30, "z", "gate"), D(50, -46, "x", "gate"), D(10, -34, "z", "gate"), D(-30, -50, "x", "steel"),
	D(-50, -34, "z", "steel"), D(-30, -16, "x", "steel"), D(-6, -2, "z", "steel"),
}
for _, d in B do doorway(g, d, YB) end
do
	local Y = YB
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	local lo = R(Y, B, 82, -30, 110, 2, 12, "dark", "Vestibule")
	furn(g, "Sandbags", at(90, -6, 90)); furn(g, "Sandbags", at(101, -22, 6)); put(g, "Mainframe", at(107.6, -10, -90)); put(g, "Mainframe", at(107.6, -14.6, -90)); prop(g, "ArmyCrate", at(106, -1)); prop(g, "ArmyCrate", at(102, -0.8, 8)); down("Military_Trooper", 97, Y, -12, 0.8)
	sign("ЯРУС Б · РЕЗЕРВ ТЕЛ", 96, Y + 10.4, -28.3, 0, 7, 1); sign("ГОВОРИТЕ ТИШЕ, ОНИ СЛЫШАТ", 96, Y + 8, 0.3, 180, 8, 1, true); lamp("bulb", 96, Y + 12, -14, TEAL, 1.8, 30, 3); lamp("cage", 83, Y + 8, -24, RED, 1.1, 18, 90); litter(g, lo, rng, { paper = 3, puddle = 2, rubble = 1 })

	-- подготовка: здесь человека укладывают в капсулу
	local pr = R(Y, B, 50, -62, 110, -30, 13, "lab", "Preparation")
	for i = 0, 2 do put(g, "OpTable", at(64 + i * 12, -50, 90)); if i ~= 1 then put(g, "OpLamp", at(64 + i * 12, -50, 0, 9.4)); glowAt(64 + i * 12, Y + 9, -50, COLD, 1.6, 20) end; put(g, "Mainframe", at(64 + i * 12, -59.6), { scale = 0.9 }) end
	body(g, "NPCModels", "Drifter_Grey", at(76, -50, 90, 4) * CFrame.Angles(-math.pi / 2, 0, 0)); put(g, "MedCabinet", at(70, -32, 180)); put(g, "MedCabinet", at(74.4, -32, 180)); put(g, "LabBench", at(60, -32.4, 180)); put(g, "Glassware", at(61, -32.8, 180, 3.1)); put(g, "Shelving", at(108, -40, -90)); put(g, "FumeHood", at(107.4, -52, -90)); put(g, "Gurney", at(96, -46, 30)); vat(g, at(100, -56, 180), nil, nil, 0.9); put(g, "Scope", at(58.6, -32.8, 180, 3.1)); down("Researcher_Scientist", 84, Y, -40, 2.2)
	sign("ИМЯ ОСТАВЬТЕ ЗДЕСЬ", 82, Y + 10.4, -60.9, 0, 6, 1, true); sign("КАПСУЛЫ", 51, Y + 11, -46, 90, 3.4); lamp("tube", 70, Y + 13, -40, COLD, 1.4, 28, 0); lamp("bulb", 96, Y + 13, -42, WARM, 1.5, 28, 3.2); litter(g, pr, rng, { paper = 7, shard = 14, puddle = 3, liquid = C(50, 22, 18) })
	task.wait()

	-- зал запасных капсул
	local ca = R(Y, B, -30, -90, 50, -34, 22, "dark", "Spares", { noPipe = true })
	local WHO = { "Military_Trooper", "Drifter_Grey", "Researcher_Scientist", "Drifter_Gasmask", "Military_Trooper", "Drifter_Gasmask", "Researcher_Scientist", "", "x", "Drifter_Grey" }
	for r = 0, 1 do for i = 0, 4 do
		if r == 1 and i == 2 then continue end -- проход к восьмой
		local x, z, who = -20 + i * 15, -50 - r * 15, WHO[r * 5 + i + 1]
		local cf = at(x, z, if r == 0 then 0 else 180)
		if who == "x" then put(g, "VatBroken", cf) else vat(g, cf, if who == "" then nil else who, C(150, 170, 150), 0.95) end
		if who ~= "x" then pipe(x, Y + 13, z, x, Y + 22, z, 0.9, IRON); glowAt(x, Y + 9, z + (if r == 0 then 4 else -4), BREW, 0.9, 14) end
		sign("РЕЗЕРВ " .. tostring(9 + r * 5 + i), x, Y + 1.3, z + (if r == 0 then 4.4 else -4.4), if r == 0 then 0 else 180, 2.6, 0.7)
	end end
	for _, z in { -50, -65 } do pipe(-29, Y + 18, z, 49, Y + 18, z, 1.6, RUST); pipe(-29, Y + 18, z + 1.6, 49, Y + 18, z + 1.6, 0.7, C(150, 48, 36)) end
	-- восьмая: на возвышении, пустая и чистая
	pipe(10, Y, -81, 10, Y + 0.7, -81, 15, CONC, true, M.Concrete); ring(P(10, Y + 0.74, -81), 7, 28, 0.5, 0.1, M.SmoothPlastic, C(178, 144, 50)); vat(g, at(10, -82, 0, 0.7), nil, nil, 1.1); glowAt(10, Y + 10, -73.6, PALE, 2.2, 34, 0.1); sign("№ 8", 10, Y + 2.2, -76.3, 0, 2.6, 1); for _, s in { -1, 1 } do put(g, "Mainframe", at(10 + s * 11, -87.6)); put(g, "Mainframe", at(10 + s * 15.6, -87.6)); pipe(10 + s * 5, Y + 0.3, -82, 10 + s * 9, Y + 0.3, -86, 0.6, RUBBER, false, M.Rubber) end
	put(g, "Console", at(-22, -84, 30), { scale = 0.9 }); down("Drifter_Gasmask", 24, Y, -74, 1.4); down("Researcher_Scientist", -12, Y, -75, 2.8)
	sign("СЕМЕРО ГОВОРЯТ. ВОСЬМОГО ЖДУТ", 26, Y + 13, -88.2, 0, 11, 1.5, true); sign("ПИТАНИЕ", 10, Y + 11, -35.1, 180, 3.2); sign("ЛИЧНЫЕ ДЕЛА", -28.9, Y + 9.6, -50, 90, 3.8)
	for _, q in { { -14, -42, TEAL }, { 34, -42, TEAL }, { -18, -76, ORANGE }, { 38, -76, ORANGE } } do lamp("bulb", q[1] :: any, Y + 22, q[2] :: any, q[3] :: any, 1.5, 32, 7) end; litter(g, ca, rng, { puddle = 9, liquid = C(50, 72, 60), shard = 20, rubble = 3, paper = 2 })
	task.wait()

	-- питание капсул: баки с раствором
	local fe = R(Y, B, -30, -34, 50, -2, 15, "steel", "Feeding")
	for i = 0, 4 do local x = -18 + i * 14 + (if i >= 2 then 6 else 0); if x > 44 then continue end; pipe(x, Y, -24, x, Y + 1, -24, 8.4, CONC, true, M.Concrete); pipe(x, Y + 1, -24, x, Y + 10, -24, 7, if i == 1 then C(112, 92, 72) else C(92, 110, 106), true, M.Metal); for _, v in { 2, 5.4, 9 } do pipe(x, Y + v, -24, x, Y + v + 0.4, -24, 7.5, RUST) end; pipe(x, Y + 10, -24, x, Y + 15, -24, 1.4, C(104, 112, 104)); local eye = pipe(x, Y + 3, -20.7, x, Y + 7, -20.7, 0.9, BREW, false, M.Neon); eye.Transparency, eye.CastShadow = 0.25, false; glowAt(x, Y + 5, -18.6, BREW, 1.2, 14) end
	pipe(-29, Y + 12.4, -18, 49, Y + 12.4, -18, 1.8, RUST); put(g, "Pump", at(28, -6, 180)); put(g, "Pump", at(40, -6, 180)); put(g, "Fusebox", at(49.1, -24, -90, 1.8)); prop(g, "Barrel", at(46, -5)); prop(g, "Barrel", at(-20, -5.4)); prop(g, "WoodCrateIron", at(12, -5, 8)); down("Researcher_Scientist", 5, Y, -12, 0.4)
	sign("ДОЛИВАТЬ КАЖДЫЙ ЧАС", 20, Y + 10.6, -2.9, 180, 6, 1, true); sign("КАРАУЛ", -6, Y + 9.6, -2.9, 180, 2.8); sign("СОВЕТ", -28.9, Y + 9.6, -16, 90, 2.6); lamp("bulb", -14, Y + 15, -10, ORANGE, 1.7, 30, 4); lamp("bulb", 26, Y + 15, -12, TEAL, 1.7, 30, 4); litter(g, fe, rng, { puddle = 7, liquid = C(50, 72, 60), rubble = 2 })

	-- личные дела
	local ar = R(Y, B, -70, -70, -30, -34, 11, "office", "Records")
	for i = 0, 5 do put(g, "Bookcase", at(-66 + i * 5.3, -68.2)) end; for i = 0, 1 do put(g, "Bookcase", at(-62 + i * 5.3, -57)); put(g, "Bookcase", at(-62 + i * 5.3, -55.4, 180)) end; for i = 0, 6 do put(g, "Files", at(-68.6, -62 + i * 2, 90)) end; put(g, "Office", at(-42, -42, 180)); put(g, "Chair", at(-42, -45.4, 10)); furn(g, "Papers", at(-41, -42, 30, 3), { solid = false }); put(g, "Safe", at(-32.4, -62, -90)); down("Researcher_Scientist", -50, Y, -48, 0.9)
	sign("БЫЛИ ЛЮДИ", -50, Y + 9.4, -35, 180, 4, 1, true); lamp("bulb", -46, Y + 11, -48, WARM, 1.8, 30, 2.6); litter(g, ar, rng, { paper = 13, rubble = 1 })

	-- зал совета: круглый стол, восемь мест
	local so = R(Y, B, -70, -34, -30, 2, 12, "office", "Council")
	pipe(-50, Y + 2.9, -15, -50, Y + 3.3, -15, 12, C(96, 70, 50), true, M.Wood); pipe(-50, Y, -15, -50, Y + 2.9, -15, 3, C(74, 54, 40), true, M.Wood); ring(P(-50, Y + 3.1, -15), 6, 28, 0.3, 0.5, M.Metal, C(120, 96, 60))
	for k = 0, 7 do
		local t = k * math.pi / 4 + math.pi / 8
		local x, z = -50 + math.cos(t) * 8.4, -15 + math.sin(t) * 8.4
		put(g, "Chair", if k == 5 then P(x, Y, z) * CFrame.Angles(0, 1.1, 0) * CF(0, 0, 1.4) else CFrame.lookAt(V(x, Y, z), V(-50, Y, -15)) * yaw(180))
		part(g, P(-50 + math.cos(t) * 4.9, Y + 3.34, -15 + math.sin(t) * 4.9) * CFrame.Angles(0, -t, 0), V3(1, 0.06, 1.5), M.SmoothPlastic, if k == 5 then C(196, 186, 160) else C(112, 102, 84), false)
		if k ~= 5 then pipe(-50 + math.cos(t + 0.2) * 4.4, Y + 3.3, -15 + math.sin(t + 0.2) * 4.4, -50 + math.cos(t + 0.2) * 4.4, Y + 3.8, -15 + math.sin(t + 0.2) * 4.4, 0.4, C(170, 176, 170), false, M.Glass) end
	end
	put(g, "Blackboard", at(-50, 0.9, 180, 4)); put(g, "Bookcase", at(-68, -26, 90)); put(g, "Bookcase", at(-68, -8, 90)); den(g, "Receiver", at(-50, -15, 40, 3.3), { solid = false })
	sign("РЕШЕНО ЕДИНОГЛАСНО", -50, Y + 9.6, -33, 0, 6, 1, true); lamp("bulb", -50, Y + 12, -15, WARM, 2.1, 30, 3); lamp("cage", -69.1, Y + 8, -17, TEAL, 1, 18, 90); litter(g, so, rng, { paper = 6, puddle = 1 })
	task.wait()

	-- караульная
	local gu = R(Y, B, -30, -2, 20, 30, 12, "concrete", "Guard")
	for i = 0, 2 do furn(g, "Bed", at(-26 + i * 5.4, 25)) end; furn(g, "Rack", at(2, 27.8, 180)); for i = 0, 3 do furn(g, "Locker", at(-28, 4 + i * 2.35, 90)) end; den(g, "Bench", at(-14, 12)); block(-14, Y + 2.7, 15.6, 8, 0.3, 3.4, M.Wood, C(122, 96, 70)); for _, s in { -3, 3 } do block(-14 + s, Y, 15.6, 0.4, 2.7, 2.6, M.Metal, IRON) end; furn(g, "Sandbags", at(8, 20, 80)); prop(g, "ArmyCrate", at(16, 25)); prop(g, "ArmyCrate", at(12, 25.4, 9)); down("Military_Exo", 4, Y, 8, 2.5)
	K.hermo(at(19.2, 12, -90), "МАШИННЫЙ ЗАЛ · ЯРУС В"); sign("ПРОПУСКАТЬ ТОЛЬКО СВОИХ", -6, Y + 9.6, 28.3, 180, 7, 1, true); lamp("bulb", -8, Y + 12, 12, ORANGE, 1.9, 34, 3); lamp("cage", 19, Y + 11, 12, RED, 1.4, 18, -90); lamp("bulb", 11, Y + 12, 12, WARM, 1.5, 22, 2.4); litter(g, gu, rng, { paper = 4, puddle = 2, rubble = 2 })
end
K.well(20, 4, YB, 12, { D(44, 12, "x", "steel") }, false, "StairBC")
K.hermo(P(20.8, YB, 12, 90), "ЯРУС Б")
task.wait()

-- ============================================================ Ярус В
local C3 = { D(44, 12, "x", "steel"), D(56, -10, "z", "gate"), D(-30, -57, "x", "steel"), D(-30, -26, "x", "steel"), D(-15, -10, "z", "gate") }
for _, d in C3 do doorway(g, d, YC) end
do
	local Y = YC
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	local en = R(Y, C3, 44, -10, 76, 34, 12, "dark", "Passage")
	for i, c in { RUBBER, C(92, 42, 34), C(110, 84, 40), RUBBER } do pipe(75, Y + 2 + i * 1.3, -9, 75, Y + 2 + i * 1.3, 33, 0.7, c, false, M.Rubber) end; furn(g, "Sandbags", at(66, 2, 0)); put(g, "Mainframe", at(50, 31.6, 180)); put(g, "Mainframe", at(54.6, 31.6, 180)); put(g, "Mainframe", at(59.2, 31.6, 180)); prop(g, "WoodCrateIron", at(71, 29, 10)); prop(g, "Barrel", at(46.6, 27)); down("Drifter_Gasmask", 64, Y, 14, 1.9)
	sign("ЯРУС В · МАШИННЫЙ ЗАЛ", 56, Y + 10.8, -8.3, 0, 7, 1); lamp("bulb", 60, Y + 12, 16, TEAL, 1.8, 32, 3); lamp("cage", 45, Y + 8, 22, RED, 1.1, 18, 90); litter(g, en, rng, { paper = 4, rubble = 2, puddle = 2 })

	-- машинный зал: барабан памяти, семь линий к пульту и восьмая
	local ma = R(Y, C3, -30, -70, 66, -10, 30, "dark", "MachineHall", { noPipe = true })
	local X, Z = 18, -42
	pipe(X, Y, Z, X, Y + 1, Z, 26, CONC, true, M.Concrete); ring(P(X, Y + 1.04, Z), 12.4, 32, 0.6, 0.1, M.SmoothPlastic, C(178, 144, 50)); pipe(X, Y + 1, Z, X, Y + 3, Z, 14, C(84, 92, 86), true, M.Metal)
	pipe(X, Y + 3, Z, X, Y + 21, Z, 10.4, C(120, 92, 68), true, M.Metal); for v = 0, 8 do ring(P(X, Y + 4 + v * 2, Z), 5.3, 28, 0.5, 0.7, M.Metal, if v % 3 == 1 then C(168, 98, 58) else C(70, 72, 68)) end
	for k = 0, 7 do -- восемь стоек считывания, на каждой огонёк линии
		local t = k * math.pi / 4 + math.pi / 8
		local x, z = X + math.cos(t) * 8, Z + math.sin(t) * 8
		local cf = CFrame.lookAt(V(x, Y + 11, z), V(X, Y + 11, Z))
		part(g, cf, V3(1.8, 20, 1.4), M.CorrodedMetal, C(84, 76, 68), true)
		for v = 0, 5 do part(g, cf * CF(0, -7 + v * 3, -1.1), V3(1, 0.8, 1.6), M.Metal, IRON, false) end
		local lit = k ~= 6
		part(g, cf * CF(0, -5, 0.74), V3(0.9, 3.4, 0.1), M.Neon, if lit then PALE else C(70, 24, 18), false)
		part(g, cf * CF(0, -7.6, 0.74), V3(1.4, 1, 0.1), M.SmoothPlastic, C(150, 132, 74), false)
		pipe(x, Y + 21, z, x, Y + 30, z, 0.8, if lit then C(44, 42, 40) else C(110, 84, 40), false, M.Rubber)
	end
	ring(P(X, Y + 21.6, Z), 8, 24, 1.8, 1, M.CorrodedMetal, RUST); pipe(X, Y + 21, Z, X, Y + 30, Z, 3.4, C(104, 112, 104), false, M.Metal); glowAt(X, Y + 13, Z + 11, PALE, 2.6, 42, 0.12); glowAt(X, Y + 13, Z - 11, PALE, 2, 38, 0.12)
	-- машинные ряды: шкафы спина к спине, второй ярус на раме
	for _, q in { { -22, -4 }, { 40, 58 } } do for _, z in { -60, -24 } do
		local x0, x1 = q[1], q[2]
		for x = x0 + 2.2, x1 - 2, 4.6 do put(g, "Mainframe", at(x, z - 1.7, 180)); put(g, "Mainframe", at(x, z + 1.7, 0)) end
		part(g, at((x0 + x1) / 2, z, 0, 9.4), V3(x1 - x0 + 1.4, 0.4, 8), M.DiamondPlate, C(74, 74, 70), true); for _, x in { x0 - 0.3, x1 + 0.3 } do for _, s in { -3.7, 3.7 } do block(x, Y, z + s, 0.5, 9.4, 0.5, M.CorrodedMetal, RUST) end end
		for x = x0 + 2.2, x1 - 2, 4.6 do put(g, "Mainframe", at(x, z - 1.7, 180, 9.6)); put(g, "Mainframe", at(x, z + 1.7, 0, 9.6)) end
	end end
	for _, z in { -60, -24 } do pipe(-29, Y + 21.4, z, 65, Y + 21.4, z, 1.1, RUBBER, false, M.Rubber); pipe(-29, Y + 21.4, z + 1.2, 65, Y + 21.4, z + 1.2, 0.7, C(92, 42, 34), false, M.Rubber); for x = -20, 60, 16 do pipe(x, Y + 21.4, z, x, Y + 30, z, 0.3, IRON) end end
	put(g, "Console", at(18, -24, 0)); put(g, "Chair", at(18, -20.4, 190)); down("Researcher_Scientist", 27, Y, -19, 2.2); down("Military_Trooper", -2, Y, -44, 0.6); prop(g, "WoodCrate", at(62, -66, 12)); prop(g, "Barrel", at(-27, -66)); put(g, "Pump", at(18, -66, 0))
	sign("ЛИНИИ 1–7 ЗАНЯТЫ. ЛИНИЯ 8 СВОБОДНА", 18, Y + 15, -11.8, 180, 13, 1.5, true); sign("КЛЕТЬ", -15, Y + 11, -11.1, 180, 2.6); sign("ОПЕРАТОРЫ", -28.9, Y + 9.6, -26, 90, 3.4); sign("ОХЛАЖДЕНИЕ", -28.9, Y + 9.6, -57, 90, 3.8)
	for _, q in { { -14, -42, ORANGE }, { 50, -42, ORANGE }, { 4, -18, TEAL }, { 32, -64, TEAL } } do lamp("bulb", q[1] :: any, Y + 30, q[2] :: any, q[3] :: any, 1.6, 38, 12) end; litter(g, ma, rng, { puddle = 5, paper = 8, rubble = 4, shard = 12 })
	task.wait()

	-- охлаждение
	local co = R(Y, C3, -60, -70, -30, -40, 13, "steel", "Chillers")
	for i = 0, 1 do local z = -63 + i * 11; pipe(-57, Y + 3.2, z, -42, Y + 3.2, z, 5, C(92, 110, 112), true, M.Metal); for _, x in { -54, -45 } do block(x, Y, z, 1, 1.4, 4, M.Concrete, CONC); pipe(x - 0.3, Y + 3.2, z, x + 0.3, Y + 3.2, z, 5.5, RUST) end; pipe(-50, Y + 5.6, z, -50, Y + 13, z, 1.4, C(104, 112, 104)) end; put(g, "Duct", at(-45, -41.6, 180, 9.4)); put(g, "Fusebox", at(-31, -47, -90, 1.8)); prop(g, "Barrel", at(-57, -43))
	sign("МАШИНА НЕ ДОЛЖНА СПАТЬ", -45, Y + 10.4, -69, 0, 7, 1, true); lamp("bulb", -40, Y + 13, -56, TEAL, 2.4, 32, 3); lamp("cage", -59, Y + 8, -48, ORANGE, 1.4, 22, 90); litter(g, co, rng, { puddle = 6, rubble = 1 })

	-- операторы
	local op = R(Y, C3, -60, -40, -30, 0, 11, "lab", "Operators")
	for i = 0, 2 do put(g, "Office", at(-52, -32 + i * 10, 90)); put(g, "Chair", at(-48.6, -32 + i * 10, -80 + i * 8)); put(g, "Terminal", at(-52, -33 + i * 10, 90, 3), { scale = 0.9 }) end; put(g, "Blackboard", at(-45, -0.9, 180, 4)); for i = 0, 3 do put(g, "Files", at(-34 + i * -2, -38.2)) end; put(g, "Bookcase", at(-32, -12, -90)); down("Researcher_Scientist", -42, Y, -15, 1.3)
	sign("ОН ОТВЕЧАЕТ РАНЬШЕ ВОПРОСА", -59.1, Y + 9.3, -20, 90, 7, 1, true); lamp("tube", -46, Y + 11, -28, COLD, 1.5, 28, 0); lamp("bulb", -42, Y + 11, -10, WARM, 1.4, 24, 2.6); litter(g, op, rng, { paper = 9, shard = 6, puddle = 1 })

	local li = R(Y, C3, -30, -10, 0, 20, 12, "concrete", "LiftHall")
	K.lift(at(-15, 19.1, 180), "КЛЕТЬ · ПУЛЬТ"); put(g, "Generator", at(-25.4, 2, 90)); prop(g, "WoodCrate", at(-3, 16, 12)); furn(g, "Pallets", at(-3.6, -5, 90)); lamp("bulb", -14, Y + 12, 6, ORANGE, 1.9, 28, 2.8); litter(g, li, rng, { puddle = 2, liquid = OIL, paper = 2 })
end
K.lift(P(-11, YA, -1.5, 180), "КЛЕТЬ · МАШИННЫЙ ЗАЛ", true)
task.wait()

-- ============================================================ Метки
region("Region_ChoirControl", 108, 292, -1513, -1356, YC - 5, YA + 28)
shift("ChoirControl", "Shelter_ChoirControl", CF(200, (YC + YA) / 2 + 11, -1435), V3(186, 112, 160))
K.lever("Quest_control_eighth", P(10, YB + 3.6, -75.6), "find_eighth_capsule", QUEST, "Капсула № 8", "Осмотреть")
K.lever("Quest_control_line", P(18, YC + 3.9, -23.6), "wake_console_line", QUEST, "Щит линий", "Подключить восьмую")
for i, q in { { 78, YB, -42, 1 }, { -2, YB, 16, 2 }, { 56, YC, 12, 1 }, { -6, YC, -34, 2 } } do
	copy(G, "NpcSpawn_ReactorChoir", "NpcSpawn_ControlDeep" .. tostring(i), P(q[1], q[2] + 1, q[3]), { SpawnId = "control_choir_0" .. tostring(i), RegionId = ID, Count = q[4], PatrolRadius = 6, RespawnSeconds = 900 })
end
mutant("ChoirControl", "control_shade_01", "MutantSpawn_ControlFeeding", OX + 22, YB, OZ - 12, "Shade", 1, 12, 5, 900)
copy(G, "Anomaly_well_psi_01", "Anomaly_control_psi_01", P(-22, YB + 2.2, -76), { AnomalyId = "control_psi_01", RegionId = ID, Radius = 6, Damage = 14, ArtifactSpawnChance = 0.5, ArtifactTier = 5 })
copy(G, "Anomaly_vil_electro_01", "Anomaly_control_arc_01", P(36, YC + 2.2, -42), { AnomalyId = "control_arc_01", RegionId = ID, Radius = 4, Damage = 26, ArtifactSpawnChance = 0.5, ArtifactTier = 5 })
copy(G, "Anomaly_vil_electro_01", "Anomaly_control_arc_02", P(-12, YC + 2.2, -42), { AnomalyId = "control_arc_02", RegionId = ID, Radius = 4, Damage = 26, ArtifactSpawnChance = 0.5, ArtifactTier = 5 })
K.box("Loot_control_prep", P(106, YB, -34, -90), "control_prep_01", "Ящик с вещами", "lab_classified", 5)
K.box("Loot_control_records", P(-34, YB, -66.6, 0), "control_records_01", "Сейф канцелярии", "lab_classified", 5)
K.box("Loot_control_guard", P(7, YB, 26.6, 180), "control_guard_01", "Оружейный ящик караула", "military_armory", 5)
K.box("Loot_control_operators", P(-57, YC, -4, 180), "control_operators_01", "Ящик оператора", "lab_classified", 5)
local OWN, CAGE = "Дверь открывается только тем, у кого здесь есть место. Найдите в зале капсул восьмую", "Клеть стоит без тока. Щит линий в машинном зале, у барабана"
K.gate("Portal_ControlGateOuter", "Открыть", "Машинный зал", "portal_control_gate_outer", "portal_control_gate_inner", P(18, YB + 5, 12), V3(1, 9, 8), P(12, YB + 3.6, 12, 90), "find_eighth_capsule", OWN)
K.gate("Portal_ControlGateInner", "Открыть", "Ярус Б", "portal_control_gate_inner", "portal_control_gate_outer", P(22, YB + 5, 12), V3(1, 9, 8), P(24.4, YB + 3.6, 12, -90), "find_eighth_capsule", OWN)
K.gate("Portal_ControlLiftLow", "Подняться", "Пульт", "portal_control_lift_low", "portal_control_lift_top", P(-15, YC + 4.4, 18), V3(7, 8.4, 1.4), P(-15, YC + 3.6, 11, 0), "wake_console_line", CAGE)
K.gate("Portal_ControlLiftTop", "Спуститься", "Машинный зал", "portal_control_lift_top", "portal_control_lift_low", P(-11, YA + 4.4, -2.6), V3(7, 8.4, 1.4), P(-11, YA + 3.6, -8, 0), "wake_console_line", CAGE)
return ("Пульт: новая площадь %d, деталей %d"):format(K.area, #g:GetDescendants())
