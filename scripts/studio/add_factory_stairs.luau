-- Лестница на северный мостик завода: там лежит карта доступа (find_lab_access), а подъёма не было.
-- Повторный запуск безопасен. Запуск: Studio, режим Edit. После запуска сохранить место.
local STEPS = 18
local RUN = 1.05
local WIDTH = 4
local START_X = 428

local hall = workspace.ZoneWorld.Regions.AbandonedFactory:FindFirstChild("FactoryTurbineHall", true)
assert(hall, "FactoryTurbineHall не найден")
local slab = hall.FloorSlab
local walk = hall.CatwalkN

local old = hall:FindFirstChild("CatwalkStairs")
if old then
	old:Destroy()
end

local floorY = slab.Position.Y + slab.Size.Y / 2
local topY = walk.Position.Y + walk.Size.Y / 2
local z = walk.Position.Z + walk.Size.Z / 2 + WIDTH / 2 -- вплотную к краю мостика
local rise = (topY - floorY) / STEPS

local stairs = Instance.new("Model")
stairs.Name = "CatwalkStairs"

local function part(name: string, size: Vector3, frame: CFrame, solid: boolean)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = solid
	p.Material = walk.Material
	p.Color = walk.Color
	p.Size = size
	p.CFrame = frame
	p.Parent = stairs
end

for i = 1, STEPS do
	part(
		"Step" .. i,
		Vector3.new(RUN + 0.25, rise, WIDTH),
		CFrame.new(START_X + (i - 0.5) * RUN, floorY + (i - 0.5) * rise, z),
		true
	)
end
local endX = START_X + STEPS * RUN
part("Landing", Vector3.new(4, walk.Size.Y, WIDTH), CFrame.new(endX + 2, walk.Position.Y, z), true)

-- Косоур и перила со стороны турбин.
local from = Vector3.new(START_X, floorY, z + WIDTH / 2)
local to = Vector3.new(endX, topY, z + WIDTH / 2)
local along = CFrame.lookAt((from + to) / 2, to)
local length = (to - from).Magnitude
part("Stringer", Vector3.new(0.2, 0.9, length), along * CFrame.new(0, -0.3, 0), false)
part("Rail", Vector3.new(0.15, 0.15, length), along + Vector3.yAxis * 3, true)
for _, t in { 0.05, 0.5, 0.95 } do
	part("Post", Vector3.new(0.15, 3, 0.15), CFrame.new(from:Lerp(to, t) + Vector3.yAxis * 1.5), false)
end
part("LandingRail", Vector3.new(4, 0.15, 0.15), CFrame.new(endX + 2, topY + 3, z + WIDTH / 2), true)
part("LandingPost", Vector3.new(0.15, 3, 0.15), CFrame.new(endX + 3.9, topY + 1.5, z + WIDTH / 2), false)

stairs.Parent = hall
