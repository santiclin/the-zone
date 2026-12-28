-- ART:npp_grounds
-- Новая площадка ЧАЭС к северу и западу: рельеф, горы за ней, пруд-охладитель, пятый блок (недострой), вторая турбинная,
-- хранилище, склады, насосная, ОРУ, галереи между крышами. Старые корпуса не трогает, кроме вертолёта и части западного забора.
-- Запуск: Edit, world_kit.luau + npp_kit.luau + этот скрипт, после npp.luau и npp_gate.luau. Можно повторять. _G.NppStage: 1 земля, 2 здания, 3 двор, 4 крыши для боя и метки.
local R = WORLD.Regions.CentralZone
local A = R.Architecture
local rng = Random.new(1988)
local Y, B = 28, 27.4
local FAR = { far = true }
local STAGE = (_G :: any).NppStage or 0
local X0, X1, Z0, Z1, ZW = -640, 250, -1790, -1560, -1424 -- запад, восток, север, край старого двора, южный край западной части
local POND = { x0 = -626, x1 = -470, z0 = -1776, z1 = -1612 }

local ROADS: { { any } } = {
	{ 13, V3(-229, 0, -1530), V3(-229, 0, -1590) },
	{ 14, V3(238, 0, -1590), V3(-440, 0, -1590) },
	{ 12, V3(232, 0, -1530), V3(232, 0, -1778), V3(-420, 0, -1778), V3(-420, 0, -1590) },
	{ 12, V3(-244, 0, -1590), V3(-244, 0, -1438), V3(-440, 0, -1438), V3(-440, 0, -1590) },
	{ 12, V3(-440, 0, -1540), V3(-626, 0, -1540) },
	{ 10, V3(-10, 0, -1590), V3(-10, 0, -1778) },
}
local function toRoad(x: number, z: number): number
	local best = 1e9
	for _, r in ROADS do
		for j = 2, #r - 1 do
			local a, b = r[j] :: Vector3, r[j + 1] :: Vector3
			local d, w = b - a, V3(x, 0, z) - a
			best = math.min(best, (w - d * math.clamp(w:Dot(d) / d:Dot(d), 0, 1)).Magnitude - r[1] / 2)
		end
	end
	return best
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
-- сколько до площадки: внутри 0
local function outside(x: number, z: number): number
	local function box(x0: number, x1: number, z0: number, z1: number): number
		return math.sqrt(math.max(x0 - x, x - x1, 0) ^ 2 + math.max(z0 - z, z - z1, 0) ^ 2)
	end
	return math.min(box(X0, X1, Z0, Z1 + 10), box(X0, -230, Z0, ZW), box(-238, 246, -1580, -1262))
end

if STAGE == 1 then
	-- ============================================================ земля
	local T = workspace.Terrain
	local want: { [string]: { any } } = {
		grass = { M.Grass, "ZoneGrass" }, weeds = { M.LeafyGrass, "ZoneLeafyGrass" }, soil = { M.Ground, "ZoneGround" },
		road = { M.Asphalt, "ZoneAsphalt" }, slab = { M.Concrete, "ZoneConcrete" },
	}
	local slots: { [string]: number } = {}
	for name, q in want do
		for i = 23, 63 do
			local mat, variant = T:GetMaterialSlot(i)
			if mat == q[1] and variant == q[2] then slots[name] = i end
		end
		assert(slots[name], "нет ячейки " .. name)
	end
	-- деревья на площадке убираем, остальные встают на новую землю
	local moved: { { any } } = {}
	local gone = 0
	for _, holder in { WORLD.Wilds, WORLD.Undergrowth, A.Station.Greenery } do
		for _, m in holder:GetDescendants() do
			if m:IsA("Model") and ASSETS.Vegetation:FindFirstChild(m.Name) then
				local at = m:GetPivot().Position
				if at.X > X0 - 80 and at.X < X1 + 70 and at.Z < ZW + 40 and at.Z > -1830 and (at.X < -230 or at.Z < Z1 + 6) then
					if outside(at.X, at.Z) < 3 then
						m:Destroy()
						gone += 1
					else
						table.insert(moved, { m, at.X, at.Z, (ground(at.X, at.Z)) })
					end
				end
			end
		end
	end
	for x0 = X0 - 80, X1 + 50, 80 do
		local x1 = math.min(x0 + 80, X1 + 70)
		for _, zz in { { -1920, -1680 }, { -1680, ZW + 44 } } do
			local r = Region3.new(V3(x0, -8, zz[1]), V3(x1, 112, zz[2])):ExpandToGrid(4)
			local lo = r.CFrame.Position - r.Size / 2
			local v = T:ReadVoxelChannels(r, 4, { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" })
			local idx, occ, wet = v.SolidMaterialIndex, v.SolidOccupancy, v.LiquidOccupancy
			for i = 1, #idx do
				for k = 1, #idx[1][1] do
					local x, z = lo.X + i * 4 - 2, lo.Z + k * 4 - 2
					local d = outside(x, z)
					local was = ground(x, z)
					local n = math.noise(x / 46, z / 46, 11)
					local h, pick = nil :: number?, nil :: string?
					local n1, n2 = math.noise(x / 34, z / 34, 3), math.noise(x / 9, z / 9, 7)
					if d <= 0.01 then
						if x < -238 or z < Z1 + 8 then
							h = Y
							pick = if n1 + n2 * 0.4 > 0.28 then "soil" elseif n1 < -0.2 then "weeds" else "grass"
							if toRoad(x, z) < 0.6 then pick = "road" end
							if x > POND.x0 and x < POND.x1 and z > POND.z0 and z < POND.z1 then h, pick = 13, "soil" end
						end
					else
						-- за северным забором горы, по бокам склон к прежней земле
						local rise = 0
						if z < Z0 then
							local side = math.clamp(math.min(x - (X0 - 76), (X1 + 66) - x) / 40, 0, 1)
							rise = smooth((Z0 - z) / 64) * (40 + n * 26 + n2 * 5) * (0.45 + 0.55 * side)
							if was < 1 then was = 34 + n * 14 end
							h = math.max(Y + rise, if z > -1822 then was * (1 - side) else 0)
							if z < -1896 then h = math.max(12, (h :: number) - (-1896 - z) * 1.6) end
						elseif d < 34 and (x < -238 or z < Z1) then
							h = Y + (was - Y) * smooth(d / 34)
						end
						if h then
							local fadeout = math.noise(x / 13, z / 13, 21) + 0.5
							if d / 60 < fadeout then pick = if n1 > 0.2 then "soil" elseif n1 < -0.2 then "weeds" else "grass" end
							if (h :: number) > 62 or (rise > 14 and n2 > 0.15) then pick = nil end
						end
					end
					if h then
						local top = h - 2
						local base = 14 -- обычная земля
						for j = 1, #idx[1] do
							local o = math.clamp((top - (lo.Y + (j - 1) * 4)) / 4, 0, 1)
							if o > 0 then
								if idx[i][j][k] <= 1 or occ[i][j][k] == 0 then idx[i][j][k] = base end
								if pick then idx[i][j][k] = slots[pick] end
							end
							occ[i][j][k] = o
							wet[i][j][k] = 0
						end
					end
				end
			end
			T:WriteVoxelChannels(r, 4, { SolidMaterialIndex = idx, SolidOccupancy = occ, LiquidOccupancy = wet })
			task.wait()
		end
	end
	for _, q in moved do
		local y = ground(q[2], q[3])
		if math.abs(y - q[4]) > 0.05 and q[1].Parent then q[1]:PivotTo(q[1]:GetPivot() + V3(0, y - q[4], 0)) end
	end
	-- вода в пруду, невидимая граница карты за новым гребнем
	T:FillBlock(CF((POND.x0 + POND.x1) / 2, 18, (POND.z0 + POND.z1) / 2), V3(POND.x1 - POND.x0, 12, POND.z1 - POND.z0), M.Water)
	for _, p in WORLD.Wilds.Border:GetChildren() do
		if p.Position.Z < -1700 then p.Position = V3(0, 150, -1796) end
		if math.abs(p.Position.X) > 700 then p.Size, p.Position = V3(4, 340, 2160), V3(p.Position.X, 150, -724) end
	end
	return ("земля готова: деревьев убрано %d, переставлено %d"):format(gone, #moved)
end

local function fire(x: number, y: number, z: number, big: boolean?)
	local src = nil
	for _, p in A.Station.RoofFires:GetChildren() do
		if p.Name == "RoofFire" and (src == nil or (p.Size.X > src.Size.X) == (big == true)) then src = p end
	end
	return src, CF(x, y, z)
end

if STAGE == 2 then
	-- ============================================================ здания
	local S = fresh(A, "Grounds")
	station(S, "Unit5", CF(-96, B, -1680), FAR)
	station(S, "Hall2", CF(110, B, -1680), FAR)
	for i, x in { 50, 110, 172 } do station(S, "TurboSet", CF(x, B + 0.9, -1684) * yaw(if i == 2 then 180 else 0)) end
	task.wait()
	station(S, "Store5", CF(-520, B, -1490), FAR)
	station(S, "Depot", CF(-330, B, -1690), { far = true, tint = { NppShield = C(104, 116, 118) } })
	station(S, "Depot", CF(-230, B, -1745), { far = true, tint = { NppShield = C(124, 112, 96) } })
	station(S, "Pump16", CF(-455, B, -1690) * yaw(-90), FAR)
	station(S, "Works", CF(120, B, -1752), FAR)
	station(S, "Stack2", CF(196, B - 2, -1750), { far = true, scale = 0.72, tint = { Metal = C(176, 172, 164), Plaster = C(150, 84, 70), CorrodedMetal = C(84, 72, 64) } })
	for i = 0, 3 do station(S, "Silo2", CF(222, B, -1640 - i * 15) * yaw(i * 40), FAR) end
	task.wait()
	-- башенные краны у недостроя
	station(S, "RoofCrane", CF(-160, B, -1748) * yaw(28), { far = true, scale = 2.6, name = "TowerCrane" })
	station(S, "RoofCrane", CF(-10, B, -1716) * yaw(150), { far = true, scale = 2.4, name = "TowerCrane" })
	for _, q in { { -160, -1748 }, { -10, -1716 } } do part(S, CF(q[1], Y + 1, q[2]), V3(14, 2.6, 14), M.Concrete, C(112, 111, 104)) end

	-- лестницы: спина к зданию, у верхней площадки мостик на крышу
	local function stair(item: string, cf: CFrame, top: number, exit: number)
		station(S, item, cf, FAR)
		part(S, cf * CF(exit, top - 0.25, -5.6), V3(4.6, 0.5, 2.6), M.Metal, C(120, 122, 118))
	end
	stair("Stair48", CF(-101, B, -1528) * yaw(180), 48, -8.2)
	stair("Stair48", CF(225, B, -1528) * yaw(180), 48, -8.2)
	stair("Stair32", CF(198.2, B, -1644.2), 32, -8.2)
	stair("Stair32", CF(13.6, B, -1715.8) * yaw(180), 32, -8.2)
	stair("Stair32", CF(121.8, B, -1715.8) * yaw(180), 32, -8.2)
	stair("Stair24", CF(-490, B, -1446.4), 24, 8.2)
	stair("Stair24", CF(-543.6, B, -1533.6) * yaw(180), 24, 8.2)
	stair("Stair24", CF(-454.4, B, -1491.8) * yaw(90), 24, 8.2)
	stair("Stair16", CF(-346.4, B, -1713.6) * yaw(180), 16, -8.2)
	stair("Stair16", CF(-246.4, B, -1768.6) * yaw(180), 16, -8.2)
	stair("Stair16", CF(-446.8, B, -1642.4), 16, -8.2)

	-- галереи: крыша старого машзала — пятый блок — вторая турбинная — снова старый машзал, и на запад к складу и насосной
	local function bridge(a: Vector3, b: Vector3, leg: number)
		local n = math.ceil((b - a).Magnitude / 25)
		local long = (b - a).Magnitude / n
		local look = CFrame.lookAt(a, b) * yaw(90) -- X вдоль галереи
		look = look.Rotation
		for i = 0, n - 1 do
			local at = a:Lerp(b, (i + 0.5) / n)
			station(S, if (i + leg) % 3 == 1 then "GalleryB" else "GalleryA", CF(at) * look, { far = true, long = long / 24 })
			if i > 0 then
				local p = a:Lerp(b, i / n)
				local flat = V3(b.X - a.X, 0, b.Z - a.Z)
				station(S, "GalleryLeg" .. leg, CFrame.lookAt(p, p + flat) * yaw(90), FAR)
			end
		end
	end
	bridge(V3(-85, B + 49, -1522.6), V3(-85, B + 48, -1640.4), 48)
	bridge(V3(40, B + 49, -1522.6), V3(40, B + 32, -1650.4), 48)
	bridge(V3(-30.4, B + 32, -1670), V3(10.4, B + 32, -1670), 48)
	bridge(V3(-161.6, B + 16, -1690), V3(-297.6, B + 16, -1690), 16)
	bridge(V3(-361.6, B + 16, -1690), V3(-440.4, B + 16, -1690), 16)
	task.wait()

	-- старая крыша машзала была только картинкой: скаты и фонарь получают столкновение, край — парапет
	local D = fresh(A, "HallRoof")
	local function solid(cf: CFrame, size: Vector3)
		local p = part(D, cf, size, M.Concrete, C(60, 60, 60), true)
		p.Name, p.Transparency, p.CastShadow = "Solid", 1, false
	end
	for _, q in { { -112, 90, -1508.8 }, { 154, 248, -1508.8 }, { 90, 154, -1508.8 } } do
		local x, w = (q[1] + q[2]) / 2, q[2] - q[1]
		-- z = -1477 - y модели: конёк y 14 на 54, край y 46 на 49, у стены y -17 на 49
		local function slope(y0: number, h0: number, y1: number, h1: number)
			local a, b = V3(x, B + h0, -1477 - y0), V3(x, B + h1, -1477 - y1)
			solid(CFrame.lookAt((a + b) / 2, b) * CF(0, -1, 0), V3(w, 2, (b - a).Magnitude))
		end
		slope(46, 49, 14, 54)
		slope(-17, 49, 14, 54)
		solid(CF(x, B + 56, -1491), V3(w, 6, 13))
	end
	-- вдоль северного края парапет; у лестниц и галерей проходы
	local GAPS = { { -92.8, 5 }, { -85, 7.4 }, { 40, 7.4 }, { 233.2, 5 } }
	local cur = -112
	table.insert(GAPS, { 249, 2 })
	for _, g in GAPS do
		local e = math.min(248, g[1] - g[2] / 2)
		if e - cur > 0.4 and not (cur < 90 and e > 154) then
			part(D, CF((cur + e) / 2, B + 50, -1522.4), V3(e - cur, 3.6, 0.9), M.Concrete, C(118, 117, 110))
			part(D, CF((cur + e) / 2, B + 51.9, -1522.4), V3(e - cur, 0.3, 1.5), M.CorrodedMetal, C(92, 72, 60)).CanCollide = false
		elseif e - cur > 0.4 then
			for _, s in { { cur, 88.6 }, { 155.4, e } } do
				part(D, CF((s[1] + s[2]) / 2, B + 50, -1522.4), V3(s[2] - s[1], 3.6, 0.9), M.Concrete, C(118, 117, 110))
				part(D, CF((s[1] + s[2]) / 2, B + 51.9, -1522.4), V3(s[2] - s[1], 0.3, 1.5), M.CorrodedMetal, C(92, 72, 60)).CanCollide = false
			end
		end
		cur = g[1] + g[2] / 2
	end
	part(D, CF(-111.6, B + 51.4, -1491), V3(0.9, 6.4, 62), M.Concrete, C(118, 117, 110))
	-- третий блок стоит поперёк крыши: обойти его можно по навесному мостку сзади
	local walk = V3(0, B + 49, -1537)
	bridge(V3(84, walk.Y, walk.Z), V3(160, walk.Y, walk.Z), 48)
	for _, x in { 80.6, 163.4 } do
		part(D, CF(x, B + 48.75, -1531), V3(7, 0.5, 19), M.Metal, C(120, 122, 118))
		for _, s in { -1, 1 } do
			if (x < 100) == (s < 0) then
				part(D, CF(x + s * 3.4, B + 50.8, -1531.6), V3(0.3, 3.6, 18), M.CorrodedMetal, C(92, 72, 60))
			end
		end
		part(D, CF(x, B + 50.8, -1540.4), V3(7, 3.6, 0.3), M.CorrodedMetal, C(92, 72, 60))
	end

	-- вертолёт на верхней площадке саркофага: ни лестниц, ни галерей туда нет
	local h = A:FindFirstChild("RoofHelicopter", true) :: BasePart
	h.CFrame = CF(-41, B + 122 + h.Size.Y / 2 - 0.4, -1438) * yaw(8) * CFrame.Angles(0, 0, -0.05)
	return ("здания: деталей %d"):format(#S:GetDescendants())
end

if STAGE == 3 then
	-- ============================================================ двор
	local G = fresh(A, "GroundsYard")
	local TINTS = { C(120, 66, 52), C(66, 88, 104), C(110, 112, 104), C(84, 98, 72), C(138, 112, 62) }
	local function box(x: number, z: number, turn: number, level: number?, open: boolean?)
		local t = TINTS[rng:NextInteger(1, #TINTS)]
		station(G, if open then "Box20Open" else "Box20", CF(x, Y + (level or 0) * 8.1 - 0.1, z) * yaw(turn), { tint = { Metal = t, CorrodedMetal = t:Lerp(C(60, 46, 38), 0.6) } })
	end
	-- 1. площадка контейнеров между складом и пятым блоком
	for _, q in { { -276, -1618, 90 }, { -266, -1618, 90 }, { -246, -1626, 0 }, { -224, -1612, 0, 0, true }, { -198, -1622, 90 }, { -276, -1650, 0 }, { -252, -1662, 90 }, { -220, -1650, 0 }, { -196, -1656, 90, 0, true }, { -180, -1640, 0 },
		{ -276, -1618, 90, 1 }, { -246, -1626, 0, 1 }, { -220, -1650, 0, 1 },
		{ -400, -1612, 0 }, { -376, -1618, 90 }, { -390, -1640, 0, 0, true }, { -360, -1646, 90 }, { -404, -1660, 90 }, { -400, -1612, 0, 1 }, { -340, -1620, 0 }, { -312, -1630, 20 },
		{ -390, -1730, 90 }, { -380, -1752, 0 }, { -350, -1742, 0, 0, true }, { -310, -1750, 90 }, { -290, -1736, 0 },
		{ -606, -1470, 90 }, { -606, -1494, 90, 0, true }, { -620, -1520, 0 }, { -600, -1560, 0 }, { -560, -1572, 0 }, { -560, -1572, 0, 1 } } do
		box(q[1], q[2], q[3] + rng:NextNumber(-3, 3), q[4], q[5])
	end
	task.wait()
	-- 2. ОРУ: порталы, выключатели, автотрансформаторы, провода
	local COLS = { -400, -366, -332, -298 }
	local ROWS = { -1456, -1502, -1552 }
	for _, x in COLS do
		for _, z in ROWS do station(G, "SwitchGate", CF(x, B, z), FAR) end
		station(G, "Knife3", CF(x, B, -1468))
		station(G, "Breaker", CF(x, B, -1482))
		if x ~= -366 then station(G, "AutoTrafo", CF(x, B, -1524)) end
		station(G, "Knife3", CF(x, B, -1540))
		for _, dx in { -9, 0, 9 } do
			for r = 1, 2 do
				local a, b = V3(x + dx, B + 18.4, ROWS[r]), V3(x + dx, B + 18.4, ROWS[r + 1])
				local prev = a
				for k = 1, 5 do
					local u = k / 5
					local p = a:Lerp(b, u) - V3(0, 3.4 * 4 * u * (1 - u), 0)
					part(G, CFrame.lookAt((prev + p) / 2, p), V3(0.14, 0.14, (p - prev).Magnitude), M.Metal, C(34, 34, 34), false).CastShadow = false
					prev = p
				end
			end
		end
	end
	station(G, "Shed", CF(-366, B, -1524) * yaw(90))
	task.wait()
	-- 3. вокруг хранилища: вагоны-контейнеры с топливом
	for _, q in { { -590, -1448, 0 }, { -566, -1446, 0 }, { -480, -1556, 0 }, { -502, -1560, 6 }, { -524, -1556, -4 }, { -626, -1500, 90 } } do
		station(G, "Cask", CF(q[1], Y - 0.2, q[2]) * yaw(q[3]), { tint = { Plaster = C(150, 146, 132) } })
	end
	-- 4. стройка: плиты, блоки, трубы, техника
	for _, q in { { -150, -1622, 0 }, { -118, -1616, 12 }, { -60, -1620, -8 }, { -30, -1628, 80 }, { -40, -1736, 0 }, { -70, -1748, 90 }, { -100, -1740, 6 }, { 26, -1624, 0 }, { 90, -1618, 90 }, { 150, -1624, 5 }, { 60, -1728, 0 }, { 180, -1566, 0 }, { 60, -1566, 14 }, { -50, -1562, 0 }, { -160, -1566, 80 }, { -300, -1580, 0 }, { -470, -1590, 20 } } do
		station(G, "SlabPile", CF(q[1], Y - 0.1, q[2]) * yaw(q[3]))
	end
	for _, q in { { -136, -1626, 30 }, { -78, -1614, 0 }, { 0, -1612, 0 }, { 60, -1628, 10 }, { 120, -1612, -14 }, { 184, -1618, 0 }, { -30, -1752, 40 }, { -120, -1758, 0 }, { 30, -1744, 90 }, { 110, -1562, 0 }, { 10, -1566, 6 }, { -110, -1556, 0 }, { -190, -1560, 20 }, { -270, -1566, 90 }, { -340, -1576, 0 }, { -430, -1622, 90 }, { -470, -1446, 0 }, { -540, -1434, 8 }, { -258, -1490, 90 }, { -258, -1530, 84 }, { -200, -1590, 90 }, { -166, -1594, 0 }, { 70, -1594, 4 }, { 204, -1600, 90 } } do
		station(G, "Blocks", CF(q[1], Y - 0.1, q[2]) * yaw(q[3]))
	end
	for _, q in { { -54, -1594, 90 }, { 130, -1580, 20 }, { -320, -1602, 0 }, { -130, -1732, 60 } } do place(G, "ConcreteRings", CF(q[1], Y, q[2]) * yaw(q[3])) end
	place(G, "Dozer", CF(-52, Y - 0.1, -1612) * yaw(130))
	place(G, "Dozer", CF(-174, Y - 0.1, -1760) * yaw(20))
	for _, q in { { "Truck", -290, -1594, 84 }, { "Truck", 170, -1586, 92 }, { "APC", 40, -1606, 60 }, { "APC", -430, -1500, 0 }, { "Truck", -444, -1570, 10 }, { "Truck", 214, -1690, 4 }, { "APC", -200, -1724, 200 } } do
		prop(G, q[1], CF(q[2], Y, q[3]) * yaw(q[4]), if q[1] == "APC" then C(80, 86, 68) else C(90, 88, 74))
	end
	-- труба вдоль северной улицы и подпорные стенки
	for i = 0, 7 do
		local x = 20 + i * 24
		if i ~= 3 then station(G, if i == 5 then "RackBroken" else "Rack", CF(x, B, -1550), FAR) end
	end
	for _, q in { { -146, -1578, 0 }, { -20, -1576, 0 }, { 150, -1574, 0 }, { -350, -1580, 0 }, { -506, -1546, 0 }, { -420, -1486, 90 }, { -262, -1470, 90 }, { 30, -1732, 90 }, { -186, -1690, 90 }, { -186, -1712, 90 } } do station(G, "LowWall", CF(q[1], B, q[2]) * yaw(q[3])) end
	for _, q in { { 214, -1560 }, { 222, -1728 } } do station(G, "Tank", CF(q[1], B, q[2]), { far = true, scale = 0.7 }) end
	for _, q in { { -590, -1590, 0 }, { -540, -1594, 180 } } do place(G, "PlantTank", CF(q[1], Y, q[2]) * yaw(q[3])) end
	task.wait()
	-- 5. берег пруда: бетонные стенки, сходы к воде, трубы насосной
	local cx, cz, w, l = (POND.x0 + POND.x1) / 2, (POND.z0 + POND.z1) / 2, POND.x1 - POND.x0, POND.z1 - POND.z0
	local LIME = C(120, 118, 108)
	for _, q in { { cx, POND.z1 + 1, w + 8, 4 }, { cx, POND.z0 - 1, w + 8, 4 }, { POND.x0 - 1, cz, 4, l + 8 }, { POND.x1 + 0.6, cz, 3, l + 8 } } do
		part(G, CF(q[1], Y - 7, q[2]), V3(q[3], 15.4, q[4]), M.Concrete, LIME)
	end
	for i = 0, 5 do -- сход у южного берега: из воды можно выйти
		part(G, CF(-560, Y - 1.6 - i * 1.6, POND.z1 - 2 - i * 2.4), V3(18, 2.4, 3), M.Concrete, LIME)
	end
	for _, z in { -1723, -1709.8, -1683.4, -1670 } do
		part(G, CF(-472, Y - 4, z) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(0, 0, 0), V3(8, 5, 5), M.CorrodedMetal, C(96, 74, 60)).Shape = Enum.PartType.Cylinder
	end
	-- 6. забор и вышки
	local function fence(x0: number, z0: number, x1: number, z1: number, gaps: { { number } })
		local a, b = V3(x0, 0, z0), V3(x1, 0, z1)
		local n = math.round((b - a).Magnitude / 10)
		for i = 0, n - 1 do
			local p = a:Lerp(b, (i + 0.5) / n)
			local skip = false
			for _, q in gaps do if i >= q[1] and i <= q[2] then skip = true end end
			if not skip then
				place(G, "Fence", CFrame.lookAt(V3(p.X, Y - 0.5, p.Z), V3(p.X, Y - 0.5, p.Z) + (b - a):Cross(Vector3.yAxis)) * CFrame.Angles(0, 0, if rng:NextNumber() < 0.1 then 0.07 else 0), { tint = { Concrete = C(112, 111, 104) } })
			end
		end
		task.wait()
	end
	local yard = A.Station.Yard
	for _, d in yard:GetChildren() do
		local p = d:IsA("Model") and d:GetPivot().Position
		if p and d.Name == "Fence" and p.X < -230 and p.Z < -1426 then d:Destroy() end
	end
	fence(-238, ZW, X0 + 4, ZW, { { 9, 10 } })
	fence(X0 + 4, ZW, X0 + 4, Z0 + 4, {})
	fence(X0 + 4, Z0 + 4, X1 - 6, Z0 + 4, {})
	fence(X1 - 6, Z0 + 4, X1 - 6, -1420, {})
	for _, q in { { -624, -1436, 135 }, { -624, -1778 + 6, 45 }, { 236, -1772, -45 }, { -258, -1436, 180 }, { -452, -1776, 0 }, { 4, -1774, 0 } } do
		place(G, "BaseTower", CF(q[1], Y, q[2]) * yaw(q[3]), { far = true })
	end
	-- 7. прожекторы и фонари: в бою видно, откуда идут
	local function flood(x: number, y: number, z: number, turn: number, scale: number?)
		local k = scale or 1
		local at = CF(x, y, z) * yaw(turn)
		local m = station(G, "FloodPole", at, { far = true, scale = k })
		local lens = part(m, at * CF(0, 41.6 * k, 2.6 * k), V3(7, 1, 0.2) * k, M.SmoothPlastic, C(230, 238, 240), false)
		lens.Name, lens.Transparency = "Lens", 1
		local s = Instance.new("SpotLight")
		s.Face, s.Angle, s.Range, s.Brightness, s.Color, s.Shadows = Enum.NormalId.Back, 90, 60, 3.4, C(214, 230, 240), false
		s.Parent = lens
		local src = A.Station.Yard:FindFirstChild("Glare", true)
		if src then
			local glare = src:Clone() :: any
			if k < 1 then -- низкая мачта у самых глаз не должна слепить
				local ks = {}
				for _, q in glare.Size.Keypoints do table.insert(ks, NumberSequenceKeypoint.new(q.Time, q.Value * 0.3, q.Envelope * 0.3)) end
				glare.Size = NumberSequence.new(ks)
			end
			glare.Parent = lens
		end
	end
	for _, q in { { -170, -1606, 30 }, { -20, -1606, -20 }, { 214, -1624, 180 }, { -282, -1600, 0 }, { -430, -1604, 40 }, { -446, -1452, -60 }, { -262, -1550, 180 }, { -606, -1548, 40 }, { -190, -1772, 160 }, { 60, -1772, 180 } } do
		flood(q[1], B, q[2], q[3])
	end
	-- на крышах мачты низкие
	for _, q in { { -106, B + 49.2, -1500, 90 }, { 204, B + 32, -1656, -120 }, { 16, B + 32, -1704, 40 }, { -574, B + 24, -1522, 40 }, { -466, B + 24, -1458, -140 }, { -130, B + 48, -1712, 30 }, { -356, B + 16, -1702, 60 } } do
		flood(q[1], q[2], q[3], q[4], 0.42)
	end
	-- в турбинной и в недострое тусклые лампы
	local function lamp(x: number, y: number, z: number, color: Color3, range: number)
		local rodp = part(G, CF(x, y + 2, z), V3(0.14, 4, 0.14), M.Metal, C(40, 40, 38), false)
		rodp.CastShadow = false
		local p = part(G, CF(x, y, z), V3(1.6, 0.5, 1.6), M.Neon, color, false)
		p.Name, p.CastShadow = "WorkLamp", false
		part(G, CF(x, y + 0.5, z), V3(2.4, 0.5, 2.4), M.CorrodedMetal, C(74, 70, 64), false).CastShadow = false
		local e = Instance.new("PointLight")
		e.Color, e.Range, e.Brightness, e.Shadows = color, range, 1.7, false
		e.Parent = p
	end
	for i = 0, 4 do lamp(30 + i * 40, B + 20, -1668, C(255, 206, 140), 46) end
	for i = 0, 3 do lamp(50 + i * 40, B + 20, -1698, C(255, 206, 140), 46) end
	for _, q in { { -151, 14, -1660 }, { -63, 14, -1650 }, { -40, 14, -1700 }, { -130, 14, -1706 }, { -63, 30, -1650 }, { -140, 30, -1700 }, { -96, 46, -1650 }, { -140, 46, -1660 } } do lamp(q[1], B + q[2] - 4.4, q[3], C(255, 196, 120), 34) end
	-- 8. огонь
	for _, old in A.Station.RoofFires:GetChildren() do if old:GetAttribute("Grounds") then old:Destroy() end end
	for _, q in { { 172, 32, -1696, false }, { -140, 48, -1664, false }, { -480, 24, -1512, true }, { -214, 16, -1752, false }, { -50, 0.6, -1676, false } } do
		local src, cf = fire(q[1], B + q[2] + 0.5, q[3], q[4])
		if src then
			local c = src:Clone()
			c.CFrame = cf
			c:SetAttribute("Grounds", true)
			c.Parent = A.Station.RoofFires
		end
	end
	-- 9. мусор и сухая трава
	for i = 1, 90 do
		local x, z = rng:NextNumber(X0 + 10, X1 - 12), rng:NextNumber(Z0 + 10, Z1 - 4)
		if toRoad(x, z) > 3 and not (x < POND.x1 + 6 and z < POND.z1 + 8) and free(x, Y, z, 4) then
			furn(G, if i % 3 == 0 then "Pallets" elseif i % 7 == 0 then "Spool" else "Rubble", CF(x, Y - 0.1, z) * yaw(rng:NextNumber(0, 360)), { scale = rng:NextNumber(0.8, 1.8), solid = i % 3 == 0 })
		end
	end
	local V = fresh(A, "GroundsGreenery")
	local count = 0
	for i = 1, 520 do
		local x, z = rng:NextNumber(X0 - 20, X1 + 30), rng:NextNumber(-1850, ZW + 20)
		if x < -238 or z < Z1 + 6 then
			local y, _, n = ground(x, z)
			local inside = outside(x, z) < 1
			if n.Y > 0.7 and toRoad(x, z) > 2 and not (x > POND.x0 - 5 and x < POND.x1 + 5 and z > POND.z0 - 5 and z < POND.z1 + 5) and free(x, y, z, if inside then 2 else 4) then
				if inside then
					plant(V, if i % 9 == 0 then "Dead" .. rng:NextInteger(1, 3) else "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.2), rng, C(104, 100, 72))
				elseif y < 74 then
					plant(V, if i % 2 == 0 then "Dead" .. rng:NextInteger(1, 3) else "Pine" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.7, 1.2), rng, C(86, 82, 62))
				end
				count += 1
			end
		end
		if i % 60 == 0 then task.wait() end
	end
	return ("двор: деталей %d, растений %d"):format(#G:GetDescendants(), count)
end
if STAGE == 4 then
	-- ============================================================ крыши: укрытия, переходы, порталы, ящики, охрана
	local G = fresh(A, "RoofCover")
	local H = R.GameplayHooks
	local STEEL, RUST = C(120, 122, 118), C(92, 72, 60)
	-- высота ската старой крыши в точке
	local function hallY(z: number): number
		local y = -1477 - z
		return B + (if y > 14 then 49 + (46 - y) / 32 * 5 else 49 + (y + 17) / 31 * 5)
	end
	-- порталы: номер задаёт круг, соседние стоят в разных концах станции и по очереди внизу и наверху
	local N, So, E, W = V3(0, 0, -1), V3(0, 0, 1), V3(1, 0, 0), V3(-1, 0, 0)
	local GATES: { { any } } = {
		{ 72, -1304, N }, { -545, -1463, So, B + 24 }, { 0, -1552, W }, { 176, -1668, W, B + 32 }, { -349, -1512, E }, { -60, -1512, E, hallY(-1512) },
		{ 229, -1306, W }, { -130, -1657, E, B + 48 }, { -560, -1586, E }, { 206, -1512, W, hallY(-1512) }, { -140, -1290, N }, { -463, -1716, So, B + 16 },
		{ 100, -1744 + 18, N }, { 82, -1466, N, hallY(-1466) }, { -236, -1700, So }, { 40, -1692, E, B + 32 }, { -192, -1402, So }, { -490, -1518, W, B + 24 },
		{ 130, -1697, W, B + 0.9 }, { -62, -1650, So, B + 32 }, { -430, -1690, E }, { 200, -1552, W }, { -310, -1690, W, B + 16 }, { -60, -1382, So },
		{ -124, -1706, E, B + 16 }, { 108, -1662, N, B + 32 }, { 160, -1384, W }, { -40, -1664, W, B + 48 }, { -310, -1590, W }, { -566, -1518, E, B + 24 }, { -390, -1660, So }, { -214, -1564, E }, { 30, -1586, W }, { -238, -1745, E, B + 16 }, { 60, -1340, So }, { -90, -1752, E },
	}
	for _, d in H:GetChildren() do if (d.Name:find("^Finale_Portal") or d.Name:find("^Finale_Rally")) then d:Destroy() end end
	local keep: { Vector3 } = {}
	for i, q in GATES do
		local y = q[4] or ground(q[1], q[2])
		local at = V3(q[1], y + 5.5, q[2])
		mark(H, "Zone_FinalePoint", "Finale_Portal" .. i, CFrame.lookAt(at, at + q[3]), V3(9, 11, 1), { Role = "Portal", Order = i, RegionId = "central_zone" })
		table.insert(keep, at)
		table.insert(keep, at + q[3] * 7)
	end
	-- у лестниц и галерей проход свободен
	for _, q in { { -92.8, 49, -1518 }, { -85, 49, -1518 }, { 40, 49, -1518 }, { 233, 49, -1518 }, { 84, 49, -1518 }, { 160, 49, -1518 }, { 190, 32, -1655 }, { 40, 32, -1655 }, { 15, 32, -1670 }, { 22, 32, -1705 }, { 130, 32, -1705 }, { -482, 24, -1457 }, { -552, 24, -1523 }, { -465, 24, -1500 },
		{ -338, 16, -1703 }, { -303, 16, -1690 }, { -357, 16, -1690 }, { -238, 16, -1758 }, { -445, 16, -1690 }, { -455, 16, -1653 }, { -85, 48, -1645 }, { -36, 32, -1670 }, { -156, 16, -1690 } } do
		table.insert(keep, V3(q[1], B + q[2] + 3, q[3]))
	end
	-- где идёт бой по участкам: сюда ведёт метка, здесь же приходят в себя после гибели
	local RALLY: { { any } } = {
		{ 18, -1336, So }, { 40, -1512, W, hallY(-1512) }, { -85, -1645, N, B + 48 }, { 190, -1657, W, B + 32 },
		{ -236, -1600, W }, { -482, -1460, W, B + 24 }, { -20, -1572, W },
	}
	for i, q in RALLY do
		local at = V3(q[1], (q[4] or ground(q[1], q[2])) + 5.5, q[2])
		mark(H, "Zone_FinalePoint", "Finale_Rally" .. i, CFrame.lookAt(at, at + q[3]), V3(4, 6, 1), { Role = "Rally", Order = i, RegionId = "central_zone" })
		table.insert(keep, at)
		table.insert(keep, at + q[3] * 6)
	end
	local placed: { Vector3 } = {}
	local function cover(item: string, x: number, y: number, z: number, turn: number, o: any?)
		local at = V3(x, y, z)
		for _, k in keep do if (k * V3(1, 0, 1) - at * V3(1, 0, 1)).Magnitude < (if item == "DuctRun" then 15 else 10.5) and math.abs(k.Y - y) < 9 then return end end
		station(G, item, CF(x, y - 0.15, z) * yaw(turn), o)
		table.insert(placed, at)
	end
	-- старый машзал: две полосы вдоль фонаря
	for i, x in { -100, -72, -44, -16, 12, 62, 170, 194, 218, 240 } do
		local z = if i % 2 == 0 then -1505 else -1515
		cover(({ "VentBox", "DuctRun", "SlabPile" })[i % 3 + 1], x, hallY(z) - 0.6, z, if i % 3 == 1 then 90 else 0)
		local z2 = if i % 2 == 0 then -1466 else -1475
		if x + 8 < -94 or x > 160 then cover( -- дальше к югу стоит саркофаг
			({ "DuctRun", "VentBox", "Blocks" })[i % 3 + 1], x + 8, hallY(z2) - 0.6, z2, if i % 3 == 0 then 90 else 4) end
	end
	-- переходы через фонарь и ходовые мостки по его верху
	for _, x in { -100, -28, 72, 184, 236 } do
		local top = B + 59.05
		for _, s in if x == -28 then { -1 } else { -1, 1 } do
			local z0, z1 = -1491 + s * 18.5, -1491 + s * 6.3
			local y0 = hallY(z0) + 0.1
			local a, b = V3(x, y0, z0), V3(x, top, z1)
			local mid = CFrame.lookAt((a + b) / 2, b)
			local ramp = part(G, mid * CF(0, -0.3, 0), V3(4.4, 0.6, (b - a).Magnitude), M.Concrete, C(80, 80, 80), true)
			ramp.Transparency, ramp.CastShadow, ramp.Name = 1, false, "Solid"
			local n = math.ceil((top - y0) / 0.8)
			for i = 1, n do
				local p = a:Lerp(b, (i - 0.5) / n)
				part(G, CF(x, y0 + (top - y0) * i / n - 0.1, p.Z), V3(4.4, 0.2, math.abs(z1 - z0) / n + 0.1), M.Metal, STEEL, false).CastShadow = false
			end
			for _, w in { -2.3, 2.3 } do
				part(G, mid * CF(w, -0.2, 0), V3(0.3, 0.7, (b - a).Magnitude), M.CorrodedMetal, RUST, false)
				part(G, mid * CF(w, 3, 0), V3(0.2, 0.2, (b - a).Magnitude), M.CorrodedMetal, RUST, false)
				for i = 0, 3 do
					local p = a:Lerp(b, i / 3)
					part(G, CF(x + w, p.Y + 1.5, p.Z), V3(0.2, 3, 0.2), M.CorrodedMetal, RUST, false)
				end
			end
		end
	end
	for _, x in { -80, -52, -6, 26, 76, 104, 140, 166, 208 } do
		part(G, CF(x, B + 60.9, -1491) * yaw(rng:NextNumber(-8, 8)), V3(7, 3.4, 1.2), M.CorrodedMetal, C(100, 82, 68))
		part(G, CF(x, B + 59.3, -1491), V3(7.6, 0.5, 2.6), M.Metal, STEEL)
	end
	task.wait()
	-- вторая турбинная: три световых фонаря посередине, короба и вентиляторы по сторонам
	for i, x in { 34, 72, 110, 148, 186 } do cover("Skylight2", x, B + 32, -1680, 0, { scale = 1.2 }) end
	for i, x in { 26, 52, 78, 104, 132, 158, 196 } do
		cover(({ "VentBox", "DuctRun", "SlabPile" })[i % 3 + 1], x, B + 32, -1664 + (i % 2) * 5, if i % 3 == 1 then 0 else 90)
		cover(({ "DuctRun", "Blocks", "VentBox" })[i % 3 + 1], x + 8, B + 32, -1701 + (i % 2) * 6, if i % 3 == 2 then 90 else 0)
	end
	-- пятый блок: штабеля и блоки на этажах
	for _, q in { { "SlabPile", -150, 48, -1700, 90 }, { "Blocks", -126, 48, -1650, 0 }, { "SlabPile", -106, 48, -1650, 4 }, { "Blocks", -64, 48, -1648, 90 }, { "Blocks", -128, 48, -1680, 90 }, { "VentBox", -148, 48, -1684, 0 },
		{ "Blocks", -126, 32, -1650, 90 }, { "SlabPile", -96, 32, -1650, 0 }, { "Blocks", -42, 32, -1684, 90 }, { "SlabPile", -84, 32, -1710, 0 }, { "Blocks", -152, 32, -1662, 0 },
		{ "Blocks", -112, 16, -1650, 0 }, { "SlabPile", -72, 16, -1652, 90 }, { "Blocks", -44, 16, -1690, 90 }, { "SlabPile", -96, 16, -1711, 0 }, { "Blocks", -128, 16, -1676, 90 }, { "SlabPile", -148, 16, -1672, 90 },
		{ "SlabPile", -140, 0.9, -1660, 0 }, { "Blocks", -120, 0.9, -1706, 0 }, { "SlabPile", -60, 0.9, -1654, 90 }, { "Blocks", -48, 0.9, -1690, 0 } } do
		cover(q[1], q[2], B + q[3], q[4], q[5])
	end
	-- хранилище, склады, насосная
	for i, x in { -570, -550, -512, -488, -470 } do
		cover(({ "VentBox", "DuctRun", "Skylight2" })[i % 3 + 1], x, B + 24, -1464 + (i % 2) * 6, if i % 2 == 0 then 0 else 90)
		cover(({ "DuctRun", "SlabPile", "VentBox" })[i % 3 + 1], x + 6, B + 24, -1518 + (i % 2) * 5, 0)
	end
	for _, q in { { "Skylight2", -330, -1690, 0 }, { "VentBox", -350, -1680, 0 }, { "DuctRun", -322, -1702, 0 }, { "VentBox", -314, -1678, 0 }, { "Skylight2", -230, -1745, 0 }, { "DuctRun", -214, -1735, 0 }, { "VentBox", -250, -1738, 90 }, { "VentBox", -206, -1756, 0 },
		{ "VentBox", -463, -1674, 90 }, { "DuctRun", -464, -1702, 90 }, { "Blocks", -446, -1722, 90 } } do
		cover(q[1], q[2], B + 16, q[3], q[4])
	end
	task.wait()

	-- ящики: патроны и аптечки на долгий бой
	local function crate(id: string, name: string, x: number, y: number, z: number, turn: number, tab: string)
		copy(H, "Loot_prip_lobby_01", "Loot_" .. id, CF(x, y, z) * yaw(turn), { ContainerId = id, RegionId = "central_zone", Tier = 5, LootTable = tab, DisplayName = name })
	end
	crate("cen_hall2_01", "Ящик у турбины", 132, B + 0.9, -1658, 0, "military_armory")
	crate("cen_hall2_roof", "Ящик на крыше турбинной", 206, B + 32.2, -1704, 0, "military_armory")
	crate("cen_unit5_01", "Ящик строителей", -152, B + 48, -1650, 90, "military_armory")
	crate("cen_unit5_02", "Ящик на недострое", -84, B + 16, -1644, 0, "lab_classified")
	crate("cen_store_01", "Ящик на хранилище", -574, B + 24.2, -1480, 90, "military_armory")
	crate("cen_depot_01", "Груз на рампе", -346, B + 3.6, -1670, 0, "military_armory")
	crate("cen_pump_01", "Ящик насосной", -444, B + 16.2, -1668, 90, "lab_classified")
	crate("cen_hallroof_01", "Ящик на машзале", -106, hallY(-1466), -1466, 90, "military_armory")
	-- охрана новой площадки
	local function guard(id: string, x: number, y: number, z: number, who: string, count: number, radius: number)
		mark(H, "Zone_NpcSpawn", "NpcSpawn_" .. id, CF(x, y + 2, z), V3(4, 1, 4), { SpawnId = id, Faction = "Choir", NpcArchetype = who, Count = count, PatrolRadius = radius, DangerTier = 5, RespawnSeconds = 900, RegionId = "central_zone", PatrolRouteId = "" })
	end
	guard("cen_unit5_guard", -100, Y, -1628, "military_patrol", 2, 26)
	guard("cen_hall2_guard", 100, B + 0.9, -1672, "military_patrol", 2, 16)
	guard("cen_store_guard", -500, Y, -1546, "military_patrol", 2, 26)
	guard("cen_yard_guard", -300, Y, -1604, "choir_exo", 1, 14)
	-- разряд в ОРУ и воронка на стройке
	copy(H, "Anomaly_cen_electro_01", "Anomaly_cen_electro_02", CF(-383, Y + 2.2, -1512), { AnomalyId = "cen_electro_02" })
	copy(H, "ArtifactSpawn_cen_electro_01", "ArtifactSpawn_cen_electro_02", CF(-383, Y + 2.2, -1498), { SpawnId = "art_cen_electro_02" })
	-- от выброса: вторая турбинная изнутри
	mark(H, "Zone_BlowoutShelter", "Shelter_Hall2", CF(110, B + 16, -1680), V3(196, 29, 56), { ShelterId = "shelter_cen_hall2", RegionId = "central_zone", DisplayName = "Вторая турбинная" })
	-- объёмы региона: основной прежний, добавка без метки на карте
	local main = WORLD.WorldMarkers.Region_CentralZone
	main.Size = V3(480, 240, 330) -- чуть меньше «Припяти»: у ворот станции место называется ЧАЭС
	for name, q in { Region_CentralZone_North = { -240, 252, -1800, -1564 }, Region_CentralZone_West = { -645, -240, -1800, -1398 } } :: any do
		local old = WORLD.WorldMarkers:FindFirstChild(name)
		if old then old:Destroy() end
		local v = main:Clone()
		v.Name = name
		v.Size, v.CFrame = V3(q[2] - q[1], 260, q[4] - q[3]), CF((q[1] + q[2]) / 2, 100, (q[3] + q[4]) / 2)
		v:SetAttribute("Extra", true)
		v.Parent = WORLD.WorldMarkers
	end
	-- лес на новом хребте, чтобы за забором не было голой глины
	local T = fresh(A, "RidgeTrees")
	local wood = Random.new(77)
	local GREEN = { C(66, 82, 56), C(76, 88, 58), C(58, 74, 54) }
	for _ = 1, 230 do
		local x, z = wood:NextNumber(-700, 300), wood:NextNumber(-1886, -1799)
		local _, _, up = ground(x, z)
		if up.Y > 0.55 and math.noise(x / 60, z / 60, 5) > -0.2 then
			local r = wood:NextNumber()
			plant(T, if r < 0.7 then "Pine" .. wood:NextInteger(1, 3) elseif r < 0.85 then "Birch" .. wood:NextInteger(1, 3) else "Bush" .. wood:NextInteger(1, 2), x, z, wood:NextNumber(0.75, 1.3), wood, GREEN[wood:NextInteger(1, 3)])
		end
	end
	-- порталы не должны стоять внутри стен
	local bad = {}
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { WORLD.WorldMarkers }
	for i, q in GATES do
		local p = H["Finale_Portal" .. i] :: BasePart
		for _, zone in { p.CFrame, p.CFrame * CF(0, 0, -6) } do
			for _, t in workspace:GetPartBoundsInBox(zone * CF(0, 0.7, 0), V3(7, 8, 4), op) do
				if t.CanCollide and t ~= workspace.Terrain then table.insert(bad, i .. ":" .. t:GetFullName():gsub(".*Architecture%.", "")) end
			end
		end
	end
	return ("крыши: укрытий %d, порталов %d, мешают: %s"):format(#placed, #GATES, table.concat(bad, "; "))
end
return "нужен _G.NppStage = 1, 2, 3 или 4"
