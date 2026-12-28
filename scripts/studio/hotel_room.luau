-- ART:hotel_room
-- «Номер в «Полісье»»: лестница из вестибюля, коридор второго этажа и комната 26, где жил Стрелок. Засада Хора у гостиницы
-- и те, кто выходит из затвора ЧАЭС после ответа сигнала. Запуск: Edit, world_kit + lab_kit + этот скрипт, после pripyat.luau,
-- pripyat_signs.luau и npp_gate.luau. Можно повторять. Дом собран целиком без второго этажа, поэтому сетки дома здесь же меняются.
library(134656068614555, { "Hotel" })
local LABKIT = game.ServerStorage.ZoneWorldAssets
for _, d in LABKIT:GetDescendants() do -- pripyat_signs берёт решётку отсюда: после замены сеток она должна быть той же
	if d.Name == "Hotel__CorrodedMetal" and d.Parent ~= town and d:IsA("MeshPart") then
		local s = town:FindFirstChild("Hotel__CorrodedMetal") :: MeshPart
		if s and d.MeshId ~= s.MeshId then
			local parent = d.Parent
			d:Destroy()
			s:Clone().Parent = parent
		end
	end
end
local P = WORLD.Regions.ResidentialDistrict
local hotel, H = P.Architecture.Town.Buildings.Hotel, P.GameplayHooks
local c = hotel:GetPivot()
local FL, TOP = 12.15, 20.1 -- пол и потолок второго этажа от основания дома
-- сетки дома: проём в плите и выбитое окно
for _, src in town:GetChildren() do
	local mat = src.Name:match("^Hotel__(%w+)$")
	local old = mat and mat ~= "Metal" and hotel:FindFirstChild(mat)
	if old and old:IsA("MeshPart") then
		local n = src:Clone() :: MeshPart
		n.Name, n.Material, n.Color, n.Transparency, n.Reflectance, n.CastShadow = old.Name, old.Material, old.Color, old.Transparency, old.Reflectance, old.CastShadow
		n.CFrame = c * CF((src :: MeshPart).Position) * CFrame.Angles(0, math.pi, 0)
		old:Destroy()
		n.Parent = hotel
	end
end
-- сплошной блок дома и тёмная сердцевина: второй этаж вынут
for _, d in hotel:GetChildren() do
	if d:IsA("BasePart") and (d.Name == "DarkCore" or d.Name == "Solid" and d.Size.Y > 60) then d:Destroy() end
end
local old = hotel:FindFirstChild("Floor2")
if old then old:Destroy() end
local g = Instance.new("Model")
g.Name = "Floor2"
g.Parent = hotel
local function box(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, mat: Enum.Material, color: Color3, solid: boolean?): Part
	return part(g, c * CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V3(x1 - x0, y1 - y0, z1 - z0), mat, color, solid)
end
local function solid(x0, x1, y0, y1, z0, z1)
	local p = box(x0, x1, y0, y1, z0, z1, M.Concrete, C(120, 120, 114), true)
	p.Name, p.Transparency, p.CastShadow = "Solid", 1, false
end
local function dark(x0, x1, y0, y1, z0, z1)
	box(x0, x1, y0, y1, z0, z1, M.SmoothPlastic, C(8, 9, 10), false).Name = "DarkCore"
end
solid(-36, 36, 20.4, 82, -12, 12) dark(-34.5, 34.5, 20.6, 80, -10.2, 10.2)
solid(14.9, 36, FL, 20.4, -12, 12) dark(15.2, 34.5, FL + 0.3, 20.4, -10.2, 10.2)
solid(-28.4, -6.6, FL, 20.4, -4.7, 12) dark(-28.2, -6.8, FL + 0.3, 20.4, -4.5, 10.2)
dark(6.8, 14.7, FL + 0.3, 20.4, -4.5, 10.2) solid(6.6, 14.9, FL, 20.4, -4.7, 12)
for _, s in { { -36, -34.7, -12, 12 }, { -29.3, 36, -12, 12 }, { -34.7, -29.3, -12, -6.2 }, { -34.7, -29.3, 3.5, 12 } } do solid(s[1], s[2], 11.05, FL, s[3], s[4]) end
-- стекло держит, кроме выбитого окна номера 26
solid(-36, 14.9, FL, 20.4, -12, -11.5) solid(-36, -28.4, FL, 20.4, 11.5, 12) solid(-6.6, 0.6, FL, 20.4, 11.5, 12) solid(5.4, 6.6, FL, 20.4, 11.5, 12) solid(-36, -35.3, FL, 20.4, -12, 12)
solid(0.6, 5.4, FL, FL + 1.3, 11.5, 12) solid(0.6, 5.4, 18.9, 20.4, 11.5, 12)

-- отделка
local OIL, PALE, PAPER, WOOD = C(92, 108, 92), C(158, 154, 138), C(150, 132, 100), C(94, 68, 48)
box(-34.9, 14.7, FL, FL + 0.08, -11, -6.2, M.Fabric, C(98, 46, 40), true) box(-29.2, 14.7, FL, FL + 0.08, -6.2, -5, M.Fabric, C(98, 46, 40), true)
box(-6.3, 6.3, FL, FL + 0.08, -5, 11.2, M.WoodPlanks, C(112, 84, 58), true)
box(-35, 14.8, TOP, TOP + 0.25, -11.4, 11.4, M.Plaster, C(150, 148, 138), true)
local TALL = TOP - FL
local back = {}
for i = 0, 7 do table.insert(back, { 2 + 6 * i, 1.25, 4.8, 5.6 }) end
wall(g, c * CF(-35, FL, -11.1), 49.8, TALL, back, PALE)
wall(g, c * CF(-35, FL, 11.1), 6.4, TALL, { { 2, 1.25, 4.8, 5.6 } }, PALE)
wall(g, c * CF(-34.95, FL, 11.1) * yaw(90), 22.2, TALL, {}, PALE)
wall(g, c * CF(-28.7, FL, 11.1) * yaw(90), 16.3, TALL, {}, PALE)
wall(g, c * CF(14.6, FL, -5) * yaw(90), 6.2, TALL, {}, PALE)
wall(g, c * CF(-6.6, FL, 11.1), 13.2, TALL, { { 3.6, 1.25, 4.8, 5.6 }, { 9.6, 1.25, 4.8, 5.6 } }, PAPER)
wall(g, c * CF(-6.4, FL, 11.1) * yaw(90), 16.2, TALL, {}, PAPER)
wall(g, c * CF(6.4, FL, 11.1) * yaw(90), 16.2, TALL, {}, PAPER)
wall(g, c * CF(-28.7, FL, -5), 43.4, TALL, { { 4.7, 0, 4, 7.4 }, { 14.7, 0, 4, 7.4 }, { 25.7, 0, 4, 7.4 }, { 38.7, 0, 4, 7.4 } }, PALE)
-- масляная панель и плинтус в коридоре, между дверями
for _, q in { { -28.4, -26.2 }, { -21.8, -16.2 }, { -11.8, -5.2 }, { -0.8, 7.8 }, { 12.2, 14.3 } } do
	box(q[1], q[2], FL + 0.08, FL + 3.6, -5.38, -5.28, M.Plaster, OIL, false)
	box(q[1], q[2], FL + 0.08, FL + 0.5, -5.44, -5.28, M.WoodPlanks, WOOD, false)
end
-- двери: закрытые и одна открытая
local function leaf(x: number, turn: number, num: string)
	for _, s in { -1, 1 } do part(g, c * CF(x + s * 2.05, FL + 3.75, -5), V3(0.3, 7.5, 0.8), M.WoodPlanks, WOOD, false) end
	part(g, c * CF(x, FL + 7.45, -5), V3(4.4, 0.3, 0.8), M.WoodPlanks, WOOD, false)
	local h = c * CF(x - 1.9, FL + 0.1, -5) * yaw(turn)
	part(g, h * CF(1.88, 3.6, 0), V3(3.76, 7.2, 0.26), M.WoodPlanks, C(118, 88, 60), true)
	for _, y in { 1.9, 5.2 } do part(g, h * CF(1.88, y, -0.15), V3(2.7, 2.5, 0.08), M.WoodPlanks, C(100, 74, 50), false) end
	part(g, h * CF(3.4, 3.5, -0.3), V3(0.5, 0.14, 0.3), M.Metal, C(150, 132, 84), false)
	plate(g, num, h * CF(1.88, 6.75, -0.2) * yaw(180), 0.9, 0.55, C(70, 60, 44), C(226, 206, 150))
end
leaf(-24, 0, "22") leaf(-14, 0, "24") leaf(-3, -84, "26") leaf(10, 0, "28")
plate(g, "22 – 28", c * CF(-30.6, FL + 5.6, -10.76), 3.2, 1, C(70, 60, 44), C(226, 206, 150))
place(g, "HotelStair", c, { tint = { Concrete = C(140, 138, 128), CorrodedMetal = C(96, 74, 58) } })

-- номер 26
local R = FL + 0.08
furn(g, "Bed", c * CF(-4.5, R, 7))
furn(g, "Mattress", c * CF(-4.5, R + 1.15, 7), { solid = false, scale = 0.9 })
put(g, "Bookcase", c * CF(3.6, R, -3.8))
local desk = furn(g, "Desk", c * CF(4.6, R, 2) * yaw(-90))
put(g, "Chair", c * CF(1.8, R, 2.2) * yaw(70))
local lo, size = desk:GetBoundingBox()
local TABLE = (lo.Position.Y + size.Y / 2) - c.Position.Y
place(g, "VentNiche", c * CF(-6.08, R, 0) * yaw(90))
local glow = part(g, c * CF(4.4, R + 4.4, 4.4), V3(0.2, 0.2, 0.2), M.SmoothPlastic, WARM, false)
glow.Transparency = 1
light(glow, WARM, 2.4, 24)
furn(g, "Can", c * CF(0.4, R, 9.6), { solid = false }) furn(g, "Papers", c * CF(-0.6, R, 3.4) * yaw(40), { solid = false })
furn(g, "Mattress", c * CF(-24.5, FL + 0.08, -9.2) * yaw(90), { solid = false })
furn(g, "Rubble", c * CF(11.4, FL + 0.08, -9), { solid = false, scale = 0.6 }) furn(g, "Can", c * CF(-9, FL + 0.08, -10), { solid = false })
put(g, "PaperSpill", c * CF(-18, FL + 0.08, -8) * yaw(60)) put(g, "PaperSpill", c * CF(5, FL + 0.08, -8.4) * yaw(150))
-- записки над столом: ход его мысли
local INK, SHEET = C(44, 38, 34), C(204, 194, 164)
for _, q in {
	{ "СТАНЦИЯ, ТРИ ХОДА", 2.2, 5.9, 3.6, 1.1, 2 }, { "ЭТО КАРТИНКА", -0.6, 5.7, 1.9, 0.9, -5 }, { "ДВЕРЬ ЗА ЩИТОВОЙ", 4.8, 5.6, 2, 1, 4 },
	{ "СЕМЬ + ОДИН ПУСТОЙ", 3.2, 4.4, 2, 1, -3 }, { "НЕ ПРОСИ. СПРОСИ", 0.6, 4.4, 1.9, 0.9, 6 },
} do
	local p = plate(g, q[1] :: string, c * CF(6.05, R + (q[3] :: number), q[2] :: number) * yaw(-90) * CFrame.Angles(0, 0, math.rad(q[6] :: number)), q[4] :: number, q[5] :: number, SHEET, INK)
	p.Material = M.Fabric
end
for _, q in { { 2.2, 6.36, -0.6, 6.06 }, { 2.2, 6.36, 4.8, 6 }, { 4.8, 6, 3.2, 4.8 } } do
	rod(g, (c * CF(5.95, R + q[2], q[1])).Position, (c * CF(5.95, R + q[4], q[3])).Position, 0.05, M.Fabric, C(156, 34, 28))
end
cage(g, c.X - 28.4, c.Y + FL + 6, c.Z + 7, -90, WARM, 1.1, 20) -- над лестницей
cage(g, c.X + 1.2, c.Y + FL + 6, c.Z - 5.32, 180, WARM, 1.2, 24) -- у двери 26

-- метки
local ID = "residential_district"
local function hide(q: Instance)
	for _, d in q:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
	end
end
place(g, "TapeDeck", c * CF(4.5, TABLE, 1.4) * yaw(-90)) furn(g, "Lantern", c * CF(4.7, TABLE, 4), { solid = false })
hide(copy(H, "Quest_swamp_eco_beacon", "Quest_hotel_tape", c * CF(4.2, TABLE + 0.7, 1.4), { ObjectiveId = "find_hotel_room", RegionId = ID, QuestId = "main_polissya", DisplayName = "Магнитофон", InteractionText = "Включить запись" }))
local q = copy(H, "Quest_swamp_eco_beacon", "Quest_hotel_decoder", c * CF(-5, R + 0.9, 0), { ObjectiveId = "take_strelok_decoder", RegionId = ID, QuestId = "main_polissya", DisplayName = "Прибор Стрелка", InteractionText = "Достать прибор", Takeaway = true })
hide(q)
place(q, "DecoderCase", c * CF(-5.3, R, 0) * yaw(90), { scale = 0.85 })
copy(H, "Loot_prip_lobby_01", "Loot_prip_hotel_02", c * CF(12.6, FL + 0.08, -7), { ContainerId = "prip_hotel_02", DisplayName = "Забытый багаж" })
local sh = H.Shelter_Hotel
sh.Size, sh.CFrame = V3(70, 19.4, 22), c * CF(0, 10.7, 0)
local function squad(hooks: Instance, name: string, region: string, at: CFrame, count: number, after: string)
	mark(hooks, "Zone_NpcSpawn", "NpcSpawn_" .. name, at, V3(2, 1, 2), {
		SpawnId = name, RegionId = region, Faction = "Choir", NpcArchetype = "military_patrol", Count = count, PatrolRadius = 8, PatrolRouteId = "",
		RespawnSeconds = 900, DangerTier = 4, WakeAfter = after, Assault = true, Garrison = name,
	})
end
squad(H, "hotel_raid", ID, CF(330, ground(330, -1180) + 2, -1180), 3, "take_strelok_decoder")
squad(WORLD.Regions.CentralZone.GameplayHooks, "npp_gate", "central_zone", CF(0, 18, -1433), 3, "reach_reactor_core")
return ("Гостиница: деталей %d, стол %.2f"):format(#g:GetDescendants(), TABLE)
