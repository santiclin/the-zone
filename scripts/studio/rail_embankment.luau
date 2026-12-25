-- ART:rail_embankment
-- Железнодорожная насыпь поперёк карты. Проход на север один: под мостом, через блокпост бандитов.
-- Запуск: Edit, world_kit.luau впереди (loadstring(world_kit .. "\n" .. этот файл)). Можно повторять.
local T = workspace.Terrain
local RAIL = WORLD.Regions.RailwayStation
local ARCH, HOOKS = RAIL.Architecture, RAIL.GameplayHooks
local CREST, HALF, SLOPE, REACH = 31, 10, 1.15, 40 -- высота гребня, полуширина, крутизна, где кончается влияние
-- CUT: земля начинается за опорной стенкой, иначе она выпирает в проём
local ROAD, OPEN, CUT = 15, 20, 24 -- земля под мостом и полуширина проёма
local rng = Random.new(340)
local RUST, CONC, WOOD = C(98, 78, 66), C(128, 126, 118), C(84, 70, 56)

-- 1. Ось: ломаная сглажена сплайном, точки через 12 studs. Болото и свалка остаются южнее, институт и завод севернее
local KEY = { V3(-820, 0, -262), V3(-748, 0, -250), V3(-660, 0, -235), V3(-600, 0, -222), V3(-520, 0, -212), V3(-400, 0, -213), V3(-330, 0, -236), V3(-260, 0, -285), V3(-195, 0, -326), V3(-130, 0, -340), V3(-60, 0, -340),
	V3(0, 0, -340), V3(60, 0, -340), V3(130, 0, -340), V3(200, 0, -356), V3(270, 0, -395), V3(340, 0, -428), V3(420, 0, -440), V3(560, 0, -438), V3(660, 0, -432), V3(748, 0, -430), V3(820, 0, -430) }
local fine: { Vector3 } = {}
for i = 2, #KEY - 2 do
	local a, b, c, d = KEY[i - 1], KEY[i], KEY[i + 1], KEY[i + 2]
	for s = 0, 19 do
		local t = s / 20
		fine[#fine + 1] = 0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
	end
end
fine[#fine + 1] = KEY[#KEY - 1]
local function resample(step: number): { Vector3 }
	local out, left = { fine[1] }, step
	for i = 1, #fine - 1 do
		local a, b = fine[i], fine[i + 1]
		local len, at = (b - a).Magnitude, 0
		while len - at >= left do
			at += left
			left = step
			out[#out + 1] = a:Lerp(b, at / len)
		end
		left -= len - at
	end
	return out
end
local axis = resample(12)
local function off(x: number, z: number): number
	local best, p = math.huge, V3(x, 0, z)
	for i = 1, #axis - 1 do
		local a = axis[i]
		if math.abs(a.X - x) < 70 then
			local d = axis[i + 1] - a
			best = math.min(best, (p - a - d * math.clamp((p - a):Dot(d) / d:Dot(d), 0, 1)).Magnitude)
		end
	end
	return best
end
-- порталы: где край карты уже выше состава
local function portalAt(from: number, dir: number): number
	local i = from
	while axis[i + dir] and (RAIL:GetAttribute("Portal" .. dir) == nil) do
		local p = axis[i]
		if math.abs(p.X) > 640 and ground(p.X, p.Z) > CREST + 9 then break end
		i += dir
	end
	return RAIL:GetAttribute("Portal" .. dir) or i
end
local mid = 1
for i, p in axis do if math.abs(p.X) < math.abs(axis[mid].X) then mid = i end end
local west, east = portalAt(mid, -1), portalAt(mid, 1)
RAIL:SetAttribute("Portal-1", west)
RAIL:SetAttribute("Portal1", east)
local X0, X1 = axis[west].X, axis[east].X

-- 2. Рельеф
local cells: { [string]: { number } } = {}
local function target(x: number, z: number, was: number): number
	if x < X0 - 9 or x > X1 + 9 then return was end -- срез заходит под портал
	local d = off(x, z)
	if d > REACH then return was end
	if math.abs(x) < CUT then
		return if math.abs(z + 340) < 30 then ROAD + math.noise(x / 9, z / 9) * 0.3 else was
	end
	if d <= HALF then return CREST end
	local h = CREST - (d - HALF) * SLOPE + math.noise(x / 11, z / 11, 5) * 1.1
	return math.max(h, was)
end
local wrote = 0
for bx = math.floor((X0 - 10) / 40) * 40, X1 + 10, 40 do
	local zc = 0
	local best = math.huge
	for _, p in axis do if math.abs(p.X - bx - 20) < best then best, zc = math.abs(p.X - bx - 20), p.Z end end
	local lo = V3(bx, -4, math.floor((zc - 84) / 4) * 4)
	local region = Region3.new(lo, lo + V3(40, 80, 168))
	local mm, oo = T:ReadVoxels(region, 4)
	local touched = false
	for a = 1, 10 do
		for c = 1, 42 do
			local x, z = lo.X + a * 4 - 2, lo.Z + c * 4 - 2
			local was, mat = ground(x, z)
			local h = target(x, z, was)
			cells[x .. "," .. z] = { was, h }
			if math.abs(h - was) > 0.3 then
				touched = true
				wrote += 1
				local inTunnel = math.abs(x + 58) < 8 and z > -352 and z < -318
				local d = off(x, z)
				local n = math.noise(x / 14, z / 14, 3)
				local m = if d <= HALF - 1 then M.Ground elseif n > 0.32 then M.Ground elseif n < -0.15 then M.LeafyGrass else M.Grass
				if math.abs(x) < CUT then m = M.Ground end
				for b = 1, 20 do
					local y = lo.Y + (b - 1) * 4
					if y + 4 > math.min(h, was) - 10 then
						local occ = math.clamp((h - 2 - y) / 4, 0, 1)
						if inTunnel and y < 24 and y >= 12 then
							mm[a][b][c], oo[a][b][c] = M.Air, 0
						elseif occ > 0.02 then
							mm[a][b][c], oo[a][b][c] = (if mm[a][b][c] == M.Air or y + 8 > h then m else mm[a][b][c]), occ
						else
							mm[a][b][c], oo[a][b][c] = M.Air, 0
						end
					end
				end
			end
		end
	end
	if touched then T:WriteVoxels(region, 4, mm, oo) end
	task.wait()
end

-- 3. Растения и камни на откосах: с гребня убрать, остальные поднять вместе с землёй
local cut, lifted = 0, 0
local function green(name: string): boolean
	return name:match("^Prop_%a+Tree$") ~= nil or name:match("^Boulder") ~= nil or name:match("^Pine%d") ~= nil or name:match("^Birch%d") ~= nil or name:match("^Dead%d") ~= nil or name:match("^Bush%d") ~= nil or name:match("^Tuft%d") ~= nil
end
local function follow(m: Instance)
	if not (m:IsA("PVInstance") and green(m.Name)) then return end
	local p = m:GetPivot().Position
	if p.X < X0 - 9 or p.X > X1 + 9 or p.Y < 0 then return end
	local d = off(p.X, p.Z)
	if d > REACH then return end
	if d < HALF + 5 or math.abs(p.X) < OPEN + 4 then m:Destroy() cut += 1 return end
	local cell = cells[(math.floor(p.X / 4) * 4 + 2) .. "," .. (math.floor(p.Z / 4) * 4 + 2)]
	if cell and math.abs(cell[2] - cell[1]) > 0.3 then
		m:PivotTo(m:GetPivot() + V3(0, cell[2] - cell[1], 0))
		lifted += 1
	end
end
for _, region in WORLD.Regions:GetChildren() do for _, g in region:GetChildren() do for _, m in g:GetChildren() do follow(m) end end end
for _, m in WORLD.Undergrowth:GetChildren() do follow(m) end
for _, b in WORLD.Wilds:GetChildren() do if b.Name:match("^Batch") then for _, m in b:GetChildren() do follow(m) end end end
task.wait()

-- 4. Мост и вагоны наверх, один вагон сошёл с рельсов и лежит у подножия
local function once(m: PVInstance, move: (PVInstance) -> ())
	if m:GetAttribute("ZoneMoved") then return end
	move(m)
	m:SetAttribute("ZoneMoved", true)
end
local bridge = ARCH.RailwayOverpassBridge
once(bridge, function(m) m:PivotTo(m:GetPivot() + V3(0, 8, 0)) end)
for _, n in { "AbutmentL", "AbutmentR" } do
	local p = bridge[n] :: BasePart
	p.Size = V3(p.Size.X, 24, 20)
	p.Position = V3(p.Position.X, 19.5, -340)
end
for _, n in { "Boxcar_GreenRust", "TankerWagon_Irradiated", "Boxcar_EastDerail" } do once(ARCH[n], function(m) m:PivotTo(m:GetPivot() + V3(0, 8.2, 0)) end) end
once(HOOKS.RadZone_TankerLeak, function(m) m:PivotTo(m:GetPivot() + V3(0, 8.2, 0)) end)
once(ARCH.Boxcar_OpenStash, function(m)
	local loot = HOOKS.Loot_rail_boxcar_01
	local from = CF(-72, 24, -340)
	local y = ground(-112, -292)
	local to = CF(-112, y - 2, -292) * CFrame.Angles(0, math.rad(14), math.rad(3))
	m:PivotTo(to * from:ToObjectSpace(m:GetPivot()))
	loot:PivotTo(to * from:ToObjectSpace(loot:GetPivot()))
end)
local function drop(name: string, x: number, z: number, up: number)
	local m = HOOKS:FindFirstChild(name) :: any
	local cf = m:GetPivot()
	m:PivotTo((cf - cf.Position) + V3(x, ground(x, z) + up, z))
end
drop("Anomaly_rail_vortex_01", -36, -280, 2.2)
drop("Anomaly_rail_electro_01", -44, -388, 2.2)
drop("ArtifactSpawn_rail_electro_01", -40, -385, 3)
drop("Anomaly_rail_electro_02", -72, -303, 2.2)
drop("ArtifactSpawn_rail_electro_02", -68, -300, 3)
drop("MutantSpawn_RailDogs", -130, -262, 2)
drop("NpcSpawn_RailBandits", 5, -304, 2)
drop("NpcSpawn_RailLeader", -9, -311, 2)
HOOKS.NpcSpawn_RailBandits:SetAttribute("PatrolRadius", 20)
HOOKS.NpcSpawn_RailLeader:SetAttribute("PatrolRadius", 8)
do -- двое на северной стороне
	local n = HOOKS:FindFirstChild("NpcSpawn_RailNorth") or HOOKS.NpcSpawn_RailBandits:Clone()
	n.Name = "NpcSpawn_RailNorth"
	n:SetAttribute("SpawnId", "rail_north_01")
	n:SetAttribute("Count", 2)
	n:SetAttribute("PatrolRadius", 14)
	n.Parent = HOOKS
	drop("NpcSpawn_RailNorth", 4, -378, 2)
end

-- 5. Опоры, путь, порталы, забор
local E = fresh(ARCH, "Embankment")
local function group(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	return m
end
local function wedge(parent: Instance, cf: CFrame, size: Vector3)
	local w = Instance.new("WedgePart")
	w.Anchored, w.CanTouch, w.Size, w.CFrame, w.Material, w.Color = true, false, size, cf, M.Concrete, CONC
	w.Parent = parent
end
local walls = group("Abutments")
for _, s in { -1, 1 } do
	local x = s * (OPEN + 3)
	part(walls, CF(x, 20, -340), V3(8, 23.4, 22), M.Concrete, CONC)
	for _, k in { -1, 1 } do
		local cf = CF(x, 23.2, -340 + k * 18.4) * yaw(if k > 0 then 180 else 0)
		wedge(walls, cf, V3(8, 17, 14.8))
		part(walls, CF(x, 11.5, -340 + k * 18.4), V3(8, 6.4, 14.8), M.Concrete, CONC)
	end
	for _, z in { -349, -340, -331 } do part(walls, CF(x - s * 4.3, 21, z), V3(0.8, 16, 1.6), M.Concrete, C(112, 110, 104)) end
end
walls.Parent = E
local rails = group("RailwayTracks")
if ARCH:FindFirstChild("RailwayTracks") then ARCH.RailwayTracks:Destroy() end
local function along(a: Vector3, b: Vector3, y: number, side: number): CFrame
	local p, q = V3(a.X, y, a.Z), V3(b.X, y, b.Z)
	return CFrame.lookAt(p:Lerp(q, 0.5), q) * CF(side, 0, 0)
end
for i = west, east - 1 do
	local a, b = axis[i], axis[i + 1]
	local len = (b - a).Magnitude + 0.35
	local onBridge = math.abs((a.X + b.X) / 2) < 33
	if not onBridge then part(rails, along(a, b, 31.2, 0), V3(12, 0.9, len), M.Pebble, C(104, 98, 90)) end
	for _, s in { -2.6, 2.6 } do part(rails, along(a, b, 32.1, s), V3(0.35, 0.55, len), M.CorrodedMetal, C(112, 82, 64)).CastShadow = false end
end
for i, p in resample(4.5) do
	if p.X > X0 and p.X < X1 then
		local n = axis[1]
		local best = math.huge
		local dir = V3(1, 0, 0)
		for j = 1, #axis - 1 do
			local d = (axis[j] - p).Magnitude
			if d < best then best, n, dir = d, axis[j], axis[j + 1] - axis[j] end
		end
		local s = part(rails, CFrame.lookAt(V3(p.X, 31.72, p.Z), V3(p.X, 31.72, p.Z) + dir) * yaw(rng:NextNumber(-3, 3)), V3(9.2, 0.34, 1), M.Wood, WOOD, false)
		s.CastShadow = false
	end
end
rails.Parent = ARCH
for _, q in { { west, -1 }, { east, 1 } } do
	local a = axis[q[1]]
	local dir = (axis[q[1] + q[2]] - a).Unit
	local cf = CFrame.lookAt(V3(a.X, CREST, a.Z), V3(a.X, CREST, a.Z) + dir) -- смотрит в гору
	local p = group("TunnelPortal")
	part(p, cf * CF(-9, 7, -3), V3(6, 22, 8), M.Concrete, CONC)
	part(p, cf * CF(9, 7, -3), V3(6, 22, 8), M.Concrete, CONC)
	part(p, cf * CF(0, 17, -3), V3(24, 5, 8.4), M.Concrete, CONC)
	part(p, cf * CF(0, 20, -3), V3(26, 1.2, 9.4), M.Concrete, C(108, 106, 100))
	part(p, cf * CF(0, 7, -6), V3(12.4, 16, 1), M.SmoothPlastic, C(6, 7, 7)).CastShadow = false
	for _, s in { -1, 1 } do part(p, cf * CF(s * 16, 3, -1) * CFrame.Angles(0, 0, -s * 0.5), V3(10, 16, 3), M.Concrete, C(116, 114, 106)) end
	p.Parent = E
end
-- забор по южной бровке: на бровке насыпи ровный, на краевой гряде идёт по земле
local SIDE = 8.6
local run, nodes = group("Fence"), {}
for i, p in resample(9.8) do
	if math.abs(p.X) < 750 then nodes[#nodes + 1] = p end
end
-- концы забора заходят за границу карты (|x| = 746), иначе у края остаётся щель
do
	local a, b, y, z = nodes[1], nodes[2], nodes[#nodes - 1], nodes[#nodes]
	if a.X > -754 then table.insert(nodes, 1, a + (a - b) * ((a.X + 754) / (b.X - a.X))) end
	if z.X < 754 then nodes[#nodes + 1] = z + (z - y) * ((754 - z.X) / (z.X - y.X)) end
end
local rim: { Vector3 } = {}
for i, p in nodes do
	local dir = ((nodes[i + 1] or p) - (nodes[i - 1] or p)).Unit
	local at = p + V3(-dir.Z, 0, dir.X) * SIDE
	local y = if at.X > X0 + 6 and at.X < X1 - 6 then CREST else ground(at.X, at.Z)
	rim[i] = V3(at.X, y, at.Z)
end
for i = 1, #rim - 1 do
	local a, b = rim[i], rim[i + 1]
	local c = (a + b) / 2
	local flat = V3(b.X - a.X, 0, b.Z - a.Z)
	if math.abs(c.X) > OPEN + 13 then
		local cf = CFrame.lookAt(V3(c.X, math.min(a.Y, b.Y) - 0.3, c.Z), V3(c.X, math.min(a.Y, b.Y) - 0.3, c.Z) + flat) * yaw(90)
		local seg = place(run, "Fence", cf * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-0.8, 0.8))), { name = "Panel", scale = flat.Magnitude / 9.75 })
		seg.Parent = run
		for _, h in { 10, 10.9 } do
			part(run, CFrame.lookAt(a + V3(0, h, 0), b + V3(0, h, 0)) * CF(-(h - 10) * 0.7, 0, -flat.Magnitude / 2), V3(0.1, 0.1, (b - a).Magnitude + 0.1), M.Metal, C(86, 80, 74), false).CastShadow = false
		end
		if i % 2 == 0 then part(run, CF(a + V3(0, 10.2, 0)) * CFrame.Angles(0.3, 0, 0), V3(0.2, 2, 0.2), M.CorrodedMetal, RUST, false).CastShadow = false end
	end
	if i % 40 == 0 then task.wait() end
end
run.Parent = E
-- невидимая стена над забором: с деревьев и вагонов на ту сторону не перепрыгнуть
local stop = group("Barrier")
for i = 1, #rim - 1, 4 do
	local a, b = rim[i], rim[math.min(i + 4, #rim)]
	if (b - a).Magnitude > 0.5 then
		local over = math.max(a.X, b.X) > -OPEN - 6 and math.min(a.X, b.X) < OPEN + 6
		if not over then
			local len = V3(b.X - a.X, 0, b.Z - a.Z).Magnitude
			local tunnel = a.X < -46 and b.X > -70
			local lo = if tunnel then 25 else math.min(a.Y, b.Y) - 14
			local c = V3((a.X + b.X) / 2, (lo + 130) / 2, (a.Z + b.Z) / 2)
			part(stop, CFrame.lookAt(c, c + V3(b.X - a.X, 0, b.Z - a.Z)), V3(1, 130 - lo, len + 0.6), M.Concrete, CONC)
		end
	end
end
local zs = -340 + SIDE
part(stop, CF(0, (29.3 + 130) / 2, zs), V3(2 * OPEN + 70, 130 - 29.3, 1), M.Concrete, CONC) -- над проёмом
for _, s in { -1, 1 } do part(stop, CF(s * (OPEN + 19), 21, zs), V3(36, 30, 1), M.Concrete, CONC) end
for _, p in stop:GetChildren() do
	local b = p :: BasePart
	b.Transparency, b.CanQuery, b.CastShadow, b.Name = 1, false, false, "Barrier"
end
stop.Parent = E
-- щиты на мосту вместо забора
local shield = group("BridgeShield")
for i = 0, 10 do
	local h = rng:NextNumber(4.6, 6)
	part(shield, CF(-30 + i * 6, 31.5 + h / 2, zs - 0.9) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-2, 2))), V3(6.1, h, 0.25), M.CorrodedMetal, C(rng:NextInteger(84, 112), 82, 70))
end
shield.Parent = E

-- 6. Старый тоннель: вход есть, дальше завал
local plug = group("TunnelCollapse")
part(plug, CF(-58, 17, -353), V3(14, 13, 3), M.Slate, C(70, 66, 60))
for i = 1, 16 do
	local x, z = rng:NextNumber(-63.5, -52.5), rng:NextNumber(-351, -347)
	local s = rng:NextNumber(2.2, 4.6)
	part(plug, CF(x, 12.5 + rng:NextNumber(0, 1) * (-346 - z) * 1.8 + s / 3, z) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), rng:NextNumber(0, 3)), V3(s, s * 0.7, s * 1.2), if i % 3 == 0 then M.Slate else M.Concrete, if i % 3 == 0 then C(84, 78, 70) else CONC)
end
for _, x in { -61, -56 } do part(plug, CF(x, 17, -347.5) * CFrame.Angles(0.5, 0.3, 0.4), V3(0.5, 9, 0.5), M.CorrodedMetal, RUST) end
for _, x in { -63.3, -52.7 } do part(plug, CF(x, 17, -335.5), V3(0.5, 10.4, 32), M.Concrete, C(104, 102, 96)) end
part(plug, CF(-58, 24.2, -324), V3(16, 2, 9), M.Concrete, CONC)
plug.Parent = E
once(HOOKS.Anomaly_tunnel_arc_1, function(m) m:PivotTo(m:GetPivot() + V3(0, 0, 4)) end)

-- 7. Блокпост
local P = group("Blockpost")
for _, s in { -1, 1 } do
	place(P, "Fence", CF(s * 12.6, ROAD - 0.4, -320), { name = "GatePanel", scale = 1.33 })
	furn(P, "Sandbags", CF(s * 9.5, ROAD, -312))
	furn(P, "Sandbags", CF(s * 13.2, ROAD, -310.6) * yaw(s * 55))
	furn(P, "Sandbags", CF(s * 9.5, ROAD, -368) * yaw(s * 12))
end
for _, q in { { -5.5, -300, 6 }, { 5.5, -289, -5 }, { -4.5, -277, 9 } } do -- «змейка»
	local y = ground(q[1], q[2])
	local cf = CF(q[1], y + 1.3, q[2]) * yaw(q[3])
	part(P, cf, V3(8.5, 3, 2.6), M.Concrete, C(136, 134, 126))
	for k = -1, 1 do part(P, cf * CF(k * 2.8, 0, 1.33), V3(1.4, 2.2, 0.06), M.Concrete, if k == 0 then C(176, 168, 150) else C(134, 58, 46), false) end
end
part(P, CF(-7, ROAD + 1.8, -317.6), V3(0.9, 4.2, 0.9), M.CorrodedMetal, RUST) -- шлагбаум поднят
for i = 0, 5 do
	part(P, CF(-7, ROAD + 3.6, -317.6) * CFrame.Angles(0, 0, math.rad(62)) * CF(1.2 + i * 2.1, 0, 0), V3(2.1, 0.4, 0.4), M.Metal, if i % 2 == 0 then C(142, 52, 42) else C(186, 180, 166), false)
end
do -- будка
	local cf = CF(-15, ground(-15, -299), -299) * yaw(90)
	local G = C(92, 98, 82)
	part(P, cf * CF(0, 0.2, 0), V3(8.4, 0.8, 7.4), M.WoodPlanks, WOOD)
	local o = cf * CF(-4, 0.6, 3.5)
	wall(P, o, 8, 8, { { 5.6, 0, 3, 6.8 }, { 2, 3, 2.6, 2.4 } }, G, M.WoodPlanks, 0.4)
	wall(P, cf * CF(-4, 0.6, -3.5), 8, 8, { { 4, 3, 3.4, 2.4 } }, G, M.WoodPlanks, 0.4)
	for _, s in { -4, 4 } do wall(P, cf * CF(s, 0.6, 3.5) * yaw(90), 7, 8, { { 3.5, 3, 2.8, 2.4 } }, G, M.WoodPlanks, 0.4) end
	part(P, cf * CF(0, 8.9, 0.4) * CFrame.Angles(math.rad(5), 0, 0), V3(9.6, 0.35, 9.4), M.CorrodedMetal, C(104, 86, 74))
	furn(P, "Desk", cf * CF(-1, 0.6, -2) , { scale = 0.7 })
	furn(P, "Radio", cf * CF(-1.4, 2.75, -2), { solid = false })
end
prop(P, "Truck", CF(27, ground(27, -286), -286) * yaw(24))
prop(P, "Car", CF(-30, ground(-30, -309), -309) * yaw(-68))
furn(P, "Pallets", CF(14.5, ROAD, -303.5) * yaw(20))
furn(P, "Spool", CF(15, ground(15, -296), -296))
prop(P, "WoodCrateIron", CF(17, ROAD, -307) * yaw(12))
prop(P, "Barrel", CF(-6, ROAD, -366))
prop(P, "Barrel", CF(16.4, ROAD, -349) * yaw(40))
furn(P, "Mattress", CF(-16, ROAD + 0.1, -338) * yaw(8), { solid = false })
furn(P, "Mattress", CF(-16.4, ROAD + 0.1, -346) * yaw(-6), { solid = false })
place(P, "Bench", CF(16, ROAD, -336) * yaw(-90))
for _, q in { { 9.5, -304.5 }, { 13, -342 } } do -- бочка с огнём
	local b = prop(P, "Barrel", CF(q[1], ground(q[1], q[2]), q[2]))
	local top = part(P, b.CFrame * CF(0, b.Size.Y / 2 + 0.05, 0), V3(1.4, 0.1, 1.4), M.Neon, C(214, 96, 34), false)
	top.CastShadow = false
	local f = Instance.new("Fire")
	f.Size, f.Heat, f.Color, f.SecondaryColor = 3, 6, C(236, 140, 60), C(120, 50, 20)
	f.Parent = top
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color, l.Shadows = 20, 1.6, C(255, 158, 84), true
	l.Parent = top
end
local function board(cf: CFrame, size: Vector3, text: string, color: Color3): Part
	local b = part(P, cf, size, M.CorrodedMetal, C(72, 82, 80), false)
	b.CanQuery = false
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, 1
	local t = Instance.new("TextLabel")
	t.Size, t.Position, t.BackgroundTransparency = UDim2.fromScale(0.92, 0.8), UDim2.fromScale(0.04, 0.1), 1
	t.Font, t.TextScaled, t.TextWrapped, t.TextTransparency, t.TextColor3, t.Text = Enum.Font.Oswald, true, true, 0.1, color, text
	t.Parent = g
	g.Parent = b
	return b
end
board(CF(0, 28, zs + 1.6), V3(17, 2.6, 0.2), "СТОЙ!  ПРОХОД ПЛАТНЫЙ", C(196, 186, 158))
board(CF(11.5, ROAD + 6.6, -318.6) * CFrame.Angles(0, 0, 0.04), V3(6, 2.4, 0.15), "КТО НЕ ПЛАТИТ, ТОТ ЛЕЖИТ", C(170, 66, 50))
P.Parent = E
local box = copy(HOOKS, "Loot_rail_depot_01", "Loot_rail_blockpost", CF(16, ROAD, -329) * yaw(-90), { ContainerId = "rail_blockpost_01", DisplayName = "Общак блокпоста" })
return ("насыпь: клеток %d, порталы x=%.0f и %.0f, растений убрано %d, поднято %d, деталей %d, %s"):format(wrote, X0, X1, cut, lifted, #E:GetDescendants(), box.Name)
