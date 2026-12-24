-- ART:tavern
-- Таверна привала: тёмный закопчённый кирпич, дощатая стойка, стеллажи за спиной хозяина. Запускать после kit.luau.
local hall = workspace.ZoneWorld:FindFirstChild("Crossroads_TavernHall", true) :: any
local kit = game.ServerStorage.ZoneWorldAssets.PropMeshes.Kit
local M, C = Enum.Material, Color3.fromRGB
local bar = hall.BarCounter :: BasePart
for _, d in hall:GetDescendants() do
	if d.Name == "ZoneTavern" then d:Destroy() end
end
for _, d in hall:GetDescendants() do
	if d:IsA("BasePart") and d.Material == M.Brick then
		d.Color = C(84, 76, 72)
	elseif d:IsA("Light") and d.Parent and d.Parent.Name == "AmberLamp" then
		d.Brightness, d.Range = 1.1, 26
	end
end
-- прежняя стойка из письменных столов
for _, d in hall:GetChildren() do
	if d.Name == "ZoneSkin" and d:IsA("Model") and (d:GetPivot().Position - bar.Position).Magnitude < 14 and d:GetExtentsSize().Y > 2.5 then
		local p = d:GetBoundingBox().Position
		if math.abs(p.Z - bar.Position.Z) < 0.6 and math.abs(p.Y - bar.Position.Y) < 0.6 then d:Destroy() end
	end
end
local g = Instance.new("Model")
g.Name = "ZoneTavern"
local function bit(cf: CFrame, x: number, y: number, z: number, color: Color3, mat: Enum.Material)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = Vector3.new(x, y, z), cf, color, mat
	p.Parent = g
	return p
end
local s, rng = bar.Size, Random.new(5)
local base = CFrame.new(bar.Position)
local DARK = C(74, 56, 42)
local n = math.floor(s.X / 1.3)
for i = 1, n do
	local w = s.X / n
	bit(base * CFrame.new(-s.X / 2 + w * (i - 0.5), -0.15, s.Z / 2 - 0.3 + rng:NextNumber(0, 0.06)), w - 0.05, s.Y - 0.3, 0.18, DARK:Lerp(C(108, 86, 64), rng:NextNumber(0, 0.6)), M.WoodPlanks)
end
for e = -1, 1, 2 do bit(base * CFrame.new(e * (s.X / 2 - 0.15), -0.15, 0), 0.3, s.Y - 0.3, s.Z - 0.4, DARK, M.WoodPlanks) end
bit(base * CFrame.new(0, s.Y / 2 - 0.13, 0.05), s.X + 0.5, 0.26, s.Z + 0.5, C(96, 72, 50), M.Wood)
bit(base * CFrame.new(0, -s.Y / 2 + 0.35, s.Z / 2 + 0.1), s.X, 0.2, 0.2, C(92, 84, 76), M.CorrodedMetal)
bit(base * CFrame.new(0, -0.2, -0.9), s.X - 0.6, 0.14, 1.2, DARK, M.WoodPlanks)
-- посуда на стойке
for i = 1, 9 do
	local h = rng:NextNumber(0.5, 0.95)
	local p = bit(base * CFrame.new(rng:NextNumber(-0.46, 0.46) * s.X, s.Y / 2 + h / 2, rng:NextNumber(-0.7, 0.9)) * CFrame.Angles(0, 0, math.pi / 2), h, 0.3, 0.3, if i % 3 == 0 then C(126, 122, 110) else C(62, 84, 58), if i % 3 == 0 then M.Metal else M.Glass)
	p.Shape = Enum.PartType.Cylinder
	if p.Material == M.Glass then p.Transparency = 0.25 end
end
-- два стеллажа у задней стены (сетка набора: 12 x 7.2 x 1.8, лицо к залу)
local COLOR: any = { CorrodedMetal = C(96, 84, 74), WoodPlanks = C(98, 80, 62), Wood = C(94, 74, 54), Metal = C(120, 120, 112), Glass = C(70, 92, 66), Fabric = C(112, 102, 84), Leather = C(76, 58, 44), Plaster = C(150, 142, 122) }
local floorY = hall.Floor.Position.Y + hall.Floor.Size.Y / 2
for _, x in { -9, 9.4 } do
	for _, src in kit:GetChildren() do
		local item, mat = src.Name:match("^(%w+)__(%w+)$")
		if item == "Rack" then
			local m = src:Clone()
			m.Anchored, m.CanCollide, m.CanTouch, m.CanQuery = true, false, false, false
			m.CFrame = CFrame.new(bar.Position.X + x, floorY + 3.6, -671.2) * CFrame.new(src.Position) * CFrame.Angles(0, math.pi, 0)
			m.Material, m.Color = (M :: any)[mat], COLOR[mat]
			if mat == "Glass" then m.Transparency = 0.3 end
			m.Parent = g
		end
	end
end
-- пол: затёртые доски вразбежку поверх земли
local rng = Random.new(7)
local west, east = hall.WallW.Position.X + 0.75, hall.WallE.Position.X - 0.75
local north, south = hall.WallN.Position.Z + 0.75, hall.WallSL.Position.Z + 0.75
local boards = 24
-- ландшафт местами выше бетонной плиты, доски лежат поверх него
local only = RaycastParams.new()
only.FilterType = Enum.RaycastFilterType.Include
only.FilterDescendantsInstances = { workspace.Terrain }
local soil = workspace:Raycast(Vector3.new((west + east) / 2, floorY + 4, (north + south) / 2), Vector3.new(0, -8, 0), only)
local deck = math.max(floorY, if soil then soil.Position.Y else floorY)
local w = (east - west) / boards
for i = 1, boards do
	local cut = north + (south - north) * rng:NextNumber(0.3, 0.7)
	for _, run in { { north, cut }, { cut, south } } do
		local shade = rng:NextNumber(0.75, 1.1)
		bit(
			CFrame.new(west + w * (i - 0.5), deck + 0.02 + rng:NextNumber(-0.02, 0.02), (run[1] + run[2]) / 2),
			w - 0.05, 0.16, run[2] - run[1] - 0.05,
			C(math.floor(96 * shade), math.floor(80 * shade), math.floor(66 * shade)), M.WoodPlanks
		)
	end
end
g.Parent = hall
return "tavern: " .. #g:GetChildren()
