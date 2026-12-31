-- ART:palace_inside
-- ДК «Энергетик» внутри, собран заново вместо Inside из pripyat.luau: фойе с галереей и двумя лестницами, гардероб, касса, зал с
-- партером, балконом и сценой, гримёрная, кулисы, на втором этаже библиотека и танцевальный класс. Проёмы стоят по окнам коробки
-- (scripts/blender/town.py, Palace). Радиоузел на сцене ставит signal_fields.luau: пол сцены остаётся на 4,9.
-- Запуск: Edit, world_kit + lab_kit + home_kit + этот скрипт, после pripyat.luau. Можно повторять.
local P = WORLD.Regions.ResidentialDistrict
local palace, H = P.Architecture.Town.Buildings.Palace, P.GameplayHooks
local c = palace:GetPivot() -- X вдоль фасада, +Z на площадь
if palace:FindFirstChild("Inside") then palace.Inside:Destroy() end
local I = Instance.new("Model")
I.Name = "Inside"
I.Parent = palace
local FL, UP, TOP = 1.5, 12, 28.4 -- полы первого и второго этажа, потолок
local WALL, WARMW, FLOOR, RED, OAK, GOLD = C(158, 150, 126), C(150, 116, 88), C(104, 96, 84), C(108, 30, 28), C(106, 74, 48), C(150, 122, 66)
local function box(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, mat: Enum.Material, color: Color3, solid: boolean?): Part
	return part(I, c * CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V3(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), mat, color, solid)
end
local function skin(x0, x1, y0, y1, z0, z1, mat, color) box(x0, x1, y0, y1, z0, z1, mat, color, false).CastShadow = false end
local function at(x: number, y: number, z: number, turn: number?): CFrame return c * CF(x, y, z) * yaw(turn or 0) end
local function pos(x: number, y: number, z: number): Vector3 return (c * CF(x, y, z)).Position end
local rng = Random.new(1986)

-- 1. Коробка изнутри: проёмы ровно по окнам
box(-41, 41, 0.5, FL, -25, 25, M.Concrete, FLOOR)
box(-41, 41, TOP, TOP + 0.8, -25, 25, M.Plaster, C(128, 122, 106))
do
	local front, side, back = {}, {}, { { 71, 0, 6, 7.5 } }
	for i = 0, 11 do
		table.insert(front, { 2.5 + 7 * i, 0, 6.2, 8.5 })
		table.insert(front, { 2.5 + 7 * i, 10.5, 6.2, 13 })
	end
	for i = 0, 4 do table.insert(side, { 5 + 10 * i, 14, 4, 9 }) end
	for i = 0, 5 do table.insert(back, { 74 - 13 * i, 13.5, 4, 6 }) end
	local h = TOP - FL
	wall(I, at(-41, FL, 24.7), 82, h, front, WALL, M.Plaster, 0.8)
	wall(I, at(-41, FL, -24.7), 82, h, back, WALL, M.Plaster, 0.8)
	wall(I, at(-40.8, FL, -25, -90), 50, h, side, WALL)
	wall(I, at(40.8, FL, -25, -90), 50, h, side, WALL)
	wall(I, at(-41, FL, 6), 82, h, {
		{ 41, 0, 8, 9 }, { 19, 0, 5, 8.4 }, { 63, 0, 5, 8.4 }, { 7.5, 0, 4, 8 }, { 74.5, 0, 4, 8 },
		{ 7.5, UP - FL, 4, 7.6 }, { 74.5, UP - FL, 4, 7.6 }, { 26, UP - FL, 4, 7.6 }, { 56, UP - FL, 4, 7.6 },
	}, WARMW)
	for _, s in { -1, 1 } do
		wall(I, at(s * 26, FL, -24.4, -90), 30.2, h, { { 5.4, 3.4, 4, 7.6 }, { 17.4, 0, 4, 8 } }, WALL)
		wall(I, at(if s < 0 then -40.6 else 26.2, FL, -9), 14.4, 9.7, { { 7.2, 0, 4, 8 } }, WALL)
	end
end
task.wait()

-- 2. Фойе: галерея, лестницы, колонны
box(-40.6, 40.6, UP - 0.8, UP, 6.3, 14, M.Concrete, C(122, 116, 102))
skin(-40.6, 40.6, UP - 1.1, UP + 0.12, 13.95, 14.15, M.WoodPlanks, OAK)
skin(-40.6, 40.6, UP, UP + 0.05, 6.4, 13.9, M.WoodPlanks, C(118, 88, 62))
skin(-40.4, 40.4, FL, FL + 0.05, 6.4, 24.2, M.CeramicTiles, C(136, 126, 106))
for i = 0, 4 do skin(-36 + i * 16, -28 + i * 16, FL + 0.03, FL + 0.08, 17, 23, M.CeramicTiles, C(108, 60, 48)) end
for _, x in { 6.5, 19.5, 33 } do
	for _, s in { -1, 1 } do
		box(s * x - 0.7, s * x + 0.7, FL, TOP, 12.4, 13.8, M.Plaster, C(148, 140, 122))
		skin(s * x - 0.78, s * x + 0.78, FL, FL + 4.4, 12.32, 13.88, M.CeramicTiles, C(96, 58, 48))
		skin(s * x - 0.95, s * x + 0.95, TOP - 0.7, TOP, 12.15, 14.05, M.Plaster, C(132, 124, 106))
	end
end
for _, s in { -1, 1 } do
	box(s * 34, s * 40.6, UP - 0.8, UP, 14, 18.4, M.Concrete, C(122, 116, 102))
	HOME.flight(I, pos(s * 20, FL, 16.3), pos(s * 34, UP, 16.3), 4.2, 21, C(136, 128, 112))
	for _, z in { 14.4, 18.2 } do HOME.rail(I, pos(s * 20, FL, z), pos(s * 34, UP, z), 3.2, 7) end
	HOME.rail(I, pos(s * 34.1, UP, 18.3), pos(s * 40.5, UP, 18.3), 3.2, 4)
	-- ковровая дорожка на лестнице
	local a, b = pos(s * 20.2, FL + 0.32, 16.3), pos(s * 33.8, UP + 0.12, 16.3)
	part(I, CFrame.lookAt((a + b) / 2, b), V3(2.2, 0.05, (b - a).Magnitude), M.Fabric, RED, false)
end
HOME.rail(I, pos(-33.9, UP, 13.8), pos(33.9, UP, 13.8), 3.2, 32)

-- мозаика над галереей: солнце, лучи и атом
do
	local m = at(0, 20.8, 6.32)
	part(I, m, V3(25, 13, 0.12), M.CeramicTiles, C(58, 78, 96), false)
	for i = 0, 20 do
		local a = math.pi * i / 20
		local len = math.min(11.6 / math.max(math.abs(math.cos(a)), 0.01), 11.6 / math.max(math.sin(a), 0.01))
		if rng:NextNumber() < 0.86 then part(I, m * CF(0, -6, 0.08) * CFrame.Angles(0, 0, a) * CF(len / 2 + 1.6, 0, 0), V3(len - 3.4, 0.62, 0.08), M.CeramicTiles, ({ C(168, 122, 52), C(142, 66, 44), C(186, 160, 104) })[i % 3 + 1], false).CastShadow = false end
	end
	for k, r in { 5.2, 3.8, 2.3 } do -- солнце выложено рядами плитки
		for q = 0, math.ceil(r / 0.52) - 1 do
			local y = (q + 0.5) * 0.52
			local w = 2 * math.sqrt(math.max(r * r - y * y, 0.09))
			part(I, m * CF(0, -6.4 + y, 0.1 + k * 0.03), V3(w, 0.5, 0.08), M.CeramicTiles, ({ C(150, 60, 40), C(178, 116, 48), C(196, 164, 92) })[k], false).CastShadow = false
		end
	end
	for o = 0, 2 do
		for i = 0, 15 do
			local a, b = i / 16 * math.pi * 2, (i + 1) / 16 * math.pi * 2
			local turn = CFrame.Angles(0, 0, o * math.pi / 3)
			local p, q = (m * CF(0, 1, 0.32) * turn * CF(math.cos(a) * 4.8, math.sin(a) * 1.7, 0)).Position, (m * CF(0, 1, 0.32) * turn * CF(math.cos(b) * 4.8, math.sin(b) * 1.7, 0)).Position
			rod(I, p, q, 0.22, M.Metal, C(196, 190, 170))
		end
	end
	local core = part(I, m * CF(0, 1, 0.3), V3(1.4, 1.4, 1.4), M.Metal, C(150, 44, 34), false)
	core.Shape = Enum.PartType.Ball
	plate(I, "МИРНЫЙ АТОМ В КАЖДЫЙ ДОМ", at(0, 27.7, 6.4), 22, 1.1, C(110, 34, 28), C(228, 212, 170))
	for _ = 1, 26 do -- отлетевшая плитка
		part(I, at(rng:NextNumber(-14, 14), UP + 0.1, rng:NextNumber(6.7, 9.4), rng:NextNumber(0, 360)), V3(0.5, 0.1, 0.4), M.CeramicTiles, C(120, 90, 60), false).CastShadow = false
	end
end
task.wait()

-- гардероб и касса под галереей
for _, s in { -1, 1 } do
	local x0, x1 = s * 5.4, s * 18.4
	local lo, hi = math.min(x0, x1), math.max(x0, x1)
	for _, x in { x0, x1 } do box(x - 0.2, x + 0.2, FL, UP - 0.8, 6.3, 12, M.WoodPlanks, OAK) end
	if s < 0 then
		box(lo, hi - 3, FL, FL + 3.3, 11.4, 12, M.WoodPlanks, OAK) skin(lo - 0.1, hi - 2.9, FL + 3.3, FL + 3.5, 11, 12.2, M.Wood, C(82, 56, 38))
		for _, z in { 7.6, 9.6 } do
			rod(I, pos(lo + 0.6, FL + 5.6, z), pos(hi - 3.6, FL + 5.6, z), 0.16, M.Metal, C(110, 104, 92))
			for _, x in { lo + 0.8, hi - 3.8 } do box(x - 0.1, x + 0.1, FL, FL + 5.6, z - 0.1, z + 0.1, M.Metal, C(96, 92, 82), false) end
			for x = lo + 1.4, hi - 4.2, 0.9 do
				local k = rng:NextNumber()
				if k < 0.3 then -- забытое пальто
					local col = ({ C(70, 62, 52), C(84, 44, 40), C(58, 66, 74) })[rng:NextInteger(1, 3)]
					box(x - 0.18, x + 0.18, FL + 1.6, FL + 5.3, z - 0.7, z + 0.7, M.Fabric, col, false)
				elseif k < 0.8 then
					box(x - 0.04, x + 0.04, FL + 5.05, FL + 5.5, z - 0.6, z + 0.6, M.Wood, C(120, 92, 62), false).CastShadow = false
				end
			end
		end
		plate(I, "ГАРДЕРОБ", at((lo + hi) / 2 - 1.5, FL + 8.3, 12.15), 5.6, 1.1, C(70, 56, 40), C(226, 206, 160))
	else
		wall(I, at(lo, FL, 12), hi - lo, UP - 0.8 - FL, { { 3.4, 3.2, 2.4, 2.4 }, { 7.4, 3.2, 2.4, 2.4 }, { 11.2, 0, 3, 7.4 } }, OAK, M.WoodPlanks, 0.4)
		for _, x in { 3.4, 7.4 } do
			box(lo + x - 1.4, lo + x + 1.4, FL + 3, FL + 3.2, 11.4, 12.9, M.Wood, C(82, 56, 38))
			for k = -2, 2 do box(lo + x + k * 0.45 - 0.05, lo + x + k * 0.45 + 0.05, FL + 3.9, FL + 5.6, 12, 12.1, M.Metal, C(104, 96, 80), false) end
		end
		plate(I, "КАССА", at(lo + 5.4, FL + 7.2, 12.26), 4, 1, C(70, 56, 40), C(226, 206, 160))
		plate(I, "БИЛЕТОВ НЕТ", at(lo + 3.4, FL + 4.4, 12.3) * CFrame.Angles(0, 0, 0.1), 1.9, 0.7, C(206, 196, 164), C(120, 36, 30))
		furn(I, "Desk", at(lo + 3.2, FL, 9.4)) put(I, "Chair", at(lo + 6.2, FL, 8.6, 30)) put(I, "Safe", at(lo + 1.8, FL, 7.4)) furn(I, "Papers", at(lo + 6.4, FL, 10.6), { solid = false })
		copy(H, "Loot_prip_lobby_01", "Loot_prip_palace_02", at(lo + 9.6, FL, 7.8), { ContainerId = "prip_palace_02", DisplayName = "Ящик в кассе" })
	end
end
-- вход: створки, коврик; обе боковые двери тоже открыты
for _, q in { { -3.5, 96 }, { 3.5, 84 }, { -24.5, 100 }, { 24.5, 78 } } do
	local x, turn = q[1], q[2]
	HOME.door(I, at(x, FL, 24.6), 6.1, 8.5, nil, OAK)
	for _, s in { -1, 1 } do
		local h = at(x + s * 2.8, FL + 0.1, 24.4) * yaw(if s < 0 then turn else 180 - turn)
		part(I, h * CF(1.35, 4, 0), V3(2.7, 7.9, 0.2), M.Wood, OAK, false)
		part(I, h * CF(1.35, 5, 0), V3(1.8, 4.6, 0.26), M.Glass, C(110, 124, 120), false).Transparency = 0.5
		part(I, h * CF(2.3, 4, 0), V3(0.16, 1.8, 0.6), M.Metal, GOLD, false)
	end
end
skin(-7, 7, FL + 0.05, FL + 0.12, 14.6, 23.4, M.Fabric, C(82, 34, 32))
-- рухнувшая люстра
do
	local b = at(9.5, FL + 0.9, 20) * CFrame.Angles(0.16, 0, 0.1)
	for k, r in { 3.4, 2 } do
		for i = 0, 11 do
			local a, e = i / 12 * math.pi * 2, (i + 1) / 12 * math.pi * 2
			if i ~= 4 then rod(I, (b * CF(math.cos(a) * r, k * 0.7, math.sin(a) * r)).Position, (b * CF(math.cos(e) * r, k * 0.7, math.sin(e) * r)).Position, 0.2, M.Metal, GOLD) end
			if i % 2 == k % 2 then
				local lamp = part(I, b * CF(math.cos(a) * r, k * 0.7 + 0.45, math.sin(a) * r), V3(0.7, 0.7, 0.7), M.Glass, C(196, 190, 168), false)
				lamp.Shape, lamp.Transparency = Enum.PartType.Ball, 0.2
			end
		end
	end
	for i = 0, 3 do local a = i * math.pi / 2 rod(I, (b * CF(0, 2.2, 0)).Position, (b * CF(math.cos(a) * 3.4, 0.7, math.sin(a) * 3.4)).Position, 0.12, M.Metal, GOLD) end
	rod(I, (b * CF(0, 2.2, 0)).Position, pos(12.4, FL + 0.2, 22.6), 0.1, M.Rubber, C(30, 30, 30))
	rod(I, pos(9.5, TOP, 20), pos(9.7, TOP - 2.6, 20.1), 0.1, M.Rubber, C(30, 30, 30))
end
-- афиши, скамьи, кадки
for _, q in { { -27.5, "26 АПРЕЛЯ, 19:00\nКИНО", C(120, 40, 34) }, { -21, "ТАНЦЫ\nпо субботам", C(52, 74, 92) }, { 21, "1 МАЯ\nПРАЗДНИЧНЫЙ\nКОНЦЕРТ", C(126, 44, 32) }, { 27.5, "ЗАПИСЬ В КРУЖКИ\nрадио, шахматы, хор", C(74, 88, 62) } } do
	plate(I, q[2] :: string, at(q[1] :: number, UP + 4.6, 6.4) * CFrame.Angles(0, 0, rng:NextNumber(-0.05, 0.05)), 3.4, 4.4, q[3] :: Color3, C(224, 210, 172)).Material = M.Fabric
end
for _, x in { -16, 16.5, -34 } do place(I, "Bench", at(x, FL, 22.6, 180 + rng:NextNumber(-6, 6))) end
for _, x in { -10.6, 28.8 } do
	box(x - 1, x + 1, FL, FL + 1.9, 21, 23, M.Wood, C(92, 66, 46)) skin(x - 0.85, x + 0.85, FL + 1.9, FL + 1.95, 21.15, 22.85, M.Ground, C(70, 56, 42))
	for i = 0, 5 do rod(I, pos(x, FL + 1.9, 22), pos(x + math.cos(i * 1.05) * 1.3, FL + 4.6 + (i % 3) * 0.6, 22 + math.sin(i * 1.05) * 1.2), 0.1, M.Wood, C(104, 86, 56)) end
end
furn(I, "Rubble", at(20.4, FL, 21, 30), { solid = false }) furn(I, "Rubble", at(-22, FL, 21.5, 80), { solid = false, scale = 0.7 })
HOME.debris(I, (c * CF(0, 0, 15)).X, (c * CF(0, 0, 23.6)).X, c.Y + FL + 0.06, (c * CF(38, 0, 0)).Z, (c * CF(-38, 0, 0)).Z, 60, 21)
HOME.debris(I, (c * CF(0, 0, 7)).X, (c * CF(0, 0, 13.4)).X, c.Y + UP + 0.06, (c * CF(38, 0, 0)).Z, (c * CF(-38, 0, 0)).Z, 34, 22)
task.wait()

-- 3. Двери между фойе, залом и крыльями
local function doors(x: number, y: number, z: number, w: number, h: number, turn: number, text: string?, face: number?)
	local f = face or 0
	HOME.door(I, at(x, y, z, f), w, h, if w <= 5 then turn else nil, OAK, nil, false)
	if w > 5 then
		for _, s in { -1, 1 } do
			local hinge = at(x, y, z, f) * CF(s * (w / 2 - 0.3), 0.08, 0) * yaw(if s < 0 then turn else 180 - turn)
			part(I, hinge * CF(w / 4 - 0.2, h / 2 - 0.2, 0), V3(w / 2 - 0.4, h - 0.5, 0.24), M.Wood, OAK, false)
			part(I, hinge * CF(w / 2 - 0.9, h / 2, 0), V3(0.16, 1.9, 0.6), M.Metal, GOLD, false)
		end
	end
	if text then plate(I, text, at(x, y, z, f) * CF(0, h + 0.7, 0.4), math.max(w, #text * 0.17), 0.8, C(70, 56, 40), C(226, 206, 160)) end
end
doors(0, FL, 6, 8, 9, -104) doors(-22, FL, 6, 5, 8.4, -98) doors(22, FL, 6, 5, 8.4, -80)
plate(I, "ЗРИТЕЛЬНЫЙ ЗАЛ", at(0, FL + 9.35, 6.4), 7, 0.7, C(70, 56, 40), C(226, 206, 160))
doors(-33.5, FL, 6, 4, 8, -86, "РАДИОКРУЖОК") doors(33.5, FL, 6, 4, 8, -92, "ГРИМЁРНАЯ")
doors(-33.5, UP, 6, 4, 7.6, -94, "БИБЛИОТЕКА") doors(33.5, UP, 6, 4, 7.6, -88, "ТАНЦЕВАЛЬНЫЙ КЛАСС")
doors(-15, UP, 6, 4, 7.6, -96, "БАЛКОН") doors(15, UP, 6, 4, 7.6, -72, "БАЛКОН")
for _, s in { -1, 1 } do
	doors(s * 26, FL, -7, 4, 8, -90, nil, s * 90)
	doors(s * 26, FL + 3.4, -19, 4, 7.6, -84, nil, s * 90)
	doors(s * 33.4, FL, -9, 4, 8, -90)
end

-- 4. Зал: сцена, портал, занавес
skin(-25.7, 25.7, FL, FL + 0.05, -12.6, 5.7, M.WoodPlanks, C(98, 74, 54))
for _, x in { 0, -22.6, 22.6 } do skin(x - 1.5, x + 1.5, FL + 0.04, FL + 0.09, -10.6, 5.6, M.Fabric, C(84, 30, 28)) end
box(-25.7, 25.7, FL, 4.9, -24.3, -12.6, M.WoodPlanks, C(100, 80, 60))
skin(-25.7, 25.7, FL, 4.75, -12.6, -12.45, M.Wood, C(74, 50, 36))
for x = -23, 23, 2 do skin(x - 0.08, x + 0.08, FL, 4.7, -12.45, -12.38, M.Wood, C(54, 36, 26)) end
for i = -9, 9 do if i % 3 ~= 0 then box(i * 2 - 0.45, i * 2 + 0.45, 4.9, 5.25, -13, -12.7, M.Metal, C(70, 66, 58), false).CastShadow = false end end
for _, s in { -1, 1 } do HOME.flight(I, pos(s * 18.4, FL, -8.4), pos(s * 18.4, 4.9, -12.6), 4, 7, C(96, 74, 54), M.WoodPlanks) end
wall(I, at(-25.7, 4.9, -13), 51.4, TOP - 4.9, { { 25.7, 0, 42, 16.6 } }, C(140, 104, 78), M.Plaster, 0.9)
for _, s in { -1, 1 } do box(s * 21 - 0.45, s * 21 + 0.45, 4.9, 21.9, -13.1, -12.3, M.Wood, GOLD, false) end
box(-21.4, 21.4, 21.4, 22.3, -13.1, -12.3, M.Wood, GOLD, false)
plate(I, "ИСКУССТВО ПРИНАДЛЕЖИТ НАРОДУ", at(0, 24.2, -12.5), 26, 1.5, C(116, 34, 28), C(228, 208, 160))
-- складки ткани от карниза до низа: ничего не висит само по себе
local function drape(x0: number, x1: number, y: number, h: number, z: number, step: number, color: Color3, ragged: number?)
	local n = math.max(2, math.floor((x1 - x0) / step + 0.5))
	for i = 1, n do
		local x, k = x0 + (i - 0.5) * (x1 - x0) / n, h - rng:NextNumber(0, ragged or 0)
		local col = if i % 2 == 0 then color else color:Lerp(Color3.new(), 0.1)
		part(I, at(x, y - k / 2, z + (i % 2) * 0.14), V3((x1 - x0) / n + 0.1, k, 0.22), M.Fabric, col, false)
	end
end
rod(I, pos(-21, 21.5, -13.9), pos(21, 21.5, -13.9), 0.24, M.Metal, C(90, 84, 74))
drape(-20.8, -12.5, 21.4, 16.4, -13.9, 0.8, RED) drape(15.6, 20.8, 21.4, 16.4, -13.9, 0.8, RED, 1.2) drape(8.2, 13.4, 21.4, 11.5, -13.9, 0.8, RED, 6)
drape(-21, 21, 21.6, 3.2, -13.45, 1.3, RED:Lerp(Color3.new(), 0.12), 0.7)
for i = 0, 5 do part(I, at(4.8 + i * 0.9, 5.1 + (i % 2) * 0.14, -15 + (i % 3) * 0.5, i * 23), V3(2.4, 0.35, 1.4), M.Fabric, RED:Lerp(Color3.new(), 0.1 * (i % 3)), false) end -- сорванная половина на полу
for _, z in { -17, -21 } do -- кулисы и софиты
	rod(I, pos(-24, 24.5, z), pos(24, 24.5, z), 0.2, M.Metal, C(80, 78, 72))
	for _, x in { -22, 22 } do for _, k in { -1.3, 1.3 } do rod(I, pos(x + k, 24.5, z), pos(x + k, TOP, z), 0.1, M.Metal, C(80, 78, 72)) end end
	drape(-24.4, -20.4, 24.5, 19.4, z, 1, C(52, 48, 46)) drape(20.4, 24.4, 24.5, 19.4, z, 1, C(52, 48, 46))
	for x = -14, 14, 7 do
		local b = at(x, 23.8, z) * CFrame.Angles(0.6 + x * 0.02, 0, 0)
		part(I, b, V3(1.1, 1, 1.5), M.Metal, C(46, 46, 44), false) part(I, b * CF(0, 0, 0.78), V3(0.86, 0.76, 0.08), M.Glass, C(120, 116, 96), false)
	end
end

-- партер: ряд стоит на боковинах до пола
local PLUSH = C(112, 40, 36)
local function row(z: number, from: number, count: number, y: number, face: number, lost: number)
	local solid = part(I, at(from + count * 1.05, y + 1.35, z), V3(count * 2.1 + 0.2, 2.7, 1.5), M.Wood, OAK, true)
	solid.Name, solid.Transparency, solid.CastShadow = "Solid", 1, false
	for i = 0, count do box(from + i * 2.1 - 0.1, from + i * 2.1 + 0.1, y, y + 2.2, z - 0.8, z + 0.75, M.Wood, C(84, 58, 40), false).CastShadow = false end
	for i = 0, count - 1 do
		local x = from + i * 2.1 + 1.05
		if rng:NextNumber() >= lost then
			part(I, at(x, y + 2.35, z - face * 0.72) * CFrame.Angles(face * -0.16, 0, 0), V3(1.84, 2.5, 0.3), M.Fabric, PLUSH:Lerp(C(70, 60, 48), rng:NextNumber(0, 0.4)), false)
			if rng:NextNumber() < 0.6 then -- сиденье поднято или опущено
				part(I, at(x, y + 1.75, z - face * 0.36) * CFrame.Angles(face * -0.1, 0, 0), V3(1.78, 1.6, 0.34), M.Fabric, PLUSH, false).CastShadow = false
			else
				part(I, at(x, y + 1.3, z + face * 0.02), V3(1.78, 0.34, 1.4), M.Fabric, PLUSH, false).CastShadow = false
			end
		end
	end
end
for r = 0, 5 do
	local z = -7 + r * 2.6 - (if r == 5 then 0.6 else 0)
	for _, s in { -1, 1 } do row(z, if s < 0 then -19.6 else 2.8, 8, FL, -1, 0.12) end
end
for _, q in { { -1, -4.2, 40 }, { 21.4, 1.4, 100 } } do -- вырванные кресла лежат на спинке
	local b = at(q[1], FL + 0.1, q[2], q[3])
	part(I, b * CF(0, 0.16, 0), V3(1.84, 0.3, 2.4), M.Fabric, PLUSH, false) part(I, b * CF(0, 0.95, 1), V3(1.78, 1.5, 0.34), M.Fabric, PLUSH, false)
	for _, x in { -0.95, 0.95 } do part(I, b * CF(x, 0.75, 0.2), V3(0.18, 1.5, 2.2), M.Wood, C(84, 58, 40), false) end
end
-- балкон
box(-25.7, 25.7, UP - 0.8, UP, 0.4, 5.7, M.Concrete, C(122, 116, 102))
box(-25.7, 25.7, UP, UP + 2.4, 0.4, 0.8, M.WoodPlanks, OAK) skin(-25.7, 25.7, UP + 2.4, UP + 2.6, 0.2, 1, M.Wood, C(80, 54, 38))
for x = -24, 24, 6 do
	skin(x - 2, x + 2, UP + 0.4, UP + 2, 0.3, 0.4, M.Fabric, RED)
	part(I, at(x, UP - 1.6, 4.3) * CFrame.Angles(-0.55, 0, 0), V3(0.7, 0.5, 4), M.Concrete, C(116, 110, 96), false)
end
row(3, -11.4, 5, UP, -1, 0.2) row(3, 1, 5, UP, -1, 0.3)
-- стены зала: деревянные щиты и бра
for _, s in { -1, 1 } do
	for _, z in { -10.4, -2.6, 1.4 } do
		for k = -1, 1 do skin(s * 25.7, s * 25.45, FL + 0.6, FL + (if z > 0 then 8.4 else 17), z + k * 0.9 - 0.36, z + k * 0.9 + 0.36, M.WoodPlanks, OAK:Lerp(C(140, 104, 70), (k + 1) * 0.16)) end
	end
	for _, z in { -5, 4.6 } do
		box(s * 25.7, s * 25.3, FL + 9.6 - (if z > 0 then 2 else 0), FL + 10.6 - (if z > 0 then 2 else 0), z - 0.2, z + 0.2, M.Metal, GOLD, false)
	end
end
HOME.debris(I, (c * CF(0, 0, -11.6)).X, (c * CF(0, 0, 5)).X, c.Y + FL + 0.08, (c * CF(24, 0, 0)).Z, (c * CF(-24, 0, 0)).Z, 44, 23)
furn(I, "Rubble", at(-23.4, FL, 3.6, 110), { solid = false, scale = 0.8 })
for i = 0, 4 do -- провисшая обшивка потолка
	part(I, at(-9 + i * 5, TOP - 1.1 - (i % 2) * 0.5, -3 + (i % 3) * 2.4, i * 20) * CFrame.Angles(0.3 - (i % 3) * 0.2, 0, 0.2), V3(4, 0.12, 3), M.WoodPlanks, C(112, 98, 76), false)
end
for _, q in { { -10, WARM, 0.55 }, { 12, WARM, 0.4 } } do cage(I, pos(q[1], 0, 5.55).X, c.Y + FL + 8.6, pos(q[1], 0, 5.55).Z, -90, q[2], q[3], 22) end
task.wait()

-- 5. Крылья: первый этаж
for _, s in { -1, 1 } do
	local lo, hi = if s < 0 then -40.6 else 26.2, if s < 0 then -26.2 else 40.6
	box(lo, hi, UP - 0.8, UP, -24.4, 5.7, M.Concrete, C(118, 112, 98))
	skin(lo, hi, UP, UP + 0.05, -24.3, 5.6, M.WoodPlanks, if s < 0 then C(110, 84, 58) else C(132, 100, 68))
	skin(lo, hi, FL, FL + 0.05, -8.7, 5.6, M.WoodPlanks, C(104, 80, 58))
	HOME.flight(I, pos(s * 31.4, FL, -19), pos(s * 26.6, FL + 3.4, -19), 4, 7, C(104, 82, 60), M.WoodPlanks)
	for _, z in { -21.1, -16.9 } do HOME.rail(I, pos(s * 31.4, FL, z), pos(s * 26.4, FL + 3.4, z), 3, 3, false) end
end
local function rub(x0, x1, y, z0, z1, n, seed) HOME.debris(I, pos(0, 0, z0).X, pos(0, 0, z1).X, c.Y + y, pos(x1, 0, 0).Z, pos(x0, 0, 0).Z, n, seed) end
-- радиокружок: столы с приёмниками, стенд
for i = 0, 2 do
	HOME.table(I, at(-38.6, FL, -5.6 + i * 4, 90), 3.4, 2.6) put(I, "Chair", at(-35.8, FL, -5.6 + i * 4, -90 + i * 25 - 20))
end
den(I, "Receiver", at(-38.8, FL + 2.7, -5.6, 90)) furn(I, "Radio", at(-38.8, FL + 2.7, -1.6, 90), { solid = false }) den(I, "ArmyRadio", at(-38.8, FL + 2.7, 2.4, 90))
furn(I, "Rack", at(-27.1, FL, 0.6, -90), { scale = 0.8 }) put(I, "Blackboard", at(-40.4, FL + 3.8, -1.6, 90), { scale = 0.9 }) furn(I, "Relay", at(-29.4, FL, 4.9, 180)) rub(-40, -27, FL, -8, 5, 12, 31)
plate(I, "Наш узел слышно в Киеве!", at(-26.4, FL + 8, -1.4, -90), 4.6, 0.9, C(196, 184, 148), C(110, 40, 34))
-- щитовая и склад декораций за сценой слева
put(I, "Fusebox", at(-40.3, FL, -14, 90)) put(I, "Fusebox", at(-40.3, FL, -18.6, 90)) furn(I, "Spool", at(-37.6, FL, -22), { scale = 0.8 }) furn(I, "Pallets", at(-31.4, FL, -23, 6)) furn(I, "Pallets", at(-36.4, FL, -10.8, 80), { scale = 0.8 })
for i = 0, 3 do part(I, at(-28 - i * 0.7, FL + 4.6, -12.6, 88 - i * 5) * CFrame.Angles(-0.08, 0, 0), V3(5.4, 9, 0.2), M.WoodPlanks, ({ C(92, 120, 132), C(120, 128, 84), C(148, 112, 76), C(110, 74, 62) })[i + 1], i == 3) end
-- гримёрная: зеркала с лампами
for i = 0, 2 do
	local z = -5.8 + i * 4.2
	HOME.table(I, at(39, FL, z, 90), 3.6, 2.2, C(120, 92, 64)) put(I, "Chair", at(36.2, FL, z + 0.4, 90 + i * 40 - 30))
	part(I, at(40.42, FL + 5, z), V3(0.1, 3.6, 3), M.Glass, C(46, 56, 56), false).Reflectance = 0.06
	for k = 0, 3 do for _, s in { -1.7, 1.7 } do
		local b = part(I, at(40.3, FL + 3.6 + k * 0.95, z + s), V3(0.34, 0.34, 0.34), M.Glass, C(190, 184, 160), false)
		b.Shape = Enum.PartType.Ball
		if i == 1 and k > 0 and s > 0 then b.Material, b.Color = M.Neon, C(232, 204, 150) if k == 2 then light(b, WARM, 0.9, 20) end end -- сеть от генератора на сцене
	end end
end
HOME.wardrobe(I, at(28.7, FL, -8.6), 105) HOME.sofa(I, at(27, FL, 1.6, 90), C(96, 44, 48)) rub(27, 40, FL, -8, 5, 12, 32)
rod(I, pos(28, FL + 5.4, 4.6), pos(31, FL + 5.4, 4.6), 0.12, M.Metal, C(110, 104, 92)) for _, x in { 28, 31 } do rod(I, pos(x, FL, 4.6), pos(x, FL + 5.4, 4.6), 0.12, M.Metal, C(110, 104, 92)) end
for k = 0, 4 do box(28.3 + k * 0.5, 28.6 + k * 0.5, FL + 1.8, FL + 5.3, 4, 5.2, M.Fabric, ({ C(150, 60, 50), C(70, 80, 120), C(160, 140, 90), C(80, 50, 76), C(176, 170, 150) })[k + 1], false) end
-- кулисы справа: чёрный ход
furn(I, "Pallets", at(38, FL, -22.4, 90)) local pile = den(I, "Crates", at(38, FL, -12.6, 90)) pile.Size *= 0.5 pile.CFrame = at(38, FL + pile.Size.Y / 2, -12.6, 90) furn(I, "Locker", at(39.4, FL, -19, -90)) furn(I, "Locker", at(39.4, FL, -16.7, -90)) rub(28, 40, FL, -23, -10, 10, 33)
HOME.door(I, at(30, FL, -24.7), 6, 7.5, nil, OAK)
plate(I, "ТИШЕ! ИДЁТ СПЕКТАКЛЬ", at(33.4, FL + 8.8, -9.4, 180), 5, 0.8, C(110, 34, 28), C(228, 212, 170))

-- 6. Второй этаж: библиотека и танцевальный класс
for i = 0, 3 do
	for _, q in { { -38, 0 }, { -31.6, 0 } } do
		if not (i == 2 and q[1] == -31.6) then
			for _, f in { 0, 180 } do put(I, "Bookcase", at(q[1], UP, -21 + i * 5.2, f) * CF(0, 0, 0.8)) end
		end
	end
end
put(I, "Bookcase", at(-31.4, UP + 0.8, -10.4, 8) * CFrame.Angles(math.pi / 2, 0, 0)) -- упавший шкаф
HOME.table(I, at(-37.4, UP, 1.6), 5.4, 3, C(112, 84, 56)) put(I, "Chair", at(-37.4, UP, 4)) put(I, "Chair", at(-34, UP, 0.8, 70)) put(I, "Office", at(-29.6, UP, 0.4, -90)) put(I, "Files", at(-27.4, UP, -4, -90))
for i = 0, 4 do put(I, "PaperSpill", at(-38 + (i * 47 % 11), UP, -22 + i * 5.6, i * 70)) end
rub(-40, -27, UP, -24, 5, 26, 34)
plate(I, "СОБЛЮДАЙТЕ ТИШИНУ", at(-26.4, UP + 6.4, -12, -90), 5, 0.9, C(74, 88, 62), C(226, 216, 180))
for i = 0, 4 do -- зеркальная стена и станок
	local z = -21.6 + i * 4.8
	if i ~= 3 then part(I, at(26.42, UP + 4.4, z), V3(0.1, 7.4, 4.5), M.Glass, C(44, 54, 54), false).Reflectance = 0.08 end
end
for i = 0, 5 do box(26.3, 27.3, UP, UP + 3.4, -24 + i * 4.8 - 0.08, -24 + i * 4.8 + 0.08, M.Metal, C(96, 92, 84), false) end
rod(I, pos(27.2, UP + 3.4, -24), pos(27.2, UP + 3.4, 0), 0.22, M.Wood, C(120, 88, 58))
do -- пианино
	local b = at(39.2, UP, -6, -90)
	part(I, b * CF(0, 2.1, 0), V3(5, 4.2, 1.6), M.Wood, C(54, 34, 26), true) part(I, b * CF(0, 2.5, 1.3), V3(4.8, 0.3, 1.2), M.Wood, C(54, 34, 26), true)
	part(I, b * CF(0, 2.68, 1.45), V3(4.3, 0.08, 0.8), M.Plastic, C(196, 190, 170), false)
	for k = 0, 11 do if k % 7 ~= 2 and k % 7 ~= 6 then part(I, b * CF(-1.95 + k * 0.35, 2.75, 1.25), V3(0.14, 0.1, 0.45), M.Plastic, C(24, 24, 24), false) end end
	for _, x in { -2.2, 2.2 } do part(I, b * CF(x, 1.2, 1.7), V3(0.3, 2.4, 0.3), M.Wood, C(54, 34, 26), false) end
	HOME.stool(I, b * CF(0.3, 0, 3), C(48, 40, 36))
end
prop(I, "Armchair", at(38.6, UP, 3.4, -120)) furn(I, "Rubble", at(35, UP, -20, 40), { solid = false }) rub(28, 40, UP, -24, 5, 18, 35)
for i = 0, 2 do put(I, "Chair", at(39.4, UP, -14 - i * 2.6, -90 + i * 12)) end
plate(I, "25.04. РЕПЕТИЦИЯ В 17:00", at(40.42, UP + 6, 4.6, -90), 4, 0.9, C(196, 184, 148), C(60, 52, 90))
-- 7. Свет: линия от генератора на сцене, где-то ещё живая
bulb(I, pos(-34, 0, -1).X, c.Y + UP - 0.9, pos(-34, 0, -1).Z, 2.4, WARM, 1.1, 22) bulb(I, pos(-33, 0, -17).X, c.Y + UP - 0.9, pos(-33, 0, -17).Z, 2.2, ORANGE, 0.8, 20)
bulb(I, pos(34, 0, -17).X, c.Y + UP - 0.9, pos(34, 0, -17).Z, 2.2, ORANGE, 0.8, 20) bulb(I, pos(-34, 0, -9).X, c.Y + TOP, pos(-34, 0, -9).Z, 6.5, WARM, 1, 26)
bulb(I, pos(34, 0, -10).X, c.Y + TOP, pos(34, 0, -10).Z, 6.5, WARM, 0.8, 26)
for _, x in { -11, 12 } do bulb(I, pos(x, 0, 9.6).X, c.Y + UP - 0.9, pos(x, 0, 9.6).Z, 2, WARM, 0.9, 20) end
for _, x in { -24, 25 } do cage(I, pos(x, 0, 6.45).X, c.Y + FL + 8, pos(x, 0, 6.45).Z, 90, WARM, 0.9, 24) end
return ("Энергетик: деталей %d"):format(#I:GetDescendants())
