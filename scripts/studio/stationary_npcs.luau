-- ART:stationary_npcs
-- Неподвижные персонажи карты получают модели из ZoneWorldAssets.NPCModels. Сам Model, его имя, теги и атрибуты не меняются. Можно запускать повторно.
local W = workspace.ZoneWorld
local models = game.ServerStorage.ZoneWorldAssets.NPCModels
local CAST = {
	Trader_Yakov = { "Trader_Yakov" },
	Trader_Lab = { "Researcher_Scientist", "Researcher_Medic" },
	Trader_Garrison = { "Military_Trooper" },
	QuestGiver_giver_medic = { "Drifter_Medic", "Researcher_Medic" },
	QuestGiver_giver_tower = { "Drifter_Vest", "Drifter_Veteran" },
	QuestGiver_TavernKeeper = { "Tavern_Keeper", "Trader_Yakov" },
}
local out = {}
for name, options in CAST do
	local npc = W:FindFirstChild(name, true) :: Model
	local source: Model? = nil
	for _, o in options do
		source = source or models:FindFirstChild(o) :: Model?
	end
	-- кто сидит (Пидорович), того не трогать: посадка сделана вручную
	if not (npc and source) or npc:GetAttribute("Gait") == "Sit" then
		table.insert(out, name .. ": пропущен")
		continue
	end
	local root = npc:FindFirstChild("HumanoidRootPart") :: BasePart
	local hum = npc:FindFirstChildOfClass("Humanoid") :: Humanoid
	-- пол: первая твёрдая поверхность под персонажем (доски бара лежат поверх неё и не ловят лучи)
	local rays = RaycastParams.new()
	rays.FilterDescendantsInstances = { npc }
	rays.RespectCanCollide = true
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -14, 0), rays)
	local floor = if hit then hit.Position.Y else npc:GetAttribute("FloorY") or root.Position.Y - 3.25
	for _, d in W:FindFirstChild("ZoneTavern", true) and (W:FindFirstChild("ZoneTavern", true) :: any):GetDescendants() or {} do
		if d:IsA("BasePart") and d.Material == Enum.Material.WoodPlanks and d.Size.Y < 0.3 then
			local l = d.CFrame:PointToObjectSpace(root.Position)
			local top = d.Position.Y + d.Size.Y / 2
			if math.abs(l.X) < d.Size.X / 2 + 0.1 and math.abs(l.Z) < d.Size.Z / 2 + 0.1 and top > floor and top < floor + 0.5 then
				floor = top
			end
		end
	end
	npc:SetAttribute("FloorY", floor)
	local at = root.Position
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local new = (source :: Model):Clone()
	local newRoot = new:FindFirstChild("HumanoidRootPart") :: BasePart
	local newHum = new:FindFirstChildOfClass("Humanoid") :: Humanoid
	local y = floor + newHum.HipHeight + newRoot.Size.Y / 2
	local p = Vector3.new(at.X, y, at.Z)
	-- точка привязки модели не совпадает с корнем, поэтому сдвиг считается от корня
	new:PivotTo(CFrame.lookAt(p, p + look) * newRoot.CFrame:ToObjectSpace(new:GetPivot()))
	for _, d in new:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == newRoot
			d.CanCollide = d == newRoot
			d.Massless = d ~= newRoot
		end
	end
	newRoot.Transparency = 1
	newHum.DisplayName = hum.DisplayName
	if name == "QuestGiver_giver_medic" then
		npc:SetAttribute("DisplayName", "Мама македонки")
	end
	newHum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	npc:ClearAllChildren()
	for _, c in new:GetChildren() do
		c.Parent = npc
	end
	npc.PrimaryPart = newRoot
	npc:SetAttribute("Gait", "Calm") -- Якова потом сажает yakov_armchair.luau
	npc:AddTag("Zone_Actor")
	new:Destroy()
	table.insert(out, name .. " <- " .. (source :: Model).Name)
end
return table.concat(out, "\n")
