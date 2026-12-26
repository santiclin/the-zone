-- ART:stadium
-- Стадион «Авангард» за универмагом: чаша, трибуна с раздевалками, тайник, охрана.
-- Модели: scripts/blender/town.py -- stadium. Запуск: Edit, текст world_kit.luau впереди. Можно повторять.
local ASSET = 111178469846114 -- id модели town_stadium
local R = WORLD.Regions.ResidentialDistrict
local H = R.GameplayHooks
local rng = Random.new(1986)
local Y = 12
local X0, X1, Z0, Z1, EDGE = 466, 610, -1238, -1078, 22

-- 0. Сетки в библиотеку
do
	local model = game:GetService("InsertService"):LoadAsset(ASSET)
	for _, p in model:GetDescendants() do
		if p:IsA("MeshPart") and CEN[p.Name] then
			local old = town:FindFirstChild(p.Name)
			if old then old:Destroy() end
			local c = p:Clone()
			c:ClearAllChildren()
			c.PivotOffset = CFrame.identity
			c.CFrame = CF(CEN[p.Name]) * CFrame.Angles(0, math.pi, 0)
			c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, false, false, false
			c.CollisionFidelity = Enum.CollisionFidelity.Box
			if p.Name == "Stand__Metal" or p.Name:find("^FloodMast") then c.RenderFidelity = Enum.RenderFidelity.Precise end -- упрощённая сетка теряет листы навеса
			c.Parent = town
		end
	end
end

local A = fresh(R.Architecture.Town, "Stadium")

-- 1. Земля: площадка на Y, склоны сглажены. Растения на площадке убираются, на склонах садятся на новую землю.
do
	local T = workspace.Terrain
	local function near(x: number, z: number): number -- 1 на площадке, 0 за склоном
		local d = math.max(X0 - x, x - X1, Z0 - z, z - Z1, 0)
		local t = 1 - math.clamp(d / EDGE, 0, 1)
		return t * t * (3 - 2 * t)
	end
	local moved: { { any } } = {}
	local seen: { [Instance]: boolean } = {}
	for _, p in workspace:GetPartBoundsInBox(CF((X0 + X1) / 2, 40, (Z0 + Z1) / 2), V3(X1 - X0 + EDGE * 4, 160, Z1 - Z0 + EDGE * 4)) do
		local m = p:FindFirstAncestorOfClass("Model")
		if m and p.Name == "Trunk" and not seen[m] then
			seen[m] = true
			local at = p.Position
			local w = near(at.X, at.Z)
			local gate = at.X > 512 and at.X < 578 and at.Z > -1080 and at.Z < -1040
			local road = at.X > 440 and at.X < 560 and math.abs(at.Z + 1068) < 12
			if w >= 1 or gate or road then
				m:Destroy()
			elseif w > 0 then
				table.insert(moved, { m, at.X, at.Z, (ground(at.X, at.Z)) })
			end
		end
	end
	local r = Region3.new(V3(X0 - 24, -8, Z0 - 24), V3(X1 + 24, 64, Z1 + 24)):ExpandToGrid(4)
	local lo = r.CFrame.Position - r.Size / 2
	local mm, oo = T:ReadVoxels(r, 4)
	for x = 1, #mm do
		for z = 1, #mm[1][1] do
			local wx, wz = lo.X + x * 4 - 2, lo.Z + z * 4 - 2
			local w = near(wx, wz)
			if w > 0 then
				local was, top = ground(wx, wz)
				local h = was + (Y - was) * w - 2 -- полный воксель под пустым рисуется на 2 выше своей границы
				if top == M.Air or top == M.Asphalt then top = M.Grass end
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
	-- поле, дорожка вокруг, двор
	local function cover(x0: number, x1: number, z0: number, z1: number, mat: Enum.Material)
		local q = Region3.new(V3(x0, Y - 8, z0), V3(x1, Y + 4, z1)):ExpandToGrid(4)
		local m2, o2 = T:ReadVoxels(q, 4)
		for x = 1, #m2 do
			for y = 1, #m2[1] do
				for z = 1, #m2[1][1] do
					if m2[x][y][z] ~= M.Air then m2[x][y][z] = mat end
				end
			end
		end
		T:WriteVoxels(q, 4, m2, o2)
	end
	cover(500, 592, -1224, -1096, M.Ground)
	cover(512, 580, -1212, -1108, M.LeafyGrass)
	cover(468, 476, -1216, -1100, M.Asphalt)
	paint({ V3(390, 0, -1092), V3(446, 0, -1076), V3(510, 0, -1064), V3(545, 0, -1072), V3(545, 0, -1100) }, 13, M.Asphalt)
	paint({ V3(545, 0, -1100), V3(500, 0, -1102), V3(472, 0, -1106) }, 9, M.Asphalt)
	for _, q in moved do
		local dy = ground(q[2], q[3]) - q[4]
		if math.abs(dy) > 0.05 then q[1]:PivotTo(q[1]:GetPivot() + V3(0, dy, 0)) end
	end
end
task.wait()

-- 2. Трибуна и раздевалки под ней
local c = CF(488, Y, -1160) * yaw(90)
do
	local RUSTRED, WALL, FLOOR = C(134, 58, 46), C(142, 140, 122), C(98, 92, 82)
	local m = place(A, "Stand", c, { far = true, tint = { Metal = C(120, 128, 126), WoodPlanks = C(112, 92, 68) } })
	for _, x in { -39, -13, 13, 39 } do -- подъёмы: лестница с поля и гладкий скат по проходу
		for i = 0, 4 do part(A, c * CF(x, 0.34 * (i + 1), 14.9 - i * 0.65), V3(3.8, 0.68 * (i + 1), 0.66), M.Concrete, C(116, 114, 106), false) end
		local up = part(m, c * CF(x, 1.7, 13.7) * CFrame.Angles(math.atan(3.4 / 3.4), 0, 0) * CF(0, -0.3, 0), V3(3.8, 0.6, 4.8), M.Concrete, WALL)
		local ramp = part(m, c * CF(x, 9.4, -2) * CFrame.Angles(math.atan(12 / 20), 0, 0) * CF(0, -0.3, 0), V3(3.6, 0.6, 23.3), M.Concrete, WALL)
		up.Transparency, ramp.Transparency, up.Name, ramp.Name = 1, 1, "Solid", "Solid"
	end
	local I = Instance.new("Model")
	I.Name = "Inside"
	I.Parent = m
	for i, rx in { -30, 0, 30 } do
		part(I, c * CF(rx, 0.3, -7.6), V3(24, 0.6, 7.6), M.Concrete, FLOOR)
		part(I, c * CF(rx, 0.3, -12.4), V3(6, 0.5, 1.6), M.Concrete, FLOOR)
		part(I, c * CF(rx, 9.7, -7.6), V3(24, 0.4, 7.6), M.Concrete, C(104, 102, 94))
		wall(I, c * CF(rx - 12, 0.6, -3.9), 24, 9, {}, WALL)
		local holes = { { 12, 0, 5.2, 8.6 } }
		for _, x in { -39, -21, -7, 7, 21, 39 } do
			if math.abs(x - rx) < 11 then table.insert(holes, { x - rx + 12, 4.3, 4.4, 3.4 }) end
		end
		wall(I, c * CF(rx - 12, 0.6, -10.9), 24, 9, holes, WALL)
		for _, s in { -1, 1 } do wall(I, c * CF(rx + s * 11.8, 0.6, -3.9) * yaw(90), 7.2, 9, {}, WALL) end
		part(I, c * CF(rx, 2.1, -4.25), V3(23.4, 3, 0.12), M.Plaster, if i == 2 then C(74, 92, 88) else RUSTRED, false)
	end
	-- раздевалка гостей
	for i = 0, 4 do furn(I, "Locker", c * CF(-40 + i * 2.6, 0.6, -5) * yaw(0)) end
	furn(I, "Mattress", c * CF(-22, 0.6, -6.4) * yaw(82), { solid = false })
	furn(I, "Can", c * CF(-25, 0.6, -8.4), { solid = false })
	furn(I, "Rubble", c * CF(-35, 0.6, -8.4) * yaw(40), { scale = 0.6, solid = false })
	-- схрон
	furn(I, "Rack", c * CF(-7, 0.6, -5.2))
	furn(I, "Desk", c * CF(8, 0.6, -5.8) * yaw(180))
	prop(I, "ArmyCrate", c * CF(-9.6, 0.6, -9) * yaw(85))
	prop(I, "WoodCrateIron", c * CF(10, 0.6, -9.2) * yaw(12))
	furn(I, "Papers", c * CF(3.6, 0.6, -8.6), { solid = false })
	local lamp = part(I, c * CF(0, 8.5, -7.4), V3(1.6, 0.3, 0.6), M.Neon, C(255, 206, 140), false)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = C(255, 190, 120), 1.1, 18, true
	light.Parent = lamp
	-- медпункт
	furn(I, "Bed", c * CF(38, 0.6, -6.4) * yaw(90))
	furn(I, "Cabinet", c * CF(24, 0.6, -5.2))
	furn(I, "Pills", c * CF(28, 0.6, -8), { solid = false })
	furn(I, "Rubble", c * CF(33, 0.6, -9) * yaw(120), { scale = 0.5, solid = false })

	copy(H, "Loot_prip_store_01", "Loot_prip_stadium_01", c * CF(0, 0.6, -5.4), {
		ContainerId = "prip_stadium_01", DisplayName = "Оружейный ящик под трибуной", LootTable = "locked_stadium",
		Locked = true, RequiredKeyId = "key_prip_stadium", RespawnSeconds = 7200,
	})
	copy(H, "Loot_prip_stash_ferris", "Loot_prip_stash_stadium", c * CF(-41, 0.6, -9.6), { ContainerId = "prip_stash_stadium", DisplayName = "Сумка в раздевалке" })
	mark(H, "Zone_BlowoutShelter", "Shelter_Stadium", c * CF(0, 5, -7.6), V3(84, 9, 7.4), { ShelterId = "shelter_res_stadium", RegionId = "residential_district", DisplayName = "Раздевалки стадиона" })
end
task.wait()

-- 3. Поле, вход, мачты, забор
do
	place(A, "Goal", CF(545, Y, -1209), { tint = { Metal = C(176, 176, 166), Plaster = C(120, 118, 104) } })
	place(A, "Goal", CF(545, Y, -1111) * yaw(180) * CFrame.Angles(0, 0, 0.03), { tint = { Metal = C(176, 176, 166), Plaster = C(120, 118, 104) } })
	place(A, "Bleacher", CF(598, Y, -1184) * yaw(-90))
	place(A, "Bleacher", CF(598, Y, -1138) * yaw(-90))
	place(A, "Dugout", CF(505, Y, -1134) * yaw(90), { tint = { Metal = C(92, 116, 122) } })
	place(A, "Dugout", CF(505, Y, -1186) * yaw(90), { tint = { Metal = C(92, 116, 122) } })
	place(A, "Scoreboard", CF(545, Y, -1230), { far = true })
	place(A, "StadiumGate", CF(545, Y, -1084), { far = true, tint = { Metal = C(150, 60, 48) } })
	for _, q in { { 498, -1092 }, { 598, -1098 }, { 598, -1224 }, { 498, -1226 } } do
		place(A, "FloodMast", CF(q[1], Y, q[2]) * yaw(math.deg(math.atan2(545 - q[1], -1160 - q[2]))), { far = true, tint = { Metal = C(126, 132, 130) } })
	end
	local function row(x: number, z: number, dx: number, dz: number, n: number)
		for i = 0, n - 1 do
			if rng:NextNumber() < 0.86 then
				local px, pz = x + dx * i, z + dz * i
				place(A, "Fence", CF(px, ground(px, pz) - 0.1, pz) * yaw(if dx ~= 0 then 0 else 90) * CFrame.Angles(if rng:NextNumber() < 0.12 then 0.14 else 0, 0, 0))
			end
		end
	end
	row(576.5, -1084, 9.8, 0, 4)
	row(513.5, -1084, -9.8, 0, 4)
	row(609, -1089, 0, -9.8, 15)
	row(604, -1235, -9.8, 0, 14)
	-- военные стояли здесь лагерем
	furn(A, "Sandbags", CF(536, Y, -1097) * yaw(8))
	furn(A, "Sandbags", CF(556, Y, -1099) * yaw(-14))
	furn(A, "Sandbags", CF(515, Y, -1160) * yaw(90))
	prop(A, "Truck", CF(582, Y, -1108) * yaw(24), C(98, 104, 82))
	prop(A, "APC", CF(520, Y, -1218) * yaw(75), C(92, 98, 76))
	for _, q in { { 509, -1154, 10 }, { 511, -1150, 70 }, { 509, -1167, 30 } } do prop(A, "WoodCrate", CF(q[1], Y, q[2]) * yaw(q[3])) end
	for _, q in { { 513, -1166 }, { 514, -1169 }, { 588, -1165 } } do prop(A, "Barrel", CF(q[1], Y, q[2])) end
end
task.wait()

-- 4. Лес на поле
local count = 0
do
	local G = fresh(A, "Greenery")
	local RUST = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42), C(96, 104, 58) }
	for i = 1, 520 do
		local x, z = rng:NextNumber(502, 592), rng:NextNumber(-1226, -1098)
		local field = x > 514 and x < 578 and z > -1206 and z < -1114
		local r = rng:NextNumber()
		local y = ground(x, z)
		if r < 0.13 and field and free(x, y, z, 4) then
			local n = ({ "Birch1", "Birch2", "Birch3", "Poplar1", "Dead2" })[rng:NextInteger(1, 5)]
			plant(G, n, x, z, rng:NextNumber(0.4, 0.85), rng, if n ~= "Dead2" then RUST[rng:NextInteger(1, 4)] else nil)
			count += 1
		elseif r < 0.24 and free(x, y, z, 2) then
			plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.2), rng, RUST[rng:NextInteger(2, 4)])
			count += 1
		elseif r >= 0.24 and (field or r > 0.75) and free(x, y + 0.6, z, 0.6) then
			plant(G, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.2), rng, C(104, 104, 62))
			count += 1
		end
		if i % 60 == 0 then task.wait() end
	end
end

-- 5. Охрана, аномалия, объём региона
mark(H, "Zone_NpcSpawn", "NpcSpawn_StadiumGate", CF(545, Y + 2, -1106), V3(2, 1, 2), {
	SpawnId = "res_choir_stadium_01", RegionId = "residential_district", Faction = "Choir", NpcArchetype = "military_patrol",
	Count = 3, RespawnSeconds = 600, PatrolRadius = 30, PatrolRouteId = "", DangerTier = 4,
})
mark(H, "Zone_NpcSpawn", "NpcSpawn_StadiumStand", CF(508, Y + 2, -1160), V3(2, 1, 2), {
	SpawnId = "res_choir_stadium_02", RegionId = "residential_district", Faction = "Choir", NpcArchetype = "choir_exo",
	Count = 1, RespawnSeconds = 900, PatrolRadius = 25, PatrolRouteId = "", DangerTier = 4,
})
copy(H, "Anomaly_prip_electro_01", "Anomaly_prip_electro_02", CF(556, Y + 2.2, -1188), { AnomalyId = "prip_electro_02" })
copy(H, "ArtifactSpawn_prip_electro_01", "ArtifactSpawn_prip_electro_02", CF(556, Y + 2.2, -1188), { SpawnId = "art_prip_electro_02" })
local v = WORLD.WorldMarkers.Region_ResidentialDistrict
v.Size, v.CFrame = V3(570, 180, 400), CF(335, 75, -1062)
return "Стадион: растений " .. count .. ", деталей " .. #A:GetDescendants()
