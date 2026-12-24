--!nocheck
return function(H)
	local Names = H.module("ServerStorage.ZoneServer.Data.NpcNames")
	local Factions = H.module("ReplicatedStorage.Zone.Shared.Factions")
	local describe, it, expect = H.describe, H.it, H.expect

	describe("NPC names", function()
		it("every human faction has names, mutants have none", function()
			for id in Factions.all() do
				local name = Names.pick(id, {}, function() return 1 end)
				expect(name ~= nil).toBe(id ~= "Mutants")
			end
		end)

		it("never repeats a taken name and stops when all are used", function()
			for id, pool in Names.pools() do
				local taken, count = {}, 0
				while true do
					local name = Names.pick(id, taken, function(n) return (count * 7) % n + 1 end)
					if name == nil then break end
					expect(taken[name]).toBeFalsy()
					taken[name] = true
					count += 1
				end
				expect(count).toBe(#pool.first * #pool.last)
			end
		end)
	end)
end
