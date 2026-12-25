-- Численность врагов на пути сюжета. Группы ставились без расчёта на одного игрока: у деталей
-- декодера его встречали семеро сразу, и он погибал за 5–6 секунд с полным здоровьем.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")

local COUNT = {
	MutantSpawn_ResidentialCrawlers = 2, -- было 3
	NpcSpawn_ResidentialChoir = 3, -- было 4
	MutantSpawn_FactoryCrawlers = 2, -- было 3
	NpcSpawn_FactoryBandits = 3, -- было 4
	MutantSpawn_LabCrawlers = 2, -- было 3
	NpcSpawn_CentralChoir = 3, -- было 4
	NpcSpawn_ReactorChoir = 3, -- было 4
	NpcSpawn_WildMercs = 3, -- было 4
}

local left = table.clone(COUNT)
for _, tag in { "Zone_MutantSpawn", "Zone_NpcSpawn" } do
	for _, inst in CollectionService:GetTagged(tag) do
		local n = COUNT[inst.Name]
		if n then
			inst:SetAttribute("Count", n)
			left[inst.Name] = nil
		end
	end
end
assert(next(left) == nil, "нет метки " .. tostring(next(left)))
