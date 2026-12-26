-- Вставить целиком в Command Bar Studio (View > Command Bar). test1 открыт в режиме Edit, не Play.
-- 1) Печатает, какие торговцы, квестодатели, квестовые объекты и точки спавна есть на карте.
-- 2) Добавляет три объекта, которых не хватает заданиям и торговцам, только если их нет.
-- Повторный запуск безопасен. Один Ctrl+Z отменяет всё добавленное.
-- APPLY = false: только печать, без изменений.
local APPLY = true

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local History = game:GetService("ChangeHistoryService")

if game:GetService("RunService"):IsRunning() then
	warn("[Map] Сначала остановите Play: добавленное во время Play пропадёт.")
	return
end

local function tagged(tag)
	local out = {}
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsDescendantOf(workspace) then
			table.insert(out, inst)
		end
	end
	return out
end

local function position(inst)
	return if inst:IsA("Model") then inst:GetPivot().Position else inst.Position
end

local function find(tag, attribute, value)
	for _, inst in tagged(tag) do
		if inst:GetAttribute(attribute) == value then
			return inst
		end
	end
	return nil
end

-- ---------------------------------------------------------------- 1. survey

local function survey(tag, attributes)
	local list = tagged(tag)
	print(("[Map] %s: %d"):format(tag, #list))
	for _, inst in list do
		local parts = {}
		for _, name in attributes do
			table.insert(parts, name .. "=" .. tostring(inst:GetAttribute(name)))
		end
		print("    " .. inst.Name .. "  " .. table.concat(parts, "  "))
	end
end

survey("Zone_Trader", { "TraderId", "InventoryPool", "Faction", "RegionId" })
survey("Zone_QuestGiver", { "GiverId", "DisplayName" })
survey("Zone_QuestObject", { "ObjectiveId", "QuestId", "RegionId" })
survey("Zone_MutantSpawn", { "MutantType", "Count", "RegionId" })
survey("Zone_NpcSpawn", { "NpcArchetype", "Faction", "Count", "RegionId" })
survey("Zone_Portal", { "PortalId", "TargetPortalId", "RequiresKeyId" })

if not APPLY then
	return
end

-- ---------------------------------------------------------------- 2. add

-- Ground below a point. Starts just above the anchor so roofs are not hit, and skips invisible volumes.
local function groundBelow(point)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	for _ = 1, 40 do
		params.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(point, Vector3.new(0, -300, 0), params)
		if not hit then
			return nil
		end
		if hit.Instance:IsA("BasePart") and hit.Instance.Transparency >= 0.95 and not hit.Instance.CanCollide then
			table.insert(ignore, hit.Instance)
		else
			return hit.Position
		end
	end
	return nil
end

-- Several names because the region folders and NPC models are being renamed.
local function firstChild(parent, names)
	for _, name in names do
		local child = parent and parent:FindFirstChild(name)
		if child then
			return child
		end
	end
	return nil
end

local function regionFolder(...)
	local world = workspace:FindFirstChild("ZoneWorld")
	return firstChild(world and world:FindFirstChild("Regions"), { ... }) or world or workspace
end

local function apply(inst, tag, attributes)
	for name, value in attributes do
		inst:SetAttribute(name, value)
	end
	CollectionService:AddTag(inst, tag)
end

local function npc(name, modelNames, spot, parent)
	local assets = ServerStorage:FindFirstChild("ZoneWorldAssets")
	local models = assets and assets:FindFirstChild("NPCModels")
	local template = firstChild(models, modelNames)
	local model
	if template and template:IsA("Model") and template:FindFirstChild("HumanoidRootPart") then
		model = template:Clone()
		for _, tag in CollectionService:GetTags(model) do
			CollectionService:RemoveTag(model, tag)
		end
		for attribute in model:GetAttributes() do
			model:SetAttribute(attribute, nil)
		end
		model.PrimaryPart = model:FindFirstChild("HumanoidRootPart")
	else
		model = Instance.new("Model")
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Size = Vector3.new(2, 5, 1.2)
		root.Parent = model
		model.PrimaryPart = root
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model.Name = name
	model.Parent = parent
	model:PivotTo(CFrame.new(spot + Vector3.new(0, 10, 0)))
	local box, size = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + Vector3.new(0, spot.Y - (box.Position.Y - size.Y / 2), 0))
	return model
end

-- Anchor objects first, region centre as the fallback.
local function spotFor(anchor, offset, fallback)
	if anchor then
		local p = position(anchor) + offset
		return groundBelow(p + Vector3.new(0, 3, 0)) or p
	end
	return groundBelow(fallback + Vector3.new(0, 150, 0)) or fallback
end

local added = {}
local recording = History:TryBeginRecording("Add missing quest and trader objects")

local ok, err = pcall(function()
	if not find("Zone_QuestObject", "ObjectiveId", "tower_relay") then
		local giver = find("Zone_QuestGiver", "GiverId", "giver_tower")
		local spot = spotFor(giver, Vector3.new(8, 0, 0), Vector3.new(0, 12, 0))
		local relay = Instance.new("Part")
		relay.Name = "TowerRelay"
		relay.Size = Vector3.new(2, 3, 1.2)
		relay.Color = Color3.fromRGB(70, 75, 70)
		relay.Material = Enum.Material.Metal
		relay.Anchored = true
		relay.Position = spot + Vector3.new(0, 1.5, 0)
		relay.Parent = regionFolder("DriftersCamp", "StalkerVillage")
		apply(relay, "Zone_QuestObject", {
			QuestId = "story_05_signal",
			ObjectiveId = "tower_relay",
			RegionId = (giver and giver:GetAttribute("RegionId")) or "drifters_camp",
			ObjectType = "Radio",
			DisplayName = "Ретранслятор",
			InteractionText = "Починить",
		})
		table.insert(added, relay)
	end

	if not find("Zone_Trader", "TraderId", "trader_lab") then
		local spot = spotFor(find("Zone_Campfire", "RegionId", "swamps"), Vector3.new(7, 0, 0), Vector3.new(-380, 6, -80))
		local model = npc("Trader_Lab", { "Drifter_Leather", "Drifter_Rookie" }, spot, regionFolder("Swamps"))
		apply(model, "Zone_Trader", {
			TraderId = "trader_lab",
			DisplayName = "Доктор Вельц",
			Faction = "Researchers",
			RegionId = "swamps",
			InventoryPool = "research_lab",
			BuyMultiplier = 1.05,
			SellMultiplier = 0.6,
			CanRepair = false,
		})
		table.insert(added, model)
	end

	if not find("Zone_Trader", "TraderId", "trader_garrison") then
		local spot = spotFor(find("Zone_BlowoutShelter", "RegionId", "military_base"), Vector3.zero, Vector3.new(-460, 22, -560))
		local model = npc("Trader_Garrison", { "Military_Trooper" }, spot, regionFolder("MilitaryBase"))
		apply(model, "Zone_Trader", {
			TraderId = "trader_garrison",
			DisplayName = "Прапорщик Сомов",
			Faction = "Garrison",
			RegionId = "military_base",
			InventoryPool = "military_supply",
			BuyMultiplier = 1.15,
			SellMultiplier = 0.4,
			CanRepair = true,
		})
		table.insert(added, model)
	end
end)

if recording then
	History:FinishRecording(
		recording,
		if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
	)
end
if not ok then
	warn("[Map] ошибка, изменения отменены: " .. tostring(err))
	return
end

game:GetService("Selection"):Set(added)
for _, inst in added do
	print("[Map] добавлено: " .. inst:GetFullName() .. ", позиция " .. tostring(position(inst)))
end
print(("[Map] добавлено %d из 3. Осмотрите выделенное (F), сдвиньте, если что-то застряло в стене, и сохраните место."):format(#added))
