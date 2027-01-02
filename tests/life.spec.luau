--!nocheck
-- Живая Зона: ранги, люди отрядов и рейтинг, события, наступления, разговоры у костров.
return function(H)
	local Ranks = H.module("ReplicatedStorage.Zone.Shared.Ranks")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local Factions = H.module("ReplicatedStorage.Zone.Shared.Factions")
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Rating = H.module("ServerStorage.ZoneServer.Core.Rating")
	local People = H.module("ServerStorage.ZoneServer.Core.People")
	local Director = H.module("ServerStorage.ZoneServer.Core.Director")
	local Conversation = H.module("ServerStorage.ZoneServer.Core.Conversation")
	local Speech = H.module("ServerStorage.ZoneServer.Core.Speech")
	local ALife = H.module("ServerStorage.ZoneServer.Core.ALife")
	local War = H.module("ServerStorage.ZoneServer.Core.War")
	local Profile = H.module("ServerStorage.ZoneServer.Core.Profile")
	local Events = H.module("ServerStorage.ZoneServer.Data.Events")
	local Legends = H.module("ServerStorage.ZoneServer.Data.Legends")
	local Squads = H.module("ServerStorage.ZoneServer.Data.Squads")
	local Regions = H.module("ServerStorage.ZoneServer.Data.Regions")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local LootTables = H.module("ServerStorage.ZoneServer.Data.LootTables")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local Chatter = H.module("ServerStorage.ZoneServer.Data.Chatter")
	local describe, it, expect = H.describe, H.it, H.expect

	local function world(seed)
		local available = {}
		for id in Regions.all() do
			available[id] = true
		end
		return ALife.new(available, H.rng(seed or 3)), War.new(available)
	end

	local function crews(w)
		local out = {}
		for _, id in w.order do
			table.insert(out, { id = id, faction = w.squads[id].def.faction, size = w.squads[id].size })
		end
		return out
	end

	describe("Ranks", function()
		it("grow with the score and name the next step", function()
			local last = -1
			for _, r in Ranks.all() do
				expect(r.from > last).toBe(true)
				last = r.from
			end
			expect(Ranks.of(0).id).toBe("novice")
			expect(Ranks.of(249).id).toBe("novice")
			expect(Ranks.of(250).id).toBe("skilled")
			expect(Ranks.of(99999).id).toBe("legend")
			expect(Ranks.next(0).id).toBe("skilled")
			expect(Ranks.next(99999)).toBe(nil)
		end)

		it("old saves get the score they have earned", function()
			local raw = Profile.new(0)
			raw.rating, raw.people = nil, nil
			raw.kills = { mut_gnawer = 10, bandit_scout = 4 }
			raw.quests.completed = { story_01_first_steps = 1, wolf_flash_drive = 1 }
			local p = Profile.sanitize(raw, Quests.get, 0)
			local expected = 10 * 2 + 4 * 5
			for id in raw.quests.completed do
				expected += Rating.quest(Quests.get(id).story == true)
			end
			expect(p.rating).toBe(expected)
			expect(p.people).toBe(nil)
			raw.rating = 777.4
			expect(Profile.sanitize(raw, Quests.get, 0).rating).toBe(777)
			raw.rating = -5
			expect(Profile.sanitize(raw, Quests.get, 0).rating).toBe(0)
		end)

		it("the whole story makes a master, not a legend at once", function()
			local sum = 0
			for _, id in Quests.order() do
				local def = Quests.get(id)
				if def.story then
					sum += Rating.quest(true)
				end
			end
			local _, index = Ranks.of(sum)
			expect(index >= 3 and index <= 4).toBe(true)
		end)
	end)

	describe("People", function()
		it("named crews match the squads, names never repeat", function()
			local seen = {}
			for squad, list in Legends do
				local def
				for _, d in Squads do
					if d.id == squad then
						def = d
					end
				end
				for _, camp in People.Camps do
					if camp.id == squad then
						def = camp
					end
				end
				if def == nil or #list > def.size or not People.ranked(def.faction) then
					error("bad crew " .. squad)
				end
				for _, l in list do
					if seen[l.name] then
						error("twice " .. l.name)
					end
					seen[l.name] = true
				end
			end
		end)

		it("the ladder starts with twenty stalkers and the player below them", function()
			local w = world()
			local state = People.new(crews(w), H.rng(1))
			local rows, mine = People.table(state, "Меченый", 0, 20)
			expect(#rows).toBe(20)
			expect(mine > 20).toBe(true)
			for i = 2, #rows do
				expect(rows[i - 1].score >= rows[i].score).toBe(true)
				expect(rows[i].place).toBe(i)
			end
			local top, first = People.table(state, "Меченый", 5000, 20)
			expect(first).toBe(1)
			expect(top[1].you).toBe(true)
		end)

		it("losses take names away, newcomers bring new ones", function()
			local w = world()
			local state = People.new(crews(w), H.rng(1))
			local list = crews(w)
			for _, c in list do
				if c.id == "drifters_b" then
					c.size = 1
				end
			end
			local events = People.reconcile(state, list, H.rng(2))
			expect(#events).toBe(2)
			expect(events[1].kind).toBe("Died")
			expect(#People.crew(state, "drifters_b")).toBe(1)
			expect(#state.graves).toBe(2)
			for _, c in list do
				if c.id == "drifters_b" then
					c.size = 3
				end
			end
			events = People.reconcile(state, list, H.rng(4))
			expect(#events).toBe(2)
			for _, e in events do
				expect(e.kind).toBe("Joined")
				for _, g in state.graves do
					expect(g.name ~= e.person.name).toBe(true)
				end
			end
			expect(#People.reconcile(state, list, H.rng(4))).toBe(0)
		end)

		it("soldiers, the Choir and beasts are not in the ladder", function()
			local w = world()
			local state = People.new(crews(w), H.rng(1))
			for _, p in state.list do
				expect(People.ranked(p.faction)).toBe(true)
			end
			expect(People.ranked("Garrison")).toBe(false)
			expect(People.ranked("Mutants")).toBe(false)
		end)

		it("survives a save, broken data does not", function()
			local w = world()
			local state = People.new(crews(w), H.rng(1))
			People.bury(state, state.list[1], "Меченый")
			local back = People.sanitize(People.save(state))
			expect(#back.list).toBe(#state.list)
			expect(back.graves[1].killer).toBe("Меченый")
			expect(People.sanitize("x")).toBe(nil)
			local odd = People.sanitize({ list = { 5, { name = 1 }, { name = "А", faction = "Choir", squad = "x" } } })
			expect(#odd.list).toBe(0)
		end)

		it("scores grow slowly and the player can still come first", function()
			for seed = 1, 3 do
				local w, points = world(seed)
				local state = People.new(crews(w), H.rng(seed))
				for _, p in points do
					p.guard = 3
				end
				w.fronts = War.fronts(points)
				local rng = H.rng(seed + 10)
				for t = 0, 15 * 3600, 5 do
					local events = ALife.step(w, 5, {
						hour = (t / 120) % 24,
						emission = "Calm",
						surge = t % 1800 == 0,
					})
					for _, e in events do
						if e.by then
							People.gain(state, e.by, if e.faction == "Mutants" then 10 else 20, rng)
						elseif e.kind == "Traded" then
							People.gain(state, e.squad, (e.finds or 0) * 8, rng)
							People.share(state, e.faction, (e.finds or 0) * 4, rng)
						end
					end
					People.reconcile(state, crews(w), rng)
				end
				local rows = People.table(state, "Меченый", 0, 20)
				-- у бывалого игрока в конце сюжета около 3000: первое место ему по силам, но не даром
				if #rows < 20 or rows[1].score > 4200 or rows[1].score < 900 then
					error(("seed %d: first has %d"):format(seed, rows[1].score))
				end
			end
		end)
	end)

	describe("ALife goals", function()
		it("people go hunting, searching and trading, not only wandering", function()
			local w = world(5)
			local seen = {}
			for t = 0, 6 * 3600, 5 do
				ALife.step(w, 5, { hour = (t / 120) % 24, emission = "Calm" })
				for _, sq in w.squads do
					if sq.def.faction ~= "Mutants" then
						seen[sq.goal] = true
					end
				end
			end
			for _, goal in { "Wander", "Hunt", "Search" } do
				if not seen[goal] then
					error("nobody chose " .. goal)
				end
			end
		end)

		it("enemies of the keeper never enter his camp", function()
			local w = world(6)
			for t = 0, 8 * 3600, 5 do
				ALife.step(w, 5, { hour = (t / 120) % 24, emission = "Calm" })
				for _, sq in w.squads do
					local keeper = w.graph[sq.region].keeper
					if keeper and Factions.relation(sq.def.faction, keeper) < 0 then
						error(sq.def.id .. " in " .. sq.region)
					end
				end
			end
		end)

		it("an order leads a squad to the region and holds it there", function()
			local w = world(2)
			local sq = w.squads.freedom_a
			w.squads, w.order = { freedom_a = sq }, { "freedom_a" }
			sq.order, sq.timer = "dead_forest", 0
			for _ = 1, 400 do
				ALife.step(w, 5, { hour = 12, emission = "Calm" })
			end
			expect(sq.region).toBe("dead_forest")
			expect(sq.to).toBe(nil)
			expect(sq.goal).toBe("War")
		end)

		it("the goal survives a save", function()
			local w = world(2)
			w.squads.loner_a.goal = "Search"
			local saved = ALife.sanitize(ALife.save(w))
			local other = world(9)
			ALife.restore(other, saved)
			expect(other.squads.loner_a.goal).toBe("Search")
			saved.loner_a.goal = nil
			expect(ALife.sanitize({ loner_a = { region = "zaton", goal = "Nap" } }).loner_a.goal).toBe(nil)
		end)
	end)

	describe("Offensives", function()
		it("are planned against enemies within reach and end one way or the other", function()
			local won, lost = 0, 0
			for seed = 1, 12 do
				local w, points = world(seed)
				for _, p in points do
					p.guard = 3
				end
				w.fronts = War.fronts(points)
				local plan = War.plan(points, w, nil)
				expect(plan ~= nil).toBe(true)
				expect(War.hostile(plan.faction, plan.from)).toBe(true)
				expect(Config.War.Waits[plan.faction]).toBe(nil)
				War.march(w, plan)
				local called = 0
				for _, sq in w.squads do
					called += if sq.order == plan.region then 1 else 0
				end
				expect(called > 0).toBe(true)
				local verdict
				for _ = 1, 2000 do
					ALife.step(w, 1, { hour = 12, emission = "Calm" })
					War.step(points, w, 1, {})
					w.fronts = War.fronts(points)
					verdict = War.verdict(points, w, plan, 1)
					if verdict then
						break
					end
				end
				expect(verdict ~= nil).toBe(true)
				if verdict == "Won" then
					won += 1
				else
					lost += 1
				end
				War.standDown(w)
				for _, sq in w.squads do
					expect(sq.order).toBe(nil)
				end
			end
			if won == 0 or lost == 0 then
				error(("won %d, lost %d"):format(won, lost))
			end
		end)

		it("the summary counts points and people", function()
			local w, points = world(1)
			for _, p in points do
				p.guard = 3
			end
			local total = 0
			for _, side in War.sides(points, w) do
				total += side.points
				expect(side.id ~= "Mutants").toBe(true)
			end
			expect(total).toBe(#points)
		end)
	end)

	describe("Events", function()
		it("every event is complete and pays no money", function()
			local seen = {}
			for _, def in Events.all() do
				if seen[def.id] then
					error("twice " .. def.id)
				end
				seen[def.id] = true
				local sides = table.clone(def.friends or {})
				for _, group in def.foes or {} do
					local n = 0
					for _, side in group do
						table.insert(sides, side)
						n += side.count
					end
					if n > Config.ALife.MaxFoes then
						error(def.id .. " brings a crowd")
					end
				end
				for _, side in sides do
					if Npcs.get(side.archetype) == nil then
						error(def.id .. ": " .. side.archetype)
					end
				end
				for _, name in { def.loot or false, def.gift or false } do
					if name then
						local t = LootTables.get(name)
						if t == nil then
							error(def.id .. ": " .. name)
						end
						for _, list in { t.entries, t.guaranteed or {} } do
							for _, e in list do
								if Items.get(e.id) == nil then
									error(name .. ": " .. e.id)
								end
							end
						end
					end
				end
				for faction in def.reputation or {} do
					expect(Factions.exists(faction)).toBe(true)
				end
				if def.after and Quests.get(def.after) == nil then
					error(def.id .. ": " .. def.after)
				end
				for _, site in def.sites or {} do
					local r = Regions.get(site.region)
					if r == nil then
						error(def.id .. ": " .. site.region)
					end
				end
				local placed = def.kind ~= "Pack" and def.kind ~= "Hunters"
				expect(def.text:find("%s", 1, true) ~= nil).toBe(placed)
			end
		end)

		local function situation(over)
			local s = { now = 10000, night = false, score = 0, completed = {}, last = {}, running = {} }
			for k, v in over or {} do
				s[k] = v
			end
			return s
		end

		it("a beginner is not sent to fight, cooldown and repeats hold", function()
			for i = 1, 200 do
				local def = Director.choose(Events.all(), situation(), H.rng(i))
				expect(def.id).toBe("supply_drop")
			end
			expect(Director.choose(Events.all(), situation({ previous = "supply_drop" }), H.rng(1))).toBe(nil)
			expect(Director.choose(Events.all(), situation({ last = { supply_drop = 9900 } }), H.rng(1))).toBe(nil)
			expect(Director.choose(Events.all(), situation({ running = { Drop = true } }), H.rng(1))).toBe(nil)
		end)

		it("everything happens sooner or later to a veteran", function()
			local done = {}
			for _, id in Quests.order() do
				done[id] = 1
			end
			local seen = {}
			local rng = H.rng(3)
			for i = 1, 600 do
				local s = situation({ score = 2000, completed = done, night = i % 2 == 0 })
				seen[Director.choose(Events.all(), s, rng).id] = true
			end
			for _, def in Events.all() do
				if not seen[def.id] then
					error("never " .. def.id)
				end
			end
		end)

		it("the place is neither under the feet nor over the head", function()
			local def = Events.get("lair")
			local spots = {
				{ name = "a", region = "x", tier = 1, x = 50, y = 0, z = 0 },
				{ name = "b", region = "x", tier = 1, x = 300, y = 0, z = 0 },
				{ name = "c", region = "x", tier = 4, x = 0, y = 0, z = 300 },
				{ name = "d", region = "x", tier = 1, x = 2000, y = 0, z = 0 },
			}
			for i = 1, 50 do
				expect(Director.place(def, spots, 0, 0, 0, {}, H.rng(i)).name).toBe("b")
			end
			expect(Director.place(def, spots, 0, 0, 0, { spots[2] }, H.rng(1))).toBe(nil)
			local seen = {}
			for i = 1, 80 do
				seen[Director.place(def, spots, 0, 0, 2000, {}, H.rng(i)).name] = true
			end
			expect(seen.c).toBe(true)
		end)
	end)

	describe("Conversations", function()
		local function scene(over)
			local s = {
				factions = { "Drifters", "Drifters", "Drifters" },
				night = false,
				events = {},
				completed = {},
				rank = 1,
				words = {
					rank = "новичок",
					best = "Бирюк",
					place = "Завод",
					owner = "Заслон",
					team = "Свобода",
					job = "ушли за артефактом",
					where = "Болота",
				},
				heard = {},
			}
			for k, v in over or {} do
				s[k] = v
			end
			return s
		end

		it("every talk is a talk: two or three voices, short lines, known words", function()
			local seen = {}
			for _, talk in Chatter.all() do
				if seen[talk.id] then
					error("twice " .. talk.id)
				end
				seen[talk.id] = true
				local voices = Conversation.voices(talk)
				if #talk.lines < 2 or voices < 2 or voices > 3 then
					error(talk.id)
				end
				for i, line in talk.lines do
					if utf8.len(line.text) > 150 then
						error(talk.id .. " is too long")
					end
					if i > 1 and talk.lines[i - 1].who == line.who then
						error(talk.id .. ": one speaks twice in a row")
					end
					for word in line.text:gmatch("{(%a+)}") do
						if not table.find({ "best", "place", "owner", "rank", "team", "job", "where" }, word) then
							error(talk.id .. ": " .. word)
						end
					end
				end
				if talk.after and Quests.get(talk.after) == nil then
					error(talk.id .. ": " .. talk.after)
				end
			end
			expect(#Chatter.all() >= 30).toBe(true)
		end)

		it("people do not repeat themselves while there is something new", function()
			local s = scene()
			local rng = H.rng(4)
			local fits = 0
			for _, talk in Chatter.all() do
				if Conversation.fits(talk, s) then
					fits += 1
				end
			end
			local seen = {}
			for i = 1, fits do
				local talk = Conversation.choose(Chatter.all(), s, rng)
				expect(seen[talk.id]).toBe(nil)
				seen[talk.id] = true
				s.heard[talk.id] = i
			end
			expect(Conversation.choose(Chatter.all(), s, rng) ~= nil).toBe(true)
		end)

		it("a conversation is recorded as a whole or not at all, and every line has time to sound", function()
			local Recorded = H.module("ReplicatedStorage.Zone.Client.PasserLines")
			local whole = 0
			for _, t in Chatter.all() do
				local spoken = 0
				for _, line in t.lines do
					local clip = Recorded.talk_a[line.text] or Recorded.talk_b[line.text]
					if clip then
						spoken += 1
						expect(Conversation.seconds(line.text, clip) >= clip.to - clip.from).toBe(true)
					end
				end
				if spoken ~= 0 and spoken ~= #t.lines then
					error(t.id .. ": half of it is silent (scripts/audio/voices.py --mute)")
				end
				whole += if spoken > 0 then 1 else 0
			end
			expect(whole > 0).toBe(true)
		end)
		it("two enemies of small talk stay silent, factions have their own", function()
			expect(Conversation.choose(Chatter.all(), scene({ factions = { "Scavengers", "Scavengers" } }), H.rng(1))).toBe(
				nil
			)
			local s = scene({ factions = { "Bulwark", "Bulwark" } })
			local talk = Conversation.choose(Chatter.all(), s, H.rng(1))
			expect(table.find(talk.factions, "Bulwark") ~= nil).toBe(true)
			expect(Conversation.cast(talk, s)[2]).toBe(2)
		end)

		it("names go into the text and nothing is left in braces", function()
			for _, talk in Chatter.all() do
				for _, line in talk.lines do
					expect(Conversation.fill(line.text, scene().words):find("[{}]")).toBe(nil)
				end
			end
		end)
	end)

	describe("Errands", function()
		local Errands = H.module("ServerStorage.ZoneServer.Core.Errands")
		local Jobs = H.module("ServerStorage.ZoneServer.Data.Jobs")
		local Regions = H.module("ServerStorage.ZoneServer.Data.Regions")
		local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
		local DAY = { hour = 12, emission = "Calm" }

		local function nobody()
			return false
		end

		-- Мир, где все отряды людей стоят у своих торговцев и готовы выйти.
		local function market(seed)
			local available, markets = {}, {}
			for id in Regions.all() do
				available[id] = true
			end
			for _, id in { "drifters_camp", "freedom_camp", "crossroads_hub", "zaton" } do
				markets[id] = { "Drifters" }
			end
			local w = ALife.new(available, H.rng(seed), markets)
			for _, sq in w.squads do
				sq.state = "Patrol"
			end
			return w
		end

		-- Довести дело до конца без чужих стычек.
		local function finish(w, e, spared)
			for _ = 1, 4000 do
				for _, sq in w.squads do
					sq.lull = 100
				end
				ALife.step(w, 1, DAY)
				local result = Errands.step(w, e, 1, spared or nobody)
				if result and result ~= "Worked" then
					return result
				end
			end
			return nil
		end

		it("only squads in force are sent, to a place they can reach", function()
			for seed = 1, 30 do
				local w = market(seed)
				local e = Errands.pick(w, nil, nobody)
				local sq = w.squads[e.squad]
				expect(Jobs.Teams[sq.def.faction]).toBe(true)
				expect(w.graph[e.to].tier <= sq.def.maxTier).toBe(true)
				expect(e.kind ~= "Escort" or sq.size >= 2).toBe(true)
				expect(e.from ~= e.to).toBe(true)
			end
			local w = market(1)
			for _, sq in w.squads do
				sq.supplies = 0
			end
			expect(Errands.pick(w, nil, nobody)).toBe(nil)
		end)

		it("an artifact is carried back to where it was ordered", function()
			local w = market(3)
			local e = Errands.pick(w, nil, nobody, "Fetch")
			expect(finish(w, e)).toBe("Done")
			expect(w.squads[e.squad].region).toBe(e.from)
			expect(w.squads[e.squad].order).toBe(nil)
		end)

		it("a cleared lair is empty until the next emission", function()
			local w = market(5)
			local e = Errands.pick(w, nil, nobody, "Clear")
			expect(finish(w, e)).toBe("Done")
			expect(w.squads[e.target].size).toBe(0)
			for _ = 1, 3000 do
				ALife.step(w, 1, DAY)
			end
			expect(w.squads[e.target].size).toBe(0)
		end)

		it("beasts the player needs are left alone, even if asked for later", function()
			local w = market(5)
			local function all()
				return true
			end
			expect(Errands.pick(w, nil, all, "Clear")).toBe(nil)
			local e = Errands.pick(w, nil, nobody, "Clear")
			local den = w.squads[e.target]
			local before = den.size
			expect(finish(w, e, all)).toBe("Done")
			expect(den.size).toBe(before)
		end)

		it("a dead squad is lost, war comes first, and nobody walks forever", function()
			local w = market(7)
			local e = Errands.pick(w, nil, nobody, "Fetch")
			local sq = w.squads[e.squad]
			Errands.step(w, e, 1, nobody)
			sq.order = "radar_or_so"
			expect(Errands.step(w, e, 1, nobody)).toBe("Dropped")
			expect(sq.order).toBe("radar_or_so") -- приказ войны не тронут
			sq.order = nil
			expect(Errands.step(w, e, 1e6, nobody)).toBe("Dropped")
			expect(sq.order).toBe(nil)
			ALife.lose(sq, sq.size)
			expect(Errands.step(w, e, 1, nobody)).toBe("Lost")
		end)

		it("every word is filled, every artifact exists", function()
			local words = { team = "А", from = "Б", where = "В" }
			for _, def in Jobs.defs do
				for _, text in { def.start, def.done, def.lost } do
					expect(Jobs.fill(text, words):find("[{}]")).toBe(nil)
				end
			end
			expect(Jobs.fill(Jobs.ScholarLost .. Jobs.Kept .. Jobs.Thanks, words):find("[{}]")).toBe(nil)
			for _, id in Jobs.Artifacts do
				expect(Items.get(id).category).toBe("Artifact")
			end
		end)
	end)

	describe("Speech", function()
		it("a person finishes the phrase, small talk is dropped meanwhile", function()
			local mouth = Speech.new()
			expect(Speech.reserve(mouth, 10, "one", 4, false)).toBe(0)
			expect(Speech.reserve(mouth, 12, "two", 4, false)).toBe(nil)
			expect(Speech.talking(mouth, 13.9)).toBe(true)
			expect(Speech.reserve(mouth, 14, "two", 4, false)).toBe(0)
		end)
		it("an important phrase waits for its turn, the same one is not repeated", function()
			local mouth = Speech.new()
			Speech.reserve(mouth, 0, "one", 4, false)
			expect(Speech.reserve(mouth, 2, "one", 4, true)).toBe(nil)
			local wait = Speech.reserve(mouth, 2, "two", 4, true)
			expect(wait > 2).toBe(true)
			expect(Speech.talking(mouth, 7)).toBe(true)
		end)
	end)
end
