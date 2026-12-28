-- ART:finale
-- Канонический финал: зал с капсулами О-Сознания под ЧАЭС и места порталов на станции (тег Zone_FinalePoint).
-- Перёд каждой точки смотрит туда, куда из портала выходят. Запуск: world_kit + lab_kit + этот скрипт, после npp.luau. Можно повторять.
local Y = -134.2
local X, Z = -200, -1450 -- середина зала
local ID = "choir_capsules"
newRegion("ChoirCapsules", ID, "О-Сознание", 5, X - 40, X + 40, Z - 40, Z + 46, Y - 4, Y + 34)
local g = clean("ChoirCapsules")
local rng = Random.new(7)
local GLOW, HUSH = C(120, 214, 196), C(110, 160, 190)
local HIGH, R = 27, 33

-- ================================================================ зал: двенадцать стен по кругу
local room = Instance.new("Model")
room.Name = "Hall"
room.Parent = g
part(room, CF(X, Y - 0.5, Z), V3(R * 2 + 4, 1, R * 2 + 4), M.Concrete, C(78, 80, 78), true).Name = "Floor"
part(room, CF(X, Y + HIGH + 0.5, Z), V3(R * 2 + 4, 1, R * 2 + 4), M.Concrete, C(66, 68, 66), true).Name = "Ceiling"
local SIDES = 12
local wide = 2 * R * math.tan(math.pi / SIDES)
for i = 0, SIDES - 1 do
	local a = yaw(i * 360 / SIDES)
	local face = CF(X, Y, Z) * a * CF(0, 0, -R)
	part(room, face * CF(0, HIGH / 2, -1), V3(wide + 0.6, HIGH, 2), M.Concrete, C(92, 94, 90), true)
	part(room, face * CF(0, 1.6, 0.06), V3(wide, 3.2, 0.16), M.CorrodedMetal, C(88, 82, 74), false)
	part(room, face * CF(0, 14.5, 0.3), V3(wide, 0.7, 0.8), M.Metal, C(70, 76, 74), false)
	-- ребро на стыке, от пола до середины потолка
	local rib = CF(X, Y, Z) * yaw((i + 0.5) * 360 / SIDES)
	local out = R / math.cos(math.pi / SIDES)
	part(room, rib * CF(0, HIGH / 2, -out + 0.7), V3(1.8, HIGH, 1.6), M.Concrete, C(74, 76, 74), true)
	part(room, rib * CF(0, HIGH - 0.7, -out / 2), V3(1.3, 1.4, out - 5), M.Metal, C(62, 68, 66), false)
	if i % 2 == 0 and i ~= 6 then
		put(g, "Mainframe", face * CF(-2.4, 0, 2.2)); put(g, "Mainframe", face * CF(2.4, 0, 2.2))
	elseif i % 2 == 1 then
		put(g, "PipeRun", face * CF(0, 8.4, 0.9))
	end
end
for _, d in { { 26, 1.1, C(112, 88, 70) }, { 28.4, 0.7, C(96, 104, 98) } } do -- трубы под потолком по кругу
	for i = 0, 23 do
		local a, b = math.rad(i * 15), math.rad((i + 1) * 15)
		rod(g, V3(X + math.sin(a) * d[1], Y + HIGH - 3.4, Z + math.cos(a) * d[1]), V3(X + math.sin(b) * d[1], Y + HIGH - 3.4, Z + math.cos(b) * d[1]), d[2], M.CorrodedMetal, d[3])
	end
end

-- ================================================================ середина: помост и пустая восьмая капсула
for i, q in { { 9.4, 0.5, M.DiamondPlate, C(84, 88, 86) }, { 7.4, 1.0, M.Metal, C(70, 76, 74) } } do
	local p = part(g, CF(X, Y + q[2] :: number / 2, Z) * CFrame.Angles(0, 0, math.pi / 2), V3(q[2] :: number, (q[1] :: number) * 2, (q[1] :: number) * 2), q[3] :: any, q[4] :: any, true)
	p.Shape = Enum.PartType.Cylinder
	p.Name = "Dais" .. i
end
put(g, "Vat", CF(X, Y + 1, Z) * yaw(180), { scale = 1.25 })
local crown = part(g, CF(X, Y + 14.5, Z), V3(1, 0.2, 1), M.Neon, HUSH, false)
crown.Transparency, crown.CastShadow = 1, false
light(crown, HUSH, 2.2, 44, 0.2)
plate(g, "8", CF(X, Y + 1.9, Z + 7.62), 1.4, 1.4, C(60, 66, 64), C(196, 208, 196))
rod(g, V3(X, Y + 14, Z), V3(X, Y + HIGH, Z), 2.6, M.CorrodedMetal, C(84, 72, 60), true)
for i = 0, 7 do -- жгуты от колонны к потолку
	local a = math.rad(i * 45 + 20)
	rod(g, V3(X + math.sin(a) * 1.2, Y + 17, Z + math.cos(a) * 1.2), V3(X + math.sin(a) * 9, Y + HIGH - 0.8, Z + math.cos(a) * 9), 0.45, M.Rubber, C(30, 32, 32))
end

-- ================================================================ семь капсул
local H = hooks("ChoirCapsules")
local WHO = { "Researcher_Scientist", "Drifter_Leather", "Researcher_Scientist", "Drifter_Raincoat", "Researcher_Scientist", "Drifter_Balaclava", "Researcher_Medic" }
for i = 1, 7 do
	local turn = (i - 4) * 40 -- четвёртая прямо напротив входа
	local at = CF(X, Y, Z) * yaw(turn) * CF(0, 0, -21.5) * yaw(180)
	local base = part(g, at * CF(0, 0.25, 0) * CFrame.Angles(0, 0, math.pi / 2), V3(0.5, 12, 12), M.DiamondPlate, C(80, 84, 82), true)
	base.Shape = Enum.PartType.Cylinder
	at *= CF(0, 0.5, 0)
	local old = H:FindFirstChild("Capsule" .. i)
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = "Capsule" .. i
	local whole, broken = Instance.new("Model"), Instance.new("Model")
	whole.Name, broken.Name = "Whole", "Broken"
	whole.Parent, broken.Parent = m, m
	local look = if (ASSETS :: any).NPCModels:FindFirstChild(WHO[i]) then WHO[i] else "Researcher_Scientist"
	vat(whole, at, look, C(150, 176, 164), 1.2)
	local glow = whole:FindFirstChild("VatGlow", true) :: any
	glow.Color = GLOW
	local lamp = glow:FindFirstChildOfClass("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = GLOW, 1.7, 20
	put(broken, "VatBroken", at, { scale = 1.2 })
	local wet = part(broken, at * CF(0, -0.4, 4.6) * CFrame.Angles(0, 0, math.pi / 2), V3(0.12, 9, 9), M.Glass, C(70, 104, 96), false)
	wet.Shape, wet.Transparency, wet.CastShadow = Enum.PartType.Cylinder, 0.45, false
	m.WorldPivot = at
	m:SetAttribute("Role", "Capsule")
	m:SetAttribute("Order", i)
	m:SetAttribute("RegionId", ID)
	m:AddTag("Zone_FinalePoint")
	m.Parent = H
	-- кабель по полу к середине и шланг к потолку
	local p, q = (at * CF(0, -0.25, 6)).Position, (CF(X, Y + 0.25, Z) * yaw(turn) * CF(0, 0, -9)).Position
	for _, s in { -0.6, 0.6 } do rod(g, p + at.RightVector * s, q + at.RightVector * s, 0.5, M.Rubber, C(30, 32, 32)) end
	rod(g, (at * CF(0, 12.4, 0)).Position, (at * CF(0, HIGH - 0.6, -2)).Position, 1.1, M.CorrodedMetal, C(100, 84, 68))
	plate(g, tostring(i), at * CF(0, 0.9, 5.1), 1, 1, C(60, 66, 64), C(196, 208, 196))
end
for i = 1, 6 do put(g, "Console", CF(X, Y, Z) * yaw((i - 3.5) * 40) * CF(0, 0, -25) * yaw(180), { scale = 0.8 }) end
litter(g, { x0 = X - 18, x1 = X + 18, z0 = Z - 14, z1 = Z + 20, y = Y, cx = X, cz = Z }, rng, { puddle = 6, paper = 4 })

-- ================================================================ точки
local function spot(parent: Instance, role: string, order: number, at: Vector3, look: Vector3, size: Vector3)
	mark(parent, "Zone_FinalePoint", "Finale_" .. role .. order, CFrame.lookAt(at, at + look), size, { Role = role, Order = order, RegionId = if parent == H then ID else "central_zone" })
end
spot(H, "Hall", 1, V3(X, Y + 5.5, Z + R - 2.5), V3(0, 0, -1), V3(9, 11, 1))
local YARD = WORLD.Regions.CentralZone.GameplayHooks
for _, d in YARD:GetChildren() do if d.Name:find("^Finale_") then d:Destroy() end end
local N, S, E, W = V3(0, 0, -1), V3(0, 0, 1), V3(1, 0, 0), V3(-1, 0, 0)
-- соседние по кругу стоят в разных концах станции
local GATES: { { any } } = {
	{ 72, -1304, N }, { -192, -1402, S }, { 228, -1384, W }, { -140, -1290, N }, { 0, -1552, W }, { 226, -1334, W },
	{ -216, -1312, E }, { 200, -1552, W }, { -130, -1452, S }, { 212, -1262, W }, { -214, -1552, E }, { 100, -1384, S }, { -60, -1382, S }, { 60, -1340, S },
}
local low = {}
for i, q in GATES do
	local y = ground(q[1], q[2])
	table.insert(low, math.floor(y))
	spot(YARD, "Portal", i, V3(q[1], y + 5.5, q[2]), q[3], V3(9, 11, 1))
end
spot(YARD, "Start", 1, V3(18, ground(18, -1330) + 5.5, -1330), S, V3(4, 6, 1))
spot(YARD, "Final", 1, V3(18, ground(18, -1272) + 6.5, -1272), N, V3(11, 13, 1))
return ("Финал: деталей %d, порталов %d, земля %s"):format(#g:GetDescendants(), #GATES, table.concat(low, " "))
