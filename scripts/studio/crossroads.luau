-- ART:crossroads
-- «Перекрёсток»: привал на территории бывшего завода. Улицы с бордюрами, спальный ангар, гаражи, контора с башней, баки, эстакада труб,
-- торговый навес, посты на обоих въездах. Таверна и арена остаются на своих местах (tavern.luau, arena.luau).
-- Модели: scripts/blender/town.py -- hub. Запуск: Edit, world_kit.luau и lab_kit.luau впереди. Можно повторять.
-- Рельеф начинается со снимка (ServerStorage.ZoneWorldAssets.HubBefore), прежние стены и вывеска лежат в ZoneWorldAssets.Retired.
library(84830502991641, { "HubHall", "HubGarages", "HubAdmin", "HubGallery", "HubTanks", "HubDome" })
local ID = "crossroads_hub"
local T = workspace.Terrain
local HUB = WORLD.Regions.CrossroadsHub
local store = game.ServerStorage.ZoneWorldAssets
local rng = Random.new(2007)
do
	local old = HUB.Architecture:FindFirstChild("Crossroads_Compound")
	if old then old.Parent = store.Retired end
end
local A, H = fresh(HUB.Architecture, "Factory"), fresh(HUB.GameplayHooks, "Factory")
local PAD = 17
local X0, X1, Y0, Y1, Z0, Z1 = 28, 256, -8, 72, -768, -492 -- кратно 4
local FX0, FX1, FZ0, FZ1 = 63, 219, -715, -565 -- забор

-- ============================================================ 1. Рельеф: площадка, пологие скаты за забором, дороги к воротам
local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
local saved = store:FindFirstChild("HubBefore")
if saved then
	T:PasteRegion(saved, corner, true)
	task.wait(3) -- лучи видят вставленный рельеф не сразу
else
	saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
	saved.Name = "HubBefore"
	saved.Parent = store
end
type Rect = { number }
-- улицы: x0, x1, z0, z1
local STREETS: { Rect } = {
	{ 122, 140, -640, -562 }, -- от южных ворот к таверне
	{ 91, 103, -636, -574 }, -- вдоль гаражей
	{ 82, 214, -634, -618 }, -- перед таверной и ареной
	{ 144, 158, -722, -620 }, -- проулок к северным воротам
	{ 82, 156, -688, -677 }, -- за таверной
	{ 81, 92, -688, -618 }, -- мимо баков
	{ 111, 125, -639, -630 }, -- к двери таверны
	{ 179, 193, -638, -630 }, -- к воротам арены
}
local ROADS = {
	{ V3(131, 17, -560), V3(134, 16, -540), V3(148, 15, -516), V3(161, 14.6, -497) },
	{ V3(151, 17, -720), V3(158, 14.6, -738), V3(176, 12, -748), V3(204, 10.4, -744), V3(230, 9.4, -737) },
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
local function road(x: number, z: number): (number, number) -- расстояние и высота полотна
	local best, h = math.huge, 0
	for _, line in ROADS do
		for i = 1, #line - 1 do
			local a, d = line[i], line[i + 1] - line[i]
			local flat = V3(d.X, 0, d.Z)
			local t = math.clamp((V3(x, 0, z) - V3(a.X, 0, a.Z)):Dot(flat) / flat:Dot(flat), 0, 1)
			local dist = (V3(x, 0, z) - V3(a.X, 0, a.Z) - flat * t).Magnitude
			if dist < best then best, h = dist, a.Y + d.Y * t end
		end
	end
	return best, h
end
local function beyond(x: number, z: number): number return math.max(FX0 - 3 - x, x - FX1 - 3, FZ0 - 4 - z, z - FZ1 - 3, 0) end
sculpt(X0 + 8, X1 - 8, Z0 + 8, Z1 - 8, function(x, z, was)
	local h, mat: Enum.Material? = was, nil
	local out = beyond(x, z)
	if out <= 0 then
		h = PAD + math.noise(x / 13, z / 13, 3) * (if inside(x, z, 5) then 0 else 0.25)
		mat = if inside(x, z, 2) then M.Asphalt elseif math.noise(x / 11, z / 11, 9) > 0.12 then M.Ground elseif math.noise(x / 9, z / 9, 5) > 0.1 then M.LeafyGrass else M.Grass
	elseif out < 24 then
		local px, pz = math.clamp(x, FX0 - 3, FX1 + 3), math.clamp(z, FZ0 - 4, FZ1 + 3)
		local d = V3(x - px, 0, z - pz).Unit * 26
		local far = ground(math.clamp(px + d.X, X0 + 4, X1 - 4), math.clamp(pz + d.Z, Z0 + 4, Z1 - 4))
		h = PAD + (far - PAD) * smooth(out / 24) + math.noise(x / 9, z / 9, 2) * 0.4 * math.min(out / 6, 1)
		mat = if math.noise(x / 10, z / 10, 4) > 0 then M.LeafyGrass else M.Grass
	end
	local d, rh = road(x, z)
	if out > 0 and d < 16 then h += (rh - h) * smooth((16 - d) / 9) end
	return h, mat
end, function(x, z) return beyond(x, z) > 0 and road(x, z) > 9 end)
task.wait()
for _, line in ROADS do paint(line, 11, M.Asphalt) end
-- стыки с прежними дорогами: к военной базе и на север
paint({ V3(164, 0, -500), V3(186, 0, -518), V3(207, 0, -533), V3(228, 0, -544), V3(252, 0, -553) }, 11, M.Asphalt)
paint({ V3(226, 0, -738), V3(236, 0, -742), V3(246, 0, -752) }, 11, M.Asphalt)
paint({ V3(141, 0, -592), V3(156, 0, -592) }, 8, M.Ground) -- тропа от улицы к ангару
task.wait(2)

-- ============================================================ 2. Бордюры, забор, ворота
do -- бордюр идёт по кромке улиц там, где за кромкой не другая улица; местами выбит
	local G = fresh(A, "Curbs")
	local function covered(x: number, z: number): boolean -- крыльцо, въезд в здание
		return (x > 152 and z > -601 and z < -583) or (x > 84 and x < 93 and z > -637 and z < -575) or (x > 179 and x < 193 and z < -632) or (x > 111 and x < 125 and z < -633 and z > -645)
	end
	local function run(ax: number, az: number, bx: number, bz: number, nx: number, nz: number)
		local len = math.abs(bx - ax) + math.abs(bz - az)
		local s = 0
		while s < len - 0.5 do
			local step = math.min(rng:NextNumber(4.4, 5), len - s)
			local x, z = ax + math.sign(bx - ax) * (s + step / 2), az + math.sign(bz - az) * (s + step / 2)
			if not inside(x + nx * 1.2, z + nz * 1.2, 0) and not covered(x + nx, z + nz) and x > FX0 and x < FX1 and z > FZ0 and z < FZ1 and rng:NextNumber() > 0.07 then
				local long = nx ~= 0
				part(G, CF(x, PAD + 0.12 + rng:NextNumber(-0.05, 0.05), z) * CFrame.Angles(rng:NextNumber(-0.02, 0.02), rng:NextNumber(-0.02, 0.02), rng:NextNumber(-0.02, 0.02)), if long then V3(0.55, 0.9, step - 0.06) else V3(step - 0.06, 0.9, 0.55), M.Concrete, C(132, 128, 118):Lerp(C(104, 100, 90), rng:NextNumber()), true)
			end
			s += step
		end
	end
	for i, s in STREETS do
		if i > 6 then break end -- у дверей бордюра нет
		run(s[1], s[3], s[1], s[4], -1, 0)
		run(s[2], s[3], s[2], s[4], 1, 0)
		run(s[1], s[3], s[2], s[3], 0, -1)
		run(s[1], s[4], s[2], s[4], 0, 1)
	end
end
local WALL = { Concrete = C(140, 144, 146) }
local function fence(x: number, z: number, deg: number) place(A, "HubFence", CF(x, math.min(ground(x, z), PAD + 0.2) - 0.1, z) * yaw(deg), { tint = WALL }) end
for i = 0, 14 do
	fence(FX0, FZ0 + 5 + i * 10, 90)
	fence(FX1, FZ0 + 5 + i * 10, 90)
end
for i = 0, 5 do
	fence(FX0 + 5 + i * 10, FZ0, 0)
	fence(FX0 + 5 + i * 10, FZ1, 0)
end
for i = 0, 7 do fence(FX1 - 5 - i * 10, FZ1, 0) end
for i = 0, 3 do fence(FX1 - 5 - i * 10, FZ0, 0) end
for _, q in { { FX0, FZ0 }, { FX0, FZ1 }, { FX1, FZ0 }, { FX1, FZ1 }, { 139, FZ1 }, { 123, FZ1 } } do
	part(A, CF(q[1], PAD + 4.4, q[2]), V3(1.3, 12, 1.3), M.Concrete, WALL.Concrete, true)
end
-- северные ворота: крытая галерея
local gallery = CF(151, PAD, FZ0)
local BRICK, PALE = C(134, 104, 86), C(150, 152, 150)
local STEEL, RUST = C(140, 146, 146), C(116, 82, 60)
place(A, "HubGallery", gallery, { far = true, tint = { Brick = BRICK, Concrete = C(128, 126, 118), CorrodedMetal = RUST, Metal = C(118, 112, 102) } })
local YELLOW = C(206, 184, 62)
local function sign(cf: CFrame, text: string, k: number)
	place(A, "HubSign", cf, { scale = k, tint = { CorrodedMetal = C(58, 48, 40), Metal = C(84, 78, 70) } })
	local p = plate(A, text, cf * CF(0, 3 * k, 0.3 * k), 11.4 * k, 5 * k, C(58, 48, 40), YELLOW)
	p.Transparency = 1
end
sign(gallery * CF(-13, 13.2, 3.9), "ОСТОРОЖНО!\nДАЛЬШЕ ДИКАЯ\nТЕРРИТОРИЯ ЗОНЫ!", 1)
sign(gallery * CF(13, 13.2, -3.9) * yaw(180), "ПРИВАЛ\n«ПЕРЕКРЁСТОК»\nОРУЖИЕ УБРАТЬ!", 1)
-- южные ворота: стальные стойки с вывеской
for _, x in { 122.4, 139.6 } do part(A, CF(x, PAD + 7, FZ1 + 1.4), V3(0.9, 16, 0.9), M.CorrodedMetal, RUST, true) end
for _, y in { 12.2, 15 } do part(A, CF(131, PAD + y, FZ1 + 1.4), V3(18, 0.5, 0.5), M.CorrodedMetal, RUST, false) end
for _, s in { 1, -1 } do plate(A, "ПРИВАЛ «ПЕРЕКРЁСТОК»", CF(131, PAD + 13.6, FZ1 + 1.4 + s * 0.3) * yaw(if s > 0 then 0 else 180), 15, 2.2, C(62, 74, 78), C(222, 214, 188)) end

-- ============================================================ 3. Постройки
local hall = CF(187, PAD, -592)
place(A, "HubHall", hall, { far = true, see = true, tint = { Brick = BRICK, Plaster = C(120, 122, 116), Concrete = C(122, 122, 116), CorrodedMetal = C(84, 64, 50), Metal = STEEL, Wood = C(92, 80, 66), Glass = C(96, 112, 112) } })
sign(hall * CF(-28.9, 14.6, 0) * yaw(-90), "ТЕРРИТОРИЯ ПРИВАЛА\nПрименение оружия\nЗАПРЕЩЕНО!\nНарушителей ждёт\nРАССТРЕЛ!", 0.95)
local garages = CF(77, PAD, -606) * yaw(90)
place(A, "HubGarages", garages, { far = true, tint = { Brick = C(108, 116, 122), Plaster = C(136, 138, 132), Concrete = C(118, 118, 114), CorrodedMetal = RUST, Metal = C(126, 138, 144), Glass = C(90, 104, 106) } })
place(A, "HubAdmin", CF(106, PAD, -700.4), { far = true, tint = { Concrete = PALE, Plaster = C(172, 150, 134), Brick = C(126, 92, 74), CorrodedMetal = C(96, 74, 58) } })
place(A, "HubTanks", CF(73, PAD, -666) * yaw(90), { far = true, tint = { CorrodedMetal = C(150, 98, 62), Concrete = C(122, 120, 112), Metal = C(132, 126, 116) } })
place(A, "HubDome", CF(118, ground(118, -742), -742), { far = true, tint = { Plaster = C(202, 200, 188), CorrodedMetal = C(148, 96, 52), Concrete = C(124, 124, 118) } })
place(A, "HubDome", CF(98, ground(98, -746), -746), { far = true, scale = 0.8, tint = { Plaster = C(196, 194, 184), CorrodedMetal = C(148, 96, 52), Concrete = C(124, 124, 118) } })
local PIPE = { CorrodedMetal = C(110, 82, 64), Metal = C(112, 126, 116), Concrete = C(122, 120, 112) }
for i = 0, 2 do place(A, "HubPipe", CF(90 + i * 24, PAD, -680), { far = true, tint = PIPE }) end
place(A, "HubPipeEnd", CF(150, PAD, -680), { far = true, tint = PIPE })
local canopy = CF(111, PAD, -594) * yaw(90)
place(A, "HubCanopy", canopy, { far = true, tint = { CorrodedMetal = C(104, 104, 98), Metal = C(120, 114, 104) } })
local cabin = CF(110, PAD, -570) * yaw(180)
place(A, "HubCabin", cabin, { tint = { Metal = C(104, 140, 150), CorrodedMetal = C(92, 84, 76), Wood = C(112, 96, 76) } })

-- ============================================================ 4. Таверна снаружи: двускатная крыша, козырёк, вывеска
do
	local G = fresh(A, "TavernOutside")
	local top = 30.3
	for _, s in { -1, 1 } do
		for i = 1, 17 do
			local x = 92.5 + (i - 0.5) * 3
			if rng:NextNumber() > 0.04 then
				part(G, CF(x, top + 3.3, -656 + s * 9.7) * CFrame.Angles(s * 0.33, rng:NextNumber(-0.012, 0.012), 0), V3(3.08, 0.16, 20.6), M.CorrodedMetal, C(112, 96, 82):Lerp(C(88, 70, 58), rng:NextNumber()), false)
			end
		end
	end
	for i = 0, 4 do -- стропила
		for _, s in { -1, 1 } do part(G, CF(93.5 + i * 12.2, top + 3, -656 + s * 9.7) * CFrame.Angles(s * 0.33, 0, 0), V3(0.5, 0.5, 20), M.Wood, C(92, 78, 62), false) end
	end
	for _, x in { 93.8, 142.2 } do -- кирпичные щипцы
		for _, s in { -1, 1 } do
			local w = Instance.new("WedgePart")
			w.Anchored, w.CanCollide, w.CanTouch = true, true, false
			w.Size, w.CFrame = V3(1.2, 6, 17.8), CF(x, top + 3, -656 + s * 8.9) * yaw(if s > 0 then 180 else 0)
			w.Material, w.Color, w.Parent = M.Brick, C(84, 76, 72), G
		end
	end
	local door = CF(118, PAD, -638.2)
	part(G, door * CF(0, 9.4, 2.6) * CFrame.Angles(0.12, 0, 0), V3(16, 0.3, 6), M.CorrodedMetal, C(96, 82, 70), false)
	for _, x in { -7.4, 7.4 } do part(G, door * CF(x, 4.6, 5), V3(0.45, 9.4, 0.45), M.CorrodedMetal, RUST, true) end
	plate(G, "БАР «ПЕРЕКРЁСТОК»", door * CF(0, 10.5, 5.8), 14, 2.2, C(92, 38, 30), C(226, 214, 180))
	for _, x in { 97, 107, 129, 139 } do part(G, CF(x, PAD + 0.6, -637.9), V3(9.6, 1.6, 0.4), M.Concrete, C(116, 114, 106), false) end
	cage(G, 118, PAD + 9, -635.4, 0, WARM, 1, 26)
end

-- ============================================================ 5. Внутри ангара и гаражей, под навесом, посты
local campfire = HUB.GameplayHooks.Campfire_CrossroadsHub
local function fire(cf: CFrame) -- бочка с огнём
	local b = prop(A, "Barrel", cf, C(96, 62, 46))
	b.Size = V3(b.Size.X, b.Size.Y * 0.8, b.Size.Z)
	b.CFrame = cf * CF(0, b.Size.Y / 2, 0)
	local e = campfire.Embers:Clone()
	e.Name, e.CanCollide = "BarrelFire", false
	e.Transparency = 1 -- сам уголёк под крышкой не нужен, только огонь и свет
	e.Size = V3(1.1, 0.2, 1.1) -- уже бочки, иначе огонь лезет сквозь стенки
	e.CFrame = b.CFrame * CF(0, b.Size.Y / 2 + 0.25, 0)
	for _, d in e:GetDescendants() do
		if d:IsA("PointLight") then d.Range, d.Brightness = 24, d.Brightness * 0.8 end
		if d:IsA("ParticleEmitter") and d.Name == "SmokeRise" then d.Rate *= 0.5 end
		if d:IsA("ParticleEmitter") and d.Name == "Flame" then -- пламя не шире бочки
			local keys = d.Size.Keypoints
			for i, q in keys do keys[i] = NumberSequenceKeypoint.new(q.Time, q.Value * 0.65, q.Envelope * 0.65) end
			d.Size = NumberSequence.new(keys)
		end
	end
	e.Parent = A
end
local function hi(x: number, z: number, deg: number, y: number?): CFrame return hall * CF(x, 0.5 + (y or 0), z) * yaw(deg) end
fire(hi(-4, 0, 0))
for _, q in { { -12, -11, 88 }, { -4, -11.4, 92 }, { 6, -11, 90 }, { 14, -11.6, 86 }, { -12, 11, 90 }, { 6, 11.4, 94 }, { 15, 11, 88 }, { -9.6, 4.4, 40 } } do furn(A, "Mattress", hi(q[1], q[2], q[3]), { solid = false }) end
furn(A, "Bed", hi(22.6, 11, 90)); furn(A, "Bed", hi(22.6, 4.4, 90)); furn(A, "Locker", hi(25.6, -14.4, -90)); furn(A, "Locker", hi(23.2, -15.6, 180))
for _, q in { { -4, 4.6, 0 }, { 0.8, -2.4, 70 }, { -8.6, -2.6, -60 } } do furn(A, "Log", hi(q[1], q[2], q[3]), { scale = 0.7 }) end
prop(A, "ArmyCrate", hi(-20, 13.4, 10), C(92, 98, 76)); prop(A, "WoodCrate", hi(-20, -13.6, 20)); prop(A, "WoodCrateIron", hi(-16.6, -13.8, -8)); prop(A, "Barrel", hi(11, -15, 0), C(86, 96, 84)); furn(A, "Guitar", hi(1.6, -11.6, 30), { solid = false })
furn(A, "Lantern", hi(-20, 13.4, 0, PROPS.ArmyCrate.Size.Y), { solid = false })
cage(A, hall.X + 15, PAD + 14.6, hall.Z, 0, WARM, 0.8, 26); cage(A, hall.X - 19, PAD + 14.6, hall.Z, 0, WARM, 0.8, 26)
-- гаражи: второй бокс — склад, четвёртый — мастерская
local function gi(x: number, z: number, deg: number, y: number?): CFrame return garages * CF(x, 0.42 + (y or 0), z) * yaw(deg) end
put(A, "Shelving", gi(-13, -6, 0)); put(A, "Shelving", gi(-5.6, -7.6, 0)); prop(A, "WoodCrate", gi(-2.6, -2, 14)); prop(A, "WoodCrateIron", gi(-2.4, 3, -6)); prop(A, "ArmyCrate", gi(-12.4, 2, 88), C(92, 98, 76)); furn(A, "Lantern", gi(-2.6, -2, 0, PROPS.WoodCrate.Size.Y), { solid = false })
place(A, "Lathe", gi(24, -7, 180), { tint = { Metal = C(92, 108, 98) } }); furn(A, "Desk", gi(18, -7.6, 180)); furn(A, "Radio", gi(18.6, -7.6, 170, 3), { solid = false }); furn(A, "Wheelset", gi(27, 0, 70)); prop(A, "Barrel", gi(17, 1, 0), C(120, 64, 48))
for _, x in { -7.5, 22.5 } do local p = gi(x, 0, 0, 11.4).Position; cage(A, p.X, p.Y, p.Z, 0, WARM, 0.8, 22) end
-- торговый ряд под навесом
local function ci(x: number, z: number, deg: number, y: number?): CFrame return canopy * CF(x, y or 0, z) * yaw(deg) end
furn(A, "Desk", ci(-10, -2, 0)); furn(A, "Can", ci(-9, -2, 0, 3), { solid = false }); furn(A, "Papers", ci(-10.8, -2, 20, 3), { solid = false }); furn(A, "Desk", ci(2, -2, 0)); furn(A, "Lantern", ci(3, -2, 0, 3), { solid = false }); furn(A, "Radio", ci(1, -2, 170, 3), { solid = false })
furn(A, "Pallets", ci(-15, -6, 6)); furn(A, "Pallets", ci(12, -5.6, 86)); prop(A, "WoodCrate", ci(-5, -6, 10)); prop(A, "WoodCrateIron", ci(-1.4, -6.4, -14)); prop(A, "ArmyCrate", ci(6.6, -6, 4), C(92, 98, 76)); prop(A, "Barrel", ci(9.4, 5.6, 0), C(120, 64, 48)); prop(A, "Barrel", ci(11.8, 6.2, 40), C(74, 92, 104))
fire(CF(116, PAD, -607)); furn(A, "Log", CF(112.6, PAD, -610.4) * yaw(30)); furn(A, "Log", CF(119, PAD, -611.4) * yaw(-24))
plate(A, "ТОРГ. ОБМЕН. БЕЗ ДОЛГОВ", canopy * CF(-4, 10.6, 8.2), 9, 1.2, C(64, 74, 62), C(220, 212, 180))
-- посты: мешки и стальные щиты
local SHIELD = { CorrodedMetal = C(122, 96, 80), Metal = C(126, 124, 118) }
for _, q in { { 126.4, -574, 8 }, { 137.2, -578.4, -6 }, { 146.2, -704, 172 }, { 156.2, -699, 186 } } do place(A, "HubShield", CF(q[1], PAD, q[2]) * yaw(q[3]), { tint = SHIELD }) end
for _, q in { { 119, -575, 0 }, { 143.4, -578, 0 }, { 146.6, -575.4, 86 }, { 143, -704, 180 }, { 160.6, -700, 180 } } do furn(A, "Sandbags", CF(q[1], PAD, q[2]) * yaw(q[3])) end
-- фонари, трубы и хлам на обочинах
for _, q in { { 120.6, -612, -90 }, { 120.6, -580, -90 }, { 104.6, -628, 0 }, { 160, -616.6, 180 }, { 205, -616.6, 180 }, { 142.6, -650, 90 }, { 142.6, -690, 90 }, { 94, -676, 180 } } do
	if q[1] ~= 104.6 then place(A, "Lamp", CF(q[1], PAD - 0.3, q[2]) * yaw(q[3]), {}) end
end
place(A, "ConcreteRings", CF(74, PAD, -642), { scale = 0.55 }); furn(A, "Spool", CF(80, PAD, -569)); furn(A, "Pallets", CF(72, PAD, -570) * yaw(12)); furn(A, "Rubble", CF(68, PAD, -572) * yaw(50), { scale = 0.8 })
furn(A, "Pallets", CF(208, PAD, -613) * yaw(4)); prop(A, "Barrel", CF(203, PAD, -613), C(86, 96, 84)); prop(A, "Transformer", CF(167, PAD, -569) * yaw(90)); furn(A, "Rubble", CF(204, PAD, -569) * yaw(80), { scale = 0.8 })
prop(A, "Barrel", CF(144.6, PAD, -664), C(120, 64, 48)); prop(A, "Barrel", CF(144.8, PAD, -667), C(86, 96, 84)); prop(A, "WoodCrate", CF(90, PAD, -640.4) * yaw(20))
for _, q in { { 141, -632, "АРЕНА →", 0 }, { 141, -632, "← БАР", 1.2 } } do plate(A, q[3] :: string, CF(q[1] :: number, PAD + 5 + (q[4] :: number), (q[2] :: number) + 0.3), 4.4, 1, C(150, 142, 116), C(40, 38, 32)) end
part(A, CF(141, PAD + 3, -632), V3(0.4, 7.4, 0.4), M.Wood, C(104, 90, 72), true)

-- ============================================================ 6. Люди: греются у бочек
local function person(look: string, name: string, cf: CFrame, act: string)
	local m = (ASSETS.NPCModels:FindFirstChild(look) :: any):Clone()
	m.Name = name
	local root, hum = m.HumanoidRootPart, m:FindFirstChildOfClass("Humanoid")
	m.PrimaryPart = root
	m:PivotTo(cf * CF(0, hum.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(m:GetPivot()))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.Massless = d == root, d == root, d ~= root end
	end
	root.Transparency = 1
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m:SetAttribute("FloorY", cf.Position.Y)
	m:SetAttribute("Gait", "Calm")
	m:SetAttribute("ZoneAct", act)
	m.Parent = H
	m:AddTag("Zone_Actor")
end
local function facing(p: Vector3, to: Vector3): CFrame return CFrame.lookAt(p, V3(to.X, p.Y, to.Z)) end
local mid = hi(-4, 0, 0).Position
person("Drifter_Vest", "HubGuest_1", facing(mid + V3(3.4, 0, 1.6), mid), "Warm")
person("Drifter_Glasses", "HubGuest_2", facing(mid + V3(-1.6, 0, -3.6), mid), "Warm")
local brazier = V3(116, PAD, -607)
person("Drifter_Gasmask", "HubGuest_3", facing(brazier + V3(-3, 0, 2.4), brazier), "Warm")
person("Drifter_Leather", "HubGuest_4", ci(2, -4.6, 0), "Think")
mark(H, "Zone_BlowoutShelter", "Shelter_HubHall", hall * CF(0, 8, 0), V3(54, 15, 34), { ShelterId = "shelter_hub_hall", RegionId = ID, DisplayName = "Спальный ангар" })
do -- точка появления лицом к улице, пост охраны у южных ворот
	local s = HUB.GameplayHooks:FindFirstChild("NpcSpawn_CrossroadsGuards")
	if s then s.CFrame = CF(131, PAD + 1, -584) end
end

-- ============================================================ 7. Зелень
local count = 0
do
	local G = fresh(A, "Greenery")
	local DRY = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42) }
	for _, q in { { "Pine1", 107, -616, 0.9 }, { "Pine2", 117, -617, 0.8 }, { "Pine1", 208, -622, 0.7 }, { "Poplar2", 70, -640, 0.8 }, { "Pine2", 135, -692, 0.85 }, { "Poplar2", 170, -611, 0.75 }, { "Pine1", 153, -570, 0.8 }, { "Birch1", 198, -570, 0.8 }, { "Pine2", 67, -697, 0.9 }, { "Poplar1", 210, -711, 0.6 }, { "Birch2", 75, -706, 0.8 }, { "Pine2", 180, -711, 0.7 } } do
		local x, z = q[2] :: number, q[3] :: number
		if not inside(x, z, 1.5) and free(x, (ground(x, z)), z, 2.2) then
			plant(G, q[1] :: string, x, z, q[4] :: number, rng, if (q[1] :: string):find("Birch") then DRY[1] else nil)
			count += 1
		end
	end
	for i = 1, 2600 do
		local x, z = rng:NextNumber(X0 + 12, X1 - 12), rng:NextNumber(Z0 + 12, Z1 - 12)
		local out, d = beyond(x, z), road(x, z)
		if inside(x, z, 2.4) or (x > 138 and x < 162 and z > -601 and z < -583) or d < 7.5 or out > 26 then continue end
		local y, mat = ground(x, z)
		if mat == M.Asphalt then continue end
		local r = rng:NextNumber()
		if out > 5 and d > 15 and r < 0.05 and free(x, y, z, 4) then
			local n = ({ "Birch1", "Birch2", "Birch3", "Pine1", "Pine2", "Pine3" })[rng:NextInteger(1, 6)]
			plant(G, n, x, z, rng:NextNumber(0.6, 1), rng, if n:find("Birch") then DRY[rng:NextInteger(1, 3)] else nil)
			count += 1
		elseif r > 0.1 and r < 0.17 and free(x, y, z, 2.4) then
			plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.1), rng, DRY[rng:NextInteger(1, 3)])
			count += 1
		elseif r > 0.3 and free(x, y + 0.6, z, 0.9) then
			plant(G, (if r < 0.6 then "Weed" else "Tuft") .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.2), rng, C(126, 112, 64))
			count += 1
		end
		if i % 60 == 0 then task.wait() end
	end
end
return ("Перекрёсток: растений %d, деталей %d"):format(count, #A:GetDescendants())
