--!nocheck
-- Арена: каждый бой можно взять, провести и сдать.
return function(H)
	local Arena = H.module("ServerStorage.ZoneServer.Data.Arena")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local QuestLogic = H.module("ServerStorage.ZoneServer.Core.QuestLogic")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Inventory = H.module("ServerStorage.ZoneServer.Core.Inventory")
	local describe, it, expect = H.describe, H.it, H.expect

	describe("Arena", function()
		it("every fight has its quest and living opponents", function()
			for _, fight in Arena.all() do
				local quest = Quests.get(fight.id)
				if quest == nil or quest.giver ~= "giver_arena" then
					error(fight.id .. ": no quest from the host")
				end
				expect(quest.objectives[1].kind).toBe("Event")
				expect(quest.objectives[1].target).toBe(fight.id)
				for _, group in fight.foes do
					if Npcs.get(group.archetype) == nil or group.count < 1 then
						error(fight.id .. ": bad opponent " .. group.archetype)
					end
				end
			end
			for id, quest in Quests.all() do
				if quest.giver == "giver_arena" and Arena.get(id) == nil then
					error(id .. ": quest without a fight")
				end
			end
		end)
		it("the outfit fits, is loaded and the first gun is drawn", function()
			for _, fight in Arena.all() do
				local inv = Arena.outfit(fight)
				for _, entry in fight.kit do
					if entry.equip then
						local worn = false
						for _, uid in inv.equipment do
							worn = worn or inv.items[uid].id == entry.id
						end
						if not worn then
							error(fight.id .. ": not worn " .. entry.id)
						end
					end
					local gun = Items.get(entry.id).weapon
					local loaded = if gun and gun.kind == "Firearm" then gun.magazine else 0
					if gun and gun.kind == "Firearm" then
						for _, item in inv.items do
							if item.id == entry.id then
								expect(item.loaded).toBe(loaded)
							end
						end
						if Inventory.countOf(inv, gun.ammoTypes[1]) < loaded then
							error(fight.id .. ": no spare ammo for " .. entry.id)
						end
					else
						expect(Inventory.countOf(inv, entry.id)).toBe(entry.count)
					end
				end
				local item = Inventory.activeWeapon(inv)
				expect(item and item.id).toBe(fight.kit[1].id)
			end
		end)
		it("the booked fight is found and closes only by its own event", function()
			local log = QuestLogic.newLog()
			expect(Arena.booked(log)).toBe(nil)
			log.active.arena_2 = { id = "arena_2", progress = { 0 }, acceptedAt = 0 }
			local fight, won = Arena.booked(log)
			expect(fight.id).toBe("arena_2")
			expect(won).toBe(false)
			QuestLogic.record(log, Quests.get, "Event", { "arena_1" })
			expect(select(2, Arena.booked(log))).toBe(false)
			QuestLogic.record(log, Quests.get, "Event", { "arena_2" })
			expect(select(2, Arena.booked(log))).toBe(true)
		end)
	end)
end
