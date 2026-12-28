-- ART:tavern
-- Бар «Перекрёсток»: подвальный зал под старой крышей. Вход, будка охраны за решёткой, ступени вниз, поворот у плаката,
-- зал с кирпичными столбами и балками, стойка с жалюзи, кухня, склад за сеткой.
-- Модели: scripts/blender/town.py -- tavern, печать: scripts/ui/bar_prints.py. Запуск: Edit, world_kit.luau впереди. Можно повторять.
-- Прежняя обстановка лежит в ZoneWorldAssets.Retired.TavernOld, земля до выемки — в ZoneWorldAssets.TavernBefore.
library(126562465180422, { "Bar" })
local HUB = WORLD.Regions.CrossroadsHub
local A, H = HUB.Architecture, HUB.GameplayHooks
local hall = A.Crossroads_TavernHall
local ID, PAD = "crossroads_hub", 17
local base = CF(118, PAD, -656)
local L = -5 -- пол зала ниже улицы
-- точка в осях модели: x на восток, y на север, z вверх
local function at(x: number, y: number, z: number): CFrame return base * CF(x, z, -y) end

-- ============================================================ 1. Старая обстановка уходит в хранилище, стены и крыша остаются
do
	local shelf = ASSETS.Retired
	local old = shelf:FindFirstChild("TavernOld") or Instance.new("Folder")
	old.Name = "TavernOld"
	old.Parent = shelf
	local KEEP = { WallN = true, WallW = true, WallE = true, WallSR = true, WallSL = true, WallSTop = true, Roof = true, ZoneDetails = true }
	for _, d in hall:GetChildren() do
		if not KEEP[d.Name] then d.Parent = old end
	end
end

-- ============================================================ 2. Выемка: внутри стен земли нет до самого пола
do
	local T = workspace.Terrain
	local lo, hi = V3(92, 0, -676), V3(144, 28, -636) -- кратно 4
	if not ASSETS:FindFirstChild("TavernBefore") then
		local saved = T:CopyRegion(Region3int16.new(Vector3int16.new(lo.X / 4, 0, lo.Z / 4), Vector3int16.new(hi.X / 4 - 1, hi.Y / 4 - 1, hi.Z / 4 - 1)))
		saved.Name = "TavernBefore"
		saved.Parent = ASSETS
	end
	local r = Region3.new(lo, hi)
	local mm, oo = T:ReadVoxels(r, 4)
	for x = 1, #mm do
		for y = 1, #mm[1] do
			for z = 1, #mm[1][1] do
				if y > 2 then
					mm[x][y][z], oo[x][y][z] = M.Air, 0
				elseif mm[x][y][z] ~= M.Air then
					mm[x][y][z] = M.Ground
					if y == 2 then oo[x][y][z] = 0.4 end
				end
			end
		end
	end
	T:WriteVoxels(r, 4, mm, oo)
end

local G = fresh(A, "Tavern")
do -- отмостка закрывает край выемки снаружи
	local rng = Random.new(12)
	local function strip(x0: number, x1: number, z0: number, z1: number)
		local long = x1 - x0 > z1 - z0
		local len = if long then x1 - x0 else z1 - z0
		local n = math.round(len / 5.3)
		for i = 1, n do
			local c = (i - 0.5) * len / n
			local cf = if long then CF(x0 + c, PAD - 0.72, (z0 + z1) / 2) else CF((x0 + x1) / 2, PAD - 0.72, z0 + c)
			local s = if long then V3(len / n - 0.08, 1.6, z1 - z0) else V3(x1 - x0, 1.6, len / n - 0.08)
			local tone = rng:NextInteger(-8, 8)
			part(G, cf * CF(0, rng:NextNumber(-0.03, 0.03), 0) * CFrame.Angles(rng:NextNumber(-0.004, 0.004), 0, rng:NextNumber(-0.004, 0.004)), s, M.Concrete, C(112 + tone, 110 + tone, 102 + tone)).Name = "Apron"
		end
		-- сплошное основание под швами: без него в щель между плитами видно землю далеко внизу
		part(G, CF((x0 + x1) / 2, PAD - 0.75, (z0 + z1) / 2), V3(x1 - x0 - 0.1, 1.3, z1 - z0 - 0.1), M.Concrete, C(70, 68, 62)).Name = "ApronBase"
	end
	strip(89, 147, -678.4, -673.6)
	strip(89, 147, -638.4, -633.6)
	strip(89, 93.4, -673.5, -638.5)
	strip(142.6, 147, -673.5, -638.5)
end

-- ============================================================ 3. Модели
local BRICK, MORTAR = C(104, 84, 74), C(126, 106, 94)
local STEEL, FLOOR, FRAME = C(98, 66, 52), C(88, 76, 64), C(92, 62, 52)
local S = { see = true, far = true }
local function set(item: string, tint: { [string]: Color3 }, cf: CFrame?): Model
	return place(G, item, cf or base, { see = S.see, far = S.far, tint = tint })
end
set("BarShell", { Brick = BRICK, Limestone = MORTAR, Concrete = C(104, 100, 92), CorrodedMetal = STEEL, Plaster = C(142, 140, 126), Wood = C(82, 72, 60) })
set("BarPiers", { Brick = C(66, 58, 52), Limestone = MORTAR })
set("BarPilasters", { Brick = C(66, 58, 52), Limestone = C(120, 100, 88) })
set("BarSteel", { CorrodedMetal = STEEL })
set("BarFloor", { Wood = FLOOR, Slate = C(20, 18, 16) })
set("BarRail", { Wood = C(112, 92, 66) })
set("BarCounter", { Wood = FRAME, WoodPlanks = C(66, 76, 58) })
set("BarTop", { WoodPlanks = C(104, 88, 72) })
set("BarFrame", { Wood = FRAME, CorrodedMetal = C(60, 52, 46) })
set("BarShutters", { Wood = C(82, 58, 50) })
set("BarKitchen", { Wood = C(132, 118, 76), Metal = C(196, 196, 186), Slate = C(46, 46, 44), CorrodedMetal = C(112, 92, 74) })
set("BarGoods", { Glass = C(66, 92, 62), Metal = C(136, 130, 112), Fabric = C(140, 96, 52), Cardboard = C(128, 104, 76) })
set("BarTables", { Wood = C(98, 90, 70) })
set("BarLitter", { Glass = C(62, 88, 60), Metal = C(132, 128, 114), Fabric = C(150, 144, 126) })
set("BarMesh", { CorrodedMetal = STEEL, Metal = C(118, 116, 108) })
set("BarBooth", { CorrodedMetal = C(104, 66, 48), Metal = C(134, 122, 108), Wood = C(98, 80, 60) })
set("BarDoor", { CorrodedMetal = C(92, 66, 52), Metal = C(84, 90, 86) })

local function print_(cf: CFrame, w: number, h: number, id: string, face: Enum.NormalId?): Part
	local p = part(G, cf, V3(w, h, 0.04), M.SmoothPlastic, C(120, 112, 96), false)
	p.Name, p.CastShadow = "Print", false
	local d = Instance.new("Decal")
	d.Texture, d.Face = "rbxassetid://" .. id, face or Enum.NormalId.Back
	d.Parent = p
	return p
end
-- плакат и решётка вентиляции напротив ступеней: лицо на восток
local EAST = yaw(90)
print_(at(-22.52, -12.75, -0.3) * EAST, 5.5, 3.65, "112442057827910")
set("BarWeb", { CorrodedMetal = C(58, 50, 44), Slate = C(14, 14, 14) }, at(-22.5, -12.75, 2.75) * EAST)
-- доска объявлений у входа в зал
set("BarBoard", { Wood = C(110, 90, 62) }, at(-22.36, -6.4, 0.4) * EAST)
print_(at(-22.36, -6.4, 0.4) * EAST * CF(0, 0, 0.05), 5.4, 3.6, "86916342162056")
-- газеты на столах лежат лицом вверх
for _, q in { { -21.5, 2, 84 }, { -14.1, 4.4, 20 }, { 1.2, -8.3, 178 }, { 15.6, -4.5, -14 } } do
	print_(at(q[1], q[2], L + 3.66) * yaw(q[3]) * CFrame.Angles(-math.pi / 2, 0, 0), 1.7, 1.2, "124315851018518")
end

-- ============================================================ 4. Свет: холодный зал, тёплая кухня и вход
local COLD, WARM = C(150, 182, 224), C(255, 184, 110)
local function lamp(cf: CFrame, color: Color3, bright: number, range: number, glow: number, size: Vector3)
	local b = part(G, cf, size, M.Neon, color:Lerp(C(255, 255, 255), 0.35), false)
	b.Name, b.CastShadow = "Bulb", false
	local s = Instance.new("SpotLight")
	s.Face, s.Angle, s.Range, s.Brightness, s.Color, s.Shadows = Enum.NormalId.Bottom, 150, range, bright, color, true
	s.Parent = b
	local p = Instance.new("PointLight")
	p.Range, p.Brightness, p.Color, p.Shadows = range * 0.8, glow, color, true
	p.Parent = b
end
for _, q in { { -14.8, 4, 0 }, { -14.6, -1.2, 0 }, { 1.4, -5.8, 0 }, { 16, -5.6, 0 }, { -14.8, 13, 0 } } do
	local cf = at(q[1], q[2], 6.3) * yaw(q[3])
	set("BarTube", { Metal = C(150, 154, 150), Plaster = C(220, 226, 230) }, cf)
	if q[2] ~= -1.2 and q[2] ~= 13 then lamp(cf * CF(0, -0.74, 0), COLD, 1.5, 24, 0.45, V3(3.8, 0.1, 0.5)) end
end
for _, q in { { 6.2, 7.4, 5.4, 1.5, 20 }, { 18.2, 7.6, 5.4, 1.5, 20 }, { 1, -12.7, 6.8, 1, 16 }, { 8.6, -12.7, 6.8, 1.2, 14 }, { -17.6, -12.7, 3.9, 1.7, 17 } } do
	local cf = at(q[1], q[2], q[3])
	if q[3] > 4 then set("BarBulb", { Rubber = C(30, 30, 28), CorrodedMetal = C(80, 66, 54), Metal = C(150, 144, 128) }, cf * CF(0, if q[3] > 6 then 0.9 else 1.3, 0)) end
	lamp(cf * CF(0, if q[3] > 6 then -1.25 elseif q[3] > 4 then -0.85 else -0.2, 0), WARM, q[4], q[5], 0.5, V3(0.34, 0.34, 0.34))
end

-- ============================================================ 5. Кладовые и мелочи из общего набора
prop(G, "WoodCrateIron", at(-20.4, 13.6, L) * yaw(8)); prop(G, "WoodCrate", at(-16.6, 14, L) * yaw(-6)); prop(G, "Barrel", at(-12, 14.2, L), C(86, 96, 84)); prop(G, "Barrel", at(-9.6, 13.4, L), C(120, 64, 48)); prop(G, "ArmyCrate", at(-20, 11.9, L) * yaw(4), C(92, 98, 76))
prop(G, "WoodCrate", at(20.6, -13.6, L) * yaw(14)); prop(G, "WoodCrateIron", at(16.6, -14, L) * yaw(-4)); prop(G, "Barrel", at(14, -11.4, L), C(96, 62, 46))
furn(G, "Radio", at(21.4, 4.6, L + 3.98) * yaw(20), { solid = false }); furn(G, "Papers", at(6.1, -12, 2.46) * yaw(90), { solid = false }); furn(G, "Radio", at(6.3, -14, 2.46) * yaw(-70), { solid = false })
furn(G, "Guitar", at(-7.9, -8.6, L) * yaw(200), { solid = false }); furn(G, "Lantern", at(-20.4, 11.9, L + PROPS.ArmyCrate.Size.Y), { solid = false })

-- ============================================================ 6. Люди
local floorY = PAD + L + 0.03
local people = fresh(H, "Tavern")
local function person(look: string, name: string, cf: CFrame, act: string?)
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
	if act then m:SetAttribute("ZoneAct", act) end
	m.Parent = people
	m:AddTag("Zone_Actor")
end
person("Drifter_Armor", "BarGuard", at(8.3, -12.8, 0.02) * yaw(90))
person("Drifter_Raincoat", "BarGuest_1", at(-0.7, 6.6, L + 0.03) * yaw(-90))
person("Drifter_Leather", "BarGuest_2", at(-19.4, 5.2, L + 0.03) * yaw(90), "Think")
person("Drifter_Glasses", "BarGuest_3", at(-11.9, 5, L + 0.03) * yaw(90))
person("Drifter_Grey", "BarGuest_4", at(3.4, -6, L + 0.03) * yaw(180), "Think")

-- Матвей за стойкой: место, посты и высота пола
local keeper = H.QuestGiver_TavernKeeper
local was = keeper:GetAttribute("FloorY")
local k = at(5, 7, L + 0.03).Position
keeper:PivotTo(CF(k.X, keeper:GetPivot().Position.Y - was + floorY, k.Z) * yaw(180))
keeper:SetAttribute("FloorY", floorY)
local posts = H.Posts_QuestGiver_TavernKeeper
for i, q in { { 5, 7, 180, "Work", 16 }, { 12, 7, 180, "Work", 10 }, { 5, 9, 0, "Work", 9 }, { 18.4, 7, 180, "Think", 12 } } do
	mark(posts, "Zone_ActorPost", "QuestGiver_TavernKeeper_" .. i, at(q[1] :: number, q[2] :: number, L + 0.1) * yaw(q[3] :: number), V3(1, 0.2, 1), { Actor = "QuestGiver_TavernKeeper", Order = i, Act = q[4], Stay = q[5] })
end

-- укрытие и мирная зона достают до нового пола
local shelter = H.Shelter_CrossroadsTavern
shelter.Size, shelter.CFrame = V3(45.4, 14, 31.4), CF(118, PAD + L + 6.8, -656)
local safe = H.SafeZone_CrossroadsHub
safe.Size, safe.CFrame = V3(146, 44, 146), CF(140, 28, -640)
-- трава и кусты «Перекрёстка» внутри бара не растут
for _, m in WORLD.Regions.CrossroadsHub.Architecture.Factory.Greenery:GetChildren() do
	local p = m:GetPivot().Position
	if p.X > 89 and p.X < 147 and p.Z > -678.4 and p.Z < -633.6 then m:Destroy() end
end
return "бар стоит, деталей " .. #G:GetDescendants()
