--!nocheck
return function(H)
	local Inv = H.module("ServerStorage.ZoneServer.Core.Inventory")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Chest = H.module("ServerStorage.ZoneServer.Core.Chest")
	local Profile = H.module("ServerStorage.ZoneServer.Core.Profile")
	local describe, it, expect = H.describe, H.it, H.expect

	describe("Inventory", function()
		it("stacks ammo and splits by maxStack", function()
			local inv = Inv.new(0)
			local ok, err, _, added = Inv.add(inv, "ammo_9x18", 250)
			expect(ok).toBeTruthy()
			expect(err).toBe(nil)
			expect(added).toBe(250)
			expect(Inv.countOf(inv, "ammo_9x18")).toBe(250)
			local stacks = 0
			for _ in inv.items do
				stacks += 1
			end
			expect(stacks).toBe(3) -- 120 + 120 + 10
			Inv.add(inv, "ammo_9x18", 100)
			expect(Inv.countOf(inv, "ammo_9x18")).toBe(350)
			stacks = 0
			for _ in inv.items do
				stacks += 1
			end
			expect(stacks).toBe(3) -- 120 120 110
		end)

		it("emergencyAmmo tops up an empty sidearm to two magazines", function()
			local inv = Inv.new(0)
			local none, zero = Inv.emergencyAmmo(inv)
			expect(none).toBe(nil)
			expect(zero).toBe(0)
			local _, _, uids = Inv.add(inv, "pistol_vektor", 1)
			Inv.equip(inv, uids[1])
			local pistol = Inv.equippedItem(inv, "Secondary")
			pistol.loaded = 0
			local id, lack = Inv.emergencyAmmo(inv)
			expect(id).toBe("ammo_9x18")
			expect(lack).toBe(16)
			pistol.loaded = 3
			Inv.add(inv, "ammo_9x18", 5)
			local _, less = Inv.emergencyAmmo(inv)
			expect(less).toBe(8)
			Inv.add(inv, "ammo_9x18", 8)
			local enough = Inv.emergencyAmmo(inv)
			expect(enough).toBe(nil)
		end)

		it("after death a broken gun is skipped, and patched only when nothing else shoots", function()
			local inv = Inv.new(0)
			expect(Inv.patchGun(inv, 0.3)).toBe(nil)
			for _, id in { "pistol_vektor", "rifle_kvr" } do
				local _, _, uids = Inv.add(inv, id, 1)
				Inv.equip(inv, uids[1])
			end
			local pistol, rifle = Inv.equippedItem(inv, "Secondary"), Inv.equippedItem(inv, "Primary")
			pistol.condition, pistol.loaded, rifle.loaded = 0, 0, 0
			expect(Inv.patchGun(inv, 0.3)).toBe(nil)
			expect(Inv.emergencyAmmo(inv)).toBe("ammo_545")
			rifle.condition = 0
			expect(Inv.patchGun(inv, 0.3)).toBe("pistol_vektor")
			expect(pistol.condition).toBe(0.3)
			expect(Inv.emergencyAmmo(inv)).toBe("ammo_9x18")
			rifle.condition = 1
			pistol.condition = 0
			local _, magazine = Inv.emergencyAmmo(inv)
			expect(magazine).toBe(30) -- к основному оружию только один магазин
		end)

		it("fieldKit tops up to the kit and never above it", function()
			local kit = { gun = 0.6, armor = 0.5, magazines = 4, items = { med_kit = 2, med_bandage = 3 } }
			local inv = Inv.new(0)
			for _, id in { "pistol_vektor", "rifle_kvr", "armor_drifter" } do
				local _, _, uids = Inv.add(inv, id, 1, { force = true })
				Inv.equip(inv, uids[1])
			end
			local rifle, armor = Inv.equippedItem(inv, "Primary"), Inv.equippedItem(inv, "Armor")
			rifle.condition, rifle.loaded, armor.condition = 0.2, 10, 0
			Inv.add(inv, "med_kit", 1)
			local lacks, patched = Inv.fieldKit(inv, kit)
			expect(patched).toBe(true)
			expect(rifle.condition).toBe(0.6)
			expect(armor.condition).toBe(0.5)
			local by = {}
			for _, lack in lacks do
				by[lack.id] = lack.count
				Inv.add(inv, lack.id, lack.count, { force = true })
			end
			expect(by.ammo_545).toBe(110)
			expect(by.med_kit).toBe(1)
			expect(by.med_bandage).toBe(3)
			expect(by.ammo_9x18).toBe(nil)
			local again, twice = Inv.fieldKit(inv, kit)
			expect(#again).toBe(0)
			expect(twice).toBe(false)
		end)

		it("rejects unknown items and bad counts", function()
			local inv = Inv.new(0)
			expect((Inv.add(inv, "nope", 1))).toBeFalsy()
			expect((Inv.add(inv, "ammo_9x18", 0))).toBeFalsy()
			expect((Inv.add(inv, "ammo_9x18", 1.5))).toBeFalsy()
		end)

		it("enforces hard weight limit atomically", function()
			local inv = Inv.new(0)
			-- 70 кг лимит без брони; лом 1 кг/шт
			local ok, err = Inv.add(inv, "loot_scrap", 80)
			expect(ok).toBeFalsy()
			expect(err).toBe("OVERWEIGHT")
			expect(Inv.weight(inv)).toBe(0)
			local ok2, _, _, added = Inv.add(inv, "loot_scrap", 80, { partial = true })
			expect(ok2).toBeTruthy()
			expect(added).toBe(Config.Inventory.BaseCarryWeight + Config.Inventory.HardWeightBonus)
		end)

		it("force ignores weight", function()
			local inv = Inv.new(0)
			local ok = Inv.add(inv, "loot_scrap", 80, { force = true })
			expect(ok).toBeTruthy()
		end)

		it("equips weapons and armor, the belt holds five artifacts in any suit", function()
			local inv = Inv.new(0)
			local _, _, pistol = Inv.add(inv, "pistol_vektor", 1)
			local _, _, jacket = Inv.add(inv, "armor_jacket", 1)
			local _, _, a1 = Inv.add(inv, "art_cinder", 1)
			local _, _, a2 = Inv.add(inv, "art_moonglass", 1)
			expect((Inv.equip(inv, pistol[1]))).toBeTruthy()
			expect(inv.equipment.Secondary).toBe(pistol[1])
			expect(inv.activeWeapon).toBe("Secondary")
			expect((Inv.equip(inv, jacket[1]))).toBeTruthy()
			expect((Inv.equip(inv, a1[1]))).toBeTruthy()
			-- в рюкзаке второй артефакт ничего не делает, на поясе действует
			local one = Inv.artifactEffects(inv).radiationPerSecond
			expect(one).toBe(Items.get("art_cinder").artifact.radiationPerSecond)
			expect((Inv.equip(inv, a2[1]))).toBeTruthy()
			expect(Inv.artifactEffects(inv).radiationPerSecond < one).toBe(true)
			for i = 3, 5 do
				local _, _, more = Inv.add(inv, "art_cinder", 1)
				expect((Inv.equip(inv, more[1]))).toBeTruthy()
				expect(inv.equipment["Artifact" .. i]).toBe(more[1])
			end
			local _, _, sixth = Inv.add(inv, "art_cinder", 1)
			local ok, err = Inv.equip(inv, sixth[1])
			expect(ok).toBeFalsy()
			expect(err).toBe("NO_SLOT")
			-- в занятую ячейку: прежний артефакт возвращается в рюкзак
			expect((Inv.equip(inv, sixth[1], "Artifact2"))).toBeTruthy()
			expect(Inv.equippedSlotOf(inv, a2[1])).toBe(nil)
			-- костюм на ячейки не влияет, и сохранение их помнит
			Inv.unequip(inv, "Armor")
			expect(inv.equipment.Artifact5 ~= nil).toBe(true)
			expect(Inv.sanitize(inv).equipment.Artifact5).toBe(inv.equipment.Artifact5)
		end)

		it("cannot equip consumables", function()
			local inv = Inv.new(0)
			local _, _, b = Inv.add(inv, "food_bread", 1)
			local ok, err = Inv.equip(inv, b[1])
			expect(ok).toBeFalsy()
			expect(err).toBe("NOT_EQUIPPABLE")
		end)

		it("removing equipped item clears slot and active weapon", function()
			local inv = Inv.new(0)
			local _, _, k = Inv.add(inv, "knife_field", 1)
			Inv.equip(inv, k[1])
			expect(inv.activeWeapon).toBe("Melee")
			Inv.remove(inv, k[1])
			expect(inv.equipment.Melee).toBe(nil)
			expect(inv.activeWeapon).toBe(nil)
		end)

		it("moves and swaps slots, merges stacks", function()
			local inv = Inv.new(0)
			local _, _, a = Inv.add(inv, "food_bread", 1)
			local _, _, b = Inv.add(inv, "drink_water", 1)
			local sa, sb = inv.items[a[1]].slot, inv.items[b[1]].slot
			expect((Inv.move(inv, a[1], sb))).toBeTruthy()
			expect(inv.items[a[1]].slot).toBe(sb)
			expect(inv.items[b[1]].slot).toBe(sa)
			-- split then merge back
			Inv.add(inv, "food_bread", 3)
			local ok, _, newUid = Inv.split(inv, a[1], 2)
			expect(ok).toBeTruthy()
			expect(inv.items[a[1]].count).toBe(2)
			expect(inv.items[newUid].count).toBe(2)
			Inv.move(inv, newUid, inv.items[a[1]].slot)
			expect(inv.items[newUid]).toBe(nil)
			expect(inv.items[a[1]].count).toBe(4)
		end)

		it("removeById prefers unequipped and is atomic", function()
			local inv = Inv.new(0)
			Inv.add(inv, "med_kit", 3)
			expect(Inv.removeById(inv, "med_kit", 5)).toBeFalsy()
			expect(Inv.countOf(inv, "med_kit")).toBe(3)
			expect(Inv.removeById(inv, "med_kit", 2)).toBeTruthy()
			expect(Inv.countOf(inv, "med_kit")).toBe(1)
		end)

		it("protection combines armor, helmet and artifacts with condition", function()
			local inv = Inv.new(0)
			local _, _, suit = Inv.add(inv, "armor_garrison", 1, { condition = 1 })
			Inv.equip(inv, suit[1])
			local p = Inv.protection(inv)
			expect(p.Bullet).toBeNear(0.45, 1e-6)
			inv.items[suit[1]].condition = 0
			expect(Inv.protection(inv).Bullet).toBeNear(0.45 * 0.3, 1e-6)
			local _, _, helm = Inv.add(inv, "helmet_combat", 1)
			Inv.equip(inv, helm[1])
			inv.items[suit[1]].condition = 1
			expect(Inv.protection(inv).Bullet).toBeNear(1 - 0.55 * 0.75, 1e-6)
		end)

		it("sanitize repairs broken saves", function()
			local raw = {
				money = 120.7,
				nextUid = 3,
				items = {
					{
						uid = "i1",
						id = "pistol_vektor",
						count = 1,
						slot = 1,
						condition = 5,
						loaded = 99,
						loadedAmmo = "ammo_9x18",
					},
					{ uid = "i2", id = "unknown_thing", count = 1, slot = 2 },
					{ uid = "i7", id = "food_bread", count = 50, slot = 1 },
				},
				equipment = { Secondary = "i1", Armor = "i7", Bogus = "i1" },
				activeWeapon = "Secondary",
			}
			local inv = Inv.sanitize(raw)
			expect(inv.money).toBe(120)
			expect(inv.items.i1.condition).toBe(1)
			expect(inv.items.i1.loaded).toBe(8)
			expect(inv.items.i2).toBe(nil)
			expect(inv.items.i7.count).toBe(10)
			expect(inv.items.i7.slot ~= 1).toBeTruthy()
			expect(inv.equipment.Secondary).toBe("i1")
			expect(inv.equipment.Armor).toBe(nil)
			expect(inv.activeWeapon).toBe("Secondary")
			expect(inv.nextUid).toBe(8)
		end)

		it("magazine is unloaded to the bag and filled back", function()
			local inv = Inv.new(0)
			local _, _, uids = Inv.add(inv, "pistol_vektor", 1)
			local gun = inv.items[uids[1]]
			Inv.add(inv, "ammo_9x18", 20)
			local ok, _, moved = Inv.load(inv, gun.uid, "ammo_9x18")
			expect(ok).toBe(true)
			expect(moved).toBe(8)
			expect(gun.loaded).toBe(8)
			expect(Inv.countOf(inv, "ammo_9x18")).toBe(12)
			local _, full = Inv.load(inv, gun.uid, "ammo_9x18")
			expect(full).toBe("FULL")
			local _, wrong = Inv.load(inv, gun.uid, "ammo_545")
			expect(wrong).toBe("NOT_COMPATIBLE")
			local out, _, back = Inv.unload(inv, gun.uid)
			expect(out).toBe(true)
			expect(back).toBe(8)
			expect(gun.loaded).toBe(0)
			expect(Inv.countOf(inv, "ammo_9x18")).toBe(20)
			local _, empty = Inv.unload(inv, gun.uid)
			expect(empty).toBe("EMPTY")
		end)

		it("a full bag keeps the rounds in the magazine", function()
			local inv = Inv.new(0)
			local _, _, uids = Inv.add(inv, "pistol_vektor", 1)
			local gun = inv.items[uids[1]]
			gun.loaded, gun.loadedAmmo = 8, "ammo_9x18"
			while Inv.freeSlotCount(inv) > 0 do
				Inv.add(inv, "knife_field", 1, { force = true })
			end
			local ok, err = Inv.unload(inv, gun.uid)
			expect(ok).toBe(false)
			expect(err).toBe("NO_SPACE")
			expect(gun.loaded).toBe(8)
		end)

		it("snapshot is sorted and detached", function()
			local inv = Inv.new(10)
			Inv.add(inv, "food_bread", 1)
			Inv.add(inv, "drink_water", 1)
			local snap = Inv.snapshot(inv)
			expect(#snap.items).toBe(2)
			expect(snap.items[1].slot < snap.items[2].slot).toBeTruthy()
			snap.items[1].count = 99
			for _, item in inv.items do
				expect(item.count).toBe(1)
			end
		end)
	end)

	describe("Chest", function()
		local function given(inv, id, count, opts)
			local _, _, uids = Inv.add(inv, id, count, opts)
			return uids[1]
		end

		it("fills a stack, then a new cell, and leaves the rest in the bag", function()
			local inv = Inv.new(0)
			local most = Items.get("med_bandage").maxStack
			local cells = { { id = "med_bandage", count = most - 1 } }
			local uid = given(inv, "med_bandage", 3)
			expect(Chest.store(cells, inv, uid, nil, 1)).toBe(1)
			expect(cells[1].count).toBe(most)
			expect(Inv.countOf(inv, "med_bandage")).toBe(2)
			expect(Chest.store(cells, inv, uid, 1, 2)).toBe(1)
			expect(#cells).toBe(2)
			expect(Inv.countOf(inv, "med_bandage")).toBe(1)
		end)

		it("a full chest takes nothing and loses nothing", function()
			local inv, cells = Inv.new(0), {}
			for _ = 1, 2 do
				Chest.store(cells, inv, given(inv, "armor_jacket", 1), nil, 2)
			end
			local uid = given(inv, "armor_jacket", 1)
			expect(Chest.store(cells, inv, uid, nil, 2)).toBe(0)
			expect(#cells).toBe(2)
			expect(Inv.get(inv, uid) ~= nil).toBeTruthy()
		end)

		it("keeps rounds, mods and wear through a save", function()
			local inv, cells = Inv.new(0), {}
			local uid = given(inv, "rifle_kvr", 1, {
				condition = 0.4,
				mods = { Sight = "mod_sight" },
				loaded = 12,
				loadedAmmo = "ammo_545",
			})
			Chest.store(cells, inv, uid, nil, 60)
			expect(Inv.get(inv, uid)).toBe(nil)
			local again = Chest.sanitize(cells, 60)
			expect(again == cells).toBe(false)
			expect(again[1].condition).toBe(0.4)
			expect(again[1].mods.Sight).toBe("mod_sight")
			expect(again[1].loaded).toBe(12)
			expect(again[1].loadedAmmo).toBe("ammo_545")
		end)

		it("a loaded slot brings back both the bag and the chest of that moment", function()
			local p = Profile.new(0)
			local quest = function() end
			local uid = given(p.inventory, "med_kit_army", 2)
			local before = Inv.countOf(p.inventory, "med_kit_army")
			local slot = { at = 0, data = Profile.sanitize(p, quest, 0) }
			p.chest = {}
			Chest.store(p.chest, p.inventory, uid, nil, 60)
			local back = Profile.open(slot, quest, 0)
			expect(back.chest).toBe(nil)
			expect(Inv.countOf(back.inventory, "med_kit_army")).toBe(before)
			-- и наоборот: сложенное до сохранения лежит в ящике, сколько бы раз его ни забрали
			slot = { at = 0, data = Profile.sanitize(p, quest, 0) }
			table.clear(p.chest)
			for _ = 1, 2 do
				back = Profile.open(slot, quest, 0)
				expect(back.chest[1].count).toBe(2)
				expect(Inv.countOf(back.inventory, "med_kit_army")).toBe(before - 2)
				table.clear(back.chest)
			end
		end)

		it("drops junk and story items from a save", function()
			local cells = Chest.sanitize({
				{ id = "nothing" },
				{ id = "key_prip_store", count = 1 },
				5,
				{ id = "med_kit", count = -1 },
				{ id = "med_kit", count = 1e9 },
			}, 60)
			expect(#cells).toBe(1)
			expect(cells[1].count).toBe(Items.get("med_kit").maxStack)
			expect(Chest.sanitize(nil, 60)).toBe(nil)
		end)
	end)
end
