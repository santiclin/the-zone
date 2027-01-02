-- ART:lake
-- «Озеро помнит»: щит и люк в насосной «Янтаря», затопленный колодец под ней: мастерская, тоннель с пси-полем,
-- насосный зал, где сидит Призрак. Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после yantar.luau. Можно повторять.
-- Щит, люк и журнал наверху переставляет в новую насосную yantar_camp.luau: после этого скрипта запустить его снова.
local Y = -74.2
newRegion("YantarWell", "yantar_well", "Колодец «Янтаря»", 3, -668, -584, 180, 308, Y - 4, Y + 22)
local g = clean("YantarWell")
local rng = Random.new(12)
local STEEL = { Metal = C(104, 116, 108) }
local SILT = C(46, 50, 36)
local D = { door(-636, 284, "z", "steel"), door(-636, 272, "z", "frame"), door(-636, 228, "z", "gate"), door(-608, 206, "x", "steel") }
for _, d in D do doorway(g, d, Y) end

-- мастерская группы Круглова: здесь собирали шлем
local e = room(g, Y, D, -650, 284, -622, 306, 11, "concrete", { name = "Workshop" })
put(g, "LabBench", CF(-645, Y, 294) * yaw(90)); put(g, "Scope", CF(-645.4, Y + 3.1, 291.6) * yaw(90)); furn(g, "Papers", CF(-644.8, Y + 3.12, 296.6) * yaw(20), { solid = false }); put(g, "Chair", CF(-641.6, Y, 294) * yaw(-96))
furn(g, "Bed", CF(-625, Y, 297)); furn(g, "Bed", CF(-625, Y, 289.6)); furn(g, "Lantern", CF(-628.6, Y, 293), { solid = false }); furn(g, "Can", CF(-629, Y, 296), { solid = false })
furn(g, "Locker", CF(-648, Y, 301.6) * yaw(90)); put(g, "Shelving", CF(-630, Y, 303.8) * yaw(180), { tint = STEEL }); prop(g, "ArmyCrate", CF(-647, Y, 287) * yaw(8), C(92, 98, 76)); put(g, "Fusebox", CF(-629, Y + 1.8, 285) )
put(g, "Blackboard", CF(-643.5, Y + 4, 285))
plate(g, "БЕЗ ШЛЕМА НЕ ХОДИТЬ", CF(-636, Y + 9.6, 284.9), 6, 1, C(150, 40, 32), C(226, 216, 190))
bulb(g, -637, Y + 11, 295, 2.4, WARM, 1.6, 28)
litter(g, e, rng, { paper = 4, puddle = 4, rubble = 1, liquid = SILT })
local k = room(g, Y, D, -642, 272, -630, 284, 10, "steel", { name = "Lock", noPipe = true })
cage(g, -641.1, Y + 7.2, 278, 90, RED, 1.2, 18); litter(g, k, rng, { puddle = 2, liquid = SILT })

-- тоннель: вода ушла недавно, вдоль стен провода
local t = room(g, Y, D, -642, 228, -630, 272, 10, "concrete", { name = "Tunnel" })
for i, z in { 266, 250, 234 } do cage(g, -630.9, Y + 7.4, z, -90, if i == 2 then RED else TEAL, 1, 18) end
for i = 0, 2 do rod(g, V3(-641 + i * 0.5, Y + 0.25 + i * 0.1, 228), V3(-641 + i * 0.5, Y + 0.25 + i * 0.1, 272), 0.3, M.Rubber, C(36, 36, 34)) end
body(g, "NPCModels", "Drifter_Gasmask", CF(-639, Y + 0.9, 256) * CFrame.Angles(-math.pi / 2, 0, 0.5))
litter(g, t, rng, { puddle = 6, rubble = 3, paper = 1, liquid = SILT })

-- насосный зал
local h = room(g, Y, D, -664, 184, -608, 228, 16, "tile", { name = "PumpHall" })
for i, x in { -652, -638 } do
	put(g, "Pump", CF(x, Y, 206) * yaw(90), { scale = 1.5 })
	rod(g, V3(x, Y + 3, 211), V3(x, Y + 3, 219), 1.8, M.CorrodedMetal, C(112, 88, 70), true)
	rod(g, V3(x, Y + 3, 219), V3(x, Y + 16, 219), 1.8, M.CorrodedMetal, C(112, 88, 70), true)
	rod(g, V3(x, Y + 3, 201), V3(x, Y + 3, 184.6), 1.8, M.CorrodedMetal, C(112, 88, 70), true)
	if i == 1 then cage(g, x, Y + 11, 184.9, 0, ORANGE, 1.2, 24) end
end
put(g, "Console", CF(-622, Y, 225) * yaw(180)); put(g, "Mainframe", CF(-612, Y, 225.4) * yaw(180)); put(g, "Files", CF(-660, Y, 225.6) * yaw(180), { tint = STEEL }); put(g, "Gurney", CF(-618, Y, 214) * yaw(28))
prop(g, "Barrel", CF(-661, Y, 187), C(98, 92, 74)); prop(g, "Barrel", CF(-658.4, Y, 186.4), C(112, 104, 60)); prop(g, "WoodCrate", CF(-660.6, Y, 214) * yaw(12)); furn(g, "Sandbags", CF(-626, Y, 197) * yaw(8))
tube(g, -645, Y + 16, 212, COLD, 1.4, 32); tube(g, -622, Y + 16, 208, TEAL, 1.1, 30, 90); tube(g, -654, Y + 16, 194, COLD, 0.6, 20, 0, true)
plate(g, "ДРЕНАЖ № 2", CF(-636, Y + 11.4, 227.1) * yaw(180), 6, 1.1)
litter(g, h, rng, { puddle = 8, rubble = 4, shard = 24, paper = 3, liquid = SILT })

-- Призрак: сидит у стены под лампой, рядом диктофон. Сустав за суставом от таза, потом всё неподвижно.
local function seated(parent: Instance, look: string, floor: CFrame): Model
	local src = (ASSETS :: any).NPCModels[look] :: any
	local pose = { -- наклон вперёд, в сторону, вокруг
		Root = { 14, 0, 0 }, Waist = { -10, 0, 4 }, Neck = { -34, 0, 10 },
		LeftHip = { 74, 0, 8 }, RightHip = { 116, 0, -6 }, LeftKnee = { -4, 0, 0 }, RightKnee = { -98, 0, 0 },
		LeftShoulder = { 14, 0, 44 }, RightShoulder = { 40, 0, -56 }, LeftElbow = { 20, 0, 0 }, RightElbow = { 34, 0, 0 },
	}
	local CHAIN = {
		{ "Root", "HumanoidRootPart", "LowerTorso", "RootRigAttachment" }, { "Waist", "LowerTorso", "UpperTorso", "WaistRigAttachment" }, { "Neck", "UpperTorso", "Head", "NeckRigAttachment" },
		{ "LeftHip", "LowerTorso", "LeftUpperLeg", "LeftHipRigAttachment" }, { "LeftKnee", "LeftUpperLeg", "LeftLowerLeg", "LeftKneeRigAttachment" }, { "LeftAnkle", "LeftLowerLeg", "LeftFoot", "LeftAnkleRigAttachment" },
		{ "RightHip", "LowerTorso", "RightUpperLeg", "RightHipRigAttachment" }, { "RightKnee", "RightUpperLeg", "RightLowerLeg", "RightKneeRigAttachment" }, { "RightAnkle", "RightLowerLeg", "RightFoot", "RightAnkleRigAttachment" },
		{ "LeftShoulder", "UpperTorso", "LeftUpperArm", "LeftShoulderRigAttachment" }, { "LeftElbow", "LeftUpperArm", "LeftLowerArm", "LeftElbowRigAttachment" }, { "LeftWrist", "LeftLowerArm", "LeftHand", "LeftWristRigAttachment" },
		{ "RightShoulder", "UpperTorso", "RightUpperArm", "RightShoulderRigAttachment" }, { "RightElbow", "RightUpperArm", "RightLowerArm", "RightElbowRigAttachment" }, { "RightWrist", "RightLowerArm", "RightHand", "RightWristRigAttachment" },
	}
	local m = src:Clone()
	m.Name = "Ghost"
	local gear: { [BasePart]: CFrame } = {} -- капюшон и прочее держатся за голову или грудь
	for _, d in m:GetDescendants() do
		if d:IsA("WeldConstraint") and d.Part0 and d.Part1 then
			local a, b = d.Part0, d.Part1
			if b.Parent == m then a, b = b, a end
			if b.Parent ~= m then
				gear[b] = a.CFrame:ToObjectSpace(b.CFrame)
				b:SetAttribute("On", a.Name)
			end
		end
	end
	local function socket(p: any, name: string): CFrame -- часть суставов висит на костях внутри детали
		return p.CFrame:ToObjectSpace(p:FindFirstChild(name, true).WorldCFrame)
	end
	local list = {}
	for i, q in CHAIN do list[i] = { m[q[2]], m[q[3]], socket(m[q[2]], q[4]), socket(m[q[3]], q[4]), pose[q[1]] or { 0, 0, 0 } } end
	m.HumanoidRootPart.CFrame = floor
	for _, q in list do
		local r = q[5]
		q[2].CFrame = q[1].CFrame * q[3] * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3])) * q[4]:Inverse()
	end
	for b, rel in gear do b.CFrame = m[b:GetAttribute("On")].CFrame * rel end
	local low = math.huge
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, false
			if d.Transparency < 1 then
				local c, s = d.CFrame, d.Size / 2
				low = math.min(low, c.Y - math.abs(c.RightVector.Y) * s.X - math.abs(c.UpVector.Y) * s.Y - math.abs(c.LookVector.Y) * s.Z)
			end
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("Constraint") or d:IsA("WeldConstraint") or d:IsA("NoCollisionConstraint") or d:IsA("Humanoid") or d:IsA("FaceControls") then d:Destroy() end
	end
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CFrame += V3(0, floor.Y - low, 0) end end
	m.HumanoidRootPart:Destroy()
	m.Parent = parent
	return m
end
seated(g, "Drifter_Grey", CF(-645, Y, 186.4) * yaw(180))
cage(g, -645, Y + 7.4, 184.9, 0, WARM, 1.6, 20)
prop(g, "Backpack", CF(-641.8, Y, 186) * yaw(200)); furn(g, "Lantern", CF(-648.4, Y, 187), { solid = false })

-- склад
local s = room(g, Y, D, -608, 196, -588, 216, 10, "dark", { name = "Store" })
put(g, "Shelving", CF(-598, Y, 198), { tint = STEEL }); put(g, "Shelving", CF(-598, Y, 214) * yaw(180), { tint = STEEL }); prop(g, "Barrel", CF(-604, Y, 213), C(96, 74, 58)); bulb(g, -598, Y + 10, 206, 2.4, ORANGE, 1.1, 20); litter(g, s, rng, { puddle = 2, rubble = 2, liquid = SILT })

local G = hooks("YantarWell")
hatch(G, "Portal_WellToYantar", CF(-634, Y + 0.9, 299), { PortalId = "portal_well_yantar_exit", TargetPortalId = "portal_yantar_well_entry", RegionId = "yantar_well", InteractionText = "Подняться в насосную", DisplayName = "Выход в насосную", RequiresKeyId = "" })
for i, z in { 260, 241 } do
	copy(G, "Anomaly_prip_psi_01", "Anomaly_well_psi_0" .. i, CF(-636, Y + 2.2, z), { AnomalyId = "well_psi_0" .. i, RegionId = "yantar_well", Radius = 12, Damage = 32, ArtifactSpawnChance = 0, ArtifactTier = 3 })
end
for i, q in { { -624, 216, 1 }, { -656, 216, 1 }, { -632, 192, 1 } } do
	mark(G, "Zone_NpcSpawn", "NpcSpawn_WellLost" .. i, CF(q[1], Y + 2, q[2]), V3(2, 1, 2), { SpawnId = "well_lost_0" .. i, RegionId = "yantar_well", Faction = "Mutants", NpcArchetype = "zombie", Count = q[3], PatrolRadius = 8, PatrolRouteId = "", RespawnSeconds = 900, DangerTier = 3 })
end
local function hide(q: Instance) -- у образца свой вид, здесь показана вещь с карты
	for _, d in q:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
	end
end
-- шлем на верстаке: каска, медная сетка и катушки
local helm = copy(G, "Quest_swamp_eco_beacon", "Quest_psi_helmet", CF(-645, Y + 4.1, 294), { ObjectiveId = "take_psi_helmet", RegionId = "yantar_well", QuestId = "main_lake", DisplayName = "Пси-шлем", InteractionText = "Забрать шлем" })
hide(helm)
do
	local at = CF(-645, Y + 3.1, 294) * yaw(100)
	local COPPER = C(176, 108, 62)
	local dome = part(helm, at * CF(0, 0.62, 0), V3(1.5, 1.3, 1.7), M.Metal, C(92, 98, 88), false)
	local mesh = Instance.new("SpecialMesh"); mesh.MeshType = Enum.MeshType.Sphere; mesh.Parent = dome
	for i = -1, 1 do rod(helm, (at * CF(i * 0.45, 0.35, -0.8)).Position, (at * CF(i * 0.3, 1.24, 0.1)).Position, 0.08, M.Metal, COPPER) end
	for _, side in { -1, 1 } do rod(helm, (at * CF(side * 0.66, 0.5, 0.1)).Position, (at * CF(side * 0.98, 0.5, 0.1)).Position, 0.62, M.Metal, COPPER) end
	rod(helm, (at * CF(-0.78, 0.8, 0.1)).Position, (at * CF(0.78, 0.8, 0.1)).Position, 0.1, M.Metal, COPPER)
	rod(helm, (at * CF(0, 0.4, 0.8)).Position, (at * CF(0.4, 0.06, 1.7)).Position, 0.12, M.Rubber, C(34, 34, 32))
end
local rec = copy(G, "Quest_ural_pda", "Quest_ghost_record", CF(-643.2, Y + 0.3, 188.2) * yaw(20), { ObjectiveId = "find_ghost_record", RegionId = "yantar_well", QuestId = "main_lake", DisplayName = "Диктофон Призрака", InteractionText = "Прослушать запись" })
copy(G, "Loot_swamp_hut_01", "Loot_well_store", CF(-591, Y, 206) * yaw(-90), { ContainerId = "yantar_well_01", RegionId = "yantar_well", Tier = 3, LootTable = "lab_classified", DisplayName = "Шкаф насосной" })

-- насосная наверху: щит слева от ворот, люк в полу
local YR = WORLD.Regions.Yantar
local ph = CF(-636, 10.4, 270)
local U = fresh(YR.Architecture, "WellHead")
local box = ph * CF(-10.15, 0.8, -3) * yaw(90) -- перед распределительного шкафа, что стоит у стены
for i = -1, 1 do
	local lamp = part(U, box * CF(i * 1.6, 6.1, 0.1), V3(0.3, 0.3, 0.14), M.Neon, if i == 1 then ACID else RED, false)
	lamp.CastShadow = false
end
rod(U, (box * CF(0, 2.6, 0.1)).Position, (box * CF(0, 2.6, 0.5)).Position, 0.7, M.Metal, C(60, 62, 58)); rod(U, (box * CF(0, 2.6, 0.5)).Position, (box * CF(0, 3.7, 0.9)).Position, 0.24, M.Metal, C(170, 52, 40))
plate(U, "НАСОС", box * CF(0, 6.8, 0.06), 2.6, 0.7, C(64, 74, 62), C(220, 212, 180)); cage(U, -647.8, 19.4, 267, 90, ORANGE, 1.1, 18)
hide(copy(YR.GameplayHooks, "Quest_swamp_eco_beacon", "Quest_yantar_pump", box * CF(0, 3.2, 0.7), { ObjectiveId = "start_yantar_pump", RegionId = "yantar", QuestId = "main_lake", DisplayName = "Щит насосной", InteractionText = "Запустить насос" }))
hatch(YR.GameplayHooks, "Portal_YantarToWell", ph * CF(-4.4, 1, -4.2), { PortalId = "portal_yantar_well_entry", TargetPortalId = "portal_well_yantar_exit", RegionId = "yantar", InteractionText = "Спуститься в колодец", DisplayName = "Колодец насосной", RequiresKeyId = "", RequiresObjective = "start_yantar_pump", LockedText = "Под люком стоит вода. Насос не работает, щит у стены слева от ворот" })
return ("Колодец: деталей %d, диктофон %s"):format(#g:GetDescendants(), tostring((rec :: any):GetPivot().Position))
