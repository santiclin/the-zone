-- ART:guides
-- Проводники у костров шести лагерей (Data/Guides, GuideService).
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди. Можно повторять.
local V = Vector3.new
-- id, имя, облик, регион, где стоит, костёр, второе занятие
local LIST = {
	{ "guide_village", "Компас", "Drifter_Green", "DriftersCamp", "drifters_camp", V(15, 14, 14), V(4, 12, 14), "Think" },
	{ "guide_swamps", "Гать", "Drifter_Raincoat", "Swamps", "swamps", V(-334, 5.5, -56), V(-343, 3, -56), "Think" },
	{ "guide_crossroads", "Верста", "Drifter_Vest", "CrossroadsHub", "crossroads_hub", V(144, 17, -596), V(144, 15, -606), "Warm" },
	{ "guide_works", "Обходчик", "Drifter_Gasmask", "AgropromWorks", "agroprom_works", V(-619.5, 19, -334.5), V(-629, 17, -340), "Think" },
	{ "guide_yantar", "Поводырь", "Drifter_Grey", "Yantar", "yantar", V(-603.5, 16, 172), V(-614, 14, 172), "Warm" },
	{ "guide_zaton", "Лоцман", "Drifter_Glasses", "Zaton", "zaton", V(312.5, 9.3, -1378.5), V(322, 6, -1384), "Think" },
}
local solid = RaycastParams.new()
solid.RespectCanCollide = true
local made = {}
for _, g in LIST do
	local id, name, look, folder, region, at, fire, second = table.unpack(g :: { any })
	local R = WORLD.Regions:FindFirstChild(folder)
	assert(R and R:FindFirstChild("GameplayHooks"), "нет региона " .. folder)
	local H = fresh(R.GameplayHooks, "Guide")
	local hit = workspace:Raycast(at + V(0, 6, 0), V(0, -14, 0), solid)
	local floor = if hit then hit.Position else at
	local to = (fire - floor) * V(1, 0, 1)
	local cf = CFrame.lookAt(floor, floor + to)
	local m = (ASSETS.NPCModels:FindFirstChild(look) :: any):Clone()
	local host = "QuestGiver_" .. id
	m.Name = host
	local root, hum = m.HumanoidRootPart, m:FindFirstChildOfClass("Humanoid")
	m.PrimaryPart = root
	m:PivotTo(cf * CFrame.new(0, hum.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(m:GetPivot()))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.Massless = d == root, d == root, d ~= root end
	end
	root.Transparency = 1
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	for k, v in { GiverId = id, DisplayName = name, Faction = "Drifters", RegionId = region, FloorY = floor.Y, Gait = "Calm" } do m:SetAttribute(k, v) end
	m.Parent = H
	m:AddTag("Zone_Actor")
	m:AddTag("Zone_QuestGiver")
	for i, act in { "Warm", second } do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Transparency = host .. "_" .. i, V(1, 0.2, 1), 1
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CFrame = cf * CFrame.new(if i == 1 then 0 else 1.6, 0.1, 0)
		for k, v in { Actor = host, Order = i, Act = act, Stay = if i == 1 then 40 else 25 } do p:SetAttribute(k, v) end
		p.Parent = H
		p:AddTag("Zone_ActorPost")
	end
	table.insert(made, ("%s %.1f"):format(name, floor.Y))
end
return table.concat(made, ", ")
