-- ART:works
-- Ремонтный завод «Агропром» к западу от НИИ: сборочный цех, контора, котельная с трубой. Здесь держится группа Крота.
-- Модели: scripts/blender/town.py -- works. Запуск: Edit, world_kit.luau и lab_kit.luau впереди.
-- Повторный запуск начинает со снимка рельефа (ServerStorage.ZoneWorldAssets.WorksBefore).
library(92911294411414, { "WorksHall", "WorksOffice", "BoilerHouse" })
local ID = "agroprom_works"
local T = workspace.Terrain
local R = WORLD.Regions:FindFirstChild("AgropromWorks") or Instance.new("Folder")
R.Name = "AgropromWorks"
R.Parent = WORLD.Regions
local A, H = fresh(R, "Architecture"), fresh(R, "GameplayHooks")
local rng = Random.new(1961)
local X0, X1, Y0, Y1, Z0, Z1 = -712, -508, -4, 72, -436, -264 -- кратно 4
local PAD = 19

-- ============================================================ 1. Площадка
local store = game.ServerStorage.ZoneWorldAssets
local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
local saved = store:FindFirstChild("WorksBefore")
if saved then
	T:PasteRegion(saved, corner, true)
	task.wait(3) -- лучи видят вставленный рельеф не сразу, а sculpt меряет высоту лучом
else
	saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
	saved.Name = "WorksBefore"
	saved.Parent = store
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
-- 1 внутри двора, 0 снаружи; запад круче: там склон холма
local function yard(x: number, z: number): number
	local dx = if x < -608 then (-684 - x) / 0.8 else x + 540
	return smooth(1 - math.max(dx, math.abs(z + 344) - 60, 0) / 20)
end
sculpt(X0, X1, Z0, Z1, function(x, z, was)
	local k = yard(x, z)
	return was + (PAD + math.noise(x / 17, z / 17, 4) * 0.35 * (1 - k) - was) * k, nil
end, function(x, z) return yard(x, z) < 0.55 end)
task.wait()
for _, m in WORLD.Wilds:GetDescendants() do -- трава без столкновений в sculpt не попадает
	if m:IsA("Model") and (m.Name:find("^Tuft") or m.Name:find("^Bush") or m.Name:find("^Weed")) then
		local p = m:GetPivot().Position
		if p.X > X0 and p.X < X1 and p.Z > Z0 and p.Z < Z1 then
			if yard(p.X, p.Z) > 0.55 then
				m:Destroy()
			else
				local cf, size = m:GetBoundingBox()
				m:PivotTo(m:GetPivot() + V3(0, ground(p.X, p.Z) - 0.2 - (cf.Position.Y - size.Y / 2), 0))
			end
		end
	end
end
paint({ V3(-484, 0, -304), V3(-508, 0, -311), V3(-532, 0, -320), V3(-566, 0, -330), V3(-610, 0, -334), V3(-650, 0, -330) }, 11, M.Asphalt)
paint({ V3(-651, 0, -334), V3(-651, 0, -352) }, 13, M.Concrete)
paint({ V3(-578, 0, -332), V3(-578, 0, -352) }, 8, M.Concrete)
paint({ V3(-656, 0, -318), V3(-650, 0, -326) }, 7, M.Ground)
paint({ V3(-619, 0, -400), V3(-616, 0, -418), V3(-604, 0, -432) }, 5, M.Ground)
task.wait()

-- ============================================================ 2. Постройки
local function at(x: number, z: number, deg: number): CFrame return CF(x, ground(x, z), z) * yaw(deg) end
local BRICK, WHITE = C(128, 84, 66), C(176, 170, 146)
local hall = CF(-632, PAD, -378)
place(A, "WorksHall", hall, { far = true, see = true, tint = { Brick = BRICK, Plaster = C(150, 158, 142), Metal = C(104, 106, 100), CorrodedMetal = C(110, 82, 64), Concrete = C(126, 122, 112), Plastic = C(172, 138, 58), DiamondPlate = C(88, 88, 84), Glass = C(96, 116, 112) } })
local office = CF(-577.94, PAD, -369)
place(A, "WorksOffice", office, { far = true, see = true, tint = { Plaster = WHITE, Brick = BRICK, Wood = C(150, 142, 120), CorrodedMetal = C(112, 72, 56), Concrete = C(130, 126, 116), Glass = C(96, 116, 112) } })
local boiler = CF(-668, PAD, -318) * yaw(90)
place(A, "BoilerHouse", boiler, { far = true, see = true, tint = { Brick = C(120, 78, 62), Plaster = C(158, 152, 136), Metal = C(96, 98, 94), CorrodedMetal = C(112, 78, 58), Concrete = C(124, 120, 110), Glass = C(90, 108, 104) } })
place(A, "Chimney", CF(-676, PAD - 0.4, -343) * yaw(-90), { far = true, tint = { Brick = C(134, 86, 66), Concrete = C(150, 146, 134), CorrodedMetal = C(104, 78, 62) } })
place(A, "WaterTower", at(-536, -398, 30), { far = true })
do -- трубопровод на стойках: котельная, цех
	local y = PAD + 11.2
	local a, b, c = V3(-668, y, -329.6), V3(-664, y, -334), V3(-664, y, -359)
	for _, d in { 0, 1.7 } do
		for _, q in { { a, b }, { b, c } } do rod(A, q[1] + V3(d, 0, 0), q[2] + V3(d, 0, 0), 1.1, M.Metal, C(150, 146, 134), true) end
	end
	for _, z in { -336, -346, -355 } do
		for _, d in { -0.6, 2.4 } do part(A, CF(-664 + d, PAD + 5.2, z), V3(0.5, 11, 0.5), M.CorrodedMetal, C(104, 80, 64), true) end
		part(A, CF(-663.1, PAD + 10.5, z), V3(3.6, 0.4, 0.5), M.CorrodedMetal, C(104, 80, 64), false)
	end
end
-- забор: ворота на востоке, дыра на севере (через неё ходит Крот и придут дезертиры)
for i = 0, 16 do
	local x = -683 + i * 9.8
	place(A, "Fence", CF(x, ground(x, -281) - 0.4, -281 + i % 2 * 0.12) * yaw(if i % 5 == 2 then 3 else 0), {})
	if i ~= 6 and i ~= 7 and i ~= 13 then
		place(A, "Fence", CF(x, ground(x, -414) - 0.4, -414 + i % 2 * 0.12) * CFrame.Angles(if i == 8 then 0.16 else 0, if i % 4 == 1 then 0.05 else 0, 0), {})
	end
end
for i = 0, 12 do
	local z = -285.5 - i * 9.8
	if i ~= 3 then place(A, "Fence", CF(-524 + i % 2 * 0.12, ground(-524, z) - 0.4, z) * yaw(90 + (if i == 7 then 4 else 0)), {}) end
end
for _, z in { -309.4, -320.4 } do
	local y = ground(-524, z)
	part(A, CF(-524, y + 5, z), V3(2.2, 11.4, 2.2), M.Concrete, C(132, 128, 116), true)
	part(A, CF(-524, y + 11, z), V3(3, 0.7, 3), M.Concrete, C(108, 106, 98), true)
end
do
	local leaf = CF(-525.6, PAD + 4.6, -307) * yaw(74)
	part(A, leaf, V3(8.6, 8.4, 0.24), M.CorrodedMetal, C(96, 104, 92), true)
	for i = -1, 1 do part(A, leaf * CF(0, i * 3.6, 0.2), V3(8.6, 0.4, 0.3), M.CorrodedMetal, C(110, 84, 66), false) end
	plate(A, "РЕМОНТНО-МЕХАНИЧЕСКИЙ", CF(-522.6, PAD + 9, -326.4) * yaw(90), 8.6, 1.1, C(120, 38, 30), C(220, 200, 150))
	plate(A, "ЗАВОД «АГРОПРОМ»", CF(-522.6, PAD + 7.8, -326.4) * yaw(90), 8.6, 1.1, C(120, 38, 30), C(220, 200, 150))
end
task.wait()

-- ============================================================ 3. Цех внутри: пол на 0.8, вперёд +Z
local F = 0.82
local function inside(x: number, z: number, deg: number, y: number?): CFrame return hall * CF(x, F + (y or 0), z) * yaw(deg) end
local STEEL = { Metal = C(92, 108, 98), CorrodedMetal = C(112, 92, 78), Plastic = C(150, 40, 32) }
place(A, "Harvester", inside(7, -0.5, 96), { tint = { Metal = C(150, 62, 44), CorrodedMetal = C(112, 78, 60), Slate = C(30, 30, 28), Rubber = C(40, 40, 38), Glass = C(70, 86, 86), Wood = C(120, 96, 66) } })
place(A, "Tractor", inside(23.4, -5, 164), {})
for i, x in { 3.6, 15.2 } do place(A, "Lathe", inside(x, 14.4, 180), { tint = STEEL }) end
place(A, "Lathe", inside(24, 14.4, 176), { tint = STEEL })
furn(A, "Desk", inside(-30, 1, 90))
furn(A, "Locker", inside(-30.6, 7.6, 90)); furn(A, "Locker", inside(-30.6, 10.4, 90))
put(A, "Shelving", inside(17, -18, 0)); put(A, "Shelving", inside(24, -18, 0)); put(A, "Generator", inside(1, -16.4, 0)); put(A, "Fusebox", inside(9.4, -18.9, 0, 2))
furn(A, "Wheelset", inside(-9, 12.4, 80)); furn(A, "Spool", inside(29, 9, 20)); furn(A, "Pallets", inside(-28, -4, 8))
prop(A, "WoodCrate", inside(-28, -4, 14, 0.7)); prop(A, "WoodCrateIron", inside(-24.4, -1.4, 40)); prop(A, "Barrel", inside(-15, 13.6, 0), C(120, 64, 48)); prop(A, "Barrel", inside(-12.6, 14.2, 0), C(86, 96, 84))
place(A, "TyrePile", inside(29, 2, 0), { scale = 0.7 })
for _, q in { { -10, 6, 30 }, { 14, 9.4, -20 }, { 29, -10, 60 } } do put(A, "PaperSpill", inside(q[1], q[2], q[3])) end
furn(A, "Rubble", inside(-6, -15, 40), { scale = 0.7, solid = false })
-- антресоль
local function deck(x: number, z: number, deg: number): CFrame return hall * CF(x, 10.02, z) * yaw(deg) end
furn(A, "Sandbags", deck(6.4, -11.9, 0)); prop(A, "ArmyCrate", deck(24, -17.4, 8), C(92, 98, 76)); prop(A, "WoodCrate", deck(-23, -17.6, 20)); furn(A, "Mattress", deck(14, -17, 90), { solid = false }); furn(A, "Lantern", deck(9.4, -17.4, 0), { solid = false })
furn(A, "Locker", deck(-14, -18.2, 0)); furn(A, "Pallets", deck(27, -14.4, 90))
for _, q in { { -20, 4 }, { 4, 4 }, { 24, 4 }, { -8, -8 }, { 18, -9 } } do
	cage(A, hall.X + q[1], PAD + 18.6, hall.Z + q[2], 0, WARM, if q[1] == 4 then 0 else 1.1, 30)
end
plate(A, "НЕ СТОЙ ПОД ГРУЗОМ", inside(-31, -8, 90, 8.6), 6, 1.2, C(172, 138, 58), C(36, 34, 30))
plate(A, "ТОКАРЬ, ПРОВЕРЬ ОЧКИ!", inside(20, 18.9, 180, 15.6), 7, 1.1, C(172, 138, 58), C(36, 34, 30))

-- ============================================================ 4. Контора: пол 0.8, второй этаж 11.8
local function room1(x: number, z: number, deg: number, y: number?): CFrame return office * CF(x, F + (y or 0), z) * yaw(deg) end
local function room2(x: number, z: number, deg: number, y: number?): CFrame return office * CF(x, 11.82 + (y or 0), z) * yaw(deg) end
-- диспетчерская Крота
furn(A, "Desk", room1(14.6, -2, 180)); furn(A, "Papers", room1(13.4, -2, 160, 3), { solid = false }); den(A, "Lamp", room1(16.6, -2, 200, 3), { solid = false })
furn(A, "Radio", room1(8.6, -3, 90)); furn(A, "Bed", room1(11.6, -8.6, 90)); furn(A, "Lantern", room1(16.4, -9.6, 0), { solid = false })
furn(A, "Locker", room1(20.2, 0.4, -90)); prop(A, "ArmyCrate", room1(19, 8.8, 0), C(92, 98, 76)); prop(A, "WoodCrate", room1(15, 9.2, 12))
part(A, room1(7.62, 0.6, 90, 5.6), V3(6, 4, 0.12), M.Fabric, C(140, 132, 98), false) -- карта на стене
plate(A, "ДИСПЕТЧЕРСКАЯ", room1(6.7, 2.4, -90, 6.6), 3.6, 0.7)
-- раздевалка с проходом в цех
for i = 0, 3 do furn(A, "Locker", room1(-8.8, 1.6 - i * 2.6, -90)) end
furn(A, "Mattress", room1(-18.6, 5, 0), { solid = false }); furn(A, "Mattress", room1(-13.6, 7.6, 84), { solid = false }); den(A, "Bench", room1(-12.6, -2, 90))
furn(A, "Sandbags", room1(-13, 9, 180), { scale = 0.8 })
-- второй этаж: директор слева, радиостанция справа
put(A, "Office", room2(-15.4, -3.6, 0)); put(A, "Chair", room2(-15.4, -6.6, 10)); put(A, "Safe", room2(-20, -8.8, 45), { scale = 0.85 }); put(A, "Bookcase", room2(-9.4, -9.4, 0)); put(A, "Files", room2(-12.4, -9.4, 0)); put(A, "PaperSpill", room2(-12, 2, 40)); furn(A, "Rubble", room2(-18, 8, 0), { scale = 0.5, solid = false })
plate(A, "ДИРЕКТОР", room2(-6.7, 2.4, 90, 6.6), 3, 0.7)
furn(A, "Desk", room2(17.1, 7.8, 0)); den(A, "ArmyRadio", room2(16.4, 7.8, 0, 3), { solid = false }); put(A, "Chair", room2(18.6, 4.6, 190)); furn(A, "Locker", room2(20, -6, -90)); put(A, "Shelving", room2(12, -9.4, 0), { scale = 0.9 }); put(A, "Fusebox", room2(20.7, 1.6, -90, 2))
plate(A, "РАДИОУЗЕЛ", room2(6.7, 2.4, -90, 6.6), 3.2, 0.7)
rod(A, room2(19.6, 8, 0, 3.4).Position, room2(19.6, 8, 0, 10.2).Position, 0.14, M.Metal, C(120, 116, 106))
for _, q in { { 14, 2, 0.7, 10.2 }, { -14, 2, 0.5, 10.2 }, { 14, -2, 1.1, 21.4 }, { -14, 0, 0.6, 21.4 } } do
	local b = part(A, office * CF(q[1], q[4], q[2]), V3(1.4, 0.16, 1.4), M.Neon, C(236, 222, 190), false)
	b.Name, b.CastShadow = "Bulb", false
	light(b, WARM, q[3] * 1.4, 22, 0.5)
end

-- ============================================================ 5. Котельная и двор
local function br(x: number, z: number, deg: number, y: number?): CFrame return boiler * CF(x, 0.62 + (y or 0), z) * yaw(deg) end
furn(A, "Desk", br(-8.6, 1, 90), { scale = 0.8 }); den(A, "Bench", br(9.6, 4, -90)); furn(A, "Lantern", br(-8.6, 3.4, 0), { solid = false }); prop(A, "Barrel", br(9.4, -5.6, 0), C(96, 74, 58))
bulb(A, boiler.X, PAD + 13, boiler.Z, 1.2, ORANGE, 0.9, 22)
prop(A, "Truck", at(-606, -344, 82), C(96, 102, 84)); prop(A, "Car", at(-556, -346, 14)); prop(A, "Transformer", at(-545, -390, -90)); furn(A, "Dish", at(-534, -372, 40), { scale = 0.6 })
place(A, "Bus", at(-590, -296, 78), { tint = { Metal = C(150, 128, 74) } })
place(A, "Tractor", at(-640, -298, 34), {}); place(A, "ScrapHeapB", at(-560, -296, 40), { scale = 0.5 }); place(A, "TyrePile", at(-622, -292, 0), {})
place(A, "ConcreteRings", at(-540, -344, 20), { scale = 0.8 })
furn(A, "Sandbags", at(-642, -340, 166)); furn(A, "Sandbags", at(-660.6, -343, 200)); furn(A, "Sandbags", at(-570, -346, 190)); furn(A, "Sandbags", at(-624, -404, 8))
furn(A, "Pallets", at(-590, -352, 6)); furn(A, "Spool", at(-546, -330, 0)); prop(A, "ArmyCrate", at(-637, -352, 30), C(92, 98, 76)); prop(A, "WoodCrate", at(-594, -354, 22))
for i, q in { { -604, -400 }, { -566, -396 }, { -650, -408 }, { -600, -288 } } do furn(A, "Rubble", at(q[1], q[2], i * 71), { scale = 0.8 }) end
for _, q in { { -562, -340, -90 }, { -632, -324, 0 } } do place(A, "Lamp", CF(q[1], PAD - 0.3, q[2]) * yaw(q[3]), {}) end
copy(H, "Campfire_SwampOutpost", "Campfire_Works", at(-629, -340, 0), { CampfireId = "cf_works", RegionId = ID, WarmthRadius = 16 })
for _, q in { { -629, -334, 4 }, { -635, -340, 88 }, { -623, -341, 80 } } do furn(A, "Log", at(q[1], q[2], q[3]), { scale = 1 }) end
do -- указатель у дороги к НИИ
	local g = at(-500, -322, 60)
	for s = -1, 1, 2 do part(A, g * CF(s * 2.6, 2.6, 0), V3(0.35, 7, 0.35), M.Wood, C(110, 96, 78)) end
	local b = plate(A, "← ЗАВОД. СВОИ", g * CF(0, 5.3, 0.28) * CFrame.Angles(0, 0, 0.03), 6.6, 1.2, C(148, 142, 118), C(44, 42, 36)); b.Material = M.WoodPlanks
end
task.wait()

-- ============================================================ 6. Люди и метки
local function person(parent: Instance, look: string, name: string, cf: CFrame, attrs: { [string]: any }): Model
	local m = (ASSETS.NPCModels:FindFirstChild(look) :: any):Clone()
	m.Name = name
	local root, hum = m.HumanoidRootPart, m:FindFirstChildOfClass("Humanoid")
	m.PrimaryPart = root
	m:PivotTo(cf * CF(0, hum.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(m:GetPivot()))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.Massless = d == root, d == root, d ~= root end
	end
	root.Transparency = 1
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m:SetAttribute("FloorY", cf.Position.Y)
	m:SetAttribute("Gait", "Calm")
	for k, v in attrs do m:SetAttribute(k, v) end
	m.Parent = parent
	m:AddTag("Zone_Actor")
	return m
end
local HOST = "QuestGiver_giver_mole"
person(H, "Drifter_Leather", HOST, room1(14.6, 1.4, 0), { GiverId = "giver_mole", DisplayName = "Крот", Faction = "Drifters", RegionId = ID }):AddTag("Zone_QuestGiver")
for i, q in { { 14.6, 1.4, 0, "Write", 26 }, { 14, 6.6, 180, "Think", 14 }, { 11, -5.6, 40, "Radio", 16 }, { 11, 1.4, 90, "", 1 } } do
	mark(H, "Zone_ActorPost", HOST .. "_" .. i, room1(q[1] :: number, q[2] :: number, q[3] :: number, 0.1), V3(1, 0.2, 1), { Actor = HOST, Order = i, Act = q[4], Stay = q[5] })
end
local function find(name: string, from: string, cf: CFrame, attrs: { [string]: any })
	attrs.RegionId = ID
	local q = copy(H, from, name, cf, attrs)
	if from == "Quest_swamp_eco_beacon" then -- нужна только подсказка: предмет уже стоит в комнате
		for _, d in q:GetDescendants() do
			if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
		end
	end
end
find("Quest_works_radio", "Quest_swamp_eco_beacon", room2(16.4, 6.6, 0, 3.8), { ObjectiveId = "call_works_radio", QuestId = "side_works_aid", DisplayName = "Радиостанция завода", InteractionText = "Вызвать подмогу" })
find("Quest_works_boiler", "Quest_swamp_eco_beacon", br(1.6, 5.2, 0, 2.4), { ObjectiveId = "light_works_boiler", QuestId = "side_works_boiler", DisplayName = "Топка котла", InteractionText = "Растопить котёл" })
find("Quest_works_ledger", "Quest_depot_logbook", room2(-15.4, -3.6, 170, 3.1), { ObjectiveId = "find_works_ledger", QuestId = "side_works_boiler", DisplayName = "Журнал директора завода", InteractionText = "Забрать журнал" })
copy(H, "Loot_swamp_hut_01", "Loot_works_deck", deck(29, -17.4, -90), { ContainerId = "works_deck_01", RegionId = ID, Tier = 2, LootTable = "factory_industrial", DisplayName = "Ящик на антресоли" })
copy(H, "Loot_swamp_hut_01", "Loot_works_director", room2(-20, 1, 90), { ContainerId = "works_director_01", RegionId = ID, Tier = 3, DisplayName = "Шкаф директора" })
copy(H, "Loot_swamp_hut_01", "Loot_works_boiler", br(-9, -5.6, 90), { ContainerId = "works_boiler_01", RegionId = ID, Tier = 2, LootTable = "factory_industrial", DisplayName = "Ящик истопника" })
copy(H, "Anomaly_swamp_vortex_01", "Anomaly_works_vortex_01", at(-552, -404, 0) + V3(0, 1, 0), { AnomalyId = "works_vortex_01", RegionId = ID })
copy(H, "ArtifactSpawn_swamp_vortex_01", "ArtifactSpawn_works_vortex_01", at(-549, -401, 0) + V3(0, 1.5, 0), { SpawnId = "art_works_vortex_01", RegionId = ID })
mark(H, "Zone_BlowoutShelter", "Shelter_WorksHall", hall * CF(0, 10, 0), V3(62, 19, 38), { ShelterId = "shelter_works_hall", RegionId = ID, DisplayName = "Сборочный цех" })
mark(H, "Zone_BlowoutShelter", "Shelter_WorksOffice", office * CF(0, 12, 0), V3(42, 22, 20), { ShelterId = "shelter_works_office", RegionId = ID, DisplayName = "Контора завода" })
mark(H, "Zone_BlowoutShelter", "Shelter_WorksBoiler", boiler * CF(0, 7, 0), V3(20, 12, 14), { ShelterId = "shelter_works_boiler", RegionId = ID, DisplayName = "Котельная" })
mark(H, "Zone_PlayerSpawn", "PlayerSpawn_Works", at(-616, -334, 0) + V3(0, 0.4, 0), V3(3, 0.4, 3), { SpawnId = "works_01", RegionId = ID, FacingYaw = 0, IsDefault = false })
local function spawnAt(name: string, p: Vector3, attrs: { [string]: any })
	attrs.RegionId, attrs.RespawnSeconds, attrs.PatrolRouteId = ID, 900, ""
	mark(H, "Zone_NpcSpawn", name, CF(p + V3(0, 2, 0)), V3(2, 1, 2), attrs)
end
local function on(x: number, z: number): Vector3 return at(x, z, 0).Position end
spawnAt("NpcSpawn_WorksYard", on(-646, -344), { SpawnId = "works_yard_01", Faction = "Drifters", NpcArchetype = "veteran_drifter", Count = 2, PatrolRadius = 12, DangerTier = 1 })
spawnAt("NpcSpawn_WorksOffice", room1(-14, 2, 0).Position, { SpawnId = "works_office_01", Faction = "Drifters", NpcArchetype = "veteran_drifter", Count = 1, PatrolRadius = 6, DangerTier = 1 })
spawnAt("NpcSpawn_WorksRaidNorth", on(-616, -428), { SpawnId = "works_raid_01", Faction = "Scavengers", NpcArchetype = "deserter", Count = 4, PatrolRadius = 14, DangerTier = 2, WakeAfter = "call_works_radio", Assault = true })
spawnAt("NpcSpawn_WorksRaidEast", on(-528, -424), { SpawnId = "works_raid_02", Faction = "Scavengers", NpcArchetype = "deserter", Count = 3, PatrolRadius = 14, DangerTier = 2, WakeAfter = "call_works_radio", Assault = true })
-- Две пары с разных сторон: вчетвером разом они рвут игрока за три секунды.
mark(H, "Zone_MutantSpawn", "MutantSpawn_WorksCrawlers", CF(on(-690, -300) + V3(0, 2, 0)), V3(2, 1, 2), { SpawnId = "works_crawlers_01", RegionId = ID, MutantType = "Crawler", Count = 2, TerritoryRadius = 16, RespawnSeconds = 900, DangerTier = 2, WakeAfter = "light_works_boiler", Assault = true })
mark(H, "Zone_MutantSpawn", "MutantSpawn_WorksCrawlersFar", CF(on(-692, -366) + V3(0, 2, 0)), V3(2, 1, 2), { SpawnId = "works_crawlers_02", RegionId = ID, MutantType = "Crawler", Count = 2, TerritoryRadius = 16, RespawnSeconds = 900, DangerTier = 2, WakeAfter = "light_works_boiler", Assault = true })
-- Электра НИИ стояла там, где теперь дорога к заводу: ей место на обочине.
do
	local arc = WORLD.Regions.ResearchInstitute.GameplayHooks:FindFirstChild("Anomaly_inst_arc_01")
	if arc then arc:PivotTo(CF(on(-510, -344))) end
end
mark(H, "Zone_EventPoint", "EventPoint_ep_works", CF(on(-566, -316) + V3(0, 1, 0)), V3(2, 1, 2), { EventPointId = "ep_works", RegionId = ID })
mark(WORLD.WorldMarkers, "Zone_RegionVolume", "Region_AgropromWorks", CF(-621, 60, -346), V3(158, 120, 156), { RegionId = ID, DisplayName = "Завод «Агропром»", DangerTier = 2, AmbientProfile = "industrial", FogDensityBias = 0.12 })
task.wait()

-- ============================================================ 7. Бурьян, берёзы вдоль забора
local count = 0
do
	local G = fresh(A, "Greenery")
	local DRY = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42) }
	for i = 1, 1400 do
		local x, z = rng:NextNumber(X0 + 10, X1 - 4), rng:NextNumber(Z0 + 4, Z1 - 4)
		local y, mat = ground(x, z)
		local r, k = rng:NextNumber(), yard(x, z)
		if mat == M.Asphalt or mat == M.Concrete or mat == M.Ground or y > 52 or (k > 0.9 and r > 0.62) then continue end
		if r < 0.035 and free(x, y, z, 4) and not (math.abs(z + 332) < 14) then
			local n = ({ "Birch1", "Birch2", "Birch3", "Pine1", "Dead1", "Dead3" })[rng:NextInteger(1, 6)]
			plant(G, n, x, z, rng:NextNumber(0.55, 0.95), rng, if n:find("Birch") then DRY[rng:NextInteger(1, 3)] else nil)
			count += 1
		elseif r < 0.13 and free(x, y, z, 2) then
			plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.1), rng, DRY[rng:NextInteger(1, 3)])
			count += 1
		elseif r < 0.7 and free(x, y + 0.6, z, 0.8) then
			plant(G, (if r < 0.4 then "Weed" else "Tuft") .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.4), rng, C(126, 112, 64))
			count += 1
		end
		if i % 60 == 0 then task.wait() end
	end
end
return ("Завод: растений %d, деталей %d"):format(count, #A:GetDescendants())
