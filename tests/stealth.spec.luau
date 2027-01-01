--!nocheck
-- Скрытность: по каким правилам игрока видно и слышно и когда нож в спину убивает.
return function(H)
	local Stealth = H.module("ServerStorage.ZoneServer.Core.Stealth")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local Prefs = H.module("ReplicatedStorage.Zone.Shared.Prefs")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local describe, it, expect = H.describe, H.it, H.expect

	local C = Config.Stealth
	local ahead = Vector3.new(0, 0, -1)

	describe("Скрытность: видно и слышно", function()
		it("присев и ночью видно хуже, фонарь выдаёт", function()
			expect(Stealth.sight("Human", false, 0, false)).toBe(1)
			expect(Stealth.sight("Human", true, 0, false)).toBeNear(Config.Movement.CrouchDetectMultiplier, 1e-6)
			expect(Stealth.sight("Human", false, 1, false)).toBeLessThan(1)
			expect(Stealth.sight("Human", true, 1, false)).toBeLessThan(Stealth.sight("Human", true, 0, false))
			expect(Stealth.sight("Human", false, 1, true)).toBe(1)
			expect(Stealth.sight("Mutant", false, 1, false)).toBeGreaterThan(1)
		end)
		it("к человеку подкрасться можно, к зверю нет", function()
			expect(Stealth.near("Human", false)).toBe(C.Near)
			expect(Stealth.near("Mutant", true)).toBe(C.Near)
			expect(Stealth.near("Human", true)).toBeLessThan(Config.Combat.MeleeRange - 2) -- есть откуда ударить
		end)
		it(
			"полоска шума: выстрел полная, глушитель, бег и нож меньше",
			function()
				local shot = Config.Combat.NoiseRadiusShot
				expect(Stealth.loudness(shot)).toBe(1)
				expect(Stealth.loudness(shot * 3)).toBe(1)
				expect(Stealth.loudness(0)).toBe(0)
				expect(Stealth.loudness(shot * 0.3)).toBeNear(0.3, 1e-6)
				expect(Stealth.sprint(C.Ear, 0.5)).toBeLessThan(Stealth.sprint(C.Ear, 1))
				expect(C.StabNoise).toBeLessThan(Config.Combat.NoiseRadiusMelee)
			end
		)
	end)

	describe("Скрытность: нож в спину", function()
		local function victim(kind, guarded, aware)
			return { kind = kind, guarded = guarded, aware = aware }
		end
		it("только сзади, в пределах угла", function()
			local function from(degrees)
				local a = math.rad(degrees)
				return Stealth.behind(ahead, Vector3.new(math.sin(a), 3, -math.cos(a)))
			end
			expect(from(0)).toBe(true)
			expect(from(C.StabAngle - 1)).toBe(true)
			expect(from(-C.StabAngle + 1)).toBe(true)
			expect(from(C.StabAngle + 1)).toBe(false)
			expect(from(180)).toBe(false)
		end)
		it("не берёт заметивших, командиров и зверей", function()
			expect(Stealth.kills(victim("Human", false, false), ahead, ahead)).toBe(true)
			expect(Stealth.kills(victim("Human", false, true), ahead, ahead)).toBe(false)
			expect(Stealth.kills(victim("Human", true, false), ahead, ahead)).toBe(false)
			expect(Stealth.kills(victim("Mutant", false, false), ahead, ahead)).toBe(false)
			expect(Stealth.kills(victim("Human", false, false), ahead, -ahead)).toBe(false)
		end)
		it("командир и экзоскелет защищены, обычный боец нет", function()
			expect(Npcs.get("leader").guarded).toBe(true)
			expect(Npcs.get("choir_exo").guarded).toBe(true)
			expect(Npcs.get("military_patrol").guarded == true).toBe(false)
		end)
	end)

	describe("Скрытность: настройка", function()
		it(
			"включена у новых и у старых игроков, выключение помнится",
			function()
				expect(Prefs.default().stealth).toBe(true)
				expect(Prefs.sanitize({ sound = false }).stealth).toBe(true)
				expect(Prefs.sanitize({ stealth = false }).stealth).toBe(false)
			end
		)
	end)
end
