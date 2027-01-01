--!nocheck
-- Тактика врагов: что выбирают, сколько бойцов обходит разом, куда заходит стая.
return function(H)
	local Tactics = H.module("ServerStorage.ZoneServer.Core.Tactics")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local describe, it, expect = H.describe, H.it, H.expect

	local C = Config.Tactics

	local function view(change)
		local v = {
			visible = true,
			unseen = 0,
			dist = 45,
			best = 40,
			health = 1,
			hurt = false,
			busy = false,
			mates = 3,
			flanking = 0,
			pushing = 0,
			pinning = 0,
			automatic = true,
			free = true,
			skill = 0.6,
			nerve = 0.6,
		}
		for k, x in change or {} do
			v[k] = x
		end
		return v
	end
	-- доля каждого плана при равномерном броске
	local function share(v)
		local out = {}
		for i = 1, 200 do
			local plan = Tactics.choose(v, (i - 0.5) / 200)
			out[plan] = (out[plan] or 0) + 1 / 200
		end
		return out
	end

	describe("Тактика: выбор", function()
		it("на виду не обходятся одной стрельбой с места", function()
			local s = share(view())
			expect((s.Cover or 0) > 0.3).toBe(true)
			expect((s.Strafe or 0) < 0.5).toBe(true)
			expect(s.Hold).toBe(nil)
			expect(s.Suppress).toBe(nil)
		end)
		it("раненого под огнём тянет в укрытие", function()
			local calm, hurt = share(view()), share(view({ hurt = true, health = 0.5 }))
			expect((hurt.Cover or 0) > (calm.Cover or 0)).toBe(true)
			expect(hurt.Flank).toBe(nil)
		end)
		it(
			"пока противник перезаряжается, смелый наступает чаще",
			function()
				local a = share(view({ nerve = 0.9 }))
				local b = share(view({ nerve = 0.9, busy = true }))
				expect((b.Push or 0) > (a.Push or 0) * 1.5).toBe(true)
			end
		)
		it(
			"не видно: один прижимает, другие обходят, не все разом",
			function()
				local s = share(view({ visible = false, unseen = 1 }))
				expect((s.Flank or 0) > 0).toBe(true)
				expect((s.Suppress or 0) > 0).toBe(true)
				expect(share(view({ visible = false, unseen = 1, pinning = 1 })).Suppress).toBe(nil)
				expect(share(view({ visible = false, unseen = 1, flanking = 2 })).Flank).toBe(nil)
				expect(Tactics.wing(0)).toBe(0)
				expect(Tactics.wing(1)).toBe(1)
				expect(Tactics.wing(6)).toBe(2)
			end
		)
		it("долго не видно: терпение кончается", function()
			local soon, late =
				share(view({ visible = false, unseen = 0.5 })), share(view({ visible = false, unseen = 9 }))
			expect((late.Push or 0) > (soon.Push or 0)).toBe(true)
			expect((late.Hold or 0) < (soon.Hold or 0)).toBe(true)
		end)
		it("часовой и боец арены не обходят и не отступают", function()
			local s = share(view({ free = false, health = 0.2, mates = 0 }))
			expect(s.Flank).toBe(nil)
			expect(s.Fallback).toBe(nil)
			expect((share(view({ health = 0.2, mates = 0, nerve = 0.2 })).Fallback or 0) > 0.1).toBe(true)
		end)
		it("бросок на краю тоже даёт план", function()
			for _, roll in { 0, 1, 0.999999 } do
				expect(type(Tactics.choose(view(), roll))).toBe("string")
				expect(type(Tactics.choose(view({ visible = false }), roll))).toBe("string")
			end
		end)
		it("опыт и нрав заданы только существующим людям", function()
			for _, list in { C.Skill, C.Nerve } do
				for id, value in list do
					expect(Npcs.get(id).kind).toBe("Human")
					expect(value >= 0 and value <= 1).toBe(true)
				end
			end
			for id in C.Dart do
				expect(Npcs.get(id).kind).toBe("Mutant")
			end
		end)
	end)

	describe("Тактика: места", function()
		it("обход ставит точку сбоку на нужном расстоянии", function()
			local at = Vector3.new(0, 5, 0)
			local p = Tactics.around(Vector3.new(0, 5, 50), at, 90, 1, 30)
			expect((p - at).Magnitude).toBeNear(30, 0.01)
			expect(math.abs(p.Z)).toBeNear(0, 0.01)
			local q = Tactics.around(Vector3.new(0, 5, 50), at, 90, -1, 30)
			expect((p + q).X).toBeNear(0, 0.01)
		end)
		it("ближнее целое укрытие лучше дальнего", function()
			local near = Tactics.rate({ walk = 6, dist = 40, best = 40, whole = true, straight = true, far = false })
			local away = Tactics.rate({ walk = 22, dist = 40, best = 40, whole = true, straight = true, far = false })
			expect(near > away).toBe(true)
			local open = Tactics.rate({ walk = 6, dist = 40, best = 40, whole = false, straight = true, far = false })
			expect(near > open).toBe(true)
		end)
		it("стая заходит с двух сторон, вблизи бросается прямо", function()
			local from, at = Vector3.new(0, 0, 60), Vector3.zero
			expect(Tactics.pack(from, at, 0)).toBe(at)
			expect(Tactics.pack(from, at, 1).X * Tactics.pack(from, at, 2).X < 0).toBe(true)
			expect(Tactics.pack(Vector3.new(0, 0, C.PackNear - 1), at, 1)).toBe(at)
		end)
		it("ищут каждый в своём секторе и не дальше предела", function()
			local center = Vector3.new(5, 0, 5)
			local a, b = Tactics.search(center, 0, 2), Tactics.search(center, 1, 2)
			expect((a - b).Magnitude > 6).toBe(true)
			expect((Tactics.search(center, 3, 50) - center).Magnitude <= C.SearchFar + 0.01).toBe(true)
		end)
	end)
end
