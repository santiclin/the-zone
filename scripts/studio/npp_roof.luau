-- ART:npp_roof
-- Крыши ЧАЭС для финального боя: к крыше старого машзала добавлены деаэраторная, башня, купол саркофага, западный скат,
-- передний уступ, низкий корпус и третий блок с верхней надстройкой. Всё связано лестницами и мостками в кольцо, тупиков для боя нет.
-- Запуск: Edit, world_kit.luau + npp_kit.luau + этот скрипт, после npp_grounds.luau (этап 4 стирает порталы и мостки RoofCover).
-- Можно повторять. Высоты в скрипте от уровня B, как у npp_grounds. Перила держат человека, но не пули (CanQuery = false).
local R = WORLD.Regions.CentralZone
local A = R.Architecture
local H = R.GameplayHooks
local B = 27.4
local STEEL, RUST, DARK, GREY = C(120, 122, 118), C(92, 72, 60), C(58, 58, 56), C(112, 111, 104)
local G = fresh(A, "RoofWays")
local ROOF = {}
do
	local box: Instance = G
	-- части собираются в папку вне игры и ставятся на карту готовыми, чтобы Studio не замирал
	function ROOF.open(name: string)
		local f = Instance.new("Folder")
		f.Name = name
		box = f
	end
	function ROOF.close()
		box.Parent = G
		task.wait()
	end
	function ROOF.box(): Instance
		return box
	end
	function ROOF.bar(a: Vector3, b: Vector3, d: number, color: Color3?, solid: boolean?)
		local p = part(box, CFrame.lookAt((a + b) / 2, b), V3(d, d, (b - a).Magnitude), M.CorrodedMetal, color or RUST, solid == true)
		p.CastShadow = d > 0.5
		return p
	end
	-- невидимое столкновение; shot = true держит и пули
	function ROOF.solid(cf: CFrame, size: Vector3, shot: boolean?)
		local p = part(box, cf, size, M.Concrete, C(100, 100, 96), true)
		p.Name, p.Transparency, p.CastShadow, p.CanQuery = "Solid", 1, false, shot == true
		return p
	end
	-- перила от a до b: точки на уровне настила
	function ROOF.rail(a: Vector3, b: Vector3)
		local up = V3(0, 3.3, 0)
		local n = math.max(1, math.ceil((b - a).Magnitude / 5))
		ROOF.bar(a + up, b + up, 0.22)
		ROOF.bar(a + up / 2, b + up / 2, 0.16)
		for i = 0, n do
			local p = a:Lerp(b, i / n)
			part(box, CF(p + up / 2), V3(0.22, 3.3, 0.22), M.CorrodedMetal, RUST, false).CastShadow = false
		end
		ROOF.solid(CFrame.lookAt((a + b) / 2 + up / 2, b + up / 2), V3(0.3, 3.3, (b - a).Magnitude))
	end
	-- марш: a и b — середины нижнего и верхнего края. bare = без перил (короткий перелаз)
	function ROOF.flight(a0: Vector3, b0: Vector3, w: number, bare: boolean?)
		local a, b = V3(a0.X, B + a0.Y, a0.Z), V3(b0.X, B + b0.Y, b0.Z)
		local flat = V3(b.X - a.X, 0, b.Z - a.Z)
		local run, rise = flat.Magnitude, b.Y - a.Y
		local base = CFrame.lookAt(a, a + flat)
		local n = math.max(2, math.ceil(math.abs(rise) / 0.8))
		for i = 1, n do
			part(box, base * CF(0, rise * i / n - 0.1, -run * (i - 0.5) / n), V3(w, 0.2, run / n + 0.12), M.Metal, STEEL, false).CastShadow = false
		end
		local mid = CFrame.lookAt((a + b) / 2, b)
		local long = (b - a).Magnitude
		ROOF.solid(mid * CF(0, -0.3, 0), V3(w, 0.6, long + 0.3), true)
		for _, s in { -1, 1 } do
			local side = base.RightVector * (s * (w / 2 - 0.12))
			ROOF.bar(a + side - V3(0, 0.35, 0), b + side - V3(0, 0.35, 0), 0.55)
			if not bare then
				ROOF.rail(a + side, b + side)
			end
		end
	end
	-- настил x0..x1, z0..z1 на высоте h. sides: у каких краёв перила (N это −Z), gaps: проходы в них
	function ROOF.deck(x0: number, x1: number, z0: number, z1: number, h: number, sides: string, gaps: { [string]: { number } }?)
		local y = B + h
		part(box, CF((x0 + x1) / 2, y - 0.15, (z0 + z1) / 2), V3(x1 - x0, 0.3, z1 - z0), M.Metal, STEEL, true)
		for _, z in { z0 + 0.2, z1 - 0.2 } do ROOF.bar(V3(x0, y - 0.6, z), V3(x1, y - 0.6, z), 0.6) end
		for _, x in { x0 + 0.2, x1 - 0.2 } do ROOF.bar(V3(x, y - 0.6, z0), V3(x, y - 0.6, z1), 0.5) end
		for side in string.gmatch(sides, "%a") do
			local along = side == "N" or side == "S"
			local lo, hi = if along then x0 else z0, if along then x1 else z1
			local at = if side == "N" then z0 + 0.15 elseif side == "S" then z1 - 0.15 elseif side == "W" then x0 + 0.15 else x1 - 0.15
			local gap = gaps and gaps[side]
			for _, s in if gap then { { lo, gap[1] }, { gap[2], hi } } else { { lo, hi } } do
				if s[2] - s[1] > 0.6 then
					ROOF.rail(if along then V3(s[1], y, at) else V3(at, y, s[1]), if along then V3(s[2], y, at) else V3(at, y, s[2]))
				end
			end
		end
	end
	-- стойка от настила до крыши под ним
	function ROOF.leg(x: number, z: number, h0: number, h1: number)
		part(box, CF(x, B + (h0 + h1) / 2, z), V3(0.7, h1 - h0, 0.7), M.CorrodedMetal, RUST, true)
		part(box, CF(x, B + h0 + 0.15, z), V3(1.8, 0.3, 1.8), M.Metal, DARK, false).CastShadow = false
	end
	-- подкос от настила к стене
	function ROOF.brace(from: Vector3, wall: Vector3)
		ROOF.bar(V3(from.X, B + from.Y, from.Z), V3(wall.X, B + wall.Y, wall.Z), 0.45)
	end
	-- перелаз через парапет поперёк X: две ступенчатые половины и площадка
	function ROOF.stile(x: number, z: number, w: number, base: number, top: number)
		ROOF.flight(V3(x - 4.6, base, z), V3(x - 1.3, base + top, z), w, true)
		ROOF.flight(V3(x + 4.6, base, z), V3(x + 1.3, base + top, z), w, true)
		part(box, CF(x, B + base + top - 0.1, z), V3(2.8, 0.2, w), M.Metal, STEEL, true).CastShadow = false
	end
	-- лестница-стремянка на стене: n смотрит от стены
	function ROOF.ladder(x: number, z: number, h0: number, h1: number, n: Vector3)
		local at = CFrame.lookAt(V3(x, B, z), V3(x, B, z) + n)
		for _, s in { -0.95, 0.95 } do
			local side = at.RightVector * s
			ROOF.bar(V3(x, B + h0, z) + side, V3(x, B + h1 + 2.6, z) + side, 0.22)
		end
		for y = h0 + 0.8, h1, 1.15 do
			part(box, at * CF(0, y, 0), V3(1.9, 0.14, 0.14), M.CorrodedMetal, RUST, false).CastShadow = false
		end
		for y = h0 + 9, h1, 9 do -- кольца ограждения
			for _, q in { { -1.3, -1 }, { 1.3, -1 }, { 0, -2.4 } } do part(box, at * CF(q[1], y, q[2]), V3(0.14, 0.5, 0.5), M.CorrodedMetal, RUST, false).CastShadow = false end
		end
		local climb = Instance.new("TrussPart")
		climb.Name, climb.Anchored, climb.Transparency, climb.CastShadow = "LadderClimb", true, 1, false
		climb.Size = V3(2, math.floor((h1 - h0) / 2) * 2, 2)
		climb.CFrame = at * CF(0, h0 + climb.Size.Y / 2, 0.4)
		climb.Parent = box
	end
	-- фонарь на стойке: по ним видно, куда ведёт лестница
	function ROOF.lamp(x: number, h: number, z: number, color: Color3?)
		part(box, CF(x, B + h + 2.7, z), V3(0.25, 5.4, 0.25), M.CorrodedMetal, RUST, false).CastShadow = false
		local p = part(box, CF(x, B + h + 5.5, z), V3(0.8, 0.5, 0.8), M.Neon, color or C(255, 178, 96), false)
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = p.Color, 1.6, 20, false
		l.Parent = p
	end
end
local flight, deck, leg, brace, bar, solid = ROOF.flight, ROOF.deck, ROOF.leg, ROOF.brace, ROOF.bar, ROOF.solid

-- скат старого машзала в точке
local function hall(z: number): number
	local y = -1477 - z
	return if y > 14 then 49 + (46 - y) / 32 * 5 else 49 + (y + 17) / 31 * 5
end

-- ============================================================ 0. что мешало
-- кран на машзале уезжает с прохода на фонарь, огонь на третьем блоке с будущего выхода моста в угол
for _, d in A:GetDescendants() do
	if d.Name == "RoofCrane" and d:IsA("Model") and d:GetPivot().Position.X < 0 then
		d:PivotTo(CF(-64, B + 59, -1491) * d:GetPivot().Rotation)
	end
end
for _, p in (A:FindFirstChild("RoofFires", true) :: Instance):GetChildren() do
	if p:IsA("BasePart") and p.Position.X > 90 and p.Position.X < 104 then p.CFrame = CF(97, B + 93, -1523) end
end
-- крайний западный переход через фонарь сдвигается к парапету: рядом встаёт лестница на саркофаг
for _, p in A.RoofCover:GetChildren() do
	if p:IsA("BasePart") and math.abs(p.Position.X + 100) < 2.6 and p.Position.Z > -1484.9 and p.Position.Y < B + 63 and p.Position.Y > B + 45 then
		p.CFrame = p.CFrame + V3(-7, 0, 0)
	end
end
-- тонкие перила станции ловили пули и гранаты невидимой стенкой
local freed = 0
for _, p in A:GetDescendants() do
	if p:IsA("BasePart") and p.Name == "Solid" and p.Transparency >= 0.95 and p.CanCollide and p.CanQuery then
		local s = p.Size
		if math.min(s.X, s.Z) <= 0.45 and s.Y >= 2.4 and s.Y <= 4.6 then
			p.CanQuery = false
			freed += 1
		end
	end
end
task.wait()

-- ============================================================ 1. деаэраторная, верх 70, x 68..248, z −1460..−1432
ROOF.open("Deaerator")
for _, cx in { 98, 158, 218 } do -- короба и трубы кровли были только картинкой
	for i = 0, 2 do
		local x = cx - 20 + i * 20
		solid(CF(x, B + 72.5, -1445), V3(6, 5, 8), true)
		solid(CF(x + 7, B + 74.5, -1447), V3(2, 9, 2), true)
	end
end
for _, x in { 68.4, 128, 188, 247.6 } do solid(CF(x, B + 71.2, -1446), V3(if x > 100 and x < 200 then 1.6 else 0.8, 2.4, 28), true) end
for _, s in { { 68, 128.6 }, { 140.4, 242.6 } } do solid(CF((s[1] + s[2]) / 2, B + 71.2, -1459.6), V3(s[2] - s[1], 2.4, 0.8), true) end
for _, s in { { 68, 69.8 }, { 75.2, 248 } } do
	solid(CF((s[1] + s[2]) / 2, B + 71.2, -1432.4), V3(s[2] - s[1], 2.4, 0.8), true)
	solid(CF((s[1] + s[2]) / 2, B + 73.6, -1432.5), V3(s[2] - s[1], 2.4, 0.3))
end
for _, x in { 128, 188 } do
	ROOF.stile(x, -1454.8, 5, 70, 2.55)
	ROOF.stile(x, -1436.6, 5, 70, 2.55)
end
-- подъём с крыши машзала у третьего блока
flight(V3(100, hall(-1463.2) - 0.1, -1463.2), V3(114, 61, -1463.2), 5)
deck(114, 118, -1465.7, -1460.7, 61, "N")
flight(V3(118, 61, -1463.2), V3(132, 72.7, -1463.2), 5)
deck(132, 137, -1465.7, -1458.6, 72.7, "NE")
flight(V3(134.5, 70, -1455.2), V3(134.5, 72.7, -1458.6), 5, true)
for _, x in { 114.4, 117.6, 132.4, 136.6 } do leg(x, -1465.3, hall(-1465.3), if x < 120 then 60.7 else 72.4) end
-- подъём с восточного края
flight(V3(211.6, hall(-1463.2) - 0.1, -1463.2), V3(225.5, 61, -1463.2), 5)
deck(225.5, 229.5, -1465.7, -1460.7, 61, "N")
flight(V3(229.5, 61, -1463.2), V3(243, 72.7, -1463.2), 5)
deck(243, 247.6, -1465.7, -1458.6, 72.7, "NE")
flight(V3(245.3, 70, -1455.2), V3(245.3, 72.7, -1458.6), 4.6, true)
for _, x in { 226, 229, 243.4 } do leg(x, -1465.3, hall(-1465.3), if x < 240 then 60.7 else 72.4) end
ROOF.lamp(99, hall(-1460.6), -1460.8)
ROOF.lamp(210.8, hall(-1460.6), -1460.8)
station(ROOF.box(), "SlabPile", CF(150, B + 69.9, -1436.5) * yaw(4))
station(ROOF.box(), "Blocks", CF(172, B + 69.9, -1455.5) * yaw(90))
station(ROOF.box(), "VentBox", CF(207, B + 69.9, -1436.8))
station(ROOF.box(), "SlabPile", CF(228, B + 69.9, -1454) * yaw(90))
ROOF.close()

-- ============================================================ 2. башня, верх 92, x 44..67, z −1476..−1414
ROOF.open("Tower")
flight(V3(104, 70, -1456.5), V3(89, 82.2, -1456.5), 5)
deck(85, 89, -1459, -1454, 82.2, "NS")
flight(V3(85, 82.2, -1456.5), V3(70, 94.4, -1456.5), 5)
for _, q in { { 85.4, -1458.6 }, { 85.4, -1454.4 }, { 88.6, -1458.6 }, { 88.6, -1454.4 } } do leg(q[1], q[2], 70, 81.9) end
deck(62.6, 70, -1467.6, -1454, 94.4, "NSEW", { S = { 62.7, 67.2 }, E = { -1467.5, -1453.9 }, W = { -1466.6, -1461.4 } })
ROOF.rail(V3(69.85, B + 94.4, -1461.5), V3(69.85, B + 94.4, -1459))
flight(V3(59, 92, -1464), V3(62.6, 94.4, -1464), 5, true)
flight(V3(65, 92, -1450.4), V3(65, 94.4, -1454), 4.4, true)
for _, z in { -1467, -1455 } do brace(V3(69.6, 93.6, z), V3(67.1, 88, z)) end
-- парапет держит, только там, где нет настила
solid(CF(66.6, B + 93, -1433.8), V3(0.8, 2, 39), true)
solid(CF(66.6, B + 93, -1471.8), V3(0.8, 2, 8.2), true)
solid(CF(55.5, B + 93, -1414.4), V3(23, 2, 0.8), true)
solid(CF(44.4, B + 93, -1423), V3(0.8, 2, 17), true)
solid(CF(58.5, B + 93, -1475.6), V3(17, 2, 0.8), true)
station(ROOF.box(), "VentBox", CF(48.4, B + 91.9, -1430.6) * yaw(90))
-- марш к куполу
flight(V3(63.6, 92, -1472.7), V3(50, 105.2, -1472.7), 4.8, true) -- на первые ступени заходят и сбоку: у парапета тесно
ROOF.rail(V3(63.6, B + 92, -1475), V3(50, B + 105.2, -1475))
ROOF.rail(V3(60, B + 95.5, -1470.4), V3(50, B + 105.2, -1470.4))
deck(44.4, 50, -1475.6, -1461, 105.2, "NEW", { E = { -1475.1, -1470.3 }, W = { -1475.5, -1461.1 } })
ROOF.rail(V3(44.6, B + 105.2, -1461.2), V3(50, B + 105.2, -1461.2))
for _, q in { { 49.6, -1475.2 }, { 49.6, -1461.4 }, { 46.8, -1461.4 } } do leg(q[1], q[2], 92, 104.9) end
ROOF.lamp(61, 92, -1461)
ROOF.close()

-- ============================================================ 3. купол, скат 108 → 104, x −30..46, z −1442..−1476
ROOF.open("Dome")
local sarc = A.Station:FindFirstChild("Sarc4") or A:FindFirstChild("Sarc4", true)
for _, p in (sarc :: Instance):GetChildren() do -- прежний объём купола плоский, кровля наклонная: ноги тонули или висели
	if p:IsA("BasePart") and p.Name == "Solid" and math.abs(p.Size.X - 76) < 0.2 and math.abs(p.Size.Z - 44) < 0.2 then
		local top = B + 103.2
		local low = p.Position.Y - p.Size.Y / 2
		p.Size, p.CFrame = V3(76, top - low, 44), CF(p.Position.X, (top + low) / 2, p.Position.Z)
	end
end
local function slope(x0: number, x1: number, a: Vector3, b: Vector3) -- кровля поперёк X: a и b дают высоту и z краёв
	local p, q = V3((x0 + x1) / 2, B + a.Y, a.Z), V3((x0 + x1) / 2, B + b.Y, b.Z)
	solid(CFrame.lookAt((p + q) / 2, q) * CF(0, -0.75, 0), V3(x1 - x0, 1.5, (q - p).Magnitude), true)
end
slope(-30, 46, V3(0, 104.1, -1476), V3(0, 108.1, -1442))
slope(-30, 46, V3(0, 108.1, -1442), V3(0, 104, -1434))
for _, q in { { 8, -1448, 44, -1450 }, { 8, -1460, 44, -1463 }, { 12, -1470, 44, -1471 } } do -- балки усиления: за них можно лечь
	local a, b = V3(q[1], B + 109, q[2]), V3(q[3], B + 106.6, q[4])
	solid(CFrame.lookAt((a + b) / 2, b) * CF(0, -0.4, 0), V3(1.7, 2.4, (b - a).Magnitude), true)
end
solid(CF(-12, B + 107, -1463), V3(32.4, 14.4, 26.4), true) -- основание трубы
solid(CF(8, B + 109.7, -1443), V3(76, 3.2, 0.3)) -- перила над передним скатом
ROOF.rail(V3(9.2, B + 104.2, -1475.8), V3(44.4, B + 104.2, -1475.8))
-- мостки за трубой: купол — западная площадка
deck(4, 9.2, -1481.4, -1475.6, 104.2, "NE")
flight(V3(4, 104.2, -1478.9), V3(-27, 108.3, -1478.9), 5)
deck(-38, -27, -1481.4, -1475.6, 108.3, "NW")
for _, q in { { 8.6, 104 }, { 4.4, 104 }, { -6, 105.4 }, { -16, 106.8 }, { -27.4, 108 }, { -37.6, 108 } } do
	brace(V3(q[1], q[2] - 0.6, -1481), V3(q[1], q[2] - 8, -1476))
	brace(V3(q[1], q[2] - 0.7, -1481), V3(q[1], q[2] - 0.7, -1476))
end
ROOF.lamp(6, 104.2, -1474.6)
ROOF.close()

-- ============================================================ 4. западная площадка 108 и скат к 84, x −88..−30
ROOF.open("West")
do
	local a, b = V3(-88.6, B + 84.3, -1446), V3(-50, B + 108.8, -1446)
	solid(CFrame.lookAt((a + b) / 2, b) * CF(0, -1, 0), V3(60, 2, (b - a).Magnitude), true)
	solid(CF(-40, B + 107.7, -1468), V3(20.6, 1.2, 16), true)
	solid(CF(-40.5, B + 114, -1437.5), V3(23.2, 16, 45.2), true) -- надстройка с вертолётом
	local up = V3(0, 0, 0)
	for _, z in { -1475.8, -1416.2 } do ROOF.rail(V3(-83.6, B + 87.6, z) + up, V3(if z < -1450 then -50 else -52, B + 108.8, z) + up) end
	ROOF.rail(V3(-50, B + 108.4, -1475.8), V3(-38, B + 108.4, -1475.8))
	ROOF.rail(V3(-88.2, B + 84.5, -1470), V3(-88.2, B + 84.5, -1416.2))
	ROOF.rail(V3(-30.2, B + 108.4, -1475.4), V3(-30.2, B + 108.4, -1460.2))
	-- башня лестницы с крыши машзала
	station(ROOF.box(), "Stair32", CF(-93.2, B + 52.3, -1470) * yaw(-90), { far = true })
	deck(-90.6, -83.6, -1482.6, -1475.7, 84.5, "NE")
	flight(V3(-86.4, 84.5, -1477.4), V3(-86.4, 85.9, -1475), 4.2, true) -- скат тут уже выше настила
	for _, p in ROOF.box():GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Solid" and math.min(p.Size.X, p.Size.Z) <= 0.45 and p.Size.Y < 4.7 then p.CanQuery = false end
	end
	for _, q in { { -97.6, -1479 }, { -97.6, -1461 }, { -88.8, -1461 } } do -- низ башни стоит на скате
		part(ROOF.box(), CF(q[1], B + (hall(q[2]) + 52.3) / 2 - 0.4, q[2]), V3(1.6, 52.3 - hall(q[2]) + 0.9, 1.6), M.Concrete, GREY, true)
	end
	station(ROOF.box(), "SlabPile", CF(-37, B + 108.2, -1462.8), { scale = 0.8 })
	ROOF.lamp(-98.4, hall(-1480), -1480.2)
	ROOF.lamp(-84.4, 84.5, -1476.4)
end
ROOF.close()

-- ============================================================ 5. передний уступ 60, x −72..44, z −1430..−1410
ROOF.open("Ledge")
-- с деаэраторной по фасаду башни
flight(V3(72.5, 70, -1440), V3(72.5, 75.2, -1433.2), 5)
deck(70, 75, -1433.2, -1404, 75.2, "ESW", { W = { -1409, -1404.1 } })
flight(V3(48, 65.2, -1406.5), V3(70, 75.2, -1406.5), 5)
deck(37.4, 48, -1409.6, -1404, 65.2, "NSW", { N = { 37.5, 42.6 } })
flight(V3(40, 60, -1416.4), V3(40, 65.2, -1409.6), 5)
for _, q in { { 70.4, -1404.4, 0.8, 74.9 }, { 74.6, -1404.4, 0.8, 74.9 }, { 48, -1404.4, 34, 64.9 }, { 48, -1408.6, 34, 64.9 }, { 59, -1404.4, 34, 69.4 }, { 59, -1408.6, 34, 69.4 } } do leg(q[1], q[2], q[3], q[4]) end
for _, z in { -1428, -1420, -1412 } do brace(V3(70.4, 74.4, z), V3(67.1, 68, if z > -1415 then -1414.6 else z)) end
brace(V3(38, 64.4, -1404.4), V3(38, 57, -1410))
for _, s in { { -72, 37.4 }, { 42.6, 44 } } do
	solid(CF((s[1] + s[2]) / 2, B + 60.9, -1410.4), V3(s[2] - s[1], 1.8, 0.8), true)
	solid(CF((s[1] + s[2]) / 2, B + 63.3, -1411), V3(s[2] - s[1], 3.2, 0.3))
end
for i, q in { { 24, -1425.6, 4 }, { -4, -1417, 4 }, { -24, -1423, 90 } } do station(ROOF.box(), ({ "Blocks", "SlabPile", "VentBox" })[i], CF(q[1], B + 59.9, q[2]) * yaw(q[3])) end
-- на запад: через торец, по маршу и мостку обратно к машзалу
flight(V3(-67.6, 60, -1413.4), V3(-71, 62.3, -1413.4), 4.6, true)
deck(-76, -71, -1415.8, -1411, 62.3, "S")
flight(V3(-91, 50, -1413.4), V3(-76, 62.3, -1413.4), 4.8)
deck(-106, -91, -1416.6, -1410.8, 50, "SW")
for i = 0, 1 do
	station(ROOF.box(), if i == 0 then "GalleryA" else "GalleryB", CF(-102.4, B + 49.9 - i * 0.2, -1427.4 - i * 21.6) * yaw(90), { far = true, long = 21.6 / 24 })
end
station(ROOF.box(), "GalleryLeg16", CF(-102.4, B + 49.8, -1438.2) * yaw(90), { far = true })
ROOF.rail(V3(-98.9, B + 50, -1416.4), V3(-91.2, B + 50, -1416.4))
for _, q in { { -105.6, -1411.2 }, { -91.6, -1411.2 }, { -91.6, -1416.2 } } do leg(q[1], q[2], 30, 49.7) end
brace(V3(-75.6, 61.6, -1411.2), V3(-75.6, 53, -1415.8))
-- низкий западный корпус, верх 30
flight(V3(-109.3, 30, -1430.4), V3(-109.3, 49.2, -1459.6), 4.6)
for _, z in { -1445, -1454 } do leg(-109.3, z, 30, 30 + (-1430.4 - z) / 29.2 * 19.2 - 0.5) end
for i = 0, 2 do solid(CF(-103.5 + i * 9, B + 33.7, -1438), V3(5, 7.4, 12), true) end
for _, q in { { -95, -1400.4, 34, 0.8 }, { -111.6, -1435, 0.8, 70 } } do solid(CF(q[1], B + 30.9, q[2]), V3(q[3], 1.8, q[4]), true) end
for _, p in ROOF.box():GetDescendants() do
	if p:IsA("BasePart") and p.Name == "Solid" and math.min(p.Size.X, p.Size.Z) <= 0.45 and p.Size.Y < 4.7 then p.CanQuery = false end
end
ROOF.lamp(43, 60, -1417)
ROOF.lamp(-70, 60, -1415.4)
ROOF.close()

-- ============================================================ 6. третий блок: 92 и надстройка 112
ROOF.open("Unit3")
do
	local a, b = V3(69.6, B + 94.6, -1463.6), V3(91.4, B + 94.6, -1477.6)
	station(ROOF.box(), "GalleryA", CFrame.lookAt((a + b) / 2, b) * yaw(90), { far = true, long = (b - a).Magnitude / 24 })
	deck(89.2, 93.6, -1481.4, -1475.2, 94.6, "NS")
	flight(V3(97, 92, -1478.2), V3(93.6, 94.6, -1478.2), 5, true)
	-- наверх вдоль стены надстройки
	flight(V3(107, 92, -1480.3), V3(121, 103, -1480.3), 4.8)
	deck(121, 125, -1482.7, -1477.9, 103, "S")
	flight(V3(125, 103, -1480.3), V3(139, 114, -1480.3), 4.8)
	deck(139, 144, -1484.6, -1477.9, 114, "SE")
	flight(V3(141.5, 112, -1487.6), V3(141.5, 114, -1484.6), 4.8, true)
	for _, x in { 121.4, 124.6, 139.4, 143.6 } do leg(x, -1478.3, 92, if x < 130 then 102.7 else 113.7) end
	-- парапеты
	solid(CF(122, B + 94.6, -1473.4), V3(64, 5, 0.8))
	solid(CF(122, B + 93.2, -1473.4), V3(64, 2.4, 0.8), true)
	solid(CF(153.6, B + 94.6, -1503), V3(0.8, 5, 60))
	solid(CF(153.6, B + 93.2, -1503), V3(0.8, 2.4, 60), true)
	solid(CF(122, B + 93.2, -1532.6), V3(64, 2.4, 0.8), true)
	solid(CF(90.4, B + 93.2, -1506.8), V3(0.8, 2.4, 50.6), true)
	solid(CF(120.5, B + 112.9, -1483.4), V3(37, 1.8, 0.8), true)
	solid(CF(146, B + 112.9, -1483.4), V3(4, 1.8, 0.8), true)
	solid(CF(125, B + 112.9, -1526.6), V3(46, 1.8, 0.8), true)
	for _, x in { 102.4, 147.6 } do solid(CF(x, B + 112.9, -1505), V3(0.8, 1.8, 44), true) end
	for i = 0, 3 do solid(CF(95, B + 98, -1483 - i * 11), V3(3.4, 12, 3.4), true) end
	solid(CF(132, B + 116, -1503), V3(5, 8, 5), true) -- мачта крана
	for i, q in { { 112, -1494, 90 }, { 121, -1491, 0 }, { 141, -1514, 90 }, { 124, -1505, 4 } } do station(ROOF.box(), ({ "VentBox", "DuctRun", "Blocks", "SlabPile" })[i], CF(q[1], B + 111.9, q[2]) * yaw(q[3])) end
	station(ROOF.box(), "Blocks", CF(150.6, B + 91.9, -1508) * yaw(90))
	-- стремянка с северной крыши машзала
	ROOF.ladder(88.7, -1512, hall(-1512), 95, V3(-1, 0, 0))
	ROOF.lamp(105.4, 92, -1481.6)
end
ROOF.close()

-- ============================================================ 7. переходы через фонарь машзала в проход у саркофага
ROOF.open("Lantern")
for _, x in { -54, -28, 0, 30 } do
	local z = -1482.6
	flight(V3(x + 11, hall(z) - 0.1, z), V3(x + 2.2, 59.05, z), 3.4)
	deck(x - 2.4, x + 2.2, -1485.4, -1480.9, 59.05, "SW")
	if x ~= -28 then -- на −28 северный марш уже есть
		flight(V3(x, hall(-1510), -1510), V3(x, 59.05, -1497.3), 4.4)
	end
end
for _, x in { -40, 14 } do station(ROOF.box(), "VentBox", CF(x, B + hall(-1478.4) - 0.4, -1478.4) * yaw(90), { scale = 0.65 }) end
ROOF.close()

-- ============================================================ 8. бой: порталы на новых крышах и ящики
local E, W, N, So = V3(1, 0, 0), V3(-1, 0, 0), V3(0, 0, -1), V3(0, 0, 1)
local GATES: { { any } } = {
	{ 239, -1437, W, 70 }, { 14, -1419, W, 60 }, { 108, -1520, So, 112 }, { -46, -1470, E, 108.3 }, { 56, -1418.5, N, 92 },
	{ 112, -1437, E, 70 }, { -13, -1480, E, 52.3 },
}
for i, q in GATES do
	local at = V3(q[1], B + q[4] + 5.5, q[2])
	mark(H, "Zone_FinalePoint", "Finale_Portal" .. (36 + i), CFrame.lookAt(at, at + q[3]), V3(9, 11, 1), { Role = "Portal", Order = 36 + i, RegionId = "central_zone" })
end
local function crate(id: string, name: string, x: number, h: number, z: number, turn: number, tab: string)
	copy(H, "Loot_prip_lobby_01", "Loot_" .. id, CF(x, B + h, z) * yaw(turn), { ContainerId = id, RegionId = "central_zone", Tier = 5, LootTable = tab, DisplayName = name })
end
crate("cen_hallroof_01", "Ящик на машзале", -110, hall(-1480), -1480, 90, "military_armory")
crate("cen_dome_01", "Ящик под трубой", -26, 107.4, -1446.4, 0, "military_armory")
crate("cen_deaer_01", "Ящик на деаэраторной", 246, 70, -1450, -90, "military_armory")
crate("cen_unit3_01", "Ящик монтажников", 146, 112, -1524, -90, "lab_classified")

-- порталы не стоят внутри стен
local bad = {}
local op = OverlapParams.new()
op.FilterType = Enum.RaycastFilterType.Exclude
op.FilterDescendantsInstances = { WORLD.WorldMarkers }
for i in GATES do
	local p = H["Finale_Portal" .. (36 + i)] :: BasePart
	for _, zone in { p.CFrame, p.CFrame * CF(0, 0, -6) } do
		for _, t in workspace:GetPartBoundsInBox(zone * CF(0, 0.9, 0), V3(7, 8, 4), op) do
			if t.CanCollide and t ~= workspace.Terrain then table.insert(bad, (36 + i) .. ":" .. t:GetFullName():gsub(".*Architecture%.", "")) end
		end
	end
end
return ("крыши ЧАЭС: деталей %d, перила без стенки для пуль %d, порталы мешают: %s"):format(#G:GetDescendants(), freed, table.concat(bad, "; "))
