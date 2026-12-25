--!nocheck
return function(H)
	local Mods = H.module("ServerStorage.ZoneServer.Core.WeaponMods")
	local Inv = H.module("ServerStorage.ZoneServer.Core.Inventory")
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local describe, it, expect = H.describe, H.it, H.expect

	local function setup()
		local inv = Inv.new(0)
		local _, _, gun = Inv.add(inv, "rifle_kvr", 1)
		local _, _, drum = Inv.add(inv, "mod_drum", 1)
		return inv, gun[1], drum[1]
	end

	describe("Weapon mods", function()
		it("every mod fits at least one real firearm", function()
			for id, def in Items.all() do
				if def.mod then
					expect(#def.mod.fits > 0).toBe(true)
					for _, w in def.mod.fits do
						expect(Items.get(w).weapon.kind).toBe("Firearm")
						expect(Mods.fits(w, id)).toBe(true)
					end
				end
			end
		end)

		it("changes stats without touching the base weapon", function()
			local base = Items.get("rifle_kvr").weapon
			local w = Mods.effective(base, { Magazine = "mod_drum", Sight = "mod_sight" })
			expect(w.magazine).toBe(45)
			expect(w.spread).toBeNear(1.2)
			expect(base.magazine).toBe(30)
			expect(Mods.effective(base, nil)).toBe(base)
			expect(Mods.noise({ Muzzle = "mod_damper" })).toBeLessThan(0.5)
		end)

		it("attach keeps the weight and frees the slot, detach returns the item", function()
			local inv, gun, drum = setup()
			local weight, free = Inv.weight(inv), Inv.freeSlotCount(inv)
			expect((Inv.attachMod(inv, gun, drum))).toBe(true)
			expect(inv.items[drum]).toBe(nil)
			expect(inv.items[gun].mods.Magazine).toBe("mod_drum")
			expect(Inv.weight(inv)).toBeNear(weight)
			expect(Inv.freeSlotCount(inv)).toBe(free + 1)
			expect((Inv.detachMod(inv, gun, "Magazine"))).toBe(true)
			expect(inv.items[gun].mods).toBe(nil)
			expect(Inv.countOf(inv, "mod_drum")).toBe(1)
		end)

		it("rejects wrong weapons and occupied slots", function()
			local inv, gun, drum = setup()
			local _, _, pistol = Inv.add(inv, "pistol_vektor", 1)
			local _, _, second = Inv.add(inv, "mod_drum", 1)
			local _, err = Inv.attachMod(inv, pistol[1], drum)
			expect(err).toBe("NOT_COMPATIBLE")
			Inv.attachMod(inv, gun, drum)
			_, err = Inv.attachMod(inv, gun, second[1])
			expect(err).toBe("MOD_SLOT_BUSY")
			expect(Inv.countOf(inv, "mod_drum")).toBe(1)
		end)

		it("extra rounds return when the drum comes off, or nothing changes", function()
			local inv, gun, drum = setup()
			Inv.attachMod(inv, gun, drum)
			local item = inv.items[gun]
			item.loaded, item.loadedAmmo = 45, "ammo_545"
			while Inv.freeSlotCount(inv) > 1 do
				Inv.add(inv, "med_kit", Items.get("med_kit").maxStack, { force = true })
			end
			local _, err = Inv.detachMod(inv, gun, "Magazine")
			expect(err).toBe("NO_SPACE")
			expect(item.loaded).toBe(45)
			expect(item.mods.Magazine).toBe("mod_drum")
			Inv.removeById(inv, "med_kit", Items.get("med_kit").maxStack)
			expect((Inv.detachMod(inv, gun, "Magazine"))).toBe(true)
			expect(item.loaded).toBe(30)
			expect(Inv.countOf(inv, "ammo_545")).toBe(15)
		end)

		it("survives a save and a drop, junk does not", function()
			local inv, gun, drum = setup()
			Inv.attachMod(inv, gun, drum)
			inv.items[gun].loaded, inv.items[gun].loadedAmmo = 45, "ammo_545"
			local again = Inv.sanitize(inv)
			expect(again.items[gun].mods.Magazine).toBe("mod_drum")
			expect(again.items[gun].loaded).toBe(45)
			inv.items[gun].mods = { Magazine = "mod_choke", Sight = "nope", Muzzle = 5 }
			again = Inv.sanitize(inv)
			expect(again.items[gun].mods).toBe(nil)
			expect(again.items[gun].loaded).toBe(30)
			local _, _, picked = Inv.add(inv, "rifle_kvr", 1, { mods = { Magazine = "mod_drum" } })
			expect(inv.items[picked[1]].mods.Magazine).toBe("mod_drum")
		end)

		it("a picked up weapon keeps the rounds in its magazine", function()
			local inv = Inv.new()
			local _, _, a = Inv.add(inv, "pistol_vektor", 1, { loaded = 5, loadedAmmo = "ammo_9x18" })
			expect(inv.items[a[1]].loaded).toBe(5)
			expect(inv.items[a[1]].loadedAmmo).toBe("ammo_9x18")
			local _, _, b = Inv.add(inv, "pistol_vektor", 1, { loaded = 99, loadedAmmo = "ammo_9x18" })
			expect(inv.items[b[1]].loaded).toBe(8)
			local _, _, c = Inv.add(inv, "pistol_vektor", 1, { loaded = 5, loadedAmmo = "ammo_545" })
			expect(inv.items[c[1]].loaded).toBe(0)
		end)
	end)
end
