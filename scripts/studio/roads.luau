-- ART:roads
-- Главные дороги: Станция -> НИИ, Станция -> Перекрёсток, развилки Перекрёсток -> Завод / Припять и Завод -> Тёмная долина / Припять.
-- Ровное полотно (асфальт 13, обочина до 18), столбики по краям, указатели на развилках, чистая от деревьев и столбов полоса.
-- Запуск: Edit, world_kit.luau впереди, ПОСЛЕ crossroads, plant, military_base и roadside (они возвращают рельеф к своим снимкам). Можно повторять.
local rng = Random.new(77)
local store = game.ServerStorage.ZoneWorldAssets
local R = fresh(WORLD.RoadsAndSignage, "Highways")
local HALF = 6.5 -- половина полотна

local LINES: { { any } } = { -- имя, точки оси
	{ "institute", { { 2, -394 }, { -30, -397 }, { -80, -399 }, { -140, -398 }, { -200, -391 }, { -250, -373 }, { -290, -355 }, { -330, -340 }, { -372, -333 } } },
	{ "hub", { { 2, -394 }, { 30, -409 }, { 56, -431 }, { 80, -455 }, { 104, -474 }, { 124, -487 }, { 140, -494 } } },
	{ "hub_gate", { { 140, -494 }, { 138, -516 }, { 134, -541 }, { 131, -564 } } },
	{ "plant_south", { { 140, -494 }, { 164, -503 }, { 186, -517 }, { 218, -539 }, { 252, -552 }, { 296, -552 }, { 336, -540 }, { 370, -530 }, { 402, -528 } } },
	{ "plant_gate", { { 401, -496 }, { 402, -528 }, { 402, -562 } } },
	{ "hub_north", { { 151, -716 }, { 158, -738 }, { 176, -748 }, { 204, -745 }, { 236, -736 } } },
	{ "hub_plant", { { 236, -736 }, { 262, -727 }, { 296, -713 }, { 326, -699 }, { 352, -691 } } },
	{ "hub_pripyat", { { 236, -736 }, { 244, -756 }, { 253, -778 }, { 263, -793 } } },
	{ "plant_pripyat", { { 340, -694 }, { 338, -722 }, { 332, -756 }, { 318, -790 }, { 297, -816 } } },
	{ "valley", { { 532, -640 }, { 556, -640 }, { 576, -639 }, { 598, -634 } } },
}
-- следы прежних дорог, которые вели мимо новых ворот
for _, q in { { 224, 392, -576, -512 }, { 226, 348, -784, -690 } } do
	workspace.Terrain:ReplaceMaterial(Region3.new(V3(q[1], -4, q[3]), V3(q[2], 60, q[4])):ExpandToGrid(4), 4, M.Asphalt, M.Grass)
end
-- сглаженная ось: точка через 4 studs, высота усреднена вдоль дороги, концы держатся своей земли
type Dot = { x: number, z: number, y: number }
local axes: { [string]: { Dot } } = {}
for _, line in LINES do
	local name: string, pts: { { number } } = line[1], line[2]
	local flat: { Vector3 } = {}
	for i = 1, #pts - 1 do
		local p = function(j: number): Vector3 local q = pts[math.clamp(j, 1, #pts)] return V3(q[1], 0, q[2]) end
		local a, b, c, d = p(i - 1), p(i), p(i + 1), p(i + 2)
		local n = math.ceil((c - b).Magnitude / 4)
		for k = 0, n - 1 do
			local t = k / n
			table.insert(flat, ((b * 2) + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t ^ 2 + (b * 3 - a - c * 3 + d) * t ^ 3) / 2)
		end
	end
	local last = pts[#pts]
	table.insert(flat, V3(last[1], 0, last[2]))
	local raw: { number } = {}
	for i, q in flat do raw[i] = ground(q.X, q.Z) end
	local axis: { Dot } = {}
	for i, q in flat do
		local w = math.min(7, i - 1, #flat - i)
		local sum = 0
		for j = i - w, i + w do sum += raw[j] end
		axis[i] = { x = q.X, z = q.Z, y = sum / (w * 2 + 1) }
	end
	axes[name] = axis
end
local function near(x: number, z: number): (number, number) -- расстояние до оси и высота полотна
	local best, h = math.huge, 0
	for _, axis in axes do
		for i = 1, #axis - 1 do
			local a, b = axis[i], axis[i + 1]
			if math.abs(a.x - x) < 40 and math.abs(a.z - z) < 40 then
				local dx, dz = b.x - a.x, b.z - a.z
				local t = math.clamp(((x - a.x) * dx + (z - a.z) * dz) / (dx * dx + dz * dz), 0, 1)
				local d = math.sqrt((x - a.x - dx * t) ^ 2 + (z - a.z - dz * t) ^ 2)
				if d < best then best, h = d, a.y + (b.y - a.y) * t end
			end
		end
	end
	return best, h
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function yard(x: number, z: number): boolean
	return (x > 58 and x < 224 and z > -720 and z < -560) or (x > 348 and x < 536 and z > -726 and z < -558) or x < -364
end

-- 1. Что мешает: столбы, камни и машины обочин, метки аномалий
local gone, hit = 0, {}
for _, d in WORLD.Roadside.Details:GetChildren() do
	if d:IsA("PVInstance") then
		local p = if d:IsA("Model") then (d:GetBoundingBox()).Position else (d :: BasePart).Position
		local dist = near(p.X, p.Z)
		if d.Name == "Car" and dist < 11 then
			local c = d:GetPivot()
			d:PivotTo(CF(p.X + 9, ground(p.X + 9, p.Z - 9), p.Z - 9) * c.Rotation)
		elseif (d.Name == "UtilityPole" or (d.Name == "Part" and (d.Material == M.Wood or d.Material == M.WoodPlanks)) or d.Name == "Boulder" or d.Name == "Log" or d.Name == "RoadSign" or d.Name == "Wire") and dist < (if d.Name == "Wire" then 5 elseif d.Name == "Boulder" then 13 else 9.5) then
			d.Parent = store.Retired
			gone += 1
		end
	end
end
do -- прежние указатели на тех же развилках
	for _, d in WORLD.Roadside.Details:GetChildren() do
		if d.Name == "RoadSign" then
			local p = d:GetPivot().Position
			for _, q in { { 10, -398 }, { 206, -550 }, { -206, -402 } } do
				if (V3(p.X, 0, p.Z) - V3(q[1], 0, q[2])).Magnitude < 8 then d.Parent = store.Retired end
			end
		end
	end
	local H = WORLD.Regions.RailwayStation.GameplayHooks
	for _, n in { "Anomaly_rail_electro_01", "ArtifactSpawn_rail_electro_01" } do -- трещала прямо над дорогой к НИИ
		local h = H:FindFirstChild(n)
		if h then
			local p = h:GetPivot().Position
			if p.Z < -380 then h:PivotTo(h:GetPivot() + V3(0, 0, 12)) end
		end
	end
end

do -- трава и кусты лучами не ищутся: убираем с полотна по именам
	local n = 0
	for _, d in WORLD:GetDescendants() do
		n += 1
		if n % 20000 == 0 then task.wait() end
		if d:IsA("Model") and store.Vegetation:FindFirstChild(d.Name) then
			local p = d:GetPivot().Position
			local small = d.Name:find("^Tuft") or d.Name:find("^Bush") or d.Name:find("^Weed")
			if near(p.X, p.Z) < (if small then 8.8 else 11) then d:Destroy() end
		end
	end
	local bus = WORLD.Roadside.Details:FindFirstChild("DeadBus") -- стоял углом на развилке
	if bus then bus:PivotTo(CF(164, ground(164, -474), -474) * bus:GetPivot().Rotation) end
	local kolhoz = WORLD.Regions.DarkValley.Architecture:FindFirstChild("KolhozSign")
	if kolhoz then kolhoz:PivotTo(CF(556, ground(556, -626), -626) * kolhoz:GetPivot().Rotation) end
end

-- 2. Полотно: лепим кусками вдоль каждой оси
for _, axis in axes do
	for i = 1, #axis, 16 do
		local lo, hi = V3(1e4, 0, 1e4), V3(-1e4, 0, -1e4)
		for j = i, math.min(i + 16, #axis) do
			local p = V3(axis[j].x, 0, axis[j].z)
			lo, hi = lo:Min(p), hi:Max(p)
		end
		sculpt(math.floor((lo.X - 18) / 4) * 4, math.ceil((hi.X + 18) / 4) * 4, math.floor((lo.Z - 18) / 4) * 4, math.ceil((hi.Z + 18) / 4) * 4, function(x, z, was)
			local d, h = near(x, z)
			if d > 18 then return was, nil end
			local paved = select(2, ground(x, z)) == M.Asphalt
			local mat: Enum.Material? = if yard(x, z) and paved then nil elseif d < 9 + math.noise(x / 8, z / 8, 4) * 1.6 then M.Ground elseif paved then M.Grass else nil
			return was + (h - was) * smooth((17 - d) / 8), mat
		end, function(x, z) return near(x, z) > 11 end)
		task.wait()
	end
end
task.wait(2)

-- 3. Асфальт: плиты вдоль оси, прерывистая разметка, заплаты, осыпавшаяся обочина
for n, line in LINES do
	local axis = axes[line[1]]
	local G = fresh(R, line[1])
	for i = 1, #axis - 1 do
		local a, b = V3(axis[i].x, axis[i].y, axis[i].z), V3(axis[i + 1].x, axis[i + 1].y, axis[i + 1].z)
		local l = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b) * CF(0, -0.22 + i % 2 * 0.004 + n * 0.011, 0) -- верх на 0.3 над землёй; у каждой дороги своя высота, чтобы на развилках не рябило
		part(G, cf, V3(HALF * 2 + rng:NextNumber(-0.3, 0.3), 1, l + 1), M.Asphalt, C(70, 71, 68)).Name = "Road"
		local fork = false
		for _, other in LINES do
			local e = axes[other[1]]
			for _, q in { e[1], e[#e] } do
				if other ~= line and math.abs(q.x - a.X) + math.abs(q.z - a.Z) < 12 then fork = true end
			end
		end
		if i % 4 < 2 and not fork and rng:NextNumber() < 0.85 then part(G, cf * CF(0, 0.51, 0), V3(0.4, 0.02, l * 0.95), M.Asphalt, C(150, 148, 136), false).Name = "Line" end
		if not fork then
			for _, side in { -1, 1 } do
				if rng:NextNumber() < 0.6 then part(G, cf * CF(side * (HALF + rng:NextNumber(-0.4, 0.4)), 0.24, 0) * yaw(rng:NextNumber(-14, 14)), V3(rng:NextNumber(0.8, 1.8), 0.4, rng:NextNumber(2, 4)), M.Ground, C(98, 88, 68), false).CastShadow = false end
			end
		end
		if rng:NextNumber() < 0.4 then
			local wet = rng:NextNumber() < 0.3
			part(G, cf * CF(rng:NextNumber(-4.4, 4.4), 0.505 + i * 0.0002, 0) * yaw(rng:NextNumber(0, 90)), V3(rng:NextNumber(1.6, 4.4), 0.03, rng:NextNumber(1, 3.2)), if wet then M.Mud else M.Asphalt, if wet then C(70, 62, 48) else C(54, 54, 53), false).Name = "Patch"
		end
	end
end

for _, q in { { 2, -394 }, { 140, -494 }, { 402, -528 }, { 236, -736 }, { 340, -694 }, { 297, -816 } } do -- круг закрывает стык на развилке
	part(R, CF(q[1], ground(q[1], q[2]) - 0.13, q[2]) * CFrame.Angles(0, 0, math.pi / 2), V3(1, HALF * 2 + 1, HALF * 2 + 1), M.Asphalt, C(70, 71, 68)).Shape = Enum.PartType.Cylinder
end

-- 4. Столбики: белые с чёрной полосой, через 24 studs, чаще у развилок; на улицах и в воротах их нет
local posts = 0
for _, axis in axes do
	for i = 3, #axis - 2, 6 do
		local a, b = axis[i - 1], axis[i + 1]
		local dir = V3(b.x - a.x, 0, b.z - a.z).Unit
		for _, s in { -1, 1 } do
			local x, z = axis[i].x - dir.Z * s * 8.3, axis[i].z + dir.X * s * 8.3
			if not yard(x, z) and near(x, z) > 7.6 and rng:NextNumber() > 0.12 and free(x, ground(x, z), z, 1) then
				local base = CF(x, ground(x, z), z) * CFrame.lookAlong(Vector3.zero, dir) * CFrame.Angles(rng:NextNumber(-0.07, 0.07), 0, rng:NextNumber(-0.07, 0.07))
				local m = Instance.new("Model")
				m.Name = "RoadPost"
				part(m, base * CF(0, 1.2, 0), V3(0.55, 3.8, 0.4), M.Concrete, C(186, 184, 172), false)
				part(m, base * CF(0, 2.35, 0), V3(0.58, 0.55, 0.43), M.Concrete, C(40, 40, 38), false)
				m.Parent = R
				posts += 1
			end
		end
	end
end

-- 5. Указатели. Щит смотрит на того, кто идёт из from к развилке fork; стрелка считается сама по направлению от развилки к цели
local ARROWS = { "↑", "↗", "→", "↘", "↓", "↙", "←", "↖" }
local function sign(x: number, z: number, from: { number }, fork: { number }, lines: { { any } })
	local y = ground(x, z)
	local base = CFrame.lookAt(V3(x, y, z), V3(from[1], y, from[2])) * yaw(180) -- лицо щита в +Z
	local look = V3(fork[1] - from[1], 0, fork[2] - from[2]).Unit
	local m = Instance.new("Model")
	m.Name = "RoadPointer"
	local top = 5 + #lines * 1.9
	for _, s in { -1, 1 } do part(m, base * CF(s * 4.4, top / 2 - 0.6, 0), V3(0.4, top + 1.2, 0.4), M.CorrodedMetal, C(112, 88, 70)) end
	for i, l in lines do
		local to = V3(l[2] - fork[1], 0, l[3] - fork[2]).Unit
		local ang = math.deg(math.atan2(look.X * to.Z - look.Z * to.X, look:Dot(to))) -- вправо положительный
		local arrow = ARROWS[math.floor((ang % 360) / 45 + 0.5) % 8 + 1]
		local left = arrow == "←" or arrow == "↖" or arrow == "↙"
		local at = base * CF(0, top - i * 1.9 + 0.6, 0.32)
		part(m, at, V3(11, 1.7, 0.14), M.Metal, C(196, 194, 184), false)
		local b = part(m, at * CF(0, 0, 0.05), V3(10.7, 1.42, 0.14), M.Metal, C(38, 66, 98), false)
		b.Name = "SignBoard" .. i
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 0.9
		local t = Instance.new("TextLabel")
		t.Size, t.Position, t.BackgroundTransparency = UDim2.fromScale(0.94, 0.84), UDim2.fromScale(0.03, 0.08), 1
		t.Font, t.TextScaled, t.TextColor3 = Enum.Font.Oswald, true, C(232, 230, 218)
		t.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
		t.Text = if left then arrow .. "  " .. l[1] else l[1] .. "  " .. arrow
		t.Parent = g
		g.Parent = b
	end
	m.Parent = R
	local text = {}
	for _, b in m:GetChildren() do
		if b.Name:find("SignBoard") then table.insert(text, (b :: any).SurfaceGui.TextLabel.Text) end
	end
	table.insert(hit, ("%d,%d (до дороги %.1f) %s"):format(x, z, near(x, z), table.concat(text, " | ")))
end
-- Станция
sign(2, -411, { 2, -372 }, { 2, -394 }, { { "ПЕРЕКРЁСТОК • ЗАВОД", 30, -409 }, { "НИИ «КОЛОС»", -30, -397 }, { "ВОЕННАЯ БАЗА • ЧАЭС", -60, -425 } })
sign(-206, -404, { -160, -398 }, { -200, -391 }, { { "НИИ «КОЛОС»", -250, -373 } })
sign(-342, -350, { -385, -335 }, { -350, -336 }, { { "СТАНЦИЯ • ПЕРЕКРЁСТОК", -290, -355 } })
sign(26, -422, { 52, -427 }, { 2, -394 }, { { "СТАНЦИЯ", 2, -360 }, { "НИИ «КОЛОС»", -30, -397 } })
-- перед «Перекрёстком»
sign(152, -510, { 118, -484 }, { 140, -494 }, { { "ПЕРЕКРЁСТОК • ПРИПЯТЬ", 138, -516 }, { "ЗАВОД", 164, -503 } })
sign(136, -480, { 135, -535 }, { 140, -494 }, { { "СТАНЦИЯ • НИИ", 104, -474 }, { "ЗАВОД", 164, -503 } })
-- за северными воротами «Перекрёстка»
sign(166, -727, { 151, -700 }, { 158, -738 }, { { "ЗАВОД • ПРИПЯТЬ", 204, -745 } })
sign(254, -745, { 204, -745 }, { 236, -736 }, { { "ЗАВОД • ТЁМНАЯ ДОЛИНА", 262, -727 }, { "ПРИПЯТЬ", 244, -756 } })
-- западные ворота завода
sign(327, -714, { 375, -691 }, { 344, -693 }, { { "ПЕРЕКРЁСТОК", 326, -699 }, { "ПРИПЯТЬ", 338, -722 } })
sign(340, -681, { 312, -706 }, { 340, -694 }, { { "ЗАВОД • ТЁМНАЯ ДОЛИНА", 380, -691 }, { "ПРИПЯТЬ", 338, -722 } })
sign(324, -731, { 331, -764 }, { 340, -694 }, { { "ЗАВОД • ТЁМНАЯ ДОЛИНА", 380, -691 }, { "ПЕРЕКРЁСТОК", 326, -699 } })
-- южные ворота, двор, восточные ворота
sign(414, -537, { 370, -530 }, { 402, -528 }, { { "ЗАВОД • ТЁМНАЯ ДОЛИНА", 402, -562 } })
sign(414, -518, { 402, -556 }, { 402, -528 }, { { "ПЕРЕКРЁСТОК • СТАНЦИЯ", 370, -530 }, { "СВАЛКА", 401, -496 } })
sign(403, -620.6, { 402, -580 }, { 402, -612 }, { { "ТЁМНАЯ ДОЛИНА", 480, -612 }, { "ПРИПЯТЬ • ПЕРЕКРЁСТОК", 385, -640 } })
sign(512, -651, { 496, -605 }, { 496, -640 }, { { "ТЁМНАЯ ДОЛИНА", 542, -640 } })
sign(582, -651, { 598, -633 }, { 576, -639 }, { { "ЗАВОД • ПРИПЯТЬ", 540, -640 } })
-- у въезда в Припять
sign(296, -797, { 309, -834 }, { 294, -818 }, { { "ПЕРЕКРЁСТОК • СТАНЦИЯ", 270, -798 }, { "ЗАВОД • ТЁМНАЯ ДОЛИНА", 318, -790 } })

-- улицы завода, «Перекрёстка» и НИИ подходят к плитам вплотную
paint({ V3(352, 0, -691), V3(362, 0, -691) }, 12, M.Asphalt)
paint({ V3(402, 0, -562), V3(402, 0, -572) }, 14, M.Asphalt)
paint({ V3(528, 0, -640), V3(536, 0, -640) }, 13, M.Asphalt)
paint({ V3(131, 0, -564), V3(131, 0, -574) }, 14, M.Asphalt)
paint({ V3(151, 0, -704), V3(151, 0, -716) }, 12, M.Asphalt)
paint({ V3(-384, 0, -334), V3(-370, 0, -334) }, 11, M.Asphalt)

-- 6. Что осталось на полотне: список для проверки глазами
local seen: { [Instance]: boolean } = {}
for name, axis in axes do
	for i = 1, #axis, 2 do
		local q = axis[i]
		for _, p in workspace:GetPartBoundsInBox(CF(q.x, ground(q.x, q.z) + 4.2, q.z), V3(9, 6, 9)) do
			if p.CanCollide and p ~= workspace.Terrain and p.Name ~= "Road" then
				local m = p:FindFirstAncestorOfClass("Model") or p
				if not seen[m] then
					seen[m] = true
					if m:IsDescendantOf(WORLD.Roadside.Details) and (m.Name:find("^Boulder") or m.Name:find("^Log") or m.Name == "UtilityPole") then
						m.Parent = store.Retired
						continue
					end
					table.insert(hit, ("НА ДОРОГЕ %s: %s %.0f,%.0f"):format(name, m:GetFullName():sub(20), q.x, q.z))
				end
			end
		end
	end
end
return ("убрано %d, столбиков %d\n"):format(gone, posts) .. table.concat(hit, "\n")
