--!nocheck
-- Ночь: темнота, чувства NPC, сон у костра.
return function(H)
	local Night = H.module("ServerStorage.ZoneServer.Core.Night")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local describe, it, expect = H.describe, H.it, H.expect

	describe("Night", function()
		it("is dark at night and light by day", function()
			expect(Night.darkness(12)).toBe(0)
			expect(Night.darkness(19.9)).toBe(0)
			expect(Night.darkness(20.5)).toBe(0.5)
			expect(Night.darkness(23)).toBe(1)
			expect(Night.darkness(0)).toBe(1)
			expect(Night.darkness(5.5)).toBe(0.5)
			expect(Night.darkness(6)).toBe(0)
		end)

		it("sharpens beasts and blinds people, unless a fire gives the player away", function()
			expect(Night.sight("Mutant", 1, false) > 1).toBe(true)
			expect(Night.sight("Human", 1, false) < 1).toBe(true)
			expect(Night.sight("Human", 1, true)).toBe(1)
			expect(Night.sight("Mutant", 0, false)).toBe(1)
			expect(Night.hearing("Human", 1)).toBe(1)
		end)

		it("sleeps only at night and wakes in daylight", function()
			expect(Night.sleepHours(12)).toBe(0)
			expect(Night.sleepHours(22)).toBe(8.5)
			expect(Night.sleepHours(2)).toBe(4.5)
			expect(Night.is(Config.Night.WakeAt)).toBe(false)
		end)

		it("heals in sleep but never starves the player", function()
			local s = { health = 30, maxHealth = 100, food = 50, water = 6, stamina = 3, radiation = 40 }
			Night.sleep(s, 8)
			expect(s.health > 30 and s.health <= 100).toBe(true)
			expect(s.food < 50 and s.food > 30).toBe(true)
			expect(s.water).toBe(Config.Night.MinFoodWater)
			expect(s.radiation).toBe(0)
			local starving = { health = 100, maxHealth = 100, food = 2, water = 2, stamina = 3, radiation = 0 }
			Night.sleep(starving, 8)
			expect(starving.food).toBe(2) -- сон не кормит
			expect(starving.health).toBe(100)
		end)
	end)
end
