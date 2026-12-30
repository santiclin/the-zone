--!strict
-- Чистая логика инвентаря (без Roblox API). Все функции мутируют переданный Inventory.
-- Атомарность: функция либо полностью применяет изменение, либо возвращает ошибку без изменений.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Upgrades = require(Shared.Upgrades)
local WeaponMods = require(script.Parent.WeaponMods)

type Inventory = Types.Inventory
type ItemInstance = Types.ItemInstance
type ItemDef = Types.ItemDef
type Protection = Types.Protection

export type ArtifactAggregate = {
	radiationPerSecond: number,
	healthPerSecond: number,
	staminaRegen: number,
	carryWeight: number,
	bleedingResist: number,
	protection: Protection,
}

export type AddOptions = {
	condition: number?,
	force: boolean?, -- игнорировать ограничение веса (награды квестов)
	partial: boolean?, -- добавить сколько влезет
	mods: { [string]: string }?, -- модификации поднятого оружия
	upgrades: { [string]: number }?, -- улучшения поднятого предмета
	loaded: number?, -- патронов в магазине поднятого оружия
	loadedAmmo: string?,
	glLoaded: number?, -- граната в подствольнике поднятого оружия
}

local Inventory = {}

local ARTIFACT_SLOTS = { "Artifact1", "Artifact2", "Artifact3", "Artifact4", "Artifact5" }
local WEAPON_SLOTS = { Primary = true, Secondary = true, Melee = true }
local ALL_SLOTS = {
	Primary = true,
	Secondary = true,
	Melee = true,
	Armor = true,
	Helmet = true,
	Artifact1 = true,
	Artifact2 = true,
	Artifact3 = true,
	Artifact4 = true,
	Artifact5 = true,
}

function Inventory.new(money: number?): Inventory
	return {
		items = {},
		equipment = {},
		activeWeapon = nil,
		money = money or Config.Inventory.StartingMoney,
		nextUid = 1,
	}
end

function Inventory.isEquipSlot(slot: string): boolean
	return ALL_SLOTS[slot] == true
end

local function newUid(inv: Inventory): string
	local uid = "i" .. tostring(inv.nextUid)
	inv.nextUid += 1
	return uid
end

function Inventory.get(inv: Inventory, uid: string): ItemInstance?
	return inv.items[uid]
end

function Inventory.equippedSlotOf(inv: Inventory, uid: string): string?
	for slot, u in inv.equipment do
		if u == uid then
			return slot
		end
	end
	return nil
end

function Inventory.equippedItem(inv: Inventory, slot: string): (ItemInstance?, ItemDef?)
	local uid = inv.equipment[slot]
	if uid == nil then
		return nil, nil
	end
	local item = inv.items[uid]
	if item == nil then
		return nil, nil
	end
	return item, Items.get(item.id)
end

function Inventory.activeWeapon(inv: Inventory): (ItemInstance?, ItemDef?)
	local slot = inv.activeWeapon
	if slot == nil then
		return nil, nil
	end
	return Inventory.equippedItem(inv, slot)
end

-- Характеристики надетого костюма или шлема вместе с улучшениями.
local function wornArmor(inv: Inventory, slot: string): (Types.ArmorStats?, ItemInstance?)
	local item, def = Inventory.equippedItem(inv, slot)
	if item == nil or def == nil or def.armor == nil then
		return nil, nil
	end
	return Upgrades.armor(def.armor, item.upgrades), item
end

-- ============================================================ вес и слоты

function Inventory.weight(inv: Inventory): number
	local total = 0
	for _, item in inv.items do
		local def = Items.get(item.id)
		if def then
			total += def.weight * item.count + WeaponMods.weight(item.mods)
		end
	end
	return math.floor(total * 100 + 0.5) / 100
end

-- Артефакт действует только из ячейки пояса. В рюкзаке он не лечит, не защищает и не излучает.
function Inventory.artifactEffects(inv: Inventory): ArtifactAggregate
	local agg: ArtifactAggregate = {
		radiationPerSecond = 0,
		healthPerSecond = 0,
		staminaRegen = 0,
		carryWeight = 0,
		bleedingResist = 0,
		protection = {},
	}
	local suit = wornArmor(inv, "Armor")
	local leak = 1 - math.clamp(suit and suit.beltShield or 0, 0, Config.Inventory.BeltShieldMax)
	for _, slot in ARTIFACT_SLOTS do
		local _, def = Inventory.equippedItem(inv, slot)
		local a = def and def.artifact
		if a then
			local dose = a.radiationPerSecond or 0
			agg.radiationPerSecond += if dose > 0 then dose * leak else dose
			agg.healthPerSecond += a.healthPerSecond or 0
			agg.staminaRegen += a.staminaRegen or 0
			agg.carryWeight += a.carryWeight or 0
			agg.bleedingResist = 1 - (1 - agg.bleedingResist) * (1 - (a.bleedingResist or 0))
			if a.protection then
				for dt, v in a.protection do
					agg.protection[dt] = 1 - (1 - (agg.protection[dt] or 0)) * (1 - v)
				end
			end
		end
	end
	return agg
end

function Inventory.maxWeight(inv: Inventory): number
	local w = Config.Inventory.BaseCarryWeight
	local suit = wornArmor(inv, "Armor")
	if suit and suit.carryBonus then
		w += suit.carryBonus
	end
	w += Inventory.artifactEffects(inv).carryWeight
	return math.max(10, w)
end

function Inventory.hardWeight(inv: Inventory): number
	return Inventory.maxWeight(inv) + Config.Inventory.HardWeightBonus
end

local function usedSlots(inv: Inventory): { [number]: string }
	local used: { [number]: string } = {}
	for uid, item in inv.items do
		used[item.slot] = uid
	end
	return used
end

function Inventory.freeSlotCount(inv: Inventory): number
	local n = 0
	for _ in inv.items do
		n += 1
	end
	return Config.Inventory.GridSlots - n
end

local function takeFreeSlot(used: { [number]: string }): number?
	for i = 1, Config.Inventory.GridSlots do
		if used[i] == nil then
			used[i] = "?"
			return i
		end
	end
	return nil
end

-- ============================================================ добавление / удаление

-- Сколько единиц id можно добавить с учётом веса и свободных слотов.
function Inventory.capacityFor(inv: Inventory, id: string, ignoreWeight: boolean?): number
	local def = Items.get(id)
	if def == nil then
		return 0
	end
	local byStacks = 0
	if def.maxStack > 1 and not def.hasCondition then
		for _, item in inv.items do
			if item.id == id then
				byStacks += math.max(0, def.maxStack - item.count)
			end
		end
	end
	byStacks += Inventory.freeSlotCount(inv) * def.maxStack
	if ignoreWeight or def.weight <= 0 then
		return byStacks
	end
	local room = Inventory.hardWeight(inv) - Inventory.weight(inv)
	local byWeight = math.max(0, math.floor((room + 1e-6) / def.weight))
	return math.min(byStacks, byWeight)
end

-- Добавить предметы. Возвращает (ok, err, uids, added).
function Inventory.add(
	inv: Inventory,
	id: string,
	count: number,
	opts: AddOptions?
): (boolean, string?, { string }, number)
	local def = Items.get(id)
	if def == nil or count < 1 or count ~= math.floor(count) then
		return false, "INVALID_ARGS", {}, 0
	end
	local options: AddOptions = opts or {}
	local capacity = Inventory.capacityFor(inv, id, options.force)
	local toAdd = count
	if capacity < count then
		if not options.partial or capacity <= 0 then
			local byStacksOnly = Inventory.capacityFor(inv, id, true)
			return false, if byStacksOnly < count then "NO_SPACE" else "OVERWEIGHT", {}, 0
		end
		toAdd = capacity
	end

	local uids: { string } = {}
	local remaining = toAdd
	if def.maxStack > 1 and not def.hasCondition then
		-- дозаполнение существующих стопок в порядке слотов
		local stacks: { ItemInstance } = {}
		for _, item in inv.items do
			if item.id == id and item.count < def.maxStack then
				table.insert(stacks, item)
			end
		end
		table.sort(stacks, function(a, b)
			return a.slot < b.slot
		end)
		for _, item in stacks do
			if remaining <= 0 then
				break
			end
			local put = math.min(remaining, def.maxStack - item.count)
			item.count += put
			remaining -= put
			table.insert(uids, item.uid)
		end
	end
	local used = usedSlots(inv)
	while remaining > 0 do
		local slot = takeFreeSlot(used)
		if slot == nil then
			break -- не должно случиться: capacity посчитан заранее
		end
		local put = math.min(remaining, def.maxStack)
		local uid = newUid(inv)
		local item: ItemInstance = { uid = uid, id = id, count = put, slot = slot }
		if def.hasCondition then
			item.condition = math.clamp(options.condition or 1, 0, 1)
		end
		item.upgrades = Upgrades.sanitize(options.upgrades, def)
		if def.weapon and def.weapon.kind == "Firearm" then
			item.loaded = 0
			item.mods = WeaponMods.sanitize(options.mods, id)
			local ammo = options.loadedAmmo
			if options.loaded and ammo and table.find(def.weapon.ammoTypes or {}, ammo) then
				local magazine = WeaponMods.effective(def.weapon, item.mods).magazine or 0
				item.loaded = math.clamp(math.floor(options.loaded), 0, magazine)
				item.loadedAmmo = ammo
			end
			local ub = WeaponMods.underbarrel(item.mods)
			if ub and (options.glLoaded or 0) >= 1 then
				item.glLoaded = 1
				item.glAmmo = ub.ammo
			end
		end
		inv.items[uid] = item
		used[slot] = uid
		remaining -= put
		table.insert(uids, uid)
	end
	return true, nil, uids, toAdd - remaining
end

-- Убрать count единиц стопки uid (nil = всю стопку). Снимает экипировку, если предмет исчез.
function Inventory.remove(inv: Inventory, uid: string, count: number?): boolean
	local item = inv.items[uid]
	if item == nil then
		return false
	end
	local n = count or item.count
	if n < 1 or n > item.count then
		return false
	end
	item.count -= n
	if item.count <= 0 then
		inv.items[uid] = nil
		local slot = Inventory.equippedSlotOf(inv, uid)
		if slot then
			inv.equipment[slot] = nil
			if inv.activeWeapon == slot then
				inv.activeWeapon = nil
			end
		end
	end
	return true
end

function Inventory.countOf(inv: Inventory, id: string): number
	local n = 0
	for _, item in inv.items do
		if item.id == id then
			n += item.count
		end
	end
	return n
end

-- Из чего стрелять после смерти: пистолет, а если его нет или он сломан — основное.
-- Сломано всё — первое, что есть (whole = false).
local function lastGun(inv: Inventory): (ItemInstance?, any, boolean)
	local first: ItemInstance?, firstWeapon: any = nil, nil
	for _, slot in { "Secondary", "Primary" } do
		local item, def = Inventory.equippedItem(inv, slot)
		local weapon = if def then def.weapon else nil
		if item and weapon and weapon.kind == "Firearm" then
			if (item.condition or 1) > 0 then
				return item, weapon, true
			end
			if first == nil then
				first, firstWeapon = item, weapon
			end
		end
	end
	return first, firstWeapon, false
end

-- Всё надетое огнестрельное сломано: подлатать одно, иначе без денег не выбраться. Возвращает id оружия.
function Inventory.patchGun(inv: Inventory, condition: number): string?
	local item, _, whole = lastGun(inv)
	if item == nil or whole then
		return nil
	end
	item.condition = condition
	return item.id
end

-- Чего не хватает, чтобы не остаться после смерти с пустым оружием: к пистолету патроны до полного магазина
-- и одного запасного, к основному — один магазин: дорогие патроны не должны копиться от гибели к гибели.
export type FieldKit = { gun: number, armor: number, magazines: number, items: { [string]: number } }

-- Запас посреди боя, где негде купить и починить: подлатывает основное оружие и броню до kit и говорит,
-- чего не хватает в рюкзаке. Лишнего не даёт. Второе значение: починено ли что-нибудь.
function Inventory.fieldKit(inv: Inventory, kit: FieldKit): ({ { id: string, count: number } }, boolean)
	local lacks: { { id: string, count: number } } = {}
	local patched = false
	local function patch(item: ItemInstance?, least: number)
		if item and item.condition and item.condition < least then
			item.condition = least
			patched = true
		end
	end
	patch((Inventory.equippedItem(inv, "Armor")), kit.armor)
	for _, slot in { "Primary", "Secondary" } do
		local item, def = Inventory.equippedItem(inv, slot)
		local weapon = if def then def.weapon else nil
		if item and weapon and weapon.kind == "Firearm" and weapon.ammoTypes then
			patch(item, kit.gun)
			local have = item.loaded or 0
			for _, id in weapon.ammoTypes do
				have += Inventory.countOf(inv, id)
			end
			local lack = (weapon.magazine or 0) * kit.magazines - have
			if lack > 0 then
				table.insert(lacks, { id = weapon.ammoTypes[1], count = lack })
			end
			break
		end
	end
	for id, want in kit.items do
		local lack = want - Inventory.countOf(inv, id)
		if lack > 0 then
			table.insert(lacks, { id = id, count = lack })
		end
	end
	table.sort(lacks, function(a, b)
		return a.id < b.id
	end)
	return lacks, patched
end

function Inventory.emergencyAmmo(inv: Inventory): (string?, number)
	local item, weapon = lastGun(inv)
	if item == nil or weapon == nil or weapon.ammoTypes == nil then
		return nil, 0
	end
	local have = item.loaded or 0
	for _, id in weapon.ammoTypes do
		have += Inventory.countOf(inv, id)
	end
	local spare = if Inventory.equippedSlotOf(inv, item.uid) == "Secondary" then 1 else 0
	local lack = (weapon.magazine or 0) * (1 + spare) - have
	if lack <= 0 then
		return nil, 0
	end
	return weapon.ammoTypes[1], lack
end

function Inventory.countOfCategory(inv: Inventory, category: string): number
	local n = 0
	for _, item in inv.items do
		local def = Items.get(item.id)
		if def and def.category == category and Inventory.equippedSlotOf(inv, item.uid) == nil then
			n += item.count
		end
	end
	return n
end

-- Атомарно убрать count единиц по id (сначала неэкипированные, затем меньшие стопки).
function Inventory.removeById(inv: Inventory, id: string, count: number): boolean
	if count <= 0 then
		return true
	end
	if Inventory.countOf(inv, id) < count then
		return false
	end
	local list: { ItemInstance } = {}
	for _, item in inv.items do
		if item.id == id then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a, b)
		local ea = Inventory.equippedSlotOf(inv, a.uid) ~= nil
		local eb = Inventory.equippedSlotOf(inv, b.uid) ~= nil
		if ea ~= eb then
			return not ea
		end
		if a.count ~= b.count then
			return a.count < b.count
		end
		return a.slot > b.slot
	end)
	local remaining = count
	for _, item in list do
		if remaining <= 0 then
			break
		end
		local take = math.min(remaining, item.count)
		Inventory.remove(inv, item.uid, take)
		remaining -= take
	end
	return true
end

-- Убрать count предметов категории (для квестов вида "category:Artifact"), только неэкипированные.
function Inventory.removeByCategory(inv: Inventory, category: string, count: number): boolean
	if Inventory.countOfCategory(inv, category) < count then
		return false
	end
	local remaining = count
	for uid, item in inv.items do
		if remaining <= 0 then
			break
		end
		local def = Items.get(item.id)
		if def and def.category == category and Inventory.equippedSlotOf(inv, uid) == nil then
			local take = math.min(remaining, item.count)
			Inventory.remove(inv, uid, take)
			remaining -= take
		end
	end
	return true
end

-- ============================================================ раскладка

function Inventory.move(inv: Inventory, uid: string, slot: number): (boolean, string?)
	local item = inv.items[uid]
	if item == nil then
		return false, "NOT_FOUND"
	end
	if slot ~= math.floor(slot) or slot < 1 or slot > Config.Inventory.GridSlots then
		return false, "INVALID_ARGS"
	end
	if item.slot == slot then
		return true, nil
	end
	for _, other in inv.items do
		if other.slot == slot then
			-- объединение одинаковых стопок
			local def = Items.get(item.id)
			if
				def
				and other.id == item.id
				and def.maxStack > 1
				and not def.hasCondition
				and other.count < def.maxStack
			then
				local put = math.min(item.count, def.maxStack - other.count)
				other.count += put
				Inventory.remove(inv, uid, put)
				return true, nil
			end
			other.slot = item.slot
			break
		end
	end
	item.slot = slot
	return true, nil
end

function Inventory.split(inv: Inventory, uid: string, count: number): (boolean, string?, string?)
	local item = inv.items[uid]
	if item == nil then
		return false, "NOT_FOUND", nil
	end
	if count ~= math.floor(count) or count < 1 or count >= item.count then
		return false, "INVALID_ARGS", nil
	end
	local used = usedSlots(inv)
	local slot = takeFreeSlot(used)
	if slot == nil then
		return false, "NO_SPACE", nil
	end
	item.count -= count
	local newId = newUid(inv)
	inv.items[newId] = { uid = newId, id = item.id, count = count, slot = slot }
	return true, nil, newId
end

-- ============================================================ экипировка

function Inventory.equip(inv: Inventory, uid: string, requestedSlot: string?): (boolean, string?, string?)
	local item = inv.items[uid]
	if item == nil then
		return false, "NOT_FOUND", nil
	end
	local def = Items.get(item.id)
	if def == nil then
		return false, "NOT_FOUND", nil
	end
	local kind = Items.equipSlotKind(def)
	if kind == nil then
		return false, "NOT_EQUIPPABLE", nil
	end
	if item.count ~= 1 then
		return false, "NOT_EQUIPPABLE", nil
	end

	local slot: string
	if kind == "Artifact" then
		if requestedSlot then
			if table.find(ARTIFACT_SLOTS, requestedSlot) == nil then
				return false, "NO_SLOT", nil
			end
			slot = requestedSlot
		else
			local chosen: string? = nil
			for _, free in ARTIFACT_SLOTS do
				if inv.equipment[free] == nil then
					chosen = free
					break
				end
			end
			if chosen == nil then
				return false, "NO_SLOT", nil
			end
			slot = chosen
		end
	else
		if requestedSlot and requestedSlot ~= kind then
			return false, "NOT_EQUIPPABLE", nil
		end
		slot = kind
	end

	-- снять предмет с прежнего слота (переэкипировка артефакта в другую ячейку)
	local previous = Inventory.equippedSlotOf(inv, uid)
	if previous then
		inv.equipment[previous] = nil
		if inv.activeWeapon == previous then
			inv.activeWeapon = nil
		end
	end
	inv.equipment[slot] = uid
	if WEAPON_SLOTS[slot] and (inv.activeWeapon == nil or inv.activeWeapon == previous) then
		inv.activeWeapon = slot :: any
	end
	return true, nil, slot
end

function Inventory.unequip(inv: Inventory, slot: string): (boolean, string?)
	if not ALL_SLOTS[slot] then
		return false, "INVALID_ARGS"
	end
	if inv.equipment[slot] == nil then
		return false, "NOT_FOUND"
	end
	inv.equipment[slot] = nil
	if inv.activeWeapon == slot then
		inv.activeWeapon = nil
	end
	return true, nil
end

function Inventory.setActiveWeapon(inv: Inventory, slot: string?): (boolean, string?)
	if slot == nil then
		inv.activeWeapon = nil
		return true, nil
	end
	if not WEAPON_SLOTS[slot] then
		return false, "INVALID_ARGS"
	end
	if inv.equipment[slot] == nil then
		return false, "NOT_FOUND"
	end
	inv.activeWeapon = slot :: any
	return true, nil
end

-- ============================================================ защита и износ

local function conditionFactor(condition: number?): number
	return 0.3 + 0.7 * math.clamp(condition or 1, 0, 1)
end

function Inventory.protection(inv: Inventory): Protection
	local result: Protection = {}
	local function addProt(p: Protection, factor: number)
		for dt, v in p do
			result[dt] = 1 - (1 - (result[dt] or 0)) * (1 - v * factor)
		end
	end
	for _, slot in { "Armor", "Helmet" } do
		local suit, item = wornArmor(inv, slot)
		if suit and item then
			addProt(suit.protection, conditionFactor(item.condition))
		end
	end
	addProt(Inventory.artifactEffects(inv).protection, 1)
	for dt, v in result do
		result[dt] = math.min(v, 0.9)
	end
	return result
end

-- Костюм, в котором бегать нельзя (экзоскелет).
function Inventory.noSprint(inv: Inventory): boolean
	local _, def = Inventory.equippedItem(inv, "Armor")
	return def ~= nil and def.armor ~= nil and def.armor.noSprint == true
end

-- Во сколько раз дальше или ближе слышен бег в этом костюме.
function Inventory.hearing(inv: Inventory): number
	local _, def = Inventory.equippedItem(inv, "Armor")
	return def and def.armor and def.armor.hearing or 1
end

function Inventory.speedMultiplier(inv: Inventory): number
	local _, def = Inventory.equippedItem(inv, "Armor")
	if def and def.armor and def.armor.speedMultiplier then
		return def.armor.speedMultiplier
	end
	return 1
end

-- Износ брони после полученного урона. Возвращает true, если что-то изменилось.
function Inventory.degradeArmor(inv: Inventory, damage: number): boolean
	local changed = false
	for _, slot in { "Armor", "Helmet" } do
		local item, def = Inventory.equippedItem(inv, slot)
		if item and def and def.armor and item.condition then
			local loss = def.armor.conditionLossPerHit * math.max(1, damage / 10)
			item.condition = math.max(0, item.condition - loss)
			changed = true
		end
	end
	return changed
end

-- ============================================================ магазин

-- Вынуть патроны из магазина в рюкзак. Вес не мешает: они и так при игроке.
function Inventory.unload(inv: Inventory, uid: string): (boolean, string?, number)
	local item = inv.items[uid]
	local loaded = if item then item.loaded or 0 else 0
	local ammoId = item and item.loadedAmmo
	if item == nil or ammoId == nil or loaded <= 0 then
		return false, "EMPTY", 0
	end
	local ok, err, _, added = Inventory.add(inv, ammoId, loaded, { force = true, partial = true })
	if not ok then
		return false, err, 0
	end
	item.loaded = loaded - added
	return true, nil, added
end

-- Дозарядить магазин патронами ammoId из рюкзака. Патроны другого типа сперва возвращаются в рюкзак.
function Inventory.load(inv: Inventory, uid: string, ammoId: string): (boolean, string?, number)
	local item = inv.items[uid]
	local def = item and Items.get(item.id)
	if item == nil or def == nil or def.weapon == nil or def.weapon.kind ~= "Firearm" then
		return false, "NOT_FOUND", 0
	end
	if not table.find(def.weapon.ammoTypes or {}, ammoId) then
		return false, "NOT_COMPATIBLE", 0
	end
	local have = Inventory.countOf(inv, ammoId)
	if have <= 0 then
		return false, "NOT_FOUND", 0
	end
	if item.loadedAmmo and item.loadedAmmo ~= ammoId and (item.loaded or 0) > 0 then
		local ok, err = Inventory.unload(inv, uid)
		if not ok or (item.loaded or 0) > 0 then
			return false, err or "NO_SPACE", 0
		end
	end
	local magazine = WeaponMods.effective(def.weapon, item.mods, item.upgrades).magazine or 0
	local take = math.min(magazine - (item.loaded or 0), have)
	if take <= 0 then
		return false, "FULL", 0
	end
	Inventory.removeById(inv, ammoId, take)
	item.loaded = (item.loaded or 0) + take
	item.loadedAmmo = ammoId
	return true, nil, take
end

-- ============================================================ модификации оружия

function Inventory.attachMod(inv: Inventory, weaponUid: string, modUid: string): (boolean, string?)
	local weapon, mod = inv.items[weaponUid], inv.items[modUid]
	if weapon == nil or mod == nil then
		return false, "NOT_FOUND"
	end
	local def = Items.get(mod.id)
	if def == nil or def.mod == nil or not WeaponMods.fits(weapon.id, mod.id) then
		return false, "NOT_COMPATIBLE"
	end
	local mods: { [string]: string } = weapon.mods or {}
	if mods[def.mod.slot] then
		return false, "MOD_SLOT_BUSY"
	end
	mods[def.mod.slot] = mod.id
	weapon.mods = mods
	Inventory.remove(inv, modUid, 1)
	return true, nil
end

-- Зарядить подствольный гранатомёт одной гранатой из рюкзака.
function Inventory.loadUnderbarrel(inv: Inventory, uid: string): (boolean, string?)
	local item = inv.items[uid]
	local ub = item and WeaponMods.underbarrel(item.mods)
	if item == nil or ub == nil then
		return false, "NOT_FOUND"
	end
	if (item.glLoaded or 0) >= 1 then
		return false, "FULL"
	end
	if Inventory.countOf(inv, ub.ammo) <= 0 then
		return false, "NOT_FOUND"
	end
	Inventory.removeById(inv, ub.ammo, 1)
	item.glLoaded = 1
	item.glAmmo = ub.ammo
	return true, nil
end

-- Снять модификацию в рюкзак. Патроны сверх обычного магазина и граната из подствольника возвращаются.
function Inventory.detachMod(inv: Inventory, weaponUid: string, slot: string): (boolean, string?)
	local weapon = inv.items[weaponUid]
	local modId = weapon and weapon.mods and weapon.mods[slot]
	local def = weapon and Items.get(weapon.id)
	if weapon == nil or modId == nil or def == nil or def.weapon == nil then
		return false, "NOT_FOUND"
	end
	local left = table.clone(weapon.mods :: { [string]: string })
	left[slot] = nil
	local magazine = WeaponMods.effective(def.weapon, left).magazine or 0
	local extra = math.max(0, (weapon.loaded or 0) - magazine)
	local glReturn = if slot == "Underbarrel"
			and (weapon.glLoaded or 0) > 0
			and weapon.glAmmo
		then weapon.glAmmo
		else nil
	local free = Inventory.freeSlotCount(inv)
	-- один слот нужен самой модификации, остальное — патронам / гранате
	local ammoId = weapon.loadedAmmo
	local ammoRoom = 0
	if extra > 0 and ammoId then
		local ammoDef = Items.get(ammoId)
		ammoRoom = Inventory.capacityFor(inv, ammoId, true) - (if ammoDef then ammoDef.maxStack else 0)
	end
	local glRoom = 0
	if glReturn then
		local glDef = Items.get(glReturn)
		glRoom = Inventory.capacityFor(inv, glReturn, true) - (if glDef then glDef.maxStack else 0)
	end
	if free < 1 or (extra > 0 and ammoRoom < extra) or (glReturn ~= nil and glRoom < 1) then
		return false, "NO_SPACE"
	end
	weapon.mods = if next(left) then left else nil
	Inventory.add(inv, modId, 1, { force = true })
	if extra > 0 and ammoId then
		weapon.loaded = magazine
		Inventory.add(inv, ammoId, extra, { force = true })
	end
	if glReturn then
		weapon.glLoaded = 0
		weapon.glAmmo = nil
		Inventory.add(inv, glReturn, 1, { force = true })
	end
	return true, nil
end

-- ============================================================ улучшения

-- Поднять улучшение предмета на ступень и списать деньги. price — цена, которую назвал мастер.
function Inventory.upgrade(inv: Inventory, uid: string, upgradeId: string, price: number): (boolean, string?)
	local item = inv.items[uid]
	local def = item and Items.get(item.id)
	local u = Upgrades.get(upgradeId)
	if item == nil or def == nil or u == nil or not Upgrades.fits(def, u) then
		return false, "NOT_FOUND"
	end
	local levels: { [string]: number } = if item.upgrades then table.clone(item.upgrades) else {}
	local level = (levels[u.id] or 0) + 1
	if level > u.max then
		return false, "INVALID_ARGS"
	end
	if inv.money < price then
		return false, "NOT_ENOUGH_MONEY"
	end
	inv.money -= price
	levels[u.id] = level
	item.upgrades = levels
	return true, nil
end

-- ============================================================ снимок и санитизация

function Inventory.snapshot(inv: Inventory): Types.InventorySnapshot
	local list: { ItemInstance } = {}
	for _, item in inv.items do
		table.insert(list, table.clone(item))
	end
	table.sort(list, function(a, b)
		return a.slot < b.slot
	end)
	return {
		items = list,
		equipment = table.clone(inv.equipment),
		activeWeapon = inv.activeWeapon,
		money = inv.money,
		weight = Inventory.weight(inv),
		maxWeight = Inventory.maxWeight(inv),
		hardWeight = Inventory.hardWeight(inv),
		gridSlots = Config.Inventory.GridSlots,
		artifactSlots = #ARTIFACT_SLOTS,
	}
end

-- Приводит данные из DataStore к корректному виду: убирает неизвестные предметы,
-- дубликаты слотов, битую экипировку. Возвращает новый Inventory.
-- Одна вещь из сохранения. nil: такой больше нет или запись испорчена.
function Inventory.clean(it: any, uid: string): ItemInstance?
	if type(it) ~= "table" or type(it.id) ~= "string" then
		return nil
	end
	local def = Items.get(it.id)
	if def == nil then
		return nil
	end
	local count = if type(it.count) == "number" then math.floor(it.count) else 1
	if count < 1 then
		return nil
	end
	local item: ItemInstance = {
		uid = uid,
		id = it.id,
		count = math.min(count, def.maxStack),
		slot = if type(it.slot) == "number" then math.floor(it.slot) else 0,
	}
	if def.hasCondition then
		item.condition = if type(it.condition) == "number" then math.clamp(it.condition, 0, 1) else 1
	end
	item.upgrades = Upgrades.sanitize(it.upgrades, def)
	if def.weapon and def.weapon.kind == "Firearm" then
		local loaded = if type(it.loaded) == "number" then math.floor(it.loaded) else 0
		item.mods = WeaponMods.sanitize(it.mods, it.id)
		item.loaded = math.clamp(loaded, 0, WeaponMods.effective(def.weapon, item.mods).magazine or 0)
		if type(it.loadedAmmo) == "string" and Items.exists(it.loadedAmmo) then
			item.loadedAmmo = it.loadedAmmo
		elseif item.loaded and item.loaded > 0 then
			item.loaded = 0
		end
		local ub = WeaponMods.underbarrel(item.mods)
		if ub and type(it.glLoaded) == "number" and it.glLoaded >= 1 then
			item.glLoaded = 1
			item.glAmmo = ub.ammo
		end
	end
	return item
end

function Inventory.sanitize(raw: any): Inventory
	local inv = Inventory.new(0)
	if type(raw) ~= "table" then
		inv.money = Config.Inventory.StartingMoney
		return inv
	end
	inv.money = if type(raw.money) == "number" then math.max(0, math.floor(raw.money)) else 0
	inv.nextUid = if type(raw.nextUid) == "number" then math.max(1, math.floor(raw.nextUid)) else 1

	local used: { [number]: boolean } = {}
	local pending: { ItemInstance } = {}
	local items = if type(raw.items) == "table" then raw.items else {}
	for key, it in items do
		local uid = if type(it) == "table" and type(it.uid) == "string" then it.uid else tostring(key)
		local item = Inventory.clean(it, uid)
		if item == nil or inv.items[uid] ~= nil then
			continue
		end
		local num = tonumber(string.match(uid, "^i(%d+)$"))
		if num and num >= inv.nextUid then
			inv.nextUid = num + 1
		end
		if item.slot >= 1 and item.slot <= Config.Inventory.GridSlots and not used[item.slot] then
			used[item.slot] = true
			inv.items[uid] = item
		else
			table.insert(pending, item)
		end
	end
	for _, item in pending do
		local placed = false
		for i = 1, Config.Inventory.GridSlots do
			if not used[i] then
				used[i] = true
				item.slot = i
				inv.items[item.uid] = item
				placed = true
				break
			end
		end
		if not placed then
			break -- лишнее теряется: сетка переполнена (не должно случаться)
		end
	end

	if type(raw.equipment) == "table" then
		for slot, uid in raw.equipment do
			if type(slot) == "string" and type(uid) == "string" and ALL_SLOTS[slot] and inv.items[uid] then
				local def = Items.get(inv.items[uid].id)
				local kind = def and Items.equipSlotKind(def)
				local ok = (kind == "Artifact" and string.sub(slot, 1, 8) == "Artifact") or kind == slot
				if ok and Inventory.equippedSlotOf(inv, uid) == nil then
					inv.equipment[slot] = uid
				end
			end
		end
	end
	if type(raw.activeWeapon) == "string" and WEAPON_SLOTS[raw.activeWeapon] and inv.equipment[raw.activeWeapon] then
		inv.activeWeapon = raw.activeWeapon :: any
	end
	return inv
end

return Inventory
