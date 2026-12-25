-- ART:roadside
-- Леса вдоль дорог к местам заданий и мелочи у обочин: столбы, указатели, хутор, брошенные машины, привалы.
-- Запуск: Edit, после rail_embankment, world_kit.luau впереди. Можно повторять: всё лежит в ZoneWorld.Roadside.
local old = WORLD:FindFirstChild("Roadside")
if old then old:Destroy() end
local R = Instance.new("Folder")
R.Name = "Roadside"
R.Parent = WORLD
local rng = Random.new(1986)
local WOOD, RUST = C(84, 70, 56), C(98, 78, 66)
local ROADS: { [string]: { { number } } } = {
	main = { { 0, -95 }, { 0, -400 } },
	base = { { 0, -400 }, { -60, -425 }, { -130, -460 }, { -200, -482 }, { -260, -505 }, { -330, -525 }, { -400, -545 } },
	north = { { -130, -500 }, { -130, -700 }, { -128, -800 }, { -85, -900 }, { -70, -1000 }, { -55, -1150 }, { -20, -1245 } },
	hub = { { 0, -385 }, { 60, -425 }, { 110, -465 }, { 160, -500 }, { 200, -530 }, { 235, -552 }, { 330, -560 }, { 400, -545 } },
	scrap = { { 10, -90 }, { 70, -115 }, { 130, -150 }, { 190, -190 }, { 250, -220 }, { 300, -262 }, { 340, -345 }, { 378, -400 } },
	factory = { { 392, -470 }, { 400, -500 }, { 405, -560 }, { 390, -600 }, { 355, -700 }, { 330, -800 }, { 300, -870 }, { 240, -920 } },
	swamp = { { -30, 0 }, { -100, -30 }, { -180, -60 }, { -230, -75 } },
	pripyat = { { 215, -720 }, { 250, -760 }, { 280, -800 }, { 300, -830 }, { 330, -870 }, { 345, -900 } },
	radar = { { -450, -680 }, { -455, -850 }, { -440, -950 }, { -470, -1060 }, { -485, -1130 } },
	npp = { { 65, -1085 }, { 60, -1160 }, { 40, -1250 } },
	kolos = { { -8, -388 }, { -80, -396 }, { -200, -392 }, { -290, -356 }, { -365, -332 } },
	zaton = { { 338, -1215 }, { 345, -1270 }, { 330, -1330 } },
}
local segs: { { number } } = {}
for _, line in ROADS do
	for i = 1, #line - 1 do table.insert(segs, { line[i][1], line[i][2], line[i + 1][1], line[i + 1][2] }) end
end
local function road(x: number, z: number): number
	local best = math.huge
	for _, s in segs do
		local dx, dz = s[3] - s[1], s[4] - s[2]
		local t = math.clamp(((x - s[1]) * dx + (z - s[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, (x - s[1] - dx * t) ^ 2 + (z - s[2] - dz * t) ^ 2)
	end
	return math.sqrt(best)
end
-- новые просёлки: к институту и к Затону
for _, n in { "kolos", "zaton" } do
	local pts = {}
	for _, p in ROADS[n] do table.insert(pts, V3(p[1], 0, p[2])) end
	paint(pts, 9, M.Ground)
	task.wait()
end

local D = Instance.new("Folder")
D.Name = "Details"
D.Parent = R
local function y(x: number, z: number): number return (ground(x, z)) end
local function at(x: number, z: number, deg: number, up: number?): CFrame return CF(x, y(x, z) + (up or 0), z) * yaw(deg) end

-- столбы: стоят через 44 studs, часть повалена
local function pole(p: Vector3, dir: Vector3, fallen: boolean): Vector3
	local m = Instance.new("Model")
	m.Name = "UtilityPole"
	local base = CFrame.lookAt(p, p + dir) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-3, 3)))
	if fallen then base = base * CF(0, 0.6, 0) * CFrame.Angles(math.rad(-86), 0, 0) end
	part(m, base * CF(0, 10, 0), V3(0.9, 22, 0.9), M.Wood, WOOD)
	part(m, base * CF(0, 19.4, 0), V3(4.4, 0.4, 0.4), M.Wood, WOOD, false)
	furn(m, "PoleTop", base * CF(0, 18.4, 0), { solid = false })
	m.Parent = D
	return (base * CF(0, 20.2, 0)).Position
end
local function poles(line: { { number } }, side: number, from: number)
	local prev: Vector3? = nil
	local left = from
	for i = 1, #line - 1 do
		local a, b = V3(line[i][1], 0, line[i][2]), V3(line[i + 1][1], 0, line[i + 1][2])
		local dir, len, s = (b - a).Unit, (b - a).Magnitude, left
		while s < len do
			local c = a + dir * s + V3(-dir.Z, 0, dir.X) * side
			c = V3(c.X, y(c.X, c.Z) - 1, c.Z)
			if free(c.X, c.Y + 1, c.Z, 1.5) then
				local fallen = rng:NextNumber() < 0.14
				local top = pole(c, dir, fallen)
				if prev and not fallen then
					for _, w in { -1.7, 1.7 } do
						local o = V3(-dir.Z, 0, dir.X) * w
						local p, q = prev + o, top + o
						local sag = p:Lerp(q, 0.5) - V3(0, 1.8, 0)
						for _, k in { { p, sag }, { sag, q } } do
							local l = part(D, CFrame.lookAt(k[1], k[2]) * CF(0, 0, -(k[2] - k[1]).Magnitude / 2), V3(0.08, 0.08, (k[2] - k[1]).Magnitude), M.Metal, C(38, 38, 36), false)
							l.CastShadow, l.Name = false, "Wire"
						end
					end
				end
				prev = if fallen then nil else top
			else
				prev = nil
			end
			s += 44
		end
		left = s - len
	end
end
poles(ROADS.hub, 13, 20)
poles(ROADS.base, -13, 30)
poles(ROADS.north, 13, 26)
poles(ROADS.scrap, 13, 40)
poles(ROADS.factory, -14, 10)
task.wait()

-- указатели
local function sign(x: number, z: number, deg: number, lines: { string })
	local base = at(x, z, deg)
	local m = Instance.new("Model")
	m.Name = "RoadSign"
	part(m, base * CF(0, 4, 0), V3(0.6, 10, 0.6), M.Wood, WOOD)
	for i, text in lines do
		local b = part(m, base * CF(rng:NextNumber(-0.3, 0.3), 9.6 - i * 1.5, 0.42) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-3, 3))), V3(7, 1.25, 0.2), M.WoodPlanks, C(78, 66, 54), false)
		b.Name = "SignBoard" .. i
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, 1
		local t = Instance.new("TextLabel")
		t.Size, t.Position, t.BackgroundTransparency = UDim2.fromScale(0.9, 0.74), UDim2.fromScale(0.05, 0.13), 1
		t.Font, t.TextScaled, t.TextTransparency, t.TextColor3, t.Text = Enum.Font.Oswald, true, 0.12, C(196, 186, 158), text
		t.Parent = g
		g.Parent = b
	end
	m.Parent = D
end
sign(10, -398, 0, { "← НИИ «КОЛОС»", "↖ ПРОМЗОНА • ВОЕННАЯ БАЗА", "↗ ПЕРЕКРЁСТОК • ЗАВОД" })
sign(-118, -486, 60, { "← ВОЕННАЯ БАЗА", "↗ МЁРТВЫЙ ЛЕС • ЧАЭС" })
sign(206, -550, -60, { "↑ ЗАВОД • ПРИПЯТЬ", "← ПРИВАЛ «ПЕРЕКРЁСТОК»" })
sign(366, -392, 20, { "ПРОЕЗДА НЕТ", "← ПРОХОД ПОД МОСТОМ" })
sign(-206, -402, 90, { "↑ НИИ «КОЛОС»" })
sign(-441, -672, 0, { "↑ РАДАР", "СТОЙ! ОПАСНО" })

-- хутор у дороги к институту: сгоревший дом, печь, колодец, тайник
do
	local h = Instance.new("Model")
	h.Name = "BurntFarm"
	local o = at(-232, -428, 12)
	local B, LOGC = C(116, 74, 60), C(52, 45, 39)
	part(h, o * CF(0, 0, 0), V3(26, 1.6, 20), M.Cobblestone, C(98, 94, 88))
	part(h, o * CF(0, 0.86, 0), V3(24.4, 0.2, 18.4), M.WoodPlanks, C(60, 52, 45))
	for _, q in { { -8, 9, 9, 7 }, { 9, 9, 7, 4 }, { -4, -9, 17, 5.4 }, { 9.5, -9, 6, 2.6 } } do part(h, o * CF(q[1], 0.9 + q[4] / 2, q[2]), V3(q[3], q[4], 0.8), M.Wood, LOGC) end
	for _, q in { { -12, 2, 13, 6.2 }, { 12, -4, 9, 3.4 } } do part(h, o * CF(q[1], 0.9 + q[4] / 2, q[2]), V3(0.8, q[4], q[3]), M.Wood, LOGC) end
	part(h, o * CF(3, 3.4, -3), V3(5, 5, 4.4), M.Brick, B)
	part(h, o * CF(3, 11, -3.6), V3(2.4, 11, 2.4), M.Brick, B)
	part(h, o * CF(3, 16.7, -3.6), V3(3, 0.6, 3), M.Brick, C(98, 62, 52))
	for i = 1, 7 do part(h, o * CF(rng:NextNumber(-9, 8), rng:NextNumber(1.4, 2.6), rng:NextNumber(-6, 7)) * CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)), V3(rng:NextNumber(7, 13), 0.6, 0.6), M.Wood, LOGC) end
	h.Parent = D
	furn(D, "WellCrib", at(-206, -432, 20))
	furn(D, "Bed", at(-240, -424, 100, 1.7))
	prop(D, "Barrel", at(-216, -420, 0))
	copy(D, "Loot_rail_stash_bridge", "Loot_road_farm", (o * CF(8, 0.96, 4)), { ContainerId = "road_farm_01", DisplayName = "Тайник в печи", RespawnSeconds = 1200 })
end
-- остановка и автобус у дороги к «Перекрёстку»
place(D, "Stop", at(88, -432, -38), { name = "BusStop" })
place(D, "Bench", at(76, -426, -38, 0))
place(D, "Bus", at(150, -476, 47), { name = "DeadBus" })
-- колонна у поворота на базу
prop(D, "Truck", at(-292, -500, 72))
prop(D, "Truck", at(-322, -512, 64))
furn(D, "Sandbags", at(-306, -528, 20))
prop(D, "ArmyCrate", at(-281, -493, 30))
copy(D, "Loot_rail_depot_01", "Loot_road_convoy", at(-306, -497, 40), { ContainerId = "road_convoy_01", DisplayName = "Ящик колонны", RegionId = "industrial_corridor", Tier = 2 })
-- брошенные легковушки
for _, q in { { 22, -205, 14 }, { -146, -618, 100 }, { 232, -196, 70 }, { 318, -760, 20 }, { -470, -905, 170 }, { 118, -478, 60 } } do prop(D, "Car", at(q[1], q[2], q[3])) end
-- привал у дороги на свалку
do
	local c = at(208, -222, 0)
	for _, q in { { -4, 2, 70 }, { 3, 4, 150 }, { 3.4, -3, 30 } } do furn(D, "Log", c * CF(q[1], 0, q[2]) * yaw(q[3])) end
	prop(D, "Backpack", c * CF(-5, 0, 4.4) * yaw(40), nil, false)
	for i = 1, 6 do part(D, c * CF(math.cos(i) * 1.5, 0.2, math.sin(i) * 1.5), V3(0.9, 0.7, 0.8), M.Slate, C(80, 78, 74), false) end
	part(D, c * CF(0, 0.12, 0), V3(2.2, 0.2, 2.2), M.Slate, C(32, 30, 28), false)
	copy(D, "Loot_rail_stash_bridge", "Loot_road_camp", c * CF(-7, 0, -2), { ContainerId = "road_camp_01", DisplayName = "Чей-то схрон", RegionId = "vehicle_graveyard" })
end
-- могилы у развилки
for i, q in { { -52, -402 }, { -57, -403.5 }, { -62, -402.4 } } do
	local c = at(q[1], q[2], rng:NextNumber(-12, 12))
	part(D, c, V3(2.4, 1, 5.4), M.Ground, C(92, 78, 62), false)
	part(D, c * CF(0, 2, -2.6) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-6, 6))), V3(0.35, 4.4, 0.35), M.Wood, WOOD, false)
	part(D, c * CF(0, 3, -2.6), V3(2, 0.35, 0.35), M.Wood, WOOD, false)
	if i == 2 then prop(D, "GasMask", c * CF(0, 3.6, -2.6), nil, false) end
end
-- дорога на завод, перерезанная насыпью
for i, q in { { 372, -404, 20 }, { 384, -403, -8 }, { 393, -470, 12 } } do part(D, at(q[1], q[2], q[3], 1.2), V3(8.5, 3, 2.6), M.Concrete, C(136, 134, 126)) end
-- брёвна у лесопилки
for i = 0, 6 do furn(D, "Log", at(44, -452, 35) * CF(0, (i // 4) * 1.5, (i % 4) * 1.7 + (i // 4) * 0.85), { scale = 1.6 }) end
task.wait()
-- камни, брёвна и обломки заборов вдоль дорог
local function onRoad(): (Vector3, Vector3)
	local s = segs[rng:NextInteger(1, #segs)]
	local t = rng:NextNumber()
	return V3(s[1] + (s[3] - s[1]) * t, 0, s[2] + (s[4] - s[2]) * t), V3(s[3] - s[1], 0, s[4] - s[2]).Unit
end
local bits = 0
for i = 1, 230 do
	local p, dir = onRoad()
	local n = V3(-dir.Z, 0, dir.X) * (if rng:NextNumber() < 0.5 then -1 else 1)
	local r = rng:NextNumber()
	local far = rng:NextNumber(8, 24)
	local q = p + n * far
	local h, mat, up = ground(q.X, q.Z)
	if up.Y > 0.9 and mat ~= M.Asphalt and mat ~= M.Concrete and free(q.X, h, q.Z, 4) then
		local cf = CF(q.X, h, q.Z) * yaw(rng:NextNumber(0, 360))
		if r < 0.6 then
			furn(D, "Boulder" .. rng:NextInteger(1, 3), cf * CF(0, -0.5, 0), { scale = rng:NextNumber(0.9, 2.6) })
		elseif r < 0.82 then
			furn(D, "Log", cf * CF(0, -0.1, 0), { scale = rng:NextNumber(1, 2) })
		else
			local f = CFrame.lookAt(V3(q.X, h, q.Z), V3(q.X, h, q.Z) + dir)
			for k = 0, rng:NextInteger(2, 5) do
				local c = f * CF(0, 0, -k * 5)
				local g = y(c.Position.X, c.Position.Z)
				local post = CF(c.Position.X, g + 1.5, c.Position.Z) * (f - f.Position)
				part(D, post * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), 0, math.rad(rng:NextNumber(-8, 8))), V3(0.4, 4, 0.4), M.Wood, WOOD).CastShadow = false
				if k > 0 then for _, e in { 0.4, 1.5 } do if rng:NextNumber() < 0.75 then part(D, post * CF(0.2, e, 2.5) * CFrame.Angles(math.rad(rng:NextNumber(-7, 7)), 0, 0), V3(0.15, 0.5, 5.2), M.WoodPlanks, WOOD, false).CastShadow = false end end end
			end
		end
		bits += 1
	end
	if i % 60 == 0 then task.wait() end
end

-- ЛЕС
local GREEN = { C(66, 82, 56), C(76, 88, 58), C(58, 74, 54) }
local GOLD = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42) }
-- дворы и площадки остаются открытыми: x0, x1, z0, z1
local OPEN = {
	{ -140, 130, -95, 110 }, { -46, 100, -330, -262 }, { -40, 40, -405, -330 }, { 132, 214, -128, -60 }, { 286, 440, -345, -190 }, { -506, -372, -404, -236 },
	{ -590, -340, -680, -470 }, { 56, 226, -735, -555 }, { 330, 560, -760, -520 }, { 60, 460, -1262, -884 }, { -240, 240, -1600, -1250 }, { -630, -370, -1340, -1180 },
	{ -250, -90, -575, -525 }, { 290, 700, -1580, -1300 },
}
local keep: { Vector3 } = {}
for _, tag in { "Zone_NpcSpawn", "Zone_MutantSpawn", "Zone_LootContainer", "Zone_QuestObject", "Zone_Anomaly", "Zone_ArtifactSpawn", "Zone_Portal", "Zone_Campfire", "Zone_EventPoint", "Zone_PlayerSpawn", "Zone_Trader", "Zone_QuestGiver" } do
	for _, i in CS:GetTagged(tag) do
		if i:IsDescendantOf(workspace) and i:IsA("PVInstance") then table.insert(keep, i:GetPivot().Position) end
	end
end
local grid: { [string]: { Vector3 } } = {}
local function near(x: number, z: number, r: number): boolean
	local gx, gz = x // 12, z // 12
	for i = gx - 1, gx + 1 do
		for k = gz - 1, gz + 1 do
			for _, p in grid[i .. "," .. k] or {} do if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < r * r then return true end end
		end
	end
	return false
end
local function note(x: number, z: number)
	local k = (x // 12) .. "," .. (z // 12)
	grid[k] = grid[k] or {}
	table.insert(grid[k], V3(x, 0, z))
end
for _, t in WORLD:GetDescendants() do if t.Name == "Trunk" and t:IsA("BasePart") then note(t.Position.X, t.Position.Z) end end
local batch, trees, low, made = Instance.new("Folder"), 0, 0, 0
for i = 1, 25000 do
	local x, z = rng:NextNumber(-625, 625), rng:NextNumber(-1290, 125)
	local d = road(x, z)
	local ok = d > 9.5
	if ok then for _, q in OPEN do if x > q[1] and x < q[2] and z > q[3] and z < q[4] then ok = false break end end end
	if ok then
		local grove = math.noise(x / 62, z / 62, 33) + math.noise(x / 21, z / 21, 7) * 0.35
		local wet = x < -225 and z > -190
		local p = if d < 62 then 0.8 + grove * 0.9 else 0.1 + math.max(0, grove) * 0.75
		if wet then p *= 0.22 end
		if rng:NextNumber() < p then
			local h, mat, up = ground(x, z)
			local r = rng:NextNumber()
			local tree = r < 0.68 and d > 12
			ok = mat ~= M.Asphalt and mat ~= M.Concrete and mat ~= M.Air and mat ~= M.Rock and up.Y > (if tree then 0.8 else 0.6)
			if ok and tree and near(x, z, 6) then ok = false end
			if ok then for _, k in keep do if (k.X - x) ^ 2 + (k.Z - z) ^ 2 < 110 and math.abs(k.Y - h) < 30 then ok = false break end end end
			if ok and free(x, h, z, if tree then 3 else 1.5) then
				if tree then
					local dead = (x < 60 and z < -620 and rng:NextNumber() < 0.6) or wet or rng:NextNumber() < 0.07
					local kind = math.noise(x / 90, z / 90, 51) + rng:NextNumber(-0.25, 0.25)
					if dead then
						plant(batch, "Dead" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.75, 1.25), rng)
					elseif kind > 0.08 then
						plant(batch, "Birch" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.75, 1.2), rng, GOLD[rng:NextInteger(1, 3)])
					else
						plant(batch, "Pine" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.7, 1.3), rng, GREEN[rng:NextInteger(1, 3)])
					end
					note(x, z)
					trees += 1
				elseif r < 0.84 then
					plant(batch, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.75, 1.35), rng, GOLD[rng:NextInteger(1, 3)]) low += 1
				else
					plant(batch, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.8, 1.4), rng, C(112, 108, 62)) low += 1
				end
				made += 1
				if made % 100 == 0 then
					batch.Name = "Batch" .. made // 100
					batch.Parent = R
					batch = Instance.new("Folder")
					task.wait()
				end
			end
		end
	end
	if i % 500 == 0 then task.wait() end
end
batch.Name = "BatchLast"
batch.Parent = R
return ("обочины: деталей %d, мелочей %d, деревьев %d, кустов и травы %d"):format(#D:GetChildren(), bits, trees, low)
