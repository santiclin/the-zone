--!strict
-- Торговцы и квестодатели.
-- Zone_Trader: TraderId ищется в byId; иначе используется InventoryPool + DisplayName с маркера.

export type StockEntry = { id: string, count: number, condition: number? }

export type Pool = {
	id: string,
	stock: { StockEntry },
	buysCategories: { string },
}

export type TraderDef = {
	id: string,
	name: string,
	faction: string,
	pool: string,
	greeting: string,
	buyMultiplier: number,
	sellMultiplier: number,
	canRepair: boolean,
	workshop: { [string]: number }?, -- категория предмета -> какую ступень улучшений умеет делать
}

export type GiverDef = {
	id: string,
	name: string,
	faction: string,
	greeting: string,
}

local pools: { [string]: Pool } = {
	village_starter = {
		id = "village_starter",
		buysCategories = { "Weapon", "Ammo", "Armor", "Helmet", "Consumable", "Artifact", "Misc" },
		stock = {
			{ id = "food_bread", count = 15 },
			{ id = "food_canned", count = 10 },
			{ id = "drink_water", count = 15 },
			{ id = "drink_energy", count = 5 },
			{ id = "drink_spirit", count = 8 },
			{ id = "med_bandage", count = 15 },
			{ id = "med_kit", count = 8 },
			{ id = "med_antirad", count = 8 },
			{ id = "ammo_9x18", count = 300 },
			{ id = "ammo_12g", count = 120 },
			{ id = "ammo_545", count = 360 }, -- автомат даёт пятое задание, дальше весь сюжет идёт с ним: хватает на два похода до завоза
			{ id = "ammo_9x18_ap", count = 40 },
			{ id = "ammo_12g_slug", count = 20 },
			{ id = "knife_field", count = 2, condition = 1 },
			{ id = "pistol_vektor", count = 2, condition = 1 },
			{ id = "shotgun_hound", count = 1, condition = 0.9 },
			{ id = "smg_kestrel", count = 1, condition = 0.85 },
			{ id = "rifle_aks74u", count = 1, condition = 0.8 },
			{ id = "armor_jacket", count = 2, condition = 1 },
			{ id = "armor_raincoat", count = 1, condition = 0.95 },
			{ id = "armor_drifter", count = 1, condition = 0.9 },
			{ id = "helmet_gasmask", count = 2, condition = 1 },
			{ id = "tool_bolt", count = 100 },
			{ id = "tool_detector", count = 1 },
			{ id = "grenade_burr", count = 3 },
			{ id = "mod_choke", count = 1 },
			{ id = "mod_damper", count = 1 },
			{ id = "mod_comp_soviet", count = 1 },
			{ id = "mod_mag_pistol", count = 2 },
		},
	},
	-- Дальний север: патроны под стволы Припяти и лекарства, оружия мало
	skadovsk_supply = {
		id = "skadovsk_supply",
		buysCategories = { "Weapon", "Ammo", "Armor", "Helmet", "Consumable", "Artifact", "Misc" },
		stock = {
			{ id = "tool_binoculars", count = 1 },
			{ id = "tool_nvg", count = 1 },
			{ id = "food_canned", count = 15 },
			{ id = "drink_water", count = 15 },
			{ id = "drink_spirit", count = 20 },
			{ id = "med_bandage", count = 15 },
			{ id = "med_kit", count = 8 },
			{ id = "med_kit_army", count = 3 },
			{ id = "med_antirad", count = 12 },
			{ id = "ammo_12g", count = 80 },
			{ id = "ammo_545", count = 240 },
			{ id = "ammo_939", count = 120 },
			{ id = "ammo_556", count = 180 },
			{ id = "ammo_762", count = 60 },
			{ id = "ammo_545_ap", count = 60 },
			{ id = "ammo_556_ap", count = 60 },
			{ id = "ammo_939_ap", count = 40 },
			{ id = "ammo_12g_slug", count = 20 },
			{ id = "ammo_vog", count = 6 },
			{ id = "ammo_m209", count = 6 },
			{ id = "armor_raincoat", count = 1, condition = 0.9 },
			{ id = "helmet_gasmask", count = 1, condition = 0.9 },
			{ id = "tool_bolt", count = 60 },
			{ id = "grenade_burr", count = 4 },
			{ id = "mod_pso1", count = 1 },
			{ id = "mod_susat", count = 1 },
			{ id = "mod_mag_val", count = 1 },
			{ id = "mod_mag_nato", count = 1 },
			{ id = "mod_mag_762", count = 1 },
		},
	},
	-- Середина карты: пополнить запас перед лесом, жилым районом и реактором
	tavern_supply = {
		id = "tavern_supply",
		buysCategories = { "Weapon", "Ammo", "Armor", "Helmet", "Consumable", "Artifact", "Misc" },
		stock = {
			{ id = "tool_binoculars", count = 1 },
			{ id = "food_bread", count = 15 },
			{ id = "food_canned", count = 15 },
			{ id = "drink_water", count = 15 },
			{ id = "drink_energy", count = 8 },
			{ id = "drink_spirit", count = 15 },
			{ id = "med_bandage", count = 15 },
			{ id = "med_kit", count = 10 },
			{ id = "med_antirad", count = 8 },
			{ id = "ammo_9x18", count = 240 },
			{ id = "ammo_12g", count = 80 },
			{ id = "ammo_545", count = 360 },
			{ id = "ammo_939", count = 60 },
			{ id = "shotgun_chaser", count = 1, condition = 0.9 },
			{ id = "ammo_45", count = 80 },
			{ id = "ammo_9x18_ap", count = 40 },
			{ id = "ammo_45_ap", count = 30 },
			{ id = "ammo_545_ap", count = 60 },
			{ id = "ammo_556_ap", count = 60 },
			{ id = "ammo_12g_slug", count = 30 },
			{ id = "pistol_hawk", count = 1, condition = 0.95 },
			{ id = "ammo_556", count = 180 },
			{ id = "ammo_vog", count = 8 },
			{ id = "ammo_m209", count = 8 },
			{ id = "rifle_tr301", count = 1, condition = 0.9 },
			{ id = "armor_assault", count = 1, condition = 0.95 },
			{ id = "tool_bolt", count = 60 },
			{ id = "grenade_burr", count = 4 },
			{ id = "mod_pso1", count = 1 },
			{ id = "mod_susat", count = 1 },
			{ id = "mod_gp25", count = 1 },
			{ id = "mod_m203", count = 1 },
			{ id = "mod_comp_soviet", count = 1 },
			{ id = "mod_comp_nato", count = 1 },
			{ id = "mod_mag_pistol", count = 1 },
			{ id = "mod_mag_val", count = 1 },
			{ id = "mod_mag_nato", count = 1 },
		},
	},
	military_supply = {
		id = "military_supply",
		buysCategories = { "Weapon", "Ammo", "Armor", "Helmet", "Consumable" },
		stock = {
			{ id = "tool_binoculars", count = 2 },
			{ id = "tool_nvg", count = 1 },
			{ id = "ammo_545", count = 300 },
			{ id = "ammo_762", count = 120 },
			{ id = "ammo_545_ap", count = 120 },
			{ id = "ammo_939_ap", count = 60 },
			{ id = "med_kit_army", count = 6 },
			{ id = "food_canned", count = 10 },
			{ id = "rifle_kvr", count = 2, condition = 1 },
			{ id = "ammo_939", count = 120 },
			{ id = "dmr_lance", count = 1, condition = 1 },
			{ id = "rifle_val", count = 1, condition = 1 },
			{ id = "rifle_vintar", count = 1, condition = 1 },
			{ id = "mg_pkm", count = 1, condition = 1 },
			{ id = "launcher_rg6", count = 1, condition = 1 },
			{ id = "ammo_vog", count = 12 },
			{ id = "ammo_m209", count = 12 },
			{ id = "launcher_rpg7", count = 1, condition = 1 },
			{ id = "ammo_og7", count = 4 },
			{ id = "helmet_combat", count = 2, condition = 1 },
			{ id = "grenade_burr", count = 10 },
			{ id = "mod_sight", count = 2 },
			{ id = "mod_pso1", count = 2 },
			{ id = "mod_susat", count = 2 },
			{ id = "mod_gp25", count = 2 },
			{ id = "mod_m203", count = 2 },
			{ id = "mod_comp_soviet", count = 2 },
			{ id = "mod_comp_nato", count = 2 },
			{ id = "mod_drum", count = 2 },
			{ id = "mod_mag_val", count = 2 },
			{ id = "mod_mag_nato", count = 2 },
			{ id = "mod_mag_762", count = 2 },
			{ id = "mod_damper", count = 1 },
			{ id = "armor_garrison", count = 1, condition = 1 },
			{ id = "armor_exo", count = 1, condition = 0.9 },
		},
	},
	research_lab = {
		id = "research_lab",
		buysCategories = { "Artifact", "Misc", "Consumable" },
		stock = {
			{ id = "ammo_545", count = 120 }, -- отсюда уходят в «Бету»: вернуться с пустым автоматом можно только через всю карту
			{ id = "med_bandage", count = 8 },
			{ id = "drink_water", count = 6 },
			{ id = "med_antirad", count = 15 },
			{ id = "med_kit_army", count = 4 },
			{ id = "drink_energy", count = 10 },
			{ id = "helmet_gasmask", count = 3, condition = 1 },
			{ id = "tool_detector", count = 2 },
			{ id = "armor_hazmat", count = 1, condition = 1 },
			{ id = "ammo_gauss", count = 10 },
		},
	},
}

local traders: { [string]: TraderDef } = {
	trader_yakov = {
		id = "trader_yakov",
		name = "Пидорович",
		faction = "Drifters",
		pool = "village_starter",
		greeting = "Ну, заходи, раз пришёл. Деньги есть — товар будет.",
		buyMultiplier = 1.0,
		sellMultiplier = 0.5,
		canRepair = true,
		workshop = { Weapon = 1, Armor = 1, Helmet = 1 },
	},
	trader_garrison = {
		id = "trader_garrison",
		name = "Прапорщик Сомов",
		faction = "Garrison",
		pool = "military_supply",
		greeting = "Документы потом. Чего надо?",
		buyMultiplier = 1.15,
		sellMultiplier = 0.4,
		canRepair = true,
		workshop = { Weapon = 2, Armor = 1, Helmet = 2 },
	},
	-- Раньше только давал задания, поэтому id остался прежним: он записан в сохранениях.
	giver_tavern = {
		id = "giver_tavern",
		name = "Матвей Бодяг",
		faction = "Drifters",
		pool = "tavern_supply",
		greeting = "Садись, грейся. Патроны и бинты — под стойкой.",
		buyMultiplier = 1.15,
		sellMultiplier = 0.45,
		canRepair = true,
	},
	trader_skadovsk = {
		id = "trader_skadovsk",
		name = "Кохан",
		faction = "Drifters",
		pool = "skadovsk_supply",
		greeting = "Заходи на борт, сухопутный. Течёт только в трюме.",
		buyMultiplier = 1.2,
		sellMultiplier = 0.5,
		canRepair = true,
	},
	trader_lab = {
		id = "trader_lab",
		name = "Доктор Вельц",
		faction = "Researchers",
		pool = "research_lab",
		greeting = "Принесли образцы? Плачу щедро за всё, что светится.",
		buyMultiplier = 1.05,
		sellMultiplier = 0.6,
		canRepair = false,
		workshop = { Armor = 2, Helmet = 1 },
	},
}

local givers: { [string]: GiverDef } = {
	-- говорит из-за пульта, на карте его нет (FinaleService)
	choir_voice = {
		id = "choir_voice",
		name = "О-Сознание",
		faction = "Choir",
		greeting = "Здравствуй, Стрелок.",
	},
	-- Монолит, на карте это сам камень (FinaleService)
	stone_voice = {
		id = "stone_voice",
		name = "Монолит",
		faction = "Choir",
		greeting = "Подойди.",
	},
	giver_medic = {
		id = "giver_medic",
		name = "Мама македонки",
		faction = "Drifters",
		greeting = "Раненых много, лекарств мало. Поможешь?",
	},
	giver_tower = {
		id = "giver_tower",
		name = "Связист Гена",
		faction = "Drifters",
		greeting = "Вышка молчит третью неделю. Без связи мы тут как слепые.",
	},
	giver_wolf = {
		id = "giver_wolf",
		name = "Крейн",
		faction = "Drifters",
		greeting = "Садись к огню. Спрашивай, пока время есть.",
	},
	giver_arena = {
		id = "giver_arena",
		name = "Арни",
		faction = "Drifters",
		greeting = "Драться пришёл или посмотреть?",
	},
	giver_mole = {
		id = "giver_mole",
		name = "Крот",
		faction = "Drifters",
		greeting = "Тихо. Говори, но от окна отойди.",
	},
	giver_voronin = {
		id = "giver_voronin",
		name = "Воронин",
		faction = "Bulwark",
		greeting = "Стой, где стоишь. Оружие вниз. Теперь говори.",
	},
	giver_lukash = {
		id = "giver_lukash",
		name = "Лукаш",
		faction = "Freedom",
		greeting = "Подсаживайся. Чужие у нас к вечеру тоже свои.",
	},
	giver_doctor = {
		id = "giver_doctor",
		name = "Доктор",
		faction = "Drifters",
		greeting = "Входи. Сапоги можешь не снимать, пол и так болотный.",
	},
	-- проводники: разговор ведёт GuideService, лагеря в Data/Guides
	guide_village = {
		id = "guide_village",
		name = "Компас",
		faction = "Drifters",
		greeting = "Бродишь? Могу провести. Ноги у меня казённые, берегу их меньше, чем голову.",
	},
	guide_swamps = {
		id = "guide_swamps",
		name = "Гать",
		faction = "Drifters",
		greeting = "Сюда все приходят мокрые. Со мной уходят сухие.",
	},
	guide_crossroads = {
		id = "guide_crossroads",
		name = "Верста",
		faction = "Drifters",
		greeting = "Перекрёсток на то и перекрёсток, чтобы было кого спросить про дорогу.",
	},
	guide_works = {
		id = "guide_works",
		name = "Обходчик",
		faction = "Drifters",
		greeting = "Тише. Завод эхо любит. Идти куда собрался?",
	},
	guide_yantar = {
		id = "guide_yantar",
		name = "Поводырь",
		faction = "Drifters",
		greeting = "Не смотри долго на озеро. Говори, куда тебя вывести.",
	},
	guide_zaton = {
		id = "guide_zaton",
		name = "Лоцман",
		faction = "Drifters",
		greeting = "Заблудился, сухопутный? Вывезу. То есть выведу, привычка.",
	},
}

-- Временные алиасы значений с карты (CONTRACTS §5.6).
local traderAliases: { [string]: string } = {
	trader_sidor = "trader_yakov",
	trader_haron = "trader_yakov",
}
local poolAliases: { [string]: string } = {
	cordon_starter = "village_starter",
}

local Traders = {}

function Traders.get(id: string?): TraderDef?
	if id == nil then
		return nil
	end
	return traders[id] or traders[traderAliases[id] or ""]
end

-- Кто делает ступень tier для предметов этой категории (для подсказки «сходите к …»).
function Traders.masterFor(category: string, tier: number): string?
	local best: string? = nil
	for _, def in traders do
		if def.workshop and (def.workshop[category] or 0) >= tier and (best == nil or def.name < best) then
			best = def.name
		end
	end
	return best
end

function Traders.canonicalId(id: string): string
	return traderAliases[id] or id
end

-- Торговец по атрибутам маркера. Незнакомый TraderId узнаём по ассортименту,
-- иначе его задания стали бы недоступны.
function Traders.resolveMarker(traderId: string?, poolId: string?): string
	local id = Traders.canonicalId(traderId or "")
	if traders[id] then
		return id
	end
	local pool = Traders.pool(poolId)
	if pool then
		for candidate, def in traders do
			if def.pool == pool.id then
				return candidate
			end
		end
	end
	return if traderId then traderId else "trader_yakov"
end

function Traders.pool(id: string?): Pool?
	if id == nil then
		return nil
	end
	return pools[id] or pools[poolAliases[id] or ""]
end

function Traders.giver(id: string?): GiverDef?
	if id == nil then
		return nil
	end
	return givers[id]
end

function Traders.allTraders(): { [string]: TraderDef }
	return traders
end

function Traders.allPools(): { [string]: Pool }
	return pools
end

function Traders.allGivers(): { [string]: GiverDef }
	return givers
end

-- Имя NPC по id торговца или квестодателя (для журнала квестов).
function Traders.displayName(id: string): string
	local t = Traders.get(id)
	if t then
		return t.name
	end
	local g = givers[id]
	if g then
		return g.name
	end
	return id
end

return Traders
