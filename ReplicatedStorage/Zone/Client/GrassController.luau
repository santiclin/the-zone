--!strict
-- Сухая трава вокруг игрока. Пучки берутся из запаса и переставляются по сетке при ходьбе,
-- поэтому их число не растёт с размером карты.
local CELL = 3.4
local RADIUS = 62
local PER_STEP = 90 -- сколько клеток обрабатывать за кадр
local SOIL: { [Enum.Material]: number } = {
	[Enum.Material.Grass] = 0.92,
	[Enum.Material.LeafyGrass] = 0.5,
	[Enum.Material.Ground] = 0.1,
	[Enum.Material.Mud] = 0.06,
}
local HIDDEN = CFrame.new(0, -5000, 0)
local DULL = Color3.new(0.6, 0.76, 0.74) -- у ЧАЭС трава бурая и тусклая, без осенней рыжины

local function start(assets: Instance)
	local source = assets:WaitForChild("Grass", 20)
	if not source then
		return
	end
	local kinds: { BasePart } = {}
	for _, child in source:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(kinds, child)
		end
	end
	if #kinds == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "ZoneGrass"
	folder.Parent = workspace

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	local pools: { { BasePart } } = {}
	for i in kinds do
		pools[i] = {}
	end
	local station: BasePart? = nil
	local function tint(at: Vector3): Color3
		local place = station
		if not place then
			return Color3.new(1, 1, 1)
		end
		local d = place.CFrame:PointToObjectSpace(at)
		return if math.abs(d.X) < place.Size.X / 2 + 40 and math.abs(d.Z) < place.Size.Z / 2 + 10 then DULL else Color3.new(1, 1, 1)
	end
	-- клетка -> занятый пучок; false: место проверено, травы нет
	local cells: { [string]: { part: BasePart?, kind: number, x: number, z: number } } = {}
	local queue: { { x: number, z: number, key: string } } = {}
	local lastX, lastZ = math.huge, math.huge

	local function free(cell: { part: BasePart?, kind: number, x: number, z: number })
		local part = cell.part
		if part then
			part.CFrame = HIDDEN
			table.insert(pools[cell.kind], part)
		end
	end

	local function grow(x: number, z: number, y: number): (BasePart?, number)
		local rng = Random.new(x * 73856093 % 2147483 + z * 19349663 % 2147483)
		local kind = rng:NextInteger(1, #kinds)
		local at = Vector3.new((x + rng:NextNumber(-0.45, 0.45)) * CELL, y + 26, (z + rng:NextNumber(-0.45, 0.45)) * CELL)
		local hit = workspace:Raycast(at, Vector3.new(0, -70, 0), params)
		if not hit or hit.Instance ~= workspace.Terrain or hit.Normal.Y < 0.8 then
			return nil, kind
		end
		if rng:NextNumber() > (SOIL[hit.Material] or 0) then
			return nil, kind
		end
		local base = kinds[kind]
		local scale = rng:NextNumber(0.55, 1.05)
		local part = table.remove(pools[kind])
		if not part then
			local clone = base:Clone()
			clone.Anchored = true
			clone.CanCollide = false
			clone.CanTouch = false
			clone.CanQuery = false
			clone.CastShadow = false
			clone.Parent = folder
			part = clone
		end
		local grass = part :: BasePart
		grass.Size = base.Size * scale
		grass.CFrame = CFrame.new(hit.Position + Vector3.new(0, base.Size.Y * scale * 0.46, 0))
			* CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0)
		local skin, first = grass:FindFirstChildOfClass("SurfaceAppearance"), base:FindFirstChildOfClass("SurfaceAppearance")
		if skin and first then
			local c, t = first.Color, tint(hit.Position)
			skin.Color = Color3.new(c.R * t.R, c.G * t.G, c.B * t.B)
		end
		return grass, kind
	end

	game:GetService("RunService").Heartbeat:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		local cx, cz = math.round(eye.X / CELL), math.round(eye.Z / CELL)
		if math.abs(cx - lastX) + math.abs(cz - lastZ) >= 2 then
			lastX, lastZ = cx, cz
			if not station then
				local world = workspace:FindFirstChild("ZoneWorld")
				local markers = world and world:FindFirstChild("WorldMarkers")
				local found = markers and markers:FindFirstChild("Region_CentralZone")
				station = if found and found:IsA("BasePart") then found else nil
			end
			local r = math.floor(RADIUS / CELL)
			for key, cell in cells do
				if (cell.x - cx) ^ 2 + (cell.z - cz) ^ 2 > (r + 2) ^ 2 then
					free(cell)
					cells[key] = nil
				end
			end
			table.clear(queue)
			for x = cx - r, cx + r do
				for z = cz - r, cz + r do
					local key = x .. ":" .. z
					if (x - cx) ^ 2 + (z - cz) ^ 2 <= r * r and not cells[key] then
						table.insert(queue, { x = x, z = z, key = key })
					end
				end
			end
			-- ближние клетки в конце списка: они заполняются первыми
			table.sort(queue, function(a, b)
				return (a.x - cx) ^ 2 + (a.z - cz) ^ 2 > (b.x - cx) ^ 2 + (b.z - cz) ^ 2
			end)
		end
		for _ = 1, math.min(PER_STEP, #queue) do
			local job = table.remove(queue)
			if job then
				local part, kind = grow(job.x, job.z, eye.Y)
				cells[job.key] = { part = part, kind = kind, x = job.x, z = job.z }
			end
		end
	end)
end

return { start = start }
