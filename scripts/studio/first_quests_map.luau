-- Правки карты по итогам прохождения начала сюжета пешком. Повторный запуск безопасен.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. После запуска сохранить место.
--
-- 1. Восточная автобаза: здания больше нет, см. motor_pool.luau.
-- 2. Депо (второе задание): четыре налётчика с дробовиками против стартового пистолета. Теперь трое рядовых и один налётчик.
-- 3. Два секача из ближнего логова сбегались на выстрелы в грызунов из первого задания. Теперь один, территория меньше.
local CollectionService = game:GetService("CollectionService")
local regions = workspace.ZoneWorld.Regions

local function marker(tag: string, id: string): Instance
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:GetAttribute("SpawnId") == id then
			return inst
		end
	end
	error("нет маркера " .. id)
end

local rail = marker("Zone_NpcSpawn", "rail_bandits_01")
rail:SetAttribute("NpcArchetype", "bandit_scout")
rail:SetAttribute("Count", 3)
local hooks = rail.Parent :: Instance
local leader = hooks:FindFirstChild("NpcSpawn_RailLeader")
if leader == nil then
	leader = rail:Clone() -- теги и атрибуты копируются вместе с маркером
	leader.Name = "NpcSpawn_RailLeader"
	leader.Parent = hooks
end
leader:SetAttribute("SpawnId", "rail_leader_01")
leader:SetAttribute("NpcArchetype", "bandit_raider")
leader:SetAttribute("Count", 1)
leader:SetAttribute("PatrolRadius", 20)

for _, den in CollectionService:GetTagged("Zone_MutantSpawn") do
	if den:GetAttribute("RegionId") == "drifters_camp" and (den:GetAttribute("MutantType") == "Tusker" or den:GetAttribute("MutantType") == "Boar") then
		den:SetAttribute("TerritoryRadius", 30)
		den:SetAttribute("Count", 1) -- по заданию «Охота на секача» зверь один
	end
end
return "готово"
