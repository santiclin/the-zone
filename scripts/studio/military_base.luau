-- ART:military_base
-- Военная база: забор с колючкой и трое ворот, КПП, штаб, казармы, гаражи с лозунгом, автодвор под сетью, вертолётная площадка,
-- выгоревшая столовая, вышки, железнодорожный тупик с платформой и заваленным тоннелем под холмом.
-- Модели: scripts/blender/town.py -- base. Запуск: Edit, world_kit.luau и lab_kit.luau впереди. Можно повторять.
-- Рельеф начинается со снимка (ZoneWorldAssets.BaseBefore), прежние постройки лежат в ZoneWorldAssets.Retired.
library(125679261815027, {})
local ID = "military_base"
local T = workspace.Terrain
local BASE = WORLD.Regions.MilitaryBase
local store = game.ServerStorage.ZoneWorldAssets
local rng = Random.new(1967)
local H = BASE.GameplayHooks
for _, n in { "MilitaryCompoundWalls", "MilitaryBarracksHQ", "MilitaryRadarTower" } do
	local old = BASE.Architecture:FindFirstChild(n)
	if old then old.Parent = store.Retired end
end
local A = fresh(BASE.Architecture, "Base")
local PAD = 24
local FX0, FX1, FZ0, FZ1 = -564, -372, -668, -488 -- забор
local X0, X1, Y0, Y1, Z0, Z1 = -612, -324, -8, 72, -752, -440 -- кратно 4

-- ============================================================ 1. Рельеф: ровная площадка, скаты наружу, холм над тоннелем
local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
local saved = store:FindFirstChild("BaseBefore")
if saved then
	T:PasteRegion(saved, corner, true)
	task.wait(3)
else
	saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
	saved.Name = "BaseBefore"
	saved.Parent = store
end
-- столбы, провода и камни у дороги, попавшие внутрь забора
for _, d in WORLD.Roadside.Details:GetChildren() do
	local p = d:GetPivot().Position
	if p.X > FX0 - 6 and p.X < FX1 + 6 and p.Z > FZ0 - 6 and p.Z < FZ1 + 6 then d.Parent = store.Retired end
end
local STREETS = { -- x0, x1, z0, z1
	{ -526, -366, -556, -540 }, -- от ворот на запад
	{ -475, -461, -604, -548 }, -- к штабу
	{ -536, -426, -611, -599 }, -- перед штабом
	{ -536, -526, -611, -518 }, -- вдоль казарм
	{ -437, -426, -656, -599 }, -- к северным воротам
	{ -516, -420, -541, -524 }, -- перед гаражами
}
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function inside(x: number, z: number, grow: number): boolean
	for _, s in STREETS do
		if x > s[1] - grow and x < s[2] + grow and z > s[3] - grow and z < s[4] + grow then return true end
	end
	return false
end
local function beyond(x: number, z: number): number return math.max(FX0 - 6 - x, x - FX1 - 6, FZ0 - 6 - z, z - FZ1 - 6, 0) end
local TX, TZ = -399, -664 -- портал
sculpt(X0 + 8, X1 - 8, Z0 + 8, Z1 - 8, function(x, z, was)
	local h, mat: Enum.Material? = was, nil
	local out = beyond(x, z)
	if out <= 0 then
		h = PAD
		mat = if inside(x, z, 1.5) then M.Asphalt elseif math.noise(x / 12, z / 12, 9) > 0.18 then M.Ground elseif math.noise(x / 9, z / 9, 5) > 0.05 then M.LeafyGrass else M.Grass
	elseif out < 28 then
		h = PAD + (was - PAD) * smooth(out / 28)
	end
	local dx, back = math.abs(x - TX), TZ - 3 - z
	if back > 0 then
		local rise = smooth(1 - (dx - 25) / 24) * smooth(1 - (back - 34) / 40) * (if dx < 24 then 1 else smooth(back / 22))
		local top = PAD + 23 + 2 + math.noise(x / 14, z / 14, 7) * 2
		if top > h then h += (top - h) * rise end
	end
	return h, mat
end, function(x, z) return beyond(x, z) > 0 and not (math.abs(x - TX) < 27 and z < TZ and z > TZ - 34) and not (x > -462 and x < -444 and z > -700 and z < -660) end)
task.wait()
T:FillBlock(CF(TX, PAD + 10, TZ - 17), V3(32, 20, 34), M.Air) -- полость тоннеля шире его стен
T:FillBlock(CF(TX, PAD - 3, TZ - 16), V3(34, 6, 36), M.Ground)
paint({ V3(-368, 0, -548), V3(-352, 0, -537), V3(-336, 0, -524), V3(-316, 0, -516) }, 12, M.Asphalt)
paint({ V3(-432, 0, -652), V3(-441, 0, -660), V3(-450, 0, -670), V3(-453, 0, -690), V3(-454, 0, -706) }, 11, M.Asphalt)
task.wait(2)

-- ============================================================ 2. Забор, ворота, бордюры
local LIME = { Plaster = C(172, 174, 170), Concrete = C(126, 126, 120), CorrodedMetal = C(98, 74, 58) }
local W = fresh(A, "Fence")
local function run(x: number, z: number, deg: number, n: number, skip: { [number]: string })
	for i = 0, n - 1 do
		if skip[i] ~= "gate" then
			local cf = CF(x, 0, z) * yaw(deg) * CF(i * 12, 0, 0)
			local mid = cf * CF(6, 0, 0)
			local y = math.min(ground(cf.X, cf.Z), ground(mid.X, mid.Z), PAD)
			place(W, if skip[i] == "torn" then "BaseFenceTorn" else "BaseFence", cf + V3(0, y - 0.1, 0), { tint = LIME })
		end
	end
end
run(FX0, FZ1, 0, 16, { [3] = "torn" })
run(FX1, FZ1, 90, 15, { [4] = "gate", [5] = "gate" })
run(-420, FZ0, 180, 12, { [2] = "gate" })
run(FX0, FZ0, -90, 15, { [6] = "torn" })
for _, q in { { FX1, -536 }, { FX1, -560 }, { -444, FZ0 }, { -456, FZ0 }, { FX0, FZ1 } } do place(W, "BasePost", CF(q[1], PAD - 0.4, q[2]), { tint = LIME }) end
place(W, "BaseStop", CF(FX1 + 0.4, PAD + 5.4, -553.6) * yaw(90), { tint = { Fabric = C(150, 38, 34), Plaster = C(206, 204, 196), CorrodedMetal = C(98, 74, 58) } })
do -- поднятый шлагбаум и мешки у ворот
	local c = CF(-376.5, PAD, -537.6)
	part(W, c * CF(0, 1.9, 0), V3(1.6, 4.2, 1.6), M.Metal, C(120, 118, 108))
	local boom = c * CF(0, 3.4, 0) * CFrame.Angles(math.rad(62), 0, 0)
	for i = 0, 7 do part(W, boom * CF(0, 0, -1.6 - i * 2), V3(0.42, 0.42, 2), M.Metal, if i % 2 == 0 then C(166, 48, 40) else C(204, 202, 192), false) end
	part(W, boom * CF(0, 0, 1.4), V3(1.1, 1.3, 1.5), M.Concrete, C(120, 118, 110), false)
	for _, q in { { -379, -559.4, 0 }, { -386, -559.4, 0 }, { -391.5, -557, 60 }, { -396, -536, 0 }, { -462, -611.5, 0 }, { -478, -611.5, 0 } } do furn(W, "Sandbags", CF(q[1], PAD, q[2]) * yaw(q[3])) end
end
do -- бордюры
	local G = fresh(A, "Curbs")
	local function edge(ax: number, az: number, bx: number, bz: number, nx: number, nz: number)
		local len, s = math.abs(bx - ax) + math.abs(bz - az), 0
		while s < len - 0.5 do
			local step = math.min(rng:NextNumber(5, 6), len - s)
			local x, z = ax + math.sign(bx - ax) * (s + step / 2), az + math.sign(bz - az) * (s + step / 2)
			if not inside(x + nx * 1.6, z + nz * 1.6, 0) and x < FX1 - 2 and rng:NextNumber() > 0.08 then
				part(G, CF(x, PAD + 0.1 + rng:NextNumber(-0.06, 0.06), z) * CFrame.Angles(rng:NextNumber(-0.02, 0.02), rng:NextNumber(-0.02, 0.02), rng:NextNumber(-0.02, 0.02)), if nx ~= 0 then V3(0.55, 0.9, step - 0.06) else V3(step - 0.06, 0.9, 0.55), M.Concrete, C(132, 130, 122), false)
			end
			s += step
		end
	end
	for i, s in STREETS do
		if i > 5 then break end
		edge(s[1], s[3], s[1], s[4], -1, 0)
		edge(s[2], s[3], s[2], s[4], 1, 0)
		edge(s[1], s[3], s[2], s[3], 0, -1)
		edge(s[1], s[4], s[2], s[4], 0, 1)
	end
end

-- ============================================================ 3. Постройки
local GREEN = C(58, 120, 74)
local WALLS = { Plaster = C(170, 170, 162), Plastic = GREEN, Concrete = C(128, 126, 118), Brick = C(140, 112, 98), Metal = C(136, 138, 134), Wood = C(112, 104, 88), WoodPlanks = C(108, 92, 72), CorrodedMetal = C(104, 74, 56), Limestone = C(122, 116, 106), Slate = C(40, 40, 38) }
local big = { see = true, far = true, tint = WALLS }
local hq = CF(-470, PAD, -634)
local HQ = place(A, "BaseHQ", hq, big)
local guard = CF(-384, PAD, -524) * yaw(180)
place(A, "BaseGuard", guard, big)
place(A, "BaseBarrack", CF(-548, PAD, -612) * yaw(90), big)
place(A, "BaseBarrack", CF(-548, PAD, -545) * yaw(90), big)
place(A, "BaseGarage", CF(-468, PAD, -504) * yaw(180), { see = true, far = true, tint = { Fabric = C(150, 42, 36), Metal = C(118, 128, 134), Plaster = C(164, 162, 152), Concrete = C(134, 132, 124), Brick = C(140, 112, 98), CorrodedMetal = C(104, 74, 56), Slate = C(34, 34, 32) } })
place(A, "BaseRuin", CF(-502, PAD, -573), { see = true, far = true, tint = { Brick = C(150, 142, 132), Concrete = C(118, 112, 102), Metal = C(128, 122, 116), CorrodedMetal = C(92, 64, 50), Wood = C(62, 54, 46), Plastic = C(86, 122, 88) } })
local STEEL = { Metal = C(112, 114, 108), CorrodedMetal = C(100, 78, 62), WoodPlanks = C(110, 96, 76), DiamondPlate = C(108, 108, 102), Concrete = C(128, 126, 118) }
for i, q in { { -386, -572, 90 }, { -552, -500, -90 }, { -553, -656, -90 } } do
	local cf = CF(q[1], PAD, q[2]) * yaw(q[3])
	place(A, "BaseTower", cf, { far = true, tint = STEEL })
	if i == 1 then place(A, "BaseMast", cf * CF(0, 45.6, 0), { far = true, tint = STEEL }) end
end
for _, q in { { -404, -536.6, 0 }, { -478, -558.6, 0 }, { -421, -613, 90 }, { -537.6, -578.5, 90 } } do place(A, "BaseLamp", CF(q[1], PAD, q[2]) * yaw(q[3]), { far = true, tint = { Metal = C(120, 122, 116), CorrodedMetal = C(110, 80, 60), Concrete = C(150, 146, 136) } }) end

-- ============================================================ 4. Железная дорога
local R = fresh(A, "Rail")
local BED = { Ground = C(112, 100, 86), WoodPlanks = C(78, 66, 54), CorrodedMetal = C(96, 66, 50), Metal = C(150, 146, 138) }
for _, x in { TX - 5.5, TX + 5.5 } do
	for i = 0, 3 do place(R, "BaseTrack", CF(x, PAD - 0.1, -590 - i * 24), { tint = BED }) end
	place(R, "BaseBuffer", CF(x, PAD, -578), { tint = { Fabric = C(156, 44, 38), Plaster = C(206, 204, 196), CorrodedMetal = C(98, 70, 54) } })
end
place(R, "BasePortal", CF(TX, PAD, TZ), { far = true, tint = { Concrete = C(126, 124, 116), Plaster = C(150, 146, 134), Ground = C(104, 88, 70), CorrodedMetal = C(98, 70, 54), Slate = C(20, 20, 20) } })
place(R, "BaseLoco", CF(TX - 5.5, PAD - 0.1, -608), { see = true, far = true, tint = { Metal = C(66, 104, 84), Plastic = C(180, 146, 52), CorrodedMetal = C(86, 62, 50), Slate = C(34, 34, 32) } })
for i, z in { -604, -640 } do place(R, "BaseWagon", CF(TX + 5.5, PAD - 0.1, z), { far = true, tint = { CorrodedMetal = if i == 1 then C(122, 74, 54) else C(104, 84, 62), Metal = C(96, 88, 78), Plaster = C(178, 174, 162), Slate = C(44, 42, 40), WoodPlanks = C(98, 82, 64) } }) end
place(R, "BasePlatform", CF(-382.9, PAD, -628), { far = true, tint = STEEL })
for _, q in { { "ArmyCrate", -384, -640, 20 }, { "ArmyCrate", -380, -622, 80 }, { "WoodCrate", -384, -612, 10 }, { "WoodCrateIron", -380.6, -608, 40 }, { "Barrel", -379, -650, 0 }, { "Barrel", -381.6, -652, 0 } } do prop(R, q[1], CF(q[2], PAD + 4.2, q[3]) * yaw(q[4])) end

-- ============================================================ 5. Двор: техника, сеть, щиты
local Y = fresh(A, "Yard")
place(Y, "BaseTank", CF(-406, PAD, -524) * yaw(-8), { far = true, tint = { Metal = C(92, 100, 70), Fabric = C(62, 72, 48), Plaster = C(132, 122, 88), CorrodedMetal = C(72, 62, 52), Rubber = C(34, 34, 32), Slate = C(24, 24, 24) } })
local JEEP = { Metal = C(84, 92, 66), Fabric = C(98, 98, 76), CorrodedMetal = C(74, 66, 54), Rubber = C(32, 32, 32), Glass = C(48, 56, 58) }
place(Y, "BaseUaz", CF(-411, PAD, -503) * yaw(12), { tint = JEEP })
place(Y, "BaseUaz", CF(-402, PAD, -504) * yaw(-6), { tint = JEEP })
place(Y, "BaseUaz", CF(-484, PAD + 0.5, -506) * yaw(180), { tint = JEEP })
place(Y, "BaseVan", CF(-452, PAD, -533) * yaw(84), { tint = { Plaster = C(168, 174, 172), Metal = C(120, 130, 134), CorrodedMetal = C(122, 80, 56), Rubber = C(32, 32, 32), Glass = C(48, 56, 58), Slate = C(26, 26, 26) } })
place(Y, "BaseNet", CF(-399, PAD, -504) * yaw(180), { tint = { Fabric = C(84, 94, 56), Plastic = C(58, 70, 42), Rubber = C(48, 50, 38), CorrodedMetal = C(98, 74, 58) } })
place(Y, "BaseSign", CF(-419, PAD, -539) * yaw(90), { tint = { Metal = C(52, 78, 92), Plaster = C(206, 204, 194), CorrodedMetal = C(98, 74, 58) } })
place(Y, "BaseRamp", CF(-432, PAD, -535) * yaw(90), { tint = { WoodPlanks = C(116, 100, 78), CorrodedMetal = C(98, 74, 58) } })
place(Y, "BaseSlabs", CF(-492, PAD, -532.4) * yaw(4), { tint = { Concrete = C(146, 144, 136) } })
place(Y, "BaseBoard", CF(-488, PAD, -557.6), { tint = { Fabric = C(150, 42, 36), Metal = C(176, 170, 148), Plaster = C(212, 208, 194), CorrodedMetal = C(98, 74, 58), Slate = C(44, 40, 36) } })
furn(Y, "Bed", CF(-390, PAD, -499) * yaw(90))
furn(Y, "Spool", CF(-392, PAD, -505))
prop(Y, "Armchair", CF(-396, PAD, -499) * yaw(200))
furn(Y, "Pallets", CF(-386, PAD, -510) * yaw(20))
for _, q in { { "Barrel", -416, -495 }, { "Barrel", -414.4, -493.4 }, { "WoodCrate", -386, -494 }, { "ArmyCrate", -390, -493.6 }, { "Barrel", -521, -548 + 26 }, { "Transformer", -556, -578.6 }, { "ArmyCrate", -486, -500 }, { "Barrel", -478, -496 }, { "WoodCrateIron", -430, -499 } } do
	prop(Y, q[1], CF(q[2], if q[3] > -517 and q[2] < -421 and q[2] > -515 then PAD + 0.5 else PAD, q[3]) * yaw(rng:NextNumber(0, 360)))
end
-- вертолёт переезжает вместе с площадкой, ящиком, самописцем и точкой события
do
	local heli = BASE.Architecture.WreckedMi8_Helicopter
	local z = -574
	heli:PivotTo(CF(-438.86, 38.44, z + 0.47) * heli:GetPivot().Rotation)
	for name, at in { Quest_mil_flight_recorder = V3(-442, 26.2, z + 5), Loot_mil_stash_heli = V3(-433, 25.2, z - 4) } do H[name]:PivotTo(CF(at) * H[name]:GetPivot().Rotation) end
	WORLD.WorldMarkers.EventPoint_ep_military_pad.Position = V3(-438, 25.5, z)
	H.Anomaly_mil_spring_01:PivotTo(CF(-410, PAD + 2.2, -566))
	H.ArtifactSpawn_mil_spring_01.Position = V3(-406, PAD + 2.2, -563)
	H.NpcSpawn_MilSquad.Position = V3(-468, PAD + 2, -556)
	H.RadZone_MilPerimeter.Size, H.RadZone_MilPerimeter.Position = V3(34, 14, 18), V3(-503, PAD + 7, -574)
	H.RadZone_MilPerimeter:SetAttribute("FalloffRadius", 7)
end

-- ============================================================ 6. Штаб внутри, свет
local I = fresh(A, "Inside")
local F = PAD + 2
local function at(x: number, z: number, up: number?): CFrame return hq * CF(x, 2 + (up or 0), z) end
do
	-- дежурка Сомова: стол лицом к двери из коридора
	local desk = at(-20.5, 2)
	furn(I, "Desk", desk * yaw(180))
	furn(I, "Radio", desk * CF(-2.4, 3, 0) * yaw(180), { solid = false })
	furn(I, "Papers", desk * CF(1.4, 3, 0.2), { solid = false })
	furn(I, "Rack", at(-27.6, 1) * yaw(90), { scale = 0.9 })
	furn(I, "Cabinet", at(-14, 11.4) * yaw(180))
	furn(I, "Locker", at(-26, 11.6) * yaw(180))
	furn(I, "Relay", at(-27.4, -6) * yaw(90))
	plate(I, "КАРТА РАЙОНА", at(-11.9, 1.5, 6) * yaw(-90), 7, 4.6, C(150, 158, 128), C(56, 60, 44))
	-- коридор
	furn(I, "Sandbags", at(-7, -4) * yaw(90))
	plate(I, "ДЕЖУРНЫЙ", at(-11.1, -13.4 + 9.4, 5.6) * yaw(90), 3.4, 0.9)
	plate(I, "ОРУЖЕЙНАЯ", at(11.3, -3.8, 5.6) * yaw(-90), 3.4, 0.9)
	furn(I, "Rubble", at(-4, 9, -0.15), { solid = false, scale = 0.5 })
	-- оружейная
	for i = 0, 2 do furn(I, "Rack", at(15 + i * 5, 11.4) * yaw(180), { scale = 0.9 }) end
	furn(I, "Desk", at(20, 0) * yaw(90))
	for _, q in { { "ArmyCrate", 25, -10, 10 }, { "ArmyCrate", 21, -11, 95 }, { "WoodCrateIron", 26.6, -5, 30 } } do prop(I, q[1], at(q[2], q[3]) * yaw(q[4])) end
	-- второй этаж: кубрик, канцелярия
	for i = 0, 2 do furn(I, "Bed", at(-26 + i * 4.2, -9, 11.6)) end
	furn(I, "Mattress", at(-15, 4, 11.6) * yaw(30), { solid = false })
	furn(I, "Rubble", at(-23, 9, 11.45), { solid = false, scale = 0.8 })
	for i = 0, 1 do furn(I, "Desk", at(18 + i * 7, 4, 11.6) * yaw(180)) furn(I, "Cabinet", at(18 + i * 6, -11.6, 11.6)) end
	furn(I, "Papers", at(18, 4.2, 14.6), { solid = false })
	put(I, "PaperSpill", at(22, -2, 11.62))
	for _, q in { { -20, 0, 8.9, 1.1 }, { 0, 4, 8.9, 0.9 }, { 20, 0, 8.9, 1 }, { 20, 2, 20.2, 0.8 }, { 0, 6, 20.2, 0.7 } } do local c = at(q[1], q[2]) tube(I, c.X, F + q[3] + 1.9, c.Z, WARM, q[4] * 1.5, 26) end
	local porch = at(0, 15.6, 6.4)
	local lamp = part(I, porch, V3(0.5, 0.3, 0.5), M.Neon, WARM, false)
	light(lamp, WARM, 1.6, 26)
	-- Сомов и места, между которыми он ходит
	local who = BASE.Trader_Garrison
	who:PivotTo(CF(at(-20.5, 5.4).Position + V3(0, 1, 0)) * CFrame.Angles(0, 0, 0))
	local posts = BASE.Posts_Trader_Garrison
	for n, q in { Trader_Garrison_1 = { -20.5, 5.4 }, Trader_Garrison_2 = { -15, 8 }, Trader_Garrison_3 = { -25, 7 } } do posts[n].Position = at(q[1], q[2], 0.1).Position end
	H.Loot_mil_armory_01:PivotTo(at(27, 3) * yaw(-90))
	H.Loot_mil_armory_02:PivotTo(at(14.4, 5) * yaw(90))
	local s = H.Shelter_MilitaryHQ
	s.Size, s.CFrame = V3(58, 21, 26), hq * CF(0, 12.4, 0)
	-- КПП: лампа и стул
	local g = guard * CF(-2, 10.4, 0)
	tube(I, g.X, g.Y + 0.9, g.Z, WARM, 1.2, 20)
	-- казармы: койки вдоль стен, тусклый свет
	for b, z in { -612, -545 } do
		local c = CF(-548, PAD + 0.7, z) * yaw(90)
		for i = 0, 8 do
			if rng:NextNumber() > 0.15 then furn(I, "Bed", c * CF(-27 + i * 6.6, 0, -5) * yaw(rng:NextNumber(-4, 4))) end
		end
		for i = 0, 2 do furn(I, "Locker", c * CF(6 + i * 3, 0, 7) * yaw(180)) end
		furn(I, "Mattress", c * CF(-8, 0, 3) * yaw(50), { solid = false })
		for _, x in { -16, 16 } do local p = c * CF(x, 9.2, 0) tube(I, p.X, p.Y + 0.6, p.Z, WARM, 1, 24, 0, b == 2 and x > 0) end
	end
	-- гаражи: лампы в открытых боксах
	for _, x in { -444, -492 } do tube(I, x, PAD + 14.6, -503, COLD, 1.3, 28) end
	-- костёр у сетки
end
region("Region_MilitaryBase", -574, -350, -690, -470, -10, 130)

-- ============================================================ 7. Зелень
do
	local V = fresh(A, "Plants")
	for _, q in { { -414, -552 + 6 }, { -482, -590 }, { -455, -593 }, { -506, -617 }, { -434, -541 }, { -540, -590 }, { -512, -556 }, { -420, -590 }, { -560, -650 }, { -500, -650 } } do
		if not inside(q[1], q[2], 1) and free(q[1], PAD, q[2], 1.4) then plant(V, "Poplar" .. rng:NextInteger(1, 2), q[1], q[2], rng:NextNumber(0.85, 1.15), rng) end
	end
	local n = 0
	for _ = 1, 900 do
		local x, z = rng:NextNumber(FX0 + 3, FX1 - 3), rng:NextNumber(FZ0 + 3, FZ1 - 3)
		if not inside(x, z, 1.5) and math.noise(x / 17, z / 17, 3) > -0.05 and free(x, PAD, z, 0.8) then
			local name = ({ "Tuft1", "Tuft2", "Weed1", "Weed2", "Tuft1", "Bush1" })[rng:NextInteger(1, 6)]
			plant(V, name, x, z, rng:NextNumber(0.7, 1.25), rng)
			n += 1
			if n % 50 == 0 then task.wait() end
			if n > 260 then break end
		end
	end
end
return ("База: %d деталей"):format(#A:GetDescendants())
