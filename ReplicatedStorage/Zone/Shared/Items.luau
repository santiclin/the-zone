--!strict
-- The Zone: база предметов. Все названия оригинальные.
-- Владелец: Claude (backend). Иконки/модели (icon/model) добавляет Claude, модели даёт Неон
-- или через ReplicatedStorage.Zone.Assets.Items.<id> (см. CONTRACTS.md).

local Types = require(script.Parent.Types)
local Config = require(script.Parent.Config)

type ItemDef = Types.ItemDef

local Items = {}

local defs: { [string]: ItemDef } = {}

local function add(def: ItemDef)
	assert(defs[def.id] == nil, "duplicate item id " .. def.id)
	defs[def.id] = def
end

-- ============================================================ Оружие

add({
	id = "knife_field",
	name = "Полевой нож",
	description = "Надёжный клинок. Режет шкуры и выручает, когда кончились патроны.",
	category = "Weapon",
	rarity = "Common",
	weight = 0.4,
	basePrice = 120,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Melee",
		slot = "Melee",
		damage = 22,
		rpm = 75,
		range = 7,
		spread = 0,
		headshotMultiplier = 1.5,
		conditionLossPerShot = 0.002,
		automatic = false,
		staminaCost = 6,
	},
})

add({
	id = "pistol_vektor",
	name = "Пистолет «Вектор-9»",
	description = "Компактный самозарядный пистолет под 9x18. Первое оружие многих бродяг.",
	category = "Weapon",
	rarity = "Common",
	weight = 0.8,
	basePrice = 450,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Secondary",
		damage = 25,
		rpm = 300,
		range = 180,
		magazine = 8,
		ammoTypes = { "ammo_9x18" },
		reloadTime = 1.6,
		spread = 2.2,
		headshotMultiplier = 2.7,
		conditionLossPerShot = 0.003,
		automatic = false,
	},
})

add({
	id = "smg_kestrel",
	name = "ПП «Гадюка-5»",
	description = "Пистолет-пулемёт с высоким темпом стрельбы. Плохо держит дистанцию.",
	category = "Weapon",
	rarity = "Uncommon",
	weight = 2.6,
	basePrice = 1600,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 14,
		rpm = 750,
		range = 200,
		magazine = 30,
		ammoTypes = { "ammo_9x18" },
		reloadTime = 2.2,
		spread = 3.0,
		headshotMultiplier = 2.0,
		conditionLossPerShot = 0.0015,
		automatic = true,
	},
})

add({
	id = "shotgun_hound",
	name = "Обрез «Гончая»",
	description = "Двуствольный обрез. Страшен вблизи, бесполезен вдали.",
	category = "Weapon",
	rarity = "Common",
	weight = 2.8,
	basePrice = 900,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 11,
		pellets = 8,
		rpm = 140,
		range = 90,
		magazine = 2,
		ammoTypes = { "ammo_12g" },
		reloadTime = 2.4,
		spread = 7.0,
		headshotMultiplier = 1.5,
		conditionLossPerShot = 0.004,
		automatic = false,
	},
})

add({
	id = "rifle_kvr",
	name = "Автомат АК-74",
	description = "Армейский автомат под 5.45. Рабочая лошадка Зоны.",
	category = "Weapon",
	rarity = "Rare",
	weight = 3.4,
	basePrice = 3800,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 26,
		rpm = 600,
		range = 400,
		magazine = 30,
		ammoTypes = { "ammo_545" },
		reloadTime = 2.5,
		spread = 1.6,
		headshotMultiplier = 2.2,
		conditionLossPerShot = 0.0012,
		automatic = true,
	},
})

add({
	id = "dmr_lance",
	name = "Винтовка «Копьё»",
	description = "Полуавтоматическая марксманская винтовка под 7.62. Точная и тяжёлая.",
	category = "Weapon",
	rarity = "Epic",
	weight = 4.6,
	basePrice = 7500,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 58,
		rpm = 180,
		range = 700,
		magazine = 10,
		ammoTypes = { "ammo_762" },
		reloadTime = 3.0,
		spread = 0.4,
		headshotMultiplier = 3.0,
		conditionLossPerShot = 0.002,
		automatic = false,
	},
})

add({
	id = "rifle_val",
	name = "Автомат «Вал»",
	description = "Глушитель здесь часть ствола. Тяжёлая дозвуковая пуля 9x39 берёт броню, а выстрел слышат только рядом. Вдаль бить не умеет.",
	category = "Weapon",
	rarity = "Epic",
	weight = 2.6,
	basePrice = 6200,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 30,
		rpm = 720,
		range = 260,
		magazine = 20,
		ammoTypes = { "ammo_939" },
		reloadTime = 2.4,
		spread = 1.3,
		headshotMultiplier = 2.4,
		conditionLossPerShot = 0.0016,
		automatic = true,
		noise = 0.3,
	},
})

add({
	id = "shotgun_chaser",
	name = "Дробовик «Чейзер-13»",
	description = "Помповое ружьё на шесть патронов. Бьёт дальше и кучнее обреза, но каждый выстрел надо передёрнуть.",
	category = "Weapon",
	rarity = "Uncommon",
	weight = 3.3,
	basePrice = 2600,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 12,
		pellets = 8,
		rpm = 78,
		range = 115,
		magazine = 6,
		ammoTypes = { "ammo_12g" },
		reloadTime = 3.8,
		spread = 5.0,
		headshotMultiplier = 1.5,
		conditionLossPerShot = 0.003,
		automatic = false,
	},
})

-- ============================================================ Патроны

add({
	id = "pistol_hawk",
	name = "Пистолет «Чёрный ястреб»",
	description = "Тяжёлый пистолет под .45. Лягается как мул, зато из нового ствола налётчику хватает одной пули в голову.",
	category = "Weapon",
	rarity = "Rare",
	weight = 1.9,
	basePrice = 2400,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Secondary",
		damage = 52,
		rpm = 170,
		range = 190,
		magazine = 8,
		ammoTypes = { "ammo_45" },
		reloadTime = 1.9,
		spread = 2.0,
		headshotMultiplier = 2.6,
		conditionLossPerShot = 0.002,
		automatic = false,
	},
})

add({
	id = "rifle_aks74u",
	name = "Автомат АКС-74У",
	description = "Укороченный «Калашников» со складным прикладом. Лёгкий и дешёвый, но дальше ста шагов пули уходят куда хотят.",
	category = "Weapon",
	rarity = "Uncommon",
	weight = 2.7,
	basePrice = 2700,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 22,
		rpm = 680,
		range = 250,
		magazine = 30,
		ammoTypes = { "ammo_545" },
		reloadTime = 2.3,
		spread = 2.4,
		headshotMultiplier = 2.1,
		conditionLossPerShot = 0.0014,
		automatic = true,
	},
})

add({
	id = "rifle_tr301",
	name = "Винтовка ТРс 301",
	description = "Западная автоматическая винтовка под 5.56. Точная и скорострельная, грязи не любит.",
	category = "Weapon",
	rarity = "Rare",
	weight = 3.1,
	basePrice = 6400,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 28,
		rpm = 780,
		range = 450,
		magazine = 30,
		ammoTypes = { "ammo_556" },
		reloadTime = 2.4,
		spread = 0.9,
		headshotMultiplier = 2.3,
		conditionLossPerShot = 0.0022,
		automatic = true,
	},
})

add({
	id = "rifle_vintar",
	name = "Винтовка «Винтарь-ВС»",
	description = "Бесшумная снайперская винтовка на основе «Вала». Десять патронов, оптика и ни одного лишнего звука.",
	category = "Weapon",
	rarity = "Epic",
	weight = 2.9,
	basePrice = 8200,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 48,
		rpm = 360,
		range = 380,
		magazine = 10,
		ammoTypes = { "ammo_939" },
		reloadTime = 2.5,
		spread = 0.5,
		headshotMultiplier = 2.9,
		conditionLossPerShot = 0.002,
		automatic = true,
		noise = 0.3,
	},
})

add({
	id = "mg_pkm",
	name = "Пулемёт ПКМ",
	description = "Лента на сто патронов и вес, который чувствуешь на каждом шагу. Прижимает к земле целый отряд.",
	category = "Weapon",
	rarity = "Epic",
	weight = 7.7,
	basePrice = 11000,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 36,
		rpm = 650,
		range = 520,
		magazine = 100,
		ammoTypes = { "ammo_762" },
		reloadTime = 6.2,
		spread = 2.6,
		headshotMultiplier = 2.2,
		conditionLossPerShot = 0.0007,
		automatic = true,
	},
})

add({
	id = "rifle_gauss",
	name = "Гаусс-пушка",
	description = "Разгоняет сердечник магнитным полем. Пробивает любую броню, каждый выстрел съедает часть батареи.",
	category = "Weapon",
	rarity = "Legendary",
	weight = 5.6,
	basePrice = 34000,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 190,
		rpm = 38,
		range = 900,
		magazine = 10,
		ammoTypes = { "ammo_gauss" },
		reloadTime = 3.4,
		spread = 0.12,
		headshotMultiplier = 3.0,
		conditionLossPerShot = 0.004,
		automatic = false,
		noise = 0.7,
	},
})

add({
	id = "launcher_rg6",
	name = "Гранатомёт РГ-6 «Бульдог»",
	description = "Револьверный гранатомёт на шесть выстрелов ВОГ-25. Граната летит дугой и рвётся от удара.",
	category = "Weapon",
	rarity = "Epic",
	weight = 5.6,
	basePrice = 12500,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 130,
		rpm = 95,
		range = 400,
		magazine = 6,
		ammoTypes = { "ammo_vog" },
		reloadTime = 5.2,
		spread = 1.2,
		headshotMultiplier = 1.0,
		conditionLossPerShot = 0.003,
		automatic = false,
		launch = { kind = "Shell", speed = 150, gravity = 0.3, radius = 19, penetration = 0.2 },
	},
})

add({
	id = "launcher_rpg7",
	name = "Гранатомёт РПГ-7",
	description = "Один выстрел, после которого спорить уже не с кем. Перезаряжать долго, прятаться от взрыва тоже надо успеть.",
	category = "Weapon",
	rarity = "Epic",
	weight = 6.3,
	basePrice = 9500,
	maxStack = 1,
	hasCondition = true,
	weapon = {
		kind = "Firearm",
		slot = "Primary",
		damage = 420,
		rpm = 20,
		range = 700,
		magazine = 1,
		ammoTypes = { "ammo_og7" },
		reloadTime = 4.4,
		spread = 0.7,
		headshotMultiplier = 1.0,
		conditionLossPerShot = 0.01,
		automatic = false,
		launch = { kind = "Rocket", speed = 240, gravity = 0.03, radius = 28, penetration = 0.6 },
	},
})

add({
	id = "ammo_9x18",
	name = "Патроны 9x18",
	description = "Пистолетный патрон. Слаб против брони.",
	category = "Ammo",
	rarity = "Common",
	weight = 0.01,
	basePrice = 3,
	maxStack = 120,
	hasCondition = false,
	ammo = { caliber = "9x18", damageMultiplier = 1.0, penetration = 0.05 },
})

add({
	id = "ammo_12g",
	name = "Картечь 12 калибра",
	description = "Дробовой патрон с крупной картечью.",
	category = "Ammo",
	rarity = "Common",
	weight = 0.04,
	basePrice = 6,
	maxStack = 60,
	hasCondition = false,
	ammo = { caliber = "12g", damageMultiplier = 1.0, penetration = 0.0, tag = "картечь" },
})

add({
	id = "ammo_545",
	name = "Патроны 5.45x39",
	description = "Автоматный патрон.",
	category = "Ammo",
	rarity = "Uncommon",
	weight = 0.012,
	basePrice = 7,
	maxStack = 150,
	hasCondition = false,
	ammo = { caliber = "5.45x39", damageMultiplier = 1.0, penetration = 0.25 },
})

add({
	id = "ammo_762",
	name = "Патроны 7.62x54",
	description = "Винтовочный патрон. Пробивает лёгкую броню.",
	category = "Ammo",
	rarity = "Rare",
	weight = 0.025,
	basePrice = 14,
	maxStack = 80,
	hasCondition = false,
	ammo = { caliber = "7.62x54", damageMultiplier = 1.0, penetration = 0.45 },
})

add({
	id = "ammo_939",
	name = "Патроны 9x39",
	description = "Тяжёлая дозвуковая пуля для бесшумного оружия. Хорошо берёт броню.",
	category = "Ammo",
	rarity = "Rare",
	weight = 0.02,
	basePrice = 12,
	maxStack = 100,
	hasCondition = false,
	ammo = { caliber = "9x39", damageMultiplier = 1.0, penetration = 0.4 },
})

add({
	id = "ammo_45",
	name = "Патроны .45 ACP",
	description = "Толстая тяжёлая пуля для больших пистолетов. Останавливает хорошо, броню берёт плохо.",
	category = "Ammo",
	rarity = "Uncommon",
	weight = 0.02,
	basePrice = 6,
	maxStack = 100,
	hasCondition = false,
	ammo = { caliber = ".45 ACP", damageMultiplier = 1.0, penetration = 0.12 },
})

add({
	id = "ammo_556",
	name = "Патроны 5.56x45",
	description = "Натовский патрон. Бьёт точно и берёт броню чуть лучше нашего 5.45.",
	category = "Ammo",
	rarity = "Uncommon",
	weight = 0.012,
	basePrice = 9,
	maxStack = 150,
	hasCondition = false,
	ammo = { caliber = "5.56x45", damageMultiplier = 1.0, penetration = 0.32 },
})

add({
	id = "ammo_vog",
	name = "Выстрел ВОГ-25",
	description = "Осколочная граната для подствольника ГП-25 «Костёр» и «Бульдога». Рвётся от удара.",
	category = "Ammo",
	rarity = "Rare",
	weight = 0.25,
	basePrice = 95,
	maxStack = 12,
	hasCondition = false,
	ammo = { caliber = "40 мм", damageMultiplier = 1.0, penetration = 0.2 },
})

add({
	id = "ammo_m209",
	name = "Граната M209",
	description = "Натовский 40-мм выстрел для подствольного гранатомёта M203. Рвётся от удара.",
	category = "Ammo",
	rarity = "Rare",
	weight = 0.25,
	basePrice = 105,
	maxStack = 12,
	hasCondition = false,
	ammo = { caliber = "40 мм НАТО", damageMultiplier = 1.0, penetration = 0.2 },
})

add({
	id = "ammo_og7",
	name = "Выстрел ПГ-7В",
	description = "Реактивная граната к РПГ-7. Весит два с лишним килограмма, зато сносит всё в радиусе взрыва.",
	category = "Ammo",
	rarity = "Epic",
	weight = 2.2,
	basePrice = 340,
	maxStack = 4,
	hasCondition = false,
	ammo = { caliber = "ПГ-7", damageMultiplier = 1.0, penetration = 0.6 },
})

add({
	id = "ammo_gauss",
	name = "Батареи гаусс-пушки",
	description = "Батарея с металлическими сердечниками. Делали их только в закрытых лабораториях Зоны.",
	category = "Ammo",
	rarity = "Legendary",
	weight = 0.12,
	basePrice = 170,
	maxStack = 30,
	hasCondition = false,
	ammo = { caliber = "Гаусс", damageMultiplier = 1.0, penetration = 0.95 },
})

-- ============================================================ Броня

add({
	id = "armor_jacket",
	name = "Кожаная куртка",
	description = "Старая куртка. Почти не защищает, зато не стесняет движений.",
	category = "Armor",
	rarity = "Common",
	weight = 2.0,
	basePrice = 300,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = { Bullet = 0.05, Claw = 0.12, Melee = 0.1, Fire = 0.05, Chemical = 0.05 },
		conditionLossPerHit = 0.01,
		speedMultiplier = 1.0,
	},
})

add({
	id = "armor_drifter",
	name = "Комбинезон бродяги",
	description = "Прорезиненный комбинезон с кевларовыми вставками.",
	category = "Armor",
	rarity = "Uncommon",
	weight = 5.0,
	basePrice = 2200,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = {
			Bullet = 0.2,
			Claw = 0.3,
			Melee = 0.25,
			Fire = 0.15,
			Electric = 0.15,
			Chemical = 0.15,
			Radiation = 0.2,
		},
		conditionLossPerHit = 0.008,
		beltShield = 0.2,
		speedMultiplier = 0.97,
		carryBonus = 5,
	},
})

add({
	id = "armor_garrison",
	name = "Бронежилет Гарнизона",
	description = "Армейский бронекомплект. Тяжёлый, но держит пулю.",
	category = "Armor",
	rarity = "Rare",
	weight = 9.0,
	basePrice = 5600,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = {
			Bullet = 0.45,
			Claw = 0.4,
			Melee = 0.4,
			Fire = 0.1,
			Electric = 0.1,
			Chemical = 0.1,
			Radiation = 0.1,
		},
		conditionLossPerHit = 0.006,
		speedMultiplier = 0.9,
	},
})

add({
	id = "armor_hazmat",
	name = "Научный защитный костюм",
	description = "Замкнутый костюм для работы у аномалий. Пулю держит плохо.",
	category = "Armor",
	rarity = "Epic",
	weight = 7.0,
	basePrice = 8400,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = {
			Bullet = 0.15,
			Claw = 0.2,
			Melee = 0.2,
			Fire = 0.5,
			Electric = 0.5,
			Chemical = 0.6,
			Radiation = 0.7,
			Gravity = 0.3,
			Psi = 0.5,
			Emission = 0.15,
		},
		conditionLossPerHit = 0.007,
		beltShield = 0.4,
		speedMultiplier = 0.95,
	},
})

add({
	id = "armor_raincoat",
	name = "Плащ бродяги",
	description = "Прорезиненный плащ с капюшоном. От пули не спасёт, зато кислота и пыль стекают.",
	category = "Armor",
	rarity = "Uncommon",
	weight = 3.5,
	basePrice = 950,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = {
			Bullet = 0.08,
			Claw = 0.18,
			Melee = 0.15,
			Fire = 0.1,
			Electric = 0.15,
			Chemical = 0.3,
			Radiation = 0.2,
		},
		conditionLossPerHit = 0.009,
		speedMultiplier = 1.0,
	},
})

add({
	id = "armor_assault",
	name = "Бронекостюм ПСЗ-9д",
	description = "Чёрно-красная броня для тех, кто идёт первым. Держит пули и когти, пояс для артефактов выложен свинцом.",
	category = "Armor",
	rarity = "Rare",
	weight = 8.0,
	basePrice = 6900,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = {
			Bullet = 0.38,
			Claw = 0.42,
			Melee = 0.4,
			Explosion = 0.2,
			Fire = 0.25,
			Electric = 0.2,
			Chemical = 0.2,
			Radiation = 0.2,
		},
		conditionLossPerHit = 0.006,
		beltShield = 0.2,
		speedMultiplier = 0.94,
	},
})

add({
	id = "armor_exo",
	name = "Экзоскелет",
	description = "Каркас на приводах поверх армейской брони. Несёт груз за хозяина, но бегать в нём нельзя.",
	category = "Armor",
	rarity = "Legendary",
	weight = 15.0,
	basePrice = 26000,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = {
			Bullet = 0.6,
			Claw = 0.6,
			Melee = 0.6,
			Explosion = 0.4,
			Fire = 0.3,
			Electric = 0.1,
			Chemical = 0.3,
			Radiation = 0.3,
		},
		conditionLossPerHit = 0.004,
		speedMultiplier = 0.92,
		carryBonus = 30,
		noSprint = true,
	},
})

add({
	id = "helmet_gasmask",
	name = "Противогаз",
	description = "Фильтрующая маска. Защищает от радиоактивной пыли и газа.",
	category = "Helmet",
	rarity = "Common",
	weight = 1.0,
	basePrice = 350,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = { Chemical = 0.25, Radiation = 0.25 },
		conditionLossPerHit = 0.01,
	},
})

add({
	id = "helmet_combat",
	name = "Боевой шлем",
	description = "Стальной шлем со стеклом. Спасает от шальной пули в голову.",
	category = "Helmet",
	rarity = "Uncommon",
	weight = 1.8,
	basePrice = 1200,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = { Bullet = 0.25, Claw = 0.15, Melee = 0.15 },
		conditionLossPerHit = 0.01,
	},
})

add({
	id = "helmet_psi",
	name = "Пси-шлем",
	description = "Самодельный шлем группы Круглова: медная сетка, катушки и провод на затылке. В пси-поле голова остаётся своей.",
	category = "Helmet",
	rarity = "Rare",
	weight = 2.2,
	basePrice = 2600,
	maxStack = 1,
	hasCondition = true,
	armor = {
		protection = { Psi = 0.8, Bullet = 0.1 },
		conditionLossPerHit = 0.01,
	},
})

-- ============================================================ Расходники

add({
	id = "food_bread",
	name = "Буханка хлеба",
	description = "Чёрствая, но сытная.",
	category = "Consumable",
	rarity = "Common",
	weight = 0.3,
	basePrice = 25,
	maxStack = 10,
	hasCondition = false,
	consumable = { food = 30, water = -3, useTime = 1.5 },
})

add({
	id = "food_canned",
	name = "Тушёнка",
	description = "Банка армейской тушёнки.",
	category = "Consumable",
	rarity = "Common",
	weight = 0.4,
	basePrice = 55,
	maxStack = 10,
	hasCondition = false,
	consumable = { food = 50, health = 3, useTime = 2.0 },
})

add({
	id = "drink_water",
	name = "Бутылка воды",
	description = "Чистая вода, редкость в этих краях.",
	category = "Consumable",
	rarity = "Common",
	weight = 0.5,
	basePrice = 30,
	maxStack = 10,
	hasCondition = false,
	consumable = { water = 45, useTime = 1.2 },
})

add({
	id = "drink_energy",
	name = "Энергетик «Разряд»",
	description = "Восстанавливает силы. Сердце потом скажет спасибо.",
	category = "Consumable",
	rarity = "Uncommon",
	weight = 0.3,
	basePrice = 90,
	maxStack = 10,
	hasCondition = false,
	consumable = { stamina = 100, water = 10, useTime = 1.0 },
})

add({
	id = "drink_spirit",
	name = "Самогон «Горькая»",
	description = "Народное средство от радиации. Выводит дозу, немного сушит.",
	category = "Consumable",
	rarity = "Common",
	weight = 0.5,
	basePrice = 80,
	maxStack = 10,
	hasCondition = false,
	consumable = { radiation = -150, water = -10, useTime = 1.5 },
})

add({
	id = "med_bandage",
	name = "Бинт",
	description = "Останавливает кровотечение.",
	category = "Consumable",
	rarity = "Common",
	weight = 0.05,
	basePrice = 40,
	maxStack = 20,
	hasCondition = false,
	consumable = { bleeding = -6, health = 2, useTime = 2.0 },
})

add({
	id = "med_kit",
	name = "Аптечка",
	description = "Гражданская аптечка первой помощи.",
	category = "Consumable",
	rarity = "Common",
	weight = 0.2,
	basePrice = 150,
	maxStack = 10,
	hasCondition = false,
	consumable = { health = 35, bleeding = -2, useTime = 2.5 },
})

add({
	id = "med_kit_army",
	name = "Армейская аптечка",
	description = "Мощный набор с гемостатиком.",
	category = "Consumable",
	rarity = "Uncommon",
	weight = 0.3,
	basePrice = 380,
	maxStack = 10,
	hasCondition = false,
	consumable = { health = 65, bleeding = -8, useTime = 2.5 },
})

add({
	id = "med_antirad",
	name = "Радиопротектор",
	description = "Препарат, быстро выводящий радиацию из организма.",
	category = "Consumable",
	rarity = "Uncommon",
	weight = 0.05,
	basePrice = 260,
	maxStack = 10,
	hasCondition = false,
	consumable = { radiation = -450, useTime = 1.5 },
})

-- ============================================================ Артефакты

add({
	id = "art_cinder",
	name = "Огарок",
	description = "Тёплый пористый камень из горнила. Ускоряет заживление, слегка фонит.",
	category = "Artifact",
	rarity = "Uncommon",
	weight = 0.5,
	basePrice = 1500,
	maxStack = 1,
	hasCondition = false,
	artifact = { healthPerSecond = 0.15, radiationPerSecond = 0.3, protection = { Fire = 0.1 } },
})

add({
	id = "art_shellstone",
	name = "Скорлупник",
	description = "Слоистый нарост, твёрдый как сталь. Держит пулю, но давит на плечи.",
	category = "Artifact",
	rarity = "Rare",
	weight = 1.5,
	basePrice = 3200,
	maxStack = 1,
	hasCondition = false,
	artifact = { protection = { Bullet = 0.12, Claw = 0.1 }, carryWeight = -3, radiationPerSecond = 0.25 },
})

add({
	id = "art_moonglass",
	name = "Лунное стекло",
	description = "Холодный полупрозрачный кристалл. Вытягивает радиацию.",
	category = "Artifact",
	rarity = "Rare",
	weight = 0.4,
	basePrice = 4000,
	maxStack = 1,
	hasCondition = false,
	artifact = { radiationPerSecond = -0.9 },
})

add({
	id = "art_veinroot",
	name = "Жилокорень",
	description = "Пульсирующий корень. Кровь сворачивается быстрее.",
	category = "Artifact",
	rarity = "Uncommon",
	weight = 0.6,
	basePrice = 1800,
	maxStack = 1,
	hasCondition = false,
	artifact = { bleedingResist = 0.4, radiationPerSecond = 0.2 },
})

add({
	id = "art_stormheart",
	name = "Сердце грозы",
	description = "Потрескивающий шар из дуги. Наполняет тело силой.",
	category = "Artifact",
	rarity = "Epic",
	weight = 0.8,
	basePrice = 6500,
	maxStack = 1,
	hasCondition = false,
	artifact = { staminaRegen = 0.6, carryWeight = 8, protection = { Electric = 0.2 }, radiationPerSecond = 0.5 },
})

add({
	id = "art_lodestar",
	name = "Путеводный камень",
	description = "Всегда чуть тянет в сторону реактора. Рядом с ним легче дышать и тяжелее думать о доме.",
	category = "Artifact",
	rarity = "Legendary",
	weight = 0.8,
	basePrice = 14000,
	maxStack = 1,
	hasCondition = false,
	artifact = { radiationPerSecond = 1.2, healthPerSecond = 0.5, staminaRegen = 0.3, carryWeight = 10 },
})

add({
	id = "art_battery",
	name = "Батарейка",
	description = "Спёкшиеся кольца, между ними не гаснет разряд. Усталость проходит быстрее, но от чужого тока с ней только хуже.",
	category = "Artifact",
	rarity = "Uncommon",
	weight = 0.5,
	basePrice = 1700,
	maxStack = 1,
	hasCondition = false,
	artifact = { staminaRegen = 0.35, radiationPerSecond = 0.3, protection = { Electric = -0.1 } },
})

add({
	id = "art_droplet",
	name = "Капля",
	description = "Слеза из горнила, застывшая на лету. Понемногу вытягивает радиацию, а вместе с ней и силы.",
	category = "Artifact",
	rarity = "Uncommon",
	weight = 0.6,
	basePrice = 2200,
	maxStack = 1,
	hasCondition = false,
	artifact = { radiationPerSecond = -0.4, staminaRegen = -0.2 },
})

add({
	id = "art_twist",
	name = "Выверт",
	description = "Камень, завязанный узлом. Гасит удары когтей и челюстей.",
	category = "Artifact",
	rarity = "Uncommon",
	weight = 0.9,
	basePrice = 1600,
	maxStack = 1,
	hasCondition = false,
	artifact = { protection = { Claw = 0.1, Melee = 0.1 }, radiationPerSecond = 0.2 },
})

add({
	id = "art_nightstar",
	name = "Ночная звезда",
	description = "Колючая и почти невесомая. С ней легче весь рюкзак, а пули иногда уходят вбок.",
	category = "Artifact",
	rarity = "Rare",
	weight = 0.3,
	basePrice = 3800,
	maxStack = 1,
	hasCondition = false,
	artifact = { carryWeight = 5, protection = { Bullet = 0.06 }, radiationPerSecond = 0.35 },
})

add({
	id = "art_bubble",
	name = "Пузырь",
	description = "Гроздь пустых пузырей на живой слизи. Лучшее средство от радиации, какое можно носить на поясе.",
	category = "Artifact",
	rarity = "Epic",
	weight = 0.5,
	basePrice = 7200,
	maxStack = 1,
	hasCondition = false,
	artifact = { radiationPerSecond = -1.6, carryWeight = -4 },
})

add({
	id = "art_goldfish",
	name = "Золотая рыбка",
	description = "Редкая добыча сильных тягунов. Тяжёлая в руке, но вес остальных вещей почти не чувствуется.",
	category = "Artifact",
	rarity = "Epic",
	weight = 1.2,
	basePrice = 7800,
	maxStack = 1,
	hasCondition = false,
	artifact = { carryWeight = 14, radiationPerSecond = 0.6 },
})

add({
	id = "art_soul",
	name = "Душа",
	description = "Тёплый янтарный сгусток. Раны с ней затягиваются на глазах.",
	category = "Artifact",
	rarity = "Epic",
	weight = 0.5,
	basePrice = 8500,
	maxStack = 1,
	hasCondition = false,
	artifact = { healthPerSecond = 0.4, protection = { Psi = 0.1 }, radiationPerSecond = 0.5 },
})

-- ============================================================ Модификации оружия

add({
	id = "mod_damper",
	name = "Глушитель «Войлок»",
	description = "Стальная труба с перегородками и войлочной набивкой. Вместо выстрела хлопок и лязг затвора: слышат только рядом, но пуля летит ближе.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.3,
	basePrice = 1100,
	maxStack = 1,
	hasCondition = false,
	mod = {
		slot = "Muzzle",
		fits = { "pistol_vektor", "smg_kestrel", "rifle_kvr", "rifle_aks74u", "rifle_tr301" },
		noise = 0.35,
		range = 0.85,
	},
})

add({
	id = "mod_choke",
	name = "Насадка «Горловина»",
	description = "Два дульных сужения с прорезями на оба ствола. Держит сноп картечи, и «Гончая» кусает дальше вытянутой руки.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.3,
	basePrice = 600,
	maxStack = 1,
	hasCondition = false,
	mod = { slot = "Muzzle", fits = { "shotgun_hound" }, spread = 0.65, range = 1.2 },
})

add({
	id = "mod_sight",
	name = "Коллиматор «Риска»",
	description = "Открытый прицел в стальной раме. Красная марка горит на стекле и лежит там, куда уйдёт пуля.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.2,
	basePrice = 900,
	maxStack = 1,
	hasCondition = false,
	mod = {
		slot = "Sight",
		fits = {
			"smg_kestrel",
			"rifle_kvr",
			"dmr_lance",
			"rifle_val",
			"shotgun_chaser",
			"rifle_aks74u",
			"rifle_tr301",
		},
		spread = 0.75,
	},
})

add({
	id = "mod_drum",
	name = "Барабан «Улитка»",
	description = "Плюс пятнадцать патронов. Менять его дольше.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.6,
	basePrice = 1400,
	maxStack = 1,
	hasCondition = false,
	mod = { slot = "Magazine", fits = { "smg_kestrel", "rifle_kvr", "rifle_aks74u" }, magazine = 15, reload = 1.3 },
})

-- Оптические прицелы
add({
	id = "mod_pso1",
	name = "Прицел ПСО-1",
	description = "Советская четырёхкратная оптика на «ласточкин хвост». Ставится на автоматы и винтовки советского образца.",
	category = "Misc",
	rarity = "Rare",
	weight = 0.62,
	basePrice = 2400,
	maxStack = 1,
	hasCondition = false,
	mod = {
		slot = "Sight",
		fits = { "rifle_kvr", "rifle_aks74u", "rifle_val", "dmr_lance" },
		spread = 0.72,
		range = 1.15,
		scoped = true,
		zoom = 38,
		reticle = "pso1",
	},
})

add({
	id = "mod_susat",
	name = "Прицел SUSAT",
	description = "Четырёхкратная оптика стандарта НАТО с подсветкой пенька. Подходит для западных винтовок.",
	category = "Misc",
	rarity = "Rare",
	weight = 0.55,
	basePrice = 2600,
	maxStack = 1,
	hasCondition = false,
	mod = {
		slot = "Sight",
		fits = { "rifle_tr301" },
		spread = 0.74,
		range = 1.15,
		scoped = true,
		zoom = 36,
		reticle = "susat",
	},
})

-- Подствольные гранатомёты
add({
	id = "mod_gp25",
	name = "ГП-25 «Костёр»",
	description = "Советский 40-мм подствольный гранатомёт под выстрелы ВОГ-25. Переключение — клавиша V.",
	category = "Misc",
	rarity = "Epic",
	weight = 1.5,
	basePrice = 4200,
	maxStack = 1,
	hasCondition = false,
	mod = {
		slot = "Underbarrel",
		fits = { "rifle_kvr", "rifle_aks74u" },
		underbarrel = {
			ammo = "ammo_vog",
			damage = 210,
			reloadTime = 2.1,
			launch = { kind = "Shell", speed = 135, gravity = 0.45, radius = 24, penetration = 0.5 },
		},
	},
})

add({
	id = "mod_m203",
	name = "Гранатомёт M203",
	description = "Натовский 40-мм подствольный гранатомёт под гранаты M209. Переключение — клавиша V.",
	category = "Misc",
	rarity = "Epic",
	weight = 1.36,
	basePrice = 4500,
	maxStack = 1,
	hasCondition = false,
	mod = {
		slot = "Underbarrel",
		fits = { "rifle_tr301" },
		underbarrel = {
			ammo = "ammo_m209",
			damage = 215,
			reloadTime = 2.2,
			launch = { kind = "Shell", speed = 140, gravity = 0.45, radius = 25, penetration = 0.5 },
		},
	},
})

-- Компенсаторы
add({
	id = "mod_comp_soviet",
	name = "Компенсатор ДТК (советский)",
	description = "Дульный тормоз-компенсатор для советских стволов. Гасит подброс при очередях и сужает разброс.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.18,
	basePrice = 1100,
	maxStack = 1,
	hasCondition = false,
	mod = {
		slot = "Muzzle",
		fits = { "rifle_kvr", "rifle_aks74u", "dmr_lance" },
		spread = 0.85,
		recoil = 0.72,
	},
})

add({
	id = "mod_comp_nato",
	name = "Компенсатор НАТО",
	description = "Щелевой дульный тормоз-компенсатор стандарта НАТО. Уменьшает отдачу и разброс без потери дальности.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.16,
	basePrice = 1250,
	maxStack = 1,
	hasCondition = false,
	mod = {
		slot = "Muzzle",
		fits = { "rifle_tr301", "smg_kestrel" },
		spread = 0.84,
		recoil = 0.72,
	},
})

-- Удлинённые магазины (для всего оружия, кроме дробовиков, где ещё нет расширенного магазина)
add({
	id = "mod_mag_pistol",
	name = "Удлинённый магазин (пистолетный)",
	description = "Увеличенный магазин для пистолетов: плюс шесть патронов, перезарядка чуть дольше.",
	category = "Misc",
	rarity = "Common",
	weight = 0.15,
	basePrice = 650,
	maxStack = 1,
	hasCondition = false,
	mod = { slot = "Magazine", fits = { "pistol_vektor", "pistol_hawk" }, magazine = 6, reload = 1.15 },
})

add({
	id = "mod_mag_val",
	name = "Удлинённый магазин 9x39",
	description = "Усиленный магазин повышенной ёмкости для «Вала» и «Винтаря»: плюс десять патронов.",
	category = "Misc",
	rarity = "Rare",
	weight = 0.35,
	basePrice = 1900,
	maxStack = 1,
	hasCondition = false,
	mod = { slot = "Magazine", fits = { "rifle_val", "rifle_vintar" }, magazine = 10, reload = 1.18 },
})

add({
	id = "mod_mag_nato",
	name = "Удлинённый магазин 5.56 НАТО",
	description = "Спаренный магазин стандарта STANAG для натовских винтовок: плюс пятнадцать патронов.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.45,
	basePrice = 1600,
	maxStack = 1,
	hasCondition = false,
	mod = { slot = "Magazine", fits = { "rifle_tr301" }, magazine = 15, reload = 1.2 },
})

add({
	id = "mod_mag_762",
	name = "Удлинённый магазин 7.62",
	description = "Увеличенный магазин для снайперской винтовки «Копьё»: плюс десять патронов.",
	category = "Misc",
	rarity = "Rare",
	weight = 0.4,
	basePrice = 1800,
	maxStack = 1,
	hasCondition = false,
	mod = { slot = "Magazine", fits = { "dmr_lance" }, magazine = 10, reload = 1.2 },
})

-- ============================================================ Метательное и инструменты

add({
	id = "tool_bolt",
	name = "Горсть железа",
	description = "Гайки, обрезки арматуры, ржавые болты. Бросьте вперёд — аномалия выдаст себя раньше, чем вы в неё шагнёте.",
	category = "Misc",
	rarity = "Common",
	weight = 0.05,
	basePrice = 1,
	maxStack = 50,
	hasCondition = false,
	throwable = { kind = "Bolt" },
})

add({
	id = "grenade_burr",
	name = "Граната «Репей»",
	description = "Осколочная, с трёхсекундным запалом. Бросьте и спрячьтесь: своих она не различает.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.4,
	basePrice = 260,
	maxStack = 5,
	hasCondition = false,
	throwable = { kind = "Grenade", damage = 160, radius = 24, fuse = 3 },
})

add({
	id = "tool_detector",
	name = "Детектор «Сверчок»",
	description = "Самодельный прибор. Чем ближе артефакт, тем чаще стрекочет. Достаточно носить в рюкзаке.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.6,
	basePrice = 900,
	maxStack = 1,
	hasCondition = false,
})

add({
	id = "tool_binoculars",
	name = "Бинокль",
	description = "Полевой, с потёртым ремнём. Приближает от четырёх до восьми раз и показывает дальность. Осмотрите пост, прежде чем к нему идти.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.9,
	basePrice = 1400,
	maxStack = 1,
	hasCondition = false,
})

add({
	id = "tool_nvg",
	name = "Прибор ночного видения",
	description = "Армейские очки на ремнях. Видно без фонаря, и вас в темноте не выдаёт свет. Заряда на пять минут, выключенный прибор заряжается сам. Фонарь его слепит.",
	category = "Misc",
	rarity = "Rare",
	weight = 0.8,
	basePrice = 4200,
	maxStack = 1,
	hasCondition = false,
})

-- ============================================================ Разное и квестовое

add({
	id = "loot_hide",
	name = "Шкура мутанта",
	description = "Жёсткая шкура мутанта. Снимают с убитых зверей: обыщите тушу, у крыс она есть всегда. Торговцы берут на выделку.",
	category = "Misc",
	rarity = "Common",
	weight = 0.8,
	basePrice = 70,
	maxStack = 10,
	hasCondition = false,
})

add({
	id = "loot_tusk",
	name = "Клык секача",
	description = "Трофей с кабаноподобного мутанта.",
	category = "Misc",
	rarity = "Uncommon",
	weight = 0.6,
	basePrice = 160,
	maxStack = 10,
	hasCondition = false,
})

add({
	id = "loot_scrap",
	name = "Металлолом",
	description = "Детали, провода, гайки. Сгодится на обмен.",
	category = "Misc",
	rarity = "Common",
	weight = 1.0,
	basePrice = 15,
	maxStack = 20,
	hasCondition = false,
})

add({
	id = "quest_datapad",
	name = "Планшет с данными",
	description = "Защищённый планшет. Кто-то очень хочет получить его обратно.",
	category = "Quest",
	rarity = "Rare",
	weight = 0.3,
	basePrice = 0,
	maxStack = 1,
	hasCondition = false,
})

add({
	id = "quest_radio_part",
	name = "Блок ретранслятора",
	description = "Модуль для радиовышки на холме.",
	category = "Quest",
	rarity = "Uncommon",
	weight = 2.0,
	basePrice = 0,
	maxStack = 1,
	hasCondition = false,
})

-- Ключи не теряются при смерти и не продаются. Где лежат: ServerStorage.ZoneServer.Data.Keys
add({
	id = "key_mil_armory",
	name = "Ключ от сейфа базы",
	description = "Тяжёлый ключ с армейской биркой. Открывает сейф с боеприпасами на военной базе.",
	category = "Quest",
	rarity = "Rare",
	weight = 0.1,
	basePrice = 0,
	maxStack = 1,
	hasCondition = false,
})

add({
	id = "key_lab_safe",
	name = "Ключ с номером 04",
	description = "Двусторонний ключ от сейфа. Такой номер стоит на сейфе в «Глубине».",
	category = "Quest",
	rarity = "Epic",
	weight = 0.1,
	basePrice = 0,
	maxStack = 1,
	hasCondition = false,
})

add({
	id = "key_prip_store",
	name = "Ключ от склада универмага",
	description = "Маленький ключ на верёвочке. Открывает ящик со склада универмага в Припяти.",
	category = "Quest",
	rarity = "Rare",
	weight = 0.1,
	basePrice = 0,
	maxStack = 1,
	hasCondition = false,
})

add({
	id = "key_prip_stadium",
	name = "Ключ от спортинвентаря",
	description = "Ключ с латунным жетоном «12». Открывает оружейный ящик под трибуной стадиона в Припяти.",
	category = "Quest",
	rarity = "Epic",
	weight = 0.1,
	basePrice = 0,
	maxStack = 1,
	hasCondition = false,
})

add({
	id = "key_zaton_chest",
	name = "Ключ боцмана",
	description = "Старый ключ, весь в речной ржавчине. Подходит к судовому рундуку на Затоне.",
	category = "Quest",
	rarity = "Rare",
	weight = 0.1,
	basePrice = 0,
	maxStack = 1,
	hasCondition = false,
})

add({
	id = "key_lab_access",
	name = "Карта доступа «Глубины»",
	description = "Пластиковая карта с магнитной полосой. Открывает люк в объект «Глубина» под заводом.",
	category = "Quest",
	rarity = "Epic",
	weight = 0.1,
	basePrice = 0,
	maxStack = 1,
	hasCondition = false,
})

add({
	id = "key_decoder",
	name = "Декодер",
	description = "Самодельный прибор. Подбирает код к двери в щитовой Саркофага.",
	category = "Quest",
	rarity = "Epic",
	weight = 0.6,
	basePrice = 0,
	maxStack = 1,
	hasCondition = false,
})

-- ============================================================ Второй вид патронов
-- Подходит ко всем стволам, которые берут обычный. Обычный стоит в ammoTypes первым: им заряжены найденные стволы,
-- его же выдают после гибели.

local function second(base: string, id: string, name: string, description: string, change: { [string]: any })
	local from = defs[base]
	assert(from and from.ammo, "unknown base ammo " .. base)
	local def: ItemDef = table.clone(from)
	def.id = id
	def.name = name
	def.description = description
	def.basePrice = from.basePrice * 3
	def.maxStack = math.floor(from.maxStack / 2)
	def.rarity = "Rare"
	local stats: any = table.clone(from.ammo :: any)
	for key, value in change do
		stats[key] = value
	end
	def.ammo = stats
	add(def)
	for _, gun in defs do
		local types = gun.weapon and gun.weapon.ammoTypes
		if types and table.find(types, base) then
			table.insert(types, id)
		end
	end
end

second(
	"ammo_9x18",
	"ammo_9x18_ap",
	"Бронебойные 9x18",
	"Пуля со стальным сердечником. Берёт бронежилет, а голое тело прошивает насквозь и ранит слабее.",
	{ damageMultiplier = 0.85, penetration = 0.6, hide = 0.05, tag = "бронеб." }
)
second(
	"ammo_45",
	"ammo_45_ap",
	"Бронебойные .45 ACP",
	"Тяжёлая пуля с твёрдым сердечником: единственный способ пробить солдата из большого пистолета. По зверю обычные лучше.",
	{ damageMultiplier = 0.85, penetration = 0.6, hide = 0.12, tag = "бронеб." }
)
second(
	"ammo_545",
	"ammo_545_ap",
	"Бронебойные 5.45x39",
	"Сердечник из твёрдого сплава. Против солдат и экзоскелетов. Мутанта прошивает навылет и ранит слабее обычных.",
	{ damageMultiplier = 0.85, penetration = 0.7, hide = 0.25, tag = "бронеб." }
)
second(
	"ammo_556",
	"ammo_556_ap",
	"Бронебойные 5.56x45",
	"Натовский патрон с вольфрамовым сердечником. Против солдат и экзоскелетов. На зверя жалко тратить.",
	{ damageMultiplier = 0.85, penetration = 0.75, hide = 0.32, tag = "бронеб." }
)
second(
	"ammo_939",
	"ammo_939_ap",
	"Бронебойные 9x39",
	"Дозвуковая пуля, которая проходит через плиту экзоскелета. По голому телу слабее обычной.",
	{ damageMultiplier = 0.85, penetration = 0.8, hide = 0.4, tag = "бронеб." }
)
second(
	"ammo_12g",
	"ammo_12g_slug",
	"Пули 12 калибра",
	"Одна тяжёлая пуля вместо картечи. Летит точно и вдвое дальше. По зверю вблизи картечь лучше.",
	{ damageMultiplier = 0.9, penetration = 0.3, hide = 0, slug = { spread = 1.5, range = 200 }, tag = "пули" }
)

-- ============================================================ Именные вещи
-- Каждая сделана из обычной и отличается одной особенностью. Продавцы ими не торгуют: они лежат в тайниках
-- (Data/Stashes), в руках главарей (Data/Ringleaders) и в наградах за задания.

local function named(
	base: string,
	id: string,
	name: string,
	description: string,
	price: number,
	change: { [string]: any }
)
	local from = defs[base]
	assert(from, "unknown base item " .. base)
	local def: ItemDef = table.clone(from)
	def.id = id
	def.base = base
	def.name = name
	def.description = description
	def.rarity = "Legendary"
	def.basePrice = price
	local stats: any = table.clone((from.weapon or from.armor) :: any)
	for key, value in change do
		stats[key] = value
	end
	if from.weapon then
		def.weapon = stats
	else
		def.armor = stats
	end
	add(def)
end

named(
	"pistol_vektor",
	"pistol_hush",
	"Пистолет «Шорох»",
	"«Вектор», в который кто-то терпеливо вточил глушитель. Выстрел слышно шагов на десять, дальше только щелчок затвора.",
	900,
	{ noise = 0.18, sealed = { "Muzzle" } }
)
named(
	"smg_kestrel",
	"smg_steady",
	"ПП «Полоз»",
	"«Гадюка» с самодельным противовесом. Ствол не ведёт: можно держать спуск, пока магазин не кончится.",
	2600,
	{ recoil = 0.15 }
)
named(
	"shotgun_hound",
	"shotgun_slug",
	"Обрез «Жакан»",
	"Стволы пересверлены под одну тяжёлую пулю вместо дроби. Бьёт далеко и точно, но промахнуться можно всего один раз.",
	1700,
	{ damage = 92, pellets = 1, spread = 1.1, range = 240, headshotMultiplier = 2 }
)
named(
	"shotgun_chaser",
	"shotgun_rush",
	"Дробовик «Скороход»",
	"Патроны сидят в планке на ствольной коробке, прямо под рукой. Полный магазин набивается за полторы секунды.",
	4200,
	{ reloadTime = 1.5 }
)
named(
	"rifle_kvr",
	"rifle_elder",
	"Автомат «Старшина»",
	"АК-74 старшины с «Радара»: журнал он вёл ровно, автомат чистил так же. Не клинит никогда и стреляет, даже когда разбит вдребезги.",
	6000,
	{ tough = true }
)
named(
	"pistol_hawk",
	"pistol_return",
	"Пистолет «Бумеранг»",
	"На рукояти зарубки, и все в один ряд. Пуля, попавшая в голову, магазин не тратит.",
	4000,
	{ refund = true }
)
named(
	"dmr_lance",
	"dmr_awl",
	"Винтовка «Шило»",
	"Ствол под сердечник от бронебойной авиапушки. Никакая броня для этой пули не помеха.",
	11500,
	{ pierce = 1 }
)
named(
	"armor_jacket",
	"armor_hush",
	"Куртка «Тихий шаг»",
	"Подошвы подбиты войлоком, пряжки обмотаны. На бегу вас почти не слышно, а от пули она спасает не лучше любой другой.",
	900,
	{ hearing = 0.25 }
)
named(
	"armor_drifter",
	"armor_lead",
	"Комбинезон «Свинцовая душа»",
	"Под подкладкой листы свинца от рентгеновского кабинета. Артефакты на поясе почти не светят на хозяина.",
	4800,
	{ beltShield = Config.Inventory.BeltShieldMax }
)
named(
	"armor_exo",
	"armor_marathon",
	"Экзоскелет «Марафон»",
	"Опытный каркас из мастерской Вельца, колени на облегчённом приводе. Груза берёт меньше, зато в нём можно бегать.",
	38000,
	{ noSprint = false, carryBonus = 20 }
)

-- ============================================================ API

function Items.get(id: string): ItemDef?
	return defs[id]
end

function Items.require(id: string): ItemDef
	local def = defs[id]
	if def == nil then
		error("unknown item id " .. tostring(id), 2)
	end
	return def
end

function Items.exists(id: string): boolean
	return defs[id] ~= nil
end

function Items.all(): { [string]: ItemDef }
	return defs
end

-- Обычная вещь, от которой взяты модель, звуки и хват. У обычной вещи это она сама.
function Items.base(id: string): string
	local def = defs[id]
	return def and def.base or id
end

-- Встаёт ли обвес на этот ствол.
function Items.fits(weaponId: string, modId: string): boolean
	local gun, def = defs[weaponId], defs[modId]
	local mod = def and def.mod
	if mod == nil or table.find(mod.fits, Items.base(weaponId)) == nil then
		return false
	end
	local sealed = gun and gun.weapon and gun.weapon.sealed
	return sealed == nil or table.find(sealed, mod.slot) == nil
end

-- Ключ от замка на карте: его нельзя выбросить, продать или потерять при смерти.
function Items.isKey(id: string): boolean
	return string.sub(id, 1, 4) == "key_" and defs[id] ~= nil
end

-- Сюжетное и ключи: их не выбросить и не убрать в ящик.
function Items.isStory(id: string): boolean
	local def = defs[id]
	return def ~= nil and def.category == "Quest"
end

-- Слот экипировки, в который предмет может быть надет (без номера для артефактов).
function Items.equipSlotKind(def: ItemDef): string?
	if def.category == "Weapon" and def.weapon then
		return def.weapon.slot
	elseif def.category == "Armor" then
		return "Armor"
	elseif def.category == "Helmet" then
		return "Helmet"
	elseif def.category == "Artifact" then
		return "Artifact"
	end
	return nil
end

return Items
