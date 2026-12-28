-- ART:doctor
-- «Болотный лекарь»: лодка у причала «Затона», дом Доктора на восточном берегу, две лодочные точки, рейд Хора.
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после zaton.luau. Можно повторять.
local ID = "zaton"
local Z = WORLD.Regions.Zaton
local G, H = fresh(Z.Architecture, "DoctorHouse"), fresh(Z.GameplayHooks, "Doctor")
local rng = Random.new(77)
local VK = ASSETS.PropMeshes.Village
local GREY = C(170, 166, 156)
local PAD = 8.7
local CX, CZ = 658, -1430
-- 1. Площадка под дом: ровная, к склону сходит плавно
sculpt(628, 690, -1464, -1396, function(x, z, was)
	local d = math.max(math.abs(x - CX) - 13, math.abs(z - CZ) - 17, 0)
	local t = 1 - math.clamp(d / 11, 0, 1)
	t = t * t * (3 - 2 * t)
	return was + (PAD - was) * t, if math.abs(x - CX) < 9 and math.abs(z - CZ) < 13 then M.Rock elseif d < 3 then M.Ground else nil -- под полом трава не растёт
end, function(x, z) return math.max(math.abs(x - CX) - 15, math.abs(z - CZ) - 18) > 0 end)
paint({ V3(640, 0, -1430), V3(646, 0, -1430) }, 6, M.Ground)
-- трава на карте не ловится запросами, поэтому на площадке убирается перебором
for _, m in Z.Architecture:GetDescendants() do
	if m:IsA("Model") and ASSETS.Vegetation:FindFirstChild(m.Name) then
		local p = m:GetPivot().Position
		if math.abs(p.X - CX) < 16 and math.abs(p.Z - CZ) < 17 then m:Destroy() end
	end
end
task.wait(1)

local house = CF(CX, PAD, CZ) * yaw(-90) -- фасад к воде
local F = 1.1
place(G, "HutWhole", house, { far = true, see = true, tint = { Wood = C(96, 96, 88), Plaster = C(166, 160, 138), Metal = C(98, 104, 88), WoodPlanks = C(98, 84, 68), Slate = C(34, 31, 29) } })
local function yard(id: string, cf: CFrame, stops: { { number } }?)
	local m = Instance.new("Model")
	m.Name = id
	for _, p in VK[id]:GetChildren() do
		local c = p:Clone()
		c.CFrame = cf * CF(p.Position)
		c.CastShadow = c.Size.Magnitude > 2.4
		local sa = c:FindFirstChildOfClass("SurfaceAppearance")
		if sa then sa.Color = GREY end
		c.Parent = m
	end
	for _, b in stops or {} do
		local p = part(m, cf * CF(b[1], b[2], b[3]), V3(b[4], b[5], b[6]), M.Wood, C(100, 90, 80), true)
		p.Name, p.Transparency, p.CastShadow = "Solid", 1, false
	end
	m.WorldPivot = cf
	m.Parent = G
end
local function lie(x: number, z: number, deg: number): CFrame return CF(x, ground(x, z), z) * yaw(deg) end

-- 2. Внутри: стол под лампой, аптека, койка для больных
furn(G, "Bed", house * CF(9.4, F, -5) * yaw(90))
furn(G, "Desk", house * CF(4.6, F, -1.4))
furn(G, "Bandage", house * CF(3.4, F + 3.18, -1.2) * yaw(20), { solid = false }); furn(G, "Pills", house * CF(5.9, F + 3.18, -1.7), { solid = false }); put(G, "Microscope", house * CF(6.3, F + 3.16, -0.9) * yaw(200)); prop(G, "Medkit", house * CF(4.4, F + 3.18, -2.1) * yaw(12))
put(G, "Chair", house * CF(4.6, F, 2) * yaw(0)); put(G, "MedCabinet", house * CF(3.5, F, -7.6)); put(G, "Shelving", house * CF(-3.4, F, -7.4)); put(G, "Bookcase", house * CF(-11.2, F, 4.6) * yaw(90)); put(G, "Gurney", house * CF(10, F, 3.4))
yard("Stool", house * CF(-4.6, F, 1.6)); furn(G, "Can", house * CF(-4.6, F + 1.8, 1.6), { solid = false }); furn(G, "Log", house * CF(-7.6, F, 1.2) * yaw(8), { scale = 0.45, solid = false })
do
	local l = (house * CF(4.6, F + 9, -0.8)).Position
	bulb(G, l.X, l.Y, l.Z, 2.2, WARM, 2.2, 24)
	local s = (house * CF(-8, F + 4.5, 0.4)).Position
	local glow = part(G, CF(s), V3(0.2, 0.2, 0.2), M.Neon, ORANGE, false)
	glow.Transparency, glow.CastShadow = 1, false
	light(glow, ORANGE, 1, 14)
end

-- 3. Двор: дрова, бельё, забор, костёр на берегу, мостки
yard("Woodpile", house * CF(-13.4, 0, -3) * yaw(90), { { 0, 1.9, -1.05, 6.6, 3.8, 2.1 } })
yard("Washing", lie(651, -1409.5, 80), { { -4.55, 3, 0, 0.4, 6, 0.4 }, { 4.55, 3, 0, 0.4, 6, 0.4 } })
yard("Outhouse", lie(671.5, -1412, 250), { { 0, 3.8, -1.95, 3.9, 7.6, 0.2 }, { -1.95, 3.8, 0, 0.2, 7.6, 3.9 }, { 1.95, 3.8, 0, 0.2, 7.6, 3.9 } })
for i, q in { { 647, -1448, 90 }, { 655, -1449, 90 }, { 663, -1448.6, 90 } } do
	yard(if i == 2 then "PicketOld" else "Picket", lie(q[1], q[2], 0) * CF(0, -0.15, 0) * CFrame.Angles(rng:NextNumber(-0.08, 0.12), 0, 0), { { 0, 1.9, 0, 7.4, 3.8, 0.35 } })
end
copy(H, "Campfire_Zaton", "Campfire_Doctor", lie(642.6, -1420, 0), { CampfireId = "cf_doctor", RegionId = ID, IsLit = true, WarmthRadius = 16 })
furn(G, "Log", lie(646.8, -1418, 80)); furn(G, "Log", lie(641, -1414.6, 14))
mark(H, "Zone_PlayerSpawn", "PlayerSpawn_Doctor", lie(646, -1424, 0) + V3(0, 3, 0), V3(4, 1, 4), { SpawnId = "zaton_doctor_01", RegionId = ID, IsDefault = false, FacingYaw = 90 })
do -- фонарь на столбе: его видно с того берега
	local b = lie(639.4, -1434.6, 0)
	part(G, b * CF(0, 4.6, 0), V3(0.5, 10.4, 0.5), M.Wood, C(86, 74, 60), true)
	part(G, b * CF(0.9, 9.2, 0), V3(2, 0.3, 0.3), M.Wood, C(86, 74, 60), false)
	local lamp = furn(G, "Lantern", b * CF(1.6, 7.4, 0), { solid = false, scale = 1.3 })
	local glow = part(lamp, b * CF(1.6, 8.1, 0), V3(0.36, 0.5, 0.36), M.Neon, WARM, false)
	light(glow, WARM, 2.4, 34)
end

-- 4. Лодки: одна на привязи у причала, вторая вытащена на берег
furn(G, "Boat", CF(364, 7.4, -1465) * yaw(90), { scale = 1.1 })
rod(G, V3(370.4, 8.8, -1465.4), V3(369.4, 10, -1469), 0.16, M.Fabric, C(150, 132, 96))
part(G, CF(369.4, 10.2, -1469.4), V3(0.7, 1.8, 0.7), M.Wood, C(82, 70, 56), true)
furn(G, "Lantern", CF(366.4, 8.3, -1465), { solid = false }); furn(G, "Papers", CF(361.6, 8.7, -1465) * yaw(70), { solid = false, scale = 0.7 })
furn(G, "Boat", CF(635.4, 7.2, -1440) * yaw(74) * CFrame.Angles(0.05, 0, 0.06), { scale = 1.1 })
local function hide(q: Instance)
	for _, d in q:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
	end
end
hide(copy(H, "Quest_swamp_eco_beacon", "Quest_doctor_boat", CF(362.6, 9.8, -1465.6), { ObjectiveId = "find_doctor_boat", RegionId = ID, QuestId = "main_doctor", DisplayName = "Лодка Доктора", InteractionText = "Осмотреть лодку" }))
hide(copy(H, "Quest_swamp_eco_beacon", "Quest_doctor_exam", house * CF(4.6, F + 3.6, -0.6), { ObjectiveId = "doctor_exam", RegionId = ID, QuestId = "main_doctor", DisplayName = "Стол Доктора", InteractionText = "Сесть и показать руку" }))
mark(H, "Zone_Portal", "Portal_BoatToDoctor", CF(367.6, 10.8, -1470.4), V3(2, 2, 2), { PortalId = "portal_boat_pier", TargetPortalId = "portal_boat_doctor", RegionId = ID, DisplayName = "Лодка Доктора", InteractionText = "Переплыть озеро", RequiresKeyId = "", RequiresObjective = "find_doctor_boat", LockedText = "Чужая лодка. Сначала осмотрите её" })
mark(H, "Zone_Portal", "Portal_BoatToPier", CF(641, ground(641, -1438) + 2, -1438), V3(2, 2, 2), { PortalId = "portal_boat_doctor", TargetPortalId = "portal_boat_pier", RegionId = ID, DisplayName = "Лодка Доктора", InteractionText = "Вернуться к «Скадовску»", RequiresKeyId = "" })
mark(H, "Zone_BlowoutShelter", "Shelter_Doctor", house * CF(0, 5.6, 0), V3(25, 9.4, 17), { ShelterId = "shelter_doctor", RegionId = ID, DisplayName = "Дом Доктора" })

-- 5. Доктор и те, кто пришёл следом
local function person(parent: Instance, look: string, name: string, cf: CFrame, attrs: { [string]: any }): Model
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
	for k, v in attrs do m:SetAttribute(k, v) end
	m.Parent = parent
	m:AddTag("Zone_Actor")
	return m
end
local HOST = "QuestGiver_giver_doctor"
person(H, "Drifter_Raincoat", HOST, house * CF(4.6, F, -3.7) * yaw(180), { GiverId = "giver_doctor", DisplayName = "Доктор", Faction = "Drifters", RegionId = ID }):AddTag("Zone_QuestGiver")
for i, q in { { 4.6, -3.7, 180, "Write", 60 }, { 3.5, -5, 0, "Think", 20 }, { -4.6, -2.6, 90, "Warm", 24 } } do
	mark(H, "Zone_ActorPost", HOST .. "_" .. i, house * CF(q[1] :: number, F + 0.1, q[2] :: number) * yaw(q[3] :: number), V3(1, 0.2, 1), { Actor = HOST, Order = i, Act = q[4], Stay = q[5] })
end
for name, q in { doctor_raid_north = { 664, -1522, 2 }, doctor_raid_south = { 664, -1340, 1 } } do
	mark(H, "Zone_NpcSpawn", "NpcSpawn_" .. name, CF(q[1], ground(q[1], q[2]) + 2, q[2]), V3(2, 1, 2), {
		SpawnId = name, RegionId = ID, Faction = "Choir", NpcArchetype = "military_patrol", Count = q[3], PatrolRadius = 12, PatrolRouteId = "",
		RespawnSeconds = 900, DangerTier = 4, WakeAfter = "doctor_exam", Assault = true, Garrison = "doctor_house",
	})
end
return ("Дом Доктора: деталей %d"):format(#G:GetDescendants())
