-- ART:hamlet
-- Деревня кровососов севернее военной базы: избы, пожарище, сарай, водонапорная башня, погреб-логово.
-- Модели: scripts/blender/town.py -- hamlet. Запуск: Edit, текст world_kit.luau впереди. Можно повторять.
library(93816119494864, { "Hut", "Barn", "WaterTower" })
local ID = "bloodsucker_village"
local R = WORLD.Regions:FindFirstChild("Hamlet") or Instance.new("Folder")
R.Name = "Hamlet"
R.Parent = WORLD.Regions
local A, H = fresh(R, "Architecture"), fresh(R, "GameplayHooks")
local rng = Random.new(1957)
local Y = 11
local X0, X1, Z0, Z1, EDGE = -636, -496, -866, -728, 26
local STREET = { V3(-452, 0, -784), V3(-500, 0, -787), V3(-560, 0, -790), V3(-608, 0, -788) }

-- 1. Земля: низина ровняется, лес уходит с дворов и улицы
do
	local T = workspace.Terrain
	local function near(x: number, z: number): number
		local d = math.max(X0 - x, x - X1, Z0 - z, z - Z1, 0)
		local t = 1 - math.clamp(d / EDGE, 0, 1)
		return t * t * (3 - 2 * t)
	end
	local moved: { { any } } = {}
	local seen: { [Instance]: boolean } = {}
	for _, p in workspace:GetPartBoundsInBox(CF((X0 + X1) / 2, 40, (Z0 + Z1) / 2), V3(X1 - X0 + EDGE * 4, 160, Z1 - Z0 + EDGE * 2)) do
		local m = p:FindFirstAncestorOfClass("Model")
		if m and ASSETS.Vegetation:FindFirstChild(m.Name) and not seen[m] then
			seen[m] = true
			local at = m:GetPivot().Position
			local w = near(at.X, at.Z)
			if w >= 1 or (at.X > X1 and at.X < -440 and math.abs(at.Z + 785) < 13) then
				m:Destroy()
			elseif w > 0 then
				table.insert(moved, { m, at.X, at.Z, (ground(at.X, at.Z)) })
			end
		end
	end
	local r = Region3.new(V3(X0 - 28, -8, Z0 - 28), V3(X1 + 28, 60, Z1 + 28)):ExpandToGrid(4)
	local lo = r.CFrame.Position - r.Size / 2
	local mm, oo = T:ReadVoxels(r, 4)
	for x = 1, #mm do
		for z = 1, #mm[1][1] do
			local wx, wz = lo.X + x * 4 - 2, lo.Z + z * 4 - 2
			local w = near(wx, wz)
			if w > 0 then
				local was, top = ground(wx, wz)
				local want = Y + math.noise(wx / 26, wz / 26, 3) * 0.7
				local h = was + (want - was) * w - 2 -- полный воксель под пустым рисуется на 2 выше своей границы
				if top == M.Air then top = M.Grass end
				for y = 1, #mm[1] do
					local occ = math.clamp((h - (lo.Y + (y - 1) * 4)) / 4, 0, 1)
					if occ > 0 then
						if mm[x][y][z] == M.Air or mm[x][y][z] == M.Water then mm[x][y][z] = top end
					else
						mm[x][y][z] = M.Air
					end
					oo[x][y][z] = occ
				end
			end
		end
	end
	T:WriteVoxels(r, 4, mm, oo)
	paint(STREET, 11, M.Ground)
	paint({ V3(-590, 0, -789), V3(-604, 0, -768), V3(-606, 0, -752) }, 7, M.Ground)
	paint({ V3(-538, 0, -792), V3(-541, 0, -826) }, 6, M.Mud)
	paint({ V3(-600, 0, -816), V3(-576, 0, -830) }, 20, M.LeafyGrass)
	for _, q in moved do
		local dy = ground(q[2], q[3]) - q[4]
		if math.abs(dy) > 0.05 then q[1]:PivotTo(q[1]:GetPivot() + V3(0, dy, 0)) end
	end
end
task.wait()

-- 2. Постройки. Фасад смотрит в +Z.
local TIN, MOSS, RUSTY = C(112, 116, 110), C(98, 104, 88), C(122, 92, 74)
local function at(x: number, z: number, deg: number): CFrame return CF(x, ground(x, z), z) * yaw(deg) end
local whole = at(-514, -816, 3)
local fallen = at(-556, -819, -4)
local burnt = at(-592, -819, 5)
local holed = at(-528, -757, 176)
local green = at(-570, -756, 184)
local barn = at(-630, -790, 90)
local tower = at(-606, -740, 180)
local cellar = at(-541, -850, 0)
do
	local function house(item: string, cf: CFrame, wood: Color3, trim: Color3, tin: Color3): Model
		return place(A, item, cf, { far = true, see = true, tint = { Wood = wood, Plaster = trim, Metal = tin, WoodPlanks = C(98, 84, 68), Slate = C(34, 31, 29) } })
	end
	house("HutWhole", whole, C(104, 98, 84), C(140, 158, 156), TIN)
	house("HutFallen", fallen, C(92, 84, 72), C(152, 146, 124), MOSS)
	house("HutHoled", holed, C(108, 92, 72), C(118, 142, 146), RUSTY)
	house("HutWhole", green, C(84, 100, 84), C(166, 160, 138), MOSS)
	place(A, "Burnt", burnt, { tint = { Wood = C(30, 27, 25), Plaster = C(96, 90, 82), Slate = C(38, 35, 33) } })
	place(A, "Barn", barn, { far = true, tint = { WoodPlanks = C(94, 84, 72), Wood = C(86, 76, 64), Metal = RUSTY } })
	place(A, "WaterTower", tower, { far = true, tint = { Metal = C(136, 128, 114), CorrodedMetal = C(120, 78, 58) } })
	place(A, "Cellar", cellar, { tint = { Ground = C(84, 78, 58), WoodPlanks = C(88, 74, 58) } })
	place(A, "Cart", at(-577, -781, 62))
	place(A, "WarnSign", at(-480, -774, 84), { tint = { Plaster = C(176, 60, 46), WoodPlanks = C(122, 108, 88) } })
	-- лестница на башню: сами перекладины не держат, лезут по невидимой опоре
	local climb = Instance.new("TrussPart")
	climb.Name = "LadderClimb"
	climb.Anchored, climb.Transparency, climb.CastShadow = true, 1, false
	climb.Size = V3(2, 34, 2)
	climb.CFrame = tower * CF(0, 17, 3.3)
	climb.Parent = A
end
task.wait()

-- 3. Дворы и внутренности
do
	local VK = PROPS.Village
	local function yard(id: string, cf: CFrame, stops: { { number } }?, tint: Color3?)
		local m = Instance.new("Model")
		m.Name = id
		for _, p in VK[id]:GetChildren() do
			local c = p:Clone()
			c.CFrame = cf * CF(p.Position)
			c.CastShadow = c.Size.Magnitude > 2.4
			local sa = c:FindFirstChildOfClass("SurfaceAppearance")
			if tint and sa then sa.Color = tint end
			c.Parent = m
		end
		for _, b in stops or {} do
			local p = part(m, cf * CF(b[1], b[2], b[3]), V3(b[4], b[5], b[6]), M.Wood, C(100, 90, 80), true)
			p.Name, p.Transparency, p.CastShadow = "Solid", 1, false
		end
		m.WorldPivot = cf
		m.Parent = A
	end
	local GREY = C(170, 166, 156)
	-- штакетник вдоль улицы, с дырами
	local function fence(x0: number, z0: number, x1: number, z1: number, gaps: { number })
		local d = V3(x1 - x0, 0, z1 - z0)
		local n = math.floor(d.Magnitude / 7.8)
		local face = math.deg(math.atan2(-d.Z, d.X))
		for i = 0, n - 1 do
			if not table.find(gaps, i) and rng:NextNumber() < 0.88 then
				local x, z = x0 + d.X * (i + 0.5) / n, z0 + d.Z * (i + 0.5) / n
				local old = rng:NextNumber() < 0.7
				yard(if old then "PicketOld" else "Picket", CF(x, ground(x, z) - 0.15, z) * yaw(face) * CFrame.Angles(rng:NextNumber(-0.12, 0.2), 0, 0), { { 0, 1.9, 0, if old then 6.4 else 7.8, 3.8, 0.35 } }, GREY)
			end
		end
	end
	fence(-496, -798, -534, -799, { 2 })
	fence(-548, -800, -576, -801, { 1 })
	fence(-508, -776, -548, -777, { 2 })
	fence(-554, -777, -590, -775, { 1 })
	fence(-497, -800, -497, -838, {})
	fence(-505, -774, -506, -744, { 1 })
	yard("Outhouse", at(-503, -838, 20), { { 0, 3.8, -1.95, 3.9, 7.6, 0.2 }, { -1.95, 3.8, 0, 0.2, 7.6, 3.9 }, { 1.95, 3.8, 0, 0.2, 7.6, 3.9 } }, GREY)
	yard("Outhouse", at(-552, -741, 170), { { 0, 3.8, -1.95, 3.9, 7.6, 0.2 }, { -1.95, 3.8, 0, 0.2, 7.6, 3.9 }, { 1.95, 3.8, 0, 0.2, 7.6, 3.9 } }, GREY)
	yard("Woodpile", whole * CF(-13.4, 0, -4) * yaw(90), { { 0, 1.9, -1.05, 6.6, 3.8, 2.1 } }, GREY)
	-- колодец у улицы
	local wx, wz = -551, -780
	local well = PROPS.Camp_Well:Clone() :: Model
	well:PivotTo(CF(wx - 0.44, ground(wx, wz) + 4.48, wz - 0.46))
	for _, p in well:GetDescendants() do
		if p:IsA("BasePart") then p.Anchored, p.CanCollide = true, false end
	end
	well.Parent = A
	local stop = part(A, CF(wx, ground(wx, wz) + 1.75, wz), V3(4.7, 3.5, 4.7), M.Wood, C(90, 80, 70), true)
	stop.Name, stop.Transparency, stop.CastShadow = "Solid", 1, false
	-- столбы без проводов
	for i, q in { { -478, -797, 0.05 }, { -544, -796, -0.09 }, { -598, -779, 0.14 } } do
		local g = CF(q[1], ground(q[1], q[2]) - 1, q[2]) * yaw(90) * CFrame.Angles(q[3], 0, q[3] / 2)
		local p = part(A, g * CF(0, 10.5, 0), V3(0.95, 21, 0.95), M.Wood, C(74, 62, 50), true)
		p.Name = "Pole" .. i
		furn(A, "PoleTop", g * CF(0, 19.4, 0), { solid = false })
	end
	-- избы изнутри: пол на 1.1
	local F = 1.1
	furn(A, "Bed", whole * CF(9.4, F, -5) * yaw(90))
	furn(A, "Papers", whole * CF(4, F, 2), { solid = false })
	yard("Buffet", whole * CF(-3, F, -8.2) * yaw(0), { { 0, 3.2, 0.7, 4, 6.4, 1.5 } }, GREY)
	yard("Stool", whole * CF(4.6, F, -1), nil, GREY)
	furn(A, "Mattress", holed * CF(-7, F, -4) * yaw(14), { solid = false })
	furn(A, "Rubble", holed * CF(2, F, 0) * yaw(60), { scale = 0.6, solid = false })
	furn(A, "Rubble", fallen * CF(6, F, -1) * yaw(20), { scale = 0.9, solid = false })
	furn(A, "Bed", green * CF(9.4, F, -5) * yaw(90))
	furn(A, "Desk", green * CF(1, F, -6.4))
	furn(A, "Can", green * CF(5, F, 1), { solid = false })
	furn(A, "Pallets", barn * CF(11, 0.1, -5) * yaw(12))
	furn(A, "Log", barn * CF(5, 0.1, -7) * yaw(84))
	prop(A, "Barrel", barn * CF(14, 0, 3))
	prop(A, "Barrel", barn * CF(15.4, 0, 0.6))
	prop(A, "WoodCrate", barn * CF(-14, 0, -7) * yaw(20))
	-- лежбища
	place(A, "Bones", cellar * CF(-2.4, 0.2, -8) * yaw(30))
	place(A, "Bones", cellar * CF(2.6, 0.2, 0) * yaw(200), { scale = 0.8 })
	place(A, "Bones", barn * CF(-8, 0.1, -4) * yaw(110))
	furn(A, "Mattress", cellar * CF(2.4, 0.2, -8.4) * yaw(86), { solid = false })
	prop(A, "Backpack", cellar * CF(-3.6, 0.2, 3) * yaw(50), nil, false)
	prop(A, "GasMask", cellar * CF(-2.4, 0.2, 4.4) * yaw(10), nil, false)
	furn(A, "Lantern", cellar * CF(3.8, 0.2, -4), { solid = false })
end
task.wait()

-- 4. Метки
copy(H, "Loot_for_cabin_crate", "Loot_hamlet_house_01", whole * CF(10, 1.1, 4) * yaw(-90), { ContainerId = "hamlet_house_01", RegionId = ID, Tier = 3, LootTable = "forest_hunter", DisplayName = "Сундук в избе", RespawnSeconds = 1200 })
copy(H, "Loot_mil_armory_01", "Loot_hamlet_lair_01", cellar * CF(0, 0.2, -11), { ContainerId = "hamlet_lair_01", RegionId = ID, Tier = 4, LootTable = "hamlet_lair", DisplayName = "Ящик пропавшего отряда", RespawnSeconds = 1800 })
copy(H, "Loot_for_stash_ravine", "Loot_hamlet_stash_tower", tower * CF(3.6, 34.1, -3.6), { ContainerId = "hamlet_stash_tower", RegionId = ID, Tier = 4, LootTable = "hamlet_tower", DisplayName = "Схрон на водонапорной башне", RespawnSeconds = 1800 })
mark(H, "Zone_BlowoutShelter", "Shelter_HamletCellar", cellar * CF(0, 4.6, 0), V3(10, 9, 23), { ShelterId = "shelter_hamlet_cellar", RegionId = ID, DisplayName = "Погреб" })
for _, q in {
	{ "Cellar", cellar * CF(0, 2.4, -2), 4 }, { "Barn", barn * CF(2, 2.4, 0), 50 }, -- двое: втроём они сбегались разом и не давали уйти
} do
	mark(H, "Zone_MutantSpawn", "MutantSpawn_Hamlet" .. q[1], q[2], V3(2, 1, 2), {
		SpawnId = "hamlet_shade_" .. q[1]:lower(), RegionId = ID, MutantType = "Shade", Count = 1, RespawnSeconds = 1200, TerritoryRadius = q[3], DangerTier = 4,
	})
end
do
	local x, z = -604, -850
	local y = ground(x, z)
	copy(H, "Anomaly_for_vortex_01", "Anomaly_hamlet_vortex_01", CF(x, y + 2.2, z), { AnomalyId = "hamlet_vortex_01", RegionId = ID })
	copy(H, "ArtifactSpawn_for_vortex_01", "ArtifactSpawn_hamlet_vortex_01", CF(x + 4, y + 2.2, z + 3), { SpawnId = "art_hamlet_vortex_01", RegionId = ID })
end
mark(WORLD.WorldMarkers, "Zone_RegionVolume", "Region_BloodsuckerVillage", CF(-560, 70, -796), V3(200, 150, 190), {
	RegionId = ID, DisplayName = "Деревня кровососов", DangerTier = 4, AmbientProfile = "forest", FogDensityBias = 0.25,
})
task.wait()

-- 5. Бурьян, сухие яблони, подлесок
local count = 0
do
	local G = fresh(A, "Greenery")
	local DRY = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42) }
	local function street(x: number, z: number): boolean
		local q = barn:PointToObjectSpace(V3(x, Y, z)) -- у сарая крыша без упоров
		return (x > -612 and math.abs(z + 787) < 7) or (math.abs(q.X) < 19 and math.abs(q.Z) < 12)
	end
	for i = 1, 620 do
		local x, z = rng:NextNumber(X0 - 6, X1 + 6), rng:NextNumber(Z0 - 4, Z1 + 4)
		local y, mat = ground(x, z)
		local r = rng:NextNumber()
		if not street(x, z) then
			if r < 0.05 and free(x, y, z, 5) then
				local n = ({ "Dead1", "Dead2", "Dead3", "Birch2", "Poplar2" })[rng:NextInteger(1, 5)]
				plant(G, n, x, z, rng:NextNumber(0.5, 0.95), rng, if n == "Birch2" then DRY[rng:NextInteger(1, 3)] else nil)
				count += 1
			elseif r < 0.16 and free(x, y, z, 2) then
				plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.2), rng, DRY[rng:NextInteger(1, 3)])
				count += 1
			elseif r < 0.5 and free(x, y + 0.6, z, 1) then
				plant(G, "Weed" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.7, 1.25), rng)
				count += 1
			elseif r >= 0.5 and mat ~= M.Mud and free(x, y + 0.6, z, 0.6) then
				plant(G, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.3), rng, C(112, 104, 62))
				count += 1
			end
		end
		if i % 60 == 0 then task.wait() end
	end
end
return "Деревня: растений " .. count .. ", деталей " .. #A:GetDescendants()
