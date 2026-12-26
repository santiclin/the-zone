-- ART:camp_props
-- Брёвна у костра и колодец в лагере бродяг. Сетки: scripts/blender/camp.py (logs, well), стенды ArtStaging.Camp_Logs и Camp_Well.
-- Прежние детали остаются невидимыми упорами. Можно запускать повторно.
local CS = game:GetService("CollectionService")
local lib = game.ServerStorage.ZoneWorldAssets.PropMeshes
local camp = workspace.ZoneWorld:FindFirstChild("DriftersCamp", true)
local out = {}

-- 1. Наборы в PropMeshes: начало координат на земле под серединой предмета
local stage = workspace:FindFirstChild("ArtStaging")
for _, g in { "Camp_Logs", "Camp_Well" } do
	local model = stage and stage:FindFirstChild(g)
	if model then
		local sets = {}
		for _, d in model:GetDescendants() do
			local name, mat = d.Name:match("^(Camp_%a+)__(%a+)$")
			if name and d:IsA("MeshPart") then
				local set = sets[name]
				if not set then
					local old = lib:FindFirstChild(name)
					if old then old:Destroy() end
					set = Instance.new("Model")
					set.Name = name
					sets[name] = set
				end
				local c = d:Clone()
				c.Name, c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = mat, true, false, false, false
				c.CollisionFidelity = Enum.CollisionFidelity.Box
				c.PivotOffset = CFrame.identity
				c.Material = if mat == "Iron" then Enum.Material.CorrodedMetal elseif mat == "Stone" then Enum.Material.Rock else Enum.Material.Wood
				c.Color = if mat == "Stone" then Color3.fromRGB(176, 172, 160) else Color3.new(1, 1, 1)
				c.Parent = set
			end
		end
		for _, set in sets do set.Parent = lib end
	end
end
local function put(parent, name, set, at)
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = name
	for _, p in lib[set]:GetChildren() do
		local c = p:Clone()
		c.CFrame = at * p.CFrame
		c.Parent = m
	end
	m.Parent = parent
	return m
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function ground(x, z)
	local r = workspace:Raycast(Vector3.new(x, 40, z), Vector3.new(0, -60, 0), rp)
	return if r then r.Position.Y else 14
end

-- 2. Сиденья: полукругом вокруг костра, лицом к огню
local fire = Vector3.new(4, 0, 14)
local SETS = { CampLog_1 = "Camp_SeatHewn", CampLog_2 = "Camp_Bench", CampLog_3 = "Camp_LogRough", CampLog_4 = "Camp_SeatHewn" }
local props = camp.Props
for name, set in SETS do
	local d = props:FindFirstChild(name)
	local log = d and (if d:IsA("BasePart") then d else d:FindFirstChildWhichIsA("BasePart", true))
	if log then
		local at = log.Position
		local flat = Vector3.new(at.X, 0, at.Z)
		for _, k in d:GetDescendants() do if k.Name == "ZoneSkin" then k:Destroy() end end
		local holder = if d:IsA("BasePart") then d.Parent else d
		local y = math.min(ground(at.X, at.Z), ground(at.X + 2, at.Z), ground(at.X - 2, at.Z), ground(at.X, at.Z + 2), ground(at.X, at.Z - 2))
		local face = CFrame.lookAt(flat, 2 * flat - fire) + Vector3.new(0, y - 0.06, 0) -- сучья за спиной сидящего
		put(holder, name .. "_Skin", set, face)
		-- упор: простой брус по высоте сиденья
		local top = if set == "Camp_Bench" then 1.42 elseif set == "Camp_SeatHewn" then 1.12 else 1.4
		log.Shape = Enum.PartType.Block
		log.Size = Vector3.new(6.2, top, 1.2)
		log.CFrame = face * CFrame.new(0, top / 2, 0)
		log.Transparency, log.CastShadow, log.CanCollide = 1, false, true
		table.insert(out, ("%s y=%.2f"):format(name, y))
	end
end
do -- чурбак с поленьями сбоку от костра
	local x, z = 10.6, 11.4
	put(props, "CampStump", "Camp_Stump", CFrame.new(x, ground(x, z) - 0.05, z) * CFrame.Angles(0, 0.7, 0))
	local c = props:FindFirstChild("CampStump_Stop") or Instance.new("Part")
	c.Name, c.Anchored, c.Transparency, c.CastShadow, c.CanTouch = "CampStump_Stop", true, 1, false, false
	c.Material, c.Size, c.CFrame = Enum.Material.Wood, Vector3.new(1.3, 1.3, 1.3), CFrame.new(x, ground(x, z) + 0.6, z)
	c.Parent = props
end

-- 3. Колодец
local well = camp:FindFirstChild("Village_WaterWell", true)
local base = well:FindFirstChild("WellBase", true)
local at = base.Position
local y = math.min(ground(at.X + 3, at.Z), ground(at.X - 3, at.Z), ground(at.X, at.Z + 3), ground(at.X, at.Z - 3))
for _, d in well:GetDescendants() do
	if d:IsA("BasePart") and not d:FindFirstAncestor("WellSkin") then
		d.Transparency, d.CastShadow, d.CanCollide, d.CanQuery = 1, false, false, false
	elseif d:IsA("Decal") then
		d.Transparency = 1
	end
end
for _, d in well:GetDescendants() do if d.Name == "ZoneSkin" then d:Destroy() end end
put(well, "WellSkin", "Camp_Well", CFrame.new(at.X, y - 0.05, at.Z) * CFrame.Angles(0, math.rad(20), 0))
local function stop(name, size, offset)
	local c = well:FindFirstChild(name) or Instance.new("Part")
	c.Name, c.Anchored, c.Transparency, c.CastShadow, c.CanTouch, c.CanCollide, c.CanQuery = name, true, 1, false, false, true, true
	c.Material, c.Size = Enum.Material.Wood, size
	c.CFrame = CFrame.new(at.X, y, at.Z) * CFrame.Angles(0, math.rad(20), 0) * offset
	c.Parent = well
end
stop("WellStop", Vector3.new(4.7, 3.5, 4.7), CFrame.new(0, 1.75, 0))
stop("WellPostL", Vector3.new(0.5, 8, 0.5), CFrame.new(-2.42, 4, 0))
stop("WellPostR", Vector3.new(0.5, 8, 0.5), CFrame.new(2.42, 4, 0))
table.insert(out, ("колодец y=%.2f тегов %d"):format(y, #CS:GetTags(well)))
return table.concat(out, "\n")
