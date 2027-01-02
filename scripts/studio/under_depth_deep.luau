-- ART:under_depth_deep
-- Объект «Глубина», ярусы Б и В (подземелья больше в 3 раза, решение владельца 02.01.2027). Верхний ярус ставит under_depth.luau.
-- Б (-114): пост охраны, виварий, операционная, утилизация, жилой отсек, приёмный зал с чашей, технический ход, шахта.
-- В (-154): подъёмная, клеть в пульт, хранилище контейнеров с мостовым краном, щитовая, комната связи, изотопная.
-- Запуск: Edit, world_kit + lab_kit + этот скрипт, после under_depth.luau и hatches.luau. Можно повторять.
local ID, QUEST = "underground_lab", "story_09_depth"
local OX, OZ = 392, -784
local K = deepKit("UndergroundLab", ID, OX, OZ)
local g, G, P, D, R, lamp, sign, pipe, block = K.g, K.G, K.P, K.D, K.R, K.lamp, K.sign, K.pipe, K.block
local A = WORLD.Regions.UndergroundLab.Architecture
local YA, YB, YC = -74.2, -114.2, -154.2
local rng = Random.new(4409)
local RUST, IRON, CREAM, YELLOW, OIL = C(112, 84, 64), C(74, 78, 74), C(176, 176, 160), C(178, 144, 50), C(24, 20, 16)
local function down(folder: string, x: number, y: number, z: number, turn: number) body(g, "NPCModels", folder, P(x, y + 0.9, z) * CFrame.Angles(-math.pi / 2, 0, turn)) end
local function V(x: number, y: number, z: number): Vector3 return P(x, y, z).Position end
-- кольцо из плит вокруг оси (cf: центр, ось вдоль Y)
local function ring(cf: CFrame, r: number, n: number, w: number, h: number, mat: Enum.Material, color: Color3)
	for k = 0, n - 1 do part(g, cf * CFrame.Angles(0, k * 2 * math.pi / n, 0) * CF(r, 0, 0), V3(w, h, 2 * r * math.tan(math.pi / n) + 0.16), mat, color, false) end
end

-- ============================================================ Ярус А: за душевыми открывается лестница персонала
do
	local old = A:FindFirstChild("Showers")
	if old then old:Destroy() end
	local S = { D(42, 126, "x", "steel", { flip = true }), D(16, 126, "x", "steel") }
	room(g, YA, S, OX + 16, OZ + 114, OX + 42, OZ + 136, 10, "tile", { name = "ShowersTop" })
	doorway(g, S[2], YA)
	sign("ПЕРСОНАЛ. ЯРУСЫ Б, В", 16.9, YA + 9, 126, 90, 5, 0.8); lamp("cage", 16.9, YA + 7.6, 131.6, ORANGE, 1.3, 18, 90)
end
K.well(-8, 118, YA, 11, { D(16, 126, "x", "steel", { up = 40 }), D(-8, 126, "x", "steel") }, true, "StairAB")
task.wait()

-- ============================================================ Ярус Б
local B = {
	D(-8, 126, "x", "steel", { flip = true }), D(-21, 112, "z", "gate"), D(-18, 52, "z", "steel", { flip = true }), D(30, 86, "x", "steel"), D(62, 96, "x", "steel"),
	D(30, 75, "x", "gate"), D(115, 68, "z", "frame"), D(104, 60, "x", "steel", { flip = true }),
}
for _, d in B do doorway(g, d, YB) end
do
	local Y = YB
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	local gu = R(Y, B, -34, 112, -8, 140, 11, "concrete", "GuardPost")
	furn(g, "Sandbags", at(-26, 120, 8)); furn(g, "Sandbags", at(-15, 119.6, -6)); put(g, "Office", at(-29, 136.6, 180)); put(g, "Chair", at(-29, 133, 20)); put(g, "Mainframe", at(-20, 137.6, 180)); for i = 0, 3 do furn(g, "Locker", at(-32, 117 + i * 2.35, 90)) end; furn(g, "Rack", at(-13, 137.6, 180), { scale = 0.9 }); down("Military_Trooper", -24, Y, 127, 0.9); den(g, "ArmyRadio", at(-27.4, 136.8, 190, 3), { solid = false })
	sign("ЯРУС Б · ОПЫТНЫЙ БЛОК", -21, Y + 10, 112.9, 0, 7, 1); lamp("bulb", -21, Y + 11, 127, ORANGE, 1.8, 30, 2.8); lamp("cage", -33.1, Y + 7.6, 130, RED, 1.1, 18, 90); litter(g, gu, rng, { paper = 4, rubble = 2, puddle = 1 })

	-- виварий: два ряда клеток, часть выломана изнутри
	local vi = R(Y, B, -34, 52, 30, 112, 15, "tile", "Vivarium", { noPipe = true })
	for row, z0 in { 54, 92 } do for i = 0, 3 do
		if row == 2 and i == 0 then continue end -- у входа место свободно
		if row == 1 and (i == 0) then continue end
		local x0 = -31 + i * 15.4
		local x1, z1 = x0 + 12, z0 + 16
		local front = if row == 1 then z1 else z0
		local open = (row == 1 and i == 2) or (row == 2 and i == 1)
		K.slab(x0, z0, x1, z1, Y + 0.3, 0.3, C(92, 92, 84))
		for _, x in { x0, x1 } do block(x, Y, (z0 + z1) / 2, 0.8, 9, 16, M.Concrete, C(128, 130, 120)) end
		block((x0 + x1) / 2, Y + 9, (z0 + z1) / 2, 12.8, 0.7, 16.8, M.Concrete, C(112, 112, 104))
		K.pipe(x0 + 6, Y + 9.7, (z0 + z1) / 2, x0 + 6, Y + 15, (z0 + z1) / 2, 1.4, C(104, 112, 104))
		if open then
			K.grille(x0 + 2, Y, front, 3.4, 9, 0); K.grille(x1 - 1.6, Y, front, 2.4, 9, 0)
			for k = 0, 4 do local a = P(x0 + 4.4 + k * 1.1, Y, front).Position; rod(g, a, a + V3(rng:NextNumber(-1, 1), rng:NextNumber(1.2, 3), (if row == 1 then 1 else -1) * rng:NextNumber(0.8, 2)), 0.2, M.CorrodedMetal, C(92, 78, 68)) end
			part(g, at(x0 + 6, front + (if row == 1 then 4 else -4), 24, 0.2), V3(5.6, 0.2, 8), M.DiamondPlate, C(92, 84, 74), false)
			furn(g, "Rubble", at(x0 + 7, z0 + 8, i * 60, 0.15), { solid = false, scale = 0.6 })
		else
			K.grille(x0 + 6, Y, front, 11.2, 9, 0)
			local who = ({ { "", "Gnawer", "Crawler", "Tusker" }, { "", "", "Howler", "Crawler" } })[row][i + 1]
			if who ~= "" then body(g, "MutantModels", who, at(x0 + 6, z0 + 8, 40 + i * 70, 1.1) * CFrame.Angles(0, 0, math.pi * 0.46), 0.95) end
			part(g, at(x0 + 6, z0 + 8, 0, 0.34), V3(5, 0.06, 4), M.SmoothPlastic, C(58, 22, 18), false)
		end
		sign(({ "А", "Б", "В", "Г" })[i + 1] .. "-" .. tostring(row), x0 + 6, Y + 9.3, front + (if row == 1 then 0.5 else -0.5), if row == 1 then 0 else 180, 1.8, 0.9)
		if i % 2 == row % 2 then tube(g, OX + x0 + 6, Y + 9, OZ + z0 + 8, TEAL, 0.9, 16, 0) end
	end end
	for x = -28, 24, 8 do part(g, at(x, 81, 0, 0.05), V3(6, 0.08, 1.6), M.DiamondPlate, C(58, 58, 54), false) end
	put(g, "Gurney", at(-8, 73.6, 80)); put(g, "Gurney", at(17, 85, -70)); put(g, "Console", at(-30.6, 82, 90)); prop(g, "Barrel", at(-30, 72)); prop(g, "WoodCrateIron", at(-30.4, 90, 10)); put(g, "Shelving", at(-28, 53.8)); down("Researcher_Scientist", 2, Y, 80, 1.1); down("Military_Trooper", -12, Y, 87, 2.7)
	pipe(-33, Y + 13, 73, 29, Y + 13, 73, 1.6, C(104, 112, 104)); pipe(-33, Y + 13, 89, 29, Y + 13, 89, 1, C(150, 48, 36))
	sign("ПРИЁМНЫЙ ЗАЛ", 29.1, Y + 11.4, 75, -90, 4.4); sign("ОПЕРАЦИОННАЯ", 29.1, Y + 9.5, 86, -90, 4); sign("ЖИЛОЙ ОТСЕК", -18, Y + 9.5, 52.9, 0, 4); lamp("bulb", -20, Y + 15, 81, WARM, 1.5, 34, 5); lamp("bulb", 6, Y + 15, 81, TEAL, 1.6, 34, 5); lamp("bulb", 24, Y + 15, 78, ORANGE, 1.5, 30, 5); litter(g, vi, rng, { puddle = 9, shard = 16, paper = 5, rubble = 4, liquid = C(50, 20, 16) })
	task.wait()

	-- операционная
	local op = R(Y, B, 30, 80, 62, 112, 11, "lab", "Surgery")
	for i, x in { 40, 52 } do put(g, "OpTable", at(x, 96, 90)); put(g, "OpLamp", at(x, 96, 0, 8.6)); local s = part(g, at(x, 96, 0, 8.4), V3(0.3, 0.1, 0.3), M.Neon, COLD, false); s.Transparency = 1; light(s, COLD, if i == 1 then 1.9 else 1, 18) end
	body(g, "MutantModels", "Shade", at(40, 96, 90, 4) * CFrame.Angles(-math.pi / 2, 0, 0), 0.9); put(g, "LabBench", at(38, 109.4, 180)); put(g, "Glassware", at(39, 109, 180, 3.1)); put(g, "LabBench", at(48, 109.4, 180)); put(g, "Scope", at(47, 109, 180, 3.1)); put(g, "MedCabinet", at(57, 110.2, 180)); put(g, "Shelving", at(37, 82)); put(g, "FumeHood", at(48, 82.6)); vat(g, at(57, 86, 0), "Gnawer", nil, 0.8)
	sign("ТИХО! ИДЁТ ПЕРЕСАДКА", 46, Y + 9.4, 111.1, 180, 6, 1, true); sign("УТИЛИЗАЦИЯ", 61.1, Y + 9.4, 96, -90, 3.6); lamp("tube", 46, Y + 11, 103, TEAL, 1, 24, 0); litter(g, op, rng, { puddle = 4, shard = 14, paper = 3, liquid = C(60, 24, 18) })

	-- утилизация: печь
	local ut = R(Y, B, 62, 80, 88, 112, 12, "orange", "Disposal")
	block(82, Y, 96, 9, 9, 16, M.Brick, C(112, 74, 58)); block(77.2, Y + 1.6, 96, 0.8, 5, 6, M.Metal, C(44, 42, 40)); block(77, Y + 2.4, 96, 0.7, 3.2, 4.2, M.Neon, C(214, 96, 34), nil, false); local fire = part(g, at(75.6, 96, 0, 4), V3(0.3, 0.3, 0.3), M.Neon, ORANGE, false); fire.Transparency = 1; light(fire, ORANGE, 2.4, 26, 0.2)
	for _, v in { 2.6, 3.6, 4.6, 5.6 } do pipe(76.5, Y + v, 93.8, 76.5, Y + v, 98.2, 0.26, C(60, 54, 48)) end; pipe(83, Y + 9, 96, 83, Y + 12, 96, 3.2, RUST); put(g, "Gurney", at(70, 90, 15)); body(g, "MutantModels", "Gnawer", at(70, 90, 30, 3.8) * CFrame.Angles(0, 0, math.pi * 0.9), 0.8); for i = 0, 2 do prop(g, "Barrel", at(65 + i * 2.5, 109.4, i * 40)) end; prop(g, "WoodCrate", at(66, 83.4, 8))
	sign("ПЕЧЬ. НЕ ОТКРЫВАТЬ В РАБОТЕ", 75, Y + 10.2, 111.1, 180, 7, 1, true); lamp("cage", 62.9, Y + 8, 104, ORANGE, 1.1, 18, 90); litter(g, ut, rng, { puddle = 3, rubble = 3, liquid = OIL })
	task.wait()

	-- жилой отсек
	local li = R(Y, B, -34, 16, -2, 52, 11, "office", "Quarters")
	K.partX(Y, -34, -2, 34, 11, { { 16, 5 } }, C(150, 142, 118))
	for i = 0, 2 do furn(g, "Bed", at(-31 + i * 5, 46.6)); if i < 2 then furn(g, "Locker", at(-28.6 + i * 5, 50.4, 180)) end end; for i = 0, 1 do furn(g, "Bed", at(-10 + i * 5, 39)) end; den(g, "Bookcase", at(-4, 48.8, 180)); furn(g, "Papers", at(-24, 46, 30, 2.4), { solid = false })
	den(g, "Bench", at(-25, 27, 90)); den(g, "Bench", at(-17, 27, 90)); block(-21, Y + 2.7, 27, 4, 0.3, 9, M.Wood, C(122, 96, 70)); for _, s in { -3.6, 3.6 } do block(-21, Y, 27 + s, 3, 2.7, 0.3, M.Metal, IRON) end; for k = 0, 3 do pipe(-21.6 + k % 2 * 1.4, Y + 3, 24 + k * 2, -21.6 + k % 2 * 1.4, Y + 3.16, 24 + k * 2, 0.9, C(150, 152, 146), false, M.Metal) end
	den(g, "Receiver", at(-32, 19.4, 60)); furn(g, "Guitar", at(-28, 19, 30), { solid = false }); put(g, "Shelving", at(-10, 17.8)); furn(g, "Cabinet", at(-3.6, 26, -90)); down("Researcher_Scientist", -8, Y, 24, 0.5); sign("СМЕНА НЕ КОНЧИТСЯ", -18, Y + 8.6, 16.9, 0, 5, 1, true)
	lamp("bulb", -18, Y + 11, 42, WARM, 1.5, 28, 2.6); lamp("bulb", -20, Y + 11, 26, ORANGE, 1.5, 26, 2.6); litter(g, li, rng, { paper = 7, rubble = 2, puddle = 1 })

	-- приёмный зал: чаша, которая слушала эфир
	local pr = R(Y, B, 30, 36, 80, 80, 24, "concrete", "Receiver", { noPipe = true })
	local DX, DZ = 55, 58
	pipe(DX, Y, DZ, DX, Y + 1.2, DZ, 16, C(104, 104, 96), true, M.Concrete); pipe(DX, Y + 1.2, DZ, DX, Y + 7, DZ, 3, C(96, 104, 98), true, M.Metal)
	for k = 0, 5 do local t = k * math.pi / 3; rod(g, V(DX + math.cos(t) * 6, Y + 1.2, DZ + math.sin(t) * 6), V(DX + math.cos(t) * 1.4, Y + 6.4, DZ + math.sin(t) * 1.4), 0.5, M.CorrodedMetal, RUST) end
	local dish = P(DX, Y + 8, DZ, 25) * CFrame.Angles(0.42, 0, 0)
	for i = 0, 7 do -- чаша набрана кольцами, парабола
		local r0, r1 = i * 1.35, (i + 1) * 1.35
		local y0, y1 = r0 * r0 / 26, r1 * r1 / 26
		local rm, len = (r0 + r1) / 2, math.sqrt((r1 - r0) ^ 2 + (y1 - y0) ^ 2)
		for k = 0, 17 do part(g, dish * CFrame.Angles(0, k * math.pi / 9, 0) * CF(rm, (y0 + y1) / 2, 0) * CFrame.Angles(0, 0, math.atan2(y1 - y0, r1 - r0)), V3(len + 0.06, 0.16, 2 * r1 * math.tan(math.pi / 18) + 0.1), M.SmoothPlastic, if (i + k) % 7 == 0 then C(140, 132, 112) else CREAM, false) end
	end
	ring(dish * CF(0, 4.5, 0), 10.8, 18, 0.5, 0.5, M.CorrodedMetal, RUST)
	for k = 0, 2 do local t = k * 2 * math.pi / 3; rod(g, (dish * CF(math.cos(t) * 10, 4, math.sin(t) * 10)).Position, (dish * CF(0, 9.4, 0)).Position, 0.24, M.CorrodedMetal, IRON) end
	part(g, dish * CF(0, 9.2, 0), V3(1.4, 1.6, 1.4), M.Metal, C(150, 48, 36), false); local ear = part(g, dish * CF(0, 7.6, 0), V3(0.3, 0.3, 0.3), M.Neon, TEAL, false); ear.Transparency = 1; light(ear, C(120, 210, 200), 2.2, 30, 0.3)
	for i = 0, 6 do put(g, "Mainframe", at(39 + i * 4.6, 77.6, 180)) end; put(g, "Console", at(46, 39, 0)); put(g, "Console", at(64, 39, 0)); put(g, "Chair", at(47, 42.6, 170)); put(g, "Chair", at(63, 42.8, 200)); put(g, "Blackboard", at(55, 36.9, 0, 4)); for i = 0, 2 do pipe(DX + 1 + i, Y + 0.2, DZ + 7, DX + 1 + i * 3, Y + 0.2, 75.6, 0.4, C(34, 34, 32), false, M.Rubber) end
	down("Military_Exo", 71, Y, 66, 1.9); furn(g, "Sandbags", at(70, 50, 80)); prop(g, "ArmyCrate", at(76, 40, 8)); den(g, "Lamp", at(44, 39, 20, 3.6), { solid = false })
	K.hermo(at(79.2, 74, -90), "ШАХТА · ЯРУС В"); sign("ОНИ ГОВОРЯТ КАЖДЫЕ 40 СЕКУНД", 55, Y + 14, 37.7, 0, 11, 1.4, true); lamp("bulb", 38, Y + 24, 46, ORANGE, 1.6, 36, 9); lamp("bulb", 72, Y + 24, 46, TEAL, 1.5, 36, 9); lamp("bulb", 55, Y + 24, 73, WARM, 1.6, 32, 10); lamp("cage", 79.1, Y + 11, 74, RED, 1.4, 18, -90); litter(g, pr, rng, { paper = 9, puddle = 4, rubble = 2, shard = 10 })
	task.wait()

	-- технический ход и площадка у шахты
	local te = R(Y, B, 80, 68, 126, 80, 10, "dark", "ServiceWay", { noPipe = true })
	K.hermo(at(80.8, 74, 90), "ПРИЁМНЫЙ ЗАЛ")
	for i, c in { C(36, 36, 34), C(96, 40, 32), C(110, 84, 40) } do pipe(84, Y + 3 + i * 1.3, 79, 125, Y + 3 + i * 1.3, 79, 0.6, c, false, M.Rubber) end; furn(g, "Rubble", at(98, 70.4, 20, -0.15), { solid = false, scale = 0.6 }); lamp("cage", 92, Y + 7.4, 68.9, ORANGE, 1.3, 20, 0); lamp("cage", 112, Y + 7.4, 79.1, RED, 1.2, 20, 180); litter(g, te, rng, { puddle = 4, rubble = 2 })
	local sh = R(Y, B, 104, 44, 126, 68, 12, "steel", "ShaftHead")
	put(g, "Pump", at(121, 50, -90)); prop(g, "Barrel", at(107, 46.6)); prop(g, "WoodCrateIron", at(122, 64, 8)); put(g, "Fusebox", at(125.1, 57, -90, 1.8)); sign("ШАХТА № 2", 115, Y + 9.6, 44.9, 0, 4); lamp("bulb", 115, Y + 12, 57, ORANGE, 1.8, 26, 3); litter(g, sh, rng, { puddle = 3, rubble = 2, liquid = OIL })
end
K.well(80, 52, YB, 12, { D(104, 60, "x", "steel", { up = 40 }), D(80, 60, "x", "steel") }, true, "StairBC")
task.wait()

-- ============================================================ Ярус В
local C3 = { D(80, 60, "x", "steel", { flip = true }), D(48, 60, "x", "gate"), D(64, 44, "z", "gate", { flip = true }), D(-4, 90, "z", "steel"), D(30, 90, "z", "steel"), D(0, 30, "z", "steel", { flip = true }) }
for _, d in C3 do doorway(g, d, YC) end
do
	local Y = YC
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	-- подъёмная: лебёдка с барабаном, трос уходит к клети
	local wi = R(Y, C3, 48, 44, 80, 76, 17, "steel", "WinchHall", { noPipe = true })
	block(64, Y, 68, 20, 1, 9, M.Concrete, C(104, 102, 94)); for _, s in { -1, 1 } do block(64 + s * 6, Y + 1, 68, 1.2, 7, 5, M.CorrodedMetal, C(92, 76, 64)); pipe(64 + s * 5.2, Y + 6, 68, 64 + s * 4.4, Y + 6, 68, 8.4, C(120, 60, 44), true) end
	pipe(59.6, Y + 6, 68, 68.4, Y + 6, 68, 5.6, C(66, 62, 58), true, M.Metal); for i = 0, 10 do pipe(60 + i * 0.8, Y + 6, 68, 60.5 + i * 0.8, Y + 6, 68, 5.9, C(50, 48, 46), false, M.Metal) end
	put(g, "Generator", at(75, 68, 90)); rod(g, V(64, Y + 8.8, 68), V(64, Y + 15, 46), 0.4, M.Metal, C(44, 42, 40)); pipe(63, Y + 15, 46, 65, Y + 15, 46, 3, RUST); K.rail(V(53, Y, 62.6), V(75, Y, 62.6)); put(g, "Fusebox", at(50, 75.1, 180, 1.8)); put(g, "Console", at(54, 47, 0)); prop(g, "Barrel", at(77, 47)); furn(g, "Spool", at(51.4, 70, 20)); down("Researcher_Scientist", 70, Y, 56, 1.4)
	sign("ПОДЪЁМНИК", 64, Y + 11, 44.9, 0, 4); sign("ХРАНИЛИЩЕ", 48.9, Y + 11, 60, 90, 4); lamp("bulb", 64, Y + 17, 56, ORANGE, 1.9, 34, 5); lamp("cage", 79.1, Y + 8, 50, RED, 1.1, 18, -90); litter(g, wi, rng, { puddle = 5, rubble = 2, liquid = OIL })
	local ce = R(Y, C3, 52, 20, 76, 44, 12, "concrete", "LiftHall")
	K.lift(at(64, 20.9, 0), "ПОДЪЁМНИК · ПУЛЬТ"); prop(g, "WoodCrate", at(55, 40, 12)); furn(g, "Pallets", at(73, 38, 90)); lamp("bulb", 64, Y + 12, 32, WARM, 1.8, 26, 2.8); litter(g, ce, rng, { paper = 2, rubble = 2 })
	task.wait()

	-- хранилище контейнеров: ряды бочек с грузом, мостовой кран, вода по щиколотку
	local st = R(Y, C3, -20, 30, 48, 90, 22, "concrete", "CaskStore", { noPipe = true })
	K.water(-19.2, 30.8, 47.2, 89.2, Y + 0.5, 0.34, C(36, 44, 34))
	for i = 0, 4 do for j = 0, 3 do
		if (i == 2 and j == 1) or (i == 4 and j >= 2) or (i == 0 and j == 3) then continue end
		local x, z = -10 + i * 11, 40 + j * 12.6
		local lying = i == 1 and j == 2
		if lying then
			pipe(x - 4.4, Y + 2.7, z, x + 4.4, Y + 2.7, z + 1, 5.4, C(168, 138, 54), true, M.Metal); part(g, at(x + 6, z + 2, 30, 0.6), V3(5, 0.5, 5), M.Metal, C(120, 104, 60), false); local glow = part(g, at(x + 5, z + 1, 0, 1.4), V3(1.6, 1.2, 1.6), M.Neon, ACID, false); glow.Transparency = 0.3; light(glow, ACID, 2, 20, 0.2)
		else
			pipe(x, Y, z, x, Y + 8, z, 5.4, C(168, 138, 54), true, M.Metal); for _, v in { 0.3, 2.6, 5.4, 7.6 } do pipe(x, Y + v, z, x, Y + v + 0.5, z, 5.9, C(112, 96, 66), false, M.CorrodedMetal) end
			pipe(x, Y + 8, z, x, Y + 8.5, z, 4, C(112, 96, 66), false, M.Metal); for _, s in { -1, 1 } do pipe(x + s * 1.3, Y + 8.5, z, x + s * 1.3, Y + 9.3, z, 0.3, IRON) end; pipe(x - 1.3, Y + 9.3, z, x + 1.3, Y + 9.3, z, 0.3, IRON); sign("№ " .. tostring(i * 4 + j + 11), x, Y + 4.4, z - 2.9, 180, 1.9, 1)
		end
	end end
	for _, z in { 33, 87 } do part(g, at(14, z, 0, 18), V3(66, 1.6, 1.4), M.CorrodedMetal, RUST, false); for x = -16, 44, 20 do pipe(x, Y, z - (if z == 33 then 1.6 else -1.6), x, Y + 17.2, z - (if z == 33 then 1.6 else -1.6), 1.1, RUST, true) end end
	for _, s in { -1.4, 1.4 } do part(g, at(13 + s, 60, 0, 19.2), V3(1, 1.4, 56), M.CorrodedMetal, YELLOW, false) end; block(13, Y + 19.8, 53, 5, 1.8, 5, M.Metal, C(120, 104, 60), nil, false); pipe(13, Y + 19.8, 53, 13, Y + 12, 53, 0.3, C(44, 42, 40)); part(g, at(13, 53, 0, 11.4), V3(1.6, 1.4, 1.6), M.Metal, YELLOW, false); for _, s in { -1, 1 } do rod(g, V(13 + s * 0.3, Y + 10.8, 53), V(13 + s * 1.6, Y + 9.6, 53), 0.34, M.Metal, IRON) end
	K.slab(-19.2, 84, 6, 89.2, Y + 1.2, 0.5, C(96, 96, 90), M.DiamondPlate); furn(g, "Rubble", at(42, 82, 30, -0.1), { solid = false, scale = 0.9 }); prop(g, "WoodCrate", at(40, 34, 14)); prop(g, "WoodCrateIron", at(36.4, 33.8, -6)); down("Drifter_Gasmask", 30, Y + 0.3, 74, 0.8); down("Military_Trooper", -4, Y + 0.3, 46, 2.2)
	sign("ДО ВСКРЫТИЯ 300 ЛЕТ", 14, Y + 14, 88.3, 180, 9, 1.4, true); sign("ЩИТОВАЯ", -4, Y + 9.6, 89.1, 180, 3); sign("СВЯЗЬ", 30, Y + 9.6, 89.1, 180, 2.6); sign("ИЗОТОПНАЯ", 0, Y + 9.6, 30.9, 0, 3.6); for _, q in { { -8, 42, ORANGE, 1.5 }, { 34, 46, ORANGE, 1.6 }, { 6, 80, TEAL, 1.6 }, { 38, 80, ORANGE, 1.4 } } do lamp("bulb", q[1] :: any, Y + 22, q[2] :: any, q[3] :: any, q[4] :: any, 36, 9) end; litter(g, st, rng, { rubble = 5, paper = 2 })
	task.wait()

	-- щитовая
	local sw = R(Y, C3, -20, 90, 12, 114, 11, "steel", "Switchboard")
	for i = 0, 5 do put(g, "Mainframe", at(-15 + i * 4.6, 111.6, 180)) end; for i = 0, 3 do put(g, "Fusebox", at(-19.1, 94 + i * 4, 90, 1.8)) end; prop(g, "Transformer", at(8, 96, -90)); prop(g, "Transformer", at(8, 103, -90)); put(g, "Console", at(-6, 101, 180))
	sign("НАПРЯЖЕНИЕ СНЯТО", -4, Y + 9.6, 113.1, 180, 5, 0.9, true); lamp("bulb", -4, Y + 11, 102, ORANGE, 1.8, 28, 2.6); lamp("cage", 11.1, Y + 7.6, 109, RED, 1.1, 16, -90); litter(g, sw, rng, { puddle = 3, paper = 3 })

	-- комната связи: кресло, перед ним осколок, вокруг свечи и магнитофоны
	local co = R(Y, C3, 12, 90, 48, 122, 12, "dark", "TalkRoom", { noPipe = true })
	pipe(30, Y, 110, 30, Y + 0.5, 110, 14, C(84, 82, 76), true, M.Concrete); put(g, "Monolith", at(30, 113, 180, 0.5), { scale = 0.42 }); local m = part(g, at(30, 110, 0, 5), V3(0.4, 0.4, 0.4), M.Neon, TEAL, false); m.Transparency = 1; light(m, C(120, 200, 226), 2.3, 30, 0.2)
	prop(g, "Armchair", at(30, 105.4, 180, 0.5)); body(g, "NPCModels", "Researcher_Scientist", at(24, 104, 0, 0.9) * CFrame.Angles(-math.pi / 2, 0, 0.4))
	for i = 0, 2 do put(g, "Mainframe", at(14.4, 98 + i * 4.6, 90)); put(g, "Mainframe", at(45.6, 98 + i * 4.6, -90)) end; put(g, "Office", at(39, 93.4, 0)); put(g, "Chair", at(39, 97, 170)); den(g, "Receiver", at(41, 93.4, 0, 3), { solid = false }); den(g, "Lamp", at(37, 93.2, 20, 3), { solid = false })
	for i = 0, 15 do local t = i * math.pi / 8 + 0.1; local r = 6.4 + rng:NextNumber(-0.3, 0.3); local x, z, h = 30 + math.cos(t) * r, 110 + math.sin(t) * r, rng:NextNumber(0.3, 0.9); pipe(x, Y + 0.5, z, x, Y + 0.5 + h, z, 0.26, C(214, 206, 180), false, M.SmoothPlastic); local f = part(g, at(x, z, 0, 0.62 + h), V3(0.1, 0.24, 0.1), M.Neon, C(255, 168, 80), false); f.CastShadow = false; if i % 5 == 2 then light(f, ORANGE, 1, 12) end end
	sign("ОТВЕЧАЙ ПО БЛОКНОТУ", 30, Y + 9.6, 120.3, 180, 6, 1, true); lamp("cage", 30, Y + 8.6, 90.9, ORANGE, 1.3, 20, 0); litter(g, co, rng, { paper = 9, puddle = 1 })

	-- изотопная: запасной источник
	local is = R(Y, C3, -20, 2, 20, 30, 12, "steel", "Isotope")
	put(g, "ReactorLid", at(-8, 14, 0), { scale = 0.5 }); put(g, "FuelRods", at(6, 6, 0)); put(g, "Pump", at(15, 18, -90)); for i = 0, 2 do prop(g, "Barrel", at(-17.4, 6 + i * 2.6, i * 40), YELLOW) end; local hot = part(g, at(-8, 14, 0, 4), V3(0.3, 0.3, 0.3), M.Neon, ACID, false); hot.Transparency = 1; light(hot, ACID, 1.8, 24, 0.2)
	sign("НЕ БОЛЕЕ ДВУХ МИНУТ", 0, Y + 9.8, 2.9, 0, 6, 1, true); lamp("bulb", 6, Y + 12, 20, ORANGE, 1.5, 26, 3); litter(g, is, rng, { puddle = 4, liquid = C(70, 90, 40), rubble = 2 })
end
K.lift(P(32.9, YA, 31, 90), "ПОДЪЁМНИК · ЯРУС В", true)
task.wait()

-- ============================================================ Метки
region("Region_UndergroundLab", 356, 520, -788, -618, YC - 5, YA + 24)
shift("UndergroundLab", "Shelter_UndergroundLab", CF(438, (YC + YA) / 2 + 10, -703), V3(162, 112, 168))
K.lever("Quest_depth_badge", P(71, YB + 1.6, 66), "take_depth_badge", QUEST, "Пропуск начальника охраны", "Забрать")
K.lever("Quest_depth_cipher", P(39, YC + 3.7, 94), "take_depth_cipher", QUEST, "Шифроблокнот", "Забрать")
K.lever("Quest_depth_lift", P(-6, YC + 3.9, 100.2), "start_depth_lift", QUEST, "Щит подъёмника", "Подать питание")
mutant("UndergroundLab", "depth_gnawers_01", "MutantSpawn_DepthVivarium", OX + 6, YB, OZ + 81, "Gnawer", 3, 18, 5, 600)
mutant("UndergroundLab", "depth_crawlers_01", "MutantSpawn_DepthCasks", OX + 24, YC, OZ + 60, "Crawler", 2, 20, 5, 600)
mutant("UndergroundLab", "depth_shade_01", "MutantSpawn_DepthReceiver", OX + 40, YB, OZ + 66, "Shade", 1, 14, 5, 600)
for i, q in { { -22, YB, 40 }, { 66, YC, 50 }, { 24, YC, 96 } } do
	copy(G, "NpcSpawn_WellLost1", "NpcSpawn_DepthLost" .. tostring(i), P(q[1], q[2] + 2, q[3]), { SpawnId = "depth_lost_0" .. tostring(i), RegionId = ID, Count = 1, PatrolRadius = 5, DangerTier = 4 })
end
copy(G, "Anomaly_vil_acid_01", "Anomaly_depth_acid_01", P(8, YC + 2.2, 66), { AnomalyId = "depth_acid_01", RegionId = ID, Radius = 5, Damage = 24, ArtifactSpawnChance = 0.5, ArtifactTier = 4 })
copy(G, "Anomaly_vil_electro_01", "Anomaly_depth_arc_01", P(40, YC + 2.2, 70), { AnomalyId = "depth_arc_01", RegionId = ID, Radius = 4, Damage = 26, ArtifactSpawnChance = 0.5, ArtifactTier = 4 })
copy(G, "Anomaly_fac_burner_01", "Anomaly_depth_burner_01", P(72, YB + 2.2, 102), { AnomalyId = "depth_burner_01", RegionId = ID, Radius = 4, Damage = 22, ArtifactSpawnChance = 0.5, ArtifactTier = 4 })
K.box("Loot_depth_guard", P(-31.6, YB, 128, 90), "depth_guard_01", "Ящик караула", "military_armory", 4)
K.box("Loot_depth_surgery", P(59.6, YB, 104, -90), "depth_surgery_01", "Шкаф хирурга", "lab_classified", 4)
K.box("Loot_depth_quarters", P(-5, YB, 19.4, 0), "depth_quarters_01", "Сундук смены", "factory_industrial", 4)
K.box("Loot_depth_isotope", P(17, YC, 6, -90), "depth_isotope_01", "Свинцовый ящик", "lab_classified", 5)
K.box("Loot_depth_talk", P(45, YC, 118, -90), "depth_talk_01", "Ящик связиста", "military_armory", 4)
local PASS, CAGE = "Дверь просит пропуск охраны. Начальник караула шёл сюда и не дошёл", "Клеть обесточена. Щит подъёмника на ярусе В, рядом с комнатой связи"
K.gate("Portal_DepthGateOuter", "Открыть", "Шахта", "portal_depth_gate_outer", "portal_depth_gate_inner", P(78, YB + 5, 74), V3(1, 9, 8), P(72, YB + 3.6, 72, 90), "take_depth_badge", PASS)
K.gate("Portal_DepthGateInner", "Открыть", "Приёмный зал", "portal_depth_gate_inner", "portal_depth_gate_outer", P(82, YB + 5, 74), V3(1, 9, 8), P(88, YB + 3.6, 74, -90), "take_depth_badge", PASS)
K.gate("Portal_DepthLiftLow", "Подняться", "Пульт", "portal_depth_lift_low", "portal_depth_lift_top", P(64, YC + 4.4, 22), V3(7, 8.4, 1.4), P(64, YC + 3.6, 29, 180), "start_depth_lift", CAGE)
K.gate("Portal_DepthLiftTop", "Спуститься", "Ярус В", "portal_depth_lift_top", "portal_depth_lift_low", P(34, YA + 4.4, 31), V3(1.4, 8.4, 7), P(40, YA + 3.6, 30, -90), "start_depth_lift", CAGE)
return ("«Глубина»: новая площадь %d, деталей %d"):format(K.area, #g:GetDescendants())
