-- ART:arena
-- Арена у «Перекрёстка»: ангар во дворе бара, ринг за сеткой, галереи для публики, распорядитель Арни.
-- Модель: scripts/blender/town.py -- arena, звуки: scripts/audio/arena.py. Бои описаны в Data/Arena.
-- Запуск: Edit, текст world_kit.luau впереди. Можно повторять. Оси ангара: -X въезд, +X ворота противника.
library(72518573855025, { "Arena" })
local ID = "crossroads_hub"
local HUB = WORLD.Regions.CrossroadsHub
local A, H = fresh(HUB.Architecture, "Arena"), fresh(HUB.GameplayHooks, "Arena")
local base = CF(186, 16.9, -672) * yaw(90) -- въезд с юга, к костру
local FLOOR, DECK, RING = 0.3, 8.6, 0.44

-- Прежняя площадка из серых кубов уступает место ангару: лежит в хранилище, не удалена
local old = HUB.Architecture:FindFirstChild("Crossroads_SparringYard")
if old then
	local shelf = ASSETS:FindFirstChild("Retired") or Instance.new("Folder")
	shelf.Name = "Retired"
	shelf.Parent = ASSETS
	old.Parent = shelf
end

place(A, "Arena", base, { name = "Arena_Hangar", far = true, see = true, tint = { Brick = C(112, 74, 60), Metal = C(104, 106, 98), CorrodedMetal = C(92, 66, 50), Ground = C(96, 82, 62) } })
place(A, "ArenaSign", base * CF(-34.3, 12.1, 0) * yaw(-90), { tint = { Plaster = C(206, 196, 168), Metal = C(74, 40, 34) } })

-- Свет: лампы под фермами
for i, q in { { 2, -9 }, { 2, 9 }, { 20, -9 }, { 20, 9 }, { -25, -7 }, { -25, 8 } } do
	local at = base * CF(q[1], 13.2, q[2])
	place(A, "ArenaLamp", at, { name = "Lamp" .. i })
	local bulb = part(A, at * CF(0, -0.75, 0), V3(0.9, 0.5, 0.9), M.Neon, C(255, 214, 150), false)
	bulb.Name, bulb.CastShadow = "Bulb" .. i, false
	local light = Instance.new("SpotLight")
	light.Face, light.Angle, light.Range = Enum.NormalId.Bottom, 140, 34
	light.Color, light.Brightness, light.Shadows = C(255, 206, 142), 2.2, true -- без теней свет проходит сквозь стены
	light.Parent = bulb
	local glow = Instance.new("PointLight") -- отсвет на фермы и стены
	glow.Color, glow.Brightness, glow.Range = C(255, 196, 130), 0.5, 15
	glow.Parent = bulb
end

-- Место распорядителя
local I = fresh(A, "Interior")
furn(I, "Desk", base * CF(-21.6, FLOOR, -11) * yaw(-90))
furn(I, "Papers", base * CF(-21.4, FLOOR + 3, -10.4) * yaw(-80), { solid = false })
furn(I, "Radio", base * CF(-21.8, FLOOR + 3, -13.4) * yaw(-100), { solid = false })
furn(I, "Can", base * CF(-21, FLOOR + 3, -8.6), { solid = false })
furn(I, "Locker", base * CF(-30.6, FLOOR, -12) * yaw(90))
furn(I, "Locker", base * CF(-30.6, FLOOR, -14.4) * yaw(90))
prop(I, "WoodCrateIron", base * CF(-29.6, FLOOR, 13) * yaw(12))
prop(I, "WoodCrate", base * CF(-29.8, FLOOR, 16.4) * yaw(-20))
prop(I, "Barrel", base * CF(-20, FLOOR, 15.6))
prop(I, "Barrel", base * CF(-22.6, FLOOR, 16.6) * yaw(70))
do -- доска с боями
	local board = part(I, base * CF(-17.35, 7, -11), V3(0.2, 4.4, 7), M.WoodPlanks, C(38, 42, 38), false)
	board.Name = "FightBoard"
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Left, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
	gui.LightInfluence, gui.MaxDistance = 1, 70
	local text = Instance.new("TextLabel")
	text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	text.FontFace = Font.new("rbxasset://fonts/families/AmaticSC.json", Enum.FontWeight.Bold)
	text.TextColor3, text.TextSize, text.LineHeight = C(214, 210, 196), 26, 0.92
	text.Text = "СЕГОДНЯ НА АРЕНЕ\n1. Разминка\n2. Двое на одного\n3. Псарня\n4. Дезертиры\n5. Гость из деревни\n6. Последний бой"
	text.Parent = gui
	gui.Parent = board
end

-- Люди: root стоит на полу, остальное на нём
local function person(parent: Instance, look: string, name: string, cf: CFrame, attrs: { [string]: any }): Model
	local src = ASSETS.NPCModels:FindFirstChild(look)
	assert(src, "нет модели " .. look)
	local m = src:Clone() :: any
	m.Name = name
	local root, hum = m.HumanoidRootPart, m:FindFirstChildOfClass("Humanoid")
	m.PrimaryPart = root
	m:PivotTo(cf * CF(0, hum.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(m:GetPivot()))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.Massless = d == root, d == root, d ~= root
		end
	end
	root.Transparency = 1
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m:SetAttribute("FloorY", cf.Position.Y)
	m:SetAttribute("Gait", "Calm")
	for k, v in attrs do m:SetAttribute(k, v) end
	m.Parent = parent
	m:AddTag("Zone_Actor")
	return m
end
local HOST = "QuestGiver_giver_arena"
local host = person(H, "Drifter_Balaclava", HOST, base * CF(-19.2, FLOOR, -11) * yaw(90), {
	GiverId = "giver_arena", DisplayName = "Арни", Faction = "Drifters", RegionId = ID,
})
host:AddTag("Zone_QuestGiver")
-- у стола, потом к сетке посмотреть на ринг и обратно
for i, p in { { -19.2, -11, 90, "Write", 24 }, { -19.2, -5.4, 180, "", 1 }, { -19.4, 7, -90, "Think", 12 }, { -19.2, -5.4, 0, "", 1 } } do
	mark(H, "Zone_ActorPost", HOST .. "_" .. i, base * CF(p[1], FLOOR + 0.1, p[2]) * yaw(p[3]), V3(1, 0.2, 1), { Actor = HOST, Order = i, Act = p[4], Stay = p[5] })
end
-- публика на галереях
for i, p in { { -6, 1, "Drifter_Leather", "Think" }, { -1.6, 1, "Drifter_Raincoat", "" }, { 13, 1, "Drifter_Vest", "Think" }, { 3, -1, "Drifter_Grey", "" }, { 16.6, -1, "Drifter_Green", "Think" }, { 20.4, -1, "Drifter_Rookie", "" } } do
	person(H, p[3], "ArenaGuest_" .. i, base * CF(p[1], DECK, p[2] * 20.7) * yaw(if p[2] > 0 then 0 else 180), { ZoneAct = p[4] })
end

-- Метки для сервера
local ring = mark(H, "Zone_Arena", "Arena_Ring", base * CF(7.7, 8.4, 0), V3(47.6, 17, 48), { ArenaId = "crossroads", RegionId = ID })
for name, id in { Gong = "108816909429588", Cheer = "107664729317777" } do
	local s = Instance.new("Sound")
	s.Name, s.SoundId = name, "rbxassetid://" .. id
	s.Volume, s.RollOffMinDistance, s.RollOffMaxDistance = if name == "Gong" then 0.9 else 0.8, 40, 220
	s.Parent = ring
end
local function point(name: string, role: string, cf: CFrame, size: Vector3?)
	mark(H, "Zone_ArenaPoint", name, base * cf, size or V3(2, 1, 2), { Role = role, ArenaId = "crossroads" })
end
point("Arena_Gate", "Gate", CF(-17.3, 4.4, 0), V3(0.4, 2, 5))
point("Arena_Leave", "Leave", CF(-15.7, 4.4, 0), V3(0.4, 2, 5))
point("Arena_Player", "Player", CF(-12, RING + 3.2, 0) * yaw(-90))
point("Arena_Exit", "Exit", CF(-29.5, FLOOR + 3.2, 4) * yaw(-90))
for i, z in { 5.5, -13, 14 } do
	point("Arena_Foe" .. i, "Foe", CF(28.5, RING + 1, z))
end
mark(H, "Zone_BlowoutShelter", "Shelter_Arena", base * CF(0, 8.4, 0), V3(64, 16.6, 48), { ShelterId = "shelter_arena", RegionId = ID, DisplayName = "Арена" })
-- трава и кусты «Перекрёстка» внутри арены не растут
for _, m in WORLD.Regions.CrossroadsHub.Architecture.Factory.Greenery:GetChildren() do
	local p = m:GetPivot().Position
	if p.X > 159.3 and p.X < 212.7 and p.Z > -705.9 and p.Z < -638 then m:Destroy() end
end
return "арена стоит"
