--!nocheck
-- Улучшения оружия и костюмов: цены, ступени, характеристики, сохранение.
return function(H)
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Upgrades = H.module("ReplicatedStorage.Zone.Shared.Upgrades")
	local Inv = H.module("ServerStorage.ZoneServer.Core.Inventory")
	local Mods = H.module("ServerStorage.ZoneServer.Core.WeaponMods")
	local Economy = H.module("ServerStorage.ZoneServer.Core.Economy")
	local Traders = H.module("ServerStorage.ZoneServer.Data.Traders")
	local describe, it, expect = H.describe, H.it, H.expect

	local function bagWith(id, money)
		local inv = Inv.new(money)
		local _, _, uids = Inv.add(inv, id, 1)
		return inv, uids[1]
	end

	describe("Upgrades", function()
		it("fit guns and suits, not knives or bread", function()
			expect(#Upgrades.forItem(Items.get("rifle_kvr"))).toBe(4)
			expect(#Upgrades.forItem(Items.get("knife_field"))).toBe(0)
			expect(#Upgrades.forItem(Items.get("food_bread"))).toBe(0)
			for _, u in Upgrades.forItem(Items.get("helmet_combat")) do
				expect(u.id == "harness" or u.id == "container").toBe(false)
			end
		end)

		it("each level costs money and the last one closes the list", function()
			local inv, uid = bagWith("rifle_kvr", 5000)
			expect((Inv.upgrade(inv, uid, "barrel", 950))).toBe(true)
			expect(inv.money).toBe(4050)
			local ok, err = Inv.upgrade(inv, uid, "barrel", 99999)
			expect(ok).toBe(false)
			expect(err).toBe("NOT_ENOUGH_MONEY")
			expect((Inv.upgrade(inv, uid, "barrel", 1900))).toBe(true)
			expect((Inv.upgrade(inv, uid, "barrel", 1))).toBe(false)
			expect((Inv.upgrade(inv, uid, "plates", 1))).toBe(false)
			expect(inv.money).toBe(2150)
			expect(inv.items[uid].upgrades.barrel).toBe(2)
		end)

		it("change the numbers of this gun only", function()
			local base = Items.get("rifle_kvr").weapon
			local tuned = Mods.effective(base, nil, { barrel = 2, action = 1, parts = 1 })
			expect(math.abs(tuned.spread - base.spread * 0.88 ^ 2) < 1e-6).toBe(true)
			expect(tuned.reloadTime < base.reloadTime).toBe(true)
			expect(tuned.conditionLossPerShot < base.conditionLossPerShot).toBe(true)
			expect(Mods.effective(base, nil, nil)).toBe(base)
			expect(Upgrades.recoil({ stock = 2 }) < 0.75).toBe(true)
			expect(Upgrades.jam(nil)).toBe(1)
		end)

		it("a better suit protects more, carries more and shields from artifacts", function()
			local inv, uid = bagWith("armor_jacket", 0)
			Inv.equip(inv, uid)
			local weight, bullet = Inv.maxWeight(inv), Inv.protection(inv).Bullet
			inv.items[uid].upgrades = { plates = 2, harness = 2, container = 1 }
			expect(Inv.maxWeight(inv)).toBe(weight + 6)
			expect(Inv.protection(inv).Bullet > bullet + 0.1).toBe(true)
			local _, _, art = Inv.add(inv, "art_cinder", 1)
			Inv.equip(inv, art[1])
			local dose = Items.get("art_cinder").artifact.radiationPerSecond
			expect(math.abs(Inv.artifactEffects(inv).radiationPerSecond - dose * 0.7) < 1e-6).toBe(true)
		end)

		it("survive saving, broken data does not", function()
			local inv, uid = bagWith("rifle_kvr", 0)
			inv.items[uid].upgrades = { barrel = 1, plates = 2, action = 9, stock = 0 / 0, nothing = 1 }
			local again = Inv.sanitize(inv)
			local levels = again.items[uid].upgrades
			expect(levels.barrel).toBe(1)
			expect(levels.action).toBe(2)
			expect(levels.plates).toBe(nil)
			expect(levels.stock).toBe(nil)
			expect(levels.nothing).toBe(nil)
			levels.barrel = 2
			expect(inv.items[uid].upgrades.barrel).toBe(1) -- снимок не делит таблицу с оригиналом
		end)

		it("work never pays off by selling and every level has a master", function()
			for _, trader in Traders.allTraders() do
				for _, def in Items.all() do
					for _, u in Upgrades.forItem(def) do
						for level = 1, u.max do
							local cost = Economy.upgradePrice(Upgrades.cost(def, u, level), "Friendly")
							local before = Upgrades.value(def, { [u.id] = level - 1 })
							local gain = Economy.upgradeResale(
								Upgrades.value(def, { [u.id] = level }) - before,
								trader.sellMultiplier
							)
							if gain >= cost then
								error(u.id .. " pays off on " .. def.id)
							end
							if Traders.masterFor(def.category, Upgrades.tierFor(u, level)) == nil then
								error("nobody makes " .. u.id .. " " .. level .. " for " .. def.id)
							end
						end
					end
				end
			end
		end)
	end)
end
