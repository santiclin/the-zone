--!nocheck
-- Второй вид патронов: бронебойные выгодны против брони, обычные против мутантов, пуля вместо картечи.
return function(H)
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Combat = H.module("ServerStorage.ZoneServer.Core.Combat")
	local Inv = H.module("ServerStorage.ZoneServer.Core.Inventory")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local describe, it, expect = H.describe, H.it, H.expect

	local AP = { "9x18", "45", "545", "556", "939" }

	-- Какая доля урона ствола доходит до цели.
	local function share(id, target)
		local ammo = Items.get(id).ammo
		local npc = Npcs.get(target)
		local force, depth = Combat.bite(ammo, nil, npc.kind == "Human", npc.protection)
		return Combat.mitigate(ammo.damageMultiplier * force, "Bullet", npc.protection, depth)
	end

	describe("Бронебойные патроны", function()
		it("против солдат и экзоскелетов заметно лучше обычных", function()
			for _, c in AP do
				local plain, hard = "ammo_" .. c, "ammo_" .. c .. "_ap"
				expect(share(hard, "military_patrol")).toBeGreaterThan(share(plain, "military_patrol") * 1.08)
				expect(share(hard, "choir_exo")).toBeGreaterThan(share(plain, "choir_exo") * 1.15)
			end
		end)
		it("против мутантов и легко одетых хуже обычных", function()
			for _, c in AP do
				local plain, hard = "ammo_" .. c, "ammo_" .. c .. "_ap"
				for _, target in
					{ "mut_gnawer", "mut_tusker", "mut_behemoth", "zombie", "bandit_scout", "bandit_raider" }
				do
					expect(share(hard, target)).toBeLessThan(share(plain, target))
				end
			end
		end)
		it(
			"стоят втрое дороже и подходят к тем же стволам, обычные идут первыми",
			function()
				for _, id in
					{
						"rifle_kvr",
						"rifle_elder",
						"rifle_tr301",
						"rifle_val",
						"pistol_hawk",
						"smg_kestrel",
						"shotgun_rush",
					}
				do
					local types = Items.get(id).weapon.ammoTypes
					expect(#types).toBe(2)
					expect(Items.get(types[2]).basePrice).toBe(Items.get(types[1]).basePrice * 3)
					expect(Items.get(types[1]).ammo.hide == nil and Items.get(types[1]).ammo.slug == nil).toBe(true)
				end
			end
		)
		it("особенность ствола не слабее патрона", function()
			local ammo = Items.get("ammo_545_ap").ammo
			local _, depth = Combat.bite(ammo, 1, false, { Bullet = 0.3 })
			expect(depth).toBe(1)
		end)
	end)

	describe("Пуля 12 калибра", function()
		it("одна, точная и летит дальше", function()
			local gun = Items.get("shotgun_chaser").weapon
			local slug = Items.get("ammo_12g_slug").ammo
			local out = Combat.loadout(gun, slug)
			expect(out.pellets).toBe(1)
			expect(out.damage).toBe(gun.damage * gun.pellets)
			expect(out.spread).toBeLessThan(gun.spread)
			expect(out.range).toBeGreaterThan(gun.range)
			expect(gun.pellets > 1).toBe(true) -- исходный ствол не тронут
			expect(Combat.loadout(gun, Items.get("ammo_12g").ammo)).toBe(gun)
		end)
		it("по солдату лучше картечи, по мутанту вблизи хуже", function()
			expect(share("ammo_12g_slug", "military_patrol")).toBeGreaterThan(share("ammo_12g", "military_patrol"))
			expect(share("ammo_12g_slug", "mut_behemoth")).toBeLessThan(share("ammo_12g", "mut_behemoth"))
		end)
		it("«Жакан» от неё не меняется", function()
			local gun = Items.get("shotgun_slug").weapon
			expect(Combat.loadout(gun, Items.get("ammo_12g_slug").ammo)).toBe(gun)
		end)
	end)

	describe("Смена вида", function()
		it("вынутые патроны возвращаются своим видом", function()
			local inv = Inv.new()
			local _, _, uids = Inv.add(inv, "rifle_kvr", 1, { loaded = 30, loadedAmmo = "ammo_545" })
			Inv.add(inv, "ammo_545_ap", 20)
			local ok = Inv.load(inv, uids[1], "ammo_545_ap")
			local gun = inv.items[uids[1]]
			expect(ok).toBe(true)
			expect(gun.loaded).toBe(20)
			expect(gun.loadedAmmo).toBe("ammo_545_ap")
			expect(Inv.countOf(inv, "ammo_545")).toBe(30)
			expect(Inv.countOf(inv, "ammo_545_ap")).toBe(0)
			Inv.load(inv, uids[1], "ammo_545")
			expect(Inv.countOf(inv, "ammo_545_ap")).toBe(20)
			expect(Inv.countOf(inv, "ammo_545")).toBe(0)
		end)
	end)
end
