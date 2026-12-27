-- Стоянка на дороге из Припяти к ЧАЭС: костёр, брёвна и точка возрождения. До неё у станции
-- не было ни одного костра, и каждая гибель в финале возвращала на «Перекрёсток», за 650 studs.
-- Место тихое: ближайшая точка врагов (ворота станции) в 151 stud.
-- Запуск: Studio, режим Edit, execute_luau. Повторный запуск убирает прошлую стоянку. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")
local world = workspace.ZoneWorld
local waysides = world.Waysides
local SPOT = Vector3.new(38, 0, -1140)

local old = waysides:FindFirstChild("NppHalt")
if old then
	old:Destroy()
end
local halt = Instance.new("Folder")
halt.Name = "NppHalt"

local params = RaycastParams.new()
params.FilterDescendantsInstances = { workspace.Terrain }
params.FilterType = Enum.RaycastFilterType.Include
local function ground(x: number, z: number): Vector3
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -300, 0), params)
	assert(hit, "нет земли")
	return hit.Position
end

local function place(model: Model, x: number, z: number, yaw: number, sink: number)
	local at = ground(x, z)
	model:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.rad(yaw), 0))
	local low = math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local c, s = part.CFrame, part.Size / 2
			low = math.min(
				low,
				c.Y - math.abs(c.RightVector.Y) * s.X - math.abs(c.UpVector.Y) * s.Y - math.abs(c.LookVector.Y) * s.Z
			)
		end
	end
	model:PivotTo(model:GetPivot() + Vector3.new(0, at.Y - low - sink, 0))
	model.Parent = halt
end

local fire = world.Regions.Zaton.GameplayHooks.Campfire_Zaton:Clone()
fire.Name = "Campfire_NppHalt"
fire:SetAttribute("RegionId", "residential_district")
fire:SetAttribute("CampfireId", "cf_npp_halt")
place(fire, SPOT.X, SPOT.Z, 40, 0.15)

local log = waysides:FindFirstChild("Log")
assert(log and log:IsA("Model"), "нет образца бревна")
for i, p in { { 0, -5.4, 0 }, { -5.2, 1.6, 75 } } do
	local copy = log:Clone()
	copy.Name = "HaltLog" .. i
	place(copy, SPOT.X + p[1], SPOT.Z + p[2], p[3], 0.1)
end

local at = ground(SPOT.X + 8, SPOT.Z + 3)
local spawn = Instance.new("Part")
spawn.Name = "PlayerSpawn_NppHalt"
spawn.Anchored = true
spawn.CanCollide = false
spawn.CanTouch = false
spawn.CanQuery = false
spawn.CastShadow = false
spawn.Transparency = 1
spawn.Size = Vector3.new(3, 0.4, 3)
spawn.Position = at + Vector3.new(0, 0.4, 0)
spawn:SetAttribute("SpawnId", "npp_halt_01")
spawn:SetAttribute("RegionId", "residential_district")
spawn:SetAttribute("FacingYaw", 90)
spawn:SetAttribute("IsDefault", false)
spawn.Parent = halt
CollectionService:AddTag(spawn, "Zone_PlayerSpawn")

halt.Parent = waysides
return ("стоянка: %s, точка: %s"):format(tostring(fire:GetPivot().Position), tostring(spawn.Position))
