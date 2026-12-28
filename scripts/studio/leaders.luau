-- ART:leaders
-- Командиры: штаб Воронина («Заслон») в углу спального ангара «Перекрёстка» и лагерь Лукаша («Свобода») на поляне
-- перед Тёмной долиной. Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после crossroads.luau. Можно повторять.
local function person(parent: Instance, look: string, name: string, cf: CFrame, attrs: { [string]: any }): Model
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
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
-- полотнище на стене или на древке: лицом в +Z
local function banner(parent: Instance, cf: CFrame, w: number, h: number, back: Color3, ink: Color3, text: string)
	part(parent, cf, V3(w, h, 0.08), M.Fabric, back, false)
	part(parent, cf * CF(0, h / 2, 0), V3(w + 0.5, 0.2, 0.2), M.Wood, C(92, 76, 58), false)
	plate(parent, text, cf * CF(0, 0, 0.06), w * 0.86, h * 0.3, back, ink).Material = M.Fabric
end

-- ============================================================ Воронин
do
	local HUB = WORLD.Regions.CrossroadsHub
	local ID = "crossroads_hub"
	local A, H = fresh(HUB.Architecture, "BulwarkHQ"), fresh(HUB, "BulwarkHooks")
	local hall = CF(187, 17, -592)
	local function hi(x: number, z: number, deg: number, y: number?): CFrame return hall * CF(x, 0.5 + (y or 0), z) * yaw(deg) end
	furn(A, "Desk", hi(21.6, -6.4, -90)); den(A, "ArmyRadio", hi(21.6, -8.2, -90, 3), { solid = false }); furn(A, "Papers", hi(21.4, -5.6, -80, 3), { solid = false }); den(A, "Lamp", hi(21.8, -4.4, -60, 3), { solid = false })
	furn(A, "Sandbags", hi(15.6, -5.4, 90)); prop(A, "ArmyCrate", hi(25.4, -10.6, -84), C(74, 60, 54)); prop(A, "ArmyCrate", hi(25.2, -1.4, 6), C(74, 60, 54)); furn(A, "Lantern", hi(25.4, -10.6, 0, PROPS.ArmyCrate.Size.Y), { solid = false })
	banner(A, hi(26.9, 1.4, -90, 9), 4.4, 6.4, C(112, 30, 26), C(214, 200, 172), "ЗАСЛОН")
	cage(A, hall.X + 21, 17 + 13.4, hall.Z - 6.4, 0, WARM, 0.9, 20)
	local HOST = "QuestGiver_giver_voronin"
	person(H, "Drifter_Armor", HOST, hi(24.2, -6.4, 90), { GiverId = "giver_voronin", DisplayName = "Воронин", Faction = "Bulwark", RegionId = ID }):AddTag("Zone_QuestGiver")
	for i, q in { { 24.2, -6.4, 90, "Write", 24 }, { 24, -8.4, 90, "Radio", 16 }, { 18.4, -2.6, 90, "Think", 16 } } do
		mark(H, "Zone_ActorPost", HOST .. "_" .. i, hi(q[1] :: number, q[2] :: number, q[3] :: number, 0.1), V3(1, 0.2, 1), { Actor = HOST, Order = i, Act = q[4], Stay = q[5] })
	end
	-- указатель у южных ворот
	local g = CF(141.4, 17, -588) * yaw(20)
	part(A, g * CF(0, 2.6, 0), V3(0.35, 6.4, 0.35), M.Wood, C(104, 90, 72), true)
	plate(A, "«ЗАСЛОН» →", g * CF(0, 5, 0.24), 4.6, 1, C(112, 30, 26), C(220, 208, 180))
end

-- ============================================================ Лукаш
do
	local F = WORLD.Regions.AbandonedFactory
	local ID = "abandoned_factory"
	local A, H = fresh(F, "FreedomCamp"), fresh(F, "FreedomHooks")
	local X, Z = 512, -536
	local GREEN = C(74, 98, 60)
	local function at(dx: number, dz: number, deg: number): CFrame return CF(X + dx, ground(X + dx, Z + dz), Z + dz) * yaw(deg) end
	for _, v in WORLD.Wilds:GetDescendants() do -- под постройками ничего не растёт
		if v:IsA("Model") and ASSETS.Vegetation:FindFirstChild(v.Name) then
			local p = v:GetPivot().Position
			if math.abs(p.X - X) < 24 and math.abs(p.Z - Z) < 18 then v:Destroy() end
		end
	end
	place(A, "HubCabin", at(-2, -15, 0), { far = true, tint = { Metal = C(84, 112, 74), CorrodedMetal = C(92, 84, 76), Wood = C(112, 96, 76) } })
	place(A, "DigShack", at(-19, 2, 90), { far = true, tint = { Metal = C(118, 122, 116), CorrodedMetal = C(96, 86, 62), Wood = C(88, 74, 58), WoodPlanks = C(104, 88, 68), Rubber = C(44, 43, 42) } })
	local shack = at(-19, 2, 90)
	furn(A, "Mattress", shack * CF(-4.6, 0.3, -2) * yaw(90), { solid = false }); furn(A, "Mattress", shack * CF(4.8, 0.3, -2.4) * yaw(82), { solid = false }); furn(A, "Guitar", shack * CF(0.4, 0.3, -4.4) * yaw(20), { solid = false })
	copy(H, "Campfire_CrossroadsHub", "Campfire_Freedom", at(0, 2, 0), { CampfireId = "cf_freedom", RegionId = ID, WarmthRadius = 16 })
	for _, q in { { 0, 7.6, 2 }, { 6, 1.4, 86 }, { -5.8, 3.4, 98 } } do furn(A, "Log", at(q[1], q[2], q[3]), { scale = 1 }) end
	furn(A, "Desk", at(13, -5, -78)); furn(A, "Papers", at(13, -5, -60) * CF(0, 3, 0), { solid = false }); furn(A, "Radio", at(13.2, -3.6, -100) * CF(0, 3, 0), { solid = false })
	prop(A, "WoodCrate", at(16, 1, 14)); prop(A, "WoodCrate", at(14, 4.6, -10)); prop(A, "Barrel", at(12, -10, 0), C(74, 104, 66)); prop(A, "Barrel", at(14.4, -10.6, 0), C(86, 96, 84)); furn(A, "Spool", at(-8, -7, 0)); furn(A, "Pallets", at(-13, 13, 14))
	for _, q in { { 17, 11, -36 }, { 7, 16, -8 }, { 21, -6, -88 } } do furn(A, "Sandbags", at(q[1], q[2], q[3])) end
	prop(A, "Car", at(-18, 17, 64), C(84, 104, 66))
	local pole = at(9.4, 11, -30)
	rod(A, pole.Position, pole.Position + V3(0, 15, 0), 0.34, M.Wood, C(104, 90, 72), true)
	banner(A, pole * CF(2.7, 12, 0), 5, 3.4, GREEN, C(224, 216, 180), "СВОБОДА")
	banner(A, pole * CF(2.7, 12, -0.1) * yaw(180), 5, 3.4, GREEN, C(224, 216, 180), "СВОБОДА")
	local HOST = "QuestGiver_giver_lukash"
	local fire = at(0, 2, 0).Position
	local function facing(dx: number, dz: number): CFrame local p = at(dx, dz, 0).Position return CFrame.lookAt(p, V3(fire.X, p.Y, fire.Z)) end
	person(H, "Drifter_Vest", HOST, at(15.6, -5, 102), { GiverId = "giver_lukash", DisplayName = "Лукаш", Faction = "Freedom", RegionId = ID }):AddTag("Zone_QuestGiver")
	for i, q in { { at(15.6, -5, 102), "Write", 20 }, { facing(4.4, -1.6), "Warm", 24 }, { at(6, 13, 180), "Think", 14 } } do
		mark(H, "Zone_ActorPost", HOST .. "_" .. i, (q[1] :: CFrame) * CF(0, 0.1, 0), V3(1, 0.2, 1), { Actor = HOST, Order = i, Act = q[2], Stay = q[3] })
	end
	person(H, "Drifter_Green", "FreedomGuest_1", facing(-3.6, -1.4), { ZoneAct = "Warm" })
	person(H, "Drifter_Glasses", "FreedomGuest_2", facing(3.4, 5.6), { ZoneAct = "Warm" })
	mark(H, "Zone_NpcSpawn", "NpcSpawn_FreedomGuards", at(18, 4, 0) + V3(0, 2, 0), V3(2, 1, 2), { SpawnId = "freedom_guards_01", RegionId = ID, Faction = "Freedom", NpcArchetype = "village_guard", Count = 2, PatrolRadius = 10, PatrolRouteId = "", RespawnSeconds = 900, DangerTier = 1 })
	mark(H, "Zone_SafeZone", "SafeZone_Freedom", CF(X, 28, Z), V3(52, 30, 44), { ZoneId = "safe_freedom", RegionId = ID, DisplayName = "Лагерь «Свободы»", HealPerSec = 1, RadClearPerSec = 2, DisableCombat = true, BlowoutShelter = false })
	mark(H, "Zone_BlowoutShelter", "Shelter_FreedomCabin", at(-2, -15, 0) + V3(0, 6, 0), V3(24, 12, 11), { ShelterId = "shelter_freedom", RegionId = ID, DisplayName = "Вагончик «Свободы»" })
end
return "Командиры на местах"
