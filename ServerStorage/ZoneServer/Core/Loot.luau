--!strict
-- Чистая логика случайного лута. ГСЧ передаётся снаружи: () -> [0,1).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Zone.Shared.Types)
local InventoryCore = require(script.Parent.Inventory)

local Loot = {}

export type LootEntry = {
	id: string,
	min: number,
	max: number,
	weight: number,
	condition: { number }?, -- {min, max} для предметов с состоянием
}

export type LootTable = {
	rolls: { number }, -- {min, max} число бросков
	money: { number }?, -- {min, max}
	entries: { LootEntry },
	guaranteed: { LootEntry }?,
	emptyChance: number?, -- шанс, что контейнер пуст
}

export type LootDrop = {
	id: string,
	count: number,
	condition: number?,
	mods: { [string]: string }?,
	upgrades: { [string]: number }?,
	loaded: number?, -- патронов в магазине
	loadedAmmo: string?,
	glLoaded: number?, -- граната в подствольнике
}

local function randInt(rng: () -> number, lo: number, hi: number): number
	if hi <= lo then
		return lo
	end
	return lo + math.floor(rng() * (hi - lo + 1))
end

local function randRange(rng: () -> number, lo: number, hi: number): number
	return lo + (hi - lo) * rng()
end

local function makeDrop(rng: () -> number, e: LootEntry): LootDrop
	local drop: LootDrop = { id = e.id, count = randInt(rng, e.min, e.max) }
	if e.condition then
		drop.condition = math.floor(randRange(rng, e.condition[1], e.condition[2]) * 100) / 100
	end
	return drop
end

-- Оружие, которое было в руках убитого: потёртое, с неполным магазином.
local WORN = { 0.4, 0.7 }
function Loot.carried(rng: () -> number, id: string, magazine: number, ammo: string?): LootDrop
	return {
		id = id,
		count = 1,
		condition = math.floor(randRange(rng, WORN[1], WORN[2]) * 100) / 100,
		loaded = if ammo then randInt(rng, 0, magazine) else nil,
		loadedAmmo = ammo,
	}
end

-- Вещь из рюкзака целиком: с патронами в магазине и гранатой в подствольнике.
function Loot.whole(item: Types.ItemInstance): LootDrop
	return {
		id = item.id,
		count = item.count,
		condition = item.condition,
		mods = item.mods,
		upgrades = item.upgrades,
		loaded = item.loaded,
		loadedAmmo = item.loadedAmmo,
		glLoaded = item.glLoaded,
	}
end

-- Вынуть n штук из рюкзака. Патроны из магазина и граната из подствольника возвращаются в рюкзак,
-- а что не влезло — уходит вместе с оружием.
function Loot.takeOut(inv: Types.Inventory, item: Types.ItemInstance, n: number): { LootDrop }
	local drop = Loot.whole(item)
	drop.count = n
	drop.loaded, drop.loadedAmmo, drop.glLoaded = nil, nil, nil
	local drops: { LootDrop } = { drop }
	local rounds, grenades = item.loaded or 0, item.glLoaded or 0
	InventoryCore.remove(inv, item.uid, n)
	local function back(id: string?, count: number)
		if id == nil or count <= 0 then
			return
		end
		local _, _, _, added = InventoryCore.add(inv, id, count, { force = true, partial = true })
		if added < count then
			table.insert(drops, { id = id, count = count - added })
		end
	end
	back(item.loadedAmmo, rounds)
	back(item.glAmmo, grenades)
	return drops
end

-- Патроны, которые ещё лежат в магазине оружия убитого.
function Loot.rounds(drop: LootDrop): (string?, number)
	local n = drop.loaded or 0
	return if n > 0 then drop.loadedAmmo else nil, n
end

-- Положить вещь к остальным: простые предметы ложатся в свою стопку, вещи с состоянием — отдельно.
function Loot.put(drops: { LootDrop }, drop: LootDrop)
	local plain = drop.condition == nil and drop.mods == nil and drop.upgrades == nil and drop.loaded == nil
	if plain then
		for _, d in drops do
			if d.id == drop.id and d.condition == nil and d.mods == nil and d.upgrades == nil and d.loaded == nil then
				d.count += drop.count
				return
			end
		end
	end
	table.insert(drops, drop)
end

function Loot.pick(rng: () -> number, entries: { LootEntry }): LootEntry?
	local total = 0
	for _, e in entries do
		total += e.weight
	end
	if total <= 0 then
		return nil
	end
	local r = rng() * total
	for _, e in entries do
		r -= e.weight
		if r < 0 then
			return e
		end
	end
	return entries[#entries]
end

-- Бросить таблицу. Одинаковые id без состояния объединяются.
function Loot.roll(tbl: LootTable, rng: () -> number, multiplier: number?): ({ LootDrop }, number)
	local drops: { LootDrop } = {}
	local money = 0
	if tbl.emptyChance and rng() < tbl.emptyChance then
		return drops, 0
	end
	if tbl.guaranteed then
		for _, e in tbl.guaranteed do
			table.insert(drops, makeDrop(rng, e))
		end
	end
	local rolls = randInt(rng, tbl.rolls[1], tbl.rolls[2])
	rolls = math.max(0, math.floor(rolls * (multiplier or 1) + 0.5))
	for _ = 1, rolls do
		local e = Loot.pick(rng, tbl.entries)
		if e then
			table.insert(drops, makeDrop(rng, e))
		end
	end
	if tbl.money then
		money = randInt(rng, tbl.money[1], tbl.money[2])
	end
	-- объединение
	local merged: { LootDrop } = {}
	local index: { [string]: LootDrop } = {}
	for _, d in drops do
		if d.condition == nil and index[d.id] then
			index[d.id].count += d.count
		else
			table.insert(merged, d)
			if d.condition == nil then
				index[d.id] = d
			end
		end
	end
	return merged, money
end

return Loot
