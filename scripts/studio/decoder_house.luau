-- ART:decoder_house
-- «Чужая азбука»: дом № 7 у колеса обозрения (PanelBlock_East) открыт внутри. Четыре этажа, лестница, восемь квартир: две заперты,
-- шесть обставлены. Марш на четвёртый этаж завален, туда лезут через пролом в квартире 5. Детали декодера лежат в квартире радиомастера,
-- в комнате без двери: вход закрыт ковром. Кто где жил, написано в домоуправлении на первом этаже.
-- Запуск: Edit, world_kit + lab_kit + home_kit + этот скрипт. Можно повторять: дом каждый раз собирается из снимка PanelBlockEastBefore.
local P = WORLD.Regions.ResidentialDistrict
local A, H = P.Architecture, P.GameplayHooks
local ID = "residential_district"
local snap = ASSETS:FindFirstChild("PanelBlockEastBefore")
if not snap then
	snap = Instance.new("Folder")
	snap.Name = "PanelBlockEastBefore"
	A.PanelBlock_East:Clone().Parent = snap
	H.Quest_res_choir_pda:Clone().Parent = snap
	H.Shelter_PanelBlock_East:Clone().Parent = snap
	snap.Parent = ASSETS
end
A.PanelBlock_East:Destroy()
local B = snap.PanelBlock_East:Clone()
for _, n in { "WallF_L", "WallF_R", "WallF_Upper", "WallL", "WallR", "WallB", "LobbyCeiling", "InteriorProps" } do B[n]:Destroy() end
B.Parent = A
local G = Instance.new("Model")
G.Name = "Rooms"
G.Parent = B

local F = { 21.5, 34, 44, 54, 64.8 } -- пол этажа; последний — верх перекрытия под чердаком
local X0, X1, XS = 265.7, 286.3, 278 -- фасад и задняя стена изнутри, стена лестницы
local ZL, ZR = -1039.2, -1024.8 -- стены между лестницей и квартирами
local LOCKED = { [2] = true, [6] = true }
local CONC, SLAB, PALE = C(134, 130, 118), C(104, 102, 94), C(158, 154, 138)
local function tall(i: number): number return F[i + 1] - 0.8 - F[i] end
local function flatOf(y: number, z: number): number -- 0: лестница и площадки
	local i = if y < 33 then 1 elseif y < 43 then 2 elseif y < 53 then 3 else 4
	if z > ZL and z < ZR then return 0 end
	return i * 2 - (if z < ZL then 1 else 0)
end
local function box(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, mat: Enum.Material, color: Color3, solid: boolean?): Part
	return part(G, CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V3(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), mat, color, solid)
end

-- 1. Наружные стены с настоящими окнами
do
	local holes = { front = { { 27, 0, 8, 9.4 } }, back = {}, south = {}, north = {} }
	local rng = Random.new(7)
	local panes = {}
	for _, d in B.ZoneFacade:GetChildren() do if d:IsA("BasePart") and d.Material == M.Glass then table.insert(panes, d) end end
	for _, d in B:GetChildren() do if d.Name == "Win" then table.insert(panes, d) end end
	for _, d in panes do
		local p, s = d.Position, d.Size
		local home = flatOf(p.Y, p.Z)
		if LOCKED[home] then
			d.CanCollide = true
		else
			local side = if p.X < 264.6 then "front" elseif p.X > 287.4 then "back" elseif p.Z < -1059 then "south" else "north"
			local along = if side == "front" or side == "back" then p.Z + 1059 else p.X - 265
			table.insert(holes[side], { along, p.Y - s.Y / 2 - F[1], s.X, s.Y })
			-- стекло: целое, с дырой по краю или одни осколки
			local k = rng:NextNumber()
			if k < 0.45 then
				d.Transparency, d.Color, d.Reflectance, d.CanCollide, d.CanQuery = 0.62, C(120, 132, 128), 0.04, true, true
			else
				for i, q in (if k < 0.75 then { { -0.28, 0.1, 0.42, 0.78 }, { 0.36, -0.34, 0.26, 0.3 } } else { { -0.4, -0.4, 0.18, 0.18 }, { 0.42, 0.3, 0.14, 0.38 } }) do
					local w = Instance.new("WedgePart")
					w.Anchored, w.CanCollide, w.CanTouch, w.CanQuery, w.CastShadow = true, false, false, false, false
					w.Size = V3(0.06, s.Y * q[4], s.X * q[3])
					w.CFrame = d.CFrame * CF(s.X * q[1], s.Y * q[2], 0) * yaw(if i == 1 then 90 else -90)
					w.Material, w.Color, w.Transparency = M.Glass, C(120, 132, 128), 0.55
					w.Parent = G
				end
				d:Destroy()
			end
		end
	end
	local h = 67 - F[1]
	wall(G, CF(265, F[1], -1059) * yaw(-90), 54, h, holes.front, CONC, M.Concrete, 1.4)
	wall(G, CF(287, F[1], -1059) * yaw(-90), 54, h, holes.back, CONC, M.Concrete, 1.4)
	wall(G, CF(265, F[1], -1059), 22, h, holes.south, CONC, M.Concrete, 1.4)
	wall(G, CF(265, F[1], -1005), 22, h, holes.north, CONC, M.Concrete, 1.4)
end
task.wait()

-- 2. Перекрытия, стены подъезда, лестница
local HOLE = { 267.8, 277.8, 13.2, 18.9 } -- пролом между квартирами 5 и 7: x0, x1, u0, u1
for i = 2, 5 do
	local y0, y1 = F[i] - 0.8, F[i]
	if i == 4 then
		local z0, z1 = ZL - HOLE[4], ZL - HOLE[3]
		box(X0, X1, y0, y1, z1, ZL, M.Concrete, SLAB) box(X0, X1, y0, y1, -1058.3, z0, M.Concrete, SLAB)
		box(X0, HOLE[1], y0, y1, z0, z1, M.Concrete, SLAB) box(HOLE[2], X1, y0, y1, z0, z1, M.Concrete, SLAB)
	else
		box(X0, X1, y0, y1, -1058.3, ZL, M.Concrete, SLAB)
	end
	box(X0, X1, y0, y1, ZR, -1005.7, M.Concrete, SLAB)
	box(X0, if i == 5 then X1 else XS, y0, y1, ZL, ZR, M.Concrete, SLAB)
	if i < 5 then box(XS, X1, y0, y1, ZL, -1035.3, M.Concrete, SLAB) end
end
local STAIR, OIL = C(126, 124, 114), C(84, 106, 92)
for i = 1, 4 do
	local y, h = F[i], tall(i)
	local door = { 275.6 - X0, 0, 3.8, 7.3 }
	for _, z in { ZL, ZR } do wall(G, CF(X0, y, z), X1 - X0, h, { door }, PALE, M.Plaster, 0.6) end
	wall(G, CF(XS, y, ZL + 0.3) * yaw(-90), 13.8, h, { { 1.8, 0, 3.6, 8 } }, PALE, M.Plaster, 0.5)
	-- масляная панель понизу
	for _, s in { -1, 1 } do
		local z = if s < 0 then ZL + 0.33 else ZR - 0.33
		box(X0, 273.6, y, y + 4, z - 0.03, z + 0.03, M.Plaster, OIL, false)
	end
	box(XS - 0.29, XS - 0.25, y, y + 4, ZL + 4, ZR - 0.3, M.Plaster, OIL, false)
	plate(G, tostring(i), CF(XS - 0.33, y + 5.8, -1030) * yaw(-90), 1.6, 1.6, PALE, C(120, 44, 36))
	HOME.radiator(G, CF(X0 + 0.05, y, -1036) * yaw(90), 6)
	HOME.debris(G, X0 + 1, XS - 1, y, ZL + 1.4, ZR - 1.4, 9, i)
	-- марши
	if i < 4 then
		local mid = y + (F[i + 1] - y) / 2
		local n = if i == 1 then 12 else 10
		HOME.flight(G, V3(284.4, y, -1035.3), V3(284.4, mid, -1028.3), 3.7, n, STAIR)
		if i < 3 then
			box(XS + 0.25, X1, mid - 0.5, mid, -1028.3, ZR - 0.3, M.Concrete, STAIR)
			HOME.flight(G, V3(280.2, mid, -1028.3), V3(280.2, F[i + 1], -1035.3), 3.7, n, STAIR)
			HOME.rail(G, V3(282.3, y, -1035.3), V3(282.3, mid, -1028.3), 3.1, 5)
			HOME.rail(G, V3(282.3, mid, -1028.3), V3(282.3, F[i + 1], -1035.3), 3.1, 5)
		end
	end
end
-- третий этаж: верхний марш рухнул, вход завален
do
	local y = F[3]
	furn(G, "Rubble", CF(284.4, y, -1034.4) * yaw(20), { solid = false })
	furn(G, "Rubble", CF(284.2, y + 2, -1032) * yaw(110), { solid = false, scale = 0.9 })
	part(G, CF(284.2, y + 3.4, -1033.4) * CFrame.Angles(0.5, 0.2, 0.15), V3(3.6, 0.5, 5), M.Concrete, STAIR, true)
	part(G, CF(283.6, y + 5.6, -1034) * CFrame.Angles(1.1, -0.2, 0.1), V3(3.2, 0.5, 4.6), M.Concrete, STAIR, true)
	for k = 0, 4 do rod(G, V3(282.8 + k * 0.7, y + 6.6, -1033.6), V3(282.6 + k * 0.8, y + 8.6 + (k % 2) * 0.6, -1034.6 + k * 0.3), 0.09, M.CorrodedMetal, C(112, 70, 48)) end
	local stop = box(282.3, X1, y, F[4], -1035.4, -1034.6, M.Concrete, STAIR)
	stop.Name, stop.Transparency, stop.CastShadow = "Solid", 1, false
	-- обломанный край на четвёртом и перила вдоль него
	for k = 0, 5 do rod(G, V3(278.9 + k * 0.62, F[4] - 0.4, -1035.3), V3(278.9 + k * 0.62, F[4] - 0.7 - (k % 3) * 0.5, -1033.6 + (k % 2) * 0.5), 0.09, M.CorrodedMetal, C(112, 70, 48)) end
	HOME.rail(G, V3(282.4, F[4], -1035.5), V3(286.2, F[4], -1035.5), 3.1, 4)
	part(G, CF(279.2, F[4] + 1.4, -1035.6) * CFrame.Angles(0.3, 0, -0.5), V3(3.4, 0.16, 0.5), M.WoodPlanks, C(98, 74, 52), false)
	plate(G, "НА ЧЕТВЁРТЫЙ ЧЕРЕЗ КВ. 5", CF(XS - 0.33, y + 4.6, -1031.4) * yaw(-90) * CFrame.Angles(0, 0, 0.06), 6, 1, PALE, C(150, 40, 32)).Transparency = 1
end
task.wait()

-- 3. Квартиры. u — от стены подъезда вглубь, x — от фасада назад; левое крыло зеркально правому
-- прихожая x 273,2–278, u 0–11; кухня перед ней; большая комната u 11–19,1; за стеной x 278 маленькая (u до 6,6) и спальня
local BATHS = {}
local function flat(id: number, paper: Color3, o: any)
	local i, left = math.ceil(id / 2), id % 2 == 1
	local y, h, zc, s = F[i], tall(i), if left then ZL else ZR, if left then -1 else 1
	local t = { y = y, h = h, id = id }
	function t.at(x: number, u: number, face: string?, dy: number?): CFrame -- face: куда смотрит предмет
		local turn = if face == "back" then 90 elseif face == "front" then -90 elseif (face == "in") == left then 0 else 180
		return CF(x, y + (dy or 0), zc + s * u) * yaw(turn)
	end
	local along = yaw(if left then 90 else -90)
	local color2 = paper:Lerp(C(90, 84, 74), 0.35)
	wall(G, CF(273.2, y, zc + s * 0.3) * along, 10.45, h, { { 7.2, 0, 3.6, 7.2 } }, o.kitchen or color2, M.Plaster, 0.4)
	wall(G, CF(XS, y, zc + s * 0.3) * along, 18.8, h, o.secret and { { 8.7, 0, 3.6, 7.2 } } or { { 2.9, 0, 3.6, 7.2 }, { 8.7, 0, 3.6, 7.2 } }, paper, M.Plaster, 0.4)
	wall(G, CF(X0, y, zc + s * 11), XS - X0, h, { { 275.6 - X0, 0, 3.6, 7.2 } }, paper, M.Plaster, 0.4)
	wall(G, CF(XS, y, zc + s * 6.7), X1 - XS, h, if o.secret then { { 6.2, 0, 3.4, 6 } } else {}, color2, M.Plaster, 0.4)
	local function floor(x0, x1, u0, u1, mat, color) box(x0, x1, y, y + 0.05, zc + s * u0, zc + s * u1, mat, color, false).CastShadow = false end
	if not o.pit then floor(X0, XS - 0.2, 11.2, 19.1, M.WoodPlanks, C(108, 80, 54)) end
	floor(XS + 0.2, X1, 6.9, 19.1, M.WoodPlanks, C(112, 84, 58))
	floor(X0, 273, 0.3, 10.8, M.CeramicTiles, C(126, 120, 100))
	floor(273.4, XS - 0.2, 0.3, 10.8, M.Fabric, C(96, 78, 60))
	floor(XS + 0.2, X1, 0.3, 6.5, M.CeramicTiles, C(110, 124, 122))
	-- батареи под окнами
	HOME.radiator(G, t.at(X0 + 0.05, 2.8, "back"), 7) HOME.radiator(G, t.at(X0 + 0.05, 12.9, "back"), 9)
	HOME.radiator(G, t.at(X1 - 0.05, 14.6, "front"), 9)
	if o.shade ~= false then HOME.lampshade(G, 282.4, y + h, zc + s * 12.6, 1.4, o.shade) end
	HOME.peel(G, t.at(XS + 0.2, if left then 7.3 else 18.8, "back"), 11.5, h, CONC, id * 11, 3)
	HOME.peel(G, CF(if left then X0 else XS - 0.2, y, zc + s * 11.2) * yaw(if left then 180 else 0) * CF(if left then -(XS - X0) + 0.2 else -(XS - X0) + 0.2, 0, 0), 8, h, CONC, id * 17, 3)
	HOME.debris(G, X0 + 1, XS - 1, y, zc + s * 11.8, zc + s * 18.6, if o.pit then 0 else 9, id * 3)
	HOME.debris(G, XS + 1, X1 - 1, y, zc + s * 7.6, zc + s * 18.6, 8, id * 5)
	HOME.debris(G, X0 + 1, XS - 0.6, y, zc + s * 1, zc + s * 10.2, 8, id * 7)
	return t
end
local function door(t: any, x: number, u: number, face: string, turn: number?, color: Color3?, num: string?) HOME.door(G, t.at(x, u, face), if num then 3.8 else 3.6, if num then 7.3 else 7.2, turn, color, num) end
local BROWN, WHITE, GREEN = C(98, 70, 48), C(156, 150, 130), C(84, 98, 84)

local function crawlers(id: string, name: string, at: Vector3, count: number, radius: number)
	mark(H, "Zone_MutantSpawn", name, CF(at + V3(0, 1.7, 0)), V3(4, 2, 4), { SpawnId = id, MutantType = "Crawler", Count = count, TerritoryRadius = radius, DangerTier = 4, RespawnSeconds = 900, RegionId = ID })
end

-- запертые квартиры: дверь на месте, внутри никого
for _, id in { 2, 6 } do
	local y = F[math.ceil(id / 2)]
	HOME.door(G, CF(275.6, y, ZR) * yaw(180), 3.8, 7.3, 0, BROWN, tostring(id))
	for _, q in { { 2.6, 0.12 }, { 4.6, -0.09 } } do part(G, CF(275.6, y + q[1], ZR - 0.5) * CFrame.Angles(0, 0, q[2]), V3(5, 0.5, 0.12), M.WoodPlanks, C(104, 82, 58), false) end
end

-- кв. 1: домоуправление
do
	local t = flat(1, C(150, 146, 116), { kitchen = C(132, 140, 118), shade = false })
	door(t, 275.6, 0, "in", 82, GREEN, "1") door(t, 273.2, 7.5, "back", 78, WHITE) door(t, 275.6, 11, "in", nil) door(t, XS, 9, "front", 70, WHITE) door(t, XS, 3.2, "front", nil)
	plate(G, "ДОМОУПРАВЛЕНИЕ № 7", CF(271.4, F[1] + 6.4, ZL + 0.36), 4.4, 0.9, C(104, 40, 34), C(232, 214, 168))
	-- кабинет: стол, картотека, список жильцов
	put(G, "Office", t.at(268.4, 6.2, "front")) put(G, "Chair", t.at(266.9, 6.4, "back"))
	put(G, "Files", t.at(272.2, 1.6, "front")) put(G, "Files", t.at(272.2, 3.7, "front"), { tint = { Metal = C(96, 104, 94) } })
	put(G, "PaperSpill", t.at(269.6, 9.4, "in"))
	local list = plate(G, "ДОМ № 7. СПИСОК ЖИЛЬЦОВ\nкв. 3   Ткаченко О. П., повар\nкв. 4   Мирошник В. А., монтажник\nкв. 5   Савчук Л. Н., учитель\nкв. 6   выехали\nкв. 7   Гурьев Д. С., сварщик\nкв. 8   Рябов И. К., радиомастер", t.at(267.8, 10.72, "in", 5.2), 3.9, 3.2, C(196, 186, 150), C(46, 40, 34))
	list.Material = M.Fabric
	for _, d in list:GetDescendants() do if d:IsA("TextLabel") then d.TextXAlignment = Enum.TextXAlignment.Left end end
	plate(G, "Рябову: ящик из института ПРИНЯЛ, 25.04", t.at(271.9, 10.72, "in", 2.9) * CFrame.Angles(0, 0, 0.08), 2, 0.9, C(210, 202, 170), C(60, 50, 90)).Material = M.Fabric
	-- комната собраний
	for k = 0, 4 do put(G, "Chair", t.at(266.9 + k * 1.6, 14.2 + (k % 2) * 0.6, "out") * yaw(k * 31 - 50)) end
	HOME.table(G, t.at(271.6, 17.8, "in"), 6, 2.2, C(110, 60, 46)) HOME.shelf(G, t.at(275.2, 18.95, "in", 5.4), 4.4, true)
	plate(G, "НАШ ДОМ — ОБРАЗЦОВЫЙ", t.at(271.6, 18.98, "in", 9.7), 8, 1, C(128, 36, 30), C(232, 214, 168))
	-- кладовая и архив
	put(G, "Shelving", t.at(282.2, 0.4, "out")) prop(G, "Barrel", t.at(284.8, 5, "in"), C(110, 84, 64)) furn(G, "Can", t.at(280.4, 5.2, "in"), { solid = false })
	furn(G, "Cabinet", t.at(284.9, 9.6, "front")) furn(G, "Cabinet", t.at(279.5, 14.4, "back")) furn(G, "Desk", t.at(284, 14.6, "front")) furn(G, "Papers", t.at(281, 12, "in"), { solid = false })
end
-- кв. 3: семья повара, брошена за час
do
	local t = flat(3, C(156, 138, 100), { kitchen = C(140, 156, 150), shade = C(150, 74, 52) })
	door(t, 275.6, 0, "in", 100, BROWN, "3") door(t, 273.2, 7.5, "back", 84, WHITE) door(t, 275.6, 11, "in", nil, WHITE) door(t, XS, 9, "front", 78, WHITE) door(t, XS, 3.2, "front", 88, WHITE)
	HOME.fridge(G, t.at(266.9, 9.8, "in"), true) HOME.stove(G, t.at(269.5, 10.7, "in")) HOME.sink(G, t.at(272, 0.4, "out"))
	HOME.table(G, t.at(268.4, 4.2, "in"), 3.2, 2.6, C(150, 140, 110)) HOME.stool(G, t.at(270.8, 4.6, "in")) HOME.stool(G, t.at(268, 6.9, "in") * CFrame.Angles(math.pi / 2, 0.4, 0) * CF(0, -0.8, -0.7))
	HOME.shelf(G, t.at(269.4, 0.35, "out", 5.4), 3, false) furn(G, "Can", t.at(268, 4, "in", 2.7), { solid = false })
	HOME.sofa(G, t.at(270.9, 18.95, "in"), C(124, 84, 50)) HOME.tv(G, t.at(266, 16.8, "back")) HOME.carpet(G, t.at(270.9, 18.95, "in", 6.2), 6.4, 4.4)
	HOME.carpet(G, t.at(271.6, 15.4, "in", 0.08) * CFrame.Angles(-math.pi / 2, 0, 0), 6.4, 4.2, C(76, 58, 78), C(150, 128, 100))
	HOME.curtain(G, t.at(X0 + 0.35, 10.4 + 1.2, "back", 8.2), 1.6, 6.6) HOME.curtain(G, t.at(X0 + 0.35, 15.9, "back", 8.2), 1.4, 6.6)
	HOME.wardrobe(G, t.at(278.25, 15.4, "back"), 100) furn(G, "Bed", t.at(284.4, 14.8, "in"))
	HOME.shelf(G, t.at(281.4, 7, "out", 5.2), 4, true) furn(G, "Guitar", t.at(279, 7.2, "out") * CFrame.Angles(-0.2, 0, 0), { solid = false })
	HOME.bath(G, t.at(283.6, 0.4, "out")) HOME.toilet(G, t.at(281, 6.2, "in"))
	copy(H, "Loot_prip_lobby_01", "Loot_prip_house_01", t.at(284.4, 8.8, "front"), { ContainerId = "prip_house_01", DisplayName = "Чемодан у кровати" })
end
-- кв. 4: пожар, логово ползунов
do
	local SOOT = C(58, 54, 50)
	local t = flat(4, SOOT, { kitchen = C(50, 47, 44), shade = false })
	door(t, 275.6, 0, "in", nil, C(44, 38, 34), "4") door(t, 273.2, 7.5, "back", nil, C(44, 38, 34)) door(t, 275.6, 11, "in", nil, C(44, 38, 34)) door(t, XS, 9, "front", nil, C(44, 38, 34)) door(t, XS, 3.2, "front", nil, C(44, 38, 34))
	local BLACK = { Wood = C(40, 34, 30), WoodPlanks = C(46, 40, 34), Fabric = C(50, 46, 42), Metal = C(66, 60, 54), CorrodedMetal = C(84, 62, 48) }
	furn(G, "Bed", t.at(281.4, 15, "in"), { tint = BLACK }) furn(G, "Desk", t.at(284.6, 10.6, "front"), { tint = BLACK }) furn(G, "Rubble", t.at(270.4, 15.4, "in"), { solid = false }) furn(G, "Rubble", t.at(283.6, 3, "out"), { solid = false, scale = 0.8 })
	HOME.wardrobe(G, t.at(275.3, 18.95, "in"), nil, C(54, 46, 40)) HOME.stove(G, t.at(269, 0.4, "out")) HOME.table(G, t.at(270, 6.6, "in") * CFrame.Angles(0, 0, 0.12), 3.2, 2.4, C(52, 44, 38))
	place(G, "Bones", t.at(280.6, 10.8, "in"), { scale = 0.5 })
	for k = 0, 3 do part(G, t.at(268 + k * 2.4, 17.2 - k * 0.9, "in", 3 + k * 0.3) * CFrame.Angles(0.9 - k * 0.2, k * 0.7, 0.3), V3(0.4, 7, 0.4), M.Wood, C(36, 32, 30), false) end
	crawlers("prip_house_01", "MutantSpawn_HouseSecond", V3(281, t.y, ZR + 12.5), 2, 13)
end
-- кв. 5: учитель, потолок большой комнаты лежит на полу
local NOTE, SHEET = C(52, 46, 70), C(212, 204, 174)
do
	local t = flat(5, C(138, 150, 132), { kitchen = C(150, 146, 118), shade = C(96, 120, 96) })
	door(t, 275.6, 0, "in", 96, BROWN, "5") door(t, 273.2, 7.5, "back", nil, WHITE) door(t, 275.6, 11, "in", nil, WHITE) door(t, XS, 9, "front", 84, WHITE) door(t, XS, 3.2, "front", 88, WHITE)
	-- плита пролома: по ней поднимаются
	local a, b = t.at(HOLE[2], 16.05, "in").Position, V3(HOLE[1], F[4], ZL - 16.05)
	local mid, len = (a + b) / 2, (b - a).Magnitude
	local face = CFrame.lookAt(mid, b)
	part(G, face * CF(0, -0.35, 0.1), V3(4.4, 0.7, len + 0.2), M.Concrete, SLAB, true)
	for k = 0, 5 do rod(G, (face * CF(-1.9 + k * 0.76, -0.3, len / 2 - 0.2)).Position, (face * CF(-2 + k * 0.8, 0.3 + (k % 2) * 0.3, len / 2 + 0.9)).Position, 0.09, M.CorrodedMetal, C(112, 70, 48)) end
	for k = 1, 7 do part(G, face * CF(0.4 - (k % 2) * 0.8, 0.06, len / 2 - k * len / 8) * yaw((k * 37) % 20 - 10), V3(2.6, 0.12, 0.34), M.WoodPlanks, C(102, 78, 54), false) end -- набитые бруски
	furn(G, "Rubble", CF(275.6, t.y, ZL - 17.4) * yaw(40), { solid = false }) furn(G, "Rubble", CF(270.6, t.y, ZL - 16) * yaw(100), { solid = false }) furn(G, "Rubble", CF(268, t.y, ZL - 13) * yaw(10), { solid = false, scale = 0.7 })
	HOME.debris(G, 266.6, 277, t.y, ZL - 18.6, ZL - 11.8, 16, 51)
	for k = 0, 7 do rod(G, V3(268.6 + k * 1.2, F[4] - 0.4, ZL - HOLE[3]), V3(268.6 + k * 1.2, F[4] - 0.9 - (k % 3) * 0.4, ZL - HOLE[3] - 0.9), 0.08, M.CorrodedMetal, C(112, 70, 48)) end
	-- спальня учителя: книги и доска
	furn(G, "Bed", t.at(284.4, 15.2, "in")) put(G, "Bookcase", t.at(279.1, 15.9, "back")) put(G, "Blackboard", t.at(283.2, 7.2, "out", 3.6), { scale = 0.8 })
	put(G, "PaperSpill", t.at(281.6, 12, "in")) prop(G, "Armchair", t.at(285, 10.2, "front"))
	-- кухня и ванная
	HOME.stove(G, t.at(271.9, 0.4, "out")) HOME.sink(G, t.at(269.2, 0.4, "out")) HOME.fridge(G, t.at(272, 10.7, "in")) HOME.table(G, t.at(267.8, 7.8, "in"), 2.8, 3, C(120, 96, 70))
	HOME.bath(G, t.at(283.6, 0.4, "out")) HOME.toilet(G, t.at(281, 6.2, "in"))
	plate(G, "Лестницу завалило. Наверх лезем через большую комнату", t.at(273.45, 3.6, "back", 4.6), 3, 1.1, SHEET, NOTE).Material = M.Fabric
end
-- кв. 7: сварщик; ночлег бродяги у пролома
do
	local t = flat(7, C(140, 128, 112), { kitchen = C(148, 142, 124), shade = false, pit = true })
	door(t, 275.6, 0, "in", 70, BROWN, "7") door(t, 273.2, 7.5, "back", 90, WHITE) door(t, 275.6, 11, "in", nil, WHITE) door(t, XS, 9, "front", 60, WHITE) door(t, XS, 3.2, "front", nil, WHITE)
	furn(G, "Mattress", t.at(268.4, 5.6, "in"), { solid = false }) furn(G, "Lantern", t.at(270.6, 4.6, "in"), { solid = false }) furn(G, "Can", t.at(271.2, 5.6, "in"), { solid = false }) furn(G, "Can", t.at(270.8, 6.4, "in"), { solid = false })
	HOME.stove(G, t.at(271.9, 0.4, "out")) HOME.stool(G, t.at(271.6, 3.4, "in"), C(96, 90, 70))
	local lamp = part(G, t.at(270.6, 4.6, "in", 1.2), V3(0.2, 0.2, 0.2), M.SmoothPlastic, WARM, false)
	lamp.Transparency = 1
	light(lamp, WARM, 1.3, 16)
	HOME.wardrobe(G, t.at(278.25, 14.4, "back"), 120, C(92, 74, 56)) furn(G, "Desk", t.at(284.6, 12.4, "front")) furn(G, "Locker", t.at(284.8, 8.2, "front")) prop(G, "Barrel", t.at(279.8, 18.2, "in"), C(96, 104, 90))
	put(G, "Shelving", t.at(282.4, 0.4, "out"))
	copy(H, "Loot_prip_lobby_01", "Loot_prip_house_02", t.at(283.4, 17.6, "in"), { ContainerId = "prip_house_02", DisplayName = "Ящик сварщика" })
	crawlers("prip_house_02", "MutantSpawn_HouseTop", V3(282, t.y, ZL - 13), 1, 12)
end
-- кв. 8: радиомастер. Маленькая комната без двери: вход из спальни, за ковром
do
	local STEEL = { Metal = C(104, 116, 108) }
	local t = flat(8, C(128, 118, 92), { kitchen = C(136, 146, 138), shade = C(120, 96, 60), secret = true })
	door(t, 275.6, 0, "in", 88, BROWN, "8") door(t, 273.2, 7.5, "back", 80, WHITE) door(t, 275.6, 11, "in", nil, WHITE) door(t, XS, 9, "front", 74, WHITE)
	-- бывший вход: косяк, кирпич, шкаф поперёк
	HOME.door(G, t.at(XS - 0.06, 3.2, "front"), 3.6, 7.2, nil, WHITE)
	part(G, t.at(XS - 0.2, 3.2, "front", 3.5), V3(3.2, 6.9, 0.1), M.Brick, C(132, 92, 74), false)
	put(G, "Bookcase", t.at(277.6, 3.4, "front"), { scale = 0.92 })
	-- мастерская в большой комнате
	furn(G, "Desk", t.at(272, 18, "in")) furn(G, "Desk", t.at(267.4, 15.4, "back")) put(G, "Chair", t.at(271.4, 15.6, "out"))
	den(G, "ArmyRadio", t.at(270.2, 18, "in", 3)) den(G, "Receiver", t.at(273.8, 18, "in", 3)) furn(G, "Radio", t.at(267.2, 14, "back", 3), { solid = false }) place(G, "TapeDeck", t.at(267.2, 16.8, "back", 3))
	HOME.shelf(G, t.at(275.4, 18.95, "in", 6), 4.4, false) HOME.shelf(G, t.at(275.4, 18.95, "in", 7.5), 4.4, true) furn(G, "Relay", t.at(276.6, 17.8, "in"))
	put(G, "Files", t.at(276.9, 15.4, "front"), { tint = STEEL }) put(G, "PaperSpill", t.at(272.6, 13.4, "in"))
	for k = 0, 2 do rod(G, t.at(267 + k * 0.4, 18.8, "in", 3).Position, t.at(266.2 + k * 0.3, 18.9, "in", 9).Position, 0.1, M.Rubber, C(30, 30, 30)) end
	local lines = { { "143,75 МГц", 268.2, 6.2 }, { "НЕ КОД. ЯЗЫК", 270.6, 5.2 }, { "ПОВТОР КАЖДЫЕ 7 МИНУТ", 268.8, 4.4 } }
	for k, q in lines do plate(G, q[1] :: string, t.at(q[2] :: number, 11.25, "out", q[3] :: number) * CFrame.Angles(0, 0, 0.05 * (k - 2)), 2.2, 0.8, SHEET, NOTE).Material = M.Fabric end
	-- кухня
	HOME.table(G, t.at(268, 4, "in"), 3.2, 2.6, C(140, 120, 90)) HOME.stool(G, t.at(270.4, 4, "in")) HOME.stove(G, t.at(271.9, 0.4, "out")) HOME.fridge(G, t.at(266.9, 9.8, "in"))
	local n = plate(G, "Если придут за прибором:\nдвери нет, вход за ковром", t.at(268, 4, "in", 2.76) * CFrame.Angles(-math.pi / 2, 0, 0.3), 1.7, 1.1, SHEET, NOTE)
	n.Material = M.Fabric
	-- спальня: ковёр на стене закрывает проход
	furn(G, "Bed", t.at(284.4, 15.2, "in")) HOME.wardrobe(G, t.at(278.25, 15.8, "back"), 70) HOME.stool(G, t.at(281.6, 17.8, "in")) HOME.shelf(G, t.at(284.6, 18.95, "in", 5.4), 3, true)
	local rug = HOME.carpet(G, t.at(284.2, 7.02, "out", 3.35), 3.9, 6.4, C(112, 32, 32))
	for _, d in rug:GetChildren() do d.CanQuery = true end -- сквозь ковёр ничего не видно и не взять
	-- тайная комната
	local bench = t.at(281.4, 1.6, "out")
	HOME.table(G, bench, 5.4, 2.4, C(94, 72, 50), 2.9)
	den(G, "Receiver", t.at(279.6, 1.4, "out", 2.9)) furn(G, "Lantern", t.at(283.6, 1.2, "out", 2.9), { solid = false }) HOME.shelf(G, t.at(281.4, 0.35, "out", 5.6), 5, false) HOME.stool(G, t.at(281.6, 4.2, "in"))
	furn(G, "Relay", t.at(279, 5.7, "in"), { scale = 0.9 }) prop(G, "Barrel", t.at(285.2, 1.6, "in"), C(88, 96, 84))
	for k = 0, 4 do part(G, t.at(X1 - 0.2, 3.7, "front", 3.1 + k * 0.95) * CFrame.Angles(0, 0, ((k * 5) % 3 - 1) * 0.06), V3(5.6, 0.8, 0.14), M.WoodPlanks, C(104, 82, 58), false) end
	local glow = part(G, t.at(283.6, 1.4, "out", 4.3), V3(0.2, 0.2, 0.2), M.SmoothPlastic, WARM, false)
	glow.Transparency = 1
	light(glow, WARM, 1.6, 13)
	-- сами детали: без огонька, который раньше был виден от подъезда
	H.Quest_res_choir_pda:Destroy()
	local q = snap.Quest_res_choir_pda:Clone()
	q:PivotTo(t.at(281.8, 1.7, "out", 3.18))
	for k, v in { DisplayName = "Детали декодера", InteractionText = "Забрать детали декодера", QuestId = "story_08_decoder", PromptDistance = 6, MarkerAt = V3(261, 22, -1032) } do q:SetAttribute(k, v) end
	for _, d in q:GetDescendants() do
		if d:IsA("Light") then d.Enabled = false elseif d.Name == "Glow" and d:IsA("BasePart") then d.Transparency = 1 end
	end
	q.Parent = H
end

-- 4. Подъезд: ящики, коляска, свет; укрытие на весь дом; радиация площади до дома не достаёт
furn(G, "Mailboxes", CF(272, F[1] + 3.4, ZR - 0.4) * yaw(180), { solid = false })
furn(G, "Rubble", CF(268.2, F[1], ZR - 2.6) * yaw(30), { solid = false, scale = 0.7 })
HOME.door(G, CF(265, F[1], -1032) * yaw(-90), 8, 9.4, nil, C(92, 66, 46))
for _, s in { -1, 1 } do part(G, CF(264.6 - 1.7, F[1] + 4.4, -1032 + s * 3.9) * yaw(-90 + s * 78) * CF(0, 0, 0), V3(3.6, 8.6, 0.24), M.Wood, C(98, 72, 52), true) end
part(G, CF(262, F[1] + 10.2, -1032), V3(5, 0.5, 12), M.Concrete, SLAB)
plate(G, "ДОМ № 7", CF(264.2, F[1] + 11.2, -1032) * yaw(-90), 5, 1.2, C(52, 70, 92), C(226, 222, 206))
HOME.lampshade(G, 271.8, F[1] + tall(1), -1032, 0.6, C(120, 118, 104), { 1, 20 })
local sh = H.Shelter_PanelBlock_East
sh.Size, sh.CFrame = V3(20.4, 43.4, 52.4), CF(276, F[1] + 21.6, -1032)
sh:SetAttribute("DisplayName", "Дом № 7")
local rad = H.RadZone_ResidentialSquare
rad.Size, rad.CFrame = V3(58, 74, 74), CF(218, 30, -1016)
rad:SetAttribute("FalloffRadius", 14)

-- 5. Соседние дома той же серии: лестница в стену убрана, выход на этажи заложен кирпичом
for _, q in { { "PanelBlock_North", -1 }, { "PanelBlock_South", 1 } } do
	local m = A[q[1]]
	for _, d in m.InteriorProps:GetChildren() do if d.Name:find("^Stair_") or d.Name == "OverturnedTable" then d:Destroy() end end
	local w = m.WallB
	local s = q[2] :: number
	local g = fresh(m, "BrickedStair")
	local cf = CF(w.Position.X - s * 14, 21.5, w.Position.Z - s * 0.72) * yaw(if s > 0 then 180 else 0)
	HOME.door(g, cf, 4.6, 8, nil, C(92, 66, 46))
	part(g, cf * CF(0, 3.9, 0.06), V3(4.2, 7.7, 0.3), M.Brick, C(128, 90, 72), false)
	for k = 0, 2 do part(g, cf * CF(-1.4 + k * 1.2, 0.25, 0.9 + (k % 2) * 0.5) * yaw(k * 40), V3(0.9, 0.45, 0.5), M.Brick, C(128, 90, 72), false) end
	plate(g, "ЛЕСТНИЦА ОБРУШЕНА", cf * CF(0, 5.4, 0.28), 3.4, 0.7, C(188, 178, 146), C(140, 40, 32))
end
return ("Дом 7: деталей %d"):format(#B:GetDescendants())
