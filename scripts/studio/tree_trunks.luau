-- ART:tree_trunks
-- Твёрдые стволы деревьев стоят там же, где видимые. Запуск: Edit, world_kit.luau и lab_kit.luau впереди. Можно повторять.
-- Сетка дерева отцентрована по кроне, поэтому ствол у корня смещён от опоры модели на несколько studs.
-- Числа сняты с вершин сеток: центр ствола у корня (y = -1.5) и на высоте up, поперечник.
local AT = {
	Pine1 = { -2.95, -0.35, -2.7, -0.35, 8, 1.5 }, Pine2 = { -2.95, -1.5, -2.85, -1.45, 4, 1.5 }, Pine3 = { -3.45, -4.1, -3.6, -3.7, 10, 1.5 },
	Birch1 = { 1.45, 0.85, 1.6, 0.85, 7, 1.2 }, Birch2 = { 5.05, 3.25, 3.4, 3, 5, 1.2 }, Birch3 = { 4.2, -1.8, 3.7, -1.4, 7, 1.2 },
	Dead1 = { -6.05, -1.25, -5.2, -1.05, 5, 1.4 }, Dead2 = { -2.7, -3.7, -1.95, -3.05, 5, 1.3 }, Dead3 = { -3.6, -0.1, -3.45, -0.15, 5, 1.3 },
	Poplar1 = { 0, 0, -0.3, 0, 10, 2.3 }, Poplar2 = { 0, 0, 0, 0, 8, 1.8 },
}
local TOP = 10 -- выше игрок не достаёт
-- Порода узнаётся по сетке, поэтому годится и для старых деревьев Prop_*, у которых другая опора.
local KIND = {}
local veg = ASSETS.Vegetation
for name in AT do
	local m = veg[name]
	KIND[m.Wood.MeshId] = { at = AT[name], size = m.Wood.Size.Y, frame = m.Wood.CFrame:ToObjectSpace(m:GetPivot()) }
end
local done, made = 0, 0
local function fix(m)
	local wood = m:FindFirstChild("Wood")
	local kind = wood and wood:IsA("MeshPart") and KIND[wood.MeshId]
	if not kind then return end
	local a, k = kind.at, wood.Size.Y / kind.size
	local low = V3(a[1], -1.5, a[2])
	local slope = (V3(a[3], a[5], a[4]) - low) / (a[5] + 1.5)
	local high = low + slope * (TOP + 1.5)
	local trunk = m:FindFirstChild("Trunk")
	if not trunk then
		trunk = Instance.new("Part")
		trunk.Name, trunk.Shape, trunk.Transparency, trunk.Anchored, trunk.CastShadow, trunk.Material = "Trunk", Enum.PartType.Cylinder, 1, true, false, M.Wood
		made += 1
	end
	local from = wood.CFrame * (kind.frame.Rotation + kind.frame.Position * k)
	local p, q = (from * CF(low * k)).Position, (from * CF(high * k)).Position
	trunk.Size = V3((q - p).Magnitude, a[6] * k, a[6] * k)
	trunk.CFrame = CFrame.lookAt((p + q) / 2, q, from.RightVector) * CFrame.Angles(0, math.rad(90), 0)
	trunk.CanCollide, trunk.CanQuery, trunk.Parent = true, true, m
	done += 1
end
local seen = 0
for _, place in { game.ServerStorage.ZoneWorldAssets, game.ReplicatedStorage.Zone, workspace.ZoneWorld } do
	for _, d in place:GetDescendants() do
		seen += 1
		if seen % 20000 == 0 then task.wait() end
		if d:IsA("Model") then fix(d) end
	end
end
return ("Деревья: стволов переставлено %d, из них новых %d"):format(done, made)
