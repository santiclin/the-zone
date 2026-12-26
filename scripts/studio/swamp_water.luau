-- Вода на болотах: заводи под мостками, вокруг хижин и между деревьями. Глубина по пояс, плыть не нужно.
-- Сухими остаются сходни, костёр, люк в «Бету», бункер, стволы деревьев и логова.
-- Запуск: Studio, режим Edit, после swamp_quiet.luau (сходни). Повторный запуск начинает со снимка сухого
-- рельефа (ServerStorage.ZoneWorldAssets.SwampBefore). После запуска сохранить место.
local T = workspace.Terrain
local M = Enum.Material
local V = Vector3.new
local swamps = workspace.ZoneWorld.Regions.Swamps
local X0, X1, Z0, Z1 = -540, -288, -188, 64 -- кратно 4
local Y0, Y1 = -4, 8
local BANK = 5.8 -- выше этой отметки берег, там не копаем

-- ============================================================ снимок
local store = game.ServerStorage.ZoneWorldAssets
local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
local saved = store:FindFirstChild("SwampBefore")
if saved then
	T:PasteRegion(saved, corner, true)
else
	saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
	saved.Name = "SwampBefore"
	saved.Parent = store
end

-- ============================================================ что нельзя затопить: {x, z, радиус}
local dry: { { number } } = {}
local function keep(position: Vector3, radius: number)
	table.insert(dry, { position.X, position.Z, radius })
end
for _, item in workspace:GetPartBoundsInBox(CFrame.new((X0 + X1) / 2, 7, (Z0 + Z1) / 2), V(X1 - X0, 12, Z1 - Z0)) do
	if item == T then
		continue
	end
	local name = item.Name
	local path = item:GetFullName()
	if name == "Trunk" then
		keep(item.Position, 3.5)
	elseif name == "Ramp" then
		-- у клина низкий край впереди: сухой нужна площадка перед ним
		local size = item.Size.Z / 2
		keep((item.CFrame * CFrame.new(0, 0, -size)).Position, 7)
		keep(item.Position, 3)
	elseif string.find(path, "Campfire") or name == "Bark" or name == "FireLogs" then
		keep(item.Position, 9)
	elseif string.find(path, "Portal_") or name == "Hatch" or name == "Pad" then
		keep(item.Position, 10)
	elseif string.find(path, "Swamp_MobileBunker") then
		keep(item.Position, 22)
	elseif string.find(name, "Spawn_") then
		keep(item.Position, 9)
	end
end
for _, anomaly in swamps.GameplayHooks:GetChildren() do
	if string.find(anomaly.Name, "^Anomaly_") then
		keep(anomaly:GetPivot().Position, 8) -- пятно аномалии лежит на земле
	end
end

-- мостки тянут воду к себе
local walks: { { any } } = {}
for _, walk in swamps.Architecture:GetChildren() do
	if walk.Name == "SwampBoardwalk" then
		table.insert(walks, { walk.Planks.CFrame, walk.Planks.Size.Z / 2 })
	end
end
local function nearWalk(x: number, z: number): number
	local best = 1e4
	for _, w in walks do
		local at = w[1]:PointToObjectSpace(V(x, w[1].Position.Y, z))
		local past = math.max(0, math.abs(at.Z) - w[2])
		best = math.min(best, math.sqrt(at.X * at.X + past * past))
	end
	return best
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { T }
params.IgnoreWater = true
local function height(x: number, z: number): number
	local hit = workspace:Raycast(V(x, 60, z), V(0, -90, 0), params)
	return if hit then hit.Position.Y else 99
end

-- ============================================================ где вода
local NX, NZ = (X1 - X0) / 4, (Z1 - Z0) / 4
local pool: { { boolean } } = {}
local function cell(i: number, k: number): (number, number)
	return X0 + i * 4 - 2, Z0 + k * 4 - 2
end
for i = 1, NX do
	pool[i] = {}
	for k = 1, NZ do
		local x, z = cell(i, k)
		pool[i][k] = false
		if i <= 2 or k <= 2 or i >= NX - 1 or k >= NZ - 1 then
			continue
		end
		local n = math.noise(x / 38, z / 38, 7.3) + 0.35 * math.noise(x / 13, z / 13, 2.1)
		local score = n + 0.05 + 0.55 * math.clamp(1 - nearWalk(x, z) / 14, 0, 1)
		if score <= 0 then
			continue
		end
		local free = true
		for _, d in dry do
			local dx, dz = x - d[1], z - d[2]
			if dx * dx + dz * dz < d[3] * d[3] then
				free = false
				break
			end
		end
		if free then
			for _, s in { { 0, 0 }, { 5, 0 }, { -5, 0 }, { 0, 5 }, { 0, -5 } } do
				if height(x + s[1], z + s[2]) > BANK then
					free = false
					break
				end
			end
		end
		pool[i][k] = free
	end
	if i % 10 == 0 then
		task.wait()
	end
end
-- одиночные лужицы убираем, одиночные кочки затапливаем
local function around(i: number, k: number): number
	local n = 0
	for a = -1, 1 do
		for b = -1, 1 do
			if (a ~= 0 or b ~= 0) and pool[i + a] and pool[i + a][k + b] then
				n += 1
			end
		end
	end
	return n
end
for i = 2, NX - 1 do
	for k = 2, NZ - 1 do
		if pool[i][k] and around(i, k) < 3 then
			pool[i][k] = false
		end
	end
end

-- ============================================================ копаем и наливаем
-- Вода и грунт лежат в клетке отдельными слоями: WriteVoxels с водой грунт не убирает, поэтому пишем каналами.
local CHANNELS = { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" }
local region = Region3.new(V(X0, Y0, Z0), V(X1, Y1, Z1))
local data = T:ReadVoxelChannels(region, 4, CHANNELS)
local wet = 0
for i = 1, NX do
	for k = 1, NZ do
		if pool[i][k] then
			wet += 1
			local deep = around(i, k) >= 6
			data.SolidMaterial[i][1][k] = M.Mud
			data.SolidOccupancy[i][1][k] = 1
			data.SolidMaterial[i][2][k] = M.Mud
			data.SolidOccupancy[i][2][k] = if deep then 0 else 0.2 -- у берега мельче
			data.LiquidOccupancy[i][2][k] = 1
			data.SolidOccupancy[i][3][k] = 0
		end
	end
end
-- берег зеленеет: у самой воды трава, дальше пятнами
for i = 2, NX - 1 do
	for k = 2, NZ - 1 do
		if pool[i][k] then
			continue
		end
		local x, z = cell(i, k)
		local n = math.noise(x / 17, z / 17, 4.4)
		local green = if around(i, k) > 0 then n > -0.25 else n > 0.12
		if green then
			for level = 3, 2, -1 do
				if data.SolidOccupancy[i][level][k] > 0.02 then
					data.SolidMaterial[i][level][k] = if n > 0.2 then M.LeafyGrass else M.Grass
					break
				end
			end
		end
	end
end
T:WriteVoxelChannels(region, 4, {
	SolidMaterial = data.SolidMaterial,
	SolidOccupancy = data.SolidOccupancy,
	LiquidOccupancy = data.LiquidOccupancy,
})
local check = T:ReadVoxelChannels(region, 4, CHANNELS)
local laid = 0
for i = 1, NX do
	for k = 1, NZ do
		if pool[i][k] and check.LiquidOccupancy[i][2][k] > 0.9 and check.SolidOccupancy[i][2][k] < 0.3 then
			laid += 1
		end
	end
end
assert(laid == wet, "вода легла не везде")

-- ============================================================ трава и кусты переезжают на берег
local moved = 0
local function plant(model: Instance)
	if not (model:IsA("Model") or model:IsA("BasePart")) then
		return
	end
	if not (string.find(model.Name, "^Tuft") or string.find(model.Name, "^Bush")) then
		return
	end
	local home = model:GetAttribute("DryPivot") or model:GetPivot()
	local p = home.Position
	if p.X < X0 or p.X > X1 or p.Z < Z0 or p.Z > Z1 then
		return
	end
	local ci, ck = math.floor((p.X - X0) / 4) + 1, math.floor((p.Z - Z0) / 4) + 1
	if not (pool[ci] and pool[ci][ck]) then
		model:PivotTo(home)
		return
	end
	model:SetAttribute("DryPivot", home)
	local bx, bz, bestD = nil, nil, 1e9
	for a = -9, 9 do
		for b = -9, 9 do
			local i, k = ci + a, ck + b
			if pool[i] and pool[i][k] == false and a * a + b * b < bestD then
				bestD = a * a + b * b
				bx, bz = cell(i, k)
			end
		end
	end
	if bx then
		local lift = height(bx, bz) - height(p.X, p.Z)
		-- земля под прежним местом уже выкопана: высоту берём по ровному дну болота
		local y = if lift > 0 then height(bx, bz) + (p.Y - 5.2) else p.Y
		model:PivotTo(CFrame.new(bx, y, bz) * home.Rotation)
		moved += 1
	end
end
for _, folder in { workspace.ZoneWorld.Undergrowth, workspace.ZoneWorld.Roadside } do
	for n, item in folder:GetDescendants() do
		plant(item)
		if n % 4000 == 0 then
			task.wait()
		end
	end
end
-- ============================================================ осока по кромке
local old = swamps.Architecture:FindFirstChild("Reeds")
if old then
	old:Destroy()
end
local samples: { Model } = {}
for _, item in workspace.ZoneWorld.Undergrowth:GetChildren() do
	if item:IsA("Model") and string.find(item.Name, "^Tuft") and #samples < 6 then
		table.insert(samples, item)
	end
end
assert(#samples > 0, "нет образцов травы")
local reeds = Instance.new("Folder")
reeds.Name = "Reeds"
local rng = Random.new(41)
local planted = 0
for i = 2, NX - 1 do
	for k = 2, NZ - 1 do
		if pool[i][k] or around(i, k) < 2 or rng:NextNumber() > 0.3 then
			continue
		end
		local x, z = cell(i, k)
		local onPath = false
		for _, d in dry do
			if d[3] ~= 3.5 and (x - d[1]) ^ 2 + (z - d[2]) ^ 2 < d[3] * d[3] then
				onPath = true -- тропу к сходням и костру не закрываем
				break
			end
		end
		if onPath or nearWalk(x, z) < 4 then
			continue
		end
		x += rng:NextNumber(-1.5, 1.5)
		z += rng:NextNumber(-1.5, 1.5)
		local tuft = samples[rng:NextInteger(1, #samples)]:Clone()
		tuft.Name = "Reed"
		tuft:SetAttribute("DryPivot", nil)
		tuft:ScaleTo(tuft:GetScale() * rng:NextNumber(0.9, 1.5))
		tuft.Parent = reeds
		local _, size = tuft:GetBoundingBox()
		tuft:PivotTo(CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0))
		local box = tuft:GetBoundingBox()
		tuft:PivotTo(tuft:GetPivot() + V(0, height(x, z) - 0.15 - (box.Position.Y - size.Y / 2), 0))
		planted += 1
	end
end
reeds.Parent = swamps.Architecture
print(("болото: клеток воды %d из %d, растений на берег %d"):format(wet, NX * NZ, moved))
return ("вода %d (легло %d) из %d, растений %d, осоки %d, сухих мест %d"):format(wet, laid, NX * NZ, moved, planted, #dry)
