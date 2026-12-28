-- ART:plant
-- Завод: цех с насосной ямой и балконом, трёхэтажная контора с выходом на крышу, кирпичная пристройка, белёный склад,
-- водонапорная башня, башенный кран, бензовоз, трубы. Трое ворот: юг (Перекрёсток), запад (Припять), восток (Тёмная долина).
-- Модели: scripts/blender/town.py -- plant. Запуск: Edit, world_kit.luau и lab_kit.luau впереди. Можно повторять.
-- Рельеф начинается со снимка (ZoneWorldAssets.PlantBefore), прежний цех лежит в ZoneWorldAssets.Retired. Дымовые трубы и лагерь «Свободы» прежние.
library(132320375619297, {})
local T = workspace.Terrain
local PLANT = WORLD.Regions.AbandonedFactory
local store = game.ServerStorage.ZoneWorldAssets
local rng = Random.new(1974)
local H = PLANT.GameplayHooks
for _, n in { "FactoryTurbineHall", "Transformer_0", "Transformer_1", "Transformer_2" } do
	local old = PLANT.Architecture:FindFirstChild(n)
	if old then old.Parent = store.Retired end
end
local A = fresh(PLANT.Architecture, "Plant")
local PAD = 18
local FX0, FX1, FZ0, FZ1 = 352, 532, -722, -562 -- забор
local X0, X1, Y0, Y1, Z0, Z1 = 320, 560, -8, 72, -752, -536 -- кратно 4

-- ============================================================ 1. Рельеф
local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
local saved = store:FindFirstChild("PlantBefore")
if saved then
	T:PasteRegion(saved, corner, true)
	task.wait(3)
else
	saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
	saved.Name = "PlantBefore"
	saved.Parent = store
end
for _, d in WORLD.Roadside.Details:GetChildren() do -- столбы, провода и камни внутри забора
	local p = d:GetPivot().Position
	if p.X > FX0 - 4 and p.X < FX1 + 4 and p.Z > FZ0 - 4 and p.Z < FZ1 + 4 then d.Parent = store.Retired end
end
local STREETS = { -- x0, x1, z0, z1
	{ 394, 410, -616, -556 }, -- от южных ворот
	{ 378, 504, -620, -605 }, -- перед цехом
	{ 378, 392, -700, -605 }, -- вдоль цеха
	{ 346, 392, -698, -684 }, -- к западным воротам
	{ 488, 504, -648, -580 }, -- вдоль конторы
	{ 488, 542, -648, -633 }, -- к восточным воротам
}
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function inside(x: number, z: number, grow: number): boolean
	for _, s in STREETS do
		if x > s[1] - grow and x < s[2] + grow and z > s[3] - grow and z < s[4] + grow then return true end
	end
	return false
end
local function beyond(x: number, z: number): number return math.max(FX0 - 4 - x, x - FX1 - 3, FZ0 - 4 - z, z - FZ1 - 3, 0) end
sculpt(X0 + 8, X1 - 8, Z0 + 8, Z1 - 8, function(x, z, was)
	local out = beyond(x, z)
	if out <= 0 then
		local yard = x > 390 and x < 506 and z > -622 and z < -564
		local mat = if inside(x, z, 1.5) then M.Asphalt
			elseif yard and math.noise(x / 13, z / 13, 2) > -0.18 then M.Concrete
			elseif math.noise(x / 12, z / 12, 9) > 0.15 then M.Ground
			elseif math.noise(x / 9, z / 9, 5) > 0.05 then M.LeafyGrass
			else M.Grass
		return PAD, mat
	elseif out < 14 then
		local mat: Enum.Material? = if ground(x, z) and select(2, ground(x, z)) == M.Concrete then M.Grass else nil
		return PAD + (was - PAD) * smooth(out / 14), mat
	end
	return was, if select(2, ground(x, z)) == M.Concrete then M.Grass else nil
end, function(x, z) return beyond(x, z) > 0 and not (x > FX1 and z > -652 and z < -629) end)
task.wait()
T:FillBlock(CF(440 - 26, PAD - 5.4, -644 + 2.5), V3(24, 9, 21), M.Air) -- насосная яма
paint({ V3(402, 0, -558), V3(401, 0, -546), V3(401, 0, -530) }, 13, M.Asphalt)
paint({ V3(350, 0, -691), V3(343, 0, -702), V3(340, 0, -722) }, 12, M.Asphalt)
paint({ V3(538, 0, -640), V3(556, 0, -640), V3(574, 0, -639), V3(592, 0, -634) }, 12, M.Asphalt)
task.wait(2)

-- ============================================================ 2. Забор и ворота
local W = fresh(A, "Fence")
local SLAB = { Concrete = C(142, 142, 136) }
local function fence(x: number, z: number, deg: number) place(W, "HubFence", CF(x, math.min(ground(x, z), PAD + 0.2) - 0.1, z) * yaw(deg), { tint = SLAB }) end
for i = 0, 17 do
	if i ~= 4 and i ~= 5 then fence(FX0 + 5 + i * 10, FZ1, 0) end
	if i ~= 12 then fence(FX0 + 5 + i * 10, FZ0, 0) end -- один пролёт выбит
end
for i = 0, 15 do
	local z = FZ0 + 5 + i * 10
	if not (z > -701 and z < -682) then fence(FX0, z, 90) end
	if not (z > -652 and z < -629) then fence(FX1, z, 90) end
end
local POST = { Plaster = C(150, 146, 134), Concrete = C(128, 126, 118), CorrodedMetal = C(104, 72, 52) }
for _, q in { { 392, FZ1 }, { 412, FZ1 }, { FX0, -702 }, { FX0, -682 }, { FX1, -652 }, { FX1, -632 } } do place(W, "BasePost", CF(q[1], PAD - 0.4, q[2]), { tint = POST }) end

-- ============================================================ 3. Постройки
local PALE = { Concrete = C(138, 134, 124), Plaster = C(168, 164, 152), Brick = C(146, 104, 84), CorrodedMetal = C(110, 76, 56), Metal = C(134, 134, 128), Slate = C(38, 38, 36), Plastic = C(74, 112, 92), Limestone = C(168, 162, 150), DiamondPlate = C(104, 104, 98), Rubber = C(36, 36, 34), WoodPlanks = C(92, 76, 60), Glass = C(52, 60, 62) }
local BIG = { see = true, far = true, tint = PALE }
local hall = CF(440, PAD, -644)
place(A, "PlantHall", hall, BIG)
local office = CF(516, PAD, -596) * yaw(-90)
place(A, "PlantOffice", office, BIG)
local annex = CF(466, PAD, -573) * yaw(180)
place(A, "PlantAnnex", annex, { see = true, far = true, tint = { Limestone = C(120, 92, 78), Concrete = C(132, 126, 114), Plaster = C(150, 144, 128), Brick = C(146, 104, 84), Metal = C(116, 120, 118), CorrodedMetal = C(110, 76, 56), Slate = C(38, 38, 36) } })
local depot = CF(362, PAD, -618) * yaw(90)
place(A, "PlantStore", depot, { see = true, far = true, tint = { Limestone = C(166, 162, 150), Concrete = C(132, 128, 118), Plaster = C(150, 146, 132), Metal = C(112, 118, 118), CorrodedMetal = C(110, 76, 56), Slate = C(38, 38, 36) } })
place(A, "PlantWater", CF(420, PAD, -696), { far = true, tint = { Brick = C(150, 96, 74), Concrete = C(142, 132, 114), CorrodedMetal = C(104, 70, 52), Metal = C(120, 118, 108), Slate = C(30, 30, 28), Limestone = C(126, 92, 76) } })
place(A, "PlantCrane", CF(452, PAD, -594) * yaw(-90), { far = true, tint = { Metal = C(138, 128, 98), CorrodedMetal = C(112, 76, 54), Plastic = C(172, 138, 54), Concrete = C(132, 128, 118), WoodPlanks = C(92, 76, 60), Slate = C(34, 34, 32), Rubber = C(36, 36, 34), Glass = C(52, 60, 62) } })
place(A, "PlantTanker", CF(420, PAD, -580) * yaw(12), { far = true, tint = { Metal = C(104, 116, 94), Plastic = C(178, 146, 56), CorrodedMetal = C(98, 68, 52), Rubber = C(32, 32, 32), Glass = C(48, 56, 58), Slate = C(26, 26, 26) } })
place(A, "PlantTank", CF(374, ground(374, -546) - 0.2, -546) * yaw(16), { far = true, tint = { CorrodedMetal = C(112, 74, 56), Metal = C(98, 78, 64) } })
place(A, "PlantCab", CF(428, ground(428, -547) - 0.3, -547) * yaw(-64) * CFrame.Angles(0.03, 0, 0.05), { tint = { Metal = C(124, 128, 112), CorrodedMetal = C(112, 72, 52), Glass = C(48, 56, 58), Slate = C(26, 26, 26) } })
for _, n in { "PlantCab", "PlantTanker" } do -- стекло наклонено к небу и слепит
	for _, d in A:FindFirstChild(n):GetDescendants() do
		if d.Name == "Glass" then d.Material, d.Reflectance, d.Color = M.SmoothPlastic, 0.05, C(34, 40, 42) end
	end
end
local PIPE = { Concrete = C(150, 146, 136) }
place(A, "PlantPipe", CF(436, PAD, -574) * yaw(72), { tint = PIPE })
place(A, "PlantPipe", CF(444, PAD, -712) * yaw(84), { tint = PIPE })
place(A, "PlantStack", CF(470, PAD, -704) * yaw(80), { tint = { CorrodedMetal = C(100, 72, 58), WoodPlanks = C(92, 76, 60), Metal = C(110, 104, 94) } })
place(A, "PlantStack", CF(398, PAD, -690) * yaw(4), { tint = { CorrodedMetal = C(84, 74, 66), WoodPlanks = C(92, 76, 60), Metal = C(110, 104, 94) } })
for i = 0, 2 do prop(A, "Transformer", CF(359.6, PAD, -650 - i * 11) * yaw(90)) end

-- ============================================================ 4. Двор
local Y = fresh(A, "Yard")
furn(Y, "Spool", CF(484, PAD, -586))
furn(Y, "Spool", CF(481, PAD, -580.6) * yaw(40))
furn(Y, "Pallets", CF(414, PAD, -601) * yaw(12))
furn(Y, "Pallets", CF(376, PAD, -576) * yaw(80))
furn(Y, "Rubble", CF(505, PAD - 0.2, -652), { scale = 1.1, solid = false })
furn(Y, "Rubble", CF(476, PAD - 0.2, -716), { scale = 1.4, solid = false })
furn(Y, "WellCrib", CF(386, PAD, -712))
for _, q in { { "Barrel", 487, -583, 0 }, { "Barrel", 485.4, -627, 0 }, { "Barrel", 488, -625.4, 0 }, { "WoodCrate", 372, -590, 20 }, { "WoodCrate", 371, -586, 50 }, { "WoodCrateIron", 446, -583, 14 }, { "Barrel", 395, -640, 0 }, { "Barrel", 372.4, -640, 0 } } do prop(Y, q[1], CF(q[2] :: any, PAD, q[3] :: any) * yaw(q[4] :: any)) end
do -- старый указатель долины стоял на месте конторы: теперь за восточными воротами
	local sign = WORLD.Regions.DarkValley.Architecture:FindFirstChild("KolhozSign")
	if sign then sign:PivotTo(CF(556, ground(556, -626), -626) * sign:GetPivot().Rotation) end
end
-- ============================================================ 5. Внутри
local I = fresh(A, "Inside")
local function at(base: CFrame, x: number, y: number, z: number): CFrame return base * CF(x, y, z) end
do -- цех
	local F = 0.5
	furn(I, "Turbine", at(hall, 4, F, -1) * yaw(90))
	furn(I, "Turbine", at(hall, 30, F, -1) * yaw(90))
	furn(I, "Relay", at(hall, 42.6, F, 1) * yaw(-90))
	furn(I, "Relay", at(hall, 42.6, F, 8) * yaw(-90))
	furn(I, "Cabinet", at(hall, 36, F, 19.4) * yaw(180))
	furn(I, "Locker", at(hall, 4, F, 19.8) * yaw(180))
	furn(I, "Locker", at(hall, 7, F, 19.8) * yaw(180))
	furn(I, "Desk", at(hall, -6, F, 17) * yaw(180))
	furn(I, "Rack", at(hall, -34, F, -18.6))
	furn(I, "Pallets", at(hall, 14, F, -8) * yaw(10))
	furn(I, "Rubble", at(hall, 24, F - 0.1, 8), { solid = false, scale = 0.9 })
	furn(I, "Rubble", at(hall, -40, F - 0.1, 16), { solid = false, scale = 0.7 })
	for _, q in { { -8, -19, 0, 0 }, { -4, -19, 4, 0 }, { -6, -18.8, 0, 1 }, { 20, 17.4, 12, 0 }, { 33, -18, 80, 0 } } do prop(I, "ArmyCrate", at(hall, q[1], F + q[4] * 2, q[2]) * yaw(q[3])) end
	for _, q in { { -41, 12 }, { -41.6, 8.6 }, { 40, 14 } } do prop(I, "WoodCrateIron", at(hall, q[1], F, q[2]) * yaw(rng:NextNumber(0, 90))) end
	-- бочка с огнём: частицы и свет взяты у костра «Свободы»
	local fire = place(I, "PlantBarrel", at(hall, 0, F, 11), { tint = { CorrodedMetal = C(92, 64, 50), Brick = C(120, 88, 74), Slate = C(26, 22, 20) } })
	local hot = part(fire, at(hall, 0, F + 2.9, 11), V3(1.6, 0.2, 1.6), M.Neon, C(255, 122, 46), false)
	for _, d in PLANT.FreedomHooks.Campfire_Freedom:GetDescendants() do
		if d:IsA("ParticleEmitter") then d:Clone().Parent = hot end
	end
	light(hot, C(255, 150, 70), 2.4, 30)
	-- лампы: по стене у ямы и под балконом
	for _, q in { { -26, -6.6 + 2, 6.6 } } do cage(I, hall.X + q[1], PAD + q[2] + 1, hall.Z + 12 - 0.1, 180, ORANGE, 1.7, 26) end
	for _, x in { -30, 16 } do cage(I, hall.X + x, PAD + 11, hall.Z - 20.8, 0, WARM, 1.5, 30) end
	cage(I, hall.X + 40, PAD + 11, hall.Z + 20.8, 180, WARM, 1.3, 28)
end
do -- контора: коридоры, кабинеты, красный уголок
	for q = 0, 2 do
		local y = 0.8 + 11 * q
		local list = if q == 0 then { { "Desk", 0, -5, 0 }, { "Cabinet", -26, -4, 90 }, { "Cabinet", -26, 1, 90 }, { "Rack", -14, -7.6, 0 }, { "Mailboxes", 12, -8.6, 0 }, { "Desk", -20, 5.6, 180 } }
			elseif q == 1 then { { "Desk", -20, 0, 0 }, { "Desk", -14, 5, 180 }, { "Desk", 2, -4, 0 }, { "Cabinet", -26, 6, 90 }, { "Locker", 12, -8.4, 0 }, { "Locker", 9, -8.4, 0 }, { "Cabinet", 0, 8, 180 } }
			else { { "Bed", -24, -5, 0 }, { "Bed", -18, -5, 0 }, { "Desk", -14, 6, 180 }, { "Rack", 4, -7.6, 0 }, { "Spool", 6, 3, 0 } }
		for _, f in list do furn(I, f[1], at(office, f[2], y, f[3]) * yaw(f[4])) end
		furn(I, "Rubble", at(office, rng:NextNumber(-6, 10), y - 0.1, rng:NextNumber(0, 5)), { solid = false, scale = 0.6 })
		put(I, "PaperSpill", at(office, rng:NextNumber(-22, 8), y + 0.02, rng:NextNumber(-3, 5)))
		local a, b = at(office, -18, y + 10.2, 0), at(office, 6, y + 10.2, 0)
		tube(I, a.X, a.Y, a.Z, COLD, 1.1, 26, 90, q == 1)
		tube(I, b.X, b.Y, b.Z, COLD, 1.1, 26, 90, q == 2)
		local s = at(office, 26.4, y + 7.6, 6.6)
		cage(I, s.X, s.Y, s.Z, 180, WARM, 1.1, 18)
	end
	plate(I, "ПРОХОДНАЯ", at(office, 16.4, 6.6, -2) * yaw(-90), 3.6, 0.9)
	prop(I, "Armchair", at(office, 0, 0.8, 1) * yaw(170))
end
do -- пристройка и склад
	for _, q in { { "Rack", -14, 5.6, 180 }, { "Rack", 0, 5.6, 180 }, { "Desk", 11, 0, 90 }, { "Pallets", -4, -3, 20 } } do furn(I, q[1], at(annex, q[2], 0.5, q[3]) * yaw(q[4])) end
	local p = at(annex, 2, 10.6, 0)
	tube(I, p.X, p.Y, p.Z, WARM, 1.2, 24)
	for _, q in { { "Pallets", -14, 0, 8 }, { "Rack", -2, -4.6, 0 }, { "Rack", 8, -4.6, 0 }, { "Bed", 19, -3, 90 }, { "Locker", 13, -5, 0 }, { "Spool", -22, -3, 0 } } do furn(I, q[1], at(depot, q[2], 0.5, q[3]) * yaw(q[4])) end
	for _, x in { -14, 12 } do local s = at(depot, x, 10, 0) tube(I, s.X, s.Y, s.Z, WARM, 1.1, 24, 90) end
end
for _, q in { { 417, -567 }, { 486, -604 }, { 393, -700 } } do place(Y, "BaseLamp", CF(q[1], PAD, q[2]) * yaw(rng:NextInteger(0, 3) * 45), { far = true, tint = { Metal = C(120, 122, 116), CorrodedMetal = C(110, 80, 60), Concrete = C(150, 146, 136) } }) end

-- ============================================================ 6. Метки игры
do
	local function move(name: string, x: number, y: number, z: number)
		local h = H[name]
		h:PivotTo(CF(x, y, z) * h:GetPivot().Rotation)
	end
	move("Portal_FactoryToLab", 497, 20.4, -661) -- люк снаружи, с восточной стороны цеха
	move("Quest_fac_lab_keycard", 460, 32.2, -659.5)
	move("Loot_fac_catwalk_crate", 416, 31.9, -661) -- к стене, чтобы по балкону можно было пройти
	move("Loot_fac_turbine_crate", 452, 18.5, -628)
	move("Loot_fac_stash_trans", 355.4, 18, -661)
	move("Anomaly_fac_electro_01", 371, 20.2, -653)
	move("Anomaly_fac_electro_02", 371, 20.2, -670)
	move("Anomaly_fac_burner_01", 446, 20.2, -692)
	move("MutantSpawn_FactoryCrawlers", 460, 20.5, -684)
	move("NpcSpawn_FactoryBandits", 440, 20.5, -612)
	H.ArtifactSpawn_fac_electro_01.Position = V3(374, 20.2, -650)
	H.ArtifactSpawn_fac_electro_02.Position = V3(374, 20.2, -667)
	H.RadZone_FactoryStacks.Size, H.RadZone_FactoryStacks.Position = V3(46, 26, 26), V3(500, 30, -690)
	H.RadZone_FactoryStacks:SetAttribute("FalloffRadius", 8)
	H.Shelter_FactoryHall.Size, H.Shelter_FactoryHall.Position = V3(88, 34, 42), V3(440, 27, -644)
end

-- ============================================================ 7. Зелень
do
	local V = fresh(A, "Plants")
	for _, q in { { 386, -572 }, { 372, -712 }, { 408, -712 }, { 500, -572 + 2 }, { 402, -676 }, { 492, -714 }, { 520, -664 }, { 522, -706 }, { 430, -676 }, { 392, -548 }, { 358, -580 }, { 416, -548 } } do
		if not inside(q[1], q[2], 1) and free(q[1], ground(q[1], q[2]), q[2], 1.4) then plant(V, "Poplar" .. rng:NextInteger(1, 2), q[1], q[2], rng:NextNumber(0.9, 1.25), rng) end
	end
	plant(V, "Pine1", 376, -566.5, 0.8, rng)
	local n = 0
	for _ = 1, 900 do
		local x, z = rng:NextNumber(FX0 + 3, FX1 - 3), rng:NextNumber(FZ0 + 3, FZ1 - 3)
		local _, mat = ground(x, z)
		if mat ~= M.Asphalt and mat ~= M.Concrete and math.noise(x / 17, z / 17, 3) > -0.1 and free(x, PAD, z, 0.8) then
			plant(V, ({ "Tuft1", "Tuft2", "Weed1", "Weed2", "Tuft1", "Bush1" })[rng:NextInteger(1, 6)], x, z, rng:NextNumber(0.7, 1.25), rng)
			n += 1
			if n % 50 == 0 then task.wait() end
			if n > 240 then break end
		end
	end
end
return ("Завод: %d деталей"):format(#A:GetDescendants())
