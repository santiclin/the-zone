--!strict
-- Улучшения оружия и костюмов, которые за деньги делают торговцы. Чистый расчёт: им пользуются и сервер, и карточка предмета.
-- На предмете хранится { id улучшения -> ступень }.

local Types = require(script.Parent.Types)
local Config = require(script.Parent.Config)

type ItemDef = Types.ItemDef
export type Levels = { [string]: number }

export type Upgrade = {
	id: string,
	name: string,
	note: string, -- что даёт одна ступень
	kinds: { [string]: boolean }, -- категории предметов
	max: number,
	tier: number?, -- с какого уровня мастерской доступна первая ступень
	cost: { number }, -- доля цены предмета за каждую ступень
	least: { number }, -- но не дешевле
	-- оружие, множители за ступень
	spread: number?,
	range: number?,
	reload: number?,
	jam: number?,
	recoil: number?,
	wear: number?,
	-- костюм и шлем
	protect: { [string]: number }?, -- доля оставшегося урона, которую снимает ступень
	carry: number?,
	beltShield: number?, -- доля излучения артефактов
}

local GUN = { Weapon = true }
local SUIT = { Armor = true, Helmet = true }

local list: { Upgrade } = {
	{
		id = "barrel",
		name = "Точный ствол",
		note = "разброс −12%, дальность +6%",
		kinds = GUN,
		max = 2,
		cost = { 0.25, 0.5 },
		least = { 200, 450 },
		spread = 0.88,
		range = 1.06,
	},
	{
		id = "action",
		name = "Отлаженный затвор",
		note = "перезарядка −10%, клинит на треть реже",
		kinds = GUN,
		max = 2,
		cost = { 0.2, 0.4 },
		least = { 150, 400 },
		reload = 0.9,
		jam = 0.66,
	},
	{
		id = "stock",
		name = "Подогнанная рукоять",
		note = "отдача −15%",
		kinds = GUN,
		max = 2,
		cost = { 0.2, 0.4 },
		least = { 150, 400 },
		recoil = 0.85,
	},
	{
		id = "parts",
		name = "Усиленные детали",
		note = "износ −25%",
		kinds = GUN,
		max = 2,
		cost = { 0.15, 0.3 },
		least = { 120, 300 },
		wear = 0.75,
	},
	{
		id = "plates",
		name = "Бронепластины",
		note = "пули, когти и удары −8%",
		kinds = SUIT,
		max = 2,
		cost = { 0.25, 0.5 },
		least = { 200, 500 },
		protect = { Bullet = 0.08, Claw = 0.08, Melee = 0.08 },
	},
	{
		id = "lining",
		name = "Защитная пропитка",
		note = "жар, ток, химия и радиация −8%",
		kinds = SUIT,
		max = 2,
		cost = { 0.25, 0.5 },
		least = { 200, 500 },
		protect = { Fire = 0.08, Electric = 0.08, Chemical = 0.08, Radiation = 0.08 },
	},
	{
		id = "harness",
		name = "Разгрузка",
		note = "переноска +3 кг",
		kinds = { Armor = true },
		max = 2,
		cost = { 0.2, 0.4 },
		least = { 200, 450 },
		carry = 3,
	},
	{
		id = "container",
		name = "Свинцовый пояс",
		note = "артефакты излучают на 30% меньше",
		kinds = { Armor = true },
		max = 1,
		tier = 2,
		cost = { 0.45 },
		least = { 2500 },
		beltShield = 0.3,
	},
}

local byId: { [string]: Upgrade } = {}
for _, u in list do
	byId[u.id] = u
end

local Upgrades = {}

function Upgrades.get(id: string): Upgrade?
	return byId[id]
end

function Upgrades.fits(def: ItemDef, u: Upgrade): boolean
	if u.kinds[def.category] ~= true or (def.weapon and def.weapon.kind ~= "Firearm") then
		return false
	end
	if u.beltShield and def.armor and (def.armor.beltShield or 0) >= Config.Inventory.BeltShieldMax then
		return false -- гасить уже нечего
	end
	if u.wear and def.weapon and def.weapon.tough then
		return false -- такому стволу износ не мешает
	end
	return true
end

-- Всё, что можно сделать с предметом, в постоянном порядке.
function Upgrades.forItem(def: ItemDef): { Upgrade }
	local out: { Upgrade } = {}
	for _, u in list do
		if Upgrades.fits(def, u) then
			table.insert(out, u)
		end
	end
	return out
end

-- Уровень мастерской, нужный для ступени.
function Upgrades.tierFor(u: Upgrade, level: number): number
	return math.max(level, u.tier or 1)
end

function Upgrades.cost(def: ItemDef, u: Upgrade, level: number): number
	return math.ceil(math.max(def.basePrice * u.cost[level], u.least[level]) / 10) * 10
end

-- Во сколько обошлись все улучшения предмета (без скидок).
function Upgrades.value(def: ItemDef, levels: Levels?): number
	local total = 0
	if levels then
		for id, level in levels do
			local u = byId[id]
			if u and Upgrades.fits(def, u) then
				for i = 1, math.min(level, u.max) do
					total += Upgrades.cost(def, u, i)
				end
			end
		end
	end
	return total
end

function Upgrades.sanitize(raw: any, def: ItemDef): Levels?
	if type(raw) ~= "table" then
		return nil
	end
	local out: Levels = {}
	for id, level in raw do
		local u = if type(id) == "string" then byId[id] else nil
		if u and Upgrades.fits(def, u) and type(level) == "number" and level == level then
			local n = math.clamp(math.floor(level), 0, u.max)
			if n > 0 then
				out[u.id] = n
			end
		end
	end
	return if next(out) then out else nil
end

-- Произведение множителя по всем ступеням.
local function product(levels: Levels?, field: (Upgrade) -> number?): number
	local k = 1
	if levels then
		for id, level in levels do
			local u = byId[id]
			local v = if u then field(u) else nil
			if v then
				k *= v ^ level
			end
		end
	end
	return k
end

function Upgrades.jam(levels: Levels?): number
	return product(levels, function(u)
		return u.jam
	end)
end

function Upgrades.recoil(levels: Levels?): number
	return product(levels, function(u)
		return u.recoil
	end)
end

function Upgrades.weapon(stats: Types.WeaponStats, levels: Levels?): Types.WeaponStats
	if levels == nil or next(levels) == nil then
		return stats
	end
	local out = table.clone(stats)
	out.spread *= product(levels, function(u)
		return u.spread
	end)
	out.range = math.floor(out.range * product(levels, function(u)
		return u.range
	end) + 0.5)
	out.conditionLossPerShot *= product(levels, function(u)
		return u.wear
	end)
	if out.reloadTime then
		out.reloadTime *= product(levels, function(u)
			return u.reload
		end)
	end
	return out
end

function Upgrades.armor(stats: Types.ArmorStats, levels: Levels?): Types.ArmorStats
	if levels == nil or next(levels) == nil then
		return stats
	end
	local out = table.clone(stats)
	local protection: { [any]: number } = table.clone(stats.protection :: any)
	for id, level in levels do
		local u = byId[id]
		if u == nil then
			continue
		end
		if u.protect then
			for kind, cut in u.protect do
				protection[kind] = 1 - (1 - (protection[kind] or 0)) * (1 - cut) ^ level
			end
		end
		if u.carry then
			out.carryBonus = (out.carryBonus or 0) + u.carry * level
		end
		if u.beltShield then
			out.beltShield = math.min((out.beltShield or 0) + u.beltShield * level, Config.Inventory.BeltShieldMax)
		end
	end
	out.protection = protection :: any
	return out
end

return Upgrades
