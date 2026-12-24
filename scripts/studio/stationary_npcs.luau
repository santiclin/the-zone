-- ART:stationary_npcs
-- Неподвижные персонажи карты получают модели из ZoneWorldAssets.NPCModels. Сам Model, его имя, теги и атрибуты не меняются. Можно запускать повторно.
local W = workspace.ZoneWorld
local models = game.ServerStorage.ZoneWorldAssets.NPCModels
local CAST = {
	Trader_Yakov = { "Trader_Yakov" },
	Trader_Lab = { "Researcher_Scientist", "Researcher_Medic" },
	Trader_Garrison = { "Military_Trooper" },
	QuestGiver_giver_medic = { "Researcher_Medic" },
	QuestGiver_giver_tower = { "Drifter_Veteran" },
	QuestGiver_TavernKeeper = { "Tavern_Keeper", "Trader_Yakov" },
}
local out = {}
for name, options in CAST do
	local npc = W:FindFirstChild(name, true) :: Model
	local source: Model? = nil
	for _, o in options do
		source = source or models:FindFirstChild(o) :: Model?
	end
	if not (npc and source) then
		table.insert(out, name .. ": пропущен")
		continue
	end
	local root = npc:FindFirstChild("HumanoidRootPart") :: BasePart
	local hum = npc:FindFirstChildOfClass("Humanoid") :: Humanoid
	-- уровень пола: у прежних моделей корень стоял на 3.25 выше
	local floor = npc:GetAttribute("FloorY") or root.Position.Y - 3.25
	npc:SetAttribute("FloorY", floor)
	local at = root.Position
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local new = (source :: Model):Clone()
	local newRoot = new:FindFirstChild("HumanoidRootPart") :: BasePart
	local newHum = new:FindFirstChildOfClass("Humanoid") :: Humanoid
	local y = floor + newHum.HipHeight + newRoot.Size.Y / 2
	local p = Vector3.new(at.X, y, at.Z)
	new:PivotTo(CFrame.lookAt(p, p + look))
	for _, d in new:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == newRoot
			d.CanCollide = d == newRoot
			d.Massless = d ~= newRoot
		end
	end
	newRoot.Transparency = 1
	newHum.DisplayName = hum.DisplayName
	newHum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	npc:ClearAllChildren()
	for _, c in new:GetChildren() do
		c.Parent = npc
	end
	npc.PrimaryPart = newRoot
	npc:SetAttribute("Gait", "Calm")
	npc:AddTag("Zone_Actor")
	new:Destroy()
	table.insert(out, name .. " <- " .. (source :: Model).Name)
end
return table.concat(out, "\n")
