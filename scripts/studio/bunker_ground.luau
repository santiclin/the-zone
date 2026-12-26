-- УСТАРЕЛ 26.12.2026: бункер перенесён в холм (bunker_hill.luau). Не запускать: координаты прежние.
-- Земля вплотную к стенам бункера торговца и бетонная площадка перед лестницей. Повторный запуск безопасен.
-- Запуск: Studio, режим Edit, execute_luau или Command Bar. После запуска сохранить место.
local bunker = workspace.ZoneWorld.Regions.DriftersCamp.Architecture.TraderBunker_Yakov
local terrain = workspace.Terrain
-- Край земли лежит на (центр клетки + 4 * заполнение) в сторону пустой соседней клетки.
-- Заполнение подобрано так, чтобы край оказался внутри толщины стены и не вышел в помещение.
-- Стены окружены землёй только в верхнем слое: ниже она выпирала бы в углах комнаты.
local EDGE = 0.42
local function fill(x: number, y: number, z: number): number?
	local wall = if y > 8 then EDGE else nil
	if x > -36 and x < -32 and ((z > 28 and z < 32) or (z > 44 and z < 48)) then
		return wall -- восточная стена по бокам от лестницы
	elseif x > -64 and x < -32 and ((z > 24 and z < 28) or (z > 48 and z < 52)) then
		return wall -- северная и южная стены
	elseif x > -64 and x < -60 and z > 28 and z < 48 then
		return wall -- западная стена
	elseif x > -32 and x < -20 and z > 44 and z < 48 then
		return 0.85 -- южный бортик лестницы
	elseif x > -20 and x < -16 and z > 28 and z < 48 then
		return 0.8 -- перед площадкой чуть ниже бетона
	end
	return nil
end
local FROM, TO = Vector3.new(-68, 4, 20), Vector3.new(-12, 12, 56)
local region = Region3.new(FROM, TO)
local materials, occupancy = terrain:ReadVoxels(region, 4)
for i, plane in ipairs(materials) do
	for j, row in ipairs(plane) do
		for k in ipairs(row) do
			local at = FROM + Vector3.new(i - 0.5, j - 0.5, k - 0.5) * 4
			local value = fill(at.X, at.Y, at.Z)
			if value then
				if row[k] == Enum.Material.Air then
					row[k] = Enum.Material.Grass
				end
				occupancy[i][j][k] = value
			end
		end
	end
end
terrain:WriteVoxels(region, 4, materials, occupancy)

local wall = bunker.StairWallN
local step = bunker.Step11
local function slab(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, like: BasePart?)
	local source = like or wall
	local old = bunker:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Material = source.Material
	part.MaterialVariant = source.MaterialVariant
	part.Color = source.Color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
	part.Position = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	part.Parent = bunker
end
local north = wall.Position.Z - wall.Size.Z / 2
local south = bunker.StairWallS.Position.Z + wall.Size.Z / 2
local mouth = wall.Position.X + wall.Size.X / 2
local edge = step.Position.X + step.Size.X / 2
local top = step.Position.Y + step.Size.Y / 2
-- последняя ступень и площадка: между бетоном и землёй нет просвета
slab("StairTop", edge - 0.15, mouth, 8, top + 0.6, north + 1.2, south - 1.2)
slab("StairLanding", mouth, mouth + 3.4, 8, top + 1.1, north, south)
-- отмостка закрывает стык бортиков с землёй
slab("StairCurbN", -33.2, mouth + 3.4, 8, top + 1.1, north - 2.2, north)
slab("StairCurbS", -33.2, mouth + 3.4, 8, top + 1.1, south, south + 2.2)
-- обваловка: дёрн с крыши спускается до земли вокруг стен
local cap = bunker.EarthCap
local roof = cap.Position.Y - cap.Size.Y / 2 + 0.05
slab("EarthSkirtN", -62.8, -33.2, 7, roof, 25.2, 27.1, cap)
slab("EarthSkirtS", -62.8, -33.2, 7, roof, 48.9, 50.8, cap)
slab("EarthSkirtW", -62.8, -60.9, 7, roof, 27.1, 48.9, cap)
slab("EarthSkirtEN", -35.1, -31.2, 7, roof, 27.1, north, cap)
slab("EarthSkirtES", -35.1, -31.2, 7, roof, south, 48.9, cap)
