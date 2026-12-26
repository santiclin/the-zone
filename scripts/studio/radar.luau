-- ART:radar
-- «Радар»: антенна «Дуга», узел связи за забором и Рыжий лес. Запуск: Edit, world_kit.luau впереди. Можно повторять.
local ID = "radar"
local R = WORLD.Regions:FindFirstChild("Radar") or Instance.new("Folder")
R.Name = "Radar"
R.Parent = WORLD.Regions
local A, H = fresh(R, "Architecture"), fresh(R, "GameplayHooks")
local rng = Random.new(1976)
local Y = 24
local GREY, RUSTY = C(126, 124, 114), C(104, 76, 60)

-- 1. Антенна
local arr = fresh(A, "Duga")
for i = 0, 3 do place(arr, "Duga", CF(-595 + i * 60, Y - 0.4, -1322), { far = true, tint = { Metal = C(150, 152, 146), CorrodedMetal = C(112, 84, 66) } }) end
place(arr, "DugaMast", CF(-385, Y - 0.4, -1322), { far = true, tint = { CorrodedMetal = C(112, 84, 66) } })
task.wait()

-- 2. Постройки узла: коробка с дверями и окнами. door/win = {сторона, x, ширина, низ, высота}
local function house(name: string, cf: CFrame, w: number, d: number, h: number, holes: { { any } }): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = A
	part(m, cf * CF(0, -0.6, 0), V3(w + 1.6, 2, d + 1.6), M.Concrete, C(112, 110, 102))
	part(m, cf * CF(0, h + 0.5, 0), V3(w + 2, 1, d + 2), M.Concrete, C(104, 102, 95))
	for _, s in { -1, 1 } do
		part(m, cf * CF(0, h + 1.4, s * (d / 2 + 0.7)), V3(w + 2, 0.9, 0.6), M.Concrete, GREY)
		part(m, cf * CF(s * (w / 2 + 0.7), h + 1.4, 0), V3(0.6, 0.9, d + 2), M.Concrete, GREY)
	end
	local sides = {
		front = { cf * CF(-w / 2, 0.4, d / 2), w }, back = { cf * CF(-w / 2, 0.4, -d / 2), w },
		left = { cf * CF(-w / 2 + 0.6, 0.4, d / 2) * yaw(90), d }, right = { cf * CF(w / 2 - 0.6, 0.4, d / 2) * yaw(90), d },
	}
	for side, q in sides do
		local cut = {}
		for _, o in holes do
			if o[1] == side then
				table.insert(cut, { o[2], o[4], o[3], o[5] })
				if o[4] > 0.5 then -- решётка на окне
					for k = 1, 3 do part(m, q[1] * CF(o[2] - o[3] / 2 + o[3] * k / 4, o[4] + o[5] / 2, 0), V3(0.2, o[5], 0.2), M.CorrodedMetal, RUSTY, false) end
				end
			end
		end
		wall(m, q[1], q[2], h - 0.4, cut, GREY, M.Concrete, 1.2)
	end
	-- дежурный свет: лампа в решётке под потолком
	local bulb = part(m, cf * CF(-w / 5, h - 0.4, 0), V3(1.2, 0.5, 1.2), M.Neon, C(255, 170, 96), false)
	bulb.Name = "DutyLamp"
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = C(255, 158, 88), w * 0.7, 0.9, true
	light.Parent = bulb
	return m
end
do -- аппаратная
	local c = CF(-545, Y, -1262)
	local m = house("ControlBlock", c, 44, 26, 12, { { "front", 22, 6, 0, 8 }, { "front", 8, 6, 4, 4 }, { "front", 36, 6, 4, 4 }, { "back", 8, 4, 0, 7.6 }, { "right", 13, 5, 4, 4 } })
	wall(m, c * CF(8, 0.4, 13) * yaw(90), 26, 11.6, { { 8, 0, 5, 7.6 } }, GREY, M.Plaster, 0.8)
	for i = 0, 4 do furn(m, "Cabinet", c * CF(-17 + i * 5.4, 0.4, -10.8)) end
	furn(m, "Desk", c * CF(-10, 0.4, 0) * yaw(180))
	furn(m, "Desk", c * CF(-1, 0.4, 0.6) * yaw(172))
	prop(m, "Armchair", c * CF(-10, 0.4, 4) * yaw(10), C(84, 70, 54))
	furn(m, "Rack", c * CF(16, 0.4, -10.6))
	furn(m, "Locker", c * CF(19, 0.4, 8) * yaw(-90))
	furn(m, "Rubble", c * CF(2, 0.4, 8), { scale = 0.8, solid = false })
	mark(H, "Zone_BlowoutShelter", "Shelter_RadarControl", c * CF(0, 6, 0), V3(43, 12, 25), { ShelterId = "shelter_radar_control", RegionId = ID, DisplayName = "Аппаратная «Радара»" })
	copy(H, "Loot_prip_lobby_01", "Loot_radar_control_01", c * CF(17, 0.4, 0) * yaw(-90), { ContainerId = "radar_control_01", RegionId = ID, Tier = 4, LootTable = "lab_classified", DisplayName = "Ящик связистов" })
end
do -- казарма
	local c = CF(-438, Y, -1252) * yaw(-90)
	local m = house("Barracks", c, 40, 20, 10, { { "front", 10, 5, 0, 7.6 }, { "front", 22, 5, 3.6, 3.6 }, { "front", 32, 5, 3.6, 3.6 }, { "back", 12, 5, 3.6, 3.6 }, { "back", 28, 5, 3.6, 3.6 } })
	for i = 0, 3 do
		furn(m, "Bed", c * CF(2 + i * 5, 0.4, -5))
		if i % 2 == 0 then furn(m, "Locker", c * CF(4.6 + i * 5, 0.4, -8)) end
	end
	furn(m, "Desk", c * CF(-14, 0.4, -6))
	mark(H, "Zone_BlowoutShelter", "Shelter_RadarBarracks", c * CF(0, 5, 0), V3(39, 10, 19), { ShelterId = "shelter_radar_barracks", RegionId = ID, DisplayName = "Казарма «Радара»" })
	copy(H, "Loot_prip_lobby_01", "Loot_radar_barracks_01", c * CF(17, 0.4, 4) * yaw(90), { ContainerId = "radar_barracks_01", RegionId = ID, Tier = 4, LootTable = "military_armory", DisplayName = "Ротный ящик" })
end
-- щитовая у антенны
do
	local c = CF(-478, Y, -1296)
	local m = house("Feeder", c, 16, 12, 9, { { "front", 8, 4.6, 0, 7.4 } })
	furn(m, "Cabinet", c * CF(-4, 0.4, -4))
	for _, x in { -30, 30 } do prop(A, "Transformer", c * CF(x, 0, 0), C(112, 118, 110)) end
end
-- вышки
for _, q in { { -612, -1196 }, { -392, -1196 } } do
	local c = CF(q[1], Y, q[2])
	for _, x in { -3, 3 } do for _, z in { -3, 3 } do part(A, c * CF(x, 10, z), V3(0.8, 21, 0.8), M.CorrodedMetal, RUSTY) end end
	for k = 0, 2 do for _, s in { -1, 1 } do part(A, c * CF(0, 4 + k * 6, s * 3) * CFrame.Angles(0, 0, s * 0.75), V3(8.6, 0.3, 0.3), M.CorrodedMetal, RUSTY, false) end end
	part(A, c * CF(0, 20, 0), V3(8.6, 0.6, 8.6), M.WoodPlanks, C(104, 88, 70))
	for _, s in { -1, 1 } do
		part(A, c * CF(0, 22, s * 4), V3(8.6, 3.4, 0.3), M.WoodPlanks, C(104, 88, 70))
		part(A, c * CF(s * 4, 22, 0), V3(0.3, 3.4, 8.6), M.WoodPlanks, C(104, 88, 70))
	end
	part(A, c * CF(0, 27.6, 0) * CFrame.Angles(0.08, 0, 0), V3(10, 0.4, 10), M.CorrodedMetal, RUSTY)
	for _, x in { -3.8, 3.8 } do part(A, c * CF(x, 25, 3.8), V3(0.4, 5, 0.4), M.Wood, C(92, 76, 60), false) end
end
-- забор, ворота с юга, проезды
local F = fresh(A, "Fences")
local function fence(x0: number, z0: number, x1: number, z1: number, a0: number, a1: number)
	local a, b = V3(x0, 0, z0), V3(x1, 0, z1)
	local n = math.round((b - a).Magnitude / 10)
	for i = 0, n - 1 do
		if (i < a0 or i > a1) and rng:NextNumber() > 0.07 then
			local p = a:Lerp(b, (i + 0.5) / n)
			local y = ground(p.X, p.Z) - 0.5
			place(F, "Fence", CFrame.lookAt(V3(p.X, y, p.Z), V3(p.X, y, p.Z) + (b - a):Cross(Vector3.yAxis)))
		end
	end
end
fence(-620, -1188, -380, -1188, 11, 13)
fence(-620, -1188, -620, -1300, 6, 6)
fence(-380, -1188, -380, -1300, 7, 8)
paint({ V3(-495, 0, -1290), V3(-495, 0, -1188), V3(-480, 0, -1100), V3(-440, 0, -1010), V3(-452, 0, -860), V3(-455, 0, -680) }, 13, M.Asphalt)
paint({ V3(-380, 0, -1225), V3(-320, 0, -1230), V3(-236, 0, -1330) }, 11, M.Ground)
for _, q in { { -508, -1180, 12 }, { -482, -1176, -20 } } do part(A, CF(q[1], ground(q[1], q[2]) + 1.4, q[2]) * yaw(q[3]), V3(9, 3, 3), M.Concrete, GREY) end
prop(A, "Truck", CF(-520, Y, -1216) * yaw(70), C(92, 98, 80))
prop(A, "APC", CF(-462, Y, -1206) * yaw(-30), C(92, 98, 76))
for i = 0, 3 do place(A, "Lamp", CF(-590 + i * 60, Y, -1230) * yaw(i * 180)) end
for i = 1, 14 do
	local x, z = rng:NextNumber(-610, -390), rng:NextNumber(-1305, -1195)
	if free(x, Y, z, 4) then furn(A, ({ "Pallets", "Spool", "Rubble", "Sandbags" })[i % 4 + 1], CF(x, Y, z) * yaw(rng:NextNumber(0, 360))) end
end
task.wait()

-- 3. Рыжий лес: сосны, убитые излучением
local V = fresh(A, "RedForest")
local RED = { C(150, 74, 38), C(134, 62, 34), C(164, 92, 44), C(112, 58, 36) }
local count = 0
for i = 1, 620 do
	local x, z = rng:NextNumber(-690, -262), rng:NextNumber(-1182, -940)
	if i > 470 then x, z = rng:NextNumber(-372, -262), rng:NextNumber(-1380, -1182) end
	local y, mat, n = ground(x, z)
	if n.Y > 0.72 and mat ~= M.Asphalt and math.noise(x / 50, z / 50, 6) > -0.35 and free(x, y, z, 4) then
		local r = rng:NextNumber()
		if r < 0.6 then plant(V, "Pine" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.65, 1.15), rng, RED[rng:NextInteger(1, 4)])
		elseif r < 0.72 then plant(V, "Dead" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.7, 1.2), rng)
		elseif r < 0.82 then plant(V, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.7, 1.2), rng, RED[rng:NextInteger(1, 4)])
		elseif r < 0.86 then furn(V, "Log", CF(x, y - 0.1, z) * yaw(rng:NextNumber(0, 360)), { scale = 1.6 })
		else plant(V, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.7, 1.2), rng, C(132, 92, 50)) end
		count += 1
	end
	if i % 60 == 0 then task.wait() end
end

-- 4. Метки
local function anomaly(from: string, id: string, x: number, z: number, attrs: { [string]: any })
	local y = ground(x, z)
	attrs.AnomalyId, attrs.RegionId = id, ID
	copy(H, "Anomaly_" .. from, "Anomaly_" .. id, CF(x, y + 2.2, z), attrs)
	copy(H, "ArtifactSpawn_" .. from, "ArtifactSpawn_" .. id, CF(x + 4, y + 2.2, z + 3), { SpawnId = "art_" .. id, RegionId = ID, Tier = attrs.ArtifactTier })
end
anomaly("prip_psi_01", "radar_psi_01", -500, -1312, { Radius = 15, ArtifactTier = 4 })
anomaly("prip_electro_01", "radar_electro_01", -430, -1306, { ArtifactTier = 4 })
anomaly("prip_burner_01", "radar_burner_01", -390, -1080, { ArtifactTier = 3, Damage = 40 })
anomaly("prip_electro_01", "radar_electro_02", -570, -1060, { ArtifactTier = 3, Damage = 40 })
copy(H, "Loot_prip_stash_ferris", "Loot_radar_stash_antenna", CF(-590, Y + 1.3, -1319), { ContainerId = "radar_stash_antenna", RegionId = ID, DisplayName = "Тайник под антенной" })
do
	local x, z = -340, -1120
	copy(H, "Loot_prip_stash_ferris", "Loot_radar_stash_forest", CF(x, ground(x, z), z), { ContainerId = "radar_stash_forest", RegionId = ID, DisplayName = "Рюкзак в Рыжем лесу" })
end
local function spawnAt(tag: string, name: string, x: number, z: number, attrs: { [string]: any })
	attrs.RegionId = ID
	mark(H, tag, name, CF(x, ground(x, z) + 2, z), V3(2, 1, 2), attrs)
end
spawnAt("Zone_NpcSpawn", "NpcSpawn_RadarChoir", -495, -1240, { SpawnId = "radar_choir_01", Faction = "Choir", NpcArchetype = "military_patrol", Count = 3, RespawnSeconds = 420, PatrolRadius = 40, PatrolRouteId = "", DangerTier = 4 })
spawnAt("Zone_MutantSpawn", "MutantSpawn_RadarHowlers", -440, -1090, { SpawnId = "radar_howlers_01", MutantType = "Howler", Count = 4, RespawnSeconds = 300, TerritoryRadius = 60, DangerTier = 3 })
spawnAt("Zone_MutantSpawn", "MutantSpawn_RadarPuppeteer", -600, -1120, { SpawnId = "radar_puppeteer_01", MutantType = "Puppeteer", Count = 1, RespawnSeconds = 900, TerritoryRadius = 30, DangerTier = 4 })
mark(H, "Zone_EventPoint", "EventPoint_ep_radar_yard", CF(-495, Y + 1.5, -1215), V3(6, 2, 6), { EventPointId = "ep_radar_yard", RegionId = ID })
mark(H, "Zone_RadiationZone", "RadZone_RedForest", CF(-460, 40, -1060), V3(130, 50, 90), { ZoneId = "rad_red_forest", RegionId = ID, RadPerSec = 10, FalloffRadius = 45, DangerTier = 3, GeigerClickIntensity = 0.6 })
mark(WORLD.WorldMarkers, "Zone_RegionVolume", "Region_Radar", CF(-476, 80, -1160), V3(430, 180, 450), { RegionId = ID, DisplayName = "Радар", DangerTier = 4, AmbientProfile = "forest", FogDensityBias = 0.1 })
return "Радар: растений " .. count .. ", деталей " .. #A:GetDescendants()
