-- ART:skadovsk
-- «Скадовск»: корабль целиком. Закрытый корпус, трюмы, трапы на верхние палубы, каюта и рубка, кубрик со стоянкой, сходни с берега.
-- Модель: scripts/blender/town.py -- ship. Запуск: Edit, world_kit.luau и lab_kit.luau впереди. Можно повторять.
library(135133219818892, { "Ship" })
local ID = "zaton"
local R = WORLD.Regions.Zaton
local A, H = R.Architecture, R.GameplayHooks
for _, n in { "Ship", "Skadovsk" } do local old = A:FindFirstChild(n) if old then old:Destroy() end end
for _, n in { "Shelter_Skadovsk", "Loot_zaton_ship_01" } do local old = H:FindFirstChild(n) if old then old:Destroy() end end
local PLANK, IRON = C(112, 94, 74), C(106, 82, 66)
local ship = CF(376, 3.6, -1405) * yaw(-90) * CFrame.Angles(0, 0, math.rad(1.2))
local TINT_ = { Metal = C(96, 108, 110), CorrodedMetal = C(112, 72, 54), Plaster = C(156, 148, 126), WoodPlanks = C(104, 88, 70), Fabric = C(86, 92, 72), Plastic = C(170, 128, 44) }
local m = place(A, "Ship", ship, { see = true, far = true, tint = TINT_ })
for _, p in m:GetChildren() do if p:IsA("MeshPart") and p.Name ~= "Glass" then p.CastShadow = true end end
do
	-- кубрик на палубе: стены изнутри, верстак, койки
	local c = ship * CF(41, 15, 0)
	part(m, c * CF(0, 0.1, 0), V3(33, 0.4, 19), M.WoodPlanks, PLANK)
	part(m, c * CF(0, 9.7, 0), V3(33, 0.6, 19), M.Metal, C(110, 112, 104))
	local ports = {}
	for i = 0, 4 do table.insert(ports, { 3.5 + 6.5 * i, 4.4, 2.6, 2.6 }) end
	for _, s in { -1, 1 } do wall(m, c * CF(-16.5, 0.3, s * 9.2), 33, 9.3, ports, C(120, 118, 96), M.Metal, 0.5) end
	wall(m, c * CF(-16.2, 0.3, 9.2) * yaw(90), 18.4, 9.3, { { 9.2, 0, 5, 7.7 } }, C(120, 118, 96), M.Metal, 0.5)
	wall(m, c * CF(16.2, 0.3, 9.2) * yaw(90), 18.4, 9.3, {}, C(120, 118, 96), M.Metal, 0.5)
	furn(m, "Bed", c * CF(12, 0.3, -5.6) * yaw(90))
	furn(m, "Bed", c * CF(12, 0.3, 5.6) * yaw(90))
	furn(m, "Desk", c * CF(-2, 0.3, -7))
	furn(m, "Rack", c * CF(-7, 0.3, 7.8) * yaw(180), { scale = 0.9 })
	furn(m, "Radio", c * CF(-2, 3.4, -7), { solid = false })
	local lamp = part(m, c * CF(0, 8.4, 0), V3(1, 0.5, 1), M.Neon, C(255, 206, 140), false)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = C(255, 196, 124), 24, 1.1, true
	light.Parent = lamp
	mark(H, "Zone_BlowoutShelter", "Shelter_Skadovsk", c * CF(0, 5, 0), V3(33, 10, 19), { ShelterId = "shelter_skadovsk", RegionId = ID, DisplayName = "Кубрик «Скадовска»" })
	copy(H, "Loot_prip_lobby_01", "Loot_zaton_ship_01", c * CF(4, 0.3, 7.6) * yaw(180), { ContainerId = "zaton_ship_01", RegionId = ID, Tier = 3, LootTable = "swamp_cache", DisplayName = "Судовой рундук" })
	-- трап с берега в разрыв лееров
	local top = (ship * CF(-6, 15.1, 13)).Position
	local gx = top.X - 34
	local foot = V3(gx, ground(gx, top.Z) + 0.1, top.Z)
	local len = (top - foot).Magnitude
	local g = CFrame.lookAt((top + foot) / 2, top)
	part(m, g, V3(6, 0.5, len + 1.6), M.WoodPlanks, PLANK)
	for _, s in { -1, 1 } do
		part(m, g * CF(s * 2.9, 3, 0), V3(0.2, 0.2, len), M.CorrodedMetal, IRON, false)
		part(m, g * CF(s * 2.9, 1.8, 0), V3(0.2, 3, len), M.Metal, IRON).Transparency = 1
		for k = 0, 6 do part(m, g * CF(s * 2.9, 1.6, -len / 2 + len * k / 6), V3(0.2, 3, 0.2), M.CorrodedMetal, IRON, false) end
	end
	for k = 1, 3 do
		local p = foot:Lerp(top, k / 4)
		local y = ground(p.X, p.Z)
		for _, s in { -2.4, 2.4 } do part(m, CF(p.X, (p.Y + y) / 2 - 0.4, p.Z + s), V3(0.6, p.Y - y, 0.6), M.Wood, C(84, 70, 56)) end
	end
	for k = 0, math.floor(len / 2) do part(m, g * CF(0, 0.34, -len / 2 + k * 2), V3(5.6, 0.16, 0.3), M.Wood, C(84, 70, 56), false) end
end
-- лампы на верхних палубах
for _, q in { { 44, 34, 0, 20 }, { 38, 43.2, 0, 18 } } do
	local bulb = part(m, ship * CF(q[1], q[2], q[3]), V3(0.8, 0.4, 0.8), M.Neon, C(255, 206, 140), false)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = C(255, 196, 124), q[4], 0.9, bulb
end
-- гость на палубе стоял у подножия нового трапа
local guest = R.QuestHooks:FindFirstChild("SkadovskGuest_2")
if guest then
	local top = (ship * CF(6, 15, -10)).Position
	local _, size = guest:GetBoundingBox()
	local low = math.huge
	for _, p in guest:GetDescendants() do if p:IsA("BasePart") and p.Name:find("Foot") then low = math.min(low, p.Position.Y - p.Size.Y / 2) end end
	local lift = if low < math.huge then guest:GetPivot().Position.Y - low else size.Y / 2
	guest:PivotTo(CF(top.X, top.Y + lift, top.Z) * yaw(90))
end
-- мостки уходили внутрь корпуса
for _, b in R.Pier:GetChildren() do if b.Name == "Boardwalk" and b:GetPivot().Position.X > 360 then b.Parent = ASSETS.Retired end end
return "Скадовск: деталей " .. #m:GetDescendants()
