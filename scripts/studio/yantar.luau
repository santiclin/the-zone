-- ART:yantar
-- «Янтарь»: озеро в котловине за болотами, полевая лаборатория учёных на северном берегу, насосная на южном.
-- Модели: scripts/blender/town.py -- lake. Запуск: Edit, world_kit.luau и lab_kit.luau впереди.
-- Повторный запуск начинает со снимка рельефа (ServerStorage.ZoneWorldAssets.YantarBefore).
-- После него: lake, yantar_factory, yantar_camp (новое озеро, новая насосная вместо PumpHouse, лаборатория, двор), yantar_rooms.
library(94231404060388, { "FieldLab", "PumpHouse" })
local ID = "yantar"
local T = workspace.Terrain
local R = WORLD.Regions:FindFirstChild("Yantar") or Instance.new("Folder")
R.Name = "Yantar"
R.Parent = WORLD.Regions
local A, H = fresh(R, "Architecture"), fresh(R, "GameplayHooks")
local rng = Random.new(1957)
local X0, X1, Y0, Y1, Z0, Z1 = -724, -548, -4, 60, 108, 316 -- кратно 4
local LX, LZ, RX, RZ = -642, 222, 44, 32 -- озеро
local TOP = 8 -- уровень воды
local CAMP, PUMP = 16, 10.4 -- отметки площадок

-- ============================================================ 1. Рельеф и вода
local store = game.ServerStorage.ZoneWorldAssets
local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
local saved = store:FindFirstChild("YantarBefore")
if saved then
	T:PasteRegion(saved, corner, true)
	task.wait(3) -- лучи видят вставленный рельеф не сразу, а sculpt меряет высоту лучом
else
	saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
	saved.Name = "YantarBefore"
	saved.Parent = store
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function edge(x: number, z: number): number
	local d = math.sqrt(((x - LX) / RX) ^ 2 + ((z - LZ) / RZ) ^ 2)
	return d + math.noise(x / 21, z / 21, 3.7) * 0.22
end
local function pad(x: number, z: number, cx: number, cz: number, hx: number, hz: number, fall: number): number
	return smooth(1 - math.max(math.abs(x - cx) - hx, math.abs(z - cz) - hz, 0) / fall)
end
local function camp(x: number, z: number): number return pad(x, z, -634, 150, 50, 25, 14) end
local function pump(x: number, z: number): number return pad(x, z, -636, 277, 34, 18, 26) end
sculpt(X0, X1, Z0, Z1, function(x, z, was)
	local h = was
	h += (CAMP - h) * camp(x, z)
	local e = edge(x, z)
	h = 8.7 + (h - 8.7) * smooth((e - 1) / 0.42)
	h += (PUMP - h) * pump(x, z) * smooth((e - 1.02) / 0.12)
	h += math.noise(x / 13, z / 13, 9) * 0.5 * smooth((e - 1.1) / 0.3) * (1 - camp(x, z)) * (1 - pump(x, z))
	return h, if e < 1.12 then M.Mud else nil
end, function(x, z) return edge(x, z) > 1.12 and camp(x, z) < 0.4 and pump(x, z) < 0.4 end)
task.wait()
local wet = 0
do
	local CHANNELS = { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" }
	local region = Region3.new(V3(X0, -4, Z0), V3(X1, 12, Z1))
	local data = T:ReadVoxelChannels(region, 4, CHANNELS)
	for i = 1, (X1 - X0) / 4 do
		for k = 1, (Z1 - Z0) / 4 do
			local e = edge(X0 + i * 4 - 2, Z0 + k * 4 - 2)
			if e < 1 then
				wet += 1
				data.SolidMaterial[i][1][k], data.SolidOccupancy[i][1][k] = M.Mud, 1
				data.SolidMaterial[i][2][k], data.SolidOccupancy[i][2][k] = M.Mud, 1
				data.SolidMaterial[i][3][k], data.SolidOccupancy[i][3][k] = M.Mud, if e > 0.86 then 0.25 else 0
				data.LiquidOccupancy[i][3][k] = 1
				data.SolidOccupancy[i][4][k] = 0
			end
		end
	end
	T:WriteVoxelChannels(region, 4, { SolidMaterial = data.SolidMaterial, SolidOccupancy = data.SolidOccupancy, LiquidOccupancy = data.LiquidOccupancy })
end
-- трава без столкновений в sculpt не попадает: из воды и со дворов убрать, остальную посадить на новую землю
for _, m in WORLD.Wilds:GetDescendants() do
	if m:IsA("Model") and (m.Name:find("^Tuft") or m.Name:find("^Bush")) then
		local p = m:GetPivot().Position
		if p.X > X0 and p.X < X1 and p.Z > Z0 and p.Z < Z1 then
			if edge(p.X, p.Z) < 1.12 or camp(p.X, p.Z) > 0.5 or pump(p.X, p.Z) > 0.5 then
				m:Destroy()
			else
				local cf, size = m:GetBoundingBox()
				m:PivotTo(m:GetPivot() + V3(0, ground(p.X, p.Z) - 0.2 - (cf.Position.Y - size.Y / 2), 0))
			end
		end
	end
end
local TRAIL = { V3(-440, 0, 40), V3(-486, 0, 62), V3(-530, 0, 92), V3(-572, 0, 126), V3(-600, 0, 152), V3(-640, 0, 172) }
paint(TRAIL, 8, M.Ground)
paint({ V3(-584, 0, 160), V3(-574, 0, 196), V3(-582, 0, 236), V3(-598, 0, 268), V3(-620, 0, 290) }, 6, M.Ground)
paint({ V3(-655, 0, 172), V3(-622, 0, 172) }, 14, M.Ground)
task.wait()

-- ============================================================ 2. Постройки
local function at(x: number, z: number, deg: number): CFrame return CF(x, ground(x, z), z) * yaw(deg) end
local lab = CF(-640, CAMP + 0.6, 146)
local STEEL = { Metal = C(120, 126, 98), CorrodedMetal = C(150, 116, 58), Plaster = C(196, 196, 180), Concrete = C(136, 132, 122), Rubber = C(44, 44, 42), Glass = C(120, 146, 140), DiamondPlate = C(96, 96, 92) }
place(A, "FieldLab", lab, { far = true, see = true, tint = STEEL })
local ph = CF(-636, PUMP, 270)
place(A, "PumpHouse", ph, { far = true, see = true, tint = { Brick = C(134, 92, 74), Plaster = C(150, 156, 140), Metal = C(92, 104, 98), CorrodedMetal = C(120, 82, 60), Concrete = C(128, 124, 114) } })
local tent = at(-598, 146, 0)
place(A, "ArmyTent", tent, { far = true, tint = { Fabric = C(88, 92, 70), Wood = C(112, 94, 72) } })
place(A, "WeatherMast", at(-676, 152, 20), { far = true, tint = { CorrodedMetal = C(168, 160, 148), Metal = C(150, 152, 146) } })
-- ограда лагеря: секции с проломом со стороны тропы
for i, q in { { -676, 128, 0 }, { -662, 124.6, 0 }, { -648, 124.6, 0 }, { -634, 124.6, 0 }, { -620, 124.6, 0 }, { -606, 124.6, 0 }, { -688, 138, 90 }, { -688, 166, 84 } } do
	place(A, "Paddock", at(q[1], q[2], q[3]) * CFrame.Angles(rng:NextNumber(-0.08, 0.08), 0, 0), { tint = { CorrodedMetal = C(120, 100, 82) } })
end

-- лаборатория внутри: пол на 1.26
local F = 1.28
local function inside(x: number, z: number, deg: number): CFrame return lab * CF(x, F, z) * yaw(deg) end
put(A, "Mainframe", inside(16.8, -5, -90))
put(A, "Console", inside(9.4, -7, 0))
put(A, "Terminal", inside(9.4, -7, 0) * CF(0, 3.2, 0.4))
put(A, "Chair", inside(9.4, -3.4, 200))
put(A, "LabBench", inside(-1, -7.6, 0))
put(A, "Microscope", inside(-2.6, -7.4, 0) * CF(0, 3.12, 0))
put(A, "Glassware", inside(0.6, -7.4, 0) * CF(0, 3.12, 0))
put(A, "FumeHood", inside(-9, -7.6, 0))
put(A, "LabBench", inside(8, 7.4, 180))
put(A, "Scope", inside(6.4, 7.2, 180) * CF(0, 3.12, 0))
put(A, "Files", inside(14.6, 7.8, 180))
put(A, "MedCabinet", inside(17.6, 5, -90))
furn(A, "Bed", inside(-16, -3.6, 0))
furn(A, "Locker", inside(-17.6, 4.4, 90))
furn(A, "Papers", inside(9.6, 7.2, 170) * CF(0, 3.14, 0), { solid = false })
local lamps = { { -12, 1 }, { 0, 1 }, { 12, 0.5 } }
for _, q in lamps do
	local bulb = part(A, lab * CF(q[1], 10.7, 0), V3(1.6, 0.16, 1.6), M.Neon, C(226, 236, 214), false)
	bulb.Name, bulb.CastShadow = "Bulb", false
	light(bulb, COLD, 1.5 * q[2], 24, 0.5)
end
do -- фонарь над тамбуром
	local b = part(A, lab * CF(-8, 8.9, 17.4), V3(1.4, 0.4, 0.4), M.Neon, C(255, 214, 160), false)
	b.Name = "Bulb"
	light(b, WARM, 1.4, 24)
end
-- двор
prop(A, "ArmyCrate", at(-618, 158, 14), C(92, 98, 76))
prop(A, "ArmyCrate", at(-615.6, 161.4, 70), C(86, 92, 72))
prop(A, "Barrel", at(-664, 162, 0), C(112, 104, 60))
prop(A, "Barrel", at(-666.4, 163.6, 0), C(98, 92, 74))
furn(A, "Pallets", at(-662, 168, 30))
furn(A, "Sandbags", at(-592, 170, 160))
furn(A, "Sandbags", at(-604, 174, 186))
furn(A, "Mattress", tent * CF(-4.6, 0.1, -5) * yaw(90), { solid = false })
furn(A, "Bed", tent * CF(4.8, 0.1, -5) * yaw(0))
furn(A, "Lantern", tent * CF(-3.4, 0.1, -9.6), { solid = false })
copy(H, "Campfire_SwampOutpost", "Campfire_Yantar", at(-614, 172, 0), { CampfireId = "cf_yantar", RegionId = ID, WarmthRadius = 16 })
for _, q in { { -614, 178, 4 }, { -620, 172, 88 }, { -608, 171, 80 } } do furn(A, "Log", at(q[1], q[2], q[3]), { scale = 1 }) end
local function sign(x: number, z: number, deg: number, lines: { string }, ink: Color3)
	local g = at(x, z, deg)
	local m = Instance.new("Model")
	m.Name = "Sign"
	for s = -1, 1, 2 do part(m, g * CF(s * 2.6, 2.6, 0) * CFrame.Angles(0, 0, s * 0.03), V3(0.35, 7, 0.35), M.Wood, C(110, 96, 78)) end
	for i, text in lines do
		local b = plate(m, text, g * CF(0, 6.6 - i * 1.3, 0.28) * CFrame.Angles(0, 0, rng:NextNumber(-0.03, 0.03)), 6.6, 1.15, C(148, 142, 118), ink)
		b.Material = M.WoodPlanks
	end
	m.Parent = A
end
sign(-572, 142, 62, { "ЯНТАРЬ", "ЛАГЕРЬ УЧЁНЫХ" }, C(44, 42, 36))
sign(-590, 188, 20, { "К ВОДЕ НЕ ПОДХОДИТЬ", "ГОЛОВУ БЕРЕГИ" }, C(140, 34, 26))
sign(-436, 32, 60, { "ЯНТАРЬ →" }, C(44, 42, 36))
-- мостки к воде и лодка на берегу
furn(A, "Boat", at(-664, 190, 66))
-- насосная: пост дежурного и следы боя
furn(A, "Desk", ph * CF(-8.6, 0.9, 4.6) * yaw(160))
furn(A, "Papers", ph * CF(-8.6, 4.08, 4.6) * yaw(150), { solid = false })
furn(A, "Lantern", ph * CF(-9.8, 0.9, 0.6), { solid = false })
furn(A, "Rubble", at(-612, 284, 40), { scale = 0.8 })
prop(A, "Truck", at(-660, 288, 64), C(94, 98, 78))
prop(A, "Barrel", at(-618, 282, 0), C(108, 82, 58))
prop(A, "WoodCrate", at(-652, 278, 20))
furn(A, "Sandbags", at(-634, 296, 174))
task.wait()

-- ============================================================ 3. Приборы и находки
local function probe(name: string, x: number, z: number, deg: number, id: string)
	local g = at(x, z, deg)
	local m = place(A, "Probe", g, { tint = { Metal = C(168, 170, 160), Plastic = C(196, 150, 46), Glass = C(220, 70, 50) } })
	m.Name = name
	local lampPart = part(A, g * CF(0.6, 7.8, -0.3), V3(0.4, 0.5, 0.4), M.Neon, C(230, 80, 60), false)
	lampPart.Name = "ProbeLamp"
	light(lampPart, RED, 0.8, 10)
	local q = copy(H, "Quest_swamp_eco_beacon", "Quest_" .. name, g * CF(0, 4, 0.75), { ObjectiveId = id, RegionId = ID, QuestId = "side_yantar_probes", DisplayName = "Прибор «Янтаря»", InteractionText = "Снять показания" })
	for _, d in q:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
	end
end
probe("ProbeEast", -588, 206, -70, "read_yantar_east")
probe("ProbeWest", -690, 216, 80, "read_yantar_west")
probe("ProbeSouth", -604, 258, -140, "read_yantar_south")
local desk = ph * CF(-8.6, 0.9, 4.6)
copy(H, "Quest_depot_logbook", "Quest_yantar_log", desk * CF(0.6, 3.24, 0) * yaw(200), { ObjectiveId = "find_yantar_log", RegionId = ID, QuestId = "side_yantar_zombies", DisplayName = "Журнал группы Круглова", InteractionText = "Забрать журнал" })
copy(H, "Loot_swamp_hut_01", "Loot_yantar_lab", inside(-12.4, 7.6, 180), { ContainerId = "yantar_lab_01", RegionId = ID, Tier = 2, DisplayName = "Ящик лаборатории" })
copy(H, "Loot_swamp_hut_01", "Loot_yantar_pump", ph * CF(10.6, 0.9, -6.4) * yaw(-90), { ContainerId = "yantar_pump_01", RegionId = ID, Tier = 3, LootTable = "factory_industrial", DisplayName = "Ящик в насосной" })
copy(H, "Anomaly_swamp_acid_01", "Anomaly_yantar_acid_01", at(-612, 302, 0) + V3(0, 0.6, 0), { AnomalyId = "yantar_acid_01", RegionId = ID })
copy(H, "ArtifactSpawn_swamp_acid_01", "ArtifactSpawn_yantar_acid_01", at(-609, 304, 0) + V3(0, 1.5, 0), { SpawnId = "art_yantar_acid_01", RegionId = ID })
copy(H, "Anomaly_swamp_vortex_01", "Anomaly_yantar_vortex_01", at(-556, 268, 0) + V3(0, 1, 0), { AnomalyId = "yantar_vortex_01", RegionId = ID })
copy(H, "ArtifactSpawn_swamp_vortex_01", "ArtifactSpawn_yantar_vortex_01", at(-552.6, 271, 0) + V3(0, 1.5, 0), { SpawnId = "art_yantar_vortex_01", RegionId = ID })
mark(H, "Zone_RadiationZone", "RadZone_YantarLake", CF(LX, 9, LZ), V3(62, 10, 44), { ZoneId = "rad_yantar_lake", RegionId = ID, RadPerSec = 7, DangerTier = 2, FalloffRadius = 12, GeigerClickIntensity = 0.6 })
mark(H, "Zone_BlowoutShelter", "Shelter_YantarLab", lab * CF(0, 6, 0), V3(39, 10, 19), { ShelterId = "shelter_yantar_lab", RegionId = ID, DisplayName = "Полевая лаборатория" })
mark(H, "Zone_BlowoutShelter", "Shelter_YantarPump", ph * CF(0, 7, 0), V3(25, 12, 17), { ShelterId = "shelter_yantar_pump", RegionId = ID, DisplayName = "Насосная" })
mark(H, "Zone_SafeZone", "SafeZone_YantarLab", lab * CF(8, 8, 4), V3(84, 30, 44), { ZoneId = "safe_yantar_lab", RegionId = ID, DisplayName = "Лагерь учёных", DisableCombat = true, BlowoutShelter = false, HealPerSec = 1, RadClearPerSec = 3 })
mark(H, "Zone_PlayerSpawn", "PlayerSpawn_Yantar", at(-626, 176, 0) + V3(0, 0.4, 0), V3(3, 0.4, 3), { SpawnId = "yantar_01", RegionId = ID, FacingYaw = 0, IsDefault = false })
local function spawnAt(name: string, p: Vector3, attrs: { [string]: any })
	attrs.RegionId, attrs.RespawnSeconds, attrs.PatrolRouteId = ID, 900, ""
	mark(H, "Zone_NpcSpawn", name, CF(p + V3(0, 2, 0)), V3(2, 1, 2), attrs)
end
local function on(x: number, z: number): Vector3 return at(x, z, 0).Position end
spawnAt("NpcSpawn_YantarLab", inside(3, 1, 0).Position, { SpawnId = "yantar_lab_01", Faction = "Researchers", NpcArchetype = "scientist", Count = 1, PatrolRadius = 5, DangerTier = 1 })
spawnAt("NpcSpawn_YantarYard", on(-640, 174), { SpawnId = "yantar_yard_01", Faction = "Researchers", NpcArchetype = "scientist", Count = 1, PatrolRadius = 9, DangerTier = 1 })
spawnAt("NpcSpawn_YantarGuards", on(-596, 166), { SpawnId = "yantar_guards_01", Faction = "Researchers", NpcArchetype = "veteran_drifter", Count = 2, PatrolRadius = 9, DangerTier = 1 })
spawnAt("NpcSpawn_YantarLostYard", on(-640, 290), { SpawnId = "yantar_lost_01", Faction = "Mutants", NpcArchetype = "zombie", Count = 3, PatrolRadius = 15, DangerTier = 2 })
spawnAt("NpcSpawn_YantarLostRoad", on(-598, 276), { SpawnId = "yantar_lost_02", Faction = "Mutants", NpcArchetype = "zombie", Count = 2, PatrolRadius = 12, DangerTier = 2 })
mark(H, "Zone_EventPoint", "EventPoint_ep_yantar", CF(on(-592, 226) + V3(0, 1, 0)), V3(2, 1, 2), { EventPointId = "ep_yantar", RegionId = ID })
mark(WORLD.WorldMarkers, "Zone_RegionVolume", "Region_Yantar", CF(-640, 55, 208), V3(170, 110, 210), { RegionId = ID, DisplayName = "Янтарь", DangerTier = 2, AmbientProfile = "swamp", FogDensityBias = 0.24 })
task.wait()

-- ============================================================ 4. Зелень: осока по кромке, сухие стволы в воде, бурьян
local count = 0
do
	local G = fresh(A, "Greenery")
	local DRY = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42) }
	for i = 1, 11 do -- утонувший лес у западного берега
		local a, d = rng:NextNumber(1.7, 4.4), rng:NextNumber(0.5, 0.95)
		plant(G, "Dead" .. rng:NextInteger(1, 3), LX + math.cos(a) * RX * d, LZ + math.sin(a) * RZ * d, rng:NextNumber(0.5, 0.85), rng)
	end
	local function road(x: number, z: number): boolean
		return camp(x, z) > 0.8 and z > 134 and z < 182 or (math.abs(x + 636) < 16 and math.abs(z - 270) < 12) or (math.abs(x + 640) < 20 and math.abs(z - 286) < 7)
	end
	for i = 1, 1500 do
		local x, z = rng:NextNumber(X0 + 6, X1 - 4), rng:NextNumber(Z0 + 4, Z1 - 4)
		local y, mat = ground(x, z)
		local e, r = edge(x, z), rng:NextNumber()
		if e > 1.02 and y < 36 and not road(x, z) and mat ~= M.Ground then
			if e < 1.3 then
				if free(x, y + 0.6, z, 0.6) then plant(G, (if r < 0.4 then "Weed" else "Tuft") .. rng:NextInteger(1, 2), x, z, rng:NextNumber(1, 2), rng, C(134, 122, 70)) count += 1 end
			elseif r < 0.05 and free(x, y, z, 4) then
				local n = ({ "Birch1", "Birch2", "Dead1", "Dead3", "Pine1", "Pine2" })[rng:NextInteger(1, 6)]
				plant(G, n, x, z, rng:NextNumber(0.6, 1), rng, if n:find("Birch") then DRY[rng:NextInteger(1, 3)] else nil)
				count += 1
			elseif r < 0.16 and free(x, y, z, 2) then
				plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.1), rng, DRY[rng:NextInteger(1, 3)])
				count += 1
			elseif r < 0.6 and free(x, y + 0.6, z, 0.8) then
				plant(G, (if r < 0.34 then "Weed" else "Tuft") .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.3), rng, C(122, 108, 62))
				count += 1
			end
		end
		if i % 60 == 0 then task.wait() end
	end
end
return ("Янтарь: воды %d клеток, растений %d, деталей %d"):format(wet, count, #A:GetDescendants())
