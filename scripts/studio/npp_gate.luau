-- Вход к Монолиту: транспортный коридор в проломе саркофага. Ворота, рельсы, спуск под блок, внизу бронированный затвор.
-- Раньше здесь была чёрная плита и люк за ней. Запуск: Studio, Edit, world_kit + lab_kit + этот скрипт, после hatches.luau.
local R = WORLD.Regions.CentralZone
local A, H = R.Architecture, R.GameplayHooks
local retired = game.ServerStorage.ZoneWorldAssets:FindFirstChild("Retired")
local glow = A:FindFirstChild("CoreBreachGlow", true)
if glow then glow.Parent = retired end
local old = A:FindFirstChild("Breach", true)
if old then old:Destroy() end
old = A:FindFirstChild("Corridor")
if old then old:Destroy() end
local g = Instance.new("Model")
g.Name = "Corridor"
g.Parent = A
local B, F = 28, -1388 -- двор и плоскость ворот

-- земля: траншея спуска и тоннель, под плитами бетон вместо травы
local T = workspace.Terrain
T:FillBlock(CF(0, B - 2, F - 5), V3(34, 4, 38), M.Concrete)
for i = 0, 6 do
	local y = B - 12 * i / 7 - 3.4
	T:FillBlock(CF(0, (y + B + 4) / 2, F - 5 - i * 4), V3(24, B + 4 - y, 4), M.Air)
end
T:FillBlock(CF(0, B - 4.5, F - 44), V3(26, 23, 32), M.Air)

place(g, "NppCorridor", CF(0, B, F), { name = "Hall", far = true, tint = { Concrete = C(118, 117, 110), Metal = C(104, 110, 106), Plastic = C(186, 142, 44), Wood = C(82, 72, 60) } })
place(g, "BlastGate2", CF(0, B - 12, F - 53.9), { name = "Gate", tint = { Plastic = C(186, 142, 44) } })

-- свет: клетки на стенах, прожекторы над воротами, зелень из щели затвора
local LAMP, PALE = C(255, 204, 138), C(214, 228, 220)
for _, s in { -1, 1 } do
	for _, z in { 6.4, 21 } do cage(g, s * 12.9, B + 9.6, F - z, -s * 90, LAMP, 2.2, 34) end
	for _, z in { 31.6, 45 } do cage(g, s * 10.1, B - 3.6, F - z, -s * 90, LAMP, 2, 30) end
	cage(g, s * 7.6, B + 7.4, F - 25.9, 0, C(255, 96, 74), 1.5, 24)
	cage(g, s * 8, B + 21.8, F + 0.6, 0, PALE, 1.7, 40)
end
local slit = part(g, CF(0, B - 6, F - 53), V3(0.4, 0.4, 0.4), M.SmoothPlastic, ACID, false)
slit.Transparency, slit.Name = 1, "Slit"
light(slit, ACID, 2.6, 22)

local p = H.Portal_CentralToSilentReactor
p:ClearAllChildren()
local t = part(p, CF(0, B - 7.6, F - 51.4), V3(8, 8, 1.6), M.SmoothPlastic, C(128, 128, 128), false)
t.Name, t.Transparency, t.CastShadow, t.CanQuery = "Hatch", 1, false, true
p.PrimaryPart = t
p:SetAttribute("Arrival", CFrame.lookAt(V3(0, B - 8.6, F - 46), V3(0, B - 8.6, F)))
p:SetAttribute("InteractionText", "Войти в Саркофаг")
p:SetAttribute("DisplayName", "Затвор «Саркофага»")
-- «Голос Хора» лежал в проёме на земле: теперь на левой площадке у перил
H.Quest_cen_wish_beacon:PivotTo(CF(-11, B + 1, F - 9) * H.Quest_cen_wish_beacon:GetPivot().Rotation)
H.Quest_cen_wish_beacon:SetAttribute("DisplayName", "Щит связи")
H.Quest_cen_wish_beacon:SetAttribute("InteractionText", "Подключиться к передатчику")
return #g:GetDescendants()
