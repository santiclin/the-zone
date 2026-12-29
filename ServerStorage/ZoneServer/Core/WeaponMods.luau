--!strict
-- Модификации оружия: совместимость и итоговые характеристики. Чистая логика.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Items = require(Shared.Items)
local Upgrades = require(Shared.Upgrades)

export type Mods = { [string]: string } -- слот -> id модификации

local WeaponMods = {}

function WeaponMods.fits(weaponId: string, modId: string): boolean
	local def = Items.get(modId)
	return def ~= nil and def.mod ~= nil and table.find(def.mod.fits, weaponId) ~= nil
end

local function each(mods: Mods?, fn: (Types.ModStats) -> ())
	if mods then
		for _, id in mods do
			local def = Items.get(id)
			if def and def.mod then
				fn(def.mod)
			end
		end
	end
end

-- Характеристики оружия с учётом улучшений и модификаций. Без них возвращает исходную таблицу.
function WeaponMods.effective(base: Types.WeaponStats, mods: Mods?, upgrades: Upgrades.Levels?): Types.WeaponStats
	local weapon = Upgrades.weapon(base, upgrades)
	if mods == nil or next(mods) == nil then
		return weapon
	end
	local out = table.clone(weapon)
	each(mods, function(m)
		out.spread *= m.spread or 1
		out.range *= m.range or 1
		if out.magazine then
			out.magazine += m.magazine or 0
		end
		if out.reloadTime then
			out.reloadTime *= m.reload or 1
		end
	end)
	return out
end

-- Множитель слышимости выстрела для NPC.
function WeaponMods.noise(mods: Mods?): number
	local k = 1
	each(mods, function(m)
		k *= m.noise or 1
	end)
	return k
end

-- Множитель отдачи от дульных компенсаторов.
function WeaponMods.recoil(mods: Mods?): number
	local k = 1
	each(mods, function(m)
		k *= m.recoil or 1
	end)
	return k
end

-- Характеристики установленного подствольного гранатомёта, если он есть.
function WeaponMods.underbarrel(mods: Mods?): Types.UnderbarrelStats?
	local id = mods and mods.Underbarrel
	local def = if id then Items.get(id) else nil
	return if def and def.mod then def.mod.underbarrel else nil
end

-- Оптический прицел, установленный в слот Sight.
function WeaponMods.optic(mods: Mods?): (boolean, number?, string?)
	local id = mods and mods.Sight
	local def = if id then Items.get(id) else nil
	local m = if def then def.mod else nil
	if m and m.scoped then
		return true, m.zoom, m.reticle
	end
	return false, nil, nil
end

function WeaponMods.weight(mods: Mods?): number
	local total = 0
	if mods then
		for _, id in mods do
			local def = Items.get(id)
			total += if def then def.weight else 0
		end
	end
	return total
end

-- Оставить только существующие и подходящие модификации в своих слотах.
function WeaponMods.sanitize(raw: any, weaponId: string): Mods?
	if type(raw) ~= "table" then
		return nil
	end
	local out: Mods = {}
	for slot, id in raw do
		if type(slot) == "string" and type(id) == "string" and WeaponMods.fits(weaponId, id) then
			local def = Items.get(id)
			if def and def.mod and def.mod.slot == slot then
				out[slot] = id
			end
		end
	end
	return if next(out) then out else nil
end

return WeaponMods
