-- ART:pripyat_gate
-- Въезд в Припять: дорога на подъём, бетонный знак «Припять 1970» с оградой из цепей, пост со шлагбаумом, колючая проволока.
-- Модели: scripts/blender/town.py -- stele (знак сделан по фотографии настоящего).
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после pripyat.luau. Можно повторять: рельеф начинается со снимка GateBefore.
library(128720498201399, { "PripSign", "PripKpp" })
local T = workspace.Terrain
local TOWN = WORLD.Regions.ResidentialDistrict.Architecture.Town
local rng = Random.new(1970)

-- прежний знак и упавший столб на его месте уходят в хранилище
do
	local old = TOWN.Street:FindFirstChild("Stele")
	if old then
		old.Name = "PripyatSteleOld"
		old.Parent = ASSETS.Retired
	end
	for _, d in WORLD.Roadside.Details:GetChildren() do
		if d:IsA("Model") and d.Name == "UtilityPole" and (d:GetPivot().Position * V3(1, 0, 1) - V3(288.4, 0, -861.5)).Magnitude < 3 then d.Parent = ASSETS.Retired end
	end
end

-- ============================================================ 1. Рельеф: полотно дороги и ровная лужайка под знаком
local X0, X1, Z0, Z1 = 236, 364, -896, -784 -- кратно 4
do
	local corner = Vector3int16.new(X0 / 4, 0, Z0 / 4)
	local saved = ASSETS:FindFirstChild("GateBefore")
	if saved then
		T:PasteRegion(saved, corner, true)
		task.wait(3)
	else
		saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, 15, Z1 / 4 - 1)))
		saved.Name = "GateBefore"
		saved.Parent = ASSETS
	end
end
local ROAD = { V3(262, 14.4, -792), V3(278, 15, -804), V3(294, 15.6, -818), V3(309, 16.4, -834), V3(320, 17.6, -850), V3(327, 18.9, -866), V3(330, 20, -884) }
local function road(x: number, z: number): (number, number)
	local best, h = math.huge, 0
	for i = 1, #ROAD - 1 do
		local a, d = ROAD[i], ROAD[i + 1] - ROAD[i]
		local flat = V3(d.X, 0, d.Z)
		local t = math.clamp((V3(x, 0, z) - V3(a.X, 0, a.Z)):Dot(flat) / flat:Dot(flat), 0, 1)
		local dist = (V3(x, 0, z) - V3(a.X, 0, a.Z) - flat * t).Magnitude
		if dist < best then best, h = dist, a.Y + d.Y * t end
	end
	return best, h
end
local LAWN = 18.7
local sign = CF(285, LAWN, -867) * yaw(18)
local function lawn(x: number, z: number): number -- расстояние до прямоугольника лужайки
	local p = sign:PointToObjectSpace(V3(x, LAWN, z))
	return V3(math.max(math.abs(p.X) - 28, 0), 0, math.max(math.abs(p.Z) - 13, 0)).Magnitude
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
sculpt(X0 + 4, X1 - 4, Z0 + 4, Z1 - 4, function(x, z, was)
	local h, mat: Enum.Material? = was, nil
	local l = lawn(x, z)
	if l < 12 then
		h += (LAWN - h) * smooth((12 - l) / 10)
		if l < 1 then mat = if math.noise(x / 9, z / 9, 4) > 0.15 then M.LeafyGrass else M.Grass end
	end
	local d, rh = road(x, z)
	if d < 18 then h += (rh - 0.3 - h) * smooth((18 - d) / 9) end
	if d < 9.5 then mat = M.Ground end
	return h, mat
end, function(x, z) return lawn(x, z) > 2 and road(x, z) > 11 end)
T:ReplaceMaterial(Region3.new(V3(X0, 0, Z0), V3(X1, 60, -796)), 4, M.Asphalt, M.Ground) -- прежняя дорога была нарисована землёй-асфальтом шире и кривее
task.wait(1)

local G = fresh(TOWN, "Gate")

-- ============================================================ 2. Асфальт: плиты полотна вдоль дороги, разметка, заплаты, обочина
do
	local pts, len = {}, 0
	for i = 1, #ROAD - 1 do -- сглаженная осевая
		local p0, p1, p2, p3 = ROAD[math.max(i - 1, 1)], ROAD[i], ROAD[i + 1], ROAD[math.min(i + 2, #ROAD)]
		for s = 0, 7 do
			local t = s / 8
			table.insert(pts, 0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t * t * t))
		end
	end
	table.insert(pts, ROAD[#ROAD])
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local l = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b) * CF(0, -0.4 + i % 2 * 0.004, 0)
		part(G, cf, V3(14 + rng:NextNumber(-0.3, 0.3), 1, l + 0.5), M.Asphalt, C(70, 71, 68)).Name = "Road"
		len += l
		if i % 4 < 2 and rng:NextNumber() < 0.8 then part(G, cf * CF(0, 0.51, 0), V3(0.4, 0.02, l * 0.95), M.Asphalt, C(146, 144, 132), false).Name = "Line" end
		for _, s in { -1, 1 } do
			if rng:NextNumber() < 0.75 then part(G, cf * CF(s * (6.9 + rng:NextNumber(-0.4, 0.5)), 0.36, 0) * yaw(rng:NextNumber(-14, 14)), V3(rng:NextNumber(0.8, 2), 0.4, rng:NextNumber(2, 4)), M.Ground, C(98, 88, 68), false).CastShadow = false end
		end
		if rng:NextNumber() < 0.45 then
			local wet = rng:NextNumber() < 0.3
			part(G, cf * CF(rng:NextNumber(-5, 5), 0.505 + i * 0.0003, 0) * yaw(rng:NextNumber(0, 90)), V3(rng:NextNumber(1.6, 4.6), 0.03, rng:NextNumber(1, 3.4)), if wet then M.Mud else M.Asphalt, if wet then C(70, 62, 48) else C(54, 54, 53), false).Name = "Patch"
		end
	end
end

-- ============================================================ 3. Знак
place(G, "PripSign", sign, { far = true, see = true, tint = { Limestone = C(226, 220, 202), Plaster = C(150, 146, 134), Concrete = C(128, 126, 118), Plastic = C(122, 42, 34), CorrodedMetal = C(74, 60, 52), Metal = C(92, 94, 92), Slate = C(66, 62, 56), Fabric = C(62, 84, 52) } })

-- ============================================================ 4. Пост: будка, шлагбаум, блоки, проволока
local RED, WHITE = C(150, 46, 38), C(196, 192, 178)
local function low(x: number, z: number): number return (ground(x, z)) end
local kpp = CF(343.5, 19.5, -870) * yaw(-90)
place(G, "PripKpp", kpp, { far = true, see = true, tint = { Brick = C(150, 142, 126), Plaster = C(170, 164, 144), Concrete = C(124, 122, 114), Plastic = RED, CorrodedMetal = C(96, 74, 58), Metal = C(98, 110, 104), Wood = C(112, 98, 78), Glass = C(74, 88, 88) } })
part(G, kpp * CF(0, -1.3, 0), V3(13, 2, 11), M.Concrete, C(112, 110, 102)).Name = "Pad"
plate(G, "КПП «ПРИПЯТЬ»\nПРЕДЪЯВИ ПРОПУСК", kpp * CF(-2.6, 8.3, 4.72), 5, 1.15, C(66, 82, 70), C(214, 208, 184))
local bar = CF(336.4, 18.9, -876)
place(G, "PripBarrier", bar * yaw(180), { tint = { Plastic = RED, Plaster = WHITE, Concrete = C(118, 116, 108), CorrodedMetal = C(96, 74, 58) } })
for _, q in { { 319.6, -859, 14 }, { 322.4, -846.6, 30 }, { 318.5, -871, 84 }, { 337.5, -860.6, 62 } } do
	place(G, "PripBlock", CF(q[1], math.max(low(q[1], q[2]), select(2, road(q[1], q[2])) - 0.1), q[2]) * yaw(q[3]), { tint = { Plastic = RED, Plaster = WHITE, Concrete = C(130, 128, 120), CorrodedMetal = C(90, 70, 56) } })
end
local WIRE = { Concrete = C(138, 136, 126), CorrodedMetal = C(88, 72, 62) }
local function fence(x: number, z: number, deg: number, torn: boolean?)
	local cf = CF(x, 0, z) * yaw(deg)
	local mid = cf * CF(6, 0, 0)
	place(G, if torn then "PripFenceTorn" else "PripFence", CF(0, math.min(low(x, z), low(mid.X, mid.Z)), 0) * cf, { tint = WIRE })
end
for i = 0, 3 do fence(350.5 + i * 12, -874 - i * 1.4, 6, i == 2) end -- на восток от поста
fence(317.6, -877, 104) -- поворот за знак
for i = 0, 4 do fence(302.6 - i * 12, -889 - i * 0.6, -3, i == 1 or i == 4) end
for _, q in { { 306.6, -847, 26 }, { 344, -857, -20 }, { 300, -885.6, 10 }, { 372, -873.4, 0 } } do
	place(G, "PripRad", CF(q[1], low(q[1], q[2]), q[2]) * yaw(q[3]), { tint = { Plastic = C(206, 170, 44), Slate = C(24, 22, 20), CorrodedMetal = C(90, 72, 60) } })
end
plate(G, "СТОЙ!\nЗАПРЕТНАЯ ЗОНА", CF(357, low(357, -874) + 4.6, -874.2) * yaw(6), 4.4, 2.2, C(188, 172, 92), C(90, 30, 26))

-- внутри будки и вокруг
local function ki(x: number, y: number, z: number): CFrame return kpp * CF(x, 0.4 + y, z) end
furn(G, "Radio", ki(3.4, 3, -2.7) * yaw(10), { solid = false }); furn(G, "Papers", ki(0.6, 3, -2.5) * yaw(-14), { solid = false }); furn(G, "Locker", ki(-4.3, 0, -3) * yaw(90)); furn(G, "Can", ki(1.9, 3, -2.3), { solid = false })
cage(G, 337.9, 28.4, -871, -90, C(255, 196, 124), 0.9, 22)
furn(G, "Sandbags", CF(337.6, low(337.6, -881) + 0.05, -881) * yaw(80)); furn(G, "Sandbags", CF(349, low(349, -861.4), -861.4) * yaw(-8)); furn(G, "Pallets", CF(353, low(353, -867), -867) * yaw(12))
prop(G, "Barrel", CF(351.6, low(351.6, -871), -871), C(86, 96, 84)); prop(G, "WoodCrate", CF(354, low(354, -870.4), -870.4) * yaw(18)); prop(G, "ArmyCrate", CF(349.6, low(349.6, -864.4), -864.4) * yaw(-5), C(92, 98, 76))
prop(G, "Truck", CF(352, low(352, -849) - 0.1, -849) * yaw(24), C(92, 100, 78))
prop(G, "Car", CF(303.6, low(303.6, -839.4), -839.4) * yaw(152), C(120, 104, 84))
for _, q in { { 318.4, -882, 90 }, { 342.6, -884.4, -90 }, { 324.6, -838, -140 }, { 290, -829, 40 } } do place(G, "Lamp", CF(q[1], low(q[1], q[2]) - 0.3, q[2]) * yaw(q[3])) end

-- ============================================================ 5. Зелень: берёзы за знаком, тополя вдоль дороги, сухая трава
do
	local GOLD = { C(150, 116, 48), C(136, 112, 52), C(120, 112, 58) }
	for _, q in { { -27, -18, "Birch1", 0.85 }, { -16, -21, "Birch3", 0.95 }, { 6, -20, "Birch2", 0.9 }, { 17, -17, "Birch1", 0.8 }, { -33, -6, "Birch2", 0.75 }, { 31, -14, "Pine2", 0.8 } } do
		local p = (sign * CF(q[1] :: number, 0, q[2] :: number)).Position
		if free(p.X, low(p.X, p.Z), p.Z, 2) then plant(G, q[3] :: string, p.X, p.Z, q[4] :: number, rng, if (q[3] :: string):find("Birch") then GOLD[rng:NextInteger(1, 3)] else nil) end
	end
	for _, q in { { 341, -838 }, { 334, -826 }, { 322, -812 }, { 306, -800 } } do
		if free(q[1], low(q[1], q[2]), q[2], 2.4) then plant(G, "Poplar2", q[1], q[2], rng:NextNumber(0.7, 0.9), rng) end
	end
	for i = 1, 420 do
		local x, z = rng:NextNumber(X0 + 10, X1 - 8), rng:NextNumber(Z0 + 8, Z1 - 8)
		local d, l, y = road(x, z), lawn(x, z), low(x, z)
		if d < 7.4 or not free(x, y + 0.6, z, 0.7) then continue end
		local r = rng:NextNumber()
		if l > 3 and r < 0.1 and d > 10 and free(x, y, z, 2) then
			plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1), rng, GOLD[rng:NextInteger(1, 3)])
		elseif r < 0.55 or l < 1 then
			plant(G, (if r < 0.3 then "Weed" else "Tuft") .. rng:NextInteger(1, 2), x, z, if l < 1 then rng:NextNumber(0.4, 0.75) else rng:NextNumber(0.6, 1.1), rng, C(132, 120, 66))
		end
		if i % 60 == 0 then task.wait() end
	end
end
return "въезд в Припять: деталей " .. #G:GetDescendants()
