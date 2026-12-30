--!strict
-- Таблицы лута. Имена контейнерных таблиц совпадают с CONTRACTS.md §2.6 (атрибут LootTable).
-- Денег в находках нет (решение владельца, 26.12.2026): их дают за задания, вещи можно продать торговцу.

local LootCore = require(script.Parent.Parent.Core.Loot)

type LootTable = LootCore.LootTable

local tables: { [string]: LootTable } = {}

local function e(id: string, min: number, max: number, weight: number, cond: { number }?): LootCore.LootEntry
	return { id = id, min = min, max = max, weight = weight, condition = cond }
end

local FOOD = {
	e("food_bread", 1, 2, 10),
	e("food_canned", 1, 1, 6),
	e("drink_water", 1, 2, 10),
	e("drink_energy", 1, 1, 3),
	e("drink_spirit", 1, 1, 4),
}

-- ============================================================ контейнеры (карта)

tables.village_basic = {
	rolls = { 1, 3 },
	emptyChance = 0.1,
	entries = {
		FOOD[1],
		FOOD[3],
		FOOD[5],
		e("med_bandage", 1, 2, 8),
		e("ammo_9x18", 8, 20, 8),
		e("loot_scrap", 1, 3, 6),
	},
}

tables.village_stash = {
	rolls = { 2, 4 },
	entries = {
		e("med_kit", 1, 1, 8),
		e("med_antirad", 1, 1, 5),
		e("ammo_9x18", 15, 30, 8),
		e("ammo_12g", 6, 12, 6),
		e("drink_energy", 1, 1, 4),
		e("helmet_gasmask", 1, 1, 2, { 0.4, 0.8 }),
		e("art_cinder", 1, 1, 1),
	},
}

tables.railway_cargo = {
	rolls = { 1, 3 },
	emptyChance = 0.15,
	entries = {
		e("loot_scrap", 1, 4, 12),
		FOOD[2],
		e("ammo_12g", 4, 10, 6),
		e("ammo_545", 10, 25, 3),
		e("med_bandage", 1, 2, 5),
	},
}

tables.swamp_cache = {
	rolls = { 1, 3 },
	entries = {
		e("drink_spirit", 1, 2, 8),
		e("med_antirad", 1, 1, 6),
		e("ammo_12g", 6, 12, 6),
		e("shotgun_hound", 1, 1, 2, { 0.3, 0.7 }),
		e("art_veinroot", 1, 1, 1),
	},
}

tables.scrap_tech = {
	rolls = { 1, 4 },
	emptyChance = 0.2,
	entries = {
		e("loot_scrap", 2, 5, 14),
		e("drink_energy", 1, 1, 3),
		e("ammo_9x18", 5, 15, 4),
	},
}

-- Вершины радиоактивных холмов: туда лезут с антирадом, поэтому и лежит там не хлам.
tables.scrap_hill = {
	rolls = { 2, 3 },
	guaranteed = { e("med_antirad", 1, 2, 1) },
	entries = {
		e("loot_scrap", 3, 6, 8),
		e("ammo_939", 10, 20, 4),
		e("ammo_12g", 6, 14, 4),
		e("med_kit_army", 1, 1, 3),
		e("art_veinroot", 1, 1, 1),
	},
}

tables.factory_industrial = {
	rolls = { 2, 3 },
	entries = {
		e("loot_scrap", 2, 4, 8),
		e("ammo_545", 15, 30, 6),
		e("smg_kestrel", 1, 1, 2, { 0.3, 0.8 }),
		e("rifle_aks74u", 1, 1, 1, { 0.3, 0.7 }),
		e("ammo_45", 8, 16, 2),
		e("ammo_45_ap", 3, 6, 1),
		e("helmet_gasmask", 1, 1, 3, { 0.5, 0.9 }),
		e("med_kit", 1, 1, 4),
	},
}

tables.military_armory = {
	rolls = { 2, 4 },
	entries = {
		e("ammo_545", 20, 45, 10),
		e("ammo_762", 10, 20, 4),
		e("rifle_kvr", 1, 1, 3, { 0.4, 0.9 }),
		e("ammo_939", 10, 20, 2),
		e("ammo_556", 20, 40, 4),
		e("rifle_aks74u", 1, 1, 2, { 0.4, 0.9 }),
		e("ammo_vog", 1, 3, 2),
		e("ammo_545_ap", 7, 15, 3),
		e("ammo_556_ap", 7, 13, 1),
		e("helmet_combat", 1, 1, 3, { 0.5, 1 }),
		e("armor_garrison", 1, 1, 1, { 0.4, 0.8 }),
		e("med_kit_army", 1, 1, 5),
	},
}

tables.forest_hunter = {
	rolls = { 1, 3 },
	entries = {
		e("ammo_12g", 6, 14, 8),
		e("ammo_12g_slug", 2, 5, 3),
		e("shotgun_chaser", 1, 1, 1, { 0.4, 0.8 }),
		e("loot_hide", 1, 2, 6),
		e("loot_tusk", 1, 1, 3),
		e("food_canned", 1, 2, 6),
		e("knife_field", 1, 1, 2, { 0.5, 1 }),
	},
}

tables.residential_apartment = {
	rolls = { 1, 3 },
	emptyChance = 0.15,
	entries = {
		FOOD[1],
		FOOD[2],
		FOOD[4],
		e("med_kit", 1, 1, 4),
		e("med_antirad", 1, 1, 4),
		e("ammo_9x18", 10, 20, 4),
		e("ammo_45", 8, 16, 2),
		e("loot_scrap", 1, 2, 5),
	},
}

tables.lab_classified = {
	rolls = { 2, 4 },
	entries = {
		e("med_antirad", 1, 2, 8),
		e("med_kit_army", 1, 2, 6),
		e("armor_hazmat", 1, 1, 1, { 0.5, 0.9 }),
		e("art_moonglass", 1, 1, 2),
		e("art_stormheart", 1, 1, 1),
		e("ammo_762", 10, 20, 4),
		e("ammo_939", 10, 25, 4),
		e("ammo_gauss", 2, 4, 1),
	},
}

tables.central_legendary = {
	rolls = { 3, 5 },
	entries = {
		e("dmr_lance", 1, 1, 2, { 0.6, 1 }),
		e("rifle_val", 1, 1, 2, { 0.6, 1 }),
		e("rifle_gauss", 1, 1, 0.6, { 0.4, 0.8 }),
		e("rifle_vintar", 1, 1, 1.5, { 0.6, 1 }),
		e("launcher_rg6", 1, 1, 1, { 0.6, 1 }),
		e("ammo_gauss", 3, 8, 3),
		e("ammo_vog", 2, 5, 3),
		e("ammo_og7", 1, 2, 2),
		e("ammo_556", 30, 60, 3),
		e("ammo_939", 20, 40, 5),
		e("armor_hazmat", 1, 1, 2, { 0.7, 1 }),
		e("armor_exo", 1, 1, 0.3, { 0.4, 0.7 }), -- около 4 % на ящик
		e("art_stormheart", 1, 1, 3),
		e("art_moonglass", 1, 1, 3),
		e("art_shellstone", 1, 1, 3),
		e("art_soul", 1, 1, 1),
		e("art_goldfish", 1, 1, 1),
		e("ammo_762", 20, 40, 6),
		e("med_kit_army", 2, 3, 6),
	},
}

-- Запертое: ключ надо найти, поэтому пустым ящик не бывает и внутри всегда есть за чем идти.
tables.locked_armory = {
	rolls = { 1, 2 },
	guaranteed = {
		e("ammo_762", 20, 30, 1),
		e("ammo_545", 60, 90, 1),
		e("grenade_burr", 2, 3, 1),
	},
	entries = {
		e("rifle_val", 1, 1, 2, { 0.6, 0.9 }),
		e("mg_pkm", 1, 1, 1.5, { 0.6, 0.9 }),
		e("launcher_rg6", 1, 1, 1, { 0.6, 0.9 }),
		e("ammo_vog", 3, 6, 3),
		e("ammo_939", 20, 40, 3),
		e("mod_sight", 1, 1, 3),
		e("mod_drum", 1, 1, 3),
		e("helmet_combat", 1, 1, 3, { 0.8, 1 }),
		e("med_kit_army", 1, 2, 4),
	},
}

tables.locked_store = {
	rolls = { 2, 3 },
	guaranteed = {
		e("food_canned", 3, 5, 1),
		e("drink_energy", 2, 4, 1),
		e("med_kit", 1, 2, 1),
	},
	entries = {
		e("ammo_12g", 20, 40, 4),
		e("ammo_9x18", 40, 70, 4),
		e("med_antirad", 2, 3, 4),
		e("helmet_gasmask", 1, 1, 2, { 0.8, 1 }),
		e("mod_choke", 1, 1, 2),
	},
}

tables.locked_ship = {
	rolls = { 1, 2 },
	guaranteed = {
		e("art_veinroot", 1, 1, 1),
		e("drink_spirit", 2, 3, 1),
	},
	entries = {
		e("ammo_12g", 20, 30, 4),
		e("med_kit_army", 1, 2, 4),
		e("mod_damper", 1, 1, 2),
		e("tool_detector", 1, 1, 1),
	},
}

tables.locked_lab = {
	rolls = { 2, 3 },
	guaranteed = {
		e("art_stormheart", 1, 1, 1),
		e("med_kit_army", 1, 2, 1),
	},
	entries = {
		e("armor_hazmat", 1, 1, 2, { 0.8, 1 }),
		e("art_moonglass", 1, 1, 3),
		e("med_antirad", 2, 4, 5),
		e("ammo_762", 20, 40, 4),
	},
}

-- Логово в погребе: там лежит снаряжение отряда, который ушёл в деревню и не вернулся.
tables.hamlet_lair = {
	rolls = { 2, 3 },
	guaranteed = {
		e("med_kit_army", 1, 2, 1),
		e("ammo_939", 20, 40, 1),
	},
	entries = {
		e("rifle_val", 1, 1, 2, { 0.5, 0.8 }),
		e("rifle_vintar", 1, 1, 1, { 0.5, 0.8 }),
		e("ammo_vog", 2, 4, 3),
		e("ammo_556", 30, 60, 4),
		e("helmet_combat", 1, 1, 2, { 0.6, 1 }),
		e("art_soul", 1, 1, 1),
	},
}

-- Площадка водонапорной башни: снайперская лёжка.
tables.hamlet_tower = {
	rolls = { 1, 2 },
	guaranteed = { e("ammo_762", 20, 40, 1) },
	entries = {
		e("med_kit", 1, 2, 4),
		e("food_canned", 1, 2, 4),
		e("ammo_939", 10, 20, 3),
		e("rifle_vintar", 1, 1, 1, { 0.5, 0.9 }),
	},
}

-- Сундук главаря в конторе «Тёмной долины».
tables.valley_boss = {
	rolls = { 2, 3 },
	guaranteed = {
		e("med_kit_army", 1, 1, 1),
		e("ammo_545", 30, 60, 1),
	},
	entries = {
		e("ammo_12g", 10, 24, 5),
		e("ammo_762", 10, 30, 4),
		e("ammo_556", 20, 40, 3),
		e("helmet_combat", 1, 1, 1, { 0.5, 0.9 }),
		e("art_veinroot", 1, 1, 1),
	},
}

-- Схрон под трибунами стадиона: туда идут за гаусс-пушкой.
tables.locked_stadium = {
	rolls = { 2, 3 },
	guaranteed = {
		e("rifle_gauss", 1, 1, 1, { 0.7, 0.9 }),
		e("ammo_gauss", 8, 12, 1),
		e("med_kit_army", 1, 2, 1),
	},
	entries = {
		e("ammo_vog", 3, 6, 3),
		e("ammo_og7", 1, 2, 2),
		e("ammo_762", 30, 60, 3),
		e("art_nightstar", 1, 1, 1),
		e("med_antirad", 2, 3, 3),
	},
}

tables.medical_box = {
	rolls = { 1, 3 },
	entries = {
		e("med_bandage", 1, 3, 10),
		e("med_kit", 1, 1, 7),
		e("med_kit_army", 1, 1, 2),
		e("med_antirad", 1, 1, 5),
	},
}

-- Тайники, о которых узнают из записей в КПК (Data/Stashes). Пустыми не бывают.
tables.stash_near = {
	rolls = { 2, 3 },
	guaranteed = { e("med_kit", 1, 2, 1), e("ammo_9x18", 30, 50, 1) },
	entries = {
		e("ammo_12g", 12, 20, 6),
		e("ammo_545", 30, 45, 5),
		e("med_antirad", 1, 2, 5),
		e("grenade_burr", 1, 2, 4),
		e("mod_mag_pistol", 1, 1, 3),
		e("mod_choke", 1, 1, 3),
		e("mod_damper", 1, 1, 2),
		e("helmet_gasmask", 1, 1, 2, { 0.6, 0.9 }),
		e("art_cinder", 1, 1, 2),
	},
}

tables.stash_mid = {
	rolls = { 2, 3 },
	guaranteed = { e("med_kit_army", 1, 1, 1), e("ammo_545", 45, 75, 1) },
	entries = {
		e("ammo_939", 20, 40, 5),
		e("ammo_556", 30, 60, 5),
		e("ammo_762", 15, 30, 5),
		e("ammo_vog", 2, 4, 3),
		e("grenade_burr", 2, 3, 4),
		e("mod_sight", 1, 1, 3),
		e("mod_drum", 1, 1, 2),
		e("mod_comp_soviet", 1, 1, 3),
		e("mod_gp25", 1, 1, 1),
		e("helmet_combat", 1, 1, 2, { 0.6, 0.9 }),
		e("art_veinroot", 1, 1, 2),
		e("art_shellstone", 1, 1, 2),
	},
}

tables.stash_far = {
	rolls = { 3, 4 },
	guaranteed = { e("med_kit_army", 2, 2, 1), e("ammo_762", 30, 60, 1) },
	entries = {
		e("ammo_939", 40, 60, 5),
		e("ammo_556", 60, 90, 5),
		e("ammo_vog", 3, 6, 3),
		e("ammo_gauss", 2, 5, 1),
		e("mod_pso1", 1, 1, 2),
		e("mod_susat", 1, 1, 2),
		e("mod_comp_nato", 1, 1, 3),
		e("mod_mag_val", 1, 1, 2),
		e("mod_mag_762", 1, 1, 2),
		e("mod_mag_nato", 1, 1, 2),
		e("mod_m203", 1, 1, 1),
		e("art_moonglass", 1, 1, 2),
		e("art_stormheart", 1, 1, 2),
		e("art_soul", 1, 1, 1),
	},
}

-- ============================================================ лут на земле

tables.ground_junk = {
	rolls = { 1, 1 },
	entries = { e("loot_scrap", 1, 2, 10), FOOD[1], FOOD[3], e("ammo_9x18", 4, 10, 6), e("med_bandage", 1, 1, 5) },
}

tables.supply_drop = {
	rolls = { 3, 5 },
	guaranteed = { e("med_kit_army", 1, 1, 1) },
	entries = {
		e("ammo_545", 30, 60, 8),
		e("ammo_762", 10, 20, 5),
		e("ammo_556", 30, 60, 5),
		e("ammo_vog", 2, 4, 3),
		e("ammo_og7", 1, 1, 1),
		e("med_antirad", 1, 2, 8),
		e("food_canned", 2, 3, 6),
		e("drink_water", 2, 3, 6),
		e("rifle_kvr", 1, 1, 2, { 0.6, 1 }),
		e("helmet_combat", 1, 1, 2, { 0.6, 1 }),
	},
}

-- Награды за события (Data/Events): вещи, а не деньги.
tables.event_thanks = {
	rolls = { 2, 3 },
	entries = {
		e("med_kit", 1, 1, 8),
		e("med_bandage", 2, 3, 6),
		e("ammo_545", 30, 45, 8),
		e("ammo_12g", 10, 16, 5),
		e("med_antirad", 1, 1, 6),
		e("food_canned", 1, 2, 5),
		e("drink_energy", 1, 2, 5),
		e("grenade_burr", 1, 2, 4),
	},
}

tables.event_lair = {
	rolls = { 3, 4 },
	guaranteed = { e("med_kit", 1, 1, 1) },
	entries = {
		e("ammo_12g", 12, 20, 6),
		e("ammo_545", 30, 60, 6),
		e("art_veinroot", 1, 1, 3),
		e("art_shellstone", 1, 1, 2),
		e("tool_detector", 1, 1, 1),
		e("helmet_gasmask", 1, 1, 2, { 0.4, 0.8 }),
		e("shotgun_hound", 1, 1, 2, { 0.4, 0.8 }),
		e("med_antirad", 1, 2, 6),
	},
}

tables.event_crash = {
	rolls = { 4, 6 },
	guaranteed = { e("med_kit_army", 1, 2, 1) },
	entries = {
		e("ammo_545", 60, 90, 8),
		e("ammo_762", 15, 30, 6),
		e("ammo_939", 20, 40, 5),
		e("ammo_vog", 2, 4, 3),
		e("grenade_burr", 2, 3, 5),
		e("rifle_aks74u", 1, 1, 3, { 0.5, 0.9 }),
		e("rifle_kvr", 1, 1, 3, { 0.5, 0.9 }),
		e("rifle_val", 1, 1, 1, { 0.4, 0.8 }),
		e("armor_garrison", 1, 1, 2, { 0.4, 0.8 }),
		e("mod_sight", 1, 1, 2),
		e("med_antirad", 1, 2, 5),
	},
}

-- ============================================================ трупы

tables.corpse_gnawer = {
	rolls = { 1, 1 }, -- шкура есть всегда: на это опирается задание «Шкуры на выделку»
	entries = { e("loot_hide", 1, 1, 1) },
}

tables.corpse_tusker = {
	rolls = { 1, 1 },
	entries = { e("loot_tusk", 1, 1, 3), e("loot_hide", 1, 1, 1) },
}

tables.corpse_mutant = {
	rolls = { 0, 1 },
	entries = { e("loot_hide", 1, 1, 3), e("loot_tusk", 1, 1, 1) },
}

tables.corpse_mutant_rare = {
	rolls = { 1, 2 },
	entries = { e("loot_tusk", 1, 2, 3), e("loot_hide", 1, 2, 2) },
}

tables.corpse_behemoth = {
	rolls = { 2, 3 },
	entries = { e("loot_hide", 2, 3, 5), e("loot_tusk", 1, 2, 3), e("art_shellstone", 1, 1, 1) },
}

-- Оружия здесь нет: с тела всегда можно забрать то, что было в руках (LootService.carried).
tables.corpse_drifter = {
	rolls = { 1, 2 },
	entries = {
		e("ammo_9x18", 6, 16, 8),
		e("food_bread", 1, 1, 4),
		e("med_bandage", 1, 1, 4),
		e("drink_spirit", 1, 1, 2),
	},
}

tables.corpse_drifter_rich = {
	rolls = { 1, 3 },
	entries = {
		e("ammo_545", 10, 25, 8),
		e("ammo_556", 10, 25, 3),
		e("med_kit", 1, 1, 4),
		e("food_canned", 1, 1, 4),
		e("med_antirad", 1, 1, 2),
	},
}

tables.corpse_scavenger = {
	rolls = { 1, 2 },
	entries = {
		e("ammo_9x18", 6, 18, 8),
		e("ammo_12g", 3, 8, 5),
		e("ammo_45", 5, 10, 1),
		e("ammo_12g_slug", 1, 3, 1),
		e("drink_spirit", 1, 1, 4),
		e("loot_scrap", 1, 2, 3),
	},
}

tables.corpse_military = {
	rolls = { 1, 3 },
	entries = {
		e("ammo_545", 15, 30, 10),
		e("ammo_556", 10, 20, 3),
		e("ammo_545_ap", 5, 10, 2),
		e("med_kit_army", 1, 1, 3),
		e("helmet_combat", 1, 1, 1, { 0.3, 0.7 }),
	},
}

tables.corpse_exo = {
	rolls = { 2, 3 },
	entries = {
		e("ammo_939", 15, 30, 8),
		e("ammo_939_ap", 5, 10, 2),
		e("ammo_762", 15, 30, 3),
		e("med_kit_army", 1, 2, 6),
		e("med_antirad", 1, 1, 3),
		e("drink_energy", 1, 2, 4),
		e("art_nightstar", 1, 1, 1),
		e("armor_exo", 1, 1, 1, { 0.15, 0.35 }),
	},
}

tables.corpse_scientist = {
	rolls = { 1, 2 },
	entries = { e("med_antirad", 1, 2, 6), e("med_kit", 1, 1, 4), e("drink_energy", 1, 1, 3) },
}

-- ============================================================ API

local aliases: { [string]: string } = {
	pripyat_apartment = "residential_apartment", -- временный алиас (CONTRACTS §2.6)
}

local LootTables = {}

function LootTables.get(name: string?): LootTable?
	if name == nil then
		return nil
	end
	return tables[name] or tables[aliases[name] or ""]
end

function LootTables.all(): { [string]: LootTable }
	return tables
end

return LootTables
