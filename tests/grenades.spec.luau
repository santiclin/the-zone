--!nocheck
-- Гранаты врагов: когда бросают, как летит, кто умеет.
return function(H)
	local Grenades = H.module("ServerStorage.ZoneServer.Core.Grenades")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local describe, it, expect = H.describe, H.it, H.expect

	local C = Config.EnemyGrenade
	local at = Vector3.new(10, 0, 10)
	local mid = (C.Near + C.Far) / 2

	describe("Гранаты врагов: когда", function()
		local function hidden(seconds)
			local den = Grenades.den(at, 100)
			den.tick = 100 + seconds
			return den, 100 + seconds
		end
		it("сначала ждёт, потом бросает", function()
			local den, now = hidden(0.5)
			expect(Grenades.decide(den, now, mid)).toBe(nil)
			den, now = hidden(C.Hold + 0.1)
			expect(Grenades.decide(den, now, mid)).toBe("Wait")
			den, now = hidden(C.Unseen + 0.1)
			expect(Grenades.decide(den, now, mid)).toBe("Throw")
		end)
		it("не вблизи и не издалека", function()
			local den, now = hidden(C.Unseen + 1)
			expect(Grenades.decide(den, now, C.Near - 1)).toBe(nil)
			expect(Grenades.decide(den, now, C.Far + 1)).toBe(nil)
		end)
		it("пауза общая, и пока она идёт, никто не ждёт зря", function()
			local den, now = hidden(C.Unseen + 1)
			den.nextAt = now + 1
			expect(Grenades.decide(den, now, mid)).toBe(nil)
			den, now = hidden(C.Hold + 0.1)
			den.nextAt = now + C.Pause
			expect(Grenades.decide(den, now, mid)).toBe(nil)
			expect(C.Pause).toBe(25)
		end)
		it("увидели, перешёл или бой прервался: отсчёт заново", function()
			local den = Grenades.den(at, 0)
			for now = 1, 5 do
				Grenades.track(den, at + Vector3.new(1, 0, 0), now, false)
			end
			expect(den.since).toBe(0)
			Grenades.track(den, at, 6, true)
			expect(den.since).toBe(6)
			Grenades.track(den, at + Vector3.new(C.Room + 1, 0, 0), 7, false)
			expect(den.since).toBe(7)
			Grenades.track(den, den.at, 7 + C.Forget + 1, false)
			expect(den.since).toBe(8 + C.Forget)
		end)
	end)

	describe("Гранаты врагов: полёт и урон", function()
		it("дуга приходит в цель и поднимается над укрытием", function()
			local from, to = Vector3.new(0, 5, 0), Vector3.new(50, 1, 20)
			local v = Grenades.velocity(from, to, 1, 196.2)
			expect((Grenades.point(from, v, 1, 196.2) - to).Magnitude).toBeNear(0, 0.01)
			expect(Grenades.point(from, v, 0.5, 196.2).Y).toBeGreaterThan(15)
		end)
		it(
			"на «Сталкере» здорового не убивает, даже если стоять на месте",
			function()
				local hurt = H.module("ReplicatedStorage.Zone.Shared.Difficulty").damage("stalker", "Bullet")
				expect(C.Damage * hurt).toBeLessThan(100)
			end
		)
		it("из зоны взрыва успевают выбежать", function()
			local landing = 1.2 -- самый долгий полёт
			expect((C.Fuse - landing) * Config.Movement.SprintSpeed).toBeGreaterThan(C.Radius * 1.5)
		end)
	end)

	describe("Гранаты врагов: кто", function()
		it("от Налётчика и старше", function()
			for _, id in { "bandit_raider", "deserter", "military_patrol", "veteran_drifter", "choir_exo", "leader" } do
				expect(Npcs.get(id).grenades).toBe(true)
			end
			for _, id in
				{ "bandit_scout", "rookie_drifter", "zombie", "scientist", "campfire_drifter", "village_guard" }
			do
				expect(Npcs.get(id).grenades == true).toBe(false)
			end
		end)
	end)
end
