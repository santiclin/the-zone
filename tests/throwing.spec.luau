--!nocheck
return function(H)
	local Throwing = H.module("ServerStorage.ZoneServer.Core.Throwing")
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local describe, it, expect = H.describe, H.it, H.expect

	describe("Throwing", function()
		it("blast is full near the centre and fades to zero", function()
			expect(Throwing.blastFactor(0, 24)).toBe(1)
			expect(Throwing.blastFactor(8, 24)).toBe(1)
			expect(Throwing.blastFactor(16, 24)).toBeNear(0.5)
			expect(Throwing.blastFactor(24, 24)).toBe(0)
			expect(Throwing.blastFactor(1, 0)).toBe(0)
		end)

		it("detector signal grows as the artifact gets closer", function()
			expect(Throwing.signal(60, 60)).toBe(0)
			expect(Throwing.signal(30, 60)).toBeNear(0.5)
			expect(Throwing.signal(0, 60)).toBe(1)
		end)

		it("launchers fire one shell that the server can fly and blast", function()
			local seen = 0
			for id, def in Items.all() do
				local w = def.weapon
				if w and w.launch then
					seen += 1
					local l = w.launch
					if not (l.speed > 0 and l.radius > 0 and l.gravity >= 0 and w.damage > 0 and w.magazine > 0) then
						error("bad launcher " .. id)
					end
					if w.automatic or w.pellets then
						error("launcher must fire single shells " .. id)
					end
				end
			end
			expect(seen).toBe(2)
		end)

		it("throwable items are complete", function()
			local kinds = {}
			for id, def in Items.all() do
				local t = def.throwable
				if t then
					kinds[t.kind] = true
					if t.kind == "Grenade" and not (t.damage > 0 and t.radius > 0 and t.fuse > 0) then
						error("bad grenade " .. id)
					end
				end
			end
			expect(kinds.Bolt).toBe(true)
			expect(kinds.Grenade).toBe(true)
		end)

		it("spawners fall asleep further than they wake", function()
			expect(Config.AI.SleepRange > Config.AI.WakeRange + 60).toBe(true)
			-- охотники выходят с уже проснувшихся точек
			expect(Config.AI.WakeRange > Config.Night.HuntFar).toBe(true)
		end)

		it("map spawners leave room for the squads", function()
			expect(Config.AI.MaxActiveNpcs - Config.ALife.MaxOnlineNpcs >= 100).toBe(true)
		end)
	end)
end
