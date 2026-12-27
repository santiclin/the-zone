-- ART:pripyat
-- Жилой район: проспект, площадь с ДК и гостиницей, универмаг, школа, высотки, парк у колеса.
-- Прежние дома, колесо и метки сюжета стоят на своих местах. Запуск: Edit, текст world_kit.luau впереди. Можно повторять.
local R = WORLD.Regions.ResidentialDistrict
local A, H = fresh(R.Architecture, "Town"), R.GameplayHooks
local rng = Random.new(1970)
local Y = 20
local ASPH, KERB, TILE = C(66, 68, 66), C(104, 102, 94), C(76, 73, 65)
local function g(name: string): Folder return fresh(A, name) end

-- 1. Улицы и тротуары
local S = g("Streets")
local function slab(x0: number, x1: number, z0: number, z1: number, top: number, mat: Enum.Material, color: Color3)
	part(S, CF((x0 + x1) / 2, Y + top - 0.5, (z0 + z1) / 2), V3(x1 - x0, 1, z1 - z0), mat, color)
end
slab(317, 343, -1085, -884, 0.12, M.Asphalt, ASPH) -- проспект Ленина
slab(78, 317, -1098, -1084, 0.1, M.Asphalt, ASPH) -- поперечная улица
slab(285, 392, -1204, -1085, 0.3, M.Pavement, TILE) -- площадь
slab(306, 315.4, -1084, -888, 0.45, M.Pavement, TILE)
slab(344.6, 354, -1085, -888, 0.45, M.Pavement, TILE)
slab(113, 145, -1052, -948, 0.14, M.Asphalt, C(92, 90, 84)) -- школьный двор
for _, x in { 316, 344 } do part(S, CF(x, Y + 0.2, -986), V3(1.2, 1.1, 196), M.Concrete, KERB) end
for _, z in { -1098.6, -1083.4 } do part(S, CF(192, Y + 0.15, z), V3(228, 1, 1.2), M.Concrete, KERB) end
for z = -1075, -895, 15 do -- стёртая осевая
	if rng:NextNumber() < 0.7 then part(S, CF(330, Y + 0.125, z), V3(0.5, 0.02, rng:NextNumber(4, 8)), M.Asphalt, C(140, 140, 130), false) end
end
for i = 1, 70 do -- заплаты и ямы
	local x, z = if i < 45 then rng:NextNumber(319, 341) else rng:NextNumber(90, 310), if i < 45 then rng:NextNumber(-1080, -890) else rng:NextNumber(-1097, -1085)
	part(S, CF(x, Y + 0.13 + i * 0.0004, z) * yaw(rng:NextNumber(0, 90)), V3(rng:NextNumber(1.5, 6), 0.03, rng:NextNumber(1, 5)), if i % 3 == 0 then M.Mud else M.Asphalt, if i % 3 == 0 then C(70, 62, 48) else C(58, 58, 56), false)
end
paint({ V3(80, 0, -1091), V3(62, 0, -1150), V3(56, 0, -1215), V3(18, 0, -1262) }, 15, M.Asphalt)
paint({ V3(330, 0, -886), V3(322, 0, -850), V3(268, 0, -800), V3(236, 0, -730) }, 14, M.Asphalt)
paint({ V3(330, 0, -1204), V3(388, 0, -1222), V3(402, 0, -1262), V3(345, 0, -1312) }, 11, M.Ground)

-- 2. Дома
local B = g("Buildings")
place(B, "Slab9A", CF(377, Y, -1010) * yaw(-90), { far = true })
place(B, "Slogan", CF(377, Y + 85.4, -1010) * yaw(-90) * CF(0, 0, 9), { tint = { Metal = C(150, 60, 48) }, far = true })
place(B, "Slab9B", CF(377, Y, -911) * yaw(-90), { far = true })
place(B, "Tower16", CF(290, Y, -925) * yaw(90), { far = true })
place(B, "Tower16", CF(180, Y, -1172), { far = true })
place(B, "Slab9B", CF(108, Y, -1178))
place(B, "School", CF(100, Y, -1000) * yaw(90))
task.wait()

-- 3. Дворец культуры: фойе, зал со сценой
local WALL, FLOOR = C(150, 142, 118), C(104, 96, 84)
do
	local c = CF(251, Y, -1148) * yaw(90)
	local m = place(B, "Palace", c, { see = true, far = true, tint = { Metal = C(160, 70, 54) } })
	local I = Instance.new("Model")
	I.Name = "Inside"
	I.Parent = m
	part(I, c * CF(0, 1, 0), V3(82, 1, 50), M.Concrete, FLOOR)
	part(I, c * CF(0, 28.8, 0), V3(82, 0.8, 50), M.Plaster, C(120, 114, 98))
	local front = {}
	for i = 0, 11 do
		local x = 3.5 + 7 * i - 1
		table.insert(front, { x, if i == 5 or i == 6 or i == 2 or i == 9 then 0 else 0.4, 6.2, 9 })
		table.insert(front, { x, 10.5, 6.2, 13 })
	end
	wall(I, c * CF(-41, 1.5, 24.6), 82, 27, front, WALL)
	wall(I, c * CF(-41, 1.5, -24.6), 82, 27, { { 71, 0, 6, 7.5 } }, WALL)
	wall(I, c * CF(-40.8, 1.5, 24.6) * yaw(90), 49, 27, {}, WALL)
	wall(I, c * CF(40.8, 1.5, 24.6) * yaw(90), 49, 27, {}, WALL)
	wall(I, c * CF(-41, 1.5, 6), 82, 27, { { 14, 0, 7, 9 }, { 41, 0, 8, 9 }, { 68, 0, 7, 9 } }, C(132, 92, 72)) -- между фойе и залом
	for _, x in { -27, -9, 9, 27 } do part(I, c * CF(x, 15, 15), V3(1.8, 27, 1.8), M.Plaster, C(140, 134, 120)) end
	part(I, c * CF(0, 3.2, -19), V3(50, 3.4, 11), M.WoodPlanks, C(96, 78, 60)) -- сцена
	part(I, c * CF(-22.5, 2, -12.5), V3(5, 1.2, 2.4), M.WoodPlanks, C(96, 78, 60))
	for _, s in { -1, 1 } do part(I, c * CF(s * 25.5, 16, -14), V3(9, 25, 0.8), M.Fabric, C(104, 34, 30)) end
	part(I, c * CF(0, 26.4, -14), V3(60, 5, 0.9), M.Fabric, C(104, 34, 30))
	for row = 0, 4 do
		for i = 0, 13 do
			if rng:NextNumber() < 0.8 then
				local x = -23 + i * 3.4 + (if i > 6 then 2 else 0)
				local s = c * CF(x, 1.5, 2 - row * 3) * yaw(rng:NextNumber(-7, 7))
				part(I, s * CF(0, 1.3, 0), V3(1.9, 0.35, 1.7), M.Fabric, C(110, 44, 38))
				part(I, s * CF(0, 2.4, 0.9) * CFrame.Angles(-0.15, 0, 0), V3(1.9, 2.4, 0.3), M.Fabric, C(110, 44, 38), false)
			end
		end
	end
	furn(I, "Desk", c * CF(-32, 1.5, 11) * yaw(12))
	furn(I, "Rack", c * CF(31, 1.5, 7.6) * yaw(180))
	furn(I, "Rubble", c * CF(20, 1.5, 17) * yaw(30), { solid = false })
	furn(I, "Rubble", c * CF(-16, 1.5, -8) * yaw(110), { scale = 1.2, solid = false })
	copy(H, "Loot_prip_lobby_01", "Loot_prip_palace_01", c * CF(0, 4.9, -21), { ContainerId = "prip_palace_01", DisplayName = "Ящик за кулисами" })
	mark(H, "Zone_BlowoutShelter", "Shelter_Palace", c * CF(0, 13, 0), V3(82, 26, 50), { ShelterId = "shelter_res_palace", RegionId = "residential_district", DisplayName = "ДК «Энергетик»" })
end
task.wait()

-- 4. Гостиница: открыт вестибюль
do
	local c = CF(337, Y, -1232)
	local m = place(B, "Hotel", c, { see = false, far = true, tint = { Metal = C(150, 146, 130) } })
	for _, d in m:GetChildren() do if d.Name == "Glass" then d.Transparency = 0.35 end end
	local I = Instance.new("Model")
	I.Name = "Inside"
	I.Parent = m
	part(I, c * CF(0, 1.2, 0), V3(70, 1, 22), M.Concrete, FLOOR)
	local front, back = {}, {}
	for i = 0, 11 do
		table.insert(front, { 2 + 6 * i, 0, 5, 8.6 })
		table.insert(back, { 2 + 6 * i, 2.3, 4, 5 })
	end
	wall(I, c * CF(-35, 1.7, 10.6), 70, 10.2, front, WALL)
	wall(I, c * CF(-35, 1.7, -10.6), 70, 10.2, back, WALL)
	wall(I, c * CF(-34.8, 1.7, 10.6) * yaw(90), 21, 10.2, {}, WALL)
	wall(I, c * CF(34.8, 1.7, 10.6) * yaw(90), 21, 10.2, {}, WALL)
	wall(I, c * CF(16, 1.7, 10.6) * yaw(90), 21, 10.2, { { 11, 0, 5, 8 } }, WALL)
	part(I, c * CF(-8, 3.4, -4), V3(18, 3.4, 2.4), M.WoodPlanks, C(92, 66, 48))
	part(I, c * CF(-8, 5.2, -4), V3(19, 0.3, 3), M.Slate, C(60, 58, 54))
	furn(I, "Mailboxes", c * CF(-8, 5, -9.9))
	furn(I, "Cabinet", c * CF(-28, 1.7, -8.6))
	furn(I, "Bed", c * CF(24, 1.7, -5) * yaw(90))
	furn(I, "Bed", c * CF(24, 1.7, 3) * yaw(80))
	furn(I, "Rubble", c * CF(-22, 1.7, 3), { solid = false })
	copy(H, "Loot_prip_lobby_01", "Loot_prip_hotel_01", c * CF(31, 1.7, -8), { ContainerId = "prip_hotel_01", DisplayName = "Чемодан постояльца" })
	mark(H, "Zone_BlowoutShelter", "Shelter_Hotel", c * CF(0, 6.5, 0), V3(70, 11, 22), { ShelterId = "shelter_res_hotel", RegionId = "residential_district", DisplayName = "Гостиница «Полісся»" })
end
task.wait()

-- 5. Универмаг: торговый зал со стеллажами
do
	local c = CF(420, Y, -1150) * yaw(-90)
	local m = place(B, "Store", c, { see = true, far = true, tint = { Metal = C(166, 74, 52) } })
	local I = Instance.new("Model")
	I.Name = "Inside"
	I.Parent = m
	part(I, c * CF(0, 0.3, 0), V3(88, 0.8, 38), M.Concrete, C(98, 92, 80))
	part(I, c * CF(0, 12.4, 0), V3(88, 0.8, 38), M.Plaster, C(116, 112, 100))
	part(I, c * CF(0, 24, 0), V3(90, 0.4, 40), M.Concrete, C(90, 88, 82))
	local front = {}
	for i = 0, 9 do table.insert(front, { 3.5 + 9 * i, 0.3, 8, 9.2 }) end
	wall(I, c * CF(-44, 0.7, 18.7), 88, 11.6, front, WALL)
	wall(I, c * CF(-44, 0.7, -18.7), 88, 11.6, { { 75.5, 0, 6, 8.4 } }, WALL)
	wall(I, c * CF(-43.8, 0.7, 18.7) * yaw(90), 37, 11.6, {}, WALL)
	wall(I, c * CF(43.8, 0.7, 18.7) * yaw(90), 37, 11.6, {}, WALL)
	for x = -27, 27, 18 do part(I, c * CF(x, 6.4, 0), V3(1.6, 11.6, 1.6), M.Concrete, C(140, 136, 124)) end
	for i, q in { { -30, -4, 90 }, { -20, -6, 84 }, { -12, 3, 90 }, { 6, -5, 90 }, { 14, 4, 97 }, { 33, -8, 0 }, { 34, 2, 4 } } do
		furn(I, "Rack", c * CF(q[1], 0.7, q[2]) * yaw(q[3]))
		if i % 2 == 0 then furn(I, "Rubble", c * CF(q[1] + 5, 0.7, q[2] + 4) * yaw(i * 50), { scale = 0.7, solid = false }) end
	end
	for _, x in { -22, -4, 14 } do part(I, c * CF(x, 2.4, 13), V3(9, 3.4, 2.4), M.WoodPlanks, C(104, 86, 66)) end
	furn(I, "Desk", c * CF(38, 0.7, -14))
	copy(H, "Loot_prip_lobby_01", "Loot_prip_store_01", c * CF(38, 0.7, -9) * yaw(20), { ContainerId = "prip_store_01", DisplayName = "Ящик со склада универмага" })
	copy(H, "Loot_prip_stash_ferris", "Loot_prip_stash_store", c * CF(-41, 0.7, -15), { ContainerId = "prip_stash_store", DisplayName = "Тайник за стеллажом" })
	mark(H, "Zone_BlowoutShelter", "Shelter_Store", c * CF(0, 6, 0), V3(88, 12, 38), { ShelterId = "shelter_res_store", RegionId = "residential_district", DisplayName = "Универмаг" })
end
task.wait()

-- 6. Парк: автодром, качели, касса; двор между старыми домами
local P = g("Park")
do
	local c = CF(238, Y, -955)
	place(P, "Autodrom", c)
	for i, q in { { -18, -8, 20 }, { -9, 6, 100 }, { -2, -10, 200 }, { 7, 3, 330 }, { 15, -6, 60 }, { 20, 9, 250 }, { -21, 9, 160 } } do
		place(P, "Bumper", c * CF(q[1], 0.7, q[2]) * yaw(q[3]), { tint = { Plastic = ({ C(170, 130, 44), C(140, 52, 42), C(56, 88, 112) })[i % 3 + 1] } })
	end
	place(P, "SwingBoats", CF(168, Y, -1018) * yaw(15), { tint = { Plastic = C(72, 104, 116) } })
	place(P, "Kiosk", CF(222, Y, -982) * yaw(180), { name = "TicketBooth" })
	place(P, "Kiosk", CF(296, Y + 0.3, -1094) * yaw(30))
	part(P, CF(226, Y, -1000), V3(46, 0.5, 26), M.Pavement, TILE)
end

-- 7. Улица: фонари, лавки, будки, остановка, автобусы, машины
local F = g("Street")
for i = 0, 5 do
	local z = -1072 + i * 34
	place(F, "Lamp", CF(314, Y + 0.4, z) * yaw(90))
	place(F, "Lamp", CF(346, Y + 0.4, z + 17) * yaw(-90) * CFrame.Angles(0, 0, if i == 3 then 0.12 else 0))
end
for _, q in { { 290, -1200, 0 }, { 386, -1200, 0 }, { 290, -1108, 180 }, { 386, -1092, 180 }, { 230, -1081, 180 }, { 130, -1081, 180 }, { 146, -1040, 90 } } do place(F, "Lamp", CF(q[1], Y, q[2]) * yaw(q[3])) end
for _, q in { { 309, -1060, 90 }, { 309, -1020, 90 }, { 351, -1040, -90 }, { 351, -930, -90 }, { 312, -1196, 0 }, { 362, -1196, 0 }, { 384, -1160, -90 }, { 384, -1130, -90 }, { 190, -1002, 0 }, { 212, -1040, 60 } } do
	place(F, "Bench", CF(q[1], Y + 0.4, q[2]) * yaw(q[3]))
end
place(F, "Phone", CF(309, Y + 0.45, -1078) * yaw(90))
place(F, "Phone", CF(309, Y + 0.45, -1074) * yaw(90))
place(F, "Stop", CF(303.6, Y, -988) * yaw(90), { tint = { Metal = C(180, 172, 150) } })
place(F, "Bus", CF(322, Y + 0.1, -962) * yaw(4), { tint = { Metal = C(168, 132, 70) } })
place(F, "Bus", CF(366, Y + 0.3, -1112) * yaw(58), { tint = { Metal = C(150, 74, 56) } })
place(F, "Bus", CF(150, Y + 0.1, -1088) * yaw(95), { tint = { Metal = C(168, 132, 70) } })
do
	local x, z = 300, -862
	place(F, "Stele", CF(x, ground(x, z) - 0.6, z), { tint = { Metal = C(150, 60, 48) }, far = true })
end
for i, q in { { 337, -1040, 178 }, { 324, -1012, 5 }, { 338, -915, 170 }, { 348, -1172, 40 }, { 300, -1150, 110 }, { 240, -1094, 88 }, { 106, -1088, 92 }, { 160, -1140, 15 }, { 358, -982, 0 }, { 146, -962, 60 } } do
	prop(F, "Car", CF(q[1], Y + 0.12, q[2]) * yaw(q[3]), ({ C(120, 104, 84), C(92, 108, 112), C(132, 66, 52), C(150, 146, 130) })[i % 4 + 1])
end
prop(F, "APC", CF(352, Y + 0.3, -1190) * yaw(35), C(92, 98, 76))
prop(F, "Truck", CF(120, Y, -1110) * yaw(70), C(98, 104, 82))
copy(H, "Loot_prip_stash_ferris", "Loot_prip_stash_bus", CF(326.8, Y + 0.12, -978), { ContainerId = "prip_stash_bus", DisplayName = "Рюкзак у автобуса" })
copy(H, "Loot_prip_lobby_01", "Loot_prip_school_01", CF(116, Y + 0.2, -986) * yaw(90), { ContainerId = "prip_school_01", DisplayName = "Ящик у школы" })
task.wait()

-- 8. Деревья и кусты пробивают город
local G = g("Greenery")
local RUST = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42), C(96, 104, 58) }
local count = 0
for i = 1, 900 do
	local x, z = rng:NextNumber(66, 452), rng:NextNumber(-1256, -874)
	local road = (x > 314 and x < 346 and z > -1086) or (z > -1100 and z < -1082 and x < 318) or (x > 284 and x < 393 and z < -1084 and z > -1206)
	local r = rng:NextNumber()
	local y = ground(x, z)
	if r < 0.24 and not road and free(x, y, z, 6) then
		local n = ({ "Birch1", "Birch2", "Birch3", "Pine2", "Dead2" })[rng:NextInteger(1, 5)]
		plant(G, n, x, z, rng:NextNumber(0.6, 1), rng, if n:find("Birch") then RUST[rng:NextInteger(1, 4)] elseif n == "Pine2" then C(70, 84, 58) else nil)
		count += 1
	elseif r < 0.45 and not road and free(x, y, z, 2) then
		plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.7, 1.3), rng, RUST[rng:NextInteger(2, 4)])
		count += 1
	elseif r >= 0.45 and (not road or r > 0.8) and free(x, y + 0.6, z, 0.6) then
		plant(G, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.2), rng, C(104, 104, 62), if road then Y + 0.1 else nil)
		count += 1
	end
	if i % 60 == 0 then task.wait() end
end

-- 9. Обитатели, события, объём региона
mark(H, "Zone_NpcSpawn", "NpcSpawn_ResidentialSquare", CF(330, Y + 2, -1150), V3(2, 1, 2), { SpawnId = "res_choir_02", RegionId = "residential_district", Faction = "Choir", NpcArchetype = "military_patrol", Count = 4, RespawnSeconds = 420, PatrolRadius = 45, PatrolRouteId = "", DangerTier = 4 })
mark(H, "Zone_MutantSpawn", "MutantSpawn_ResidentialHowlers", CF(335, Y + 2, -905), V3(2, 1, 2), { SpawnId = "res_howlers_01", RegionId = "residential_district", MutantType = "Howler", Count = 3, RespawnSeconds = 300, TerritoryRadius = 50, DangerTier = 3 })
mark(H, "Zone_MutantSpawn", "MutantSpawn_ResidentialSchool", CF(130, Y + 2, -1000), V3(2, 1, 2), { SpawnId = "res_crawlers_02", RegionId = "residential_district", MutantType = "Crawler", Count = 2, RespawnSeconds = 300, TerritoryRadius = 35, DangerTier = 4 })
mark(H, "Zone_EventPoint", "EventPoint_ep_residential_square", CF(345, Y + 1.5, -1130), V3(6, 2, 6), { EventPointId = "ep_residential_square", RegionId = "residential_district" })
local v = WORLD.WorldMarkers.Region_ResidentialDistrict
v:SetAttribute("DisplayName", "Припять")
v.Size, v.CFrame = V3(570, 180, 400), CF(335, 75, -1062) -- вместе со стадионом (stadium.luau)
return "Припять: растений " .. count .. ", деталей " .. #A:GetDescendants()
