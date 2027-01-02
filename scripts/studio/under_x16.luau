-- ART:under_x16
-- Лаборатория Х-16 («Бета») под заводом «Янтарь»: три этажа вокруг круглой шахты с пси-мозгом.
-- А (-89): вход, дежурная, зал образцов, камеры. Б (-129): машинный зал, лаборатория, лекторий, кабинеты, мостки над шахтой.
-- В (-169): затопленная насосная, зал труб, дно шахты, пультовая с рубильником, аварийная лестница наверх.
-- До 02.01.2027 лаборатория стояла под болотами в один этаж. Запуск: world_kit + lab_kit + этот скрипт, после yantar_factory.luau.
library(94962216089260, { "ExitShaft", "BlastGate2", "SecretDoor", "NppCorridor" })
local OX, OZ = -462, 250
local YA, YB, YC = -89.2, -129.2, -169.2
local g = clean("VaultBeta")
local G = hooks("VaultBeta")
G:SetAttribute("RegionId", "vault_beta")
local rng = Random.new(16)
-- ниже все координаты от оси шахты
local function P(x: number, y: number, z: number, deg: number?): CFrame return CF(OX + x, y, OZ + z) * yaw(deg or 0) end
local function D(x: number, z: number, axis: string, kind: string, o: any?): Door return door(OX + x, OZ + z, axis, kind, o) end
local function R(y: number, doors: { Door }, x0: number, z0: number, x1: number, z1: number, h: number, style: string, name: string, o: any?): any
	local opt = o or {}
	opt.name = name
	return room(g, y, doors, OX + x0, OZ + z0, OX + x1, OZ + z1, h, style, opt)
end
local function lamp(kind: string, x: number, y: number, z: number, color: Color3, b: number, range: number, turn: number?)
	if kind == "tube" then tube(g, OX + x, y, OZ + z, color, b, range, turn) elseif kind == "bulb" then bulb(g, OX + x, y, OZ + z, turn or 3, color, b, range) else cage(g, OX + x, y, OZ + z, turn or 0, color, b, range) end
end
local function sign(text: string, x: number, y: number, z: number, deg: number, w: number, h: number?, red: boolean?)
	plate(g, text, P(x, y, z, deg), w, h or 0.9, if red then C(150, 40, 32) else C(150, 132, 74), if red then C(232, 222, 196) else C(28, 26, 22))
end
-- лестница из прутьев: deg 0 — ступенями к +Z
local function ladder(x: number, y: number, z: number, h: number, deg: number)
	local cf = P(x, y, z, deg)
	for _, s in { -1, 1 } do rod(g, (cf * CF(s, 0, 0)).Position, (cf * CF(s, h, 0)).Position, 0.3, M.CorrodedMetal, C(118, 86, 62)) end
	for v = 1, h - 0.4, 1.1 do rod(g, (cf * CF(-1, v, 0)).Position, (cf * CF(1, v, 0)).Position, 0.22, M.CorrodedMetal, C(130, 104, 80)) end
end
local function paper(x: number, y: number, z: number, deg: number) put(g, "PaperSpill", P(x, y, z, deg)) end

-- лестничная клетка 24 x 16: пять маршей по 8 вниз. flip: верхняя площадка у стены +X
local function well(x0: number, z0: number, top: number, h: number, doors: { Door }, flip: boolean, name: string)
	local bottom = top - 40
	R(bottom, doors, x0, z0, x0 + 24, z0 + 16, 40 + h, "concrete", name, { noPipe = true })
	local cx, cz, s = x0 + 12, z0 + 8, if flip then -1 else 1
	local STEP, DARK = C(118, 116, 108), C(96, 96, 90)
	part(g, P(cx, bottom + 20, cz), V3(12, 40, 0.6), M.Concrete, C(128, 126, 116), true)
	part(g, P(cx - s * 8.6, top - 0.4, cz), V3(5.2, 0.8, 14.4), M.Concrete, DARK, true).Name = "Landing"
	for i = 1, 5 do
		local dir = if i % 2 == 1 then s else -s
		local lane = if i % 2 == 1 then -1 else 1
		local y = top - 8 * i
		local z = cz + lane * 3.75
		for k = 0, 7 do
			part(g, P(cx + dir * (-6 + 1.5 * (k + 0.5)), y + 8 - k - 1.5, z), V3(1.5, 1, 6.9), M.Concrete, STEP, false)
		end
		-- невидимый скат: по нему идут ноги
		local a, b = P(cx - dir * 6, y + 8 - 0.5, z).Position, P(cx + dir * 6, y - 0.5, z).Position
		local ramp = part(g, CFrame.lookAt((a + b) / 2, b) * CF(0, 0.25, 0), V3(6.9, 0.5, (b - a).Magnitude + 0.5), M.Concrete, STEP, true)
		ramp.Transparency, ramp.CastShadow, ramp.Name = 1, false, "Ramp"
		local under = part(g, CFrame.lookAt((a + b) / 2, b) * CF(0, -1.1, 0), V3(6.9, 0.5, (b - a).Magnitude), M.Concrete, DARK, false)
		under.Name = "Under"
		if i < 5 then part(g, P(cx + dir * 8.6, y - 0.4, cz), V3(5.2, 0.8, 14.4), M.Concrete, DARK, true).Name = "Landing" end
		cage(g, OX + cx + dir * 11, y + 6.6, OZ + cz, if dir > 0 then -90 else 90, if i == 3 then RED else WARM, 1.5, 24)
		sign(if i < 5 then "-" .. tostring(i) else "НИЗ", cx + dir * 11.1, y + 9, cz, if dir > 0 then -90 else 90, 1.8, 1)
	end
	-- перила верхней площадки у второго марша
	for _, v in { 1.8, 3.4 } do rod(g, P(cx - s * 6.1, top + v, cz + 0.4).Position, P(cx - s * 6.1, top + v, cz + 7.1).Position, 0.25, M.CorrodedMetal, C(112, 84, 64), true) end
	for _, z in { 0.5, 3.8, 7 } do rod(g, P(cx - s * 6.1, top, cz + z).Position, P(cx - s * 6.1, top + 3.5, cz + z).Position, 0.25, M.CorrodedMetal, C(112, 84, 64), true) end
end

-- ============================================================ Этаж А
local A = {
	D(0, -62, "z", "gate"), D(-14, -76, "x", "steel", { flip = true }), D(14, -76, "x", "steel"),
	D(-6, -42, "x", "steel", { flip = true }), D(6, -42, "x", "steel"), D(0, -20, "z", "gate"),
	D(-40, 2, "x", "steel", { flip = true }), D(40, 2, "x", "steel"), D(0, 24, "z", "gate", { flip = true }),
	D(-6, 35, "x", "frame"), D(6, 35, "x", "frame"), D(-0.5, 46, "z", "steel", { flip = true }),
}
for _, d in A do doorway(g, d, YA) end
do
	local Y = YA
	local e = R(Y, A, -14, -90, 14, -62, 12, "concrete", "Entry")
	furn(g, "Sandbags", P(-7, Y, -68)); furn(g, "Sandbags", P(7, Y, -68)); prop(g, "ArmyCrate", P(-11, Y, -86)); prop(g, "ArmyCrate", P(-11, Y + 2.6, -86, 12))
	sign("ЛАБОРАТОРИЯ Х-16", 0, Y + 11, -62.9, 180, 11, 1.4); lamp("bulb", 0, Y + 12, -74, WARM, 1.8, 28); lamp("cage", 6.4, Y + 10.2, -62.9, RED, 1, 14, 180)
	litter(g, e, rng, { rubble = 2, puddle = 1 })

	local gd = R(Y, A, -38, -90, -14, -64, 10, "office", "Guard")
	furn(g, "Bed", P(-35, Y, -84)); furn(g, "Bed", P(-29.6, Y, -84)); put(g, "Office", P(-20, Y, -68, 180)); put(g, "Chair", P(-20, Y, -71.4, 0)); put(g, "Terminal", P(-22, Y + 3, -68, 180), { scale = 0.85 })
	for i = 0, 3 do furn(g, "Locker", P(-36 + i * 2.35, Y, -66, 180)) end
	furn(g, "Rack", P(-18, Y, -88), { scale = 0.8 }); sign("ДЕЖУРНАЯ", -13.1, Y + 9, -76, 90, 3.6); lamp("tube", -26, Y + 10, -77, WARM, 1.5, 26); litter(g, gd, rng, { paper = 3, rubble = 1 })

	local wd = R(Y, A, 14, -90, 38, -64, 10, "tile", "Wardrobe", { noPipe = true })
	for i = 0, 6 do furn(g, "Locker", P(17 + i * 2.5, Y, -88)) end
	for i = 0, 4 do furn(g, "Locker", P(26 + i * 2.35, Y, -66, 180)) end
	for _, x in { 20, 28 } do den(g, "Bench", P(x, Y, -77)) end
	put(g, "MedCabinet", P(36.4, Y, -80, -90)); put(g, "Gurney", P(33, Y, -74, 8)); sign("САНПРОПУСКНИК", 13.1, Y + 9, -76, -90, 4.4); lamp("tube", 26, Y + 10, -77, COLD, 1.4, 26); litter(g, wd, rng, { puddle = 2, paper = 1 })

	local c = R(Y, A, -6, -62, 6, -20, 11, "tile", "Corridor")
	for i, z in { -54, -41, -28 } do lamp("tube", 0, Y + 11, z, if i == 2 then RED else COLD, 1.5, 24, 90) end
	put(g, "Gurney", P(3.6, Y, -52, -4)); put(g, "PipeRun", P(-5.1, Y + 7.4, -52, 90)); sign("СТОЛОВАЯ", -5.1, Y + 9, -42, 90, 3.6); sign("АРХИВ ОПЫТОВ", 5.1, Y + 9, -42, -90, 4); litter(g, c, rng, { paper = 3, puddle = 1, shard = 8 })

	local k = R(Y, A, -44, -60, -6, -26, 10, "orange", "Canteen")
	for _, q in { { -34, -50 }, { -22, -50 }, { -34, -38 }, { -22, -38 } } do furn(g, "Desk", P(q[1], Y, q[2], rng:NextInteger(-8, 8))); put(g, "Chair", P(q[1] - 2, Y, q[2] + 4, 180 + rng:NextInteger(-30, 30))); put(g, "Chair", P(q[1] + 3, Y, q[2] - 4, rng:NextInteger(-30, 30))) end
	put(g, "Shelving", P(-42.4, Y, -52, 90)); put(g, "Shelving", P(-42.4, Y, -45, 90)); furn(g, "Cabinet", P(-42.4, Y, -34, 90)); put(g, "Blackboard", P(-25, Y + 4, -59.1)); furn(g, "Radio", P(-34, Y + 3.1, -50), { solid = false })
	lamp("tube", -34, Y + 10, -44, WARM, 1.4, 26); lamp("tube", -18, Y + 10, -44, WARM, 0.9, 22); litter(g, k, rng, { paper = 2, rubble = 2, puddle = 1, shard = 10 })

	local r = R(Y, A, 6, -60, 44, -26, 10, "office", "Records")
	for i = 0, 3 do for j = 0, 1 do put(g, "Shelving", P(13 + i * 8, Y, -52 + j * 13, 90)) end end
	for i = 0, 5 do put(g, "Files", P(18 + i * 2, Y, -58.6)) end
	put(g, "Office", P(36, Y, -30, 180)); put(g, "Chair", P(36, Y, -33.4, 10)); put(g, "Terminal", P(34, Y + 3, -30, 180), { scale = 0.85 }); put(g, "Bookcase", P(24, Y, -27.4, 180)); put(g, "Bookcase", P(18, Y, -27.4, 180))
	lamp("tube", 18, Y + 10, -45, WARM, 1.1, 24); lamp("tube", 34, Y + 10, -42, WARM, 1.5, 26); litter(g, r, rng, { paper = 8 })

	-- зал образцов: колбы в два ряда
	local h = R(Y, A, -40, -20, 40, 24, 16, "tile", "Samples")
	local who = { "Crawler", false, "Shade", "Bloater", false, "Puppeteer", "Gnawer", "Crawler", false, "Howler" }
	for i = 0, 9 do
		local col, side = i % 5, if i < 5 then -1 else 1
		local x = ({ -32, -20, -10.5, 20, 32 })[col + 1]
		local z = 2 + side * 15
		if not (math.abs(x) < 12 and side > 0) then
			vat(g, P(x, Y, z, if side < 0 then 0 else 180), who[i + 1] or nil, C(150, 170, 130), 1)
			rod(g, P(x, Y + 13.8, z).Position, P(x, Y + 16, z).Position, 1.3, M.CorrodedMetal, C(112, 88, 70)); rod(g, P(x, Y + 0.3, z).Position, P(x * 0.4, Y + 0.3, 2).Position, 0.5, M.Rubber, C(34, 34, 32))
		end
	end
	put(g, "Console", P(0, Y, 2, 180)); put(g, "Console", P(-26, Y, 2, 90), { scale = 0.8 }); put(g, "Mainframe", P(12, Y, -18)); put(g, "Mainframe", P(38, Y, 16, -90)); put(g, "Duct", P(0, Y + 14, -19))
	lamp("bulb", -24, Y + 16, 2, ACID, 1.4, 34, 4); lamp("bulb", 0, Y + 16, 2, TEAL, 1.5, 34, 4); lamp("bulb", 24, Y + 16, 2, ACID, 1.3, 34, 4)
	sign("ЗАЛ ОБРАЗЦОВ. РУКАМИ НЕ ТРОГАТЬ", 0, Y + 12, -19.1, 0, 12, 1.3, true); litter(g, h, rng, { shard = 40, puddle = 6, liquid = C(66, 88, 48), paper = 3 })

	local cl = R(Y, A, -80, -16, -40, 20, 9, "tile", "Cells", { noPipe = true })
	for i = 0, 2 do
		local z = -10 + i * 11.6
		put(g, "Bars", P(-66, Y, z, 90)); if i < 2 then part(g, P(-73, Y + 4.5, z + 5.8), V3(13, 9, 0.6), M.CeramicTiles, C(92, 122, 116), true) end
		furn(g, "Bed", P(-76, Y, z), { scale = 0.85 }); furn(g, "Can", P(-70, Y, z + 1), { solid = false })
	end
	for _, q in { { -14.6, 1.2 }, { -4.2, 3.6 }, { 7.4, 3.6 }, { 18.2, 2 } } do part(g, P(-66, Y + 4.5, q[1]), V3(0.5, 9, q[2]), M.CorrodedMetal, C(96, 78, 66), true) end
	body(g, "NPCModels", "Bandit_Scout", P(-72, Y + 0.9, 1.6) * CFrame.Angles(-math.pi / 2, 0, 1)); put(g, "Office", P(-50, Y, 16, 180)); put(g, "Chair", P(-50, Y, 12.6)); put(g, "Gurney", P(-52, Y, -10, 12)); put(g, "OpTable", P(-46, Y, -9))
	lamp("tube", -53, Y + 9, 2, TEAL, 1.4, 24, 90); lamp("tube", -72, Y + 9, 2, RED, 0.9, 18, 90); sign("ПОДОПЫТНЫЕ 1-3", -60, Y + 7.8, -15.1, 0, 5); litter(g, cl, rng, { puddle = 3, shard = 8, liquid = C(66, 28, 22) })

	local l = R(Y, A, 40, -16, 80, 20, 11, "lab", "Lab")
	for i = 0, 3 do put(g, "LabBench", P(47 + i * 9, Y, -13.4)); put(g, ({ "Glassware", "Microscope", "Scope", "Glassware" })[i + 1], P(46 + i * 9, Y + 3.1, -13)) end
	put(g, "OpTable", P(62, Y, 4, 90)); body(g, "NPCModels", "Drifter_Rookie", P(62, Y + 3.7, 4, 90) * CFrame.Angles(-math.pi / 2, 0, 0), 0.9); put(g, "OpLamp", P(62, Y + 8.6, 4)); lamp("tube", 62, Y + 11, 6, COLD, 1.6, 26); lamp("tube", 48, Y + 11, -2, COLD, 1, 22, 90); lamp("tube", 74, Y + 11, -2, TEAL, 1, 22, 90)
	for i = 0, 2 do put(g, "FumeHood", P(54 + i * 7.4, Y, 17.6, 180)) end
	put(g, "MedCabinet", P(78.4, Y, 2, -90)); put(g, "MedCabinet", P(78.4, Y, 7, -90)); put(g, "Mainframe", P(78, Y, -6, -90)); put(g, "Gurney", P(46, Y, 12, 86)); litter(g, l, rng, { paper = 3, shard = 14, puddle = 2, liquid = C(66, 28, 22) })

	local s = R(Y, A, -6, 24, 6, 46, 10, "steel", "Lock", { noPipe = true }); lamp("tube", 0, Y + 10, 31, RED, 1.3, 18); lamp("tube", 0, Y + 10, 41, RED, 0.9, 16); litter(g, s, rng, { puddle = 1 })
	sign("ЭТАЖ Б: ЩИТ ПИТАНИЯ И ПУЛЬТ БЛОКИРОВКИ", 0, Y + 9, 45.1, 180, 9, 0.9, true)
	local st = R(Y, A, -44, 24, -6, 46, 11, "dark", "Store")
	for i = 0, 3 do put(g, "Shelving", P(-40 + i * 7, Y, 26)) end; prop(g, "WoodCrateIron", P(-34, Y, 38, 12)); prop(g, "WoodCrate", P(-29, Y, 40, 40)); prop(g, "Barrel", P(-40, Y, 42)); prop(g, "Barrel", P(-37.6, Y, 43)); furn(g, "Pallets", P(-18, Y, 41, 4)); lamp("cage", -43.1, Y + 7.6, 35, ORANGE, 1.4, 24, 90); litter(g, st, rng, { rubble = 4, puddle = 1 })
	local ds = R(Y, A, 6, 24, 44, 46, 12, "steel", "Diesel")
	put(g, "Generator", P(20, Y, 32)); put(g, "Generator", P(34, Y, 32)); put(g, "Fusebox", P(43.1, Y + 1.8, 35, -90)); prop(g, "Barrel", P(40, Y, 43)); prop(g, "Barrel", P(37.6, Y, 43)); rod(g, P(20, Y + 5, 30).Position, P(20, Y + 12, 30).Position, 0.9, M.CorrodedMetal, C(112, 88, 70)); rod(g, P(34, Y + 5, 30).Position, P(34, Y + 12, 30).Position, 0.9, M.CorrodedMetal, C(112, 88, 70)); lamp("bulb", 26, Y + 12, 40, ORANGE, 1.6, 30); litter(g, ds, rng, { puddle = 3 })
end
task.wait()

-- ============================================================ Этаж Б
local B = {
	D(20, 54, "x", "steel"), D(20, 75, "x", "frame"), D(52, 30, "z", "gate"), D(46, 0, "x", "steel"), D(34.8, 0, "x", "none", { w = 9, h = 9.4 }),
	D(52, -30, "z", "gate"), D(20, -60, "x", "steel"), D(-20, -60, "x", "steel"), D(-52, -30, "z", "steel"), D(-46, 0, "x", "steel"), D(-34.8, 0, "x", "none", { w = 9, h = 9.4 }),
	D(-52, 50, "z", "frame"), D(-20, 75, "x", "frame"), D(-58, -4, "x", "steel"),
}
for _, d in B do doorway(g, d, YB) end
well(-4, 46, YA, 11, { D(-0.5, 46, "z", "steel", { up = 40 }), B[1] }, false, "StairAB")
task.wait()
do
	local Y = YB
	local m = R(Y, B, 20, 30, 84, 86, 18, "steel", "Machines")
	for i = 0, 2 do put(g, "Generator", P(38 + i * 15, Y, 60), { scale = 1.3 }); put(g, "Pump", P(38 + i * 15, Y, 76, 90), { scale = 1.2 }); rod(g, P(38 + i * 15, Y + 6, 58).Position, P(38 + i * 15, Y + 18, 58).Position, 1.4, M.CorrodedMetal, C(112, 88, 70)) end
	for _, q in { { 11, 1.5 }, { 14, 1 } } do rod(g, P(21, Y + q[1], 84).Position, P(83, Y + q[1], 84).Position, q[2], M.CorrodedMetal, C(118, 84, 62)); rod(g, P(82, Y + q[1], 31).Position, P(82, Y + q[1], 85).Position, q[2], M.Metal, C(120, 126, 116)) end
	for i = 0, 3 do put(g, "Mainframe", P(82.4, Y, 40 + i * 4.4, -90)) end
	put(g, "Fusebox", P(83.1, Y + 1.4, 66, -90), { scale = 1.3 }); put(g, "Console", P(79, Y, 72, -90), { scale = 0.9 }); prop(g, "Barrel", P(24, Y, 34)); prop(g, "Barrel", P(26.4, Y, 33)); prop(g, "WoodCrateIron", P(28, Y, 82, 20)); furn(g, "Spool", P(68, Y, 38, 30))
	for _, q in { { 34, 46 }, { 60, 46 }, { 34, 72 }, { 60, 70 } } do part(g, P(q[1], Y + 9, q[2]), V3(1.8, 18, 1.8), M.Concrete, C(112, 110, 102), true) end
	lamp("bulb", 34, Y + 18, 54, ORANGE, 1.5, 34, 5); lamp("bulb", 62, Y + 18, 54, WARM, 1.6, 36, 5); lamp("bulb", 48, Y + 18, 78, ORANGE, 1.1, 30, 5); lamp("cage", 83.1, Y + 8, 66, RED, 1.8, 24, -90); sign("ЩИТ ПИТАНИЯ УСТАНОВКИ", 83.1, Y + 10, 66, -90, 6, 1, true)
	sign("МАШИННЫЙ ЗАЛ", 21, Y + 10, 54, 90, 6, 1.1); litter(g, m, rng, { puddle = 6, rubble = 5, shard = 10 })

	local st = R(Y, B, -20, 62, 20, 88, 11, "dark", "Spares")
	for i = 0, 4 do put(g, "Shelving", P(-15 + i * 7, Y, 86.2, 180)) end; for i = 0, 2 do put(g, "Shelving", P(-12 + i * 9, Y, 64)) end; prop(g, "ArmyCrate", P(-4, Y, 76, 30)); prop(g, "WoodCrate", P(2, Y, 78, 10)); lamp("cage", 0, Y + 8, 87.1, ORANGE, 1.4, 26, 180); litter(g, st, rng, { rubble = 3, paper = 2 })
	local b = R(Y, B, -70, 50, -20, 88, 11, "orange", "Barracks")
	for i = 0, 4 do furn(g, "Bed", P(-65 + i * 8, Y, 82)); furn(g, "Locker", P(-61 + i * 8, Y, 86.6, 180)) end
	for i = 0, 2 do furn(g, "Bed", P(-40 + i * 6, Y, 56)) end; furn(g, "Desk", P(-60, Y, 66, 90)); put(g, "Chair", P(-56, Y, 66, -90)); furn(g, "Guitar", P(-34, Y, 68), { solid = false }); body(g, "NPCModels", "Military_Trooper", P(-48, Y + 0.9, 72) * CFrame.Angles(-math.pi / 2, 0, 0.6))
	lamp("tube", -52, Y + 11, 70, WARM, 1.3, 28); lamp("tube", -32, Y + 11, 70, WARM, 0.8, 22); sign("КАЗАРМА ОХРАНЫ", -45, Y + 9, 50.9, 0, 6); litter(g, b, rng, { paper = 4, rubble = 2, puddle = 1, liquid = C(66, 28, 22) })

	local ce = R(Y, B, 46, -30, 58, 30, 11, "tile", "CorridorEast")
	for i, z in { -22, -8, 8, 22 } do lamp("tube", 52, Y + 11, z, if i == 3 then RED else COLD, 1.4, 22, 90) end; put(g, "Gurney", P(55.6, Y, 14, 4)); put(g, "PipeRun", P(57.1, Y + 7.4, -14, -90)); sign("К ШАХТЕ", 46.9, Y + 9, 0, 90, 3.4); litter(g, ce, rng, { paper = 3, puddle = 2, shard = 8 })
	local cw = R(Y, B, -58, -30, -46, 50, 11, "tile", "CorridorWest")
	for i, z in { -22, -6, 10, 26, 42 } do lamp("tube", -52, Y + 11, z, if i % 2 == 0 then RED else COLD, 1.3, 22, 90) end; put(g, "MedCabinet", P(-57, Y, 20, 90)); put(g, "Bookcase", P(-57, Y, 32, 90)); sign("К ШАХТЕ", -46.9, Y + 9, 0, -90, 3.4); sign("ВНИЗ. ЭТАЖ В", -57.1, Y + 9, -4, 90, 4.4, 0.9, true); litter(g, cw, rng, { paper = 2, puddle = 3, rubble = 2 })
	for _, s in { -1, 1 } do
		local k = if s > 0 then R(Y, B, 34.8, -7, 46, 7, 10, "steel", "BalconyEast", { noPipe = true }) else R(Y, B, -46, -7, -34.8, 7, 10, "steel", "BalconyWest", { noPipe = true })
		put(g, "Console", P(s * 41, Y, -4.6), { scale = 0.7 }); lamp("tube", s * 40, Y + 10, 0, RED, 1.2, 18, 90); litter(g, k, rng, { paper = 1 })
	end

	local ob = R(Y, B, 20, -80, 84, -30, 13, "lab", "Observation")
	for i = 0, 2 do -- боксы за стеклом
		local x = 36 + i * 18
		put(g, "OpTable", P(x, Y, -73)); body(g, if i == 1 then "MutantModels" else "NPCModels", ({ "Drifter_Green", "Crawler", "Military_Trooper" })[i + 1], P(x, Y + 3.7, -73) * CFrame.Angles(-math.pi / 2, 0, 0), 0.9); put(g, "OpLamp", P(x, Y + 8.6, -73)); lamp("tube", x, Y + 13, -74, COLD, 1.3, 20)
		for _, s in { -1, 1 } do part(g, P(x + s * 8.6, Y + 5.5, -73), V3(0.6, 11, 13), M.CeramicTiles, C(98, 132, 124), true) end
		part(g, P(x - 3, Y + 1.5, -66.4), V3(10.6, 3, 0.6), M.CeramicTiles, C(98, 132, 124), true)
		local gl = part(g, P(x - 3, Y + 6.5, -66.4), V3(10.6, 7, 0.2), M.Glass, C(150, 184, 176), true); gl.Transparency = 0.7
		part(g, P(x, Y + 10.5, -66.4), V3(17.2, 1, 0.8), M.Metal, C(104, 112, 106), true); sign("БОКС " .. tostring(i + 1), x - 3, Y + 10.5, -65.9, 0, 3, 0.7)
	end
	for i = 0, 3 do put(g, "LabBench", P(40 + i * 11, Y, -52, if i % 2 == 0 then 0 else 180)); put(g, ({ "Scope", "Glassware", "Microscope", "Glassware" })[i + 1], P(40 + i * 11, Y + 3.1, -52)) end
	put(g, "Mainframe", P(82.4, Y, -44, -90)); put(g, "Mainframe", P(82.4, Y, -39.6, -90)); put(g, "FumeHood", P(66, Y, -32.6, 180)); put(g, "FumeHood", P(74, Y, -32.6, 180)); put(g, "MedCabinet", P(30, Y, -32, 180)); put(g, "Gurney", P(28, Y, -48, 30))
	lamp("tube", 34, Y + 13, -48, COLD, 1.4, 28); lamp("tube", 60, Y + 13, -46, TEAL, 1.3, 28); sign("БОКСЫ НАБЛЮДЕНИЯ", 52, Y + 11, -30.9, 180, 7, 1.1); litter(g, ob, rng, { shard = 26, paper = 5, puddle = 4, liquid = C(66, 28, 22) })

	local le = R(Y, B, -20, -84, 20, -42, 14, "office", "Lecture")
	put(g, "Blackboard", P(0, Y + 4, -83.1), { scale = 1.8 }); furn(g, "Desk", P(0, Y, -76)); put(g, "Console", P(13, Y, -79, -20), { scale = 0.8 })
	for r = 0, 2 do for i = -2, 2 do if rng:NextNumber() < 0.8 then put(g, "Chair", P(i * 5.4 + rng:NextNumber(-0.6, 0.6), Y, -66 + r * 7, rng:NextNumber(160, 200))) end end end
	lamp("bulb", 0, Y + 14, -74, WARM, 1.7, 30, 3); lamp("tube", 0, Y + 14, -52, WARM, 0.9, 24); sign("СИГНАЛ НЕ СЛУШАЮТ. СИГНАЛ СЛУШАЕТ", 0, Y + 12.9, -83.1, 0, 15, 1.2, true); litter(g, le, rng, { paper = 9 })

	local di = R(Y, B, -84, -80, -20, -30, 12, "office", "Director")
	for _, q in { { -46, -69, 22 }, { -46, -38.5, 15.4 } } do part(g, P(q[1], Y + 6, q[2]), V3(0.8, 12, q[3]), M.Plaster, C(168, 158, 130), true) end -- перегородка, проход посередине
	put(g, "Office", P(-34, Y, -72)); put(g, "Chair", P(-34, Y, -75.6, 8)); put(g, "Files", P(-27, Y, -78.4)); put(g, "Files", P(-25, Y, -78.4)); put(g, "Bookcase", P(-40, Y, -78.4)); furn(g, "Cabinet", P(-22, Y, -40, -90))
	put(g, "Office", P(-70, Y, -58, 90)); put(g, "Chair", P(-73.6, Y, -58, 90)); for i = 0, 4 do put(g, "Bookcase", P(-78 + i * 5.2, Y, -78.4)) end; put(g, "Safe", P(-81.6, Y, -36, 60)); put(g, "Pedestal", P(-52, Y, -74)); exhibit(g, P(-80, Y, -68, 90), "art_nightstar")
	put(g, "Console", P(-66, Y, -33.4, 180)); put(g, "Mainframe", P(-74, Y, -32.6, 180)); put(g, "Mainframe", P(-57.4, Y, -32.6, 180)); sign("ПУЛЬТ БЛОКИРОВКИ", -66, Y + 8, -30.9, 180, 5.6, 1, true); lamp("cage", -66, Y + 9.8, -30.9, RED, 1.8, 24, 180)
	lamp("bulb", -68, Y + 12, -56, WARM, 1.7, 32, 2.6); lamp("tube", -33, Y + 12, -56, WARM, 1.2, 28, 90); sign("НАЧАЛЬНИК ОБЪЕКТА", -45.5, Y + 9, -66, 90, 6); litter(g, di, rng, { paper = 10 })
end
task.wait()

-- ============================================================ Этаж В и шахта
local V = {
	D(-78.6, 8, "z", "steel"), D(-40, 58, "x", "gate"), D(0, 46, "z", "gate"), D(0, 34.8, "z", "none", { w = 9, h = 9.4 }), D(0, -34.8, "z", "steel", { flip = true }),
	D(34.8, 0, "x", "steel"), D(20, -52, "x", "steel"), D(-20, -52, "x", "steel", { flip = true }),
}
for _, d in V do doorway(g, d, YC) end
well(-82, -8, YB, 11, { D(-58, -4, "x", "steel", { up = 40 }), V[1] }, true, "StairBC")
drum(g, OX, OZ, YC, 34, 60, { [0] = { { 4.7, 8.2, 0 }, { 9, 9.4, 40 } }, [4] = { { 9, 9.4, 0 } }, [8] = { { 9, 9.4, 40 } }, [12] = { { 4.7, 8.2, 0 } } }, M.Concrete, C(104, 108, 102))
task.wait()
do
	local Y = YC
	put(g, "BrainRig", P(0, Y, 0), { scale = 1.6 })
	for i = 0, 3 do local t = i * math.pi / 2 + 0.6; rod(g, P(math.cos(t) * 5, Y + 46, math.sin(t) * 5).Position, P(math.cos(t) * 9, Y + 60, math.sin(t) * 9).Position, 1.6, M.CorrodedMetal, C(112, 88, 70)) end
	for _, q in { { 9, 2.8, 50 }, { 26, 3.2, 60 }, { 44, 2, 50 } } do
		local c = part(g, P(0, Y + q[1], 0), V3(4, 0.2, 4), M.Neon, C(150, 208, 124), false); c.Name, c.Transparency, c.CastShadow = "BrainGlow", 1, false; light(c, C(168, 226, 130), q[2], q[3], 0.12)
	end
	-- кольцо мостков на уровне этажа Б
	local YR = YB
	for i = 0, 15 do
		local t = i * math.pi / 8
		local out = V3(math.cos(t), 0, math.sin(t))
		local o = P(0, YR, 0).Position
		local at = o + out * 30.9
		put(g, "Grating", CFrame.lookAt(at, at + out), { scale = 1.54 })
		local a, b = math.pi / 16 + t, -math.pi / 16 + t
		local pa, pb = o + V3(math.cos(a), 0, math.sin(a)) * 28.3, o + V3(math.cos(b), 0, math.sin(b)) * 28.3
		for _, v in { 1.7, 3.4 } do rod(g, pa + V3(0, v, 0), pb + V3(0, v, 0), 0.26, M.CorrodedMetal, C(118, 86, 62)) end
		rod(g, pa, pa + V3(0, 3.5, 0), 0.3, M.CorrodedMetal, C(118, 86, 62))
		local mid = (pa + pb) / 2
		local s = part(g, CFrame.lookAt(mid, mid + out) * CF(0, 2, 0), V3((pa - pb).Magnitude, 4, 0.3), M.Metal, C(120, 120, 114), true); s.Name, s.Transparency, s.CastShadow = "Solid", 1, false
		rod(g, at - out * 1.4 - V3(0, 0.3, 0), at + out * 3 - V3(0, 6, 0), 0.4, M.CorrodedMetal, C(104, 82, 66))
		if i % 4 == 2 then local w = o + out * 33; cage(g, w.X, w.Y + 9, w.Z, 90 - math.deg(t) + 180, ORANGE, 1.7, 30); cage(g, w.X, Y + 10, w.Z, 90 - math.deg(t) + 180, RED, 1.6, 30) end
	end
	for _, a in { 40, 140, 215, 320 } do local t = math.rad(a); local p = P(math.cos(t) * 23, Y, math.sin(t) * 23).Position; put(g, "Console", CFrame.lookAt(p, P(0, Y, 0).Position), { scale = 0.85 }) end
	for i = 0, 11 do local t = i * math.pi / 6 + 0.2; rod(g, P(math.cos(t) * 11, Y + 0.3, math.sin(t) * 11).Position, P(math.cos(t + 0.2) * 32.6, Y + 0.3, math.sin(t + 0.2) * 32.6).Position, 0.6, M.Rubber, C(36, 36, 34)) end
	for _, a in { 75, 110, 255, 290, 25, 165 } do local t = math.rad(a); put(g, "Mainframe", CFrame.lookAt(P(math.cos(t) * 31.6, Y, math.sin(t) * 31.6).Position, P(0, Y, 0).Position) * yaw(180)) end -- за них можно встать от кукловода
	for _, a in { 60, 120, 200, 240, 300, 345 } do local t = math.rad(a); part(g, CFrame.lookAt(P(math.cos(t) * 17, Y + 2.5, math.sin(t) * 17).Position, P(0, Y + 2.5, 0).Position), V3(6, 5, 1.6), M.Concrete, C(116, 114, 106), true) end
	litter(g, { x0 = OX - 22, x1 = OX + 22, z0 = OZ - 22, z1 = OZ + 22, y = Y }, rng, { paper = 4, puddle = 5, liquid = C(60, 80, 44) })

	local f = R(Y, V, -90, 8, -40, 70, 14, "dark", "Flooded")
	local w = part(g, P(-65, Y + 0.45, 42), V3(48, 0.1, 52), M.SmoothPlastic, C(38, 48, 38), false); w.Transparency, w.Reflectance, w.CastShadow, w.Name = 0.25, 0.08, false, "Water"
	for i = 0, 2 do put(g, "Pump", P(-80, Y, 26 + i * 15, 90), { scale = 1.5 }); rod(g, P(-80, Y + 10, 26 + i * 15).Position, P(-88.6, Y + 10, 26 + i * 15).Position, 1.6, M.CorrodedMetal, C(112, 82, 62)) end
	for i = 0, 5 do put(g, "Grating", P(-62, Y + 1.5, 20 + i * 7.9, 90)) end; for i = 0, 1 do put(g, "Grating", P(-56 + i * 7.9, Y + 1.5, 59.4)) end
	for _, q in { { -62, 16.2, 0 }, { -44, 59.4, 90 } } do part(g, P(q[1], Y + 0.5, q[2], q[3]) * CFrame.Angles(math.rad(if q[3] == 0 then -20 else -20), 0, 0), V3(4, 0.3, 4.4), M.DiamondPlate, C(94, 94, 90), true) end
	for _, q in { { -70, 50 }, { -50, 30 } } do part(g, P(q[1], Y + 7, q[2]), V3(2, 14, 2), M.Concrete, C(92, 92, 88), true) end
	prop(g, "Barrel", P(-46, Y, 14)); prop(g, "WoodCrate", P(-50, Y, 64, 30)); lamp("bulb", -64, Y + 14, 24, TEAL, 1.5, 32, 4); lamp("bulb", -62, Y + 14, 54, ACID, 1.1, 30, 4); lamp("cage", -40.9, Y + 11, 52, RED, 1.5, 22, -90); litter(g, f, rng, { rubble = 6 })

	local t = R(Y, V, -40, 46, 40, 88, 15, "brick", "Pipes")
	for i, q in { { 52, 3 }, { 9.5, 2.2 }, { 12.6, 1.4 } } do if i > 1 then for _, z in { 84.6, 81 } do rod(g, P(-39, Y + q[1], z).Position, P(39, Y + q[1], z).Position, q[2], M.CorrodedMetal, C(122, 82, 58)) end end end
	for _, x in { -24, 0, 24 } do part(g, P(x, Y + 7.5, 76), V3(2.4, 15, 2.4), M.Brick, C(124, 84, 68), true); rod(g, P(x, Y + 1.4, 78).Position, P(x, Y + 9.5, 84).Position, 1, M.CorrodedMetal, C(112, 82, 62)) end
	for _, q in { { -14, 62, 20 }, { 16, 66, -30 }, { 30, 56, 80 } } do furn(g, "Spool", P(q[1], Y, q[2], q[3])) end; prop(g, "WoodCrateIron", P(-30, Y, 52, 8)); prop(g, "ArmyCrate", P(34, Y, 84, 20)); furn(g, "Pallets", P(24, Y, 82)); furn(g, "Sandbags", P(0, Y, 56, 180)); furn(g, "Sandbags", P(-8, Y, 57, 200))
	lamp("bulb", -24, Y + 15, 64, ORANGE, 1.4, 32, 4); lamp("bulb", 20, Y + 15, 64, ORANGE, 1.4, 32, 4); lamp("cage", 5.6, Y + 10.4, 47, RED, 1.5, 20, 0); sign("ШЛЮЗ", 0, Y + 11, 46.9, 0, 4, 1.2, true); litter(g, t, rng, { rubble = 8, puddle = 5 })
	local k = R(Y, V, -7, 34.8, 7, 46, 10, "steel", "ShaftLock", { noPipe = true }); lamp("tube", 0, Y + 10, 40, RED, 1.4, 18); litter(g, k, rng, { puddle = 1 })

	local sp = R(Y, V, 34.8, -22, 84, 22, 13, "tile", "Specimens")
	for i = 0, 3 do for _, s in { -1, 1 } do local b = rng:NextNumber(); vat(g, P(46 + i * 10.4, Y, s * 16, if s > 0 then 180 else 0), if b < 0.25 then nil else ({ "Shade", "Crawler", "Bloater", "Gnawer" })[rng:NextInteger(1, 4)], C(150, 170, 130), 0.95) end end
	put(g, "Console", P(60, Y, 0, -90)); put(g, "Mainframe", P(82.4, Y, 4, -90)); put(g, "Mainframe", P(82.4, Y, -4, -90)); lamp("bulb", 50, Y + 13, 0, ACID, 1.2, 28, 3); lamp("bulb", 72, Y + 13, 0, TEAL, 1.2, 28, 3); litter(g, sp, rng, { shard = 30, puddle = 5, liquid = C(66, 88, 48) })

	local p = R(Y, V, -20, -70, 20, -34.8, 13, "concrete", "PsiControl")
	put(g, "Console", P(-8, Y, -66.6)); put(g, "Console", P(8, Y, -66.6)); put(g, "Fusebox", P(0, Y + 1.4, -69.1), { scale = 1.2 }); for i = 0, 3 do put(g, "Mainframe", P(-18.4, Y, -64 + i * 4.4 - (if i > 1 then -8 else 0), 90)); put(g, "Mainframe", P(18.4, Y, -64 + i * 4.4 - (if i > 1 then -8 else 0), -90)) end; put(g, "Office", P(-8, Y, -40, 180)); put(g, "Terminal", P(-10, Y + 3, -40, 180), { scale = 0.85 })
	lamp("bulb", 0, Y + 13, -52, WARM, 1.9, 32); lamp("cage", 0, Y + 9.6, -69.1, RED, 1.4, 16); sign("РУБИЛЬНИК «БЕТА»", 0, Y + 8.2, -68.3, 0, 5, 0.9, true); litter(g, p, rng, { paper = 6, puddle = 1 })
	local cf = R(Y, V, -56, -72, -20, -40, 11, "office", "Chief")
	put(g, "Office", P(-44, Y, -56, 90)); put(g, "Chair", P(-47.4, Y, -56, 90)); for i = 0, 4 do put(g, "Bookcase", P(-51 + i * 5.2, Y, -70.4)) end; put(g, "Safe", P(-53.6, Y, -43, 60)); put(g, "Mainframe", P(-34, Y, -41.6, 180)); put(g, "Files", P(-28, Y, -41.6, 180)); body(g, "NPCModels", "Researcher_Scientist", P(-40, Y + 0.9, -62) * CFrame.Angles(-math.pi / 2, 0, 0.4)); lamp("bulb", -38, Y + 11, -56, WARM, 1.6, 28, 2.6); litter(g, cf, rng, { paper = 7 })
	local lf = R(Y, V, 20, -68, 46, -40, 14, "steel", "Lift", { noPipe = true })
	for _, q in { { 34, -62 }, { 42, -62 }, { 34, -54 }, { 42, -54 } } do part(g, P(q[1], Y + 7, q[2]), V3(0.6, 14, 0.6), M.CorrodedMetal, C(118, 86, 62), true) end
	part(g, P(38, Y + 0.3, -58), V3(8, 0.6, 8), M.DiamondPlate, C(96, 96, 90), true); put(g, "Bars", P(38, Y, -62.6)); ladder(38, Y + 0.6, -61.6, 13.4, 0); lamp("cage", 45.1, Y + 9, -48, ORANGE, 1.6, 26, -90); lamp("cage", 29, Y + 9, -67.1, WARM, 1.5, 26); sign("АВАРИЙНЫЙ ВЫХОД", 38, Y + 9.6, -53.6, 0, 5, 1); litter(g, lf, rng, { rubble = 2 })
end
task.wait()

-- ============================================================ Метки
region("Region_VaultBeta", OX - 92, OX + 92, OZ - 94, OZ + 92, YC - 4, YA + 16)
shift("VaultBeta", "Shelter_VaultBeta", CF(OX, (YC + YA) / 2 + 6, OZ), V3(184, 100, 186))
shift("VaultBeta", "Quest_beta_shutdown", P(0, YC + 3.4, -67.6))
shift("VaultBeta", "MutantSpawn_BetaPuppeteer", P(8, YC + 1.7, -24))
G.MutantSpawn_BetaPuppeteer:SetAttribute("TerritoryRadius", 30)
local function lever(name: string, cf: CFrame, id: string, title: string, act: string)
	local q = copy(G, "Quest_swamp_eco_beacon", name, cf, { ObjectiveId = id, RegionId = "vault_beta", QuestId = "side_node_beta", DisplayName = title, InteractionText = act })
	for _, d in q:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
	end
end
lever("Quest_x16_power", P(81.6, YB + 4, 66), "cut_x16_power", "Щит питания установки", "Снять питание")
lever("Quest_x16_lock", P(-66, YB + 4, -35), "open_x16_lock", "Пульт блокировки", "Снять блокировку")
do
	local a = mark(G, "Zone_Anomaly", "Anomaly_x16_brain", P(0, YC + 6, 0), V3(1, 1, 1), {
		AnomalyId = "x16_brain", AnomalyType = "Psi", RegionId = "vault_beta", Radius = 36, Damage = 5, TriggerCooldown = 3,
		ArtifactSpawnChance = 0, ArtifactTier = 4, IsActive = true, LastTriggeredAt = 0, QuietAfter = "shutdown_beta_emitter",
	})
	a.CanQuery = false
end
local function zombies(id: string, name: string, x: number, y: number, z: number, n: number, radius: number)
	mark(G, "Zone_NpcSpawn", name, P(x, y + 2, z), V3(2, 1, 2), { SpawnId = id, Faction = "Mutants", NpcArchetype = "zombie", Count = n, PatrolRadius = radius, DangerTier = 3, RegionId = "vault_beta", RespawnSeconds = 900, PatrolRouteId = "" })
end
zombies("beta_lost_canteen", "NpcSpawn_X16Canteen", -28, YA, -44, 2, 10)
mutant("VaultBeta", "beta_crawlers_01", "MutantSpawn_X16Samples", OX + 14, YA, OZ + 4, "Crawler", 2, 20, 4, 420)
zombies("beta_lost_machines", "NpcSpawn_X16Machines", 52, YB, 50, 3, 18)
zombies("beta_lost_barracks", "NpcSpawn_X16Barracks", -44, YB, 70, 2, 12)
mutant("VaultBeta", "beta_crawlers_02", "MutantSpawn_X16Boxes", OX + 56, YB, OZ - 44, "Crawler", 2, 20, 4, 420)
mutant("VaultBeta", "beta_shade_01", "MutantSpawn_X16Director", OX - 62, YB, OZ - 56, "Shade", 1, 20, 4, 420)
zombies("beta_lost_pipes", "NpcSpawn_X16Pipes", 14, YC, 60, 3, 16)
do
	local src = "Loot_valley_office_01"
	copy(G, src, "Loot_beta_chief", P(-22, YC, -48, -90), { ContainerId = "beta_chief_01", RegionId = "vault_beta", DisplayName = "Шкаф руководителя Х-16", Tier = 4, LootTable = "military_armory" })
	copy(G, src, "Loot_beta_store", P(-42.6, YA, 30, 90), { ContainerId = "beta_store_01", RegionId = "vault_beta", DisplayName = "Шкаф на складе Х-16", Tier = 3 })
	copy(G, src, "Loot_beta_barracks", P(-68.6, YB, 76, 90), { ContainerId = "beta_barracks_01", RegionId = "vault_beta", DisplayName = "Шкаф охраны Х-16", Tier = 4, LootTable = "military_armory" })
	copy(G, src, "Loot_beta_director", P(-82.4, YB, -48, 90), { ContainerId = "beta_director_01", RegionId = "vault_beta", DisplayName = "Шкаф начальника объекта", Tier = 4, LootTable = "lab_classified" })
	copy(G, src, "Loot_beta_specimens", P(82.4, YC, 12, -90), { ContainerId = "beta_specimens_01", RegionId = "vault_beta", DisplayName = "Шкаф образцов", Tier = 4, LootTable = "lab_classified" })
end

-- ============================================================ Переходы: выход на завод и аварийная лестница
do
	local out = G:FindFirstChild("Portal_X16ToYantar") or G:FindFirstChild("Portal_VaultBetaToSwamp")
	out.Name = "Portal_X16ToYantar"
	local function trigger(p: Model, cf: CFrame, size: Vector3, arrival: CFrame)
		p:ClearAllChildren()
		local t = part(p, cf, size, M.SmoothPlastic, C(128, 128, 128), false)
		t.Name, t.Transparency, t.CastShadow, t.CanQuery = "Hatch", 1, false, true
		p.PrimaryPart = t
		p:SetAttribute("Arrival", arrival)
	end
	-- шахта в потолке прихожей, как во всех подземельях (hatches.luau); лестница у дальней стены, лицом к воротам
	local x, z, cy, fy = OX, OZ - 81, YA + 12, YA
	local e = g.Entry.Ceiling
	local a, b, h = e.Position - e.Size / 2, e.Position + e.Size / 2, 2.42
	local sx = Instance.new("Model")
	sx.Name = "ExitShaft"
	sx.Parent = g
	for _, r in { { a.X, x - h, a.Z, b.Z }, { x + h, b.X, a.Z, b.Z }, { x - h, x + h, a.Z, z - h }, { x - h, x + h, z + h, b.Z } } do
		local c = e:Clone()
		c.Size, c.CFrame, c.Name = V3(r[2] - r[1], e.Size.Y, r[4] - r[3]), CF((r[1] + r[2]) / 2, e.Position.Y, (r[3] + r[4]) / 2), "CeilingCut"
		c.Parent = e.Parent
	end
	e:Destroy()
	for _, d in g.Entry:GetChildren() do -- балки и трубы под потолком шахте не мешают
		if d:IsA("BasePart") and d.Position.Y > cy - 2 and d.Name == "Part" and math.abs(d.Position.Z - z) < 3.2 and d.Size.X > 20 then d:Destroy() end
	end
	local day = C(178, 196, 208)
	place(sx, "ExitShaft", CF(x, cy, z), { name = "Shaft", tint = { Concrete = C(112, 110, 102) } })
	local sky = part(sx, CF(x, cy + 15.6, z) * CFrame.Angles(0, 0, math.pi / 2), V3(0.2, 9, 9), M.Neon, day:Lerp(C(0, 0, 0), 0.25), false)
	sky.Shape, sky.Name, sky.CastShadow = Enum.PartType.Cylinder, "Sky", false
	local top = part(sx, CF(x, cy + 10.6, z), V3(0.4, 0.4, 0.4), M.SmoothPlastic, day, false)
	top.Transparency, top.Name = 1, "Daylight"
	local spot = Instance.new("SpotLight")
	spot.Face, spot.Angle, spot.Range, spot.Brightness, spot.Color, spot.Shadows = Enum.NormalId.Bottom, 46, 32, 5, day, true
	spot.Parent = top
	light(top, day, 1.3, 14)
	plate(sx, "ВЫХОД", CF(x - 1.9, fy + 6.2, z - 1.6), 1.7, 0.6, C(188, 180, 150), C(34, 80, 48))
	trigger(out, CF(x, fy + 4, z - 1.3), V3(2.6, 6, 1.4), CFrame.lookAt(V3(x, fy + 3.4, z + 3.6), V3(x, fy + 3.4, z + 12)))
	for k, v in { PortalId = "portal_beta_swamp_exit", TargetPortalId = "portal_swamp_beta_entry", RegionId = "vault_beta", InteractionText = "Подняться наверх", DisplayName = "Лестница в цех завода" } do out:SetAttribute(k, v) end

	-- аварийная лестница: снизу в прихожую, открыта после рубильника
	ladder(12.4, YA, -86, 11.8, -90); sign("АВАРИЙНАЯ ЛЕСТНИЦА", 13.1, YA + 6.4, -83.1, -90, 3, 0.7)
	local function cagePortal(name: string, act: string, id: string, to: string, cf: CFrame, arrival: CFrame)
		local p = copy(G, "Portal_X16ToYantar", name, cf, { PortalId = id, TargetPortalId = to, RegionId = "vault_beta", InteractionText = act, DisplayName = "Аварийная лестница", RequiresObjective = "shutdown_beta_emitter", LockedText = "Решётка на замке. Его держит установка: сначала отключите «Бету»" })
		trigger(p :: Model, cf, V3(4, 7, 4), arrival)
	end
	cagePortal("Portal_X16LiftLow", "Подняться", "portal_x16_lift_low", "portal_x16_lift_top", P(38, YC + 4.4, -60), P(38, YC + 4, -50, 180))
	cagePortal("Portal_X16LiftTop", "Спуститься", "portal_x16_lift_top", "portal_x16_lift_low", P(11.6, YA + 4, -86), P(6, YA + 3.4, -84, 90))
end
return #g:GetDescendants()
