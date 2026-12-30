--!nocheck
-- Именные вещи: у каждой ровно одно место, где её можно взять, и своя особенность.
return function(H)
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Upgrades = H.module("ReplicatedStorage.Zone.Shared.Upgrades")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local LootTables = H.module("ServerStorage.ZoneServer.Data.LootTables")
	local Traders = H.module("ServerStorage.ZoneServer.Data.Traders")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local Stashes = H.module("ServerStorage.ZoneServer.Data.Stashes")
	local Ringleaders = H.module("ServerStorage.ZoneServer.Data.Ringleaders")
	local NpcNames = H.module("ServerStorage.ZoneServer.Data.NpcNames")
	local Legends = H.module("ServerStorage.ZoneServer.Data.Legends")
	local Inv = H.module("ServerStorage.ZoneServer.Core.Inventory")
	local Profile = H.module("ServerStorage.ZoneServer.Core.Profile")
	local describe, it, expect = H.describe, H.it, H.expect

	-- есть ли такая строка хоть где-то внутри данных
	local function mentions(value, match, seen)
		if type(value) == "string" then
			return match(value)
		elseif type(value) ~= "table" or seen[value] then
			return false
		end
		seen[value] = true
		for k, v in value do
			if mentions(k, match, seen) or mentions(v, match, seen) then
				return true
			end
		end
		return false
	end

	local function worn(slot, id, belt)
		local inv = Inv.new(0)
		local _, _, suit = Inv.add(inv, id, 1)
		expect((Inv.equip(inv, suit[1], slot))).toBe(true)
		if belt then
			local _, _, art = Inv.add(inv, belt, 1)
			expect((Inv.equip(inv, art[1], "Artifact1"))).toBe(true)
		end
		return inv
	end

	describe("Named items", function()
		it("ten things grow from ordinary ones and differ in what they do", function()
			local guns, suits = 0, 0
			for id, def in Items.all() do
				if def.base then
					local from = Items.get(def.base)
					expect(from).toBeTruthy()
					expect(from.base).toBe(nil)
					expect(def.category).toBe(from.category)
					expect(def.name ~= from.name and def.description ~= from.description).toBe(true)
					expect(def.basePrice).toBeGreaterThan(from.basePrice)
					local own, old = def.weapon or def.armor, from.weapon or from.armor
					local differs = false
					for key, value in own do
						differs = differs or old[key] ~= value
					end
					expect(differs).toBe(true)
					guns += if def.weapon then 1 else 0
					suits += if def.armor then 1 else 0
				else
					expect(Items.base(id)).toBe(id)
				end
			end
			expect(guns).toBe(7)
			expect(suits).toBe(3)
		end)

		it("each one lies in exactly one place and is never sold or found by chance", function()
			local places = {}
			local function found(id)
				if id then
					expect(Items.get(id).base).toBeTruthy()
					places[id] = (places[id] or 0) + 1
				end
			end
			for _, stash in Stashes.all() do
				found(stash.named)
			end
			for _, chief in Ringleaders.all() do
				found(chief.weapon)
			end
			for _, quest in Quests.all() do
				for _, reward in quest.rewards.items or {} do
					if Items.get(reward.id).base then
						expect(quest.story).toBe(false)
						found(reward.id)
					end
				end
			end
			for id, def in Items.all() do
				if def.base then
					expect(places[id]).toBe(1)
					local function same(text)
						return text == id
					end
					for _, data in
						{ LootTables.all(), Traders.allTraders(), Traders.allPools(), Npcs.all() }
					do
						expect(mentions(data, same, {})).toBe(false)
					end
				end
			end
		end)

		it("mods fit the same as on the ordinary gun, except a sealed barrel", function()
			for modId, mod in Items.all() do
				if mod.mod then
					for id, def in Items.all() do
						if def.weapon and def.base then
							local ordinary = Items.fits(def.base, modId)
							local shut = table.find(def.weapon.sealed or {}, mod.mod.slot) ~= nil
							expect(Items.fits(id, modId)).toBe(ordinary and not shut)
						end
					end
				end
			end
		end)

		it("workshops do not sell what the thing already has", function()
			local function offers(id, upgrade)
				for _, u in Upgrades.forItem(Items.get(id)) do
					if u.id == upgrade then
						return true
					end
				end
				return false
			end
			expect(offers("rifle_kvr", "parts")).toBe(true)
			expect(offers("rifle_elder", "parts")).toBe(false)
			expect(offers("armor_drifter", "container")).toBe(true)
			expect(offers("armor_lead", "container")).toBe(false)
		end)

		it("the suits hide the steps, shield the belt and let an exoskeleton run", function()
			expect(Inv.hearing(worn("Armor", "armor_jacket"))).toBe(1)
			expect(Inv.hearing(worn("Armor", "armor_hush"))).toBeLessThan(0.5)
			local plain = Inv.artifactEffects(worn("Armor", "armor_jacket", "art_battery")).radiationPerSecond
			local lead = Inv.artifactEffects(worn("Armor", "armor_lead", "art_battery")).radiationPerSecond
			expect(lead).toBeNear(plain * (1 - Config.Inventory.BeltShieldMax), 1e-6)
			expect(Items.get("armor_exo").armor.noSprint).toBe(true)
			expect(Items.get("armor_marathon").armor.noSprint == true).toBe(false)
		end)

		it("a ringleader waits until his gun is taken, and shares his name with nobody", function()
			local spawns = {}
			for _, chief in Ringleaders.all() do
				expect(spawns[chief.spawn]).toBe(nil)
				spawns[chief.spawn] = true
				expect(Ringleaders.get(chief.spawn)).toBe(chief)
				expect(Ringleaders.isTrophy(chief.weapon)).toBe(true)
				expect(Ringleaders.wanted(chief, nil)).toBe(true)
				expect(Ringleaders.wanted(chief, { [chief.weapon] = true })).toBe(false)
				local function same(text)
					return text:find(chief.name, 1, true) ~= nil
				end
				expect(mentions(NpcNames, same, {}) or mentions(Legends, same, {})).toBe(false)
			end
			expect(Ringleaders.isTrophy("rifle_kvr")).toBe(false)
		end)

		it("taken trophies survive a save, junk and old saves do not break it", function()
			local function none()
				return nil
			end
			local raw = Profile.new(0)
			expect(Profile.sanitize(raw, none, 0).trophies).toBe(nil)
			raw.trophies = { shotgun_slug = true, rifle_kvr = true, smg_steady = "yes" }
			local clean = Profile.sanitize(raw, none, 0).trophies
			expect(clean.shotgun_slug).toBe(true)
			expect(clean.rifle_kvr).toBe(nil)
			expect(clean.smg_steady).toBe(nil)
			raw.trophies = 5
			expect(Profile.sanitize(raw, none, 0).trophies).toBe(nil)
		end)
	end)
end
