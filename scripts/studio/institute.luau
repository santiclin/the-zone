-- ART:institute
-- НИИ «Колос»: главный корпус 96 x 32, три этажа (два открыты), двор, опытный цех, оголовок коллектора.
-- Первый этаж: вестибюль, две лаборатории, вахта, склад реактивов, кабинет директора, библиотека, архив, лестница.
-- Второй: большая лаборатория, зал учёного совета, лаборатория поля, музей образцов, кабинеты, ЭВМ.
-- Запуск: world_kit + lab_kit + этот скрипт. Повторный запуск собирает всё заново.
local g = clean("ResearchInstitute")
local rng = Random.new(1974)
local X0, X1, Z0, Z1, ZA, ZB = -488, -392, -294, -262, -281, -273
local Y0, F = 21, 12
local main = Instance.new("Model")
main.Name = "Institute_MainBuilding"
main.Parent = g

-- ================================================= коробка
local CREAM, SOCLE, TRIM = C(176, 166, 140), C(98, 96, 90), C(150, 146, 132)
local front, back, ends = {}, {}, {}
for f = 0, 2 do
	for i = 0, 11 do
		local x = 4 + i * 8
		if not (f == 0 and (i == 5 or i == 6)) then table.insert(front, { x, 2.8 + f * F, 5, 5.6 }) end
		table.insert(back, { x, 2.8 + f * F, 5, 5.6 })
	end
	table.insert(ends, { 16 + 1, 2.8 + f * F, 4, 5.6 })
end
table.insert(front, { 48, 0, 10, 9.6 })
local H = F * 3 + 1.4
wall(main, CF(X0, Y0, Z0 - 0.4), 96, H, front, CREAM, M.Plaster, 0.8)
wall(main, CF(X0, Y0, Z1 + 0.4), 96, H, back, CREAM, M.Plaster, 0.8)
for _, x in { X0 - 0.4, X1 + 0.4 } do wall(main, CF(x, Y0, Z0 - 0.8) * yaw(-90), 33.6, H, ends, CREAM, M.Plaster, 0.8) end
part(main, CF(-440, Y0 - 1.75, -278), V3(99, 3.4, 35), M.Concrete, SOCLE, true).Name = "Socle"
for i = 0, 12 do
	for _, z in { Z0 - 1.1, Z1 + 1.1 } do
		if not (i == 6 and z < -278) then part(main, CF(X0 + i * 8, Y0 + H / 2, z), V3(1.1, H, 0.7), M.Concrete, TRIM, true) end
	end
end
for f = 1, 3 do
	local y = Y0 + f * F - 0.4
	for _, z in { Z0 - 0.95, Z1 + 0.95 } do part(main, CF(-440, y, z), V3(97.6, 0.7, 0.5), M.Concrete, TRIM, false) end
	for _, x in { X0 - 0.95, X1 + 0.95 } do part(main, CF(x, y, -278), V3(0.5, 0.7, 33.6), M.Concrete, TRIM, false) end
end
-- окна: рамы, стёкла, выбитые и заколоченные
local function window(cf: CFrame, w: number, h: number, dead: boolean?)
	local wood = C(150, 142, 120)
	for s = -1, 1, 2 do
		part(main, cf * CF(s * (w / 2 - 0.12), 0, 0), V3(0.24, h, 0.4), M.Wood, wood, false)
		part(main, cf * CF(0, s * (h / 2 - 0.12), 0), V3(w, 0.24, 0.4), M.Wood, wood, false)
	end
	part(main, cf * CF(0, 0, 0), V3(0.18, h, 0.3), M.Wood, wood, false)
	part(main, cf * CF(0, h * 0.2, 0), V3(w, 0.18, 0.3), M.Wood, wood, false)
	part(main, cf * CF(0, -h / 2 - 0.1, -0.5), V3(w + 0.8, 0.2, 1), M.CorrodedMetal, C(104, 86, 72), false)
	local r = rng:NextNumber()
	if r < 0.68 then
		local p = part(main, cf, V3(w - 0.2, h - 0.2, 0.1), M.Glass, C(70, 84, 82), false)
		p.Transparency, p.Reflectance, p.CanCollide, p.CanQuery = if dead then 0.05 else 0.55, 0.08, true, true
	elseif r < 0.84 then
		for i = -1, 1 do part(main, cf * CF(0, i * 1.7, -0.35) * CFrame.Angles(0, 0, rng:NextNumber(-0.14, 0.14)), V3(w + 0.9, 0.8, 0.14), M.WoodPlanks, C(112, 92, 72), true) end
	else
		local p = part(main, cf * CF(-w / 4, 0, 0), V3(w / 2 - 0.2, h - 0.2, 0.1), M.Glass, C(70, 84, 82), true)
		p.Transparency = 0.5
	end
end
for f = 0, 2 do
	local y = Y0 + f * F + 5.6
	for i = 0, 11 do
		local x = X0 + 4 + i * 8
		if not (f == 0 and (i == 5 or i == 6)) then window(CF(x, y, Z0 - 0.4), 5, 5.6, f == 2) end
		window(CF(x, y, Z1 + 0.4) * yaw(180), 5, 5.6, f == 2)
	end
	window(CF(X0 - 0.4, y, -277.8) * yaw(90), 4, 5.6, f == 2)
	window(CF(X1 + 0.4, y, -277.8) * yaw(-90), 4, 5.6, f == 2)
end
-- крыша: парапет, надстройка, антенны, вентиляция, вывеска
part(main, CF(-440, Y0 + H + 0.3, -278), V3(97, 0.6, 33), M.Slate, C(48, 48, 46), true)
for _, z in { Z0 - 0.8, Z1 + 0.8 } do part(main, CF(-440, Y0 + H + 1.1, z), V3(98.4, 2.2, 0.8), M.Concrete, TRIM, true) end
for _, x in { X0 - 0.8, X1 + 0.8 } do part(main, CF(x, Y0 + H + 1.1, -278), V3(0.8, 2.2, 34.4), M.Concrete, TRIM, true) end
part(main, CF(-404, Y0 + H + 4.6, -270), V3(16, 8, 12), M.Concrete, C(140, 136, 124), true); part(main, CF(-404, Y0 + H + 8.8, -270), V3(17, 0.6, 13), M.Slate, C(48, 48, 46), true)
put(main, "NiiSign", CF(-440, Y0 + H + 4, Z0 + 2.4) * yaw(180), { scale = 1.3 })
furn(main, "Dish", CF(-482, Y0 + H + 0.6, -268) * yaw(120), { scale = 0.6 })
for i, x in { -456, -432, -420 } do rod(main, V3(x, Y0 + H, -270), V3(x, Y0 + H + 4 + i, -270), 1.6, M.CorrodedMetal, C(110, 88, 72), true); rod(main, V3(x, Y0 + H + 4 + i, -270), V3(x, Y0 + H + 4.6 + i, -270), 2.6, M.CorrodedMetal, C(92, 72, 60)) end
for _, x in { -480, -396 } do rod(main, V3(x, Y0 + H, -286), V3(x, Y0 + H + 16, -286), 0.3, M.CorrodedMetal, C(96, 76, 62)); for k = 0, 3 do rod(main, V3(x - 1.8, Y0 + H + 15.4 - k, -286), V3(x + 1.8, Y0 + H + 15.4 - k, -286), 0.12, M.CorrodedMetal, C(96, 76, 62)) end end
-- водостоки, кондиционеры, плющ заменяют потёки
for _, q in { { X0 + 0.2, Z0 - 1.6 }, { X1 - 0.2, Z0 - 1.6 }, { -424, Z0 - 1.7 }, { -456, Z0 - 1.7 }, { X0 + 0.2, Z1 + 1.6 }, { X1 - 0.2, Z1 + 1.6 } } do rod(main, V3(q[1], Y0 + 0.4, q[2]), V3(q[1], Y0 + H, q[2]), 0.5, M.CorrodedMetal, C(120, 96, 80)) end
for _, q in { { -466, 14 }, { -414, 14 }, { -474, 26 }, { -406, 26 }, { -420, 2 } } do part(main, CF(q[1] + 3.6, Y0 + q[2] + 1, Z0 - 1.8), V3(2.4, 1.6, 1.4), M.Metal, C(150, 148, 136), false) end
-- вход: крыльцо, козырёк на колоннах, двери нараспашку, доски
for i = 0, 2 do part(main, CF(-440, Y0 - 0.5 - i * 0.6, Z0 - 4.2 - i * 1.3), V3(24 + i * 1.6, 1, 6 + i * 1.6), M.Concrete, C(120, 118, 110), true) end
part(main, CF(-440, Y0 + 11.4, Z0 - 5), V3(26, 1.1, 10), M.Concrete, TRIM, true)
part(main, CF(-440, Y0 + 11.4, Z0 - 10.2), V3(26.4, 1.5, 0.5), M.Concrete, C(120, 116, 104), false)
for _, x in { -451, -429 } do part(main, CF(x, Y0 + 5.4, Z0 - 8.4), V3(1.6, 11, 1.6), M.Concrete, C(152, 148, 134), true); part(main, CF(x, Y0 + 0.4, Z0 - 8.4), V3(2.2, 0.8, 2.2), M.Concrete, SOCLE, true) end
for _, s in { -1, 1 } do
	part(main, CF(-440 + s * 4.9, Y0 + 4.8, Z0 - 0.4), V3(0.4, 9.6, 1.2), M.Wood, C(128, 100, 72), true)
	local leaf = CF(-440 + s * 4.7, Y0 + 4.6, Z0 - 0.9) * yaw(s * 74) * CF(-s * 2.1, 0, 0)
	part(main, leaf, V3(4.2, 9, 0.3), M.Wood, C(122, 92, 64), true); part(main, leaf * CF(0, 1.2, 0), V3(2.8, 4.6, 0.36), M.Glass, C(70, 84, 82), false).Transparency = 0.4
end
part(main, CF(-440, Y0 + 9.4, Z0 - 0.4), V3(10, 0.4, 1.2), M.Wood, C(128, 100, 72), false)
plate(main, "МИНИСТЕРСТВО СЕЛЬСКОГО ХОЗЯЙСТВА СССР", CF(-453, Y0 + 7, Z0 - 0.86) * yaw(180), 4.4, 1.2, C(110, 34, 28), C(214, 190, 120))
plate(main, "НИИ «КОЛОС»  ОТДЕЛ АГРОФИЗИКИ", CF(-453, Y0 + 5.4, Z0 - 0.86) * yaw(180), 4.4, 1.2, C(110, 34, 28), C(214, 190, 120))
plate(main, "ПРОПУСКНОЙ РЕЖИМ", CF(-427.4, Y0 + 6, Z0 - 0.86) * yaw(180), 4, 1.1)
-- мозаика на торце: колос, атом, солнце
do
	local base = CF(X1 + 1.0, Y0 + 24, -278) * yaw(90)
	local tones = { C(150, 60, 44), C(196, 154, 70), C(70, 108, 118), C(186, 176, 146) }
	part(main, base * CF(0, 0, -0.06), V3(22, 22, 0.3), M.CeramicTiles, C(96, 116, 118), false)
	local function tile(x: number, y: number, a: number, w: number, h: number, c: number) part(main, base * CF(x, y, 0.12) * CFrame.Angles(0, 0, a), V3(w, h, 0.16), M.CeramicTiles, tones[c], false) end
	for i = 0, 11 do local t = i * math.pi / 6; tile(math.cos(t) * 7.4, 4 + math.sin(t) * 5.4, t, 2.2, 0.6, 2) end
	for k = 0, 2 do for i = 0, 15 do local t = i * math.pi / 8; local x, y = math.cos(t) * 5.6, math.sin(t) * 2; local a = k * math.pi / 3; tile(x * math.cos(a) - y * math.sin(a), 4 + x * math.sin(a) + y * math.cos(a), t + a, 1.2, 0.34, 4) end end
	tile(0, 4, 0.785, 1.8, 1.8, 1)
	for i = 0, 8 do for _, s in { -1, 1 } do tile(s * 0.9, -10 + i * 1.05, s * -0.6, 0.7, 1.4, 2) end end
	tile(0, -6, 0, 0.3, 9, 2)
	for i = 0, 4 do tile(-8 + i * 1.1, -8 + i * 0.7, 0.4, 3, 0.5, 3); tile(8 - i * 1.1, -8 + i * 0.7, -0.4, 3, 0.5, 3) end
end

-- ================================================= комнаты
local function glass(x0: number, x1: number, z: number): { any }
	local list = {}
	for i = 0, 11 do local x = X0 + 4 + i * 8; if x > x0 and x < x1 then table.insert(list, { "z", x, z, 5, 2.8, 5.6 }) end end
	return list
end
local D1 = {
	door(-440, Z0, "z", "none", { w = 10, h = 9.6 }), door(-440, ZA, "z", "none", { w = 14, h = 9.4 }),
	door(-474, ZA, "z", "frame"), door(-460, ZA, "z", "frame", { w = 4.4, h = 8 }), door(-412, ZA, "z", "frame"), door(-396, ZA, "z", "frame", { w = 4.4, h = 8 }),
	door(-480, ZB, "z", "frame", { w = 5, h = 8 }), door(-460, ZB, "z", "frame"), door(-436, ZB, "z", "frame"), door(-398, ZB, "z", "frame"),
}
local D2 = {
	door(-472, ZA, "z", "frame"), door(-440, ZA, "z", "frame", { w = 7 }), door(-406, ZA, "z", "frame"),
	door(-476, ZB, "z", "frame"), door(-456, ZB, "z", "frame", { w = 5, h = 8 }), door(-432, ZB, "z", "frame"), door(-412, ZB, "z", "frame"),
}
for _, d in D1 do if d.z ~= Z0 then doorway(main, d, Y0) end end
for _, d in D2 do doorway(main, d, Y0 + F) end
local Y2 = Y0 + F
local function rm(floor: number, name: string, x0: number, z0: number, x1: number, z1: number, style: string, o: any?): any
	local opt = o or {}
	opt.name, opt.thin = name, true
	opt.windows = if z0 == Z0 then glass(x0, x1, Z0) elseif z1 == Z1 then glass(x0, x1, Z1) else { { "x", X0, -277.8, 4, 2.8, 5.6 }, { "x", X1, -277.8, 4, 2.8, 5.6 } }
	if floor == 0 and z0 == Z0 and x0 < -440 and x1 > -440 then opt.windows = { { "z", -452, Z0, 5, 2.8, 5.6 }, { "z", -428, Z0, 5, 2.8, 5.6 } } end
	return room(main, Y0 + floor * F, if floor == 0 then D1 else D2, x0, z0, x1, z1, 11, style, opt)
end
STYLE.lobby = { wall = { M.Plaster, C(186, 178, 152) }, dado = { M.Marble, C(128, 104, 86), 4.4 }, floor = { M.Marble, C(140, 132, 116) }, ceil = { M.Plaster, C(178, 174, 158) }, beam = true }
STYLE.hallway = { wall = { M.Plaster, C(178, 172, 148) }, dado = { M.Plaster, C(74, 102, 96), 4.8 }, floor = { M.CeramicTiles, C(142, 132, 108) }, ceil = { M.Plaster, C(172, 168, 152) }, beam = true, pipe = true }

-- вестибюль
local lb = rm(0, "Lobby", -456, Z0, -424, ZA, "lobby")
for _, x in { -449.5, -430.5 } do part(main, CF(x, Y0 + 5.5, -287.5), V3(1.7, 11, 1.7), M.Marble, C(136, 116, 98), true) end
part(main, CF(-430, Y0 + 1.9, -284.2), V3(8, 3.8, 1.2), M.Wood, C(126, 96, 68), true); part(main, CF(-430, Y0 + 3.9, -284.2), V3(8.4, 0.2, 1.6), M.Wood, C(150, 118, 84), true); furn(main, "Papers", CF(-431, Y0 + 4, -284.2), { solid = false }); den(main, "Lamp", CF(-428, Y0 + 4, -284.2), { solid = false })
for i = 0, 1 do den(main, "Bench", CF(-453.6, Y0, -290 + i * 0) * yaw(90)) end; put(main, "PaperSpill", CF(-446, Y0, -289)); put(main, "PaperSpill", CF(-436, Y0, -286) * yaw(70)); furn(main, "Rubble", CF(-425.8, Y0, -291.4), { scale = 0.5, solid = false })
-- доска почёта и схема корпуса
part(main, CF(-455.1, Y0 + 7.2, -285.5), V3(0.2, 5, 6.4), M.Fabric, C(126, 40, 34), false); for r = 0, 1 do for i = 0, 3 do part(main, CF(-454.96, Y0 + 6 + r * 2, -287.7 + i * 1.5), V3(0.08, 1.5, 1.1), M.Cardboard, C(196, 186, 160), false); part(main, CF(-454.9, Y0 + 6.2 + r * 2, -287.7 + i * 1.5), V3(0.06, 0.7, 0.5), M.Slate, C(86, 78, 68), false) end end
plate(main, "ДОСКА ПОЧЁТА", CF(-454.9, Y0 + 9.2, -285.5) * yaw(90), 4, 0.7, C(126, 40, 34), C(220, 194, 120))
plate(main, "СЛАВА СОВЕТСКОЙ НАУКЕ!", CF(-440, Y0 + 10.2, Z0 + 0.95), 11, 1, C(126, 40, 34), C(220, 194, 120))
plate(main, "1 ЭТАЖ:  лаб. 1, 2 · библиотека · архив · дирекция   2 ЭТАЖ:  лаб. поля · учёный совет · музей", CF(-424.95, Y0 + 7, -287.5) * yaw(-90), 6, 2.4)
tube(main, -446, Y0 + 11, -287.5, WARM, 1.3, 24, 0); tube(main, -434, Y0 + 11, -287.5, WARM, 1.3, 24, 0, true); litter(main, lb, rng, { shard = 6, shardMat = M.Glass, shardColor = C(120, 136, 134), paper = 1 })
-- коридоры
for f = 0, 1 do
	local y = Y0 + f * F
	local cr = rm(f, "Hallway" .. f, X0, ZA, X1, ZB, "hallway")
	for i, x in { -482, -466, -450, -434, -418, -402 } do tube(main, x, y + 11, -277, COLD, 1.1, 22, 0, (i + f) % 3 == 0) end
	for i, x in { -487, -445 } do put(main, "Files", CF(x + 14, y, -273.0 - 1.9) * yaw(180)) end
	den(main, "Bench", CF(-466, y, -279.2), {}); put(main, "Chair", CF(-424 + f * 6, y, -278.6) * yaw(20 + f * 80)); litter(main, cr, rng, { paper = 4, rubble = 2, shard = 10, shardColor = C(150, 140, 116) })
	for _, x in { -470, -428 } do part(main, CF(x, y + 6.4, -280.1), V3(4, 3, 0.12), M.Cardboard, C(186, 170, 130), false); part(main, CF(x, y + 7.2, -280.0), V3(3, 0.5, 0.12), M.Fabric, C(126, 40, 34), false) end
end
for _, q in { { "ЛАБОРАТОРИЯ № 1", -474, ZA, 0 }, { "ВАХТА", -460, ZA, 0 }, { "ЛАБОРАТОРИЯ № 2", -412, ZA, 0 }, { "РЕАКТИВЫ", -396, ZA, 0 }, { "ДИРЕКТОР", -480, ZB, 180 }, { "БИБЛИОТЕКА", -460, ZB, 180 }, { "АРХИВ", -436, ZB, 180 }, { "ЛЕСТНИЦА", -398, ZB, 180 } } do plate(main, q[1] :: string, CF(q[2] :: number, Y0 + 9.3, (q[3] :: number) + (if q[4] == 0 then 0.95 else -0.95)) * yaw(q[4] :: number), 4.4, 0.8) end
for _, q in { { "БОЛЬШАЯ ЛАБОРАТОРИЯ", -472, ZA, 0 }, { "УЧЁНЫЙ СОВЕТ", -440, ZA, 0 }, { "ЛАБОРАТОРИЯ ПОЛЯ", -406, ZA, 0 }, { "МУЗЕЙ ОБРАЗЦОВ", -476, ZB, 180 }, { "ЗАМ. ПО РЕЖИМУ", -456, ZB, 180 }, { "ЭВМ", -432, ZB, 180 } } do plate(main, q[1] :: string, CF(q[2] :: number, Y2 + 9.3, (q[3] :: number) + (if q[4] == 0 then 0.95 else -0.95)) * yaw(q[4] :: number), 4.6, 0.8) end

-- лаборатория 1: почвы и растения
local l1 = rm(0, "Lab1", X0, Z0, -464, ZA, "lab", { noPipe = true })
put(main, "LabBench", CF(-476, Y0, -288.6)); put(main, "Glassware", CF(-478, Y0 + 3.1, -288.2)); put(main, "Microscope", CF(-474.4, Y0 + 3.1, -288.2) * yaw(20)); put(main, "Chair", CF(-475, Y0, -285.6) * yaw(190)); put(main, "FumeHood", CF(-485.6, Y0, -287) * yaw(90)); put(main, "MedCabinet", CF(-465.8, Y0, -289) * yaw(-90)); put(main, "Shelving", CF(-483, Y0, -282.9) * yaw(180), { scale = 0.95 })
for i = 0, 4 do local x = -482 + i * 3.2; part(main, CF(x, Y0 + 1, -292.4), V3(2.6, 2, 1.6), M.WoodPlanks, C(116, 90, 64), true); part(main, CF(x, Y0 + 2, -292.4), V3(2.3, 0.3, 1.3), M.Mud, C(70, 56, 42), false); for k = -1, 1 do rod(main, V3(x + k * 0.6, Y0 + 2, -292.4), V3(x + k * 0.8, Y0 + 3.4 + (i + k) % 2 * 0.5, -292.3), 0.08, M.Grass, C(142, 124, 66)) end end
tube(main, -476, Y0 + 11, -287.5, COLD, 1.4, 24, 0); litter(main, l1, rng, { paper = 2, shard = 6 })
-- вахта
rm(0, "Guard", -464, Z0, -456, ZA, "office"); furn(main, "Bed", CF(-461.6, Y0, -289), { scale = 0.85 }); furn(main, "Locker", CF(-457.6, Y0, -291) * yaw(-90)); furn(main, "Radio", CF(-457.6, Y0 + 2.4, -286) * yaw(-90), { solid = false }); prop(main, "WoodCrate", CF(-457.6, Y0, -286) , nil, true); bulb(main, -460, Y0 + 11, -287, 2.8, WARM, 1, 16)
-- лаборатория 2: агрохимия
local l2 = rm(0, "Lab2", -424, Z0, -400, ZA, "lab", { noPipe = true })
put(main, "LabBench", CF(-412, Y0, -287.2)); put(main, "LabBench", CF(-412, Y0, -290.1) * yaw(180)); put(main, "Glassware", CF(-414, Y0 + 3.1, -286.8)); put(main, "Scope", CF(-410, Y0 + 3.1, -286.8)); put(main, "Glassware", CF(-410, Y0 + 3.1, -290.5) * yaw(180)); put(main, "Microscope", CF(-414, Y0 + 3.1, -290.4) * yaw(180)); put(main, "MedCabinet", CF(-422.2, Y0, -290) * yaw(90)); put(main, "MedCabinet", CF(-422.2, Y0, -285.6) * yaw(90)); put(main, "Blackboard", CF(-400.9, Y0 + 3.6, -287.4) * yaw(-90), { scale = 0.95 }); put(main, "FumeHood", CF(-404, Y0, -283.4) * yaw(180)); put(main, "Chair", CF(-406.6, Y0, -290) * yaw(60)); tube(main, -412, Y0 + 11, -288.6, COLD, 1.4, 24, 0); litter(main, l2, rng, { paper = 2, shard = 8, puddle = 1 })
rm(0, "Reagents", -400, Z0, X1, ZA, "tile", { noPipe = true }); put(main, "Shelving", CF(-394, Y0, -287.6) * yaw(-90)); put(main, "Shelving", CF(-398, Y0, -290) * yaw(90), { scale = 0.8 }); prop(main, "Barrel", CF(-396, Y0, -292)); tube(main, -396, Y0 + 11, -287, TEAL, 0.9, 16, 90)
-- директор
local dr = rm(0, "Director", X0, ZB, -472, Z1, "office"); put(main, "Office", CF(-482.6, Y0, -266) * yaw(90)); prop(main, "Armchair", CF(-485.6, Y0, -266) * yaw(90)); put(main, "Bookcase", CF(-474, Y0, -267.4) * yaw(-90)); put(main, "Safe", CF(-485.4, Y0, -271) * yaw(90), { scale = 0.85 }); put(main, "Chair", CF(-478.4, Y0, -266) * yaw(-80)); part(main, CF(-487.1, Y0 + 7.8, -266), V3(0.2, 2.6, 2), M.Wood, C(120, 90, 60), false); part(main, CF(-486.96, Y0 + 7.8, -266), V3(0.1, 2.2, 1.6), M.Fabric, C(110, 96, 78), false); bulb(main, -480, Y0 + 11, -267.6, 2.8, WARM, 1.1, 20); litter(main, dr, rng, { paper = 3 })
-- библиотека
local bl = rm(0, "Library", -472, ZB, -448, Z1, "office"); for i = 0, 3 do put(main, "Bookcase", CF(-468.6 + i * 5.2 + (if i > 1 then 2 else 0), Y0, -264) * yaw(180), { scale = 0.98, solid = true }) end; put(main, "Bookcase", CF(-470.3, Y0, -268.8) * yaw(90)); put(main, "Bookcase", CF(-449.7, Y0, -268.8) * yaw(-90)); den(main, "Desk", CF(-456, Y0, -267.6)); put(main, "Chair", CF(-462.2, Y0, -267.6) * yaw(-80)); put(main, "Chair", CF(-466.4, Y0, -267.4) * yaw(40)); den(main, "BookPile", CF(-468, Y0, -270.8) * yaw(40)); bulb(main, -460, Y0 + 11, -268, 2.8, WARM, 1.2, 22); litter(main, bl, rng, { paper = 4 })
-- архив: сюда приходят за документами
local ar = rm(0, "Archive", -448, ZB, -424, Z1, "office"); for i = 0, 5 do put(main, "Files", CF(-446 + i * 2, Y0, -264.2) * yaw(180)) end; put(main, "Shelving", CF(-430, Y0, -264.1) * yaw(180)); put(main, "Bookcase", CF(-425.7, Y0, -268.8) * yaw(-90)); put(main, "Office", CF(-440, Y0, -268.6)); put(main, "Chair", CF(-440, Y0, -271.6) * yaw(8)); put(main, "Safe", CF(-446.4, Y0, -270.6) * yaw(90), { scale = 0.85 }); bulb(main, -437, Y0 + 11, -268, 2.8, WARM, 1.2, 22); litter(main, ar, rng, { paper = 5 })
rm(0, "Boiler", -424, ZB, -416, Z1, "steel", { noPipe = true }); put(main, "Fusebox", CF(-420, Y0 + 1.8, -262.9) * yaw(180))
-- лестница: пролёт вдоль X, площадка наверху
rm(0, "Stairs", -416, ZB, X1, Z1, "hallway", { noCeil = true, noPipe = true }); put(main, "Stair", CF(-402, Y0, -265.9) * yaw(90), { scale = 1.5 }); prop(main, "WoodCrate", CF(-413, Y0, -265) * yaw(12)); prop(main, "Barrel", CF(-410, Y0, -264.4)); cage(main, -404, Y0 + 7.6, -272.1, 0, ORANGE, 1.5, 24)
rm(1, "StairsUp", -416, ZB, X1, Z1, "hallway", { noFloor = true, noPipe = true })
part(main, CF(-404, Y2 - 0.25, -271.1), V3(24, 0.5, 3.8), M.Concrete, C(116, 112, 102), true); part(main, CF(-412, Y2 - 0.25, -265.6), V3(8, 0.5, 7.2), M.Concrete, C(116, 112, 102), true)
for i = 0, 1 do put(main, "Rail", CF(-404 + i * 7.4, Y2, -269.3), { scale = 0.93 }) end; tube(main, -406, Y2 + 11, -268, COLD, 1.2, 26, 0)

-- второй этаж: большая лаборатория
local b1 = rm(1, "BigLab", X0, Z0, -456, ZA, "lab", { noPipe = true })
for i = 0, 1 do local x = -479 + i * 12; put(main, "LabBench", CF(x, Y2, -286.6)); put(main, "LabBench", CF(x, Y2, -289.5) * yaw(180)); put(main, "Glassware", CF(x - 2, Y2 + 3.1, -286.2)); put(main, if i == 0 then "Scope" else "Microscope", CF(x + 2, Y2 + 3.1, -286.2)); put(main, "Glassware", CF(x + 1, Y2 + 3.1, -289.9) * yaw(180)); put(main, "Chair", CF(x + 5.4, Y2, -288) * yaw(-90 + i * 30)) end
vat(main, CF(-485, Y2, -291) * yaw(90), "Gnawer", nil, 0.62); vat(main, CF(-485, Y2, -285) * yaw(90), nil, nil, 0.62); put(main, "FumeHood", CF(-458.4, Y2, -290) * yaw(-90)); put(main, "MedCabinet", CF(-458.2, Y2, -285) * yaw(-90)); tube(main, -480, Y2 + 11, -287.5, COLD, 1.3, 24, 0); tube(main, -466, Y2 + 11, -287.5, COLD, 1.3, 24, 0); litter(main, b1, rng, { paper = 4, shard = 10, puddle = 1 })
-- зал учёного совета
local sc = rm(1, "Council", -456, Z0, -424, ZA, "office"); part(main, CF(-440, Y2 + 2.8, -287.6), V3(16, 0.3, 4.4), M.Wood, C(126, 92, 62), true); for _, x in { -446, -434 } do part(main, CF(x, Y2 + 1.3, -287.6), V3(0.5, 2.7, 3.4), M.Wood, C(104, 76, 52), true) end
for i = 0, 4 do if i % 4 == 0 then put(main, "Chair", CF(-446.6 + i * 3.3, Y2, -284.4) * yaw(180 + (i * 37) % 24 - 12), nil) end; put(main, "Chair", CF(-446.6 + i * 3.3, Y2, -290.8) * yaw((i * 53) % 30 - 15)) end; put(main, "Blackboard", CF(-455.1, Y2 + 3.6, -287.4) * yaw(90)); for i = 0, 5 do furn(main, "Papers", CF(-446 + i * 2.4, Y2 + 2.95, -287.6 + (i % 2)) * yaw(i * 50), { solid = false }) end; part(main, CF(-424.95, Y2 + 7, -287.5), V3(0.2, 4, 6), M.Fabric, C(126, 40, 34), false); put(main, "Bookcase", CF(-425.7, Y2, -284) * yaw(-90)); bulb(main, -444, Y2 + 11, -287.6, 3, WARM, 1.2, 22); bulb(main, -434, Y2 + 11, -287.6, 3, WARM, 1.2, 22); litter(main, sc, rng, { paper = 4 })
-- лаборатория поля
local fl = rm(1, "FieldLab", -424, Z0, X1, ZA, "lab", { noPipe = true }); exhibit(main, CF(-396, Y2, -290.4) * yaw(-90), "art_battery"); exhibit(main, CF(-396, Y2, -284.6) * yaw(-90), "art_lodestar"); put(main, "Console", CF(-410, Y2, -291) , { scale = 0.85 }); put(main, "Mainframe", CF(-421.8, Y2, -291) * yaw(90), { scale = 0.95 }); put(main, "Mainframe", CF(-421.8, Y2, -286.6) * yaw(90), { scale = 0.95 }); put(main, "LabBench", CF(-414.6, Y2, -283.2) * yaw(180)); put(main, "Scope", CF(-416, Y2 + 3.1, -283.8) * yaw(180)); prop(main, "Detector", CF(-413, Y2 + 3.1, -283.8)); tube(main, -414, Y2 + 11, -287.5, COLD, 1.3, 24, 0); litter(main, fl, rng, { paper = 3, shard = 5 })
-- музей: чучело в витрине, образцы
local mu = rm(1, "Museum", X0, ZB, -464, Z1, "lobby"); for i, q in { { -484, "art_shellstone" }, { -478, "art_twist" }, { -472, "art_veinroot" } } do exhibit(main, CF(q[1] :: number, Y2, -264.8) * yaw(180), q[2] :: string) end; part(main, CF(-467.4, Y2 + 0.7, -267), V3(4.4, 1.4, 7), M.Wood, C(116, 86, 58), true); body(main, "MutantModels", "Howler", CF(-467.4, Y2 + 3.4, -267) * yaw(90), 0.8); local vit = part(main, CF(-467.4, Y2 + 4, -267), V3(4.2, 5.2, 6.8), M.Glass, C(170, 190, 186), true); vit.Transparency = 0.85; bulb(main, -476, Y2 + 11, -268, 2.8, WARM, 1.1, 22); litter(main, mu, rng, { paper = 1, shard = 6, shardMat = M.Glass, shardColor = C(120, 136, 134) })
local zr = rm(1, "Deputy", -464, ZB, -448, Z1, "office"); put(main, "Office", CF(-452, Y2, -266) * yaw(-90)); put(main, "Chair", CF(-449.4, Y2, -266) * yaw(-90)); put(main, "Safe", CF(-461.6, Y2, -264.6) * yaw(180), { scale = 0.85 }); put(main, "Files", CF(-462.2, Y2, -269) * yaw(90)); put(main, "Files", CF(-462.2, Y2, -271) * yaw(90)); bulb(main, -456, Y2 + 11, -267.6, 2.8, WARM, 1, 18); litter(main, zr, rng, { paper = 3 })
local ev = rm(1, "Computers", -448, ZB, -424, Z1, "lab", { noPipe = true }); for i = 0, 4 do put(main, "Mainframe", CF(-445 + i * 4.5, Y2, -264.2) * yaw(180), { scale = 0.98 }) end; put(main, "Office", CF(-438, Y2, -270.6)); put(main, "Terminal", CF(-438, Y2 + 3, -270.6), { scale = 0.85 }); tube(main, -436, Y2 + 11, -268, TEAL, 1.1, 24, 0); litter(main, ev, rng, { paper = 2 })
rm(1, "Closet", -424, ZB, -416, Z1, "dark", { noPipe = true })
-- третий этаж закрыт: темнота за стёклами
part(main, CF(-440, Y0 + F * 2 + 6, -278), V3(93, 11, 29), M.Slate, C(20, 20, 20), true).Name = "Closed"

-- ================================================= двор
local yard = Instance.new("Model")
yard.Name = "Institute_Yard"
yard.Parent = g
paint({ V3(-440, 20, -302), V3(-440, 20, -420) }, 13, M.Asphalt)
paint({ V3(-440, 20, -330), V3(-366, 20, -334) }, 12, M.Asphalt)
paint({ V3(-478, 20, -304), V3(-402, 20, -304) }, 10, M.Concrete)
for _, x in { -462, -418 } do
	local y = ground(x, -309)
	part(yard, CF(x, y + 0.3, -309), V3(20, 0.9, 5), M.Concrete, C(120, 118, 110), true); part(yard, CF(x, y + 0.7, -309), V3(18.6, 0.3, 3.8), M.Mud, C(72, 58, 44), false)
	for i = 0, 8 do rod(yard, V3(x - 8 + i * 2, y + 0.8, -309), V3(x - 8 + i * 2 + 0.3, y + 1.8 + i % 3 * 0.4, -308.8), 0.12, M.Wood, C(104, 90, 70)) end
	place(yard, "Bench", CF(x, (ground(x, -313.6)), -313.6) * yaw(180), {})
end
for _, q in { { -451, -324 }, { -429, -324 }, { -451, -360 }, { -429, -372 } } do place(yard, "Lamp", CF(q[1], ground(q[1], q[2]) - 0.3, q[2]) * yaw(if q[1] < -440 then 90 else -90), {}) end
-- забор: юг и запад целиком, север с воротами, восток открыт к станции
for i = 0, 12 do for _, q in { { -508, -262 - i * 9.8, 90 } } do if i ~= 5 then place(yard, "Fence", CF(q[1], ground(q[1], q[2]) - 0.4, q[2]) * yaw(q[3] + (if i == 8 then 6 else 0)), {}) end end end
for i = 0, 13 do local x = -503 + i * 9.8; if math.abs(x + 440) > 10 and i ~= 11 then place(yard, "Fence", CF(x, ground(x, -396) - 0.4, -396) * yaw(if i % 4 == 1 then 3 else 0), {}) end end
for _, x in { -449, -431 } do local y = ground(x, -396); part(yard, CF(x, y + 5, -396), V3(2.4, 11, 2.4), M.Concrete, C(132, 128, 116), true); part(yard, CF(x, y + 10.8, -396), V3(3.2, 0.8, 3.2), M.Concrete, C(110, 108, 100), true) end
do -- шлагбаум и проходная
	local y = ground(-452, -388)
	rod(yard, V3(-448.6, y + 3.4, -392), V3(-436, y + 9.6, -392), 0.5, M.Metal, C(190, 184, 170)); for i = 0, 3 do local a = 0.15 + i * 0.25; local p, q = V3(-448.6, y + 3.4, -392):Lerp(V3(-436, y + 9.6, -392), a), V3(-448.6, y + 3.4, -392):Lerp(V3(-436, y + 9.6, -392), a + 0.1); rod(yard, p, q, 0.56, M.Metal, C(160, 48, 38)) end
	part(yard, CF(-448.6, y + 1.8, -392), V3(1.2, 3.8, 1.2), M.Metal, C(120, 60, 50), true)
	local h = Instance.new("Model"); h.Name = "Checkpoint"; h.Parent = yard
	local o = CF(-458, y, -386)
	part(h, o * CF(0, -0.4, 0), V3(11, 1.4, 9), M.Concrete, C(110, 108, 100), true); wall(h, o * CF(-5, 0.3, -4), 10, 8, { { 5, 3, 5, 3 } }, C(168, 160, 136), M.Plaster, 0.5); wall(h, o * CF(-5, 0.3, 4), 10, 8, {}, C(168, 160, 136), M.Plaster, 0.5); wall(h, o * CF(-5, 0.3, -4) * yaw(-90), 8, 8, {}, C(168, 160, 136), M.Plaster, 0.5); wall(h, o * CF(5, 0.3, -4) * yaw(-90), 8, 8, { { 5.4, 0, 3.6, 7 } }, C(168, 160, 136), M.Plaster, 0.5); part(h, o * CF(0, 8.6, 0), V3(11.6, 0.6, 9.6), M.Slate, C(56, 54, 50), true)
	furn(h, "Desk", o * CF(0, 0.3, -2), { scale = 0.8 }); furn(h, "Locker", o * CF(-3.6, 0.3, 2.6)); plate(h, "ПРОХОДНАЯ", o * CF(0, 7.4, -4.3) * yaw(180), 4.4, 0.9)
end
prop(yard, "Truck", CF(-478, ground(-478, -330), -330) * yaw(24)); prop(yard, "Car", CF(-456, ground(-456, -334), -334) * yaw(96)); prop(yard, "Transformer", CF(-396, ground(-396, -300), -300) * yaw(90))
for i, q in { { -470, -300 }, { -412, -318 }, { -388, -290 }, { -500, -280 }, { -424, -360 } } do furn(yard, "Rubble", CF(q[1], ground(q[1], q[2]) - 0.2, q[2]) * yaw(i * 63), { scale = 0.9 }) end
furn(yard, "Pallets", CF(-496, ground(-496, -300), -300) * yaw(14)); furn(yard, "Spool", CF(-394, ground(-394, -330), -330)); for i = 0, 3 do prop(yard, "Barrel", CF(-497 + i * 2.3, ground(-497, -294), -294 - i % 2)) end
-- опытная теплица к западу от корпуса цеха
do
	local y = ground(-410, -376) + 0.1; local o = CF(-406, y, -376)
	part(yard, o * CF(0, 0, 0), V3(26, 1.4, 14), M.Concrete, C(116, 112, 102), true)
	for i = 0, 5 do local x = -12.5 + i * 5; for _, s in { -1, 1 } do rod(yard, (o * CF(x, 0.6, s * 6.6)).Position, (o * CF(x, 7, s * 6.6)).Position, 0.3, M.CorrodedMetal, C(112, 90, 74)); rod(yard, (o * CF(x, 7, s * 6.6)).Position, (o * CF(x, 10, 0)).Position, 0.3, M.CorrodedMetal, C(112, 90, 74)) end
		if i < 5 then for _, s in { -1, 1 } do if (i + s) % 3 ~= 0 then local p = part(yard, o * CF(x + 2.5, 3.8, s * 6.6), V3(4.8, 6.2, 0.1), M.Glass, C(120, 140, 130), true); p.Transparency = 0.6 end; if (i * 2 + s) % 3 ~= 1 then local r = part(yard, o * CF(x + 2.5, 8.5, s * 3.3) * CFrame.Angles(s * 0.427, 0, 0), V3(4.8, 0.1, 7.2), M.Glass, C(120, 140, 130), false); r.Transparency = 0.6 end end end end
	for _, s in { -1, 1 } do part(yard, o * CF(0, 1.6, s * 3.6), V3(22, 2, 3.4), M.WoodPlanks, C(112, 88, 64), true); part(yard, o * CF(0, 2.6, s * 3.6), V3(21.4, 0.3, 2.9), M.Mud, C(70, 56, 42), false); for i = 0, 12 do rod(yard, (o * CF(-10 + i * 1.65, 2.7, s * 3.6)).Position, (o * CF(-10 + i * 1.65 + 0.4, 4 + i % 4 * 0.6, s * 3.6 + 0.3)).Position, 0.12, M.Grass, if i % 3 == 0 then C(96, 116, 58) else C(148, 126, 70)) end end
end

-- ================================================= опытный цех: кирпич, ворота, навес, станки
local sh = Instance.new("Model")
sh.Name = "Institute_NorthWorkshop"
sh.Parent = g
do
	local y = 20.6
	local cx, cz = -480, -366
	part(sh, CF(cx, y - 1.4, cz), V3(46, 2.8, 32), M.Concrete, C(110, 106, 98), true)
	local brick = C(142, 90, 70)
	wall(sh, CF(cx - 22, y, cz - 15), 44, 14, { { 8, 4, 6, 5 }, { 22, 4, 6, 5 }, { 36, 4, 6, 5 } }, brick, M.Brick, 1.2); wall(sh, CF(cx - 22, y, cz + 15), 44, 14, { { 12, 0, 11, 10.5 }, { 34, 4, 6, 5 } }, brick, M.Brick, 1.2)
	wall(sh, CF(cx - 22, y, cz - 15) * yaw(-90), 30, 14, { { 15, 4, 6, 5 } }, brick, M.Brick, 1.2); wall(sh, CF(cx + 22, y, cz - 15) * yaw(-90), 30, 14, { { 20, 0, 6, 8.6 } }, brick, M.Brick, 1.2)
	for i = 0, 5 do part(sh, CF(cx - 20 + i * 8, y + 14.6, cz), V3(0.9, 1.2, 31), M.CorrodedMetal, C(96, 78, 64), false) end
	for ix = 0, 5 do for iz = 0, 3 do if not (ix == 3 and iz == 1) and not (ix == 4 and iz == 1) and not (ix == 1 and iz == 3) then part(sh, CF(cx - 19.2 + ix * 7.68, y + 15.5, cz - 12 + iz * 8), V3(7.7, 0.4, 8.1), M.CorrodedMetal, C(112, 90, 74), true) end end end
	for _, q in { { 8, -15 }, { 22, -15 }, { 36, -15 }, { 34, 15 } } do local o = CF(cx - 22 + q[1], y + 6.5, cz + q[2]); for s = -1, 1 do part(sh, o * CF(s * 1.5, 0, 0), V3(0.16, 5, 0.3), M.CorrodedMetal, C(96, 78, 64), false) end; part(sh, o, V3(6, 0.16, 0.3), M.CorrodedMetal, C(96, 78, 64), false); if q[1] ~= 22 then local p = part(sh, o, V3(5.9, 4.9, 0.1), M.Glass, C(70, 84, 82), true); p.Transparency = 0.5 end end
	put(sh, "Generator", CF(cx - 8, y, cz - 9)); put(sh, "Pump", CF(cx + 8, y, cz - 10)); put(sh, "Shelving", CF(cx + 17, y, cz - 13)); put(sh, "Fusebox", CF(cx + 21.3, y + 2, cz - 4) * yaw(-90)); furn(sh, "Desk", CF(cx - 18.6, y, cz + 4) * yaw(90)); furn(sh, "Wheelset", CF(cx + 6, y, cz + 4) * yaw(24)); prop(sh, "Car", CF(cx - 12, y, cz + 6) * yaw(8)); for i = 0, 2 do prop(sh, "Barrel", CF(cx + 18, y, cz + 11 - i * 2.4)) end; prop(sh, "WoodCrateIron", CF(cx + 12, y, cz + 12) * yaw(12)); prop(sh, "WoodCrate", CF(cx + 12.4, y + 2.3, cz + 12) * yaw(-10)); furn(sh, "Rubble", CF(cx + 4, y - 0.1, cz - 2), { scale = 1.1 }); plate(sh, "ОПЫТНЫЙ ЦЕХ", CF(cx - 10, y + 12, cz + 15.7), 8, 1.4, C(110, 34, 28), C(214, 190, 120)); bulb(sh, cx - 8, y + 15, cz - 4, 4, ORANGE, 1.6, 30); bulb(sh, cx + 12, y + 15, cz + 4, 4, ORANGE, 1.1, 26)
end

-- ================================================= крючки
headhouse(g, "CollectorHead", CF(-416, 20.5, -344) * yaw(0), "КОЛЛЕКТОР")
shift("ResearchInstitute", "Portal_InstituteToCollector", CF(-416, 21.1, -345))
shift("ResearchInstitute", "Quest_institute_docs", CF(-440.4, Y0 + 3.2, -268.4))
shift("ResearchInstitute", "Shelter_ResearchInstitute", CF(-440, Y0 + 11, -278), V3(95, 23, 31))
shift("ResearchInstitute", "NpcSpawn_InstGarrison", CF(-440, ground(-440, -318) + 1, -318))
copy(hooks("ResearchInstitute"), "Loot_valley_office_01", "Loot_inst_director", CF(-474, Y0, -271.2) * yaw(-90), { ContainerId = "inst_director_01", RegionId = "research_institute", DisplayName = "Шкаф директора", Tier = 2 })
return #g:GetDescendants()
