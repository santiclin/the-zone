-- ART:endings_set
-- Люди и пёс для сцен концовок (Edit, можно повторно). Кладёт в ReplicatedStorage.Zone.WorldAssets.Endings:
-- Choir (человек О-Сознания на коленях), Crowd (люди из видения), Doctor, Dog. Всё копии своих моделей без оружия.
-- Сцены собирает клиент (Client/WishScene.luau, Client/CapsuleScene.luau) и сразу убирает. Меченый берётся из Meadow.Hero.
local assets = (game:GetService("ServerStorage") :: any).ZoneWorldAssets
local shared = (game:GetService("ReplicatedStorage") :: any).Zone.WorldAssets
local old = shared:FindFirstChild("Endings")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Endings"

local function take(from: Model, name: string, parent: Instance)
	local m = from:Clone()
	m.Name = name
	for _, d in m:GetDescendants() do
		for _, tag in d:GetTags() do
			d:RemoveTag(tag)
		end
		if d:IsA("LuaSourceContainer") or d:IsA("ProximityPrompt") or d:IsA("BillboardGui") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch, d.Massless = false, false, false, true
		end
	end
	for _, tag in m:GetTags() do
		m:RemoveTag(tag)
	end
	for key in m:GetAttributes() do
		m:SetAttribute(key, nil)
	end
	(m :: any).HumanoidRootPart.Anchored = true
	m.Parent = parent
end

take(assets.NPCModels.Military_Trooper, "Choir", folder)
take(assets.NPCModels.Drifter_Raincoat, "Doctor", folder)
take(assets.MutantModels.Howler, "Dog", folder)
local crowd = Instance.new("Folder")
crowd.Name = "Crowd"
for i, look in { "Drifter_Rookie", "Drifter_Leather", "Researcher_Scientist", "Drifter_Grey", "Drifter_Skipper",
	"Drifter_Balaclava", "Drifter_Medic", "Drifter_Glasses", "Tavern_Keeper", "Researcher_Medic", "Drifter_Green" } do
	take(assets.NPCModels[look], "Man" .. i, crowd)
end
crowd.Parent = folder
folder.Parent = shared
return #folder:GetDescendants()
