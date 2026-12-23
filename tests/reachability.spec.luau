--!nocheck
-- Проходимость заданий: логика проверки и состояние карты по заметкам от 23.12.2026.
return function(H)
	local Reachability = H.module("ServerStorage.ZoneServer.Core.Reachability")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local Traders = H.module("ServerStorage.ZoneServer.Data.Traders")
	local describe, it, expect = H.describe, H.it, H.expect

	local function set(list)
		local out = {}
		for _, v in list do
			out[v] = true
		end
		return out
	end

	local function fullWorld()
		return {
			npcs = set({ "trader_yakov", "trader_lab", "trader_garrison", "giver_medic", "giver_tower" }),
			regions = set({ "railway_station" }),
			objectives = set({ "tower_relay" }),
			kills = set({ "mut_gnawer", "mut_tusker", "faction:Scavengers" }),
			items = set({ "loot_hide", "loot_tusk", "med_kit", "category:Artifact" }),
			shelter = true,
		}
	end

	local function blocked(world)
		local ids = {}
		for id in Reachability.check(Quests.all(), world) do
			table.insert(ids, id)
		end
		table.sort(ids)
		return table.concat(ids, ",")
	end

	describe("Reachability", function()
		it("all quests pass on a complete map", function()
			expect(blocked(fullWorld())).toBe("")
		end)

		it("map from the notes blocks only the signal and lab quests", function()
			local w = fullWorld()
			w.objectives = {}
			w.npcs.trader_lab = nil
			w.npcs.trader_garrison = nil
			expect(blocked(w)).toBe("side_lab_samples,story_05_signal")
		end)

		it("a blocked quest blocks everything after it", function()
			local w = fullWorld()
			w.regions = {}
			expect(blocked(w)).toBe("story_02_depot,story_03_first_artifact,story_04_the_storm,story_05_signal")
		end)

		it("emission quest needs a shelter", function()
			local w = fullWorld()
			w.shelter = false
			expect(blocked(w)).toBe("story_04_the_storm,story_05_signal")
		end)
	end)

	describe("Trader markers", function()
		it("resolve by id, alias, then stock pool", function()
			expect(Traders.resolveMarker("trader_lab", nil)).toBe("trader_lab")
			expect(Traders.resolveMarker("trader_sidor", nil)).toBe("trader_yakov")
			expect(Traders.resolveMarker("trader_haron", "cordon_starter")).toBe("trader_yakov")
			expect(Traders.resolveMarker("someone", "research_lab")).toBe("trader_lab")
			expect(Traders.resolveMarker("someone", nil)).toBe("someone")
			expect(Traders.resolveMarker(nil, nil)).toBe("trader_yakov")
		end)
	end)
end
