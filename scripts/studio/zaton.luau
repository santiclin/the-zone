-- ART:zaton
-- «Затон»: пруд-охладитель, сухогруз «Скадовск» со стоянкой сталкеров, баржа, кран. Запуск: Edit, world_kit.luau впереди. Можно повторять.
local ID = "zaton"
local R = WORLD.Regions:FindFirstChild("Zaton") or Instance.new("Folder")
R.Name = "Zaton"
R.Parent = WORLD.Regions
local A, H = fresh(R, "Architecture"), fresh(R, "GameplayHooks")
local rng = Random.new(1912)

-- 1. Корабль: после этого скрипта запустить skadovsk.luau (корпус, кубрик, сходни)

-- 2. Стоянка на берегу
local campX, campZ = 322, -1384
local campY = ground(campX, campZ)
copy(H, "Campfire_CrossroadsHub", "Campfire_Zaton", CF(campX, campY, campZ), { CampfireId = "cf_zaton", RegionId = ID, WarmthRadius = 18 })
for i = 0, 2 do
	local a = i * 2.1 + 0.6
	local x, z = campX + math.cos(a) * 7, campZ + math.sin(a) * 7
	furn(A, "Log", CF(x, ground(x, z), z) * yaw(90 - math.deg(a)), { scale = 1.1 })
end
do -- навес
	local c = CF(312, ground(312, -1408), -1408) * yaw(20)
	for _, x in { -6, 6 } do for _, z in { -4, 4 } do part(A, c * CF(x, 4, z), V3(0.5, 9, 0.5), M.Wood, C(92, 76, 58)) end end
	part(A, c * CF(0, 8.6, 0) * CFrame.Angles(0.1, 0, 0), V3(15, 0.3, 11), M.CorrodedMetal, C(108, 96, 84))
	furn(A, "Bed", c * CF(-3, 0, -1))
	furn(A, "Pallets", c * CF(4, 0, -2))
	prop(A, "Barrel", c * CF(7, 0, 5), C(112, 84, 58))
end
local spawnY = ground(campX - 9, campZ - 4)
mark(H, "Zone_PlayerSpawn", "PlayerSpawn_Zaton", CF(campX - 9, spawnY + 0.4, campZ - 4), V3(3, 0.4, 3), { SpawnId = "zaton_campfire_01", RegionId = ID, FacingYaw = -90, IsDefault = false })

-- 3. Баржа, кран и причал
do
	local x, z = 500, -1312
	place(A, "Barge", CF(x, 4.2, z) * yaw(14) * CFrame.Angles(math.rad(4), 0, math.rad(-3)), { far = true, tint = { CorrodedMetal = C(122, 78, 56) } })
	x, z = 322, -1452
	place(A, "Crane", CF(x, ground(x, z) - 0.3, z) * yaw(80), { far = true, tint = { Metal = C(150, 122, 60), CorrodedMetal = C(128, 94, 56) } })
	for i = 0, 3 do part(A, CF(336 + i * 10, 9.4, -1476) * CFrame.Angles(0, 0, if i == 3 then -0.12 else 0), V3(9.8, 1, 13), M.Concrete, C(120, 118, 110)) end
	for i = 0, 3 do for _, s in { -5, 5 } do part(A, CF(338 + i * 10, 4, -1476 + s), V3(1.2, 10, 1.2), M.Concrete, C(110, 108, 100)) end end
	furn(A, "Boat", CF(344, ground(344, -1340), -1340) * yaw(35), { scale = 1.1 })
	furn(A, "Boat", CF(588, 7.4, -1330) * yaw(-60) * CFrame.Angles(0, 0, 0.15), { scale = 1.1 })
	for i, q in { { 306, -1440 }, { 312, -1470 }, { 330, -1330 }, { 352, -1322 }, { 300, -1350 } } do
		furn(A, ({ "Spool", "Pallets", "Rubble" })[i % 3 + 1], CF(q[1], ground(q[1], q[2]), q[2]) * yaw(i * 70))
	end
	prop(A, "Truck", CF(300, ground(300, -1424), -1424) * yaw(12), C(110, 96, 74))
end

-- 4. Камыш и мёртвые деревья по берегу
local V = fresh(A, "Shore")
local count = 0
for i = 1, 520 do
	local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(0.86, 1.32)
	local x, z = 495 + math.cos(a) * 158 * r, -1410 + math.sin(a) * 118 * r
	local y, _, n = ground(x, z)
	if y > 6 and n.Y > 0.75 and free(x, y, z, 2) then
		if y < 9 then plant(V, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(1.2, 2.2), rng, C(128, 114, 66))
		elseif i % 7 == 0 then plant(V, "Dead" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.7, 1.1), rng)
		elseif i % 5 == 0 then plant(V, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.8, 1.3), rng, C(104, 98, 56))
		else plant(V, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.8, 1.4), rng, C(116, 112, 64)) end
		count += 1
	end
	if i % 80 == 0 then task.wait() end
end

-- 5. Метки
local function anomaly(from: string, id: string, x: number, z: number, attrs: { [string]: any })
	local y = ground(x, z)
	attrs.AnomalyId, attrs.RegionId = id, ID
	copy(H, "Anomaly_" .. from, "Anomaly_" .. id, CF(x, y + 2.2, z), attrs)
	copy(H, "ArtifactSpawn_" .. from, "ArtifactSpawn_" .. id, CF(x + 4, y + 2.2, z + 3), { SpawnId = "art_" .. id, RegionId = ID, Tier = attrs.ArtifactTier })
end
anomaly("prip_electro_01", "zaton_electro_01", 560, -1275, { ArtifactTier = 3, Damage = 38 })
anomaly("cen_vortex_01", "zaton_vortex_01", 646, -1470, { ArtifactTier = 4, Damage = 45 })
anomaly("prip_burner_01", "zaton_burner_01", 470, -1548, { ArtifactTier = 3, Damage = 38 })
copy(H, "Loot_prip_stash_ferris", "Loot_zaton_stash_barge", CF(500, 0, -1312) * yaw(14) * CF(12, 13.4, 9.6), { ContainerId = "zaton_stash_barge", RegionId = ID, Tier = 3, DisplayName = "Тайник на барже" })
do
	local x, z = 640, -1360
	copy(H, "Loot_prip_stash_ferris", "Loot_zaton_stash_far", CF(x, ground(x, z), z), { ContainerId = "zaton_stash_far", RegionId = ID, DisplayName = "Рюкзак на дальнем берегу" })
end
local function spawnAt(tag: string, name: string, x: number, z: number, attrs: { [string]: any })
	attrs.RegionId = ID
	mark(H, tag, name, CF(x, ground(x, z) + 2, z), V3(2, 1, 2), attrs)
end
spawnAt("Zone_NpcSpawn", "NpcSpawn_ZatonDrifters", campX + 6, campZ - 6, { SpawnId = "zaton_drifters_01", Faction = "Drifters", NpcArchetype = "veteran_drifter", Count = 3, RespawnSeconds = 420, PatrolRadius = 14, PatrolRouteId = "", DangerTier = 3 })
spawnAt("Zone_MutantSpawn", "MutantSpawn_ZatonBloaters", 610, -1290, { SpawnId = "zaton_bloaters_01", MutantType = "Bloater", Count = 3, RespawnSeconds = 300, TerritoryRadius = 45, DangerTier = 3 })
spawnAt("Zone_MutantSpawn", "MutantSpawn_ZatonCrawlers", 560, -1560, { SpawnId = "zaton_crawlers_01", MutantType = "Crawler", Count = 3, RespawnSeconds = 300, TerritoryRadius = 45, DangerTier = 4 })
spawnAt("Zone_EventPoint", "EventPoint_ep_zaton_shore", 600, -1300, { EventPointId = "ep_zaton_shore" })
mark(WORLD.WorldMarkers, "Zone_RegionVolume", "Region_Zaton", CF(476, 60, -1418), V3(464, 160, 312), { RegionId = ID, DisplayName = "Затон", DangerTier = 3, AmbientProfile = "swamp", FogDensityBias = 0.12 })
return "Затон: растений " .. count .. ", деталей " .. #A:GetDescendants()
