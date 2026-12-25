-- Лестница на вышку лагеря: тетивы по бокам и крепления к помосту. Повторный запуск безопасен.
-- Запуск: Studio, режим Edit, execute_luau или Command Bar. После запуска сохранить место.
local tower = workspace.ZoneWorld.Regions.DriftersCamp.Architecture.VillageWatchtower
local first = tower.Rung1
local platform = tower.Platform
local face = platform.Position.Z + platform.Size.Z / 2 -- наружный край помоста
local z = face + 0.22

for _, part in tower:GetChildren() do
	if part.Name:match("^Rung%d+$") then
		part.Position = Vector3.new(part.Position.X, part.Position.Y, z)
		part.CanCollide = false -- держит LadderClimb
	elseif part.Name:match("^Ladder") then
		part:Destroy()
	end
end

local function beam(name: string, position: Vector3, size: Vector3)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.Material = first.Material
	part.MaterialVariant = first.MaterialVariant
	part.Color = tower.Platform.Color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.Position = position
	part.Parent = tower
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { workspace.Terrain }
local top = platform.Position.Y + platform.Size.Y / 2 + 3.2 -- выше помоста, чтобы было за что держаться
for name, side in { L = -1, R = 1 } do
	local x = first.Position.X + side * (first.Size.X / 2 + 0.12)
	local ground = workspace:Raycast(Vector3.new(x, 25, z), Vector3.new(0, -30, 0), ray)
	local bottom = (if ground then ground.Position.Y else 11) - 0.5
	beam("LadderRail" .. name, Vector3.new(x, (bottom + top) / 2, z), Vector3.new(0.32, top - bottom, 0.45))
	beam("LadderCleat" .. name, Vector3.new(x, platform.Position.Y, face + 0.1), Vector3.new(0.5, 0.35, 0.8))
end

-- По отдельным перекладинам персонаж не поднимается: между ними стоит невидимая опора, по которой он лезет.
local foot = workspace:Raycast(Vector3.new(first.Position.X, 25, z), Vector3.new(0, -30, 0), ray)
local low = (if foot then foot.Position.Y else 11) - 0.5
local high = platform.Position.Y + platform.Size.Y / 2
local climb = Instance.new("TrussPart")
climb.Name = "LadderClimb"
climb.Anchored = true
climb.Transparency = 1
climb.CastShadow = false
climb.Size = Vector3.new(2, math.ceil((high - low) / 2) * 2, 2) -- опора кратна двум studs
climb.Position = Vector3.new(first.Position.X, high - climb.Size.Y / 2, z + 0.14 - 1)
climb.Parent = tower
