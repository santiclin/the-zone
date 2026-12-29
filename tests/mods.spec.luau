--!nocheck
return function(H)
	local Mods = H.module("ServerStorage.ZoneServer.Core.WeaponMods")
	local Inv = H.module("ServerStorage.ZoneServer.Core.Inventory")
	local Loot = H.module("ServerStorage.ZoneServer.Core.Loot")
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

		it("supports scopes, compensators, extended magazines and underbarrel grenade launchers", function()
			local inv = Inv.new(0)
			local _, _, ak = Inv.add(inv, "rifle_kvr", 1)
			local _, _, pso = Inv.add(inv, "mod_pso1", 1)
			local _, _, comp = Inv.add(inv, "mod_comp_soviet", 1)
			local _, _, gp25 = Inv.add(inv, "mod_gp25", 1)
			Inv.add(inv, "ammo_vog", 2)
			expect((Inv.attachMod(inv, ak[1], pso[1]))).toBe(true)
			expect((Inv.attachMod(inv, ak[1], comp[1]))).toBe(true)
			expect((Inv.attachMod(inv, ak[1], gp25[1]))).toBe(true)
			local gun = inv.items[ak[1]]
			expect(Mods.recoil(gun.mods)).toBeLessThan(0.8)
			local scoped, zoom, reticle = Mods.optic(gun.mods)
			expect(scoped).toBe(true)
			expect(zoom).toBe(38)
			expect(reticle).toBe("pso1")
			expect(Mods.underbarrel(gun.mods).ammo).toBe("ammo_vog")
			expect((Inv.loadUnderbarrel(inv, ak[1]))).toBe(true)
			expect(gun.glLoaded).toBe(1)
			expect(Inv.countOf(inv, "ammo_vog")).toBe(1)
			-- сохранение и снятие подствольника возвращает гранату
			local reloaded = Inv.sanitize(inv)
			expect(reloaded.items[ak[1]].glLoaded).toBe(1)
			expect((Inv.detachMod(inv, ak[1], "Underbarrel"))).toBe(true)
			expect(gun.glLoaded).toBe(0)
			expect(Inv.countOf(inv, "ammo_vog")).toBe(2)
			-- натовская винтовка принимает SUSAT, M203, компенсатор НАТО и удлинённый магазин
			local _, _, tr = Inv.add(inv, "rifle_tr301", 1)
			for _, modId in { "mod_susat", "mod_m203", "mod_comp_nato", "mod_mag_nato" } do
				local _, _, m = Inv.add(inv, modId, 1)
				expect((Inv.attachMod(inv, tr[1], m[1]))).toBe(true)
			end
			expect(Mods.effective(Items.get("rifle_tr301").weapon, inv.items[tr[1]].mods).magazine).toBe(45)
			-- пистолеты и Вал принимают удлинённые магазины, дробовики — нет
			local _, _, pm = Inv.add(inv, "pistol_vektor", 1)
			local _, _, pmMag = Inv.add(inv, "mod_mag_pistol", 1)
			expect((Inv.attachMod(inv, pm[1], pmMag[1]))).toBe(true)
			expect(Mods.effective(Items.get("pistol_vektor").weapon, inv.items[pm[1]].mods).magazine).toBe(14)
			expect(Mods.fits("shotgun_chaser", "mod_mag_val")).toBe(false)
			expect(Mods.fits("shotgun_hound", "mod_drum")).toBe(false)
		end)

		it("dropping a gun loses neither its rounds nor the loaded grenade", function()
			local function armed(modId: string, gunId: string, ammo: string, grenade: string?)
				local inv = Inv.new(0)
				local _, _, gun = Inv.add(inv, gunId, 1)
				local _, _, mod = Inv.add(inv, modId, 1)
				expect((Inv.attachMod(inv, gun[1], mod[1]))).toBe(true)
				Inv.add(inv, ammo, 45, { force = true })
				expect((Inv.load(inv, gun[1], ammo))).toBe(true)
				if grenade then
					Inv.add(inv, grenade, 1, { force = true })
					expect((Inv.loadUnderbarrel(inv, gun[1]))).toBe(true)
				end
				return inv, inv.items[gun[1]]
			end
			-- выбросил: патроны и граната остались в рюкзаке
			local inv, gun = armed("mod_gp25", "rifle_kvr", "ammo_545", "ammo_vog")
			expect(Inv.countOf(inv, "ammo_vog")).toBe(0)
			local drops = Loot.takeOut(inv, gun, 1)
			expect(#drops).toBe(1)
			expect(drops[1].glLoaded).toBe(nil)
			expect(Inv.countOf(inv, "ammo_vog")).toBe(1)
			expect(Inv.countOf(inv, "ammo_545")).toBe(45)
			-- в рюкзаке нет места: граната ложится рядом с оружием
			local full, heavy = armed("mod_gp25", "rifle_kvr", "ammo_545", "ammo_vog")
			while Inv.freeSlotCount(full) > 0 do
				Inv.add(full, "rifle_kvr", 1, { force = true })
			end
			local left = 0
			for _, d in Loot.takeOut(full, heavy, 1) do
				left += if d.id == "ammo_vog" then d.count else 0
			end
			expect(left + Inv.countOf(full, "ammo_vog")).toBe(1)
			-- рюкзак погибшего: оружие возвращается заряженным, удлинённый магазин не урезан
			local _, dead = armed("mod_mag_nato", "rifle_tr301", "ammo_556")
			local whole = Loot.whole(dead)
			local found = Inv.new(0)
			local _, _, back = Inv.add(found, whole.id, 1, whole)
			expect(found.items[back[1]].loaded).toBe(45)
			local _, lost = armed("mod_gp25", "rifle_kvr", "ammo_545", "ammo_vog")
			local _, _, again = Inv.add(found, "rifle_kvr", 1, Loot.whole(lost))
			expect(found.items[again[1]].glLoaded).toBe(1)
			expect(found.items[again[1]].glAmmo).toBe("ammo_vog")
			-- без подствольника граната не появляется
			local _, _, bare = Inv.add(found, "rifle_kvr", 1, { glLoaded = 1 })
			expect(found.items[bare[1]].glLoaded).toBe(nil)
		end)
	end)
end
