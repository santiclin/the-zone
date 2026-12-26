--!strict
-- Стартовый состав отрядов фоновой симуляции.

export type SquadDef = {
	id: string,
	archetype: string,
	faction: string,
	size: number,
	home: string,
	maxTier: number, -- дальше этого уровня опасности отряд сам не идёт
	nocturnal: boolean?, -- активен ночью, днём отлёживается
	respawn: number, -- секунд до замены погибшего отряда
}

-- Бродяги начинают в лагере: со станции они сами расстреливали блокпост у моста, и игроку ничего не оставалось.
local defs: { SquadDef } = {
	{
		id = "drifters_a",
		archetype = "rookie_drifter",
		faction = "Drifters",
		size = 3,
		home = "drifters_camp",
		maxTier = 2,
		respawn = 900,
	},
	{
		id = "drifters_b",
		archetype = "veteran_drifter",
		faction = "Drifters",
		size = 3,
		home = "drifters_camp",
		maxTier = 4,
		respawn = 1200,
	},
	{
		id = "scavengers_a",
		archetype = "bandit_scout",
		faction = "Scavengers",
		size = 4,
		home = "vehicle_graveyard",
		maxTier = 2,
		respawn = 900,
	},
	{
		id = "scavengers_b",
		archetype = "bandit_raider",
		faction = "Scavengers",
		size = 3,
		home = "abandoned_factory",
		maxTier = 3,
		respawn = 1200,
	},
	{
		id = "garrison_a",
		archetype = "military_patrol",
		faction = "Garrison",
		size = 4,
		home = "military_base",
		maxTier = 3,
		respawn = 1500,
	},
	{
		id = "bulwark_a",
		archetype = "veteran_drifter",
		faction = "Bulwark",
		size = 3,
		home = "dead_forest",
		maxTier = 5,
		respawn = 1500,
	},
	{
		id = "choir_a",
		archetype = "veteran_drifter",
		faction = "Choir",
		size = 3,
		home = "central_zone",
		maxTier = 5,
		respawn = 1500,
	},
	{
		id = "gnawers_a",
		archetype = "mut_gnawer",
		faction = "Mutants",
		size = 5,
		home = "railway_station",
		maxTier = 3,
		respawn = 600,
	},
	{
		id = "tuskers_a",
		archetype = "mut_tusker",
		faction = "Mutants",
		size = 2,
		home = "swamps",
		maxTier = 3,
		respawn = 900,
	},
	{
		id = "howlers_a",
		archetype = "mut_howler",
		faction = "Mutants",
		size = 4,
		home = "radar",
		maxTier = 5,
		nocturnal = true,
		respawn = 900,
	},
	{
		id = "crawlers_a",
		archetype = "mut_crawler",
		faction = "Mutants",
		size = 3,
		home = "residential_district",
		maxTier = 5,
		nocturnal = true,
		respawn = 1200,
	},
}

return defs
