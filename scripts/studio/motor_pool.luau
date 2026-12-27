-- ART:motor_pool
-- Автопарк восточнее лагеря: ремонтные боксы, диспетчерская в два этажа, навес, КПП. Держат его бандиты, наверху сидит пленный.
-- Модели: scripts/blender/town.py -- pool. Запуск: Edit, world_kit.luau и lab_kit.luau впереди. Можно повторять.
-- Рельеф начинается со снимка (ServerStorage.ZoneWorldAssets.PoolBefore), старое здание лежит в ZoneWorldAssets.Retired.
library(115979688099250, { "PoolGarage", "PoolOffice", "PoolShed" })
local ID = "motor_pool"
local T = workspace.Terrain
local CAMP = WORLD.Regions.DriftersCamp
local R = WORLD.Regions:FindFirstChild("MotorPool") or Instance.new("Folder")
R.Name = "MotorPool"
R.Parent = WORLD.Regions
local A, H = fresh(R, "Architecture"), fresh(R, "GameplayHooks")
local rng = Random.new(1974)
local X0, X1, Y0, Y1, Z0, Z1 = 120, 348, -8, 72, -148, 16 -- кратно 4
local PAD = 15

-- ============================================================ 1. Старое здание и площадка
local store = game.ServerStorage.ZoneWorldAssets
do
	local old = CAMP.Architecture:FindFirstChild("East_AutoDepot")
	if old then old.Parent = store.Retired end
	for _, q in { { CAMP.Props, "Campfire_BanditOutpost" }, { CAMP.GameplayHooks, "Loot_vil_crate_bandit01" }, { CAMP.GameplayHooks, "Shelter_EastAutoDepot" }, { CAMP.GameplayHooks, "NpcSpawn_vil_east_bandits" } } do
		local m = (q[1] :: any):FindFirstChild(q[2])
		if m then m.Parent = store.Retired end -- вне Workspace метки не работают
	end
end
local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
local saved = store:FindFirstChild("PoolBefore")
if saved then
	T:PasteRegion(saved, corner, true)
	task.wait(3) -- лучи видят вставленный рельеф не сразу
else
	saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
	saved.Name = "PoolBefore"
	saved.Parent = store
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function near(x: number, z: number, x0: number, x1: number, z0: number, z1: number, d: number): number
	return smooth(1 - math.max(x0 - x, x - x1, z0 - z, z - z1, 0) / d)
end
local function yard(x: number, z: number): number return near(x, z, 215, 322, -97, -7, 18) end
local function lot(x: number, z: number): number return near(x, z, 138, 196, -128, -80, 9) end -- где стояло старое здание
local ROAD = { V3(131, 0, -136), V3(146, 0, -124), V3(163, 0, -104), V3(180, 0, -80), V3(198, 0, -60), V3(214, 0, -52), V3(232, 0, -52) }
local function road(x: number, z: number): number
	local best = math.huge
	for i = 1, #ROAD - 1 do
		local a, d = ROAD[i], ROAD[i + 1] - ROAD[i]
		local t = math.clamp((V3(x, 0, z) - a):Dot(d) / d:Dot(d), 0, 1)
		best = math.min(best, (V3(x, 0, z) - a - d * t).Magnitude)
	end
	return best
end
-- высоты по краям старой площадки: земля там снова идёт ровным склоном
local west, east = {}, {}
for z = Z0, Z1 do
	west[z], east[z] = ground(129, z), ground(206, z)
end
sculpt(X0, X1, Z0, Z1, function(x, z, was)
	local h, zz = was, math.clamp(math.round(z), Z0, Z1)
	local q = lot(x, z)
	if q > 0 then
		local slope = west[zz] + (east[zz] - west[zz]) * math.clamp((x - 129) / 77, 0, 1)
		h += (slope + math.noise(x / 14, z / 14, 7) * 0.6 - h) * q
	end
	return h + (PAD + math.noise(x / 17, z / 17, 4) * 0.3 * (1 - yard(x, z)) - h) * yard(x, z), nil
end, function(x, z) return yard(x, z) < 0.6 and road(x, z) > 8 end)
task.wait()
-- трава, кусты и деревья первой карты (Prop_*Tree) в sculpt не попадают
for _, m in WORLD:GetDescendants() do
	if m:IsA("Model") and (m.Name:find("^Tuft") or m.Name:find("^Bush") or m.Name:find("^Weed") or m.Name:find("^Prop_Bush") or m.Name:find("^Prop_%a*Tree")) then
		local p = m:GetPivot().Position
		if p.X > X0 and p.X < X1 and p.Z > Z0 and p.Z < Z1 then
			local tree = m.Name:find("Tree") ~= nil
			if yard(p.X, p.Z) > 0.6 or road(p.X, p.Z) < (if tree then 9 else 5) then
				m:Destroy()
			else
				local cf, size = m:GetBoundingBox()
				m:PivotTo(m:GetPivot() + V3(0, ground(p.X, p.Z) - (if tree then 0.6 else 0.2) - (cf.Position.Y - size.Y / 2), 0))
			end
		end
	end
end
paint(ROAD, 9, M.Ground)
paint({ V3(214, 0, -52), V3(240, 0, -52), V3(290, 0, -50) }, 14, M.Asphalt)
paint({ V3(244, 0, -57), V3(286, 0, -57) }, 9, M.Asphalt)
paint({ V3(236, 0, -36), V3(276, 0, -36) }, 9, M.Asphalt)
task.wait()

-- ============================================================ 2. Постройки
local function at(x: number, z: number, deg: number): CFrame return CF(x, ground(x, z), z) * yaw(deg) end
local BRICK = C(126, 84, 66)
local RUST = C(108, 80, 62)
local garage = CF(268, PAD, -78)
-- смотровая яма ниже земли: грунт под ней вынут
T:FillBlock(garage * CF(-7.5, -2.4, 0.5), V3(8, 8, 20), M.Air)
place(A, "PoolGarage", garage, { far = true, see = true, tint = { Brick = BRICK, Plaster = C(150, 156, 140), Concrete = C(126, 122, 112), CorrodedMetal = C(96, 100, 86), Metal = C(110, 104, 92), Glass = C(96, 116, 112) } })
local office = CF(305, PAD, -46) * yaw(-90)
place(A, "PoolOffice", office, { far = true, see = true, tint = { Plaster = C(166, 160, 134), Brick = BRICK, Wood = C(140, 130, 108), CorrodedMetal = RUST, Concrete = C(130, 126, 116), WoodPlanks = C(118, 98, 76), Glass = C(96, 116, 112) } })
local shed = CF(256, PAD, -24) * yaw(180)
place(A, "PoolShed", shed, { far = true, tint = { Brick = BRICK, Plaster = C(150, 146, 126), Metal = C(116, 104, 92), CorrodedMetal = RUST, Concrete = C(128, 124, 114) } })
local hut = CF(224, PAD, -66)
place(A, "PoolGate", hut, { far = true, see = true, tint = { Brick = BRICK, Plaster = C(158, 160, 142), Wood = C(140, 130, 108), Concrete = C(130, 126, 116), Glass = C(96, 116, 112) } })
-- забор: ворота на западе, две дыры — за боксами и за навесом
for i = 0, 10 do
	local x = 219.5 + i * 9.8
	if i ~= 8 then place(A, "Fence", CF(x, ground(x, -97.6) - 0.4, -97.6) * yaw(if i % 5 == 2 then 3 else 0), {}) end
	if i ~= 2 then place(A, "Fence", CF(x, ground(x, -6.4) - 0.4, -6.4) * CFrame.Angles(if i == 6 then 0.14 else 0, 0, 0), {}) end
end
for i = 0, 8 do
	local z = -92.9 + i * 9.8
	place(A, "Fence", CF(322.4, ground(322.4, z) - 0.4, z) * yaw(90), {})
	if i < 4 then place(A, "Fence", CF(214.6, ground(214.6, z) - 0.4, z) * yaw(90), {}) end
end
for i = 0, 3 do
	local z = -40.5 + i * 9.8
	if i < 4 then place(A, "Fence", CF(214.6, ground(214.6, z) - 0.4, z) * yaw(if i == 2 then 86 else 90), {}) end
end
for _, z in { -59.6, -44.4 } do
	local y = ground(214.6, z)
	part(A, CF(214.6, y + 5, z), V3(2.2, 11.4, 2.2), M.Concrete, C(132, 128, 116), true)
	part(A, CF(214.6, y + 11, z), V3(3, 0.7, 3), M.Concrete, C(108, 106, 98), true)
end
do -- створка, шлагбаум, вывеска
	local leaf = CF(217.6, PAD + 4.5, -43.2) * yaw(-16)
	part(A, leaf, V3(7, 8.4, 0.24), M.CorrodedMetal, C(88, 98, 90), true)
	for i = -1, 1 do part(A, leaf * CF(0, i * 3.6, 0.2), V3(7, 0.4, 0.3), M.CorrodedMetal, RUST, false) end
	part(A, CF(219, PAD + 1.8, -58.2), V3(0.9, 3.8, 0.9), M.Metal, C(120, 116, 106), true)
	local a = V3(219, PAD + 3.4, -58.2)
	local dir = V3(0, 0.86, 0.5).Unit
	for i = 0, 5 do rod(A, a + dir * (i * 2), a + dir * (i * 2 + 2), 0.32, M.Metal, if i % 2 == 0 then C(150, 48, 38) else C(196, 190, 172)) end
	part(A, CF(a - dir * 1.4), V3(0.9, 1.3, 1.3), M.Concrete, C(120, 116, 106), false)
	plate(A, "АВТОПАРК № 4", CF(213.4, PAD + 9, -66) * yaw(-90), 9, 1.4, C(44, 66, 92), C(220, 214, 190))
	plate(A, "ВЪЕЗД ПОСТОРОННИМ ЗАПРЕЩЁН", CF(213.4, PAD + 7.4, -66) * yaw(-90), 9, 0.9, C(150, 48, 38), C(226, 216, 190))
end
do -- эстакада: колеи на стойках и въезд
	local g = CF(303, PAD, -19)
	for _, s in { -1, 1 } do
		part(A, g * CF(3, 4.5, s * 2.4), V3(17, 0.4, 1.7), M.DiamondPlate, C(92, 90, 84), true)
		local run = CFrame.lookAt((g * CF(-5.5, 4.5, s * 2.4)).Position, (g * CF(-15.5, 0, s * 2.4)).Position)
		part(A, run * CF(0, 0, -5.48), V3(1.7, 0.4, 11), M.DiamondPlate, C(92, 90, 84), true)
		for _, x in { -5, 0.6, 6, 11 } do part(A, g * CF(x, 2.1, s * 2.4), V3(0.7, 4.6, 0.7), M.CorrodedMetal, RUST, true) end
		part(A, g * CF(3, 4.9, s * 3.15), V3(17, 0.5, 0.2), M.CorrodedMetal, RUST, false)
	end
	for _, x in { -5, 6, 11 } do part(A, g * CF(x, 3.9, 0), V3(0.5, 0.5, 5), M.CorrodedMetal, RUST, false) end
end
task.wait()

-- ============================================================ 3. Боксы: пол 0.52, вперёд +Z
local function gi(x: number, z: number, deg: number, y: number?): CFrame return garage * CF(x, 0.52 + (y or 0), z) * yaw(deg) end
local STEEL = { Metal = C(92, 108, 98), CorrodedMetal = C(112, 92, 78), Plastic = C(150, 40, 32) }
place(A, "Tractor", gi(-21.5, -1, 176), {})
prop(A, "Car", gi(-7.5, 3.2, 180, 0.2))
place(A, "Lathe", gi(5, -8.6, 180), { tint = STEEL }); furn(A, "Desk", gi(11, -8.8, 0)); furn(A, "Radio", gi(10.4, -8.8, 170, 3.24), { solid = false })
furn(A, "Locker", gi(-1.6, -10, 180)); furn(A, "Locker", gi(0.8, -10, 180)); furn(A, "Wheelset", gi(8, -1, 70)); prop(A, "Barrel", gi(11, 3, 0), C(120, 64, 48)); prop(A, "Barrel", gi(-27, 8, 0), C(86, 96, 84))
place(A, "TyrePile", gi(-26, -7, 0), { scale = 0.6 }); furn(A, "Rubble", gi(-14, -9, 40), { scale = 0.5, solid = false }); furn(A, "Spool", gi(-13.4, 7.4, 10), { scale = 0.8 })
put(A, "Shelving", gi(27.4, -3, -90)); put(A, "Shelving", gi(24, 9.4, 180), { scale = 0.9 }); furn(A, "Mattress", gi(18, 8, 90), { solid = false }); furn(A, "Lantern", gi(16, 5, 0), { solid = false })
prop(A, "WoodCrate", gi(27, -9, 10)); prop(A, "WoodCrateIron", gi(16, -9, 30)); put(A, "Fusebox", gi(13.95, 6, 90, 3))
for _, q in { { -21.5, 3, 1.1 }, { 5, -4, 0.8 }, { 21, 0, 0.9 } } do cage(A, garage.X + q[1], PAD + 12.6, garage.Z + q[2], 0, WARM, q[3], 24) end
plate(A, "БЕРЕГИ РУКИ!", gi(-22, -10.9, 0, 6.2), 5, 1, C(172, 138, 58), C(36, 34, 30))

-- ============================================================ 4. Диспетчерская: пол 0.62, второй этаж 10.62
local function o1(x: number, z: number, deg: number, y: number?): CFrame return office * CF(x, 0.62 + (y or 0), z) * yaw(deg) end
local function o2(x: number, z: number, deg: number, y: number?): CFrame return office * CF(x, 10.62 + (y or 0), z) * yaw(deg) end
furn(A, "Desk", o1(8.6, 5.8, 180)); furn(A, "Papers", o1(7.6, 5.8, 200, 3.24), { solid = false }); den(A, "Lamp", o1(10.6, 5.8, 200, 3.24), { solid = false })
furn(A, "Bed", o1(10.6, -1.4, 90)); furn(A, "Locker", o1(4, 7, 180)); prop(A, "ArmyCrate", o1(12, 2.4, 80), C(92, 98, 76))
den(A, "Bench", o1(-11.8, 1.6, 90)); furn(A, "Rubble", o1(-11, -5.4, 20), { scale = 0.45, solid = false })
plate(A, "ДИСПЕТЧЕР", o1(1.6, 3.6, -90, 6), 3, 0.7)
-- наверху: столовка бандитов и глухая комната пленного
furn(A, "Desk", o2(9.2, 4.6, 0)); furn(A, "Can", o2(8.2, 4.6, 0, 3.24), { solid = false }); furn(A, "Lantern", o2(10.4, 4.8, 0, 3.24), { solid = false }); put(A, "Chair", o2(12, 1.4, -100)); furn(A, "Mattress", o2(3, 6, 90), { solid = false }); furn(A, "Locker", o2(-7.6, 7.2, 180))
prop(A, "WoodCrate", o2(-11.4, 6.4, 6)); furn(A, "Mattress", o2(-10, -1.4, 90), { solid = false }); put(A, "Chair", o2(-4, 6, 130)); furn(A, "Lantern", o2(-3.4, -1.6, 0), { solid = false }); put(A, "PaperSpill", o2(-6, 4, 30))
-- батарея, к которой привязан пленный
for i = 0, 5 do part(A, o2(-12.75, 0.4 + i * 0.5, 0, 1.5), V3(0.5, 2.2, 0.36), M.Metal, C(158, 152, 134), false) end
rod(A, o2(-12.75, -0.4, 0, 0.6).Position, o2(-12.75, 7.8, 0, 0.6).Position, 0.2, M.Metal, C(140, 132, 114))
for _, q in { { 7, 1, 0.6, 9.2 }, { -6, 2, 0.5, 9.2 }, { 7, 1, 0.8, 19.6 }, { -6, 2, 0.5, 19.6 } } do
	local b = part(A, office * CF(q[1], q[4], q[2]), V3(1.4, 0.16, 1.4), M.Neon, C(236, 222, 190), false)
	b.Name, b.CastShadow = "Bulb", false
	light(b, WARM, q[3] * 1.4, 20, 0.5)
end

-- ============================================================ 5. КПП, навес и двор
local function hi(x: number, z: number, deg: number, y: number?): CFrame return hut * CF(x, 0.42 + (y or 0), z) * yaw(deg) end
furn(A, "Desk", hi(-0.6, 1.6, 180), { scale = 0.8 }); furn(A, "Lantern", hi(1, 1.6, 0, 2.6), { solid = false }); furn(A, "Locker", hi(-4, -2.2, 90), { scale = 0.9 })
local function si(x: number, z: number, deg: number): CFrame return shed * CF(x, 0.16, z) * yaw(deg) end
prop(A, "Truck", si(18, 1, 0), C(96, 102, 84)); place(A, "Bus", si(-9, 0.6, 90), { tint = { Metal = C(150, 128, 74) } })
prop(A, "Barrel", si(-23.6, -5, 0), C(120, 64, 48)); prop(A, "Barrel", si(-23.8, -2.4, 0), C(86, 96, 84)); furn(A, "Pallets", si(6.4, -4.4, 8)); prop(A, "WoodCrate", si(6.4, -4.4, 20) + V3(0, 0.7, 0))
prop(A, "Truck", at(230, -83.5, 4), C(88, 92, 86)); prop(A, "Car", at(290, -20, 70)); prop(A, "Car", at(228, -26, 24), C(110, 104, 92))
place(A, "TyrePile", at(219.5, -88, 0), { scale = 0.7 }); place(A, "CarStack", at(312, -80, 80), {}); place(A, "ConcreteRings", at(311, -90, 20), { scale = 0.7 }); place(A, "ScrapHeapB", at(222, -14, 40), { scale = 0.45 })
prop(A, "Transformer", at(316, -26, -90)); furn(A, "Spool", at(284, -34, 0)); furn(A, "Pallets", at(236, -60, 6)); prop(A, "ArmyCrate", at(243, -42, 24), C(92, 98, 76))
for _, q in { { 232, -45, 80 }, { 256, -60, 178 }, { 287, -54, 84 }, { 222, -36, 100 } } do furn(A, "Sandbags", at(q[1], q[2], q[3])) end
for i, q in { { 280, -92 }, { 316, -60 }, { 246, -12 } } do furn(A, "Rubble", at(q[1], q[2], i * 71), { scale = 0.7 }) end
for _, q in { { 234, -62, 0 }, { 293, -30, 180 } } do place(A, "Lamp", CF(q[1], PAD - 0.3, q[2]) * yaw(q[3]), {}) end
local fire = store.Retired.Campfire_BanditOutpost
do
	local c = fire:Clone()
	c:PivotTo(at(258, -45, 0))
	c:SetAttribute("RegionId", ID)
	c.Parent = H
end
for _, q in { { 258, -39.4, 2 }, { 252.4, -45, 88 }, { 263.6, -46, 80 } } do furn(A, "Log", at(q[1], q[2], q[3])) end
do -- указатель на развилке
	local g = at(140, -122, -45)
	for s = -1, 1, 2 do part(A, g * CF(s * 2.4, 2.6, 0), V3(0.35, 7, 0.35), M.Wood, C(110, 96, 78)) end
	local b = plate(A, "АВТОПАРК →", g * CF(0, 5.3, 0.28) * CFrame.Angles(0, 0, -0.04), 6, 1.2, C(148, 142, 118), C(44, 42, 36)); b.Material = M.WoodPlanks
	local w = plate(A, "НЕ ХОДИ. СТРЕЛЯЮТ", g * CF(0.2, 3.9, 0.28) * CFrame.Angles(0, 0, 0.03), 5.4, 0.8, C(148, 142, 118), C(140, 40, 32)); w.Material = M.WoodPlanks
end
-- сбор группы Волка на подступах: поваленные брёвна и ящик
for _, q in { { 176, -101, 40 }, { 171, -108, 110 } } do furn(A, "Log", at(q[1], q[2], q[3])) end
prop(A, "WoodCrate", at(181, -106, 20)); furn(A, "Sandbags", at(185, -93, 125))
do -- пятно от бочек у старой площадки не достаёт до новой дороги
	for _, z in game:GetService("CollectionService"):GetTagged("Zone_RadiationZone") do
		if z.Name == "RadZone_EasternBarrels" then z:SetAttribute("FalloffRadius", 8) end
	end
end
task.wait()

-- ============================================================ 6. Люди и метки
local function person(parent: Instance, look: string, name: string, cf: CFrame, attrs: { [string]: any }): Model
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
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
local function hub(x: number, z: number, fx: number, fz: number): CFrame -- место у костра лагеря, лицом к точке
	local p = V3(x, ground(x, z), z)
	return CFrame.lookAt(p, V3(fx, p.Y, fz))
end
-- пленный: сидит у батареи, после освобождения уходит к костру лагеря (CaptiveService)
person(H, "Drifter_Runner", "Captive_shustry", o2(-11.55, 1.8, -90), {
	GuestId = "guest_shustry", DisplayName = "Шустрый", Faction = "Drifters", RegionId = ID, Look = "Drifter_Runner", ZoneState = "Rest", ZoneAct = "Bound",
	QuestId = "wolf_motor_pool", TakeId = "take_captive_flash", FreeId = "free_captive", Garrison = ID, HomeAt = hub(8.2, 20.4, 4, 14), HomeAct = "Warm",
}):AddTag("Zone_Captive")
-- Волк у костра лагеря
local WOLF = "QuestGiver_giver_wolf"
local CH = CAMP.GameplayHooks
person(CH, "Drifter_Wolf", WOLF, hub(-2, 13.6, 4, 14), { GiverId = "giver_wolf", DisplayName = "Волк", Faction = "Drifters", RegionId = "drifters_camp" }):AddTag("Zone_QuestGiver")
for i, q in { { hub(-2, 13.6, 4, 14), "Warm", 26 }, { hub(-7.6, 12.6, -2, -20), "Think", 16 } } do
	mark(CH, "Zone_ActorPost", WOLF .. "_" .. i, q[1] * CF(0, 0.1, 0), V3(1, 0.2, 1), { Actor = WOLF, Order = i, Act = q[2], Stay = q[3] })
end
do
	local crate = store.Retired.Loot_vil_crate_bandit01:Clone()
	crate:SetAttribute("RegionId", ID)
	crate:PivotTo(o1(11.8, 6.2, -90))
	crate.Parent = H
end
copy(H, "Loot_vil_crate_hub01", "Loot_pool_store", gi(22, -9.4, 0), { ContainerId = "pool_store_01", RegionId = ID, Tier = 1, LootTable = "village_stash", DisplayName = "Ящик со склада" })
mark(H, "Zone_BlowoutShelter", "Shelter_PoolGarage", garage * CF(0, 7, 0), V3(58, 14, 22), { ShelterId = "shelter_east_autodepot", RegionId = ID, DisplayName = "Боксы автопарка" })
mark(H, "Zone_BlowoutShelter", "Shelter_PoolOffice", office * CF(0, 11, 0), V3(26, 21, 16), { ShelterId = "shelter_pool_office", RegionId = ID, DisplayName = "Диспетчерская" })
local function spawnAt(name: string, p: Vector3, attrs: { [string]: any })
	attrs.RegionId, attrs.RespawnSeconds, attrs.PatrolRouteId = ID, 900, ""
	mark(H, "Zone_NpcSpawn", name, CF(p + V3(0, 2, 0)), V3(2, 1, 2), attrs)
end
local function on(x: number, z: number): Vector3 return at(x, z, 0).Position end
local function bandits(id: string, p: Vector3, count: number, radius: number)
	spawnAt("NpcSpawn_" .. id, p, { SpawnId = id, Faction = "Scavengers", NpcArchetype = "bandit_scout", Count = count, PatrolRadius = radius, DangerTier = 1, GuardPost = "Post", Garrison = ID })
end
bandits("pool_gate_01", on(227, -52), 2, 7)
bandits("pool_yard_01", on(260, -50), 2, 9)
bandits("pool_garage_01", gi(6, 1, 0).Position, 1, 6)
bandits("pool_office_01", o1(-6, 1, 0).Position, 1, 5)
-- люди Волка: ждут на подступах, пока игрок с заданием не подойдёт (RallyRange), потом идут к воротам
local function friends(id: string, p: Vector3, count: number, kind: string, attrs: { [string]: any })
	for k, v in { SpawnId = id, Faction = "Drifters", NpcArchetype = kind, Count = count, PatrolRadius = 5, DangerTier = 0, ForQuest = "wolf_motor_pool", RallyRange = 26, RallyAt = on(234, -53), } :: { [string]: any } do attrs[k] = v end
	spawnAt("NpcSpawn_" .. id, p, attrs)
end
friends("pool_friend_lead", on(178, -98), 1, "veteran_drifter", { NpcName = "Петруха", RallyLine = "Петруха: «Меченый? Волк предупредил. Мы берём ворота, а ты заходи следом и держись стен»" })
friends("pool_friend_01", on(174, -104), 2, "rookie_drifter", {})
mark(H, "Zone_EventPoint", "EventPoint_ep_pool", CF(on(246, -54) + V3(0, 1, 0)), V3(2, 1, 2), { EventPointId = "ep_pool", RegionId = ID })
mark(WORLD.WorldMarkers, "Zone_RegionVolume", "Region_MotorPool", CF(268, 50, -52), V3(114, 100, 96), { RegionId = ID, DisplayName = "Автопарк", DangerTier = 1, AmbientProfile = "industrial", FogDensityBias = 0.06 })
task.wait()

-- ============================================================ 7. Зелень: двор зарастает, на месте старого здания снова лес
local count = 0
do
	local G = fresh(A, "Greenery")
	local DRY = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42) }
	for i = 1, 2000 do
		local x, z = rng:NextNumber(X0 + 6, X1 - 6), rng:NextNumber(Z0 + 6, Z1 - 4)
		local k, q, d = yard(x, z), lot(x, z), road(x, z)
		if k < 0.05 and q < 0.4 and d > 14 then continue end -- чужой лес не трогаем
		local y, mat = ground(x, z)
		local r = rng:NextNumber()
		if mat == M.Asphalt or d < 6.5 or (V3(x, 0, z) - V3(177, 0, -101)).Magnitude < 11 then continue end
		if r < (if q > 0.4 then 0.09 else 0.022) and k < 0.97 and free(x, y, z, 4) then
			local n = ({ "Birch1", "Birch2", "Birch3", "Pine1", "Pine2", "Dead1" })[rng:NextInteger(1, 6)]
			plant(G, n, x, z, rng:NextNumber(0.6, 1), rng, if n:find("Birch") then DRY[rng:NextInteger(1, 3)] else nil)
			count += 1
		elseif r > 0.22 and r < 0.32 and free(x, y, z, 2) then
			plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.1), rng, DRY[rng:NextInteger(1, 3)])
			count += 1
		elseif r > 0.32 and r < 0.75 and free(x, y + 0.6, z, 0.8) then
			plant(G, (if r < 0.56 then "Weed" else "Tuft") .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.3), rng, C(126, 112, 64))
			count += 1
		end
		if i % 60 == 0 then task.wait() end
	end
end
return ("Автопарк: растений %d, деталей %d"):format(count, #A:GetDescendants())
