-- ART:autumn_look
-- Осень как в «Сталкере»: глухие дощатые заборы, голые тополя, рыжий бурьян, ржавая трава.
-- Сетки: scripts/blender/vegetation.py (rust), модель 99939587767681; scripts/blender/village.py (BoardFence), модель 116104250203036.
-- Запускать после village_kit.luau. Можно повторять.
local ASSETS = game.ServerStorage.ZoneWorldAssets
local VEG = ASSETS.Vegetation
local VK = ASSETS.PropMeshes.Village
local W = workspace.ZoneWorld
local village = W.Regions.DriftersCamp
local CF, V3, RGB = CFrame.new, Vector3.new, Color3.fromRGB
local rng = Random.new(2611)
local Insert = game:GetService("InsertService")
local out: { string } = {}

-- 1. Заготовки. Середины сеток относительно корня: x отражён относительно Blender.
local MID: { [string]: Vector3 } = {
	Poplar1_Leaf = V3(0.0413, 33.8276, -1.4302), Poplar1_Wood = V3(0.6993, 23.0831, -1.3756),
	Poplar2_Leaf = V3(0.7517, 26.9695, -1.7148), Poplar2_Wood = V3(0.962, 18.9358, -1.2198),
	Weed1_Leaf = V3(-0.1086, 1.3571, 0.5337), Weed2_Leaf = V3(0.4651, 1.8621, -0.166),
}
if not VEG:FindFirstChild("Poplar1") then
	for _, d in Insert:LoadAsset(99939587767681):GetDescendants() do
		local mid = MID[d.Name]
		if mid and d:IsA("MeshPart") then
			local id, kind = d.Name:match("^(%w+)_(%a+)$")
			local m = VEG:FindFirstChild(id)
			if not m then
				m = Instance.new("Model")
				m.Name = id
				local p = Instance.new("Part")
				p.Name, p.Size, p.Transparency, p.Anchored = "_GroundPivot", V3(0.5, 0.2, 0.5), 1, true
				p.CanCollide, p.CanQuery, p.CanTouch, p.CFrame = false, false, false, CFrame.identity
				p.Parent = m
				m.PrimaryPart = p
				m.Parent = VEG
			end
			local c = d:Clone()
			c.Name, c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = kind, true, false, false, false
			c.CollisionFidelity = Enum.CollisionFidelity.Box
			c.RenderFidelity = Enum.RenderFidelity.Performance
			c.PivotOffset = CFrame.identity
			c.CFrame = CF(mid)
			c.Material = Enum.Material.Wood
			if kind == "Leaf" then
				local sa = c:FindFirstChildOfClass("SurfaceAppearance") or Instance.new("SurfaceAppearance")
				if c.TextureID ~= "" then sa.ColorMap = c.TextureID end
				sa.AlphaMode = Enum.AlphaMode.Transparency
				sa.Parent = c
				c.TextureID, c.DoubleSided, c.Material = "", true, Enum.Material.Plastic
				c.CastShadow = id:find("Poplar") ~= nil
			end
			c.Parent = m
		end
	end
end
if not VK:FindFirstChild("BoardFence") then
	for _, d in Insert:LoadAsset(116104250203036):GetDescendants() do
		local id, mat = d.Name:match("^Camp_(%a+)__(%a+)$")
		if id and d:IsA("MeshPart") then
			local set = VK:FindFirstChild(id) or Instance.new("Model")
			set.Name, set.Parent = id, VK
			local c = d:Clone()
			c.Name, c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = mat, true, false, false, false
			c.CollisionFidelity = Enum.CollisionFidelity.Box
			c.PivotOffset, c.Material, c.Color = CFrame.identity, Enum.Material.Wood, Color3.new(1, 1, 1)
			c.Parent = set
		end
	end
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
rp.IgnoreWater = true
local function ground(x: number, z: number): (number, Enum.Material?)
	local h = workspace:Raycast(V3(x, 120, z), V3(0, -200, 0), rp)
	if h then return h.Position.Y, h.Material end
	return 0, nil
end
local function folder(parent: Instance, name: string): Folder
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name, f.Parent = name, parent
	return f
end
local function plant(parent: Instance, id: string, x: number, z: number, scale: number)
	local c = VEG[id]:Clone()
	local sa = c.Leaf:FindFirstChildOfClass("SurfaceAppearance")
	if sa and id:find("Tuft") then sa.Color = RGB(255, 206, 142) end
	if sa and id:find("Weed") then sa.Color = RGB(255, 236, 186) end
	c:ScaleTo(scale)
	c:PivotTo(CF(x, (ground(x, z)), z) * CFrame.Angles(0, rng:NextNumber() * 6.28, 0))
	c._GroundPivot:Destroy()
	c.Parent = parent
end

-- 2. Заборы улицы: x, начало и конец по z, калитка напротив двери
local fence = folder(village.Props, "StreetFence")
local weeds = folder(village.Props, "Weeds")
for _, r in { { -17.6, -34, -2, -18.1 }, { -17.6, -74, -42, -55.9 }, { 17.6, -28, 4, -13.3 }, { 17.6, -72, -38, -58.7 } } do
	local x, side = r[1], math.sign(r[1])
	for _, run in { { r[2], r[4] - 3 }, { r[4] + 3, r[3] } } do
		local len = run[2] - run[1]
		local n = math.max(1, math.round(len / 8))
		local step = len / n
		for i = 1, n do
			local z = run[1] + (i - 0.5) * step
			local y = math.min(ground(x, z - step / 2), ground(x, z), (ground(x, z + step / 2)))
			local at = CF(x, y, z) * CFrame.Angles(0, math.rad(90 * side), 0)
			local m = Instance.new("Model")
			m.Name = if rng:NextNumber() < 0.34 then "BoardFenceOld" else "BoardFence"
			local shade = rng:NextNumber(0.86, 1)
			for _, p in VK[m.Name]:GetChildren() do
				local c = p:Clone()
				c.Size = p.Size * V3(step / 8, 1, 1)
				c.CFrame = at * CF(p.Position * V3(step / 8, 1, 1))
				local sa = c:FindFirstChildOfClass("SurfaceAppearance")
				if sa then sa.Color = Color3.new(shade * 0.92, shade * 0.95, shade) end
				c.Parent = m
			end
			local s = Instance.new("Part")
			s.Name, s.Anchored, s.Transparency, s.CastShadow, s.CanTouch = "Stop", true, 1, false, false
			s.Material, s.Size, s.CFrame = Enum.Material.Wood, V3(step, 4.6, 0.4), at * CF(0, 2.3, 0)
			s.Parent = m
			m.WorldPivot = at
			m.Parent = fence
			for _, off in { 1.3, -1.5 } do
				for _ = 1, 2 do plant(weeds, if rng:NextNumber() < 0.6 then "Weed1" else "Tuft2", x + off * side * rng:NextNumber(0.7, 1.4), z + rng:NextNumber(-0.5, 0.5) * step, rng:NextNumber(0.5, 0.85)) end
			end
		end
	end
end
task.wait()

-- 3. Тополя над деревней: только там, где рядом нет построек, дороги и других деревьев
local over = OverlapParams.new()
over.FilterType = Enum.RaycastFilterType.Exclude
local SOIL = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Ground] = true }
local trees = folder(village.Props, "Poplars")
over.FilterDescendantsInstances = { workspace.Terrain, trees, weeds }
local planted: { Vector3 } = {}
local function poplar(parent: Instance, x: number, z: number, scale: number): boolean
	local y, mat = ground(x, z)
	if not mat or not SOIL[mat] then return false end
	for _, p in planted do if (p - V3(x, 0, z)).Magnitude < 13 then return false end end
	for _, d in workspace:GetPartBoundsInBox(CF(x, y + 5, z), V3(5.5, 8, 5.5), over) do
		if d.CanCollide or d.Transparency < 1 then return false end
	end
	-- крона не должна проходить сквозь крышу
	for _, d in workspace:GetPartBoundsInBox(CF(x, y + 18, z), V3(13, 16, 13), over) do
		if d.Transparency < 1 and not (d.Parent and d.Parent.Name:match("^Prop_%a+Tree$")) then return false end
	end
	plant(parent, if rng:NextNumber() < 0.5 then "Poplar1" else "Poplar2", x, z, scale)
	local t = Instance.new("Part")
	t.Name, t.Shape, t.Anchored, t.Transparency, t.CastShadow, t.CanTouch = "Trunk", Enum.PartType.Cylinder, true, 1, false, false
	t.Material, t.Size, t.CFrame = Enum.Material.Wood, V3(20, 2 * scale, 2 * scale), CF(x, y + 8, z) * CFrame.Angles(0, 0, math.pi / 2)
	t.Parent = parent
	table.insert(planted, V3(x, 0, z))
	return true
end
for _ = 1, 900 do
	if #planted >= 16 then break end
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	poplar(trees, side * rng:NextNumber(20, 72), rng:NextNumber(-96, 34), rng:NextNumber(0.72, 1.05))
end
table.insert(out, "тополей в деревне " .. #planted)
task.wait()

-- 4. Часть сухостоя вдоль дорог и в глуши тоже тополя. Ствол-упор и точка дерева остаются прежними.
local swapped, i = 0, 0
local ready = ASSETS:GetAttribute("PoplarsPlanted") == true -- при повторном запуске лес не меняется
for _, root in if ready then {} else { W.Roadside, W.Wilds, W.Regions } do
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and m.Name == "Prop_DeadTree" and m:FindFirstChild("Trunk") and not m:GetAttribute("Poplar") then
			i += 1
			if i % 3 == 0 then
				for _, d in m:GetChildren() do if d.Name ~= "Trunk" and d.Name ~= "_GroundPivot" then d:Destroy() end end
				local v = VEG[if i % 2 == 0 then "Poplar1" else "Poplar2"]:Clone()
				v:ScaleTo(m:GetScale() * rng:NextNumber(0.6, 0.85))
				v:PivotTo(m:GetPivot() * CFrame.Angles(0, rng:NextNumber() * 6.28, 0))
				for _, k in { "Wood", "Leaf" } do v[k].Parent = m end
				m:SetAttribute("Poplar", true)
				v:Destroy()
				swapped += 1
				if swapped % 60 == 0 then task.wait() end
			end
		end
	end
end
ASSETS:SetAttribute("PoplarsPlanted", true)
table.insert(out, ("сухостой: %d новых из %d"):format(swapped, i))

-- 5. Трава под ногами: к двум пучкам добавлен бурьян, зелень уходит в охру
local grass = game.ReplicatedStorage.Zone.WorldAssets.Grass
local weed = grass:FindFirstChild("Weed1") or VEG.Weed1.Leaf:Clone()
weed.Name, weed.Parent = "Weed1", grass
weed.Size = VEG.Weed1.Leaf.Size * 0.72
for _, g in grass:GetChildren() do
	local sa = g:FindFirstChildOfClass("SurfaceAppearance")
	if sa then sa.Color = if g.Name == "Weed1" then RGB(255, 236, 186) else RGB(255, 206, 142) end
end
for _, d in W.Undergrowth:GetDescendants() do
	if d:IsA("SurfaceAppearance") and d.Parent and d.Parent.Parent then
		d.Color = if d.Parent.Parent.Name:find("Tuft") then RGB(255, 214, 158) else RGB(255, 206, 160)
	end
end
for name, c in { Grass = RGB(164, 128, 104), LeafyGrass = RGB(140, 100, 72), Ground = RGB(156, 128, 104), Mud = RGB(142, 118, 98), Asphalt = RGB(124, 126, 130) } :: { [string]: Color3 } do
	workspace.Terrain:SetMaterialColor((Enum.Material :: any)[name], c)
end
-- 6. Краска на домах: выцветшая, без изумрудной зелени (те же цвета, что в village_kit.luau)
local FADE = { [RGB(190, 230, 150):ToHex()] = RGB(214, 196, 128), [RGB(255, 255, 255):ToHex()] = RGB(232, 226, 212), [RGB(255, 206, 140):ToHex()] = RGB(235, 184, 124) }
for _, d in W:GetDescendants() do
	if d:IsA("SurfaceAppearance") and (d.Parent :: Instance).Name == "Paint" then
		local to = FADE[d.Color:ToHex()]
		if to then d.Color = to end
	end
end
return table.concat(out, "\n")
