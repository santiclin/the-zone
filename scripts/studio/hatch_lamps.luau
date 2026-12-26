-- Над люками и спусками висели голые светящиеся кубики (Beacon). Теперь это фонарь: стойка, колпак и стекло.
-- Запуск: Studio, режим Edit. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")
local V = Vector3.new
local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { workspace.Terrain }
terrainOnly.IgnoreWater = true
local n = 0
local lines = {}
for _, portal in CollectionService:GetTagged("Zone_Portal") do
	if not portal:IsDescendantOf(workspace) then
		continue
	end
	local model = if portal:IsA("Model") then portal else portal.Parent
	local glass = model:FindFirstChild("Beacon")
	if not (glass and glass:IsA("BasePart")) then
		continue
	end
	local old = model:FindFirstChild("LampPost")
	if old then
		old:Destroy()
	end
	-- люк у НИИ «Колос» был засыпан землёй целиком: поднимаем раму над землёй
	local frame = model:FindFirstChild("Frame")
	if frame and frame:IsA("BasePart") and model:IsA("Model") then
		local ground = workspace:Raycast(frame.Position + V(0, 25, 0), V(0, -60, 0), terrainOnly)
		local over = if ground then frame.Position.Y + frame.Size.Y / 2 - ground.Position.Y else 1
		if over < 0.4 then
			model:PivotTo(model:GetPivot() + V(0, 1 - over, 0))
			table.insert(lines, ("%s поднят на %.1f"):format(portal.Name, 1 - over))
		end
	end
	local top = glass.Position
	local post = Instance.new("Model")
	post.Name = "LampPost"
	local function part(name: string, size: Vector3, at: Vector3)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Material = Enum.Material.CorrodedMetal
		p.Color = Color3.fromRGB(74, 70, 64)
		p.Size = size
		p.CFrame = CFrame.new(at)
		p.Parent = post
	end
	-- до чего тянется стойка
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { glass }
	local hit = workspace:Raycast(top - V(0, 0.4, 0), V(0, -14, 0), params)
	local foot = if hit then hit.Position.Y else top.Y - 3
	local tall = top.Y - 0.3 - foot + 0.2
	part("Pole", V(0.2, tall, 0.2), V(top.X, foot - 0.2 + tall / 2, top.Z))
	part("Plate", V(0.7, 0.12, 0.7), V(top.X, foot + 0.05, top.Z))
	part("Seat", V(0.5, 0.1, 0.5), V(top.X, top.Y - 0.3, top.Z))
	part("Cap", V(0.62, 0.14, 0.62), V(top.X, top.Y + 0.3, top.Z))
	for _, s in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		part("Rib", V(0.06, 0.56, 0.06), V(top.X + s[1] * 0.21, top.Y, top.Z + s[2] * 0.21))
	end
	glass.Size = V(0.3, 0.46, 0.3)
	glass.CanCollide = false
	post.Parent = model
	n += 1
	table.insert(lines, ("%s стойка %.1f"):format(portal.Name, tall))
end
return n .. "\n" .. table.concat(lines, "\n")
