--!strict
-- Бои арены у «Перекрёстка»: чем дерётся игрок и кто выходит против него.
-- Каждый бой это задание Арни (Data/Quests), выигранный бой засчитывается событием с тем же id.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Zone.Shared.Types)
local Items = require(ReplicatedStorage.Zone.Shared.Items)
local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)

export type KitEntry = { id: string, count: number, equip: boolean? }
export type Fight = {
	id: string, -- id задания и события
	title: string,
	kit: { KitEntry }, -- первое оружие с equip окажется в руках
	foes: { { archetype: string, count: number } },
}

local Arena = {}

local fights: { Fight } = {
	{
		id = "arena_1",
		title = "Разминка",
		kit = {
			{ id = "pistol_vektor", count = 1, equip = true },
			{ id = "knife_field", count = 1, equip = true },
			{ id = "armor_jacket", count = 1, equip = true },
			{ id = "ammo_9x18", count = 40 },
			{ id = "med_bandage", count = 2 },
		},
		foes = { { archetype = "bandit_scout", count = 1 } },
	},
	{
		id = "arena_2",
		title = "Двое на одного",
		kit = {
			{ id = "shotgun_hound", count = 1, equip = true },
			{ id = "knife_field", count = 1, equip = true },
			{ id = "armor_drifter", count = 1, equip = true },
			{ id = "ammo_12g", count = 24 },
			{ id = "med_bandage", count = 2 },
			{ id = "med_kit", count = 1 },
		},
		foes = { { archetype = "bandit_scout", count = 2 } },
	},
	{
		id = "arena_3",
		title = "Псарня",
		kit = {
			{ id = "shotgun_chaser", count = 1, equip = true },
			{ id = "knife_field", count = 1, equip = true },
			{ id = "armor_drifter", count = 1, equip = true },
			{ id = "ammo_12g", count = 40 },
			{ id = "med_bandage", count = 3 },
			{ id = "med_kit", count = 1 },
		},
		foes = { { archetype = "mut_howler", count = 3 } },
	},
	{
		id = "arena_4",
		title = "Дезертиры",
		kit = {
			{ id = "rifle_kvr", count = 1, equip = true },
			{ id = "pistol_vektor", count = 1, equip = true },
			{ id = "armor_garrison", count = 1, equip = true },
			{ id = "ammo_545", count = 120 },
			{ id = "ammo_9x18", count = 24 },
			{ id = "grenade_burr", count = 1 },
			{ id = "med_bandage", count = 2 },
			{ id = "med_kit", count = 2 },
		},
		foes = { { archetype = "military_patrol", count = 3 } },
	},
	{
		id = "arena_5",
		title = "Гость из деревни",
		kit = {
			{ id = "shotgun_chaser", count = 1, equip = true },
			{ id = "knife_field", count = 1, equip = true },
			{ id = "armor_garrison", count = 1, equip = true },
			{ id = "ammo_12g", count = 40 },
			{ id = "med_bandage", count = 3 },
			{ id = "med_kit", count = 2 },
		},
		foes = { { archetype = "mut_shade", count = 1 } },
	},
	{
		id = "arena_6",
		title = "Последний бой",
		kit = {
			{ id = "rifle_tr301", count = 1, equip = true },
			{ id = "pistol_hawk", count = 1, equip = true },
			{ id = "armor_assault", count = 1, equip = true },
			{ id = "helmet_combat", count = 1, equip = true },
			{ id = "ammo_556", count = 150 },
			{ id = "ammo_45", count = 21 },
			{ id = "grenade_burr", count = 2 },
			{ id = "med_bandage", count = 2 },
			{ id = "med_kit_army", count = 2 },
		},
		foes = { { archetype = "bandit_raider", count = 2 }, { archetype = "choir_exo", count = 1 } },
	},
}

function Arena.all(): { Fight }
	return fights
end

function Arena.get(id: string): Fight?
	for _, f in fights do
		if f.id == id then
			return f
		end
	end
	return nil
end

-- Бой, о котором игрок договорился. Второе значение: бой уже выигран, осталось забрать приз.
function Arena.booked(log: Types.QuestLog): (Fight?, boolean)
	for _, f in fights do
		local taken = log.active[f.id]
		if taken then
			return f, (taken.progress[1] or 0) >= 1
		end
	end
	return nil, false
end

-- Выданное снаряжение: всё исправно, стволы заряжены.
function Arena.outfit(fight: Fight): Types.Inventory
	local inv = InventoryCore.new(0)
	local drawn = false
	for _, entry in fight.kit do
		local ok, _, uids = InventoryCore.add(inv, entry.id, entry.count, { force = true })
		local uid = uids[1]
		if not ok or uid == nil or not entry.equip then
			continue
		end
		local _, _, slot = InventoryCore.equip(inv, uid)
		local def = Items.get(entry.id)
		local gun = def and def.weapon
		if gun and gun.kind == "Firearm" and gun.ammoTypes then
			local item = inv.items[uid]
			item.loaded = gun.magazine
			item.loadedAmmo = gun.ammoTypes[1]
		end
		if gun and slot and not drawn then
			drawn = true
			InventoryCore.setActiveWeapon(inv, slot)
		end
	end
	return inv
end

return Arena
