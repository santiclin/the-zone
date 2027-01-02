-- ART:yantar_factory
-- Завод «Янтарь» к востоку от озера: проходная, цех с насосной ямой, заводоуправление, склад, котельная, градирня.
-- Над заводом пси-поле: его держит установка лаборатории Х-16, люк в неё на дне ямы. Поле гаснет после shutdown_beta_emitter.
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после yantar.luau. Потом under_x16.luau.
-- Повторный запуск начинает со снимка рельефа (ServerStorage.ZoneWorldAssets.YantarFactoryBefore).
local ID = "yantar"
local T = workspace.Terrain
local R = WORLD.Regions.Yantar
local A, H = fresh(R, "Factory"), fresh(R, "FactoryHooks")
H:SetAttribute("RegionId", ID)
local rng = Random.new(1986)
local X0, X1, Y0, Y1, Z0, Z1 = -560, -320, -4, 76, 84, 324 -- кратно 4
local PAD = 17
local FX0, FX1, FZ0, FZ1 = -541, -341, 172, 300 -- забор

-- ============================================================ 1. Площадка и дорога
local store = game.ServerStorage.ZoneWorldAssets
do
	local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
	local saved = store:FindFirstChild("YantarFactoryBefore")
	if saved then
		T:PasteRegion(saved, corner, true)
		task.wait(3) -- лучи видят вставленный рельеф не сразу
	else
		saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
		saved.Name = "YantarFactoryBefore"
		saved.Parent = store
	end
end
local ROAD = { V3(-530, 10.4, 92), V3(-512, 12.4, 112), V3(-494, 16.4, 134), V3(-480, 18.4, 154), V3(-474, 17, 172), V3(-474, 17, 184) }
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function yard(x: number, z: number): number
	local d = math.max(FX0 - 3 - x, x - FX1 - 3, FZ0 - 3 - z, z - FZ1 - 2, 0)
	return smooth(1 - d / (if z > FZ1 or x > FX1 then 15 else 20))
end
-- близость к дороге и её высота
local function road(x: number, z: number): (number, number)
	local best, h = 1e9, 0
	for i = 1, #ROAD - 1 do
		local a, b = ROAD[i], ROAD[i + 1]
		local d = (b - a) * V3(1, 0, 1)
		local w = V3(x - a.X, 0, z - a.Z)
		local t = math.clamp(w:Dot(d) / d:Dot(d), 0, 1)
		local off = (w - d * t).Magnitude
		if off < best then best, h = off, a.Y + (b.Y - a.Y) * t end
	end
	return smooth(1 - math.max(best - 7, 0) / 15), h
end
sculpt(X0, X1, Z0, Z1, function(x, z, was)
	local r, rh = road(x, z)
	local h = was + (rh - was) * r
	local k = yard(x, z)
	return h + (PAD + math.noise(x / 17, z / 17, 4) * 0.3 * (1 - k) - h) * k, nil
end, function(x, z) return yard(x, z) < 0.6 and road(x, z) < 0.7 end)
task.wait()
for _, name in { "Wilds", "Undergrowth", "Roadside" } do -- трава без столкновений в sculpt не попадает
	local n = 0
	for _, m in WORLD[name]:GetDescendants() do
		if m:IsA("Model") and (m.Name:find("^Tuft") or m.Name:find("^Bush") or m.Name:find("^Weed")) then
			local p = m:GetPivot().Position
			if p.X > X0 and p.X < X1 and p.Z > Z0 and p.Z < Z1 then
				if yard(p.X, p.Z) > 0.6 or road(p.X, p.Z) > 0.7 then
					m:Destroy()
				else
					local cf, size = m:GetBoundingBox()
					m:PivotTo(m:GetPivot() + V3(0, ground(p.X, p.Z) - 0.2 - (cf.Position.Y - size.Y / 2), 0))
				end
				n += 1
				if n % 80 == 0 then task.wait() end
			end
		end
	end
end
paint(ROAD, 11, M.Asphalt)
paint({ V3(-474, 0, 184), V3(-474, 0, 226) }, 15, M.Asphalt)
paint({ V3(-504, 0, 236), V3(-414, 0, 234), V3(-404, 0, 206), V3(-398, 0, 200) }, 13, M.Asphalt)
paint({ V3(-490, 0, 212), V3(-444, 0, 214) }, 30, M.Asphalt)
paint({ V3(-492.5, 0, 232), V3(-492.5, 0, 246) }, 13, M.Concrete)
paint({ V3(-447.5, 0, 232), V3(-447.5, 0, 246) }, 13, M.Concrete)
paint({ V3(-541, 0, 250), V3(-556, 0, 246), V3(-576, 0, 240) }, 5, M.Ground)
task.wait()

-- ============================================================ 2. Корпуса
local PALE = { Concrete = C(146, 144, 134), Plaster = C(176, 172, 156), Brick = C(150, 116, 92), CorrodedMetal = C(122, 82, 54), Metal = C(128, 126, 112), Slate = C(40, 40, 38), Plastic = C(176, 140, 58), Limestone = C(172, 166, 150), DiamondPlate = C(100, 98, 90), Rubber = C(36, 36, 34), WoodPlanks = C(96, 80, 62), Glass = C(58, 66, 64), Wood = C(150, 142, 120) }
local BIG = { see = true, far = true, tint = PALE }
local hall = CF(-470, PAD, 268) * yaw(180)
local function at(x: number, z: number, deg: number): CFrame return CF(x, ground(x, z), z) * yaw(deg) end
local function inside(x: number, z: number, deg: number?, y: number?): CFrame return hall * CF(x, 0.5 + (y or 0), z) * yaw(deg or 0) end
place(A, "PlantHall", hall, BIG)
T:FillBlock(hall * CF(-26, -4.6, 2.5), V3(31, 11, 28), M.Air) -- насосная яма
local office = CF(-523, PAD, 212) * yaw(90)
place(A, "PlantOffice", office, BIG)
local depot = CF(-418, PAD, 200) * yaw(-90)
place(A, "PlantStore", depot, BIG)
place(A, "BoilerHouse", CF(-388, PAD, 186), { far = true, see = true, tint = PALE })
place(A, "Chimney", CF(-368, PAD - 0.4, 181), { far = true, tint = { Brick = C(150, 104, 80), Concrete = C(150, 146, 134), CorrodedMetal = C(112, 82, 60) } })
local TOWER = V3(-376, PAD, 252)
place(A, "Cooling", CF(TOWER - V3(0, 0.4, 0)), { far = true, scale = 0.62, tint = { Concrete = C(158, 154, 142), CorrodedMetal = C(112, 88, 70), Plaster = C(158, 154, 142), Metal = C(112, 88, 70) } })
for i = 0, 15 do -- у сетки градирни столкновений нет: обнести низ
	local t = i * math.pi / 8
	local p = part(A, CF(TOWER + V3(math.cos(t) * 28.6, 9, math.sin(t) * 28.6)) * CFrame.Angles(0, -t - math.pi / 2, 0), V3(12, 20, 1.4), M.Concrete, C(120, 120, 114), true)
	p.Name, p.Transparency, p.CastShadow = "Solid", 1, false
end
place(A, "HubTanks", CF(-351, PAD, 192) * yaw(-90), { far = true, tint = PALE })
-- эстакада с трубами: котельная, цех
do
	local y = PAD + 13
	local a, b, c = V3(-392, y, 197), V3(-392, y, 222), V3(-432, y, 222)
	local e = V3(-432, y, 246)
	for _, d in { 0, 1.9 } do
		for _, q in { { a, b }, { b, c }, { c, e } } do rod(A, q[1] + V3(d, 0, d), q[2] + V3(d, 0, d), 1.3, M.Metal, if d == 0 then C(168, 160, 140) else C(122, 92, 66), true) end
	end
	for _, q in { { -391, 203 }, { -391, 215 }, { -402, 223 }, { -412, 223 }, { -422, 223 }, { -431, 230 }, { -431, 240 } } do
		for _, s in { -1.9, 1.9 } do part(A, CF(q[1] + (if q[2] == 223 then 0 else s), PAD + 6, q[2] + (if q[2] == 223 then s else 0)), V3(0.6, 12.4, 0.6), M.CorrodedMetal, C(112, 84, 62), true) end
		part(A, CF(q[1], PAD + 12.1, q[2]), if q[2] == 223 then V3(0.6, 0.5, 4.6) else V3(4.6, 0.5, 0.6), M.CorrodedMetal, C(112, 84, 62), false)
	end
end
-- забор: ворота на севере, дыра к озеру на западе
do
	local SLAB = { Concrete = C(150, 146, 134), CorrodedMetal = C(112, 82, 60), Plaster = C(150, 146, 134) }
	local function fence(x: number, z: number, deg: number) place(A, "HubFence", CF(x, math.min(ground(x, z), PAD + 0.2) - 0.1, z) * yaw(deg), { tint = SLAB }) end
	for i = 0, 19 do
		if i ~= 6 and i ~= 7 then fence(FX0 + 5 + i * 10, FZ0, 0) end
		if i ~= 3 then fence(FX0 + 5 + i * 10, FZ1, 0) end
	end
	for i = 0, 12 do
		if i ~= 7 then fence(FX0, FZ0 + 5 + i * 9.84, 90) end
		fence(FX1, FZ0 + 5 + i * 9.84, 90)
	end
	for _, x in { -481, -461 } do place(A, "BasePost", CF(x, PAD - 0.4, FZ0), { tint = SLAB }) end
	place(A, "PripKpp", CF(-454, PAD, 181) * yaw(180), { see = true, tint = PALE })
	place(A, "PripBarrier", CF(-480, PAD, 176), {})
	plate(A, "ЗАВОД «ЯНТАРЬ»", CF(-495, PAD + 8, FZ0 - 0.7) * yaw(180), 12, 1.9, C(58, 74, 70), C(226, 210, 160))
	plate(A, "СТОЙ! ПСИ-ПОЛЕ. БЕЗ ШЛЕМА НЕ ВХОДИТЬ", CF(-452, PAD + 7.4, FZ0 - 0.7) * yaw(180), 13, 1.5, C(150, 40, 32), C(232, 222, 196))
	local b = at(-505, 104, 205) -- щит у начала дороги
	for _, x in { -2.8, 2.8 } do part(A, b * CF(x, 2.6, 0), V3(0.4, 6.4, 0.4), M.Wood, C(86, 74, 60), true) end
	plate(A, "ЗАВОД. ПСИ-ПОЛЕ", b * CF(0, 5.2, 0.28), 6.8, 1.3, C(150, 40, 32), C(232, 222, 196))
	plate(A, "Без шлема Вельца не ходить", b * CF(0, 3.9, 0.28), 6.8, 0.9, C(196, 184, 150), C(40, 34, 28))
end
task.wait()

-- ============================================================ 3. Цех: пол 0.5, яма до -7
local STEEL = { Metal = C(104, 112, 100), CorrodedMetal = C(122, 92, 66), Plastic = C(176, 140, 58) }
furn(A, "Turbine", inside(6, -2, 90)); furn(A, "Turbine", inside(32, -2, 90))
for _, x in { 0, 11 } do place(A, "Lathe", inside(x, 16, 180), { tint = STEEL }) end
furn(A, "Relay", inside(42.6, 2, -90)); furn(A, "Relay", inside(42.6, 9, -90)); furn(A, "Cabinet", inside(36, 19.4, 180)); furn(A, "Locker", inside(3, -19.6)); furn(A, "Locker", inside(5.4, -19.6))
furn(A, "Desk", inside(-4, -18)); furn(A, "Papers", inside(-4, -18, 10, 3.1), { solid = false }); furn(A, "Rack", inside(-41, -18.4)); furn(A, "Pallets", inside(18, -16, 10)); furn(A, "Spool", inside(-41, 14))
furn(A, "Rubble", inside(24, 9), { solid = false, scale = 0.9 }); furn(A, "Rubble", inside(-8, 14, 50), { solid = false, scale = 0.7 })
prop(A, "ArmyCrate", inside(16, 8, 20), C(92, 98, 76)); prop(A, "WoodCrateIron", inside(40, -14, 30)); prop(A, "Barrel", inside(-10.4, 8), C(112, 84, 58)); prop(A, "Barrel", inside(-10, 10.6), C(96, 90, 72))
for _, q in { { 2, 6, 20 }, { -6, -14, 70 }, { 28, -12, 130 } } do put(A, "PaperSpill", inside(q[1], q[2], q[3])) end
for _, q in { { -30, -20.6, 0 }, { 14, -20.6, 0 } } do local p = inside(q[1], q[2], 0, 10.5); cage(A, p.X, p.Y, p.Z, 180, WARM, 1.3, 30) end
do local p = inside(-26, 12 - 0.3, 0, -3.4); cage(A, p.X, p.Y, p.Z, 0, RED, 2, 24) end
-- без этой лампы люк в яме не разглядеть
cage(A, -433.1, 14.6, 267, -90, WARM, 1.6, 24)
plate(A, "НАСОСНАЯ", inside(-14.4, -5.2, 90, 1.5), 3.4, 0.8)
plate(A, "СПУСК В Х-16. ПОСТОРОННИМ ВХОД ЗАПРЕЩЁН", inside(-26, -6.4, 0, -3.4), 9, 1.2, C(150, 40, 32), C(232, 222, 196))
-- люк на дне ямы: тот же проход, который раньше стоял на болотах
local pit = hall * CF(-19.6, -7, 2.4)
do
	local p = H.Parent:FindFirstChild("Portal_YantarToX16", true) or WORLD.Regions.Swamps.GameplayHooks:FindFirstChild("Portal_SwampToVaultBeta") or store:FindFirstChild("X16Portal")
	assert(p, "нет люка Х-16")
	p.Name = "Portal_YantarToX16"
	p.Parent = H
	p:PivotTo(CF(pit.Position))
	local cf, size = p:GetBoundingBox()
	p:PivotTo(p:GetPivot() + V3(0, pit.Y + 0.05 - (cf.Position.Y - size.Y / 2), 0))
	for k, v in { PortalId = "portal_swamp_beta_entry", TargetPortalId = "portal_beta_swamp_exit", RegionId = ID, DisplayName = "Люк лаборатории Х-16", InteractionText = "Спуститься в Х-16", Arrival = CFrame.lookAt((hall * CF(-29, -3.8, -3)).Position, (hall * CF(-20, -2.6, -5)).Position) } do p:SetAttribute(k, v) end
end
-- копия в хранилище: fresh() при повторном запуске стирает FactoryHooks вместе с люком
if not store:FindFirstChild("X16Portal") then
	local spare = H.Portal_YantarToX16:Clone()
	spare.Name = "X16Portal"
	CS:RemoveTag(spare, "Zone_Portal")
	spare.Parent = store
end
CS:AddTag(H.Portal_YantarToX16, "Zone_Portal")
task.wait()

-- ============================================================ 4. Заводоуправление, склад, двор
local function off(x: number, z: number, deg: number?, fl: number?): CFrame return office * CF(x, 0.85 + (fl or 0) * 11, z) * yaw(deg or 0) end
furn(A, "Desk", off(4, -4)); furn(A, "Locker", off(-26, -6, 90)); furn(A, "Locker", off(-26, -3.4, 90)); furn(A, "Mattress", off(-18, -5, 30), { solid = false }); furn(A, "Rubble", off(-10, 4, 40), { solid = false, scale = 0.6 })
put(A, "Office", off(-18, -4, 0, 1)); put(A, "Chair", off(-18, -7, 20, 1)); put(A, "Safe", off(-25, -7.6, 45, 1), { scale = 0.85 }); put(A, "Files", off(-12, -8.4, 0, 1)); put(A, "Bookcase", off(-22, -8.6, 0, 1)); put(A, "PaperSpill", off(-14, 2, 40, 1))
put(A, "Office", off(2, -3, 0, 2)); put(A, "Chair", off(2, -6, -10, 2)); put(A, "Blackboard", off(8, -9, 0, 2) * CF(0, 3.6, 0)); put(A, "Files", off(-4, -8.4, 0, 2)); put(A, "PaperSpill", off(6, 2, 100, 2)); furn(A, "Locker", off(-25.8, 0, 90, 2))
local function dep(x: number, z: number, deg: number?): CFrame return depot * CF(x, 0.55, z) * yaw(deg or 0) end
for i = 0, 2 do put(A, "Shelving", dep(-18 + i * 7, -5)) end
furn(A, "Pallets", dep(8, -2, 8)); prop(A, "WoodCrate", dep(13, -4, 20)); prop(A, "WoodCrate", dep(16, -2, 50)); prop(A, "Barrel", dep(20, -4), C(112, 84, 58))

prop(A, "Truck", at(-500, 214, 24), C(94, 98, 78)); prop(A, "Truck", CF(-498, ground(-498, 156) - 0.6, 156) * yaw(64) * CFrame.Angles(0.02, 0, 0.1), C(88, 92, 74)); prop(A, "APC", at(-436, 212, 150)); prop(A, "Car", at(-462, 206, 78))
place(A, "Bus", at(-416, 288, 86), { tint = { Metal = C(168, 130, 60) } })
place(A, "PlantStack", CF(-404, PAD, 284) * yaw(80), { tint = { CorrodedMetal = C(112, 82, 60), WoodPlanks = C(92, 76, 60), Metal = C(120, 112, 96) } })
place(A, "PlantPipe", CF(-526, PAD, 262) * yaw(6), { tint = { Concrete = C(154, 150, 138) } }); place(A, "ScrapHeapB", at(-526, 284, 40), { scale = 0.6 }); place(A, "TyrePile", at(-512, 180, 0), {})
for i = 0, 2 do prop(A, "Transformer", CF(-398, PAD, 226 + i * 10) * yaw(90)) end
furn(A, "Sandbags", at(-486, 190, 170)); furn(A, "Sandbags", at(-466, 192, 190)); furn(A, "Sandbags", at(-474, 240, 180)); furn(A, "Spool", at(-506, 244, 30)); furn(A, "Pallets", at(-432, 238, 10)); furn(A, "Rubble", at(-504, 190, 20), { scale = 0.9 }); furn(A, "Rubble", at(-428, 184, 120), { scale = 0.8 })
for _, q in { { -484, 200, 90 }, { -462, 240, 180 }, { -402, 214, -90 } } do place(A, "Lamp", CF(q[1], PAD - 0.3, q[2]) * yaw(q[3]), {}) end
-- вертолёт группы Круглова: упал на мелководье у западного берега
do
	local old = R.Architecture:FindFirstChild("CrashedHeli")
	if old then old:Destroy() end
	local m = prop(R.Architecture, "Helicopter", CF(-664, 0.6, 226) * CFrame.Angles(math.rad(7), math.rad(38), math.rad(-15)), C(92, 100, 78))
	m.Name = "CrashedHeli"
end
task.wait()

-- ============================================================ 5. Поле, люди, находки
do
	local a = mark(H, "Zone_Anomaly", "Anomaly_yantar_field", CF(-458, PAD + 2, 236), V3(1, 1, 1), {
		AnomalyId = "yantar_field", AnomalyType = "Psi", RegionId = ID, Radius = 76, Damage = 7, TriggerCooldown = 3,
		ArtifactSpawnChance = 0, ArtifactTier = 3, IsActive = true, LastTriggeredAt = 0, QuietAfter = "shutdown_beta_emitter",
	})
	a.CanQuery = false
end
local function spawnAt(name: string, p: Vector3, id: string, count: number, radius: number)
	mark(H, "Zone_NpcSpawn", name, CF(p + V3(0, 2, 0)), V3(2, 1, 2), { SpawnId = id, Faction = "Mutants", NpcArchetype = "zombie", Count = count, PatrolRadius = radius, DangerTier = 3, RegionId = ID, RespawnSeconds = 900, PatrolRouteId = "", QuietAfter = "shutdown_beta_emitter" })
end
spawnAt("NpcSpawn_FactoryYard", V3(-470, PAD, 222), "yantar_factory_01", 3, 18)
spawnAt("NpcSpawn_FactoryHall", inside(10, 7).Position, "yantar_factory_02", 3, 14)
spawnAt("NpcSpawn_FactoryEast", V3(-404, PAD, 234), "yantar_factory_03", 2, 12)
copy(H, "Loot_swamp_hut_01", "Loot_yantar_office", off(-25.4, 3, 90, 1), { ContainerId = "yantar_office_01", RegionId = ID, Tier = 3, LootTable = "factory_industrial", DisplayName = "Шкаф заводоуправления" })
copy(H, "Loot_swamp_hut_01", "Loot_yantar_hall", inside(41, 15, -90), { ContainerId = "yantar_hall_01", RegionId = ID, Tier = 3, LootTable = "factory_industrial", DisplayName = "Ящик в цехе" })
copy(H, "Loot_swamp_hut_01", "Loot_yantar_depot", dep(-22.6, 2, 90), { ContainerId = "yantar_depot_01", RegionId = ID, Tier = 3, DisplayName = "Ящик на складе" })
mark(H, "Zone_BlowoutShelter", "Shelter_YantarHall", hall * CF(0, 9, 0), V3(88, 34, 42), { ShelterId = "shelter_yantar_hall", RegionId = ID, DisplayName = "Цех завода «Янтарь»" })
mark(H, "Zone_BlowoutShelter", "Shelter_YantarOffice", office * CF(0, 17, 0), V3(54, 32, 18), { ShelterId = "shelter_yantar_office", RegionId = ID, DisplayName = "Заводоуправление" })
-- аномалии озера стояли на тропах: воронка на дороге к насосной, кислота на западном берегу
do
	local G = R.GameplayHooks
	local function go(name: string, x: number, z: number, up: number)
		G[name]:PivotTo(CF(x, ground(x, z) + up, z))
	end
	go("Anomaly_yantar_vortex_01", -556, 268, 1); go("ArtifactSpawn_yantar_vortex_01", -552.6, 271, 1.5)
	go("Anomaly_yantar_acid_01", -612, 302, 0.6); go("ArtifactSpawn_yantar_acid_01", -609, 304, 1.5)
end
region("Region_Yantar", -725, -326, 103, 313, 0, 110)
task.wait()

-- ============================================================ 6. Бурьян и деревья
local count = 0
do
	local G = fresh(A, "Greenery")
	local DRY = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42) }
	for i = 1, 1700 do
		local x, z = rng:NextNumber(X0 + 6, X1 - 4), rng:NextNumber(Z0 + 4, Z1 - 4)
		local y, mat = ground(x, z)
		local r, k = rng:NextNumber(), yard(x, z)
		local onRoad = road(x, z) > 0.9
		if mat == M.Asphalt or mat == M.Concrete or mat == M.Ground or mat == M.Water or y > 44 or onRoad or (k > 0.9 and r > 0.5) then continue end
		if math.abs(x + 470) < 47 and math.abs(z - 268) < 24 then continue end -- под цехом
		if r < 0.04 and free(x, y, z, 4) then
			local n = ({ "Birch1", "Birch2", "Pine1", "Pine2", "Dead1", "Dead3" })[rng:NextInteger(1, 6)]
			plant(G, n, x, z, rng:NextNumber(0.5, 0.95), rng, if n:find("Birch") then DRY[rng:NextInteger(1, 3)] else nil)
			count += 1
		elseif r < 0.13 and free(x, y, z, 2) then
			plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.1), rng, DRY[rng:NextInteger(1, 3)])
			count += 1
		elseif r < 0.6 and free(x, y + 0.6, z, 0.8) then
			plant(G, (if r < 0.4 then "Weed" else "Tuft") .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.4), rng, C(126, 112, 64))
			count += 1
		end
		if i % 60 == 0 then task.wait() end
	end
end
return ("Завод «Янтарь»: растений %d, деталей %d"):format(count, #A:GetDescendants())
