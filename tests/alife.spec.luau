--!nocheck
-- Фоновая симуляция отрядов: маршруты, расписание, выброс, потери, сохранение.
return function(H)
	local ALife = H.module("ServerStorage.ZoneServer.Core.ALife")
	local Regions = H.module("ServerStorage.ZoneServer.Data.Regions")
	local Squads = H.module("ServerStorage.ZoneServer.Data.Squads")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local Factions = H.module("ReplicatedStorage.Zone.Shared.Factions")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local describe, it, expect = H.describe, H.it, H.expect

	local DAY = { hour = 12, emission = "Calm" }
	local NIGHT = { hour = 23, emission = "Calm" }

	local function everything()
		local out = {}
		for id in Regions.all() do
			out[id] = true
		end
		return out
	end

	local function new(seed)
		return ALife.new(everything(), H.rng(seed or 7))
	end

	-- оставить в мире только перечисленные отряды
	local function only(world, ids)
		world.order = ids
		local keep = {}
		for _, id in ids do
			keep[id] = world.squads[id]
		end
		world.squads = keep
	end

	describe("ALife data", function()
		it("region links are mutual and exist", function()
			for id, r in Regions.all() do
				for _, l in r.links do
					local other = Regions.get(l)
					if other == nil or not table.find(other.links, id) then
						error(id .. " -> " .. l .. " is not mutual")
					end
				end
			end
		end)

		it("enemies of the gate keepers stay on their side until the post falls", function()
			-- бродяги не должны перебить блокпост до игрока
			local crossed = { open = false, held = false }
			for name in crossed do
				local world = new(3)
				only(world, { "drifters_b" })
				local sq = world.squads.drifters_b
				sq.region = "railway_station"
				local cond = { hour = 12, emission = "Calm", gate = if name == "held" then "Scavengers" else nil }
				for _ = 1, 4000 do
					ALife.step(world, 5, cond)
					if sq.to and Regions.throughGate(Regions.get(sq.region), Regions.get(sq.to)) then
						crossed[name] = true
					end
				end
			end
			expect(crossed.open).toBe(true)
			expect(crossed.held).toBe(false)
		end)

		it("the way round a fence is not the bridge: no gate keeper there", function()
			local hub, factory = Regions.get("crossroads_hub"), Regions.get("abandoned_factory")
			expect(#Regions.path(hub, factory)).toBe(5)
			expect(Regions.throughGate(hub, factory)).toBe(false)
			expect(Regions.throughGate(factory, hub)).toBe(false)
			expect(Regions.throughGate(Regions.get("railway_station"), Regions.get("dead_forest"))).toBe(true)
		end)

		it("the rail embankment is crossed only under the bridge", function()
			-- южнее насыпи: лагерь, болота, свалка и станция
			local south =
				{ drifters_camp = true, swamps = true, yantar = true, vehicle_graveyard = true, railway_station = true }
			for id, r in Regions.all() do
				for _, l in r.links do
					if south[id] and not south[l] then
						expect(id).toBe("railway_station")
						local world = new()
						only(world, { "drifters_a" })
						local sq = world.squads.drifters_a
						sq.region, sq.to = id, l
						for _, back in { false, true } do
							if back then
								sq.region, sq.to = l, id
							end
							local crossed = false
							for i = 0, 1000 do
								sq.progress = i / 1000
								local x, _, z = ALife.position(world, sq)
								if math.abs(z + 340) < 30 and math.abs(x) < 200 then
									crossed = true
									expect(math.abs(x) < 15).toBe(true)
								end
							end
							expect(crossed).toBe(true)
						end
					end
				end
			end
		end)

		it("squads reference real archetypes, factions and reachable homes", function()
			local world = new()
			for _, def in Squads do
				expect(Npcs.get(def.archetype) ~= nil).toBeTruthy()
				expect(Factions.exists(def.faction)).toBe(true)
				expect(ALife.canEnter(world, world.squads[def.id], def.home)).toBe(true)
				expect(Config.ALife.Strength[def.archetype] ~= nil).toBeTruthy()
				expect(def.size <= Config.ALife.MaxOnlineNpcs).toBe(true)
			end
		end)
	end)

	describe("ALife movement", function()
		it("hostile squads never enter the camp and nobody exceeds maxTier", function()
			local world = new(3)
			for _ = 1, 20000 do
				ALife.step(world, 1, DAY)
				for _, id in world.order do
					local sq = world.squads[id]
					local r = Regions.get(sq.region)
					if r.tier > sq.def.maxTier then
						error(id .. " went too deep: " .. sq.region)
					end
					if r.safe and Factions.relation(sq.def.faction, "Drifters") < 0 then
						error(id .. " entered the camp")
					end
				end
			end
		end)

		it("a squad travels to a neighbour over time", function()
			local world = new()
			only(world, { "drifters_a" })
			local sq = world.squads.drifters_a
			local arrived
			for _ = 1, 1000 do
				for _, e in ALife.step(world, 1, DAY) do
					if e.kind == "Arrived" then
						arrived = arrived or e.region
					end
				end
			end
			expect(table.find(Regions.get("drifters_camp").links, arrived) ~= nil).toBe(true)
			expect(sq.size).toBe(3)
		end)

		it("people rest at night, nocturnal mutants rest by day", function()
			local world = new()
			only(world, { "drifters_a", "howlers_a" })
			for _ = 1, 600 do
				ALife.step(world, 1, NIGHT)
			end
			expect(world.squads.drifters_a.state).toBe("Rest")
			expect(world.squads.drifters_a.region).toBe("drifters_camp")
			world = new()
			only(world, { "howlers_a" })
			for _ = 1, 600 do
				ALife.step(world, 1, DAY)
			end
			expect(world.squads.howlers_a.state).toBe("Rest")
		end)

		it("people shelter from the emission and leave after it", function()
			local world = new()
			only(world, { "drifters_a", "gnawers_a" })
			ALife.step(world, 1, { hour = 12, emission = "Warning" })
			expect(world.squads.drifters_a.state).toBe("Shelter")
			expect(world.squads.gnawers_a.state).toBe("Patrol")
			ALife.step(world, 1, DAY)
			expect(world.squads.drifters_a.state).toBe("Patrol")
		end)

		it("a squad arriving during the emission shelters at once", function()
			local world = new()
			only(world, { "drifters_b", "scavengers_a" })
			world.rng = function()
				return 0
			end
			local a, b = world.squads.drifters_b, world.squads.scavengers_a
			a.region, a.to, a.progress = "vehicle_graveyard", "railway_station", 0.9999
			b.region, b.to, b.progress = "vehicle_graveyard", "railway_station", 0.9999
			local events = ALife.step(world, 1, { hour = 12, emission = "Active" })
			expect(a.state).toBe("Shelter")
			expect(a.size + b.size).toBe(7)
			expect(#events).toBe(2)
		end)

		it("an engaged squad holds its route", function()
			local world = new()
			only(world, { "drifters_a" })
			local sq = world.squads.drifters_a
			sq.to, sq.progress, sq.engaged = "swamps", 0.5, true
			ALife.step(world, 30, DAY)
			expect(sq.progress).toBe(0.5)
		end)

		it("map without regions gives an empty world", function()
			local world = ALife.new({}, H.rng(1))
			expect(#world.order).toBe(0)
			expect(#ALife.step(world, 1, DAY)).toBe(0)
		end)
	end)

	describe("ALife combat", function()
		local function duel(a, b, online)
			local world = new(11)
			only(world, { a, b })
			local events = {}
			for _, id in { a, b } do
				local sq = world.squads[id]
				sq.region, sq.timer, sq.online = "railway_station", 1e9, online == true
			end
			for _ = 1, 9000 do -- проигравший отходит (Breather), поэтому бой растягивается
				for _, e in ALife.step(world, 1, DAY) do
					table.insert(events, e)
				end
			end
			return world, events
		end

		it("enemies in one region fight until one is wiped", function()
			local _, events = duel("drifters_b", "scavengers_a")
			local wiped = false
			for _, e in events do
				wiped = wiped or e.kind == "Wiped"
			end
			expect(wiped).toBe(true)
		end)

		it("neutral and online squads do not auto-resolve", function()
			local _, neutral = duel("drifters_b", "bulwark_a")
			expect(#neutral).toBe(0)
			local _, online = duel("drifters_b", "scavengers_a", true)
			expect(#online).toBe(0)
		end)

		it("killed people are replaced by newcomers, but not in front of the player", function()
			local world = new()
			only(world, { "drifters_b" })
			local sq = world.squads.drifters_b
			expect(ALife.lose(sq, 2)).toBe(false)
			expect(ALife.lose(sq, 1)).toBe(true)
			expect(ALife.lose(sq, 1)).toBe(false)
			ALife.step(world, Config.ALife.NewcomersAfter - 10, DAY)
			expect(sq.size).toBe(0)
			ALife.step(world, 20, { hour = 12, emission = "Calm", avoid = { drifters_camp = true } })
			expect(sq.size).toBe(0)
			local events = ALife.step(world, 20, DAY)
			expect(events[1].kind).toBe("Returned")
			expect(sq.size).toBe(3)
			expect(sq.region).toBe("drifters_camp")
		end)

		it("dead mutants never respawn by themselves, only an emission brings new ones", function()
			local world = new()
			only(world, { "gnawers_a" })
			local sq = world.squads.gnawers_a
			ALife.lose(sq, 99)
			for _ = 1, 200 do
				ALife.step(world, 600, DAY)
			end
			expect(sq.size).toBe(0)
			ALife.step(world, 1, { hour = 12, emission = "Aftermath", surge = true })
			expect(sq.size).toBe(sq.def.size)
		end)

		it("a quest that needs a trophy hurries the beasts", function()
			local world = new()
			only(world, { "gnawers_a" })
			local sq = world.squads.gnawers_a
			ALife.lose(sq, 99)
			local cond = { hour = 12, emission = "Calm", wanted = { mut_gnawer = true } }
			ALife.step(world, Config.ALife.NewcomersWanted + 1, cond)
			ALife.step(world, 1, cond)
			expect(sq.size).toBe(sq.def.size)
		end)

		it("beasts for a quest come from next door when the player waits at their den", function()
			local world = new()
			only(world, { "tuskers_a" })
			local sq = world.squads.tuskers_a
			ALife.lose(sq, 99)
			local cond = { hour = 12, emission = "Calm", wanted = { mut_tusker = true }, avoid = { swamps = true } }
			ALife.step(world, Config.ALife.NewcomersWanted + 1, cond)
			ALife.step(world, 1, cond)
			expect(sq.size).toBe(sq.def.size)
			expect(sq.region).toBe("railway_station")
			ALife.lose(sq, 99)
			cond.wanted = {} :: any
			ALife.step(world, 6000, cond)
			expect(sq.size).toBe(0)
		end)

		it("people keep one walking, beasts may all settle", function()
			local world = new()
			local people, beasts = world.squads.scavengers_a, world.squads.gnawers_a
			expect(ALife.spare(people)).toBe(3)
			expect(ALife.spare(beasts)).toBe(5)
			people.to = "railway_station"
			beasts.online = true
			expect(ALife.spare(people)).toBe(0)
			expect(ALife.spare(beasts)).toBe(0)
		end)
	end)

	describe("ALife supplies", function()
		local MARKETS = { crossroads_hub = { "Drifters" }, military_base = { "Garrison" } }

		it("a squad sells its finds where the trader is friendly", function()
			local world = ALife.new(everything(), H.rng(7), MARKETS)
			only(world, { "drifters_b", "scavengers_b" })
			local good, bad = world.squads.drifters_b, world.squads.scavengers_b
			good.region, good.finds, good.supplies, good.timer = "crossroads_hub", 3, 0.2, 1e9
			bad.region, bad.finds, bad.supplies, bad.timer = "swamps", 3, 0.2, 1e9
			local events = ALife.step(world, 1, DAY)
			expect(#events).toBe(1)
			expect(events[1].kind).toBe("Traded")
			expect(events[1].finds).toBe(3)
			expect(good.finds).toBe(0)
			expect(good.supplies).toBe(1)
			expect(ALife.canTrade(world, bad, "crossroads_hub")).toBe(false)
			expect(#ALife.step(world, 1, DAY)).toBe(0)
		end)

		it("a hungry squad heads for the trader next door", function()
			for seed = 1, 20 do
				local world = ALife.new(everything(), H.rng(seed), MARKETS)
				only(world, { "drifters_b" })
				local sq = world.squads.drifters_b
				sq.region, sq.supplies, sq.timer = "industrial_corridor", 0.1, 0
				ALife.step(world, 1, DAY)
				expect(sq.to == "crossroads_hub" or sq.to == "railway_station").toBe(true)
			end
		end)

		it("friendly squads share, enemies do not", function()
			local world = new()
			only(world, { "drifters_b", "bulwark_a" })
			local a, b = world.squads.drifters_b, world.squads.bulwark_a
			a.region, b.region = "vehicle_graveyard", "vehicle_graveyard"
			a.supplies, b.supplies, a.timer, b.timer = 0.1, 0.9, 1e9, 1e9
			local events = ALife.step(world, 1, DAY)
			expect(events[1].kind).toBe("Shared")
			expect(events[1].squad).toBe("drifters_b")
			expect(math.abs(a.supplies - 0.5) < 0.01).toBe(true)
			world = new()
			only(world, { "drifters_b", "scavengers_a" })
			a, b = world.squads.drifters_b, world.squads.scavengers_a
			a.region, b.region, a.supplies = "swamps", "swamps", 0.1
			world.rng = function()
				return 0.99
			end
			ALife.step(world, 1, DAY)
			expect(a.supplies < 0.11).toBe(true)
		end)

		it("supplies and finds survive a save, old saves get a full pack", function()
			local a = new()
			a.squads.drifters_a.supplies, a.squads.drifters_a.finds = 0.4, 2
			local b = new(99)
			ALife.restore(b, ALife.sanitize(ALife.save(a)))
			expect(b.squads.drifters_a.supplies).toBe(0.4)
			expect(b.squads.drifters_a.finds).toBe(2)
			local old = ALife.sanitize({ drifters_a = { size = 3, region = "swamps", progress = 0, timer = 0 } })
			expect(old.drifters_a.supplies).toBe(1)
			expect(old.drifters_a.finds).toBe(0)
		end)

		it("a visit fills the shelf and leaves enough for the player", function()
			local Barter = H.module("ServerStorage.ZoneServer.Core.Barter")
			local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
			for _, f in Barter.finds do
				expect(Items.get(f.id) ~= nil).toBe(true)
			end
			local stock = { ammo_9x18 = { count = 300, max = 300 }, food_bread = { count = 15, max = 15 } }
			local order = { "ammo_9x18", "food_bread" }
			local rng = H.rng(4)
			for _ = 1, 200 do
				Barter.visit(stock, order, { "Misc" }, 4, 3, rng)
			end
			expect(stock.ammo_9x18.count).toBe(150)
			expect(stock.food_bread.count).toBe(8)
			expect(stock.loot_scrap.count).toBe(3)
			expect(stock.pistol_vektor).toBe(nil)
		end)
	end)

	describe("ALife hand-off", function()
		it("squads linked by a fight share the smallest distance", function()
			local d = ALife.groupDistances(
				{ a = 470, b = 490, c = 600, d = 900 },
				{ a = { b = true }, c = { b = true } }
			)
			expect(d.a).toBe(470)
			expect(d.b).toBe(470)
			expect(d.c).toBe(470)
			expect(d.d).toBe(900)
		end)

		it("a link to an offline squad is ignored", function()
			expect(ALife.groupDistances({ a = 470 }, { a = { gone = true } }).a).toBe(470)
		end)
	end)

	describe("ALife save", function()
		it("round-trips losses and route", function()
			local a = new()
			local sq = a.squads.drifters_a
			ALife.lose(sq, 1)
			sq.to, sq.progress = "swamps", 0.25
			ALife.lose(a.squads.garrison_a, 99)
			local b = new(99)
			ALife.restore(b, ALife.sanitize(ALife.save(a)))
			expect(b.squads.drifters_a.size).toBe(2)
			expect(b.squads.drifters_a.to).toBe("swamps")
			expect(b.squads.drifters_a.progress).toBe(0.25)
			expect(b.squads.garrison_a.state).toBe("Dead")
		end)

		it("a partial map keeps squads it cannot place", function()
			local full = new()
			ALife.lose(full.squads.garrison_a, 99)
			ALife.lose(full.squads.drifters_a, 2)
			full.squads.drifters_a.region = "swamps"
			local saved = ALife.save(full)
			for _, regions in { {}, { drifters_camp = true, railway_station = true } } do
				local partial = ALife.new(regions, H.rng(5))
				local leftover = ALife.restore(partial, ALife.sanitize(saved))
				expect(partial.squads.drifters_a).toBe(nil)
				ALife.step(partial, 1, DAY)
				local back = new(3)
				ALife.restore(back, ALife.sanitize(ALife.merge(partial, leftover)))
				expect(back.squads.garrison_a.state).toBe("Dead")
				expect(back.squads.garrison_a.timer).toBe(Config.ALife.NewcomersAfter)
				expect(back.squads.drifters_a.size).toBe(1)
				expect(back.squads.drifters_a.region).toBe("swamps")
			end
		end)

		it("a missing destination does not erase the route", function()
			local saved = {
				drifters_a = { size = 2, region = "drifters_camp", to = "railway_station", progress = 0.7, timer = 0 },
			}
			local partial = ALife.new({ drifters_camp = true, swamps = true }, H.rng(5))
			local leftover = ALife.restore(partial, ALife.sanitize(saved))
			ALife.step(partial, 1, DAY)
			local back = new(3)
			ALife.restore(back, ALife.sanitize(ALife.merge(partial, leftover)))
			expect(back.squads.drifters_a.to).toBe("railway_station")
			expect(back.squads.drifters_a.progress).toBe(0.7)
		end)

		it("rejects broken data", function()
			expect(ALife.sanitize("x")).toBe(nil)
			local s = ALife.sanitize({
				drifters_a = { size = 900, region = "drifters_camp", progress = 0 / 0, to = "nowhere", timer = -5 },
				drifters_b = { size = 1, region = "nowhere" },
				unknown = { size = 1, region = "swamps" },
			})
			expect(s.drifters_a.size).toBe(3)
			expect(s.drifters_a.progress).toBe(0)
			expect(s.drifters_a.to).toBe(nil)
			expect(s.drifters_b).toBe(nil)
			expect(s.unknown).toBe(nil)
		end)
	end)
end
