-- Засады у самых порталов: игрок выходил под удар раньше, чем успевал осмотреться.
-- «Гамма»: кровососы ходили в 15 studs от входа, теперь ждут в дальнем зале у рубильника.
-- Тихий реактор: охрана Хора подходила к входу на 40 studs, теперь держит дальнюю половину зала.
-- Запуск: Studio, режим Edit. Повторный запуск безопасен. После запуска сохранить место.
local regions = workspace.ZoneWorld.Regions
local out = {}
local function move(spawnPart: BasePart, x: number, z: number, radius: number)
	local floor = workspace:Raycast(Vector3.new(x, -82, z), Vector3.new(0, -16, 0))
	assert(floor, spawnPart.Name .. ": здесь нет пола")
	spawnPart.CFrame = CFrame.new(x, floor.Position.Y + 1, z)
	spawnPart:SetAttribute(if spawnPart:GetAttribute("PatrolRadius") then "PatrolRadius" else "TerritoryRadius", radius)
	table.insert(out, ("%s -> %s"):format(spawnPart.Name, tostring(spawnPart.Position)))
end
local function find(name: string): BasePart
	local part = regions:FindFirstChild(name, true)
	assert(part and part:IsA("BasePart"), name .. " не найден")
	return part
end
move(find("MutantSpawn_GammaShades"), -133, -842, 14)
move(find("NpcSpawn_ReactorChoir"), -14, -1450, 12)
move(find("NpcSpawn_ReactorExo"), 14, -1444, 10)
return table.concat(out, "\n")
