-- The Zone: replaces borrowed names on the Studio map (place test1).
-- Paste into View > Command Bar while NOT in Play mode.
-- 1. Run with APPLY = false. It changes nothing and prints what it would do.
-- 2. Set APPLY = true and run again. Undo with Ctrl+Z.
-- Names in item ids, spawn ids and quest ids are only reported, because saves and quests use them.
local APPLY = false

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local History = game:GetService("ChangeHistoryService")
local Editor = game:GetService("ScriptEditorService")
local Workspace = game:GetService("Workspace")

-- exact attribute values
local ATTR = {
	Faction = { Loners = "Drifters", Freedom = "Drifters", Military = "Garrison", Duty = "Bulwark", Ward = "Bulwark", Ecologists = "Researchers", Bandits = "Scavengers", Monolith = "Choir" },
	MutantType = { BlindDog = "Gnawer", Pseudodog = "Howler", Flesh = "Bloater", Boar = "Tusker", Snork = "Crawler", Bloodsucker = "Shade", Controller = "Puppeteer" },
	AnomalyType = { Electro = "Arc", Burner = "Thermal", Vortex = "Gravity", Springboard = "Shockwave", FruitPunch = "Acid", PsiField = "Psi" },
	NpcArchetype = { rookie_stalker = "rookie_drifter", veteran_stalker = "veteran_drifter", campfire_stalker = "campfire_drifter" },
	InventoryPool = { cordon_starter = "village_starter" },
	LootTable = { pripyat_apartment = "residential_apartment" },
	TraderId = { trader_sidor = "trader_yakov", trader_haron = "trader_yakov" },
	RegionId = { stalker_village = "drifters_camp" },
	ZoneId = { safe_stalker_village = "safe_drifters_camp" },
}

-- parts of object names and words in the ZoneWorld scripts; longer ones first
local TOKENS = {
	{ "StalkerVillage", "DriftersCamp" }, { "stalker_village", "drifters_camp" },
	{ "Trader_Haron", "Trader_Yakov" }, { "Haron", "Yakov" },
	{ "Stalker_Rookie", "Drifter_Rookie" }, { "Stalker_Veteran", "Drifter_Veteran" },
	{ "rookie_stalker", "rookie_drifter" }, { "veteran_stalker", "veteran_drifter" }, { "campfire_stalker", "campfire_drifter" },
	{ "pripyat_apartment", "residential_apartment" }, { "cordon_starter", "village_starter" }, { "trader_sidor", "trader_yakov" },
	{ "Art_Medusa", "art_shellstone" }, { "Art_Flash", "art_stormheart" }, { "Art_Fireball", "art_cinder" },
	{ "Art_Slime", "art_veinroot" }, { "Art_Soul", "art_moonglass" }, { "Art_Compass", "art_lodestar" },
	{ "Sarcophagus", "SilentReactor" }, { "PripyatFerrisWheel", "OldFerrisWheel" }, { "Pripyat", "Residential" },
	{ "BlindDog", "Gnawer" }, { "Pseudodog", "Howler" }, { "Bloodsucker", "Shade" }, { "Snork", "Crawler" },
	{ "Flesh", "Bloater" }, { "Boar", "Tusker" },
	{ "Springboard", "Shockwave" }, { "FruitPunch", "Acid" }, { "PsiField", "Psi" },
	{ "Electro", "Arc" }, { "Burner", "Thermal" }, { "Vortex", "Gravity" },
	{ "Monolith", "Choir" }, { "Loners", "Drifters" }, { "Ecologists", "Researchers" },
	{ "XLab", "DepthFacility" }, { "LabX18", "DepthFacility" }, { "Stalker", "Drifter" },
}

-- text players read; longer phrases first
local TEXT = {
	{ "Деревня сталкеров", "Лагерь бродяг" }, { "Деревни сталкеров", "Лагеря бродяг" }, { "ДЕРЕВНЯ СТАЛКЕРОВ", "ЛАГЕРЬ БРОДЯГ" },
	{ "Торговец Харон", "Старик Яков" }, { "Харона", "Якова" }, { "Хароном", "Яковом" }, { "Харону", "Якову" }, { "Харон", "Яков" }, { "ХАРОН", "ЯКОВ" },
	{ "Подземная лаборатория Х-18", "Объект «Глубина»" }, { "Подземная лаборатория X-18", "Объект «Глубина»" },
	{ "Лаборатория Х-18", "Объект «Глубина»" }, { "Лаборатория X-18", "Объект «Глубина»" },
	{ "Лабораторию Х-18", "Объект «Глубина»" }, { "Лаборатории Х-18", "Объекта «Глубина»" },
	{ "Х-18", "«Глубина»" }, { "X-18", "«Глубина»" },
	{ "Сердце Монолита", "Голос Хора" }, { "Монолита", "Хора" }, { "Монолит", "Хор" },
	{ "Саркофага", "Тихого реактора" }, { "Саркофагу", "Тихому реактору" }, { "Саркофаг", "Тихий реактор" }, { "САРКОФАГ", "ТИХИЙ РЕАКТОР" },
	{ "Колесо обозрения Припяти", "Старое колесо" }, { "Колесо Припяти", "Старое колесо" },
	{ "сталкеров", "бродяг" }, { "Сталкеров", "Бродяг" }, { "сталкера", "бродяги" }, { "Сталкера", "Бродяги" },
	{ "сталкеры", "бродяги" }, { "Сталкеры", "Бродяги" }, { "сталкер", "бродяга" }, { "Сталкер", "Бродяга" },
	{ "Одиночки", "Бродяги" }, { "Одиночка", "Бродяга" }, { "Одиночек", "Бродяг" },
}

-- anything that still matches after the run is printed for a manual look
local LEFTOVER = { "talker", "arcoph", "ripyat", "onolith", "aron", "idorov", "nork", "loodsuck", "X%-?18", "x18", "талкер", "аркофаг", "рипят", "онолит", "Харон", "идорович", "Х%-18", "ЧАЭС", "Долг", "Свобод", "СТАЛКЕР", "ПРИПЯТ", "МОНОЛИТ" }

local counts = { name = 0, attr = 0, text = 0, source = 0, skipped = 0 }

local function escape(s: string): string
	return (s:gsub("%p", "%%%0"))
end

-- replace only whole words: "Boar" must not match "Boardwalk", "Харон" must not match inside a longer word
local function swap(s: string, list: any, cyrillic: boolean): string
	for _, pair in list do
		local from, to = pair[1], pair[2]
		if s:find(from, 1, true) then
			local out, pos = {}, 1
			while true do
				local a, b = s:find(from, pos, true)
				if not a then
					break
				end
				local nextCh, prev2, prev1 = s:sub(b + 1, b + 1), s:sub(math.max(a - 2, 1), a - 1), s:sub(a - 1, a - 1)
				local ok
				if cyrillic then
					ok = not nextCh:match("[\208\209]") and not (#prev2 == 2 and prev2:match("^[\208\209]"))
				else
					local lowerStart = from:match("^%l") ~= nil
					ok = not nextCh:match("%l") and not (lowerStart and prev1:match("%a")) and not (not lowerStart and prev1:match("%u"))
				end
				table.insert(out, s:sub(pos, a - 1))
				table.insert(out, if ok then to else from)
				pos = b + 1
			end
			table.insert(out, s:sub(pos))
			s = table.concat(out)
		end
	end
	return s
end

local function log(kind: string, inst: Instance, from: string, to: string)
	counts[kind] += 1
	print(("[%s] %s: %s -> %s"):format(kind, inst:GetFullName(), from, to))
end

local function changeText(inst: Instance, prop: string)
	local old = (inst :: any)[prop]
	local new = swap(old, TEXT, true)
	if new ~= old then
		log("text", inst, old, new)
		if APPLY then
			(inst :: any)[prop] = new
		end
	end
end

local function visit(inst: Instance)
	for key, value in inst:GetAttributes() do
		if type(value) == "string" then
			local new = value
			if ATTR[key] then
				new = ATTR[key][value] or value
			elseif not key:match("Id$") then
				new = swap(value, TEXT, true)
			end
			if new ~= value then
				log("attr", inst, key .. "=" .. value, new)
				if APPLY then
					inst:SetAttribute(key, new)
				end
			end
		end
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") then
		changeText(inst, "Text")
	elseif inst:IsA("ProximityPrompt") then
		changeText(inst, "ActionText")
		changeText(inst, "ObjectText")
	elseif inst:IsA("Humanoid") then
		changeText(inst, "DisplayName")
	end
	if inst:IsA("LuaSourceContainer") then
		local old = (inst :: any).Source
		local new = swap(swap(old, TOKENS, false), TEXT, true)
		if new ~= old then
			log("source", inst, "script text", "new names")
			local a, b = old:split("\n"), new:split("\n")
			for i, line in a do
				if line ~= b[i] then
					print(("    line %d: %s"):format(i, b[i]))
				end
			end
			if APPLY then
				Editor:UpdateSourceAsync(inst, function()
					return new
				end)
			end
		end
	end
	local newName = swap(swap(inst.Name, TOKENS, false), TEXT, true)
	if newName ~= inst.Name then
		local parent = inst.Parent
		local clash = parent and parent:FindFirstChild(newName)
		local assetFolder = parent and (parent.Name == "MutantModels" or parent.Name == "NPCModels" or parent.Name == "Artifacts" or parent.Name == "Anomalies")
		if clash and assetFolder then
			counts.skipped += 1
			warn(("[skipped] %s: %s already exists. Compare the two and delete the old one."):format(inst:GetFullName(), newName))
		else
			log("name", inst, inst.Name, newName)
			if APPLY then
				inst.Name = newName
			end
		end
	end
end

local zone = ReplicatedStorage:FindFirstChild("Zone")
local roots = {
	Workspace:FindFirstChild("ZoneWorld"),
	(zone and zone:FindFirstChild("WorldAssets")) :: any,
	ServerStorage:FindFirstChild("ZoneWorldAssets"),
	ServerScriptService:FindFirstChild("ZoneWorld"),
}
local all: { Instance } = {}
local seen: { [Instance]: boolean } = {}
local function add(inst: Instance)
	if not seen[inst] then
		seen[inst] = true
		table.insert(all, inst)
	end
end
for i = 1, 4 do
	local root = roots[i]
	if root then
		add(root)
		for _, d in root:GetDescendants() do
			add(d)
		end
	else
		warn("[missing] folder " .. i .. " of 4 was not found")
	end
end
-- tagged markers that sit outside those folders
for _, tag in { "Zone_Trader", "Zone_QuestGiver", "Zone_NpcSpawn", "Zone_MutantSpawn", "Zone_Anomaly", "Zone_ArtifactSpawn", "Zone_LootContainer", "Zone_RegionVolume", "Zone_SafeZone", "Zone_QuestObject", "Zone_PlayerSpawn", "Zone_Portal", "Zone_BlowoutShelter" } do
	for _, inst in CollectionService:GetTagged(tag) do
		add(inst)
	end
end

local recording = if APPLY then History:TryBeginRecording("ZoneRename", "Replace borrowed names") else nil
if APPLY and not recording then
	warn("[stopped] Studio could not start an undo step. Leave Play mode and run this again.")
	return
end
local ok, err = pcall(function()
	for _, inst in all do
		visit(inst)
	end
end)
if recording then
	History:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
if not ok then
	warn("[stopped early] " .. tostring(err) .. ". Press Ctrl+Z to undo the partial change.")
end

if APPLY then
	for _, inst in all do
		local function check(where: string, s: string)
			for _, p in LEFTOVER do
				if s:find(p) then
					warn(("[look at this] %s %s: %s"):format(inst:GetFullName(), where, s:sub(1, 120)))
					return
				end
			end
		end
		check("name", inst.Name)
		for key, value in inst:GetAttributes() do
			if type(value) == "string" then
				check(key, value)
			end
		end
		if inst:IsA("TextLabel") or inst:IsA("TextButton") then
			check("text", (inst :: any).Text)
		elseif inst:IsA("LuaSourceContainer") then
			for i, line in ((inst :: any).Source :: string):split("\n") do
				check("line " .. i, line)
			end
		end
	end
end
print(("%s: %d names, %d attributes, %d texts, %d scripts, %d duplicates skipped"):format(
	if APPLY then "Changed" else "Would change (nothing changed yet)", counts.name, counts.attr, counts.text, counts.source, counts.skipped))
