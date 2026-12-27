-- ART:homes_and_posts
-- Дома деревни стоят на фундаменте (раньше земля закрывала пол), костры на земле, болотный домик обжит,
-- у персонажей карты есть места, между которыми они ходят (Zone_ActorPost). Можно запускать повторно.
local CS = game:GetService("CollectionService")
local W = workspace.ZoneWorld
local R = W.Regions
local KIT = game.ServerStorage.ZoneWorldAssets.PropMeshes.Kit
local LIB = game.ServerStorage.ZoneWorldAssets.PropMeshes
local out = {}
local rad = math.rad
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles

-- 1. Дома вверх вместе с тем, что внутри
local LIFT = 1.7
local village = R.DriftersCamp
local INSIDE = {
	Cottage_ScoutShack = { "Shelter_Cottage_ScoutShack", "Quest_scout_notes" },
	Cottage_CellarNorthW = { "Shelter_Cottage_CellarNorthW", "Loot_vil_med_cellar01", "QuestGiver_giver_medic" },
	Cottage_Dormitory = { "Shelter_Cottage_Dormitory", "Loot_vil_crate_dorm01" },
	Cottage_RuinedEast = { "Loot_vil_stash_stove01" },
	Barn_BurnedOut = { "Loot_vil_crate_barn01" },
}
for name, list in INSIDE do
	local house = village.Architecture[name]
	if not house:GetAttribute("Lifted") then
		house:PivotTo(house:GetPivot() + V3(0, LIFT, 0))
		for _, n in list do
			local m = village.GameplayHooks:FindFirstChild(n)
			if m then
				m:PivotTo(m:GetPivot() + V3(0, LIFT, 0))
			end
		end
		house:SetAttribute("Lifted", LIFT)
		table.insert(out, name .. " поднят")
	end
end

-- 2. Костры на опору. Болотный: из стены дома на землю перед ним
local function down(at: Vector3, skip: { Instance }): number
	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = skip
	rp.RespectCanCollide = true
	local hit = workspace:Raycast(at + V3(0, 3, 0), V3(0, -16, 0), rp)
	return if hit then hit.Position.Y else at.Y
end
local FIRE = V3(-344, 6, -57)
for _, c in CS:GetTagged("Zone_Campfire") do
	local stones = c:FindFirstChild("FireStones", true)
	if stones then
		if c.Name == "Campfire_SwampOutpost" then
			local d = (FIRE - stones.Position) * V3(1, 0, 1)
			c:PivotTo(c:GetPivot() + d)
		end
		local floor = down(stones.Position, { c })
		local dy = floor - 0.12 - (stones.Position.Y - stones.Size.Y / 2)
		if math.abs(dy) > 0.02 then
			c:PivotTo(c:GetPivot() + V3(0, dy, 0))
			table.insert(out, ("%s: костёр на %.2f"):format(c.Name, dy))
		end
	end
end

-- 3. Предметы из набора
local C = Color3.fromRGB
local TINT = {
	CorrodedMetal = C(124, 112, 100), Metal = C(120, 124, 118), WoodPlanks = C(120, 102, 82), Wood = C(100, 84, 68), Fabric = C(116, 110, 88),
	Plastic = C(38, 38, 36), Rubber = C(92, 90, 72), Leather = C(150, 142, 124), Glass = C(200, 190, 160), Plaster = C(196, 186, 160),
}
local OWN = {
	Cabinet = { CorrodedMetal = C(110, 118, 108), Metal = C(126, 130, 120) },
	Radio = { Wood = C(104, 66, 42), Metal = C(168, 152, 104), Fabric = C(120, 104, 78) },
	Case = { Metal = C(104, 110, 92) },
	Papers = { Fabric = C(138, 118, 84) },
	Lantern = { CorrodedMetal = C(96, 82, 66) },
	Mattress = { Fabric = C(150, 144, 124), Leather = C(150, 146, 134) },
}
local function kit(parent: Instance, id: string, at: CFrame, solid: Vector3?, scale: number?)
	local m = Instance.new("Model")
	m.Name = id
	local k = scale or 1
	for _, p in KIT:GetChildren() do
		if p.Name:match("^(.-)__") == id then
			local c = p:Clone()
			local mat = p.Name:match("__(.+)$")
			c.Material = (Enum.Material :: any)[mat]
			c.Color = (OWN[id] and OWN[id][mat]) or TINT[mat]
			c.Transparency = if mat == "Glass" then 0.45 else 0
			c.Size *= k
			c.CFrame = at * (CF(p.Position * k) * p.CFrame.Rotation)
			c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, false, false, false
			c.Parent = m
		end
	end
	if solid then
		local s = Instance.new("Part")
		s.Name, s.Anchored, s.Transparency, s.CanTouch, s.CastShadow = "Stop", true, 1, false, false
		s.Size, s.CFrame = solid * k, at
		s.Parent = m
	end
	m.Parent = parent
	return m
end
local function lantern(parent: Instance, at: CFrame, range: number)
	local m = kit(parent, "Lantern", at)
	for _, p in m:GetChildren() do
		p.CastShadow = false -- иначе дно лампы закрывает свет вниз
	end
	local core = Instance.new("Part")
	core.Name, core.Anchored, core.CanCollide, core.CanTouch, core.CanQuery, core.CastShadow = "Core", true, false, false, false, false
	core.Material, core.Color, core.Size, core.CFrame = Enum.Material.Neon, C(255, 186, 104), V3(0.14, 0.2, 0.14), at
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = C(255, 176, 104), range, 1.1, true
	light.Parent = core
	core.Parent = m
end
local function set(parent: Instance, id: string, at: CFrame)
	local m = Instance.new("Model")
	m.Name = id
	for _, p in LIB[id]:GetChildren() do
		local c = p:Clone()
		c.CFrame = at * p.CFrame
		c.CanCollide = true
		c.Parent = m
	end
	m.Parent = parent
	return m
end
local function folder(parent: Instance, name: string): Folder
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- 4. Болотная сторожка: рабочее место Вельца. Оси настила: -Z задняя стена, +Z вход
local swamps = R.Swamps
do
	local deck = swamps.Architecture.SwampHut_MainCamp.Deck
	local o = deck.CFrame * CF(0, deck.Size.Y / 2, 0)
	local f = folder(swamps.Architecture, "MainCampInterior")
	kit(f, "Desk", o * CF(3.4, 1.5, -4.7) * A(0, math.pi, 0), V3(8, 3, 3.4))
	kit(f, "Radio", o * CF(5.9, 3.5, -4.9) * A(0, rad(168), 0))
	kit(f, "Papers", o * CF(3.1, 3.06, -4.3) * A(0, rad(12), 0))
	kit(f, "Case", o * CF(1.2, 3.2, -4.9) * A(0, rad(200), 0))
	kit(f, "Can", o * CF(4.4, 3.2, -5.3))
	kit(f, "Pills", o * CF(2.2, 3.1, -5.4) * A(0, 0.6, 0))
	kit(f, "Bed", o * CF(-6.7, 0.6, -2.6), V3(3.4, 1.4, 7.2))
	kit(f, "Mattress", o * CF(-6.7, 1.25, -2.6), nil, 0.93)
	kit(f, "Cabinet", o * CF(7.3, 3.6, 0.6) * A(0, rad(-90), 0), V3(5.4, 7.6, 2.4))
	kit(f, "Can", o * CF(-7.4, 2.1, 1.7))
	lantern(f, o * CF(6.9, 3.6, -5.6), 15)
	kit(f, "Spool", o * CF(-6.9, 0.94, 2.2), V3(4.6, 3, 4.6), 0.62)
	kit(f, "Tube", o * CF(-6.4, 2.05, 2.7) * A(0, 0.8, 0), nil, 0.8)
	-- ящик добычи: из середины комнаты в угол
	local loot = swamps.GameplayHooks.Loot_swamp_hut_01
	local spot = (o * CF(-2.6, 0, -4.9)).Position
	local box = loot:GetBoundingBox().Position
	loot:PivotTo(CF(spot.X - box.X, 0, spot.Z - box.Z) * loot:GetPivot())
	-- у костра: брёвна, чурбак; отряд появляется здесь, а не в доме
	local y = down(FIRE, { swamps.GameplayHooks.Campfire_SwampOutpost, f })
	local fire = V3(FIRE.X, y - 0.06, FIRE.Z)
	for i, s in { { 60, "Camp_LogRough", 5.4 }, { 165, "Camp_SeatHewn", 5.2 }, { 275, "Camp_LogRough", 5.6 } } do
		local dir = A(0, rad(s[1]), 0).LookVector
		local at = fire + dir * s[3]
		set(f, s[2], CF(V3(at.X, down(at, { f, swamps.GameplayHooks.Campfire_SwampOutpost }) - 0.06, at.Z)) * CFrame.lookAt(Vector3.zero, dir))
	end
	local spawnMark = swamps.GameplayHooks.NpcSpawn_SwampDrifters
	spawnMark.CFrame = CF(FIRE.X + 1, y + 1.2, FIRE.Z - 9)
	table.insert(out, "сторожка обставлена")
end

-- лампы под коньком в жилых домах
for _, n in { "Cottage_CellarNorthW", "Cottage_Dormitory", "Cottage_ScoutShack" } do
	local house = village.Architecture[n]
	local f = folder(house, "Lamp")
	lantern(f, house.Floor.CFrame * CF(-1.6, 9.2, 0.6), 22)
end

-- 5. Места персонажей: положение и взгляд в осях пола дома
local function posts(parent: Instance, actor: string, base: CFrame, list)
	local f = folder(parent, "Posts_" .. actor)
	for i, p in list do
		local m = Instance.new("Part")
		m.Name = actor .. "_" .. i
		m.Size, m.Transparency = V3(1, 0.2, 1), 1
		m.Anchored, m.CanCollide, m.CanTouch, m.CanQuery, m.CastShadow = true, false, false, false, false
		m.CFrame = base * CF(p[1], 0.1, p[2]) * A(0, rad(p[3]), 0)
		m:SetAttribute("Actor", actor)
		m:SetAttribute("Order", i)
		m:SetAttribute("Act", p[4])
		m:SetAttribute("Stay", p[5])
		m:AddTag("Zone_ActorPost")
		m.Parent = f
	end
	-- персонаж начинает с первого места
	local npc = W:FindFirstChild(actor, true)
	local root = npc.HumanoidRootPart
	local hum = npc:FindFirstChildOfClass("Humanoid")
	local first = f:FindFirstChild(actor .. "_1")
	local floor = down(first.Position, { npc, f })
	local goal = CF(first.Position.X, floor + hum.HipHeight + root.Size.Y / 2, first.Position.Z) * first.CFrame.Rotation
	npc:PivotTo(goal * root.CFrame:ToObjectSpace(npc:GetPivot()))
	npc:SetAttribute("FloorY", floor)
	table.insert(out, ("%s: %d мест, пол %.2f"):format(actor, #list, floor))
end
local function top(p: BasePart): CFrame
	return p.CFrame * CF(0, p.Size.Y / 2, 0)
end
-- угол: 0 — лицом к -Z
posts(village.GameplayHooks, "QuestGiver_giver_medic", top(village.Architecture.Cottage_CellarNorthW.Floor), {
	{ -4.7, 1.6, 90, "Work", 22 }, -- у койки
	{ 0.4, 3.0, 180, "Think", 9 }, -- смотрит на дверь
	{ 4.4, 2.6, 180, "Write", 12 },
	{ 6.6, 0.1, 0, "Work", 18 }, -- у стола с лекарствами
	{ 4.4, 2.6, -90, "", 1 },
	{ 0.4, 3.0, 180, "Write", 10 },
})
posts(swamps, "Trader_Lab", top(swamps.Architecture.SwampHut_MainCamp.Deck), {
	{ 3.4, -2.0, 0, "Work", 20 }, -- за столом
	{ 0.2, 2.4, 180, "Think", 9 }, -- смотрит на болото
	{ 4.3, 0.6, -90, "Write", 12 }, -- у шкафа с пробами
	{ 0.2, 2.4, 150, "Write", 10 },
})
-- окно болотного домика: тусклое стекло вместо белого прямоугольника
do
	local glow = swamps.Architecture.Swamp_MobileBunker.WindowGlow :: BasePart
	glow.Material, glow.Color, glow.Transparency = Enum.Material.Glass, Color3.fromRGB(112, 96, 62), 0.25
	for _, d in glow:GetDescendants() do
		if d:IsA("Light") then
			d.Brightness = 0.6
		end
	end
end
-- остальные стоят в мировых осях
local names = { QuestGiver_giver_tower = "Связист Гена", QuestGiver_giver_medic = "Мама македонки" }
for n, title in names do
	W:FindFirstChild(n, true):SetAttribute("DisplayName", title)
end
posts(village.GameplayHooks, "QuestGiver_giver_tower", CF(0, 14, 0), {
	{ -14.2, -89.4, 180, "Work", 18 }, -- у рации
	{ -10.2, -91.2, 0, "Radio", 14 }, -- слушает эфир, смотрит на дорогу
	{ -10.2, -89.2, 215, "Think", 9 },
})
posts(R.CrossroadsHub.GameplayHooks, "QuestGiver_TavernKeeper", CF(0, 17, 0), {
	{ 114, -667.3, 180, "Work", 16 }, -- у стойки
	{ 121, -667.3, 180, "Work", 10 },
	{ 114, -667.8, 0, "Work", 9 }, -- у полки за спиной
	{ 107.5, -667.3, 180, "Think", 12 },
})
posts(R.MilitaryBase, "Trader_Garrison", CF(0, 25.5, 0), {
	{ -490, -589.2, 180, "Work", 16 }, -- над картой
	{ -484, -591.5, 180, "Think", 10 },
	{ -494.5, -591.5, 90, "Write", 12 }, -- у ящиков
})
return table.concat(out, "\n")
