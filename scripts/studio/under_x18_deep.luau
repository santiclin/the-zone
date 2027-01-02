-- ART:under_x18_deep
-- Лаборатория Х-18, этажи Б и В (решение владельца 02.01.2027: подземелья больше в 3 раза). Верхний этаж ставит under_x18.luau.
-- Б (-114): пост, душевые, боксы испытаний, операторская, тёмное отделение, шлюз с кодовым замком; всё вокруг колодца стенда.
-- В (-154): котельная с огнём, дно стенда с разбитой колбой и бегемотом, инкубаторы, камеры, второй кабинет, аварийная лестница.
-- Запуск: Edit, world_kit + lab_kit + этот скрипт, после under_x18.luau. Можно повторять.
local LX = WORLD.Regions.LabX18
local g = fresh(LX, "Deep")
local G = hooks("LabX18")
local A = LX.Architecture
local OX, OZ = 640, -666
local YA, YB, YC = -74.2, -114.2, -154.2
local rng = Random.new(181)
local area = 0
local function P(x: number, y: number, z: number, deg: number?): CFrame return CF(OX + x, y, OZ + z) * yaw(deg or 0) end
local function D(x: number, z: number, axis: string, kind: string, o: any?): Door return door(OX + x, OZ + z, axis, kind, o) end
local function R(y: number, doors: { Door }, x0: number, z0: number, x1: number, z1: number, h: number, style: string, name: string, o: any?): any
	local opt = o or {}
	opt.name = name
	area += (x1 - x0) * (z1 - z0)
	return room(g, y, doors, OX + x0, OZ + z0, OX + x1, OZ + z1, h, style, opt)
end
local function lamp(kind: string, x: number, y: number, z: number, color: Color3, b: number, range: number, turn: number?)
	if kind == "tube" then tube(g, OX + x, y, OZ + z, color, b, range, turn) elseif kind == "bulb" then bulb(g, OX + x, y, OZ + z, turn or 3, color, b, range) else cage(g, OX + x, y, OZ + z, turn or 0, color, b, range) end
end
local function sign(text: string, x: number, y: number, z: number, deg: number, w: number, h: number?, red: boolean?)
	plate(g, text, P(x, y, z, deg), w, h or 0.9, if red then C(150, 40, 32) else C(150, 132, 74), if red then C(232, 222, 196) else C(28, 26, 22))
end
local function pipe(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, d: number, color: Color3?, solid: boolean?) rod(g, P(x0, y0, z0).Position, P(x1, y1, z1).Position, d, M.CorrodedMetal, color or C(112, 84, 64), solid) end
local function block(x: number, y: number, z: number, sx: number, sy: number, sz: number, mat: Enum.Material, color: Color3, deg: number?) return part(g, P(x, y + sy / 2, z, deg), V3(sx, sy, sz), mat, color, true) end
-- перегородки: вдоль X от x0 и вдоль Z от z1 вниз; проёмы { центр от начала, ширина }
local function partX(y: number, x0: number, x1: number, z: number, h: number, gaps: { { number } }, color: Color3)
	local holes = {}
	for _, q in gaps do table.insert(holes, { q[1], q[3] or 0, q[2], q[4] or 8.4 }) end
	wall(g, P(x0, y, z), x1 - x0, h, holes, color, M.Plaster, 0.7)
end
local function partZ(y: number, x: number, z0: number, z1: number, h: number, gaps: { { number } }, color: Color3)
	local holes = {}
	for _, q in gaps do table.insert(holes, { q[1], 0, q[2], 8.4 }) end
	wall(g, P(x, y, z1, 90), z1 - z0, h, holes, color, M.Plaster, 0.7)
end
local function glass(x: number, y: number, z: number, w: number, h: number, deg: number, broken: boolean?)
	if not broken then
		local p = part(g, P(x, y + h / 2, z, deg), V3(w, h, 0.14), M.Glass, C(150, 176, 170), true)
		p.Transparency, p.CastShadow = 0.7, false
	end
	for i = 0, math.max(1, math.floor(w / 5)) do local u = -w / 2 + i * w / math.max(1, math.floor(w / 5)); part(g, P(x, y + h / 2, z, deg) * CF(u, 0, 0), V3(0.3, h, 0.5), M.CorrodedMetal, C(104, 86, 72), false) end
	for _, v in { 0, h } do part(g, P(x, y + v, z, deg), V3(w, 0.3, 0.6), M.CorrodedMetal, C(104, 86, 72), false) end
end

-- лестничная клетка 24 x 16: пять маршей по 8 вниз (как в Х-16). flip: верхняя площадка у стены +X
local function well(x0: number, z0: number, top: number, h: number, doors: { Door }, flip: boolean, name: string)
	local bottom = top - 40
	R(bottom, doors, x0, z0, x0 + 24, z0 + 16, 40 + h, "concrete", name, { noPipe = true })
	local cx, cz, s = x0 + 12, z0 + 8, if flip then -1 else 1
	local STEP, DARK = C(118, 116, 108), C(96, 96, 90)
	part(g, P(cx, bottom + 20, cz), V3(12, 40, 0.6), M.Concrete, C(128, 126, 116), true)
	part(g, P(cx - s * 8.6, top - 0.4, cz), V3(5.2, 0.8, 14.4), M.Concrete, DARK, true).Name = "Landing"
	for i = 1, 5 do
		local dir, lane = if i % 2 == 1 then s else -s, if i % 2 == 1 then -1 else 1
		local y, z = top - 8 * i, cz + lane * 3.75
		for k = 0, 7 do part(g, P(cx + dir * (-6 + 1.5 * (k + 0.5)), y + 8 - k - 1.5, z), V3(1.5, 1, 6.9), M.Concrete, STEP, false) end
		local a, b = P(cx - dir * 6, y + 8 - 0.5, z).Position, P(cx + dir * 6, y - 0.5, z).Position
		local ramp = part(g, CFrame.lookAt((a + b) / 2, b) * CF(0, 0.25, 0), V3(6.9, 0.5, (b - a).Magnitude + 0.5), M.Concrete, STEP, true)
		ramp.Transparency, ramp.CastShadow, ramp.Name = 1, false, "Ramp"
		part(g, CFrame.lookAt((a + b) / 2, b) * CF(0, -1.1, 0), V3(6.9, 0.5, (b - a).Magnitude), M.Concrete, DARK, false).Name = "Under"
		if i < 5 then part(g, P(cx + dir * 8.6, y - 0.4, cz), V3(5.2, 0.8, 14.4), M.Concrete, DARK, true).Name = "Landing" end
		cage(g, OX + cx + dir * 11, y + 6.6, OZ + cz, if dir > 0 then -90 else 90, if i == 3 then RED else ORANGE, 1.4, 24)
		sign(if i < 5 then "-" .. tostring(i) else "НИЗ", cx + dir * 11.1, y + 9, cz, if dir > 0 then -90 else 90, 1.8, 1)
	end
	for _, v in { 1.8, 3.4 } do rod(g, P(cx - s * 6.1, top + v, cz + 0.4).Position, P(cx - s * 6.1, top + v, cz + 7.1).Position, 0.25, M.CorrodedMetal, C(112, 84, 64), true) end
	for _, z in { 0.5, 3.8, 7 } do rod(g, P(cx - s * 6.1, top, cz + z).Position, P(cx - s * 6.1, top + 3.5, cz + z).Position, 0.25, M.CorrodedMetal, C(112, 84, 64), true) end
end

-- ============================================================ Этаж А: склад получает дверь к лестнице
do
	local old = A:FindFirstChild("Store")
	if old then old:Destroy() end
	local S = { D(-20, -72, "x", "steel"), D(-52, -76, "x", "steel") }
	room(g, YA, S, 588, -752, 620, -724, 11, "dark", { name = "Store" })
	doorway(g, D(-52, -76, "x", "steel", { flip = true }), YA)
	sign("ЭТАЖИ Б, В", -51, YA + 9.2, -76, 90, 3.8)
	well(-76, -82, YA, 11, { D(-52, -76, "x", "steel", { up = 40 }), D(-72.6, -66, "z", "steel") }, true, "StairAB")
end
task.wait()

-- ============================================================ Этаж Б
local B = {
	D(-72.6, -66, "z", "steel"), D(-60, -40, "z", "gate"), D(-76, -34, "x", "steel", { flip = true }), D(-60, -28, "z", "gate"),
	D(-28, 0, "x", "gate", { flip = true }), D(0, 28, "z", "steel"), D(28, 0, "x", "steel"), D(0, -28, "z", "steel", { flip = true }),
}
for _, d in B do doorway(g, d, YB) end
do
	local Y = YB
	local po = R(Y, B, -76, -66, -44, -40, 11, "concrete", "Post")
	furn(g, "Sandbags", P(-60, Y, -50)); furn(g, "Desk", P(-50, Y, -62)); put(g, "Chair", P(-50, Y, -58.8, 184)); furn(g, "Radio", P(-52, Y + 3, -62.2), { solid = false }); den(g, "Mug", P(-48, Y + 3, -61.6), { solid = false })
	for i = 0, 2 do furn(g, "Locker", P(-46, Y, -54 + i * 2.35, -90)) end; prop(g, "ArmyCrate", P(-73, Y, -44, 6)); prop(g, "ArmyCrate", P(-73, Y + 2.6, -44, -8)); body(g, "NPCModels", "Military_Trooper", P(-56, Y + 0.9, -54) * CFrame.Angles(-math.pi / 2, 0, 0.9))
	sign("ЭТАЖ Б · СТЕНД", -60, Y + 10.4, -40.9, 180, 7, 1.1); lamp("bulb", -60, Y + 11, -54, WARM, 1.6, 28, 2.6); litter(g, po, rng, { rubble = 2, paper = 2, puddle = 1 })

	local w = R(Y, B, -76, -40, -28, -28, 11, "tile", "CorridorWest")
	for i, x in { -68, -52, -36 } do lamp("tube", x, Y + 11, -34, if i == 3 then RED else COLD, 1.4, 22, 0) end
	put(g, "Gurney", P(-40, Y, -37, 84)); put(g, "Gurney", P(-31.6, Y, -33, 12)); put(g, "PipeRun", P(-44, Y + 7.6, -39.1)); sign("ДУШЕВЫЕ", -75, Y + 9.2, -34, 90, 3.4); sign("БОКСЫ ИСПЫТАНИЙ", -60, Y + 10.4, -28.9, 180, 6.4); litter(g, w, rng, { shard = 16, puddle = 2, paper = 2 })

	-- душевые: два ряда кабин, посередине проход
	local sh = R(Y, B, -100, -66, -76, -28, 10, "tile", "Showers", { noPipe = true })
	for i = 0, 3 do
		local z = -61.5 + i * 7
		block(-95.4, Y, z + 3.4, 7.6, 7, 0.4, M.CeramicTiles, C(98, 128, 122))
		pipe(-98.6, Y + 1, z, -98.6, Y + 8.4, z, 0.35); pipe(-98.6, Y + 8.4, z, -96.2, Y + 8.4, z, 0.35); pipe(-96.2, Y + 8.4, z, -96.2, Y + 7.9, z, 1, C(140, 138, 126))
		part(g, P(-95, Y + 0.03, z), V3(1.4, 0.08, 1.4), M.CorrodedMetal, C(60, 54, 46), false)
	end
	for i = 0, 5 do furn(g, "Locker", P(-94 + i * 2.35, Y, -30, 180)) end
	for _, z in { -58, -48 } do den(g, "Bench", P(-82, Y, z, 90)) end
	body(g, "NPCModels", "Researcher_Scientist", P(-95, Y + 1.2, -48) * CFrame.Angles(-math.pi / 2, 0, 1.6)); lamp("tube", -86, Y + 10, -54, COLD, 1.3, 24, 90); lamp("tube", -86, Y + 10, -38, TEAL, 0.9, 22, 90); litter(g, sh, rng, { puddle = 5, shard = 20 })

	-- боксы: четыре камеры с окнами у дальней стены, две у ближней, пульты в проходе
	local bx = R(Y, B, -84, -28, -28, 28, 13, "lab", "Boxes")
	local PAINT = C(150, 152, 138)
	partX(Y, -83.2, -28.8, 10, 9, { { 6.8, 11, 3.2, 4.4 }, { 20.4, 4.6 }, { 34, 11, 3.2, 4.4 }, { 47.6, 4.6 } }, PAINT)
	for i, x in { -69.6, -56, -42.4 } do partZ(Y, x, 10, 27.2, 9, if i == 2 then {} else { { 8, 4.4 } }, PAINT) end -- крайние камеры смежные
	glass(-76.4, Y + 3.2, 10, 11, 4.4, 0); glass(-49.2, Y + 3.2, 10, 11, 4.4, 0, true)
	for i = 0, 3 do sign("БОКС " .. tostring(i + 1), -76.4 + i * 13.6, Y + 10, 9.6, 180, 3.4) end
	put(g, "OpTable", P(-76, Y, 20, 30)); put(g, "OpLamp", P(-76, Y + 8.6, 20)); body(g, "MutantModels", "Gnawer", P(-76, Y + 3.9, 20, 30) * CFrame.Angles(0, 0, math.pi / 2), 0.8); put(g, "Bars", P(-62.8, Y, 22), { scale = 0.95 }); put(g, "Chair", P(-49, Y, 21, 190)); pipe(-49, Y + 9, 21, -49, Y + 13, 21, 0.5); furn(g, "Mattress", P(-36, Y, 24, 90), { solid = false }); furn(g, "Can", P(-32, Y, 20), { solid = false })
	partX(Y, -50, -28.8, -12, 9, { { 10.6, 5 } }, PAINT); partZ(Y, -50, -27.2, -12, 9, {}, PAINT); sign("ВИВАРИЙ № 2", -39.4, Y + 10, -11.6, 0, 4.6)
	for i = 0, 1 do put(g, "Bars", P(-44.6 + i * 10.4, Y, -19), { scale = 0.95 }) end; prop(g, "WoodCrate", P(-32, Y, -24, 10))
	partX(Y, -83.2, -70, -12, 9, {}, PAINT); partZ(Y, -70, -27.2, -12, 9, { { 7, 5 } }, PAINT); for i = 0, 1 do put(g, "MedCabinet", P(-81.6, Y, -24 + i * 5, 90)) end; put(g, "Shelving", P(-76, Y, -13.6, 180)); put(g, "Gurney", P(-74, Y, -22, 20))
	put(g, "Console", P(-69, Y, 3.4, 180), { scale = 0.9 }); put(g, "Console", P(-44, Y, 7.6, 180), { scale = 0.9 }); put(g, "Mainframe", P(-82, Y, -4, 90)); put(g, "Mainframe", P(-82, Y, 0.6, 90)); put(g, "LabBench", P(-58, Y, -4)); put(g, "Scope", P(-60, Y + 3.1, -3.6)); put(g, "Glassware", P(-56.6, Y + 3.1, -3.8))
	lamp("bulb", -72, Y + 13, -2, COLD, 1.5, 30, 3.4); lamp("bulb", -44, Y + 13, -2, COLD, 1.2, 28, 3.4); lamp("cage", -62.8, Y + 7.6, 26.6, RED, 1.3, 20, 180); lamp("cage", -36, Y + 7.6, 26.6, ACID, 1, 18, 180); litter(g, bx, rng, { shard = 34, paper = 4, puddle = 4, liquid = C(66, 28, 22) })
	task.wait()

	-- операторская: пульты под окнами на стенд
	local WIN = { { "z", OX - 16, OZ + 28, 18, 3.4, 5.4 }, { "z", OX + 16, OZ + 28, 18, 3.4, 5.4 } }
	local op = R(Y, B, -28, 28, 28, 64, 12, "office", "Operators", { windows = WIN })
	glass(-16, Y + 3.4, 28, 18, 5.4, 0); glass(16, Y + 3.4, 28, 18, 5.4, 0, true)
	for _, x in { -21, -11, 11, 21 } do put(g, "Console", P(x, Y, 31.6), { scale = 0.72 }); put(g, "Chair", P(x + rng:NextNumber(-1, 1), Y, 35.6, 180 + rng:NextInteger(-40, 40))) end
	for i = 0, 5 do put(g, "Mainframe", P(-25 + i * 4.3, Y, 61.6, 180)) end; put(g, "Blackboard", P(12, Y + 3.8, 63.1, 180)); put(g, "Files", P(20, Y, 61.6, 180)); put(g, "Files", P(22.1, Y, 61.6, 180)); put(g, "Bookcase", P(25.9, Y, 52, -90))
	put(g, "Office", P(0, Y, 48)); put(g, "Chair", P(0, Y, 44.6, 8)); furn(g, "Papers", P(1.4, Y + 3.05, 48, 24), { solid = false }); put(g, "Terminal", P(-1.6, Y + 3, 48), { scale = 0.85 }); body(g, "NPCModels", "Researcher_Scientist", P(5.6, Y + 0.9, 46) * CFrame.Angles(-math.pi / 2, 0, 0.5)); put(g, "Safe", P(-25.6, Y, 44, 70))
	for _, x in { -15, 15 } do put(g, "Office", P(x, Y, 49, 180)); put(g, "Chair", P(x + 0.6, Y, 52.4, 190)) end; put(g, "LabBench", P(-25.6, Y, 53, 90)); put(g, "Glassware", P(-25.6, Y + 3.1, 52, 90))
	sign("ОПЕРАТОРСКАЯ", 0, Y + 9.2, 27.1, 180, 5); sign("НЕ ПОДХОДИТЬ К СТЕКЛУ ПРИ КРАСНОМ", 0, Y + 10.6, 29, 0, 10, 0.9, true); lamp("bulb", 0, Y + 12, 47, WARM, 1.8, 32, 3); lamp("tube", -17, Y + 12, 50, WARM, 1, 24); litter(g, op, rng, { paper = 9, shard = 10 })

	-- тёмное отделение: коридор и шесть палат
	local dk = R(Y, B, 28, -28, 84, 28, 11, "dark", "Ward")
	local GREY = C(120, 122, 112)
	for _, s in { -1, 1 } do
		partX(Y, 28.8, 83.2, s * 5, 9.4, { { 9, 4.8 }, { 27, 4.8 }, { 45, 4.8 } }, GREY)
		for i, x in { 47, 65 } do if s > 0 then partZ(Y, x, 5, 27.2, 9.4, if i == 1 then { { 6, 4.8 } } else {}, GREY) else partZ(Y, x, -27.2, -5, 9.4, if i == 2 then { { 6, 4.8 } } else {}, GREY) end end
		for i = 0, 2 do
			local x = 38 + i * 18
			sign("ПАЛАТА " .. tostring(i * 2 + (if s > 0 then 1 else 2)), x - 4.6, Y + 7, s * 4.6, if s > 0 then 180 else 0, 2.6, 0.7)
			furn(g, "Bed", P(x - 5, Y, s * 22, if s > 0 then 0 else 180)); if i ~= 1 then furn(g, "Bed", P(x + 4, Y, s * 22 + rng:NextNumber(-1, 1), rng:NextInteger(-20, 20))) end
			if i ~= 2 then furn(g, "Mattress", P(x + 2, Y, s * 13, rng:NextInteger(0, 90)), { solid = false }) end
		end
	end
	put(g, "MedCabinet", P(81.6, Y, -20, -90)); put(g, "Gurney", P(54, Y, 1.6, 78)); put(g, "Gurney", P(72, Y, -1.8, 100)); put(g, "OpTable", P(75, Y, 14, 20)); body(g, "NPCModels", "Researcher_Scientist", P(44, Y + 0.9, 17) * CFrame.Angles(-math.pi / 2, 0, 2)); body(g, "NPCModels", "Drifter_Leather", P(79, Y + 0.9, 1) * CFrame.Angles(-math.pi / 2, 0, 1.4))
	sign("ОТДЕЛЕНИЕ НАБЛЮДЕНИЯ", 27.1, Y + 9.2, 0, -90, 6.6); sign("СВЕТ НЕ ВКЛЮЧАТЬ: ОНИ ПРОСЫПАЮТСЯ", 82.9, Y + 7.6, 0, -90, 8, 0.8, true); lamp("cage", 82.9, Y + 9.4, 0, RED, 1.1, 20, -90); lamp("tube", 40, Y + 11, 0, COLD, 0.5, 16, 0); litter(g, dk, rng, { rubble = 6, paper = 6, puddle = 4, shard = 12 })

	-- шлюз: стальная дверь с кодовым замком, за ней лестница на этаж В
	local lk = R(Y, B, -16, -60, 16, -28, 11, "steel", "CodeLock")
	for _, s in { -1, 1 } do for i = 0, 2 do part(g, P(s * 14.6, Y + 2.2 + i * 2.4, -44), V3(0.5, 0.3, 24), M.Metal, C(190, 150, 40), false) end end
	furn(g, "Sandbags", P(6, Y, -46, 12)); prop(g, "WoodCrateIron", P(12, Y, -56, 8)); put(g, "Fusebox", P(4, Y + 1.8, -59.1)); body(g, "NPCModels", "Military_Trooper", P(-3, Y + 0.9, -54) * CFrame.Angles(-math.pi / 2, 0, 2.6))
	sign("ЭТАЖ В · ТОЛЬКО ПО КОДУ", -8.6, Y + 9.6, -58.6, 0, 7.4, 1, true); lamp("cage", -8.6, Y + 8.6 + 2.2, -59.1, RED, 1.2, 16); lamp("bulb", 2, Y + 11, -40, ORANGE, 1.4, 28, 2.8); litter(g, lk, rng, { puddle = 1, rubble = 2, paper = 1 })
	well(-12, -76, YB, 11, { D(8.6, -76, "z", "steel") }, false, "StairBC")
	-- закрытое полотно с двух сторон глухой стены
	for _, s in { 1, -1 } do
		local cf = P(-8.6, Y, -60 + s * 0.95, if s > 0 then 0 else 180)
		part(g, cf * CF(0, 4.1, 0), V3(4.6, 8.2, 0.3), M.Metal, C(86, 96, 88), true); for _, v in { 1.2, 4.1, 7 } do part(g, cf * CF(0, v, 0.2), V3(4.3, 0.5, 0.25), M.CorrodedMetal, C(112, 86, 66), false) end
		for _, u in { -2.5, 2.5 } do part(g, cf * CF(u, 4.2, 0.1), V3(0.5, 8.6, 0.6), M.CorrodedMetal, C(104, 82, 64), false) end; part(g, cf * CF(0, 8.5, 0.1), V3(5.5, 0.6, 0.6), M.CorrodedMetal, C(104, 82, 64), false)
		part(g, cf * CF(3.5, 4.4, 0.1), V3(1, 1.5, 0.3), M.Metal, C(44, 46, 44), false); part(g, cf * CF(3.5, 4.85, 0.27), V3(0.7, 0.35, 0.06), M.Neon, if s > 0 then C(190, 52, 40) else C(96, 168, 104), false)
		for i = 0, 8 do part(g, cf * CF(3.25 + (i % 3) * 0.25, 4.45 - math.floor(i / 3) * 0.25, 0.27), V3(0.18, 0.18, 0.06), M.Plastic, C(188, 184, 168), false).CastShadow = false end
	end
end
task.wait()

-- ============================================================ Стенд: колодец через этажи Б и В, вокруг него мостки
local V = {
	D(8.6, -76, "z", "steel", { flip = true }), D(-22, -76, "z", "steel"), D(-22, -28, "z", "steel", { flip = true }), D(-28, 0, "x", "gate", { flip = true }),
	D(28, 0, "x", "steel"), D(0, 28, "z", "steel"), D(20, 44, "x", "steel"),
}
for _, d in V do doorway(g, d, YC) end
do
	local Y = YC
	-- два яруса стен: room не умеет ставить проёмы один над другим
	R(Y, V, -28, -28, 28, 28, 39, "concrete", "Stand", { noCeil = true })
	local cuts = {}
	for _, q in { { -28, 0, "x", "gate" }, { 0, 28, "z", "steel" }, { 28, 0, "x", "steel" }, { 0, -28, "z", "steel" } } do table.insert(cuts, D(q[1] :: number, q[2] :: number, q[3] :: string, q[4] :: string, { up = 1 })) end
	room(g, YB - 1, cuts, OX - 28, OZ - 28, OX + 28, OZ + 28, 17, "concrete", { name = "StandTop", noFloor = true, windows = { { "z", OX - 16, OZ + 28, 18, 4.4, 5.4 }, { "z", OX + 16, OZ + 28, 18, 4.4, 5.4 } } })
	-- колба втрое выше человека, разбита изнутри
	put(g, "VatBroken", P(0, Y, 0, 140), { scale = 2.5 })
	local base = rod(g, P(0, Y, 0).Position, P(0, Y + 6, 0).Position, 24, M.Metal, C(120, 120, 114), true); base.Name, base.Transparency, base.CastShadow = "Solid", 1, false -- бегемот не заходит боком в колбу
	local glow = part(g, P(0, Y + 7, 0), V3(5, 0.3, 5), M.Neon, C(214, 150, 70), false); glow.Transparency, glow.CastShadow = 1, false; light(glow, C(255, 190, 110), 3, 50, 0.12)
	for i = 0, 3 do local t = i * math.pi / 2 + 0.5; pipe(math.cos(t) * 6.4, Y + 28, math.sin(t) * 6.4, math.cos(t) * 8, Y + 56, math.sin(t) * 8, 1.6) end
	for i = 0, 7 do local t = i * math.pi / 4 + 0.3; rod(g, P(math.cos(t) * 10, Y + 0.3, math.sin(t) * 10).Position, P(math.cos(t + 0.3) * 26, Y + 0.3, math.sin(t + 0.3) * 26).Position, 0.6, M.Rubber, C(36, 36, 34)) end
	for i = 1, 26 do local t, r, s = rng:NextNumber(0, 6.28), rng:NextNumber(11, 22), rng:NextNumber(0.8, 2.6); local p = part(g, P(math.cos(t) * r, Y + 0.1, math.sin(t) * r) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), i, rng:NextNumber(-0.1, 0.1)), V3(s, 0.14, s * 0.6), M.Glass, C(150, 176, 130), false); p.Transparency, p.CastShadow = 0.4, false end
	-- укрытия
	for _, q in { { -17, -14, 30 }, { 18, -15, -35 }, { 17, 16, 30 }, { -17, 16, -30 } } do block(q[1], Y, q[2], 7, 5, 1.8, M.Concrete, C(118, 116, 108), q[3]) end
	for _, q in { { -23.5, 23.5 }, { 23.5, 23.5 }, { 23.5, -23.5 } } do vat(g, P(q[1], Y, q[2], if q[2] > 0 then 180 else 0), if q[1] < 0 then "Crawler" elseif q[2] > 0 then "Shade" else nil, C(150, 170, 130), 0.9) end
	put(g, "Console", P(12, Y, 25, 180)); put(g, "Console", P(-12, Y, 25, 180)); put(g, "Mainframe", P(25.6, Y, 10, -90)); put(g, "Mainframe", P(25.6, Y, -10, -90)); put(g, "Mainframe", P(-25.6, Y, -14, 90))
	for _, q in { { -27.1, 14, 90 }, { 27.1, -14, -90 } } do lamp("cage", q[1], Y + 12, q[2], RED, 1.8, 32, q[3]) end; lamp("cage", 14, Y + 12, 27.1, ORANGE, 1.6, 30, 180); lamp("cage", -14, Y + 12, -27.1, ORANGE, 1.6, 30, 0)
	sign("СТЕНД № 1", 0, Y + 11, 27.1, 180, 6, 1.2); litter(g, { x0 = OX - 24, x1 = OX + 24, z0 = OZ - 24, z1 = OZ + 24, y = Y }, rng, { puddle = 5, liquid = C(92, 84, 36), rubble = 4, paper = 2 })

	-- мостки этажа Б: северо-восточный угол обрушен
	local YG = YB
	local function deck(x0: number, z0: number, x1: number, z1: number)
		part(g, P((x0 + x1) / 2, YG - 0.25, (z0 + z1) / 2), V3(x1 - x0, 0.5, z1 - z0), M.DiamondPlate, C(92, 90, 84), true).Name = "Deck"
		local long = x1 - x0 > z1 - z0
		for i = 0, math.floor((if long then x1 - x0 else z1 - z0) / 8) do
			local u = (if long then x0 else z0) + 2 + i * 8
			if u < (if long then x1 else z1) then
				if long then local s = math.sign(z0 + z1); pipe(u, YG - 0.6, s * 21, u, YG - 7, s * 27, 0.5) else local s = math.sign(x0 + x1); pipe(s * 21, YG - 0.6, u, s * 27, YG - 7, u, 0.5) end
			end
		end
	end
	local function rail(x0: number, z0: number, x1: number, z1: number)
		local a, b = P(x0, YG, z0).Position, P(x1, YG, z1).Position
		local L = (b - a).Magnitude
		for _, v in { 1.7, 3.4 } do rod(g, a + V3(0, v, 0), b + V3(0, v, 0), 0.26, M.CorrodedMetal, C(118, 86, 62)) end
		for i = 0, math.ceil(L / 5) do local p = a:Lerp(b, i / math.ceil(L / 5)); rod(g, p, p + V3(0, 3.5, 0), 0.3, M.CorrodedMetal, C(118, 86, 62)) end
		local s = part(g, CFrame.lookAt((a + b) / 2, b) * CF(0, 2, 0), V3(0.3, 4, L), M.Metal, C(120, 120, 114), true)
		s.Name, s.Transparency, s.CastShadow, s.CanQuery = "Solid", 1, false, false -- через перила можно стрелять
	end
	deck(-27.2, -27.2, -20, 27.2); deck(-20, 20, 8, 27.2); deck(-20, -27.2, 27.2, -20); deck(20, -20, 27.2, 8)
	rail(-20, -20, -20, 20); rail(-20, 20, 8, 20); rail(8, 20, 8, 27); rail(-20, -20, 20, -20); rail(20, -20, 20, 8); rail(20, 8, 27, 8)
	part(g, P(17, YG - 5, 25.4) * CFrame.Angles(0, 0, -0.9), V3(14, 0.5, 5), M.DiamondPlate, C(92, 90, 84), false); pipe(9, YG - 0.2, 24, 15, YG - 9, 22, 0.4); furn(g, "Rubble", P(18, Y - 0.1, 21, 30), { solid = false, scale = 0.9 })
	for _, q in { { -27.1, -12, 90 }, { -10, 27.1, 180 }, { 12, -27.1, 0 }, { 27.1, -12, -90 } } do lamp("cage", q[1], YG + 9, q[2], WARM, 1.3, 26, q[3]) end
	sign("БОКСЫ", -27.1, YG + 10.4, 0, 90, 3.4); sign("ШЛЮЗ", 0, YG + 9.2, -27.1, 0, 3.4); lamp("bulb", 0, Y + 56, 0, ORANGE, 1.2, 44, 6)
	task.wait()

	-- котельная: три котла, два горят
	local bo = R(Y, V, -40, -120, 40, -76, 17, "brick", "Boiler")
	for i, x in { -24, 0, 24 } do
		local hot = i ~= 2
		block(x, Y, -111, 13, 3, 15, M.Brick, C(112, 74, 60)); pipe(x, Y + 7.6, -118.8, x, Y + 7.6, -104, 10.6, C(104, 84, 72), true)
		for _, z in { -117, -111, -105 } do pipe(x, Y + 7.6, z - 0.4, x, Y + 7.6, z + 0.4, 11.2, C(84, 68, 58)) end
		pipe(x, Y + 7.6, -104.1, x, Y + 7.6, -103.5, 9.4, C(70, 62, 56))
		part(g, P(x, Y + 5.4, -103.3), V3(4.2, 3, 0.5), M.CorrodedMetal, C(58, 50, 46), false)
		local f = part(g, P(x, Y + 5.4, -103.02), V3(3.4, 2.2, 0.1), if hot then M.Neon else M.Slate, if hot then C(236, 96, 34) else C(34, 30, 28), false); f.CastShadow = false
		for k = -2, 2 do part(g, P(x + k * 0.7, Y + 5.4, -102.92), V3(0.16, 2.3, 0.14), M.CorrodedMetal, C(40, 36, 34), false).CastShadow = false end
		if hot then light(f, C(255, 150, 70), 3.4, 36, 0.15) end
		pipe(x, Y + 12.6, -111, x, Y + 17, -111, 2.6); pipe(x + 3, Y + 12, -106, x + 3, Y + 15, -106, 0.9); pipe(x + 3, Y + 15, -106, x + 3, Y + 15, -77, 0.9); part(g, P(x, Y + 9.4, -103.3), V3(1.2, 1.2, 0.3), M.Plastic, C(206, 200, 180), false)
		sign("КОТЁЛ " .. tostring(i), x + 4.4, Y + 9.6, -103.3, 0, 2.8, 0.7)
	end
	pipe(-39, Y + 13, -92, 39, Y + 13, -92, 2, C(126, 90, 62)); pipe(-39, Y + 15, -88, 39, Y + 15, -88, 1.2); for _, x in { -32, -12, 12, 32 } do block(x, Y, -90, 2.2, 17, 2.2, M.Brick, C(124, 84, 68)) end
	furn(g, "Pallets", P(33, Y, -80)); furn(g, "Spool", P(-35, Y, -84, 30)); prop(g, "Barrel", P(36, Y, -98)); prop(g, "Barrel", P(36.4, Y, -95.4, 50)); put(g, "Pump", P(26, Y, -80, 180)); put(g, "Fusebox", P(0, Y + 1.8, -77, 180)); for i = 0, 5 do furn(g, "Rubble", P(-12 + i * 5, Y - 0.15, -117.4, i * 50), { solid = false, scale = 0.5, tint = { Brick = C(40, 38, 36), Concrete = C(48, 46, 44) } }) end
	sign("КОТЕЛЬНАЯ", 8.6, Y + 9.4, -76.9, 180, 4.4); sign("СТЕНД", -22, Y + 9.4, -76.9, 180, 3.2); lamp("bulb", 16, Y + 17, -84, ORANGE, 1.1, 28, 5); lamp("cage", -39.1, Y + 9, -98, RED, 1.2, 22, 90); litter(g, bo, rng, { puddle = 4, rubble = 4, liquid = C(24, 20, 16) })

	local cw = R(Y, V, -28, -76, -16, -28, 11, "steel", "CorridorStand")
	lamp("tube", -22, Y + 11, -64, RED, 1.3, 22, 90); lamp("tube", -22, Y + 11, -42, ORANGE, 1.2, 22, 90); put(g, "PipeRun", P(-27, Y + 7.4, -52, 90)); prop(g, "ArmyCrate", P(-18.6, Y, -52, 4)); body(g, "NPCModels", "Military_Trooper", P(-24.6, Y + 0.9, -40) * CFrame.Angles(-math.pi / 2, 0, 0.3)); sign("СТОЙ! СТЕНД ПОД НАГРУЗКОЙ", -22, Y + 9.6, -28.9, 180, 6.6, 1, true); litter(g, cw, rng, { puddle = 2, rubble = 1, paper = 1 })

	-- инкубаторы
	local inc = R(Y, V, -80, -28, -28, 28, 14, "tile", "Incubators")
	local who = { "Crawler", "Gnawer", false, "Howler", "Shade", false, "Crawler", "Bloater" }
	for i = 0, 7 do
		local x, s = -73 + (i % 4) * 11.6, if i < 4 then -1 else 1
		vat(g, P(x, Y, s * 20, if s < 0 then 0 else 180), who[i + 1] or nil, C(150, 170, 130), 0.95); pipe(x, Y + 13, s * 20, x, Y + 14, s * 20, 1.2); rod(g, P(x, Y + 0.3, s * 17).Position, P(x * 0.9 - 4, Y + 0.3, 0).Position, 0.45, M.Rubber, C(34, 34, 32))
	end
	put(g, "LabBench", P(-60, Y, 0, 90)); put(g, "Glassware", P(-60, Y + 3.1, 1, 90)); put(g, "Microscope", P(-60, Y + 3.1, -2, 90)); put(g, "Console", P(-77.4, Y, 0, 90)); put(g, "FumeHood", P(-78.2, Y, 10, 90)); put(g, "Shelving", P(-78.6, Y, -10, 90)); put(g, "Mainframe", P(-31, Y, 12, -90)); put(g, "MedCabinet", P(-30.4, Y, -12, -90))
	sign("ИНКУБАТОРЫ", -27.1, Y + 10.8, 0, 90, 5); lamp("bulb", -68, Y + 14, 0, TEAL, 1.3, 32, 4); lamp("bulb", -44, Y + 14, 0, ACID, 1, 30, 4); litter(g, inc, rng, { shard = 34, puddle = 6, liquid = C(66, 88, 44), paper = 2 })

	-- камеры: те, кого сюда привозили
	local ce = R(Y, V, 28, -24, 80, 24, 12, "concrete", "Cells")
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			local x = 35.3 + i * 12.8
			if i < 3 then block(x + 6.4, Y, s * 15.2, 0.7, 9, 16, M.Concrete, C(112, 110, 102)) end
			if not (i == 1 and s > 0) and not (i == 3 and s < 0) then put(g, "Bars", P(x + (if i == 2 then 0 else 1.4), Y, s * 7.2), { scale = 0.98 }) end
			furn(g, "Bed", P(x - 2.6, Y, s * 18.4, if s > 0 then 0 else 180)); furn(g, "Can", P(x + 2.6, Y, s * 21.4), { solid = false })
			sign("К-" .. tostring(i * 2 + (if s > 0 then 1 else 2)), x, Y + 9.9, s * 7, if s > 0 then 180 else 0, 1.8, 0.7)
		end
		part(g, P(54, Y + 9.5, s * 7.2), V3(50.4, 1, 0.8), M.CorrodedMetal, C(104, 82, 64), false)
	end
	body(g, "NPCModels", "Drifter_Leather", P(36, Y + 0.9, 14) * CFrame.Angles(-math.pi / 2, 0, 1)); put(g, "Office", P(76, Y, 0, -90)); put(g, "Chair", P(79, Y, 0, -90)); furn(g, "Papers", P(76, Y + 3.05, 1, 60), { solid = false })
	sign("КАМЕРЫ", 27.1, Y + 9.4, 0, -90, 3.6); lamp("tube", 42, Y + 12, 0, COLD, 1.2, 26, 0); lamp("tube", 66, Y + 12, 0, WARM, 1.1, 26, 0); litter(g, ce, rng, { puddle = 3, paper = 3, rubble = 3 })

	-- второй кабинет и аварийная лестница
	local ch = R(Y, V, -20, 28, 20, 62, 12, "office", "ChiefLow")
	part(g, P(0, Y + 0.03, 48), V3(18, 0.06, 13), M.Fabric, C(104, 42, 36), false)
	put(g, "Office", P(0, Y, 50, 180)); put(g, "Chair", P(0, Y, 53.4, 184)); put(g, "Terminal", P(-2, Y + 3, 50, 180), { scale = 0.85 }); for i = 0, 5 do put(g, "Bookcase", P(-15 + i * 5.6, Y, 60.4, 180)) end; put(g, "Safe", P(-17.4, Y, 32, 45)); put(g, "Blackboard", P(-19.1, Y + 3.8, 46, 90)); put(g, "Files", P(-12, Y, 30.4)); put(g, "Files", P(-9.9, Y, 30.4)); prop(g, "Armchair", P(-8, Y, 42, 30)); prop(g, "Armchair", P(8, Y, 42, -30)); exhibit(g, P(16.4, Y, 57, -90), "art_stormheart")
	body(g, "NPCModels", "Researcher_Scientist", P(6, Y + 0.9, 54) * CFrame.Angles(-math.pi / 2, 0, 1.2)); sign("ЗАВЕДУЮЩИЙ Х-18", 0, Y + 9.4, 27.1 + 1.9, 0, 5); lamp("bulb", 0, Y + 12, 47, WARM, 1.9, 34, 2.8); litter(g, ch, rng, { paper = 8 })
	local lf = R(Y, V, 20, 30, 46, 58, 14, "steel", "Ladder", { noPipe = true })
	for _, q in { { 34, 48 }, { 42, 48 }, { 34, 56 }, { 42, 56 } } do block(q[1], Y, q[2], 0.6, 14, 0.6, M.CorrodedMetal, C(118, 86, 62)) end
	part(g, P(38, Y + 0.2, 52), V3(8, 0.4, 8), M.DiamondPlate, C(96, 96, 90), true); part(g, P(38, Y + 13.94, 52), V3(4.4, 0.1, 4.4), M.Slate, C(8, 8, 8), false)
	for _, s in { -1, 1 } do pipe(38 + s, Y, 54.6, 38 + s, Y + 14, 54.6, 0.3, C(118, 86, 62)) end; for v = 1, 13.5, 1.1 do pipe(37, Y + v, 54.6, 39, Y + v, 54.6, 0.22, C(130, 104, 80)) end
	sign("АВАРИЙНЫЙ ВЫХОД", 38, Y + 10, 47.6, 180, 5, 1); lamp("cage", 45.1, Y + 9, 40, ORANGE, 1.5, 24, -90); lamp("cage", 30, Y + 9, 57.1, WARM, 1.5, 24, 180); litter(g, lf, rng, { rubble = 2 })
end
task.wait()

-- ============================================================ Метки
region("Region_LabX18", OX - 102, OX + 86, OZ - 122, OZ + 90, YC - 4, YA + 26)
shift("LabX18", "Shelter_LabX18", CF(OX - 8, (YC + YA) / 2 + 11, OZ - 16), V3(188, 110, 212))
shift("LabX18", "Loot_x18_store", CF(592, YA, -732.6) * yaw(90))
local function lever(name: string, cf: CFrame, id: string, title: string, act: string)
	local q = copy(G, "Quest_swamp_eco_beacon", name, cf, { ObjectiveId = id, RegionId = "lab_x18", QuestId = "side_x18_journal", DisplayName = title, InteractionText = act })
	for _, d in q:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
	end
end
furn(g, "Papers", CF(641.4, YA + 3.05, -743.6) * yaw(20), { solid = false })
lever("Quest_x18_note", CF(641.4, YA + 3.4, -743.6), "read_x18_note", "Записка на столе", "Прочитать")
lever("Quest_x18_code", P(1.4, YB + 3.4, 48), "take_x18_code", "Тетрадь оператора", "Прочитать")
shift("LabX18", "Quest_x18_journal", P(1.6, YC + 3.2, 50))
local function zombies(id: string, name: string, x: number, y: number, z: number, n: number, radius: number)
	mark(G, "Zone_NpcSpawn", name, P(x, y + 2, z), V3(2, 1, 2), { SpawnId = id, Faction = "Mutants", NpcArchetype = "zombie", Count = n, PatrolRadius = radius, DangerTier = 4, RegionId = "lab_x18", RespawnSeconds = 900, PatrolRouteId = "" })
end
mutant("LabX18", "x18_gnawers_01", "MutantSpawn_X18Gnawers", OX - 58, YB, OZ - 1, "Gnawer", 3, 22, 4, 420)
zombies("x18_lost_operators", "NpcSpawn_X18Operators", 10, YB, 52, 2, 12)
mutant("LabX18", "x18_shade_02", "MutantSpawn_X18Ward", OX + 64, YB, OZ, "Shade", 1, 24, 4, 420)
mutant("LabX18", "x18_bloaters_01", "MutantSpawn_X18Boiler", OX + 24, YC, OZ - 96, "Bloater", 1, 16, 4, 420) -- второго заменил полтергейст (x18_poltergeist.luau)
mutant("LabX18", "x18_crawlers_02", "MutantSpawn_X18Incubators", OX - 52, YC, OZ + 6, "Crawler", 2, 20, 4, 420)
mutant("LabX18", "x18_behemoth_01", "MutantSpawn_X18Stand", OX + 20, YC, OZ + 2, "Behemoth", 1, 26, 4, 1800)
zombies("x18_lost_cells", "NpcSpawn_X18Cells", 62, YC, 0, 2, 12)
for i, q in { { -6, -85 }, { 13, -98 }, { -27, -96 } } do
	copy(G, "Anomaly_fac_burner_01", "Anomaly_x18_burner_0" .. tostring(i), P(q[1], YC + 2.2, q[2]), { AnomalyId = "x18_burner_0" .. tostring(i), RegionId = "lab_x18", Radius = 5, Damage = 30, ArtifactSpawnChance = if i == 2 then 0.5 else 0, ArtifactTier = 4 })
end
do
	local src = "Loot_valley_office_01"
	copy(G, src, "Loot_x18_post", P(-46.2, YB, -44, -90), { ContainerId = "x18_post_01", RegionId = "lab_x18", DisplayName = "Шкаф охраны Х-18", Tier = 4, LootTable = "military_armory" })
	copy(G, src, "Loot_x18_ward", P(81.8, YB, 22, -90), { ContainerId = "x18_ward_01", RegionId = "lab_x18", DisplayName = "Шкаф отделения", Tier = 4, LootTable = "lab_classified" })
	copy(G, src, "Loot_x18_incubators", P(-78.4, YC, -18, 90), { ContainerId = "x18_incubators_01", RegionId = "lab_x18", DisplayName = "Шкаф реактивов", Tier = 4, LootTable = "lab_classified" })
	copy(G, src, "Loot_x18_chief", P(18, YC, 34, -90), { ContainerId = "x18_chief_01", RegionId = "lab_x18", DisplayName = "Шкаф заведующего Х-18", Tier = 4, LootTable = "military_armory" })
end
-- двери: код и аварийная лестница
local function gate(name: string, act: string, title: string, id: string, to: string, cf: CFrame, size: Vector3, arrival: CFrame, step: string, locked: string)
	local p = copy(G, "Portal_X18ToValley", name, cf, { PortalId = id, TargetPortalId = to, RegionId = "lab_x18", InteractionText = act, DisplayName = title, RequiresObjective = step, LockedText = locked, RequiresKeyId = "" })
	p:ClearAllChildren()
	local t = part(p, cf, size, M.SmoothPlastic, C(128, 128, 128), false)
	t.Name, t.Transparency, t.CastShadow, t.CanQuery = "Hatch", 1, false, true;
	(p :: any).PrimaryPart = t
	p:SetAttribute("Arrival", arrival)
end
local CODE = "Кодовый замок. Цифры знал оператор стенда: операторская на другой стороне колодца, по мосткам"
gate("Portal_X18CodeOuter", "Открыть", "Дверь на этаж В", "portal_x18_code_outer", "portal_x18_code_inner", P(-8.6, YB + 4, -58.6), V3(4.6, 7.6, 1), P(-8.6, YB + 3.4, -55, 180), "take_x18_code", CODE)
gate("Portal_X18CodeInner", "Открыть", "Дверь в шлюз", "portal_x18_code_inner", "portal_x18_code_outer", P(-8.6, YB + 4, -61.4), V3(4.6, 7.6, 1), P(-8.6, YB + 3.4, -66, 0), "take_x18_code", CODE)
local LIFT = "Решётка заперта изнутри. Откроете её снизу, когда найдёте журнал"
gate("Portal_X18LadderLow", "Подняться", "Аварийная лестница", "portal_x18_ladder_low", "portal_x18_ladder_top", P(38, YC + 4.2, 53), V3(4, 7, 3), P(38, YC + 3.6, 43, 0), "recover_x18_journal", "Замок держит сигнализация кабинета. Сначала заберите журнал")
gate("Portal_X18LadderTop", "Спуститься", "Аварийная лестница", "portal_x18_ladder_top", "portal_x18_ladder_low", P(10, YA + 2, 75), V3(4.4, 4, 4.4), P(6, YA + 3.4, 69, 20), "recover_x18_journal", LIFT)
part(g, P(10, YA + 0.04, 75), V3(4, 0.08, 4), M.Slate, C(8, 8, 8), false)
for i = 0, 3 do part(g, P(10, YA + 0.15, 75, i * 90) * CF(0, 0, 2.1), V3(4.6, 0.3, 0.4), M.CorrodedMetal, C(118, 86, 62), false) end
for i = -2, 2 do part(g, P(10 + i * 0.8, YA + 0.16, 75), V3(0.16, 0.16, 4), M.CorrodedMetal, C(130, 104, 80), false) end
for _, s in { -1, 1 } do pipe(11.6, YA, 75 + s, 11.6, YA + 3.6, 75 + s, 0.3, C(118, 86, 62)) end
plate(g, "АВАРИЙНАЯ ЛЕСТНИЦА", P(12.7, YA + 6, 74.4, -90), 3, 0.7)
return ("Х-18: новая площадь %d, деталей %d"):format(area, #g:GetDescendants())
