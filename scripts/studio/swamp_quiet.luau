-- Болота: у дома доктора Вельца тихо, на мостки можно зайти с земли.
-- 1) Безопасная зона вокруг дома: пузыри и секачи нападали прямо во время разговора.
-- 2) Логова отодвинуты от дома. 3) Сходни к мосткам: настил выше дна на 3,4 stud, под краем игрок упирался головой.
-- Запуск: Studio, режим Edit, execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local swamps = workspace.ZoneWorld.Regions.Swamps
local hooks = swamps.GameplayHooks
local CollectionService = game:GetService("CollectionService")

-- ============================================================ тихое место
local old = hooks:FindFirstChild("SafeZone_SwampLab")
if old then
	old:Destroy()
end
local zone = Instance.new("Part")
zone.Name = "SafeZone_SwampLab"
zone.Anchored = true
zone.Transparency = 1
zone.CanCollide = false
zone.CanTouch = false
zone.CanQuery = true
zone.CastShadow = false
zone.Size = Vector3.new(44, 30, 48) -- дом, крыльцо и костёр
zone.CFrame = CFrame.new(-357, 14, -66)
for key, value in {
	ZoneId = "safe_swamp_lab",
	RegionId = "swamps",
	DisplayName = "Дом на болоте",
	HealPerSec = 1,
	RadClearPerSec = 3,
	DisableCombat = true,
	BlowoutShelter = false,
} do
	zone:SetAttribute(key, value)
end
zone.Parent = hooks
CollectionService:AddTag(zone, "Zone_SafeZone")

-- ============================================================ логова
local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { workspace.Terrain }
terrainOnly.IgnoreWater = true
local function ground(x: number, z: number): number
	local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -100, 0), terrainOnly)
	assert(hit, "нет земли")
	return hit.Position.Y
end
local function move(name: string, x: number, z: number, radius: number, count: number)
	local spawn = hooks:FindFirstChild(name)
	assert(spawn, name .. " не найден")
	spawn.Position = Vector3.new(x, ground(x, z) + 3, z)
	spawn:SetAttribute("TerritoryRadius", radius)
	spawn:SetAttribute("Count", count)
end
move("MutantSpawn_SwampBloater", -440, -10, 32, 3)
move("MutantSpawn_SwampTusker", -512, -45, 28, 2) -- вдали от люка в «Бету» и вне радиации

-- ============================================================ сходни к мосткам
local LENGTH, WIDTH = 8, 4.4
for _, walk in swamps.Architecture:GetChildren() do
	if walk.Name ~= "SwampBoardwalk" then
		continue
	end
	local planks = walk.Planks
	local before = walk:FindFirstChild("Ramps")
	if before then
		before:Destroy()
	end
	local ramps = Instance.new("Model")
	ramps.Name = "Ramps"
	local half = planks.Size / 2

	-- at: край настила, −Z смотрит наружу. Занятое место пропускаем.
	local function try(at: CFrame): boolean
		for _, near in workspace:GetPartBoundsInBox(at * CFrame.new(0, -1, -LENGTH / 2 - 0.4), Vector3.new(WIDTH, 5, LENGTH)) do
			if near.CanCollide and not near:IsDescendantOf(walk) and near ~= workspace.Terrain then
				return false
			end
		end
		local foot = (at * CFrame.new(0, 0, -LENGTH)).Position
		local top = planks.Position.Y + half.Y
		local height = top - ground(foot.X, foot.Z) + 0.3 -- низ уходит в дно, порога нет
		if height < 0.8 or height > 5 then
			return false
		end
		local ramp = Instance.new("WedgePart")
		ramp.Name = "Ramp"
		ramp.Anchored = true
		ramp.Material = planks.Material
		ramp.MaterialVariant = planks.MaterialVariant
		ramp.Color = planks.Color
		ramp.Size = Vector3.new(WIDTH, height, LENGTH)
		ramp.CFrame = at * CFrame.new(0, half.Y - height / 2, -LENGTH / 2)
		ramp.Parent = ramps
		return true
	end

	try(planks.CFrame * CFrame.new(0, 0, -half.Z))
	try(planks.CFrame * CFrame.new(0, 0, half.Z) * CFrame.Angles(0, math.pi, 0))
	for _, side in { 1, -1 } do
		-- со стороны −X у настила посередине перила, четверть длины в каждую сторону: сходни ставим мимо них
		for _, part in if side == 1 then { 0.33, -0.33, 0, 0.6, -0.6 } else { 0.4, 0.5, 0.6, -0.4, -0.5, -0.6 } do
			local along = planks.CFrame * CFrame.new(side * half.X, 0, part * half.Z)
			if try(along * CFrame.Angles(0, -side * math.pi / 2, 0)) then
				break
			end
		end
	end
	ramps.Parent = walk
	print(("мостки %s: сходней %d"):format(tostring(planks.Position), #ramps:GetChildren()))
end
