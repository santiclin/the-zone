--!nocheck
-- Война за точки: осада, захват отрядом и игроком, сохранение, долгий прогон.
return function(H)
	local ALife = H.module("ServerStorage.ZoneServer.Core.ALife")
	local War = H.module("ServerStorage.ZoneServer.Core.War")
	local Points = H.module("ServerStorage.ZoneServer.Data.Points")
	local Regions = H.module("ServerStorage.ZoneServer.Data.Regions")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local describe, it, expect = H.describe, H.it, H.expect

	local function setup(point, squads, seed)
		local available = {}
		for id in Regions.all() do
			available[id] = true
		end
		local world = ALife.new(available, H.rng(seed or 5))
		local points = War.new(available)
		if squads then
			local keep = {}
			for id, region in squads do
				keep[id] = world.squads[id]
				keep[id].region = region
			end
			world.squads, world.order = keep, {}
			for id in keep do
				table.insert(world.order, id)
			end
			table.sort(world.order)
		end
		local found
		for _, p in points do
			if p.def.id == point then
				found = p
			end
		end
		return world, points, found
	end

	local function run(world, points, seconds, players)
		local events = {}
		for _ = 1, seconds do
			for _, e in War.step(points, world, 1, players or {}) do
				table.insert(events, e)
			end
		end
		return events
	end

	describe("War", function()
		it("points stand in their regions and every holder has troops", function()
			for _, def in Points.all() do
				local r = Regions.get(def.region)
				if (r.x - def.x) ^ 2 + (r.z - def.z) ^ 2 > 130 ^ 2 then
					error(def.id .. " is far from " .. def.region)
				end
				expect(Npcs.get(Points.troop(def.owner)) ~= nil).toBe(true)
			end
		end)

		it("a squad breaks the guard and takes the point", function()
			local world, points, p = setup("point_industrial", { bulwark_a = "industrial_corridor" })
			p.guard = 1
			world.squads.bulwark_a.size = 50
			local events = run(world, points, 900)
			expect(p.owner).toBe("Bulwark")
			expect(events[1].kind).toBe("GuardLost")
			expect(events[#events].kind).toBe("Captured")
			expect(events[#events].from).toBe("Scavengers")
		end)

		it("drifters wait for the player but take what is empty", function()
			local world, points, p = setup("point_scrap", { drifters_b = "vehicle_graveyard" })
			p.guard = 4
			run(world, points, 3600)
			expect(p.guard).toBe(4)
			expect(world.squads.drifters_b.size).toBe(3)
			p.guard = 0
			run(world, points, Config.War.SquadHold + 1)
			expect(p.owner).toBe("Drifters")
		end)

		it("real guards are not killed by dice", function()
			local world, points, p = setup("point_industrial", { bulwark_a = "industrial_corridor" })
			p.guard, p.live = 2, true
			run(world, points, 3600)
			expect(p.guard).toBe(2)
			expect(world.squads.bulwark_a.size).toBe(3)
		end)

		it("the player takes an empty point only from enemies and only by staying", function()
			local world, points, p = setup("point_factory", {})
			local here = { point_factory = "Drifters", point_institute = "Drifters" }
			p.guard = 1
			run(world, points, 100, here)
			expect(p.owner).toBe("Scavengers")
			p.guard = 0
			run(world, points, Config.War.PlayerHold - 5, here)
			run(world, points, 1) -- отошёл
			run(world, points, Config.War.PlayerHold - 5, here)
			expect(p.owner).toBe("Scavengers")
			local events = run(world, points, 10, here)
			expect(p.owner).toBe("Drifters")
			expect(events[#events].byPlayer).toBe(true)
			for _, other in points do
				if other.def.id == "point_institute" then
					expect(other.owner).toBe("Garrison")
				end
			end
		end)

		it("a friendly squad keeps an empty post from being taken", function()
			local world, points, p = setup("point_scrap", { scavengers_a = "vehicle_graveyard" })
			run(world, points, 500, { point_scrap = "Drifters" })
			expect(p.owner).toBe("Scavengers")
		end)

		it("survives a save, broken data does not", function()
			local saved = War.sanitize({
				point_scrap = "Drifters",
				point_zaton = "Mutants",
				nowhere = "Choir",
				point_factory = 5,
			})
			expect(saved.point_scrap).toBe("Drifters")
			expect(saved.point_zaton).toBe(nil)
			expect(saved.nowhere).toBe(nil)
			expect(saved.point_factory).toBe(nil)
			expect(War.sanitize("x")).toBe(nil)
			local points = War.new({ vehicle_graveyard = true }, saved)
			expect(#points).toBe(1)
			expect(War.save(points).point_scrap).toBe("Drifters")
		end)

		it("points keep changing hands for days and nobody owns everything", function()
			local captures, peak = 0, 0
			for seed = 1, 3 do
				local world, points = setup(nil, nil, seed)
				local pending = {}
				for _, p in points do
					p.guard = 3
					pending[p] = {}
				end
				world.fronts = War.fronts(points)
				for t = 0, 12 * 3600, 2 do
					ALife.step(world, 2, { hour = (t / 120) % 24, emission = "Calm", gate = "Scavengers" })
					local before = {}
					for _, p in points do
						local list = pending[p]
						for i = #list, 1, -1 do
							if t >= list[i] then
								table.remove(list, i)
								p.guard += 1
							end
						end
						before[p] = p.guard
					end
					for _, e in War.step(points, world, 2, {}) do
						if e.kind == "Captured" then
							captures += 1
							for _, p in points do
								if p.def.id == e.point then
									pending[p] = { t, t + 90, t + 180 }
								end
							end
						end
					end
					local held = {}
					for _, p in points do
						for _ = p.guard + 1, before[p] do
							table.insert(pending[p], t + 360)
						end
						held[p.owner] = (held[p.owner] or 0) + 1
						peak = math.max(peak, held[p.owner])
					end
					world.fronts = War.fronts(points)
				end
			end
			expect(captures > 36 * 0.3).toBe(true)
			expect(captures < 36 * 8).toBe(true)
			expect(peak < 6).toBe(true)
		end)
	end)
end
