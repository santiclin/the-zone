-- Пандус у входа в депо: порог 1,1 studs не давал NPC построить путь внутрь. Повторный запуск безопасен.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. После запуска сохранить место.
local depot = workspace.ZoneWorld.Regions:FindFirstChild("BrickDepotBuilding", true)
assert(depot, "BrickDepotBuilding не найден")
local floor = depot.Floor

local old = depot:FindFirstChild("DoorRamp")
if old then
	old:Destroy()
end

local ramp = Instance.new("WedgePart")
ramp.Name = "DoorRamp"
ramp.Anchored = true
ramp.Material = floor.Material
ramp.Color = floor.Color
ramp.Size = Vector3.new(8, 1.6, 6)
ramp.CFrame = CFrame.new(
	floor.Position.X,
	floor.Position.Y + floor.Size.Y / 2 - ramp.Size.Y / 2,
	floor.Position.Z + floor.Size.Z / 2 + ramp.Size.Z / 2
) * CFrame.Angles(0, math.pi, 0)
ramp.Parent = depot
