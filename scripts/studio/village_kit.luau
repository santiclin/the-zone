-- ART:village_kit
-- Деревня и привалы: крыльца, наличники, ставни, мебель, заборы, дворы, болотные мостки, будки у дорог.
-- Сетки: scripts/blender/village.py, модель 76546735606203. Можно запускать повторно.
-- Снятые старые детали лежат в ServerStorage.ZoneWorldAssets.RetiredVillage.
-- Ось предмета: перед смотрит в -Z, X отражён относительно Blender.
local CS = game:GetService("CollectionService")
local ASSETS = game.ServerStorage.ZoneWorldAssets
local LIB = ASSETS.PropMeshes
local W = workspace.ZoneWorld
local R = W.Regions
local village = R.DriftersCamp
local CF, V3, A, rad = CFrame.new, Vector3.new, CFrame.Angles, math.rad
local RGB = Color3.fromRGB
local PI = math.pi
local out: { string } = {}
local rng = Random.new(1986)

-- 1. Набор
local MAT = {
	Wood = Enum.Material.Wood, End = Enum.Material.Wood, Bark = Enum.Material.Wood, Paint = Enum.Material.Wood, Iron = Enum.Material.CorrodedMetal,
	Stone = Enum.Material.Rock, Rope = Enum.Material.Fabric, Cloth = Enum.Material.Fabric, Rug = Enum.Material.Fabric, Lath = Enum.Material.Plaster,
	Plaster = Enum.Material.Plaster, Glass = Enum.Material.Glass,
}
local VK = LIB:FindFirstChild("Village")
if not VK then
	local src = game:GetService("InsertService"):LoadAsset(76546735606203)
	VK = Instance.new("Folder")
	VK.Name = "Village"
	for _, d in src:GetDescendants() do
		local name, mat = d.Name:match("^Camp_(%a+)__(%a+)$")
		if name and d:IsA("MeshPart") then
			local set = VK:FindFirstChild(name) or Instance.new("Model")
			set.Name, set.Parent = name, VK
			local c = d:Clone()
			c.Name, c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = mat, true, false, false, false
			c.CollisionFidelity = Enum.CollisionFidelity.Box
			c.PivotOffset = CFrame.identity
			c.Material, c.Color = MAT[mat], Color3.new(1, 1, 1)
			if mat == "Glass" then c.Transparency = 0.35 end
			c.Parent = set
		end
	end
	VK.Parent = LIB
end

-- упоры в осях Blender: x, y, z, размеры по x, y, z
local SOLID: { [string]: { { number } } } = {
	Porch = {
		{ 0, -2.3, -0.17, 7.7, 4.6, 0.33 }, { 0, -5.15, -0.45, 4.4, 0.95, 0.33 }, { -3.4, -2.3, 1.4, 0.35, 4.2, 2.8 }, { 3.4, -2.3, 1.4, 0.35, 4.2, 2.8 },
		{ -2.72, -4.25, 1.4, 1.2, 0.3, 2.8 }, { 2.72, -4.25, 1.4, 1.2, 0.3, 2.8 }, { -3.4, -4.25, 4.1, 0.45, 0.45, 8.2 }, { 3.4, -4.25, 4.1, 0.45, 0.45, 8.2 }, { 2.35, -1.7, 0.75, 1.2, 2.6, 1.5 },
	},
	Stool = { { 0, 0, 0.9, 1.3, 1.3, 1.8 } },
	Buffet = { { 0, -0.75, 1.63, 4, 1.5, 3.27 }, { 0, -0.42, 4.8, 3.9, 0.85, 3 } },
	Woodpile = { { 0, -1.05, 1.9, 6.6, 2.1, 3.8 } },
	Outhouse = { { 0, 1.95, 3.8, 3.9, 0.2, 7.6 }, { -1.95, 0, 3.8, 0.2, 3.9, 7.6 }, { 1.95, 0, 3.8, 0.2, 3.9, 7.6 }, { 0, 1, 0.8, 3.6, 1.7, 1.6 }, { 0, 0, 0.1, 3.7, 3.7, 0.16 } },
	Picket = { { 0, 0, 1.9, 7.9, 0.35, 3.8 } },
	PicketOld = { { -0.6, 0, 1.9, 6.6, 0.35, 3.8 } },
	Washing = { { -4.55, 0, 3, 0.4, 0.4, 6 }, { 4.55, 0, 3, 0.4, 0.4, 6 } },
	Footbridge = { { 0, 0, -0.17, 4.4, 16, 0.34 }, { 2.34, 0, 1.7, 0.25, 15.6, 3.4 } },
	Boardwalk = { { 0, 0, -0.17, 3.7, 8, 0.34 } },
	Booth = {
		{ 0, 0, 0.03, 8.7, 5.5, 0.2 }, { 0, 2.9, 3.2, 8.9, 0.25, 6.4 }, { -4.4, 0, 3.3, 0.25, 5.7, 6.6 }, { 4.4, 0, 1.5, 0.25, 5.7, 3 }, { 4.4, 1.7, 4.7, 0.25, 2.3, 3.8 },
		{ -0.6, 2.2, 0.76, 7, 1.2, 1.52 }, { 3.2, -1.2, 1, 1.7, 1.5, 2 }, { 0, 0, 7.4, 9.8, 7.2, 0.4 },
	},
}
type Opt = { scale: Vector3?, tint: { [string]: Color3 }?, skip: { [string]: boolean }?, solid: boolean?, name: string?, seat: boolean? }
local function stop(parent: Instance, cf: CFrame, size: Vector3, name: string?, query: boolean?): Part
	local s = Instance.new("Part")
	s.Name, s.Anchored, s.Transparency, s.CastShadow, s.CanTouch, s.CanCollide = name or "Stop", true, 1, false, false, true
	s.CanQuery = query ~= false
	s.Material, s.Size, s.CFrame = Enum.Material.Wood, size, cf
	s.Parent = parent
	return s
end
local function put(parent: Instance, id: string, at: CFrame, o: Opt?): Model
	local opt: Opt = o or {}
	local k = opt.scale or Vector3.one
	local m = Instance.new("Model")
	m.Name = opt.name or id
	for _, p in VK[id]:GetChildren() do
		if not (opt.skip and opt.skip[p.Name]) then
			local c = p:Clone()
			c.Size = p.Size * k
			c.CFrame = at * CF(p.Position * k)
			local tint = opt.tint and opt.tint[p.Name]
			local sa = c:FindFirstChildOfClass("SurfaceAppearance")
			if tint and sa then sa.Color = tint end
			c.CastShadow = c.Size.Magnitude > 2.4
			c.Parent = m
		end
	end
	if opt.solid ~= false then
		for _, b in SOLID[id] or {} do
			stop(m, at * CF(V3(-b[1], b[3], b[2]) * k), V3(b[4], b[6], b[5]) * k)
		end
	end
	m.WorldPivot = at
	m.Parent = parent
	return m
end
local function folder(parent: Instance, name: string): Folder
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local attic = ASSETS:FindFirstChild("RetiredVillage") or Instance.new("Folder")
attic.Name, attic.Parent = "RetiredVillage", ASSETS
local retired = 0
local function retire(d: Instance?)
	if d then
		d:SetAttribute("From", (d.Parent :: Instance):GetFullName())
		d.Parent = attic
		retired += 1
	end
end
local function ghost(p: BasePart, solid: boolean)
	p.Transparency, p.CastShadow, p.CanCollide, p.CanQuery = 1, false, solid, solid
	for _, d in p:GetDescendants() do if d:IsA("Decal") then d.Transparency = 1 end end
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
rp.IgnoreWater = true
local function ground(x: number, z: number): number
	local h = workspace:Raycast(V3(x, 120, z), V3(0, -200, 0), rp)
	return if h then h.Position.Y else 0
end
local function low(at: CFrame, w: number, d: number): number
	local y = math.huge
	for _, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 }, { 0, 0 } } do
		local p = at * V3(q[1] * w / 2, 0, q[2] * d / 2)
		y = math.min(y, ground(p.X, p.Z))
	end
	return y
end
local function yaw(deg: number): CFrame return A(0, rad(deg), 0) end

-- 2. Дома. Оси пола: +Z вход
local BLUE, GREEN, OCHRE = RGB(255, 255, 255), RGB(190, 230, 150), RGB(255, 206, 140)
local HOUSES = {
	Cottage_ScoutShack = { paint = GREEN, live = true, stools = { { 7.4, -0.8, 14 } } },
	Cottage_CellarNorthW = { paint = BLUE, live = true, stools = { { 9.6, -5.6, 4 } } },
	Cottage_Dormitory = { paint = OCHRE, live = true, stools = { { 6.2, -0.7, 8 }, { 8.6, -0.8, -20 } } },
	Cottage_RuinedEast = { paint = BLUE, live = false, stools = {} },
	Barn_BurnedOut = { paint = RGB(170, 160, 150), live = false, barn = true, stools = {} },
}
local function window(f: Instance, at: CFrame, paint: Color3, mode: string)
	local tint = { Paint = paint }
	put(f, "Trim", at, { tint = tint })
	if mode == "closed" then
		put(f, "Shutter", at * CF(2.72, 0, 0), { tint = tint, scale = V3(1.14, 0.94, 1) })
		put(f, "Shutter", at * CF(-2.72, 0, 0) * A(0, 0, PI), { tint = tint, scale = V3(1.14, 0.94, 1) })
	else
		put(f, "Shutter", at * CF(-3.36, 0, 0), { tint = tint })
		if mode == "open" then
			put(f, "Shutter", at * CF(3.36, 0, 0) * A(0, 0, PI), { tint = tint })
		else -- одна петля сорвана
			put(f, "Shutter", at * CF(3.5, -0.3, 0) * A(0, 0, PI - 0.13), { tint = tint })
		end
	end
end
local names = {}
for name in HOUSES do table.insert(names, name) end
table.sort(names) -- порядок постоянный, иначе случайные детали меняются от запуска к запуску
for _, name in names do
	local h = (HOUSES :: any)[name]
	local house = village.Architecture[name]
	local o = house.Floor.CFrame
	local f = folder(house, "VillageKit")
	local tint = { Paint = h.paint }
	for _, n in { "ShutterA1", "ShutterA-1", "ShutterB1", "ShutterB-1" } do retire(house:FindFirstChild(n)) end
	for _, s in { 1, -1 } do window(f, o * CF(11.5 * s, 5.95, 0) * yaw(-90 * s), h.paint, if h.live then "open" else "torn") end
	if not h.barn then
		retire(house:FindFirstChild("Stoop"))
		put(f, "Porch", o * CF(-1, 0.24, 8.5) * yaw(180), { tint = tint, skip = if h.live then nil else { Iron = true } })
		window(f, o * CF(6.65, 5.95, 8.5) * yaw(180), h.paint, "closed")
	end
	if h.live then -- рамы в дыру задней стены и обстановка
		for _, s in { 1, -1 } do put(f, "BackWindow", o * CF(2.27 * s, 5.95, -8.5) * A(0, 0, 0), { tint = tint }) end
		stop(f, o * CF(0, 5.95, -8), V3(9.1, 4.7, 0.3), "WindowStop", false)
		put(f, "WallRug", o * CF(-10.44, 7.7, 5.1) * yaw(-90), { scale = V3(0.75, 0.75, 1) })
		put(f, "Hooks", o * CF(4.6, 6.4, 7.48), { tint = tint })
		put(f, "Shelf", o * CF(2.57, 4.7, -3.6) * yaw(-90), {})
		put(f, "Buffet", o * CF(10.44, 0.25, 5.3) * yaw(90), { tint = tint })
	end
	for _, s in h.stools do put(f, "Stool", o * CF(s[1], 0.25, s[2]) * yaw(s[3])) end
	-- осыпавшаяся штукатурка
	local wall = (house:FindFirstChild("WallF_R") :: BasePart).Color
	local pale = wall:Lerp(Color3.new(1, 1, 1), 0.15)
	local spots = { { -7.4, 3.4, 8.5, 180 }, { 11.5, 1.9, 5, -90 }, { 11.5, 1.9, -4.6, -90 }, { -11.5, 1.9, 4.4, 90 }, { -11.5, 1.9, -5, 90 }, { -7.7, 5.6, -8.5, 0 }, { 7.7, 5.2, -8.5, 0 } }
	for i, s in spots do
		if i == 1 or rng:NextNumber() < (if h.live then 0.45 else 0.9) then
			local k = rng:NextNumber(0.55, 0.78)
			put(f, "Patch", o * CF(s[1], s[2], s[3]) * yaw(s[4]) * A(0, 0, rng:NextInteger(0, 1) * PI + rng:NextNumber(-0.15, 0.15)), { scale = V3(k * rng:NextNumber(0.85, 1.1), k, 1), tint = { Plaster = pale } })
		end
	end
	table.insert(out, name .. " готов")
end
task.wait()

-- 3. Забор улицы: ближе к дороге, напротив каждой двери калитка
for _, d in village.Props:GetChildren() do
	if d:IsA("BasePart") and (d.Name:match("^FencePost_%d") or d.Name:match("^FenceRail[AB]$")) then
		local p = d.Position
		if math.abs(math.abs(p.X) - 22) < 4 and p.Z > -78 and p.Z < 8 then retire(d) end
	end
end
do
	local f = folder(village.Props, "StreetFence")
	for _, r in { { -17.6, -34, -2, -18.1 }, { -17.6, -74, -42, -55.9 }, { 17.6, -28, 4, -13.3 }, { 17.6, -72, -38, -58.7 } } do
		local x, z0, z1, gate = r[1], r[2], r[3], r[4]
		for _, run in { { z0, gate - 3 }, { gate + 3, z1 } } do
			local len = run[2] - run[1]
			local n = math.max(1, math.round(len / 7.8))
			local step = len / n
			for i = 1, n do
				local at = CF(x, 0, run[1] + (i - 0.5) * step) * yaw(if x < 0 then -90 else 90)
				local id = if rng:NextNumber() < 0.3 then "PicketOld" else "Picket"
				put(f, id, at + V3(0, low(at, step, 0.4), 0), { scale = V3(step / 7.8, 1, 1), tint = { Paint = if x < 0 then BLUE else GREEN } })
			end
		end
	end
end

-- 4. Дворы между домами
local over = OverlapParams.new()
over.FilterType = Enum.RaycastFilterType.Exclude
over.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("ArtStaging") }
local function clash(at: CFrame, size: Vector3, own: Instance?): string?
	for _, d in workspace:GetPartBoundsInBox(at * CF(0, size.Y / 2 + 0.6, 0), size, over) do
		if (d.CanCollide or d.Transparency < 1) and not (own and d:IsDescendantOf(own)) then return d.Name .. "<" .. (d.Parent :: Instance).Name end
	end
	return nil
end
do
	local f = folder(village.Props, "Yards")
	local function yard(id: string, x: number, z: number, deg: number, size: Vector3)
		local at = CF(x, 0, z) * yaw(deg)
		at += V3(0, low(at, size.X, size.Z), 0)
		local hit = clash(at, size, nil)
		if hit then table.insert(out, ("двор %s (%d,%d): мешает %s"):format(id, x, z, hit)) end
		put(f, id, at)
	end
	yard("Washing", 35, -35.5, 6, V3(10, 6, 2))
	yard("Woodpile", 47, -31, 84, V3(7, 5, 3))
	yard("Outhouse", 51, -42, 96, V3(4.6, 8, 4.6))
	yard("Washing", -34, -38, -4, V3(10, 6, 2))
	yard("Woodpile", -46, -34, -86, V3(7, 5, 3))
	yard("Outhouse", -50, -44, -80, V3(4.6, 8, 4.6))
end
task.wait()

-- 5. Болотные мостки, настилы и сходни
local swamp = R.Swamps.Architecture
do
	local f = folder(swamp, "Mostki")
	local function indoors(p: Vector3): boolean -- старые мостки доходили до середины домов
		for _, n in { "SwampHut_Fisherman", "SwampHut_MainCamp", "SwampHut_RuinedDock" } do
			local deck = swamp[n].Deck :: BasePart
			local l = deck.CFrame:PointToObjectSpace(p)
			if math.abs(l.X) < deck.Size.X / 2 and math.abs(l.Z) < deck.Size.Z / 2 then return true end
		end
		return false
	end
	local function lay(p: BasePart)
		local long = p.Size.Z >= p.Size.X
		local len, wide = if long then p.Size.Z else p.Size.X, if long then p.Size.X else p.Size.Z
		local at = p.CFrame * CF(0, p.Size.Y / 2, 0) * yaw(if long then 0 else 90)
		local bridge = len > 40
		local rest = if bridge then len - 16 else len
		local n = math.max(1, math.round(rest / 8 / (if bridge then 2 else 1))) * (if bridge then 2 else 1)
		local step = rest / n
		local z = -len / 2
		for i = 1, n do
			local mid = at * V3(0, 0, z + step / 2)
			if not indoors(mid) then put(f, "Boardwalk", at * CF(rng:NextNumber(-0.08, 0.08), 0, z + step / 2) * yaw(if i % 2 == 0 then 180 else 0), { scale = V3(wide / 3.6, 1, step / 8), solid = false }) end
			z += step
			if bridge and i == n / 2 then
				local b = put(f, "Footbridge", at * CF(0, 0.02, z + 8), { scale = V3(wide / 4.4, 1, 1), solid = false })
				stop(b, at * CF(-2.34 * wide / 4.4, 1.7, z + 8), V3(0.25, 3.4, 15.6), "Rail")
				z += 16
			end
		end
		ghost(p, true)
	end
	for _, d in swamp:GetDescendants() do
		if d:IsA("BasePart") and d.Parent and (d.Parent.Name == "SwampBoardwalk" or d.Parent.Name == "Walkway") then
			if d.Name:match("Planks$") then
				lay(d)
			elseif d.Name == "Post" then
				ghost(d, false)
			elseif d.Name == "Ramp" then -- сходни: доски по клину
				local s = d.Size
				local len = math.sqrt(s.Y ^ 2 + s.Z ^ 2)
				put(f, "Boardwalk", d.CFrame * A(-math.atan2(s.Y, s.Z), 0, 0), { scale = V3(s.X / 3.6, 1, len / 8), solid = false, skip = { Bark = true, End = true }, name = "Ramp" })
				ghost(d, true)
			end
		end
	end
	table.insert(out, "мостков: " .. #f:GetChildren())
end

-- 6. Болотные дома и охотничья изба
local MOSS = RGB(170, 196, 160)
local function top(p: BasePart): CFrame return p.CFrame * CF(0, p.Size.Y / 2, 0) end
for _, n in { "SwampHut_Fisherman", "SwampHut_MainCamp", "SwampHut_RuinedDock" } do
	local hut = swamp[n]
	local f = folder(hut, "VillageKit")
	local o = top(hut.Deck)
	for _, s in { 1, -1 } do
		window(f, o * CF(9.4 * s, 4.4, 0) * yaw(-90 * s), MOSS, if n == "SwampHut_RuinedDock" then "torn" else "closed")
	end
	if n ~= "SwampHut_MainCamp" then
		put(f, "Shelf", o * CF(-4.6, 4.2, -6.58) * yaw(180), {})
		put(f, "Hooks", o * CF(5.4, 6.2, -6.58) * yaw(180), { tint = { Paint = MOSS } })
		put(f, "Stool", o * CF(5.6, 0, -4.4) * yaw(20))
		put(f, "Buffet", o * CF(-8.55, 0, 1.4) * yaw(-90), { tint = { Paint = MOSS } })
	else
		put(f, "Hooks", o * CF(-3.6, 6.2, -6.58) * yaw(180), { tint = { Paint = MOSS } })
	end
end
do
	local cabin = R.DeadForest.Architecture.DeadForest_HunterCabin
	local f = folder(cabin, "VillageKit")
	local o = top(cabin.Floor)
	for _, s in { 1, -1 } do window(f, o * CF(9.5 * s, 4.7, 0) * yaw(-90 * s), OCHRE, if s == 1 then "closed" else "torn") end
	put(f, "Buffet", o * CF(8.44, 0, 2.4) * yaw(90), { tint = { Paint = OCHRE } })
	put(f, "WallRug", o * CF(3.6, 7.4, -6.44) * yaw(180), {})
	put(f, "Shelf", o * CF(-8.44, 4.6, 1.6) * yaw(-90), {})
	put(f, "Stool", o * CF(3.2, 0, -3.6) * yaw(12))
	put(f, "Stool", o * CF(5.4, 0, -2.2) * yaw(50))
	local at = CF(-152.4, 0, -770) * yaw(90)
	put(f, "Woodpile", at + V3(0, low(at, 7, 3), 0))
end
task.wait()

-- 7. Привалы у дорог: будка, костёр, брёвна и двое бродяг
local WAY = folder(W, "Waysides")
local ROADS = {
	{ { 0, -95 }, { 0, -400 } }, { { 10, -90 }, { 70, -115 }, { 130, -150 }, { 190, -190 }, { 250, -220 }, { 300, -262 } }, { { -30, 0 }, { -100, -30 }, { -180, -60 }, { -230, -75 } },
	{ { 0, -385 }, { 60, -425 }, { 110, -465 }, { 160, -500 }, { 200, -530 }, { 235, -552 } },
}
local function road(x: number, z: number): (number, Vector3)
	local best, point = math.huge, Vector3.zero
	for _, line in ROADS do
		for i = 1, #line - 1 do
			local a, b = V3(line[i][1], 0, line[i][2]), V3(line[i + 1][1], 0, line[i + 1][2])
			local t = math.clamp((V3(x, 0, z) - a):Dot(b - a) / (b - a):Dot(b - a), 0, 1)
			local p = a:Lerp(b, t)
			local d = (V3(x, 0, z) - p).Magnitude
			if d < best then best, point = d, p end
		end
	end
	return best, point
end
local function camp(id: string, region: string, fireAt: Vector3, spawnAt: Vector3, archetype: string, danger: number, logs: { Vector3 })
	local fire = R.Swamps.GameplayHooks.Campfire_SwampOutpost:Clone()
	fire.Name = "Campfire_" .. id
	fire:SetAttribute("CampfireId", "cf_" .. id)
	fire:SetAttribute("RegionId", region)
	local stones = fire:FindFirstChild("FireStones", true) :: BasePart
	local y = ground(fireAt.X, fireAt.Z)
	fire:PivotTo(fire:GetPivot() + V3(fireAt.X, y - 0.12 + stones.Size.Y / 2, fireAt.Z) - stones.Position)
	fire.Parent = WAY
	for i, p in logs do
		local flat, c = V3(p.X, 0, p.Z), V3(fireAt.X, 0, fireAt.Z)
		local set = if i % 2 == 1 then "Camp_LogRough" else "Camp_SeatHewn"
		local at = CFrame.lookAt(flat, 2 * flat - c)
		at += V3(0, low(at, 5, 1) - 0.06, 0)
		local m = Instance.new("Model")
		m.Name = "Log"
		for _, q in LIB[set]:GetChildren() do
			local k = q:Clone()
			k.CFrame, k.CanCollide = at * q.CFrame, false
			k.Parent = m
		end
		stop(m, at * CF(0, 0.6, 0), V3(6.2, 1.2, 1.2), "CampLog_Stop")
		m.Parent = WAY
	end
	local s = Instance.new("Part")
	s.Name = "NpcSpawn_" .. id
	s.Anchored, s.CanCollide, s.CanTouch, s.CanQuery, s.CastShadow, s.Transparency = true, false, false, false, false, 1
	s.Size, s.Position = V3(4, 2, 4), V3(spawnAt.X, ground(spawnAt.X, spawnAt.Z) + 1.2, spawnAt.Z)
	for k, v in { SpawnId = id, RegionId = region, Faction = "Drifters", NpcArchetype = archetype, Count = 2, RespawnSeconds = 420, PatrolRadius = 10, PatrolRouteId = "", DangerTier = danger } do s:SetAttribute(k, v) end
	s.Parent = WAY
	CS:AddTag(s, "Zone_NpcSpawn")
end
for _, b in {
	{ id = "way_scrap", region = "vehicle_graveyard", x = 206, z = -218, arch = "veteran_drifter", tier = 1 },
	{ id = "way_swamp", region = "drifters_camp", x = -88, z = -44, arch = "rookie_drifter", tier = 0 },
	{ id = "way_hub", region = "railway_station", x = 122, z = -452, arch = "veteran_drifter", tier = 1 },
} do
	local best: CFrame?, score = nil, math.huge
	for dx = -60, 60, 5 do
		for dz = -60, 60, 5 do
			local x, z = b.x + dx, b.z + dz
			local d, p = road(x, z)
			if d > 18 and d < 40 then
				local at = CFrame.lookAt(V3(x, 0, z), p)
				local lo, hi = math.huge, -math.huge
				for _, q in { { -4.5, -3 }, { 4.5, -3 }, { -4.5, 3 }, { 4.5, 3 }, { 0, 0 }, { 0, -10 } } do
					local w = at * V3(q[1], 0, q[2])
					local g = ground(w.X, w.Z)
					lo, hi = math.min(lo, g), math.max(hi, g)
				end
				local s = math.abs(dx) + math.abs(dz) + (hi - lo) * 30
				if hi - lo < 1.7 and s < score and not clash(at + V3(0, hi, 0), V3(11, 7, 8.5)) and not clash(at * CF(0, hi, -10), V3(15, 5, 11)) then
					best, score = at + V3(0, hi - 0.05, 0), s
				end
			end
		end
	end
	if best then
		put(WAY, "Booth", best, { name = "Booth_" .. b.id })
		camp(b.id, b.region, (best * CF(0, 0, -10)).Position, (best * CF(4.5, 0, -13.5)).Position, b.arch, b.tier, { (best * CF(-6, 0, -10)).Position, (best * CF(1.5, 0, -15.8)).Position })
		table.insert(out, ("будка %s: %.0f %.1f %.0f, до дороги %.0f"):format(b.id, best.X, best.Y, best.Z, (road(best.X, best.Z))))
	else
		table.insert(out, "будка " .. b.id .. ": места нет")
	end
end

do -- старая остановка стояла к дороге спиной; теперь у неё греются двое
	local bus = W.Roadside.Details.BusStop
	if not bus:GetAttribute("Turned") then
		bus:PivotTo(CF(88, 0, -432) * yaw(180) * CF(-88, 0, 432) * bus:GetPivot())
		bus:SetAttribute("Turned", true)
	end
	camp("way_stop", "railway_station", V3(88.5, 0, -442), V3(83, 0, -447), "rookie_drifter", 1, { V3(94, 0, -445.5), V3(86, 0, -448.5) })
end

-- 8. Причал на Затоне
do
	local f = folder(R:FindFirstChild("Zaton") or WAY, "Pier")
	local y, z = 9.3, -1402
	local g = ground(331, z)
	local slope = math.atan2(y - g, 7)
	local ramp = CF(334.5, (y + g) / 2, z) * yaw(-90) * A(slope, 0, 0)
	put(f, "Boardwalk", ramp, { scale = V3(1.1, 1, 7.3 / 8), skip = { Bark = true, End = true }, name = "Ramp" })
	for i = 0, 4 do put(f, "Boardwalk", CF(342 + i * 8, y, z) * yaw(if i % 2 == 0 then 90 else -90), { scale = V3(1.1, 1, 1) }) end
	table.insert(out, ("причал: берег %.1f"):format(g))
end
table.insert(out, "снято старых деталей: " .. retired)
return table.concat(out, "\n")
