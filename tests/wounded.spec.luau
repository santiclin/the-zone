--!nocheck
-- Раненые: кто падает, чем лечат, чего стоят помощь и добивание.
return function(H)
	local Wounded = H.module("ServerStorage.ZoneServer.Core.Wounded")
	local Lines = H.module("ServerStorage.ZoneServer.Data.WoundedLines")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local describe, it, expect = H.describe, H.it, H.expect

	local W = Config.Wounded
	local man = { thinking = true, barred = false }
	local shot = { ordinary = true, headshot = false }

	describe("Раненые: кто падает", function()
		it("обычное попадание роняет только в пределах шанса", function()
			expect(Wounded.falls(man, shot, W.Chance, 0)).toBe(true)
			expect(Wounded.falls(man, shot, W.Chance, W.Chance)).toBe(false)
			expect(W.Chance).toBeNear(0.15, 1e-6)
		end)
		it(
			"голова, взрыв, звери, зомбированные и главари: никогда",
			function()
				expect(Wounded.falls(man, { ordinary = true, headshot = true }, 1, 0)).toBe(false)
				expect(Wounded.falls(man, { ordinary = false, headshot = false }, 1, 0)).toBe(false)
				expect(Wounded.falls({ thinking = false, barred = false }, shot, 1, 0)).toBe(false)
				expect(Wounded.falls({ thinking = true, barred = true }, shot, 1, 0)).toBe(false)
			end
		)
	end)

	describe("Раненые: последствия", function()
		it(
			"сначала тратится обычная аптечка, без аптечек помочь нечем",
			function()
				for _, id in W.Medicine do
					expect(Items.get(id) ~= nil).toBe(true)
				end
				expect(Wounded.medicine(function()
					return 1
				end)).toBe("med_kit")
				expect(Wounded.medicine(function(id)
					return if id == "med_kit_army" then 2 else 0
				end)).toBe("med_kit_army")
				expect(Wounded.medicine(function()
					return 0
				end)).toBe(nil)
			end
		)
		it(
			"помощь поднимает репутацию, добивание врага ничего не стоит",
			function()
				local foe, friend = Wounded.helped(true, 0), Wounded.helped(false, 0)
				expect(foe.karma).toBeGreaterThan(0)
				expect(foe.faction).toBe(0)
				expect(foe.note).toBe(false)
				expect(friend.karma).toBeGreaterThan(0)
				expect(friend.faction).toBeGreaterThan(0)
				expect(friend.note).toBe(true)
				expect(Wounded.helped(false, W.NoteChance).note).toBe(false)
				expect(Wounded.finished(true).karma).toBe(0)
				expect(Wounded.finished(true).faction).toBe(0)
				expect(Wounded.finished(false).karma).toBeLessThan(0)
				expect(Wounded.finished(false).faction).toBeLessThan(0)
			end
		)
		it("подстрелить своего и вылечить невыгодно", function()
			expect(W.HelpFaction).toBeLessThan(Config.Reputation.KillPenalty)
		end)
		it("у каждого случая есть слова", function()
			for _, list in { Lines.foePlea, Lines.plea, Lines.foeThanks, Lines.thanks } do
				expect(#list).toBeGreaterThan(1)
			end
		end)
	end)
end
