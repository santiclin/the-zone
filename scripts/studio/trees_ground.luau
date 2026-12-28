-- ART:trees_ground
-- Деревья, у которых низ ствола не доходит до земли хотя бы с одной стороны, опускаются в грунт.
-- Сосна с обрыва над входом в бункер Пидоровича переезжает на ровный верх холма.
-- Запуск: Edit, сам по себе. Можно повторять.
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function ground(x: number, z: number): number
	local h = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), rp)
	return if h then h.Position.Y else math.huge
end
local WORLD = workspace.ZoneWorld
for _, m in WORLD.Regions.DriftersCamp.Foliage:GetChildren() do
	local p = m:IsA("Model") and m.Name == "Prop_PineTree" and m:GetPivot().Position
	if p and (p * Vector3.new(1, 0, 1) - Vector3.new(-58.8, 0, 73.5)).Magnitude < 2 then
		local x, z = -53.5, 85
		m:PivotTo(m:GetPivot().Rotation + Vector3.new(x, ground(x, z) - 0.3, z))
	end
end
local n, moved = 0, 0
for _, m in WORLD:GetDescendants() do
	local wood = m:IsA("Model") and m:FindFirstChild("Leaf") and m:FindFirstChild("Wood")
	if not (wood and wood:IsA("BasePart")) then continue end
	local kind = false
	for _, word in { "Tree", "Pine", "Birch", "Poplar", "Dead" } do kind = kind or m.Name:find(word) ~= nil end
	if not kind then continue end
	n += 1
	if n % 400 == 0 then task.wait() end
	local p, low = m:GetPivot().Position, wood.Position.Y - wood.Size.Y / 2
	local least = math.huge
	for _, o in { { 0, 0 }, { 1.5, 0 }, { -1.5, 0 }, { 0, 1.5 }, { 0, -1.5 } } do least = math.min(least, ground(p.X + o[1], p.Z + o[2])) end
	if least < math.huge and low > least - 0.1 then
		m:PivotTo(m:GetPivot() + Vector3.new(0, least - 0.6 - low, 0))
		moved += 1
	end
end
return "деревьев " .. n .. ", опущено " .. moved
