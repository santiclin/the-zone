--!strict
-- Типы аномалий. Оригинальные названия; значения AnomalyType с карты приводятся через алиасы.

export type AnomalyDef = {
	id: string,
	name: string,
	damageType: string,
	mode: "Burst" | "Continuous",
	damage: number, -- урон за срабатывание (Burst) или в секунду (Continuous); атрибут Damage переопределяет
	radius: number,
	cooldown: number,
	impulse: number?, -- >0 отбрасывает от центра, <0 притягивает
	radiation: number?, -- доза/с рядом (Continuous)
	staminaDrain: number?,
	artifacts: { { id: string, minTier: number, weight: number } },
}

local defs: { [string]: AnomalyDef } = {
	Thermal = {
		id = "Thermal",
		name = "Горнило",
		damageType = "Fire",
		mode = "Burst",
		damage = 30,
		radius = 6,
		cooldown = 3,
		artifacts = {
			{ id = "art_cinder", minTier = 1, weight = 6 },
			{ id = "art_droplet", minTier = 2, weight = 4 },
			{ id = "art_shellstone", minTier = 3, weight = 2 },
		},
	},
	Arc = {
		id = "Arc",
		name = "Дуга",
		damageType = "Electric",
		mode = "Burst",
		damage = 40,
		radius = 7,
		cooldown = 4,
		artifacts = {
			{ id = "art_battery", minTier = 1, weight = 5 },
			{ id = "art_stormheart", minTier = 2, weight = 3 },
		},
	},
	Gravity = {
		id = "Gravity",
		name = "Тягун",
		damageType = "Gravity",
		mode = "Burst",
		damage = 45,
		radius = 8,
		cooldown = 5,
		impulse = -70,
		artifacts = {
			{ id = "art_twist", minTier = 1, weight = 5 },
			{ id = "art_shellstone", minTier = 1, weight = 3 },
			{ id = "art_goldfish", minTier = 3, weight = 2 },
		},
	},
	Shockwave = {
		id = "Shockwave",
		name = "Толчок",
		damageType = "Gravity",
		mode = "Burst",
		damage = 18,
		radius = 6,
		cooldown = 3,
		impulse = 110,
		artifacts = {
			{ id = "art_shellstone", minTier = 1, weight = 2 },
			{ id = "art_nightstar", minTier = 2, weight = 3 },
		},
	},
	Acid = {
		id = "Acid",
		name = "Кислотная лужа",
		damageType = "Chemical",
		mode = "Continuous",
		damage = 9,
		radius = 6,
		cooldown = 0,
		artifacts = { { id = "art_veinroot", minTier = 1, weight = 5 }, { id = "art_bubble", minTier = 2, weight = 2 } },
	},
	Psi = {
		id = "Psi",
		name = "Пси-поле",
		damageType = "Psi",
		mode = "Continuous",
		damage = 5,
		radius = 14,
		cooldown = 0,
		staminaDrain = 6,
		artifacts = { { id = "art_moonglass", minTier = 1, weight = 5 }, { id = "art_soul", minTier = 4, weight = 2 } },
	},
	Radiation = {
		id = "Radiation",
		name = "Радиоактивное пятно",
		damageType = "Radiation",
		mode = "Continuous",
		damage = 0,
		radius = 10,
		cooldown = 0,
		radiation = 12,
		artifacts = {},
	},
}

-- Временные алиасы значений AnomalyType (CONTRACTS §5.6).
local aliases: { [string]: string } = {
	Electro = "Arc",
	Burner = "Thermal",
	Vortex = "Gravity",
	Springboard = "Shockwave",
	FruitPunch = "Acid",
	PsiField = "Psi",
}

local Anomalies = {}

function Anomalies.resolve(value: string?): AnomalyDef?
	if value == nil then
		return nil
	end
	return defs[value] or defs[aliases[value] or ""]
end

function Anomalies.all(): { [string]: AnomalyDef }
	return defs
end

-- Выбрать артефакт по типу аномалии и уровню. rng: () -> [0,1).
function Anomalies.rollArtifact(def: AnomalyDef, tier: number, rng: () -> number): string?
	local pool = {}
	local total = 0
	for _, a in def.artifacts do
		if tier >= a.minTier then
			table.insert(pool, a)
			total += a.weight
		end
	end
	if total <= 0 then
		return nil
	end
	local r = rng() * total
	for _, a in pool do
		r -= a.weight
		if r < 0 then
			return a.id
		end
	end
	return pool[#pool].id
end

return Anomalies
