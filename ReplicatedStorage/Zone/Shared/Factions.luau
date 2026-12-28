--!strict
-- The Zone: фракции и отношения. Все фракции оригинальные.
-- Владелец: Claude (backend).

export type Attitude = "Hostile" | "Neutral" | "Friendly"

export type FactionDef = {
	id: string,
	name: string,
	description: string,
	color: Color3,
	startingReputation: number, -- стартовая репутация игрока у фракции
	tradable: boolean,
}

local Factions = {}

local defs: { [string]: FactionDef } = {
	Drifters = {
		id = "Drifters",
		name = "Бродяги",
		description = "Вольные искатели артефактов. Живут сами по себе, но держатся вместе у костра.",
		color = Color3.fromRGB(196, 160, 90),
		startingReputation = 150,
		tradable = true,
	},
	Garrison = {
		id = "Garrison",
		name = "Гарнизон",
		description = "Военные периметра. Пропускают за деньги, стреляют без предупреждения.",
		color = Color3.fromRGB(110, 140, 90),
		startingReputation = -100,
		tradable = true,
	},
	Bulwark = {
		id = "Bulwark",
		name = "Заслон",
		description = "Дисциплинированный орден, считающий Зону заразой, которую нужно сдерживать.",
		color = Color3.fromRGB(170, 60, 50),
		startingReputation = 0,
		tradable = true,
	},
	Freedom = {
		id = "Freedom",
		name = "Свобода",
		description = "Вольный отряд Лукаша. Считают, что Зону нельзя запирать: её нужно узнать.",
		color = Color3.fromRGB(96, 160, 84),
		startingReputation = 0,
		tradable = true,
	},
	Researchers = {
		id = "Researchers",
		name = "Исследователи",
		description = "Учёные из полевых лабораторий. Платят за образцы и артефакты.",
		color = Color3.fromRGB(90, 170, 190),
		startingReputation = 100,
		tradable = true,
	},
	Scavengers = {
		id = "Scavengers",
		name = "Падальщики",
		description = "Мародёры и грабители. Нападают на одиночек.",
		color = Color3.fromRGB(90, 90, 90),
		startingReputation = -600,
		tradable = false,
	},
	Choir = {
		id = "Choir",
		name = "Хор",
		description = "Фанатики, слышащие голос центра Зоны. Враждебны всем.",
		color = Color3.fromRGB(200, 200, 230),
		startingReputation = -1000,
		tradable = false,
	},
	Mutants = {
		id = "Mutants",
		name = "Мутанты",
		description = "Порождения Зоны.",
		color = Color3.fromRGB(120, 40, 40),
		startingReputation = -1000,
		tradable = false,
	},
}

-- Отношения фракций между собой: -1 враги, 0 нейтралы, 1 союзники.
local relations: { [string]: { [string]: number } } = {
	Drifters = { Garrison = 0, Bulwark = 0, Freedom = 0, Researchers = 1, Scavengers = -1, Choir = -1, Mutants = -1 },
	Garrison = { Drifters = 0, Bulwark = 0, Freedom = -1, Researchers = 0, Scavengers = -1, Choir = -1, Mutants = -1 },
	Bulwark = { Drifters = 0, Garrison = 0, Freedom = -1, Researchers = 0, Scavengers = -1, Choir = -1, Mutants = -1 },
	Freedom = { Drifters = 0, Garrison = -1, Bulwark = -1, Researchers = 0, Scavengers = -1, Choir = -1, Mutants = -1 },
	Researchers = { Drifters = 1, Garrison = 0, Bulwark = 0, Freedom = 0, Scavengers = -1, Choir = -1, Mutants = -1 },
	Scavengers = {
		Drifters = -1,
		Garrison = -1,
		Bulwark = -1,
		Freedom = -1,
		Researchers = -1,
		Choir = -1,
		Mutants = -1,
	},
	Choir = { Drifters = -1, Garrison = -1, Bulwark = -1, Freedom = -1, Researchers = -1, Scavengers = -1, Mutants = 0 },
	Mutants = { Drifters = -1, Garrison = -1, Bulwark = -1, Freedom = -1, Researchers = -1, Scavengers = -1, Choir = 0 },
}

-- Временные алиасы значений атрибута Faction из маркеров карты (CONTRACTS.md §2).
-- Карта должна перейти на оригинальные id; алиасы будут удалены (см. docs/status/claude.md).
local aliases: { [string]: string } = {
	Loners = "Drifters",
	Military = "Garrison",
	Duty = "Bulwark",
	Ward = "Bulwark", -- прежний id; встречается в сохранениях
	Ecologists = "Researchers",
	Bandits = "Scavengers",
	Monolith = "Choir",
}

-- Привести значение из маркера карты к id фракции. Неизвестное -> nil.
function Factions.resolve(value: string?): string?
	if value == nil or value == "" then
		return nil
	end
	if defs[value] then
		return value
	end
	return aliases[value]
end

-- Фракции, отношение к которым никогда не меняется от репутации (всегда враждебны).
local alwaysHostile: { [string]: boolean } = {
	Mutants = true,
	Choir = true,
}

function Factions.get(id: string): FactionDef?
	return defs[id]
end

function Factions.all(): { [string]: FactionDef }
	return defs
end

function Factions.exists(id: string): boolean
	return defs[id] ~= nil
end

function Factions.relation(a: string, b: string): number
	if a == b then
		return 1
	end
	local row = relations[a]
	if row == nil then
		return 0
	end
	return row[b] or 0
end

function Factions.isAlwaysHostile(id: string): boolean
	return alwaysHostile[id] == true
end

return Factions
