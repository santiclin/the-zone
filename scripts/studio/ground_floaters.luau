-- ART:ground_floaters
-- Запускать в Edit (execute_luau), можно повторно: каждая вещь меряется заново и второй раз не двигается.
-- 1) висящие люки, костры, бочки, ящики и деревья опускаются на землю под ними;
-- 2) железным уголкам WoodCrateIron возвращается сам деревянный ящик: уголки без ящика и были «летающими кубами»;
-- 3) опоры колеса обозрения сводятся к его оси, на ось ставятся вал, барабан и подшипники.
local W = workspace.ZoneWorld
local LIB = game.ServerStorage.ZoneWorldAssets.PropMeshes
local out = {}
local function say(...)
	table.insert(out, string.format(...))
end

local function visible(root)
	local t = {}
	if root:IsA("BasePart") and root.Transparency < 0.95 then
		table.insert(t, root)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			table.insert(t, d)
		end
	end
	return t
end
local function low(p)
	local c, s = p.CFrame, p.Size
	return p.Position.Y
		- (math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z) / 2
end
local function ground(x, y, z, skip)
	local rp = RaycastParams.new()
	rp.IgnoreWater = true
	rp.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(Vector3.new(x, y, z), Vector3.new(0, -40, 0), rp)
	return hit and hit.Position.Y
end
local function shift(root, dy)
	if root:IsA("Model") then
		root:PivotTo(root:GetPivot() + Vector3.new(0, dy, 0))
	else
		root.Position += Vector3.new(0, dy, 0)
	end
end

-- Опустить вещь: нижний край уходит на sink ниже самой низкой точки земли под её серединой.
local function settle(root, sink, only)
	local parts = visible(root)
	local bottom, x, z = math.huge, 0, 0
	for _, p in parts do
		if not only or p.Name == only then
			local l = low(p)
			if l < bottom then
				bottom, x, z = l, p.Position.X, p.Position.Z
			end
		end
	end
	if bottom == math.huge then
		return nil
	end
	if root:IsA("Model") and only then
		local c = root:GetPivot().Position
		x, z = c.X, c.Z
	end
	local g = ground(x, bottom + 2.5, z, { root })
	if not g then
		return nil
	end
	local gap = bottom - (g - sink)
	if gap > 0.12 and gap < 9 then
		shift(root, -gap)
		return gap
	end
	return 0
end

-- { имя, x, z, насколько утопить, мерить только по этой детали }
local DROP = {
	{ "Portal_FactoryToLab", 497, -661, 0.15 },
	{ "Portal_SwampToVaultBeta", -428, -138, 0.15 },
	{ "Portal_ForestToVaultGamma", -195, -802, 0.15 },
	{ "Campfire_Freedom", 512, -534, 0.1, "FireStones" },
	{ "Campfire_Doctor", 643, -1420, 0.1, "FireStones" },
	{ "Campfire_way_stop", 88, -442, 0.1, "FireStones" },
	{ "Birch1", 539, -584, 1.2, "Wood" },
	{ "Birch3", 537, -659, 1.2, "Wood" },
	{ "Birch1", 546, -577, 1.2, "Wood" },
	{ "Tuft2", 537, -703, 0.2 },
	{ "Weed2", 543, -711, 0.2 },
	{ "Tuft2", 544, -588, 0.2 },
	{ "Prop_DeadTree", -463, -92, 1, "Wood" },
	{ "Boulder", -477, -855, 0.6 },
	{ "Tuft", -50, 72, 0.2 },
}
local all = W:GetDescendants()
for _, q in DROP do
	local best, dist = nil, 4
	for _, d in all do
		if (d:IsA("Model") or d:IsA("BasePart")) and d.Name:find("^" .. q[1]) then
			local p = d:GetPivot().Position
			local r = Vector2.new(p.X - q[2], p.Z - q[3]).Magnitude
			if r < dist then
				best, dist = d, r
			end
		end
	end
	if best then
		local gap = settle(best, q[4], q[5])
		say("%s %d %d: %s", best.Name, q[2], q[3], if gap then string.format("%.2f", gap) else "земли нет")
	else
		say("%s %d %d: НЕ НАЙДЕНО", q[1], q[2], q[3])
	end
end

-- Ящики к железным уголкам: раньше проверки бочек, на многих уголках сверху стоит второй ящик.
local m = 0
for _, d in all do
	if d:IsA("BasePart") and d.Name == "WoodCrateIron" and not d:FindFirstChild("WoodCrate") then
		local c = LIB.WoodCrate:Clone()
		c:ClearAllChildren()
		c.Size = Vector3.new(3.36, 2.2, 2.56) -- внутри уголков, чтобы железо лежало поверх досок
		c.CFrame = d.CFrame
		c.Anchored = true
		c.CanCollide = true
		c.Parent = d
		m += 1
	end
end
say("ящиков возвращено уголкам: %d", m)

-- Бочки и ящики по всей карте, под открытым небом: висят, если до опоры больше трети стада.
local n = 0
for _, d in all do
	if d:IsA("BasePart") and d.Transparency < 0.95 and (d.Name == "Barrel" or d.Name == "WoodCrate" or d.Name == "ArmyCrate" or d.Name == "WoodCrateIron") then
		local l = low(d)
		local gap = math.huge
		for _, k in { { 0, 0 }, { 0.7, 0 }, { -0.7, 0 }, { 0, 0.7 }, { 0, -0.7 } } do
			local g = ground(d.Position.X + k[1], l + 0.9, d.Position.Z + k[2], { d })
			if g then
				gap = math.min(gap, l - g)
			end
		end
		if gap > 0.3 and gap < 6 then
			d.Position -= Vector3.new(0, gap + 0.05, 0)
			n += 1
			say("  %s %.0f %.0f %.0f: опущено %.2f", d.Name, d.Position.X, d.Position.Y, d.Position.Z, gap)
		end
	end
end
say("бочек и ящиков опущено: %d", n)

-- Колесо обозрения: опоры стояли врозь и кончались в воздухе в шести стадах от оси.
local wheel = W.Regions.ResidentialDistrict.Architecture.Residential_FerrisWheel
if not wheel:FindFirstChild("AxleSet") then
	local AXLE = Vector3.new(226, 62, -1016)
	local LONG = 24 -- половина длины опоры
	local skins = {}
	for _, d in wheel:GetChildren() do
		if d.Name == "ZoneSkin" and d:IsA("Model") and #d:GetChildren() > 60 then
			table.insert(skins, d)
		end
	end
	local function part(set, name, size, cf, shape)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Shape = name, size, cf, shape or Enum.PartType.Block
		p.Anchored, p.Material, p.Color = true, Enum.Material.CorrodedMetal, Color3.fromRGB(97, 92, 83)
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = set
		return p
	end
	local set = Instance.new("Model")
	set.Name = "AxleSet"
	for _, name in { "LegFL", "LegBL", "LegFR", "LegBR" } do
		local leg = wheel[name]
		local skin
		for _, s in skins do
			if (s:GetBoundingBox().Position - leg.Position).Magnitude < 1 then
				skin = s
			end
		end
		local foot = (leg.CFrame * CFrame.new(0, -LONG, 0)).Position
		-- верх опоры приходит на вал; стойка чуть проходит за него, чтобы подшипник сел на неё
		local want = Vector3.new(AXLE.X, AXLE.Y, foot.Z) - foot
		local tilt = math.atan2(-want.X, want.Y)
		local new = CFrame.new(foot) * CFrame.Angles(0, 0, tilt) * CFrame.new(0, LONG, 0)
		local move = new * leg.CFrame:Inverse()
		leg.CFrame = new
		if skin then
			for _, p in skin:GetDescendants() do
				if p:IsA("BasePart") then
					p.CFrame = move * p.CFrame
				end
			end
		end
		say("опора %s: наклон %.1f, решётка %s", name, math.deg(tilt), if skin then "да" else "НЕТ")
		part(set, "Footing", Vector3.new(4.4, 2.6, 4.4), CFrame.new(foot.X, foot.Y + 0.1, foot.Z)).Material = Enum.Material.Concrete
	end
	for _, z in { -1010, -1022 } do
		part(set, "Bearing", Vector3.new(3.4, 3, 2.6), CFrame.new(AXLE.X, AXLE.Y, z))
		-- поперечина между опорами на середине высоты и площадка механика под валом
		part(set, "Tie", Vector3.new(17.6, 0.6, 0.6), CFrame.new(AXLE.X, 41, z))
		part(set, "Tie", Vector3.new(8.8, 0.5, 0.5), CFrame.new(AXLE.X, 52, z))
	end
	part(set, "Shaft", Vector3.new(16.4, 1.5, 1.5), CFrame.new(AXLE) * CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder)
	part(set, "Hub", Vector3.new(3.6, 4.6, 4.6), CFrame.new(AXLE) * CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder)
	for _, dz in { -2, 2 } do
		part(set, "Flange", Vector3.new(0.4, 6.2, 6.2), CFrame.new(AXLE + Vector3.new(0, 0, dz)) * CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder)
	end
	for _, f in set:GetChildren() do
		if f.Name == "Footing" then
			f.Color = Color3.fromRGB(118, 114, 106)
		end
	end
	set.Parent = wheel
end
return table.concat(out, "\n")
