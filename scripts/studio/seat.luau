-- ART:seat
-- Растения и мелочи, повисшие в воздухе после правок рельефа и мебели: ставит на землю, на стол или на пол.
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди. Можно повторять: то, что уже стоит, не двигается.
local function low(p: BasePart): number
	local c, s = p.CFrame, p.Size / 2
	return p.Position.Y - (math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z)
end
local function bottom(m: Instance): number
	if m:IsA("BasePart") then return low(m) end
	local b = math.huge
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then b = math.min(b, low(d)) end
	end
	return b
end
local moved = { tree = 0, plant = 0, thing = 0, quest = 0 }
-- 1. Деревья, кусты, трава: низ не выше самой низкой точки земли под стволом
local GREEN = { Tuft = 1.4, Bush = 1.6, Weed = 1.2, Reed = 1.2, Poplar = 1.4 }
local n = 0
for _, m in WORLD:GetDescendants() do
	if not m:IsA("Model") then continue end
	local trunk = m:FindFirstChild("Trunk")
	local kind = m.Name:gsub("%d+$", "")
	if not trunk and not GREEN[kind] then continue end
	n += 1
	if n % 1500 == 0 then task.wait() end
	local pivot = m:FindFirstChild("_GroundPivot")
	local cf = m:GetBoundingBox()
	local at = if trunk and pivot then (pivot :: BasePart).Position elseif trunk then m:GetPivot().Position else cf.Position
	local wood = m:FindFirstChild("Wood")
	local base = if wood then low(wood :: BasePart) else bottom(m)
	local r = if trunk then 1.1 else 0.5
	local y = math.huge
	for _, k in { { 0, 0 }, { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r } } do y = math.min(y, (ground(at.X + k[1], at.Z + k[2]))) end
	local gap = base - y
	-- у земли низ дерева уходит в неё на полтора stud, куст и трава на ладонь
	if gap > (if trunk then -0.25 else 0.12) and gap < 60 then
		m:PivotTo(m:GetPivot() - V3(0, gap + (if trunk then 1 else 0.15), 0))
		if trunk then moved.tree += 1 else moved.plant += 1 end
	end
end
-- 2. Настольные мелочи: на столешницу под ними
local SMALL = { Lantern = true, Papers = true, Can = true, Radio = true, Lamp = true, Mug = true, Book = true, GasMask = true, Backpack = true }
local under = RaycastParams.new()
under.FilterType, under.IgnoreWater = Enum.RaycastFilterType.Exclude, true
local function top(hit: RaycastResult): number
	local m = hit.Instance.Parent
	if m and m:IsA("Model") and (hit.Instance.Name == "Solid" or hit.Instance.Name == "Stop") and #m:GetChildren() < 20 then
		local y = -math.huge
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p.Transparency < 1 then y = math.max(y, p.Position.Y + p.Size.Y / 2) end
		end
		if math.abs(y - hit.Position.Y) < 0.4 then return y end -- короб столкновений чуть ниже самой столешницы
	end
	return hit.Position.Y
end
for _, m in WORLD:GetDescendants() do
	if not SMALL[m.Name] or m.Parent.Name == "Headgear" or not (m:IsA("Model") or (m:IsA("BasePart") and not m.Parent:IsA("Model"))) then continue end
	local cf, size
	if m:IsA("Model") then cf, size = m:GetBoundingBox() else cf, size = m.CFrame, m.Size end
	if math.max(size.X, size.Y, size.Z) > 3.4 then continue end
	local b = bottom(m)
	under.FilterDescendantsInstances = { m }
	local hit = workspace:Raycast(V3(cf.X, b + 0.3, cf.Z), V3(0, -1.6, 0), under)
	if hit then
		local gap = b - top(hit)
		if gap > 0.03 and gap < 1.2 then
			m:PivotTo(m:GetPivot() - V3(0, gap - 0.01, 0))
			moved.thing += 1
		end
	end
end
-- 3. Предметы заданий
local function set(region: string, name: string, p: Vector3)
	local m = (WORLD.Regions :: any)[region]:FindFirstChild(name, true)
	if not m then return end
	local cf = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + p - V3(cf.X, bottom(m), cf.Z))
	moved.quest += 1
end
do -- заметки разведчика бумажные: стопка листов на столе в хижине вместо планшета
	local m = (WORLD.Regions :: any).DriftersCamp:FindFirstChild("Quest_scout_notes", true)
	for _, n in { "ZoneSkin", "Screen", "Papers" } do
		local d = m:FindFirstChild(n)
		if d then d:Destroy() end
	end
	local case = m.PDACase
	local glow = case:FindFirstChildOfClass("PointLight")
	if glow then glow:Destroy() end
	case.Transparency, case.Size = 1, V3(1.2, 0.3, 1.5)
	case.CFrame = CF(39.6, 17.1, -48.2) * yaw(24)
	furn(m, "Papers", CF(39.6, 16.95, -48.2) * yaw(24), { solid = false })
	moved.quest += 1
end
for _, q in { { "Zaton", "Quest_watch_pda" }, { "VehicleGraveyard", "Quest_hot_container" }, { "DeadForest", "Quest_for_drifter_beacon" }, { "DriftersCamp", "Loot_vil_stash_bunkerroof03" }, { "Radar", "Loot_radar_stash_antenna" }, { "ResidentialDistrict", "Loot_prip_stash_stadium" }, { "ResidentialDistrict", "Loot_prip_stash_store" }, { "RailwayStation", "Loot_rail_stash_bridge" } } do
	local m = (WORLD.Regions :: any)[q[1]]:FindFirstChild(q[2], true)
	if m then
		local cf = m:GetBoundingBox()
		under.FilterDescendantsInstances = { m, WORLD.WorldMarkers }
		local hit = workspace:Raycast(V3(cf.X, bottom(m) + 0.5, cf.Z), V3(0, -4, 0), under)
		if hit and bottom(m) - hit.Position.Y > 0.05 then set(q[1], q[2], V3(cf.X, hit.Position.Y, cf.Z)) end
	end
end
-- костры: опора модели выше камней, поэтому часть кострищ висела над землёй
local fires = 0
do
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.RespectCanCollide = true
	for _, st in workspace:GetDescendants() do
		if st.Name == "FireStones" and st:IsA("BasePart") and st.Parent and st.Parent:IsA("Model") then
			local m = st.Parent :: Model
			rp.FilterDescendantsInstances = { m }
			local hit = workspace:Raycast(st.Position + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0), rp)
			local gap = if hit then st.Position.Y - st.Size.Y / 2 - hit.Position.Y else 0
			if gap > 0.15 then
				m:PivotTo(m:GetPivot() - Vector3.new(0, gap + 0.12, 0))
				fires += 1
			end
		end
	end
end
return ("деревья %d, трава и кусты %d, мелочи %d, предметы заданий %d"):format(moved.tree, moved.plant, moved.thing, moved.quest) .. (", костры %d"):format(fires)
