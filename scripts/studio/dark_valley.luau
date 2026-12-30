-- ART:dark_valley
-- «Тёмная долина»: ферма бывшего колхоза за заводом, где осела банда. Коровник, силосная башня, контора, загон.
-- Модели: scripts/blender/town.py -- farm. Запуск: Edit, world_kit.luau впереди. Можно повторять.
library(121902257003624, { "Cowshed", "FarmOffice" })
local ID = "dark_valley"
local R = WORLD.Regions:FindFirstChild("DarkValley") or Instance.new("Folder")
R.Name = "DarkValley"
R.Parent = WORLD.Regions
local A, H = fresh(R, "Architecture"), fresh(R, "GameplayHooks")
local rng = Random.new(1931)
local Y = 15
local X0, X1, Z0, Z1, EDGE = 584, 696, -744, -528, 26
local ROAD = { V3(494, 0, -628), V3(536, 0, -632), V3(572, 0, -634), V3(604, 0, -634), V3(640, 0, -640), V3(668, 0, -642) }

-- 1. Земля: дно низкое и ровное, с запада гряда с проездом
local function bowl(x: number, z: number): number
	local d = math.max(X0 - x, x - X1, Z0 - z, z - Z1, 0)
	local t = 1 - math.clamp(d / EDGE, 0, 1)
	return t * t * (3 - 2 * t)
end
local function ridge(x: number, z: number): number
	local across = 1 - math.clamp(math.abs(x - 552 + math.noise(z / 30, 2) * 12) / 22, 0, 1)
	local gap = math.clamp((math.abs(z + 633) - 9) / 26, 0, 1)
	local ends = math.clamp((112 - math.abs(z + 636)) / 34, 0, 1)
	return 12 * across * across * (3 - 2 * across) * gap * ends
end
sculpt(526, 724, -776, -496, function(x, z, was)
	local w, r = bowl(x, z), ridge(x, z)
	local h = was + (Y + math.noise(x / 28, z / 28, 5) * 0.8 - was) * w
	if r > 0.3 then h = math.max(h, 18.5 + r) end
	return h, nil
end, function(x, z) return bowl(x, z) < 0.9 and not (math.abs(z + 633) < 9 and x < 600) end)
paint(ROAD, 11, M.Ground)
paint({ V3(610, 0, -650), V3(660, 0, -650) }, 26, M.Mud)
paint({ V3(622, 0, -612), V3(616, 0, -604) }, 9, M.Ground)
paint({ V3(640, 0, -566), V3(672, 0, -566) }, 34, M.LeafyGrass)
task.wait()

-- 2. Постройки. Фасад смотрит в +Z.
local function at(x: number, z: number, deg: number): CFrame return CF(x, ground(x, z), z) * yaw(deg) end
local shed = at(650, -692, 0)
local office = at(612, -588, 180)
local silo = at(686, -652, -90)
local BRICK, TIN = C(126, 84, 68), C(110, 104, 94)
place(A, "Cowshed", shed, { far = true, see = true, tint = { Brick = BRICK, Plaster = C(150, 146, 130), Metal = TIN, Wood = C(90, 78, 64), WoodPlanks = C(98, 84, 68), Ground = C(120, 102, 62), CorrodedMetal = C(112, 78, 58), Concrete = C(126, 122, 112), Slate = C(36, 34, 32) } })
place(A, "FarmOffice", office, { far = true, see = true, tint = { Brick = C(142, 120, 96), Plaster = C(120, 136, 122), Wood = C(126, 132, 124), WoodPlanks = C(98, 80, 60), Metal = C(112, 60, 48), Slate = C(48, 47, 45), Concrete = C(132, 128, 118) } })
place(A, "Silo", silo, { far = true, tint = { Brick = C(134, 92, 74), Metal = TIN, CorrodedMetal = C(112, 74, 54), Concrete = C(126, 122, 112) } })
place(A, "Tractor", at(634, -664, 38), { tint = { Metal = C(66, 92, 112), CorrodedMetal = C(120, 80, 58), Slate = C(36, 34, 33), Rubber = C(44, 43, 42) } })
place(A, "KolhozSign", at(520, -617, -72), { far = true, tint = { Concrete = C(140, 136, 124), Metal = C(150, 62, 48) } })
local HAY = { Ground = C(150, 126, 74) }
for _, q in { { 662, -616, 10 }, { 668.4, -617, -4 }, { 676, -613, 70 }, { 640, -600, 130 }, { 694, -690, 20 } } do place(A, "HayBale", at(q[1], q[2], q[3]), { tint = HAY }) end
place(A, "HayBale", at(665, -616.4, 4) + V3(0, 4.3, 0), { tint = HAY })
for i, q in { { -26, 9 }, { 26, -9 }, { 30, 9.4 } } do place(A, "HayBale", shed * CF(q[1], 0.25, q[2]) * yaw(i * 80), { tint = HAY, scale = 0.8 }) end
-- загон: одна секция упала
do
	local x0, x1, z0, z1 = 634, 682, -588, -540
	for i = 0, 3 do
		local c = 6 + i * 12
		for s, q in { { x0 + c, z0, 0 }, { x0 + c, z1, 0 }, { x0, z0 + c, 90 }, { x1, z0 + c, 90 } } do
			if not (s == 1 and i == 1) then place(A, "Paddock", at(q[1], q[2], q[3]) * CFrame.Angles(if i == 2 and s == 3 then 1.2 else rng:NextNumber(-0.06, 0.06), 0, 0), { tint = { CorrodedMetal = C(116, 84, 64) } }) end
		end
	end
end
-- двор банды
copy(H, "Campfire_CrossroadsHub", "Campfire_DarkValley", at(626, -636, 0), { CampfireId = "cf_dark_valley", RegionId = ID, WarmthRadius = 16 })
for i, q in { { 626, -629.6, 4 }, { 619.6, -636, 88 }, { 632, -640, 50 } } do furn(A, "Log", at(q[1], q[2], q[3]), { scale = 1 }) end
furn(A, "Sandbags", at(598, -642, 88))
furn(A, "Sandbags", at(598, -624, 96))
furn(A, "Pallets", at(646, -660, 20))
furn(A, "Spool", at(606, -652, 0))
prop(A, "Barrel", at(642, -648, 0), C(112, 84, 58))
prop(A, "Barrel", at(644.4, -649.6, 0), C(96, 88, 72))
prop(A, "Truck", at(664, -634, 82), C(98, 96, 80))
for i, q in { { 604, -614, 0.06 }, { 640, -612, -0.08 }, { 566, -622, 0.1 } } do
	local g = at(q[1], q[2], 90) * CF(0, -1, 0) * CFrame.Angles(q[3], 0, q[3] / 2)
	part(A, g * CF(0, 10.5, 0), V3(0.95, 21, 0.95), M.Wood, C(74, 62, 50)).Name = "Pole" .. i
	furn(A, "PoleTop", g * CF(0, 19.4, 0), { solid = false })
end
-- контора: пол на 1.24. Слева от входа комната главаря, справа красный уголок
local F = 1.26
furn(A, "Desk", office * CF(9, F, -4) * yaw(180))
furn(A, "Papers", office * CF(9, F, 1), { solid = false })
furn(A, "Cabinet", office * CF(14.6, F, -7.6))
furn(A, "Locker", office * CF(4, F, -7.6))
furn(A, "Bed", office * CF(-13, F, -3) * yaw(90))
furn(A, "Bed", office * CF(-13, F, 4) * yaw(90))
furn(A, "Can", office * CF(-6, F, 1), { solid = false })
furn(A, "Lantern", office * CF(-3, F, -7), { solid = false })
-- коровник: лежанки бандитов в торце, свет от керосинки
furn(A, "Mattress", shed * CF(-29, 0.4, -9) * yaw(80), { solid = false })
furn(A, "Mattress", shed * CF(-22, 0.4, -9.4) * yaw(96), { solid = false })
furn(A, "Lantern", shed * CF(-25.6, 0.4, -6), { solid = false })
prop(A, "WoodCrate", shed * CF(33, 0.3, 9) * yaw(14))
prop(A, "Barrel", silo * CF(-4.6, 0.4, 2), C(112, 84, 58))
furn(A, "Rubble", silo * CF(3.4, 0.4, -3.4), { scale = 0.6, solid = false })
task.wait()

-- 3. Метки
copy(H, "Loot_mil_armory_01", "Loot_valley_office_01", office * CF(14, F, 5) * yaw(-90), { ContainerId = "valley_office_01", RegionId = ID, Tier = 3, LootTable = "valley_boss", DisplayName = "Сундук главаря", RespawnSeconds = 1500 })
copy(H, "Loot_scrap_hangar_crate", "Loot_valley_shed_01", shed * CF(-33, 0.3, 9) * yaw(90), { ContainerId = "valley_shed_01", RegionId = ID, Tier = 3, LootTable = "factory_industrial", DisplayName = "Ящик в коровнике" })
copy(H, "Loot_prip_stash_ferris", "Loot_valley_stash_silo", silo * CF(1, 0.5, -5), { ContainerId = "valley_stash_silo", RegionId = ID, Tier = 3, LootTable = "forest_hunter", DisplayName = "Рюкзак в силосной башне" })
copy(H, "Quest_depot_logbook", "Quest_valley_ledger", office * CF(9, F + 3.18, -4) * yaw(170), { ObjectiveId = "find_valley_ledger", RegionId = ID, DisplayName = "Тетрадь должников", InteractionText = "Забрать тетрадь", QuestId = "side_valley_ledger" })
mark(H, "Zone_BlowoutShelter", "Shelter_ValleyOffice", office * CF(0, 6, 0), V3(33, 10, 19), { ShelterId = "shelter_valley_office", RegionId = ID, DisplayName = "Контора колхоза" })
local function spawnAt(tag: string, name: string, x: number, z: number, attrs: { [string]: any })
	attrs.RegionId = ID
	mark(H, tag, name, CF(x, ground(x, z) + 2, z), V3(2, 1, 2), attrs)
end
spawnAt("Zone_NpcSpawn", "NpcSpawn_ValleyYard", 632, -632, { SpawnId = "valley_yard_01", Faction = "Scavengers", NpcArchetype = "bandit_raider", Count = 2, RespawnSeconds = 900, PatrolRadius = 22, PatrolRouteId = "", DangerTier = 3 }) -- третий здесь главарь: ringleaders.luau
spawnAt("Zone_NpcSpawn", "NpcSpawn_ValleyShed", 606, -690, { SpawnId = "valley_shed_01", Faction = "Scavengers", NpcArchetype = "bandit_scout", Count = 2, RespawnSeconds = 900, PatrolRadius = 12, PatrolRouteId = "", DangerTier = 2 })
-- подальше от банды: рядом со двором секачи успевали перебить её до прихода игрока
spawnAt("Zone_MutantSpawn", "MutantSpawn_ValleyTuskers", 692, -738, { SpawnId = "valley_tuskers", MutantType = "Tusker", Count = 2, RespawnSeconds = 700, TerritoryRadius = 12, DangerTier = 3 })
spawnAt("Zone_EventPoint", "EventPoint_ep_valley_yard", 648, -628, { EventPointId = "ep_valley_yard" })
do
	local x, z = 602, -730
	local y = ground(x, z)
	copy(H, "Anomaly_for_vortex_01", "Anomaly_valley_vortex_01", CF(x, y + 2.2, z), { AnomalyId = "valley_vortex_01", RegionId = ID, ArtifactTier = 3 })
	copy(H, "ArtifactSpawn_for_vortex_01", "ArtifactSpawn_valley_vortex_01", CF(x + 4, y + 2.2, z + 3), { SpawnId = "art_valley_vortex_01", RegionId = ID, Tier = 3 })
end
mark(WORLD.WorldMarkers, "Zone_RegionVolume", "Region_DarkValley", CF(640, 65, -632), V3(152, 140, 262), { RegionId = ID, DisplayName = "Тёмная долина", DangerTier = 3, AmbientProfile = "forest", FogDensityBias = 0.2 })
task.wait()

-- 4. Зелень: бурьян на дворах, берёзы на гряде
local count = 0
do
	local G = fresh(A, "Greenery")
	local DRY = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42) }
	local function road(x: number, z: number): boolean
		local q = shed:PointToObjectSpace(V3(x, Y, z)) -- у крыши коровника упоров нет
		return (math.abs(z + 636) < 9 and x < 676) or (math.abs(q.X) < 38 and math.abs(q.Z) < 16) or (math.abs(x - 635) < 28 and math.abs(z + 650) < 14)
	end
	for i = 1, 760 do
		local x, z = rng:NextNumber(532, 704), rng:NextNumber(-764, -506)
		local y = ground(x, z)
		local r = rng:NextNumber()
		if not road(x, z) and y < 34 then
			local slope = ridge(x, z) > 1
			if r < (if slope then 0.16 else 0.03) and free(x, y, z, 4) then
				local n = ({ "Birch1", "Birch2", "Birch3", "Dead1", "Dead3", "Poplar1" })[rng:NextInteger(1, 6)]
				plant(G, n, x, z, rng:NextNumber(0.6, 1), rng, if n:find("Birch") then DRY[rng:NextInteger(1, 3)] else nil)
				count += 1
			elseif r < 0.26 and free(x, y, z, 2) then
				plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.2), rng, DRY[rng:NextInteger(1, 3)])
				count += 1
			elseif r < 0.55 and free(x, y + 0.6, z, 1) then
				plant(G, "Weed" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.7, 1.3), rng)
				count += 1
			elseif free(x, y + 0.6, z, 0.6) then
				plant(G, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.3), rng, C(122, 108, 62))
				count += 1
			end
		end
		if i % 60 == 0 then task.wait() end
	end
end
return "Тёмная долина: растений " .. count .. ", деталей " .. #A:GetDescendants()
