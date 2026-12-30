--!strict
-- Архетипы NPC и мутантов. Все существа оригинальные.

export type RareGun = { id: string, chance: number }

export type AttackDef = {
	kind: "Melee" | "Ranged",
	damage: number,
	damageType: string,
	range: number,
	cooldown: number,
	accuracy: number?, -- 0..1 для дальнего боя
	pellets: number?,
	weaponId: string?, -- для визуала (ShotFired)
	rare: { RareGun }?, -- изредка в руках другой ствол, он же остаётся на теле
	windup: number?, -- задержка перед ударом
	slam: number?, -- удар по земле: достаёт всех, кто стоит на ней в этом радиусе
}

export type Archetype = {
	id: string,
	name: string,
	faction: string,
	kind: "Mutant" | "Human",
	health: number,
	walkSpeed: number,
	runSpeed: number,
	detectRange: number,
	fov: number, -- градусы
	hearingRange: number,
	attack: AttackDef,
	protection: { [string]: number }?,
	lootTable: string?,
	fleeHealth: number?, -- доля здоровья, при которой убегает
	stealth: boolean?, -- прозрачен, пока не атакует
	passive: boolean?, -- не нападает первым даже на врагов
	mindless: boolean?, -- зомбированный: не прячется, не сидит у костра, не разговаривает, бредёт
	regen: number?, -- доля здоровья в секунду, когда его давно не трогали
	guarded: boolean?, -- ножом в спину с одного удара не убить
	grenades: boolean?, -- бросает гранаты в засевшего игрока
	npcDamage: number?, -- доля урона, которую он получает от других NPC: зверя из задания убивает игрок
	model: string?, -- имя модели в ServerStorage.ZoneWorldAssets
	looks: { string }?, -- варианты облика вместо model; model остаётся запасной
	body: { size: Vector3, color: Color3, quadruped: boolean },
}

local Npcs = {}

-- Бродяги выглядят по-разному: новичкам куртки и плащи, опытным броня и маски.
local ROOKIE_LOOKS = { "Drifter_Leather", "Drifter_Green", "Drifter_Balaclava", "Drifter_Grey", "Drifter_Raincoat" }
local VETERAN_LOOKS = { "Drifter_Gasmask", "Drifter_Armor", "Drifter_Glasses", "Drifter_Vest" }

local defs: { [string]: Archetype } = {}

local function add(a: Archetype)
	defs[a.id] = a
end

-- ============================================================ мутанты

add({
	id = "mut_gnawer",
	name = "Грызун",
	faction = "Mutants",
	kind = "Mutant",
	health = 45,
	walkSpeed = 10,
	runSpeed = 22,
	detectRange = 70,
	fov = 200,
	hearingRange = 90,
	attack = { kind = "Melee", damage = 5, damageType = "Claw", range = 5, cooldown = 0.9, windup = 0.15 },
	lootTable = "corpse_gnawer",
	fleeHealth = 0.2,
	model = "Gnawer",
	body = { size = Vector3.new(1.6, 1.4, 3.2), color = Color3.fromRGB(95, 75, 60), quadruped = true },
})

add({
	id = "mut_howler",
	name = "Воющий пёс",
	faction = "Mutants",
	kind = "Mutant",
	health = 110,
	walkSpeed = 11,
	runSpeed = 23,
	detectRange = 90,
	fov = 220,
	hearingRange = 120,
	attack = { kind = "Melee", damage = 14, damageType = "Claw", range = 5.5, cooldown = 1.1, windup = 0.18 },
	lootTable = "corpse_gnawer",
	model = "Howler",
	body = { size = Vector3.new(2, 2, 4), color = Color3.fromRGB(70, 60, 55), quadruped = true },
})

add({
	id = "mut_bloater",
	name = "Пузырь",
	faction = "Mutants",
	kind = "Mutant",
	health = 160,
	walkSpeed = 4.5,
	runSpeed = 11,
	detectRange = 40,
	fov = 140,
	hearingRange = 50,
	attack = { kind = "Melee", damage = 16, damageType = "Melee", range = 5, cooldown = 1.6, windup = 0.45 },
	lootTable = "corpse_mutant",
	model = "Bloater",
	body = { size = Vector3.new(3, 2.6, 3.4), color = Color3.fromRGB(170, 120, 110), quadruped = true },
})

add({
	id = "mut_tusker",
	name = "Секач",
	faction = "Mutants",
	kind = "Mutant",
	health = 220,
	walkSpeed = 8,
	runSpeed = 25,
	detectRange = 60,
	fov = 160,
	hearingRange = 70,
	attack = { kind = "Melee", damage = 28, damageType = "Melee", range = 6, cooldown = 2.0, windup = 0.25 },
	protection = { Bullet = 0.25 },
	lootTable = "corpse_tusker",
	model = "Tusker",
	body = { size = Vector3.new(3, 2.6, 5), color = Color3.fromRGB(110, 85, 65), quadruped = true },
})

add({
	id = "mut_crawler",
	name = "Ползун",
	faction = "Mutants",
	kind = "Mutant",
	health = 130,
	walkSpeed = 9,
	runSpeed = 24,
	detectRange = 60,
	fov = 180,
	hearingRange = 90,
	attack = { kind = "Melee", damage = 15, damageType = "Claw", range = 5, cooldown = 1.0, windup = 0.25 },
	lootTable = "corpse_mutant",
	model = "Crawler",
	body = { size = Vector3.new(2, 3.6, 1.4), color = Color3.fromRGB(90, 100, 80), quadruped = false },
})

add({
	id = "mut_shade",
	name = "Кровосос",
	faction = "Mutants",
	kind = "Mutant",
	health = 280,
	walkSpeed = 10,
	runSpeed = 26,
	detectRange = 75,
	fov = 200,
	hearingRange = 100,
	attack = { kind = "Melee", damage = 32, damageType = "Claw", range = 6, cooldown = 1.4, windup = 0.2 },
	lootTable = "corpse_mutant_rare",
	stealth = true,
	model = "Shade",
	body = { size = Vector3.new(2.2, 5.4, 1.6), color = Color3.fromRGB(60, 40, 45), quadruped = false },
})

add({
	id = "mut_puppeteer",
	name = "Кукловод",
	faction = "Mutants",
	kind = "Mutant",
	health = 350,
	walkSpeed = 5,
	runSpeed = 9,
	detectRange = 80,
	fov = 360,
	hearingRange = 80,
	attack = { kind = "Ranged", damage = 9, damageType = "Psi", range = 60, cooldown = 1.5, accuracy = 1 },
	lootTable = "corpse_mutant_rare",
	model = "Puppeteer",
	body = { size = Vector3.new(2.4, 5, 1.6), color = Color3.fromRGB(150, 130, 150), quadruped = false },
})

add({
	id = "mut_behemoth",
	name = "Бегемот",
	faction = "Mutants",
	kind = "Mutant",
	health = 700,
	walkSpeed = 6,
	runSpeed = 14,
	detectRange = 60,
	fov = 150,
	hearingRange = 80,
	attack = { kind = "Melee", damage = 45, damageType = "Melee", range = 7, cooldown = 2.8, windup = 0.9, slam = 15 },
	protection = { Bullet = 0.35 },
	lootTable = "corpse_behemoth",
	regen = 0.01,
	npcDamage = 0.1, -- отряды с «Промзоны» стреляют в него часами, игроку доставался полумёртвый
	model = "Behemoth",
	body = { size = Vector3.new(6, 7, 4), color = Color3.fromRGB(120, 105, 95), quadruped = false },
})

-- ============================================================ люди

local humanBody = function(color: Color3)
	return { size = Vector3.new(2, 5, 1.2), color = color, quadruped = false }
end

add({
	id = "rookie_drifter",
	name = "Новичок",
	faction = "Drifters",
	kind = "Human",
	health = 100,
	walkSpeed = 5.4,
	runSpeed = 9.5,
	detectRange = 80,
	fov = 150,
	hearingRange = 90,
	attack = {
		kind = "Ranged",
		damage = 9,
		damageType = "Bullet",
		range = 120,
		cooldown = 0.6,
		accuracy = 0.45,
		weaponId = "pistol_vektor",
	},
	protection = { Bullet = 0.05 },
	lootTable = "corpse_drifter",
	fleeHealth = 0.25,
	model = "Drifter_Leather",
	looks = ROOKIE_LOOKS,
	body = humanBody(Color3.fromRGB(120, 110, 90)),
})

add({
	id = "veteran_drifter",
	name = "Опытный бродяга",
	faction = "Drifters",
	kind = "Human",
	health = 140,
	walkSpeed = 5.4,
	runSpeed = 9.5,
	detectRange = 120,
	fov = 160,
	hearingRange = 120,
	attack = {
		kind = "Ranged",
		damage = 13,
		damageType = "Bullet",
		range = 220,
		cooldown = 0.35,
		accuracy = 0.55,
		weaponId = "rifle_kvr",
		rare = { { id = "rifle_tr301", chance = 0.15 }, { id = "rifle_vintar", chance = 0.05 } },
	},
	protection = { Bullet = 0.2 },
	lootTable = "corpse_drifter_rich",
	model = "Drifter_Vest",
	looks = VETERAN_LOOKS,
	grenades = true,
	body = humanBody(Color3.fromRGB(100, 110, 80)),
})

-- Командир группировки, на которого подняли оружие (LeaderService). Имя, облик и группировку даёт Data/Leaders.
add({
	id = "leader",
	name = "Командир",
	faction = "Drifters",
	kind = "Human",
	health = 220,
	walkSpeed = 5.4,
	runSpeed = 9.5,
	detectRange = 130,
	fov = 180,
	hearingRange = 130,
	attack = {
		kind = "Ranged",
		damage = 14,
		damageType = "Bullet",
		range = 220,
		cooldown = 0.32,
		accuracy = 0.55,
		weaponId = "rifle_tr301",
	},
	protection = { Bullet = 0.25 },
	lootTable = "corpse_drifter_rich",
	guarded = true,
	model = "Drifter_Armor",
	grenades = true,
	body = humanBody(Color3.fromRGB(90, 84, 76)),
})

add({
	id = "campfire_drifter",
	name = "Бродяга у костра",
	faction = "Drifters",
	kind = "Human",
	health = 100,
	walkSpeed = 4.8,
	runSpeed = 9,
	detectRange = 70,
	fov = 140,
	hearingRange = 80,
	attack = {
		kind = "Ranged",
		damage = 9,
		damageType = "Bullet",
		range = 120,
		cooldown = 0.6,
		accuracy = 0.45,
		weaponId = "pistol_vektor",
	},
	lootTable = "corpse_drifter",
	model = "Drifter_Leather",
	looks = ROOKIE_LOOKS,
	body = humanBody(Color3.fromRGB(130, 115, 95)),
})

add({
	id = "village_guard",
	name = "Часовой лагеря",
	faction = "Drifters",
	kind = "Human",
	health = 180,
	walkSpeed = 5,
	runSpeed = 9,
	detectRange = 140,
	fov = 180,
	hearingRange = 140,
	attack = {
		kind = "Ranged",
		damage = 14,
		damageType = "Bullet",
		range = 250,
		cooldown = 0.3,
		accuracy = 0.6,
		weaponId = "rifle_kvr",
	},
	protection = { Bullet = 0.3 },
	lootTable = "corpse_drifter_rich",
	model = "Drifter_Vest",
	looks = VETERAN_LOOKS,
	body = humanBody(Color3.fromRGB(90, 100, 75)),
})

add({
	id = "bandit_scout",
	name = "Падальщик",
	faction = "Scavengers",
	kind = "Human",
	health = 90,
	walkSpeed = 5.4,
	runSpeed = 10,
	detectRange = 90,
	fov = 150,
	hearingRange = 100,
	attack = {
		kind = "Ranged",
		damage = 7,
		damageType = "Bullet",
		range = 120,
		cooldown = 0.55,
		accuracy = 0.32,
		weaponId = "pistol_vektor",
		rare = { { id = "pistol_hawk", chance = 0.08 }, { id = "rifle_aks74u", chance = 0.06 } },
	},
	lootTable = "corpse_scavenger",
	fleeHealth = 0.2,
	model = "Bandit_Scout",
	body = humanBody(Color3.fromRGB(50, 50, 50)),
})

add({
	id = "bandit_raider",
	name = "Налётчик",
	faction = "Scavengers",
	kind = "Human",
	health = 120,
	walkSpeed = 5.4,
	runSpeed = 10,
	detectRange = 80,
	fov = 150,
	hearingRange = 100,
	attack = {
		kind = "Ranged",
		damage = 7,
		pellets = 5,
		damageType = "Bullet",
		range = 45,
		cooldown = 1.2,
		accuracy = 0.5,
		weaponId = "shotgun_hound",
		rare = { { id = "shotgun_chaser", chance = 0.2 }, { id = "rifle_aks74u", chance = 0.15 } },
	},
	protection = { Bullet = 0.1 },
	lootTable = "corpse_scavenger",
	model = "Bandit_Scout",
	grenades = true,
	body = humanBody(Color3.fromRGB(40, 40, 45)),
})

add({
	id = "military_patrol",
	name = "Солдат Гарнизона",
	faction = "Garrison",
	kind = "Human",
	health = 160,
	walkSpeed = 5.4,
	runSpeed = 9.5,
	detectRange = 115,
	fov = 160,
	hearingRange = 130,
	attack = {
		kind = "Ranged",
		damage = 9,
		damageType = "Bullet",
		range = 260,
		cooldown = 0.3,
		accuracy = 0.5,
		weaponId = "rifle_kvr",
		rare = {
			{ id = "rifle_val", chance = 0.1 },
			{ id = "mg_pkm", chance = 0.08 },
			{ id = "rifle_tr301", chance = 0.12 },
		},
	},
	protection = { Bullet = 0.25 },
	lootTable = "corpse_military",
	grenades = true,
	model = "Military_Trooper",
	body = humanBody(Color3.fromRGB(85, 100, 70)),
})

-- Дезертиры: та же форма и те же автоматы, но без приказа и без брони первой свежести.
add({
	id = "deserter",
	name = "Дезертир",
	faction = "Scavengers",
	kind = "Human",
	health = 120,
	walkSpeed = 5.4,
	runSpeed = 9,
	detectRange = 110,
	fov = 160,
	hearingRange = 130,
	attack = {
		kind = "Ranged",
		damage = 8,
		damageType = "Bullet",
		range = 240,
		cooldown = 0.32,
		accuracy = 0.42,
		weaponId = "rifle_aks74u",
		rare = { { id = "rifle_kvr", chance = 0.25 }, { id = "shotgun_hound", chance = 0.15 } },
	},
	protection = { Bullet = 0.15 },
	npcDamage = 0.4, -- облаву отбивает игрок, люди Крота только помогают
	grenades = true,
	lootTable = "corpse_military",
	model = "Military_Trooper",
	body = humanBody(Color3.fromRGB(85, 100, 70)),
})

-- Старший у ЧАЭС: медленный, не бегает, держит много пуль.
add({
	id = "choir_exo",
	name = "Боец в экзоскелете",
	faction = "Choir",
	kind = "Human",
	health = 280,
	walkSpeed = 4.6,
	runSpeed = 7.5,
	detectRange = 115,
	fov = 150,
	hearingRange = 110,
	attack = {
		kind = "Ranged",
		damage = 10,
		damageType = "Bullet",
		range = 200,
		cooldown = 0.3,
		accuracy = 0.5,
		weaponId = "rifle_val",
		rare = { { id = "mg_pkm", chance = 0.25 }, { id = "rifle_vintar", chance = 0.15 } },
	},
	protection = { Bullet = 0.4 },
	lootTable = "corpse_exo",
	guarded = true,
	grenades = true,
	model = "Military_Exo",
	body = humanBody(Color3.fromRGB(70, 74, 60)),
})

add({
	id = "scientist",
	name = "Исследователь",
	faction = "Researchers",
	kind = "Human",
	health = 80,
	walkSpeed = 4.8,
	runSpeed = 9,
	detectRange = 60,
	fov = 140,
	hearingRange = 70,
	attack = { kind = "Melee", damage = 4, damageType = "Melee", range = 4, cooldown = 1.5 },
	passive = true,
	fleeHealth = 1,
	lootTable = "corpse_scientist",
	model = "Researcher_Scientist",
	body = humanBody(Color3.fromRGB(200, 190, 90)),
})

-- Люди с выжженным разумом. Стреляют плохо и не прячутся, зато и боли не замечают.
add({
	id = "zombie",
	name = "Зомбированный",
	faction = "Mutants",
	kind = "Human",
	health = 130,
	walkSpeed = 3,
	runSpeed = 5.6,
	detectRange = 60,
	fov = 120,
	hearingRange = 80,
	attack = {
		kind = "Ranged",
		damage = 7,
		damageType = "Bullet",
		range = 110,
		cooldown = 1.1,
		accuracy = 0.22,
		weaponId = "pistol_vektor",
		rare = { { id = "rifle_aks74u", chance = 0.25 }, { id = "shotgun_hound", chance = 0.15 } },
	},
	mindless = true,
	lootTable = "corpse_drifter",
	model = "Drifter_Green",
	looks = { "Drifter_Green", "Drifter_Balaclava", "Drifter_Gasmask", "Drifter_Leather", "Military_Trooper" },
	body = humanBody(Color3.fromRGB(90, 94, 80)),
})

-- ============================================================ алиасы значений с карты

-- MutantType из Zone_MutantSpawn -> архетип. Оригинальные значения и временные алиасы (CONTRACTS §5.6).
local mutantTypes: { [string]: string } = {
	Gnawer = "mut_gnawer",
	Howler = "mut_howler",
	Bloater = "mut_bloater",
	Tusker = "mut_tusker",
	Crawler = "mut_crawler",
	Shade = "mut_shade",
	Puppeteer = "mut_puppeteer",
	Behemoth = "mut_behemoth",
	-- временные алиасы
	BlindDog = "mut_gnawer",
	Pseudodog = "mut_howler",
	Flesh = "mut_bloater",
	Boar = "mut_tusker",
	Snork = "mut_crawler",
	Bloodsucker = "mut_shade",
	Controller = "mut_puppeteer",
}

-- Прежние NpcArchetype с карты.
local npcAliases: { [string]: string } = {
	rookie_stalker = "rookie_drifter",
	veteran_stalker = "veteran_drifter",
	campfire_stalker = "campfire_drifter",
}

-- Прежние имена моделей в ServerStorage.ZoneWorldAssets.NPCModels.
local legacyModels: { [string]: string } = {
	Drifter_Leather = "Drifter_Rookie",
	Drifter_Vest = "Drifter_Veteran",
}

function Npcs.legacyModel(name: string?): string?
	return if name then legacyModels[name] else nil
end

-- Облик, который сейчас реже всего встречается. used: сколько живых носит каждый. roll(n): число от 1 до n.
function Npcs.pickLook(looks: { string }?, used: { [string]: number }, roll: (number) -> number): string?
	if looks == nil or #looks == 0 then
		return nil
	end
	local least = math.huge
	local rare: { string } = {}
	for _, look in looks do
		local n = used[look] or 0
		if n < least then
			least = n
			table.clear(rare)
		end
		if n == least then
			table.insert(rare, look)
		end
	end
	return rare[roll(#rare)]
end

-- Ствол для нового NPC. roll от 0 до 1: сначала редкие по своим шансам, иначе обычный.
function Npcs.pickWeapon(attack: AttackDef, roll: number): string?
	for _, other in (attack.rare or {}) :: { RareGun } do
		if roll < other.chance then
			return other.id
		end
		roll -= other.chance
	end
	return attack.weaponId
end

function Npcs.get(id: string): Archetype?
	return defs[id]
end

function Npcs.all(): { [string]: Archetype }
	return defs
end

-- Архетип по значению MutantType либо прямому id.
function Npcs.resolveMutant(value: string?): Archetype?
	if value == nil then
		return nil
	end
	local id = mutantTypes[value] or value
	return defs[id]
end

function Npcs.resolve(value: string?): Archetype?
	if value == nil then
		return nil
	end
	return defs[value] or defs[npcAliases[value] or ""] or Npcs.resolveMutant(value)
end

return Npcs
