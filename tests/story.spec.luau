--!nocheck
-- Сюжет проходится от начала до каждой концовки, развилка взаимоисключающая.
return function(H)
	local QL = H.module("ServerStorage.ZoneServer.Core.QuestLogic")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local Endings = H.module("ServerStorage.ZoneServer.Data.Endings")
	local Profile = H.module("ServerStorage.ZoneServer.Core.Profile")
	local describe, it, expect = H.describe, H.it, H.expect

	local function plenty()
		return 99
	end

	local function complete(log, id)
		local def = Quests.get(id)
		local ok, reason = QL.accept(log, def, {}, 0)
		if not ok then
			error(id .. ": " .. tostring(reason))
		end
		for _, o in def.objectives do
			QL.record(log, Quests.get, o.kind, { o.target }, o.count)
		end
		expect(QL.isComplete(def, log.active[id], plenty)).toBe(true)
		QL.finish(log, def)
	end

	local TRUNK = {
		"story_01_first_steps",
		"story_01b_talk_wolf",
		"wolf_motor_pool",
		"story_02_depot",
		"story_03_first_artifact",
		"story_05_signal",
		"main_convoy",
		"story_06_dispatch_log",
		"story_07_forest_beacon",
		"main_struck",
		"side_kolos_pioneer",
		"main_lake",
		"story_08_decoder",
		"main_witness",
		"main_doctor",
		"side_radar_burner",
		"story_09_depth",
	}
	local PATHS = {
		tuned = { "story_10_researchers", "story_11_tuned" },
		silence = { "story_10_garrison", "story_11_silence" },
		open_air = { "story_10_drifters", "story_11_open_air" },
	}

	-- ветки сходятся: дальше все идут одной дорогой
	local LAST = { "main_polissya", "side_reactor_heart", "side_control_room", "main_refusal" }

	describe("Finale", function()
		local Finale = H.module("ServerStorage.ZoneServer.Core.Finale")
		local Lines = H.module("ServerStorage.ZoneServer.Data.FinaleLines")
		local def = Quests.get(Finale.Quest)

		it("goes from the battle to the portal, the capsules and the end", function()
			local log = QL.newLog()
			expect(Finale.stage(log, def)).toBe(nil)
			log.completed.side_control_room = 1
			expect((QL.accept(log, def, {}, 0))).toBe(true)
			expect(Finale.stage(log, def)).toBe("Battle")
			-- капсулы и портал раньше боя не засчитываются
			QL.record(log, Quests.get, "Event", { Finale.Capsules }, 1)
			QL.record(log, Quests.get, "Event", { Finale.Portal }, 1)
			local stage, done, total = Finale.stage(log, def)
			expect(stage).toBe("Battle")
			expect(done).toBe(0)
			expect(total).toBe(def.objectives[1].count)
			QL.record(log, Quests.get, "Event", { Finale.Battle }, total)
			expect(Finale.stage(log, def)).toBe("Portal")
			QL.record(log, Quests.get, "Event", { Finale.Portal }, 1)
			QL.record(log, Quests.get, "Event", { Finale.Capsules }, 3)
			stage, done, total = Finale.stage(log, def)
			expect(stage).toBe("Capsules")
			expect(done).toBe(3)
			expect(total).toBe(7)
			-- сохранение посреди капсул продолжается с того же счёта
			local again = QL.sanitize(log, Quests.get)
			expect(select(2, Finale.stage(again, def))).toBe(3)
			QL.record(log, Quests.get, "Event", { Finale.Capsules }, 4)
			expect(Finale.stage(log, def)).toBe("Done")
		end)

		it("portals go round in a circle", function()
			local seen, at = {}, 1
			for _ = 1, 12 do
				seen[at] = true
				at = Finale.exit(at, 12)
			end
			expect(at).toBe(1)
			expect(#seen).toBe(12)
		end)

		it("fighters come out near the player but not on top", function()
			local V = H.Vector3.new
			local gates = { V(5, 0, 0), V(50, 0, 0), V(60, 0, 0), V(70, 0, 0), V(80, 0, 0), V(400, 0, 0) }
			for i = 0, 10 do
				local index = Finale.gate(gates, V(0, 0, 0), 30, i / 10)
				expect(index >= 2 and index <= 5).toBe(true)
			end
			expect(Finale.gate({ V(1, 0, 0) }, V(0, 0, 0), 30, 0)).toBe(nil)
		end)

		it("prefers a portal on the player's own level", function()
			local V = H.Vector3.new
			local gates = {
				V(40, 0, 0),
				V(45, 0, 0),
				V(50, 0, 0),
				V(55, 0, 0),
				V(90, 50, 0),
				V(100, 50, 0),
				V(110, 50, 0),
				V(120, 50, 0),
			}
			for i = 0, 7 do
				expect((Finale.gate(gates, V(0, 50, 0), 34, i / 10, 170) or 0) >= 5).toBe(true)
				expect((Finale.gate(gates, V(0, 0, 0), 34, i / 10, 170) or 9) <= 4).toBe(true)
			end
			-- один из четырёх приходит снизу, а без порталов на крыше все
			expect((Finale.gate(gates, V(0, 50, 0), 34, 0.8, 170) or 9) <= 4).toBe(true)
			expect((Finale.gate(gates, V(0, 200, 0), 34, 0, 170))).toBe(5)
		end)

		it("goes through every sector of the station", function()
			local phases = H.module("ReplicatedStorage.Zone.Shared.Config").Finale.Phases
			local total = 0
			for i, p in phases do
				local index, before = Finale.phase(phases, total)
				expect(index).toBe(i)
				expect(before).toBe(total)
				total += p.count
				expect((Finale.phase(phases, total - 1))).toBe(i)
				expect(Lines.phases[i] ~= nil).toBe(true)
				expect((Lines.allies[i] ~= nil) == (p.allies > 0)).toBe(true)
			end
			expect(#Lines.phases).toBe(#phases)
			expect(total).toBe(def.objectives[1].count)
			expect((Finale.phase(phases, total))).toBe(#phases)
		end)

		it("sends fewer at once after every fall in the sector", function()
			local config = H.module("ReplicatedStorage.Zone.Shared.Config").Finale
			for _, p in config.Phases do
				expect(Finale.foes(p, 0, config.FewestFoes)).toBe(p.foes)
				expect(Finale.foes(p, 1, config.FewestFoes)).toBe(p.foes - 1)
				expect(Finale.foes(p, 99, config.FewestFoes)).toBe(config.FewestFoes)
			end
			expect(Finale.foes({ count = 3, foes = 1, exo = 1, allies = 0 }, 4, 2)).toBe(1)
		end)

		it("knows an ally on the roof from one under it", function()
			local V = H.Vector3.new
			expect(Finale.beside(V(20, 78, 0), V(0, 81, 0), 75)).toBe(true)
			expect(Finale.beside(V(0, 31, 0), V(0, 81, 0), 75)).toBe(false)
			expect(Finale.beside(V(90, 81, 0), V(0, 81, 0), 75)).toBe(false)
		end)

		it("keeps the share of an old battle", function()
			for before, after in { [0] = 0, [5] = 20, [20] = 80 } do
				local raw: any = Profile.new(0)
				raw.version = 7
				raw.quests.active.main_refusal = { id = "main_refusal", progress = { before, 0, 0 }, acceptedAt = 0 }
				local p = Profile.sanitize(raw, Quests.get, 1)
				expect(p.quests.active.main_refusal.progress[1]).toBe(after)
				expect((Finale.stage(p.quests, def))).toBe(if before == 20 then "Portal" else "Battle")
			end
		end)

		it("has every spoken line recorded under the exact text", function()
			local radio = H.module("ReplicatedStorage.Zone.Client.VoiceLines").talk.radio
			local spoken, waiting = 0, 0
			local function heard(text)
				if string.find(text, "«", 1, true) == nil then
					return -- слова игры, их никто не говорит
				end
				if H.silent.radio[text] then
					waiting += 1
					return
				end
				local clip = radio[text]
				if clip == nil or clip.to <= clip.from then
					error("no voice (scripts/audio/voices.py --radio): " .. text)
				end
				spoken += 1
			end
			for _, value in Lines do
				if type(value) == "string" then
					heard(value)
				else
					for _, text in value do
						heard(text)
					end
				end
			end
			expect(spoken).toBe(25)
			expect(waiting).toBe(3)
		end)

		it("has a line for every capsule but the last and an ending", function()
			expect(#Lines.capsules).toBe(def.objectives[3].count - 1)
			for fallen in Lines.battle do
				expect(fallen < def.objectives[1].count).toBe(true)
			end
			expect(Endings.get("refusal") ~= nil).toBe(true)
			expect(def.auto).toBe(true)
			local p = Profile.new(0)
			p.ending = "refusal"
			expect(Profile.sanitize(p, Quests.get, 1).ending).toBe("refusal")
		end)

		it("is over for good after the refusal, but not in the slot kept before it", function()
			local p = Profile.new(0)
			expect(Finale.over(p.quests)).toBe(false)
			p.quests.active.main_refusal = { id = "main_refusal", progress = { 80, 1, 7 }, acceptedAt = 0 }
			p.ending = "refusal"
			p.saves = {
				finale = {
					at = 4,
					data = { version = p.version, ending = "refusal", quests = { completed = {}, active = {} } },
				},
			}
			local after = Profile.sanitize(p, Quests.get, 1)
			expect(Finale.over(after.quests)).toBe(true)
			expect(after.quests.active.main_refusal).toBe(nil)
			local again = Profile.open(after.saves.finale, Quests.get, 1)
			expect(again.ending).toBe(nil)
			expect(Finale.over(again.quests)).toBe(false)
			-- остальные концовки оставляют О-Сознание на месте
			local other = Profile.new(0)
			other.ending = "joined"
			expect(Finale.over(Profile.sanitize(other, Quests.get, 1).quests)).toBe(false)
		end)
	end)

	describe("Wish", function()
		local Wish = H.module("ServerStorage.ZoneServer.Core.Wish")
		local Karma = H.module("ServerStorage.ZoneServer.Core.Karma")
		local Leaders = H.module("ServerStorage.ZoneServer.Data.Leaders")

		it("is judged from the top: leaders, money, then deeds", function()
			for _, case in
				{
					{ 0, 0, 0, "power" },
					{ 0, 90000, 900, "power" },
					{ 1, 25000, 900, "wealth" },
					{ 2, 25000, -900, "wealth" },
					{ 2, 24999, Karma.Excellent, "clean" },
					{ 1, 0, Karma.Excellent - 1, "immortality" },
					{ 1, 0, 0, "immortality" },
					{ 1, 0, Karma.VeryBad + 1, "immortality" },
					{ 1, 0, Karma.VeryBad, "mankind" },
					{ 2, 0, Karma.Terrible, "mankind" },
				}
			do
				expect(Wish.grant(case[1], case[2], case[3])).toBe(case[4])
				expect(Endings.get(case[4]) ~= nil).toBe(true)
			end
			expect(Karma.name(Karma.VeryBad)).toBe("очень плохо")
			expect(Karma.name(Karma.VeryBad + 1)).toBe("плохо")
			expect(Karma.name(499)).toBe("очень хорошо")
		end)

		it("counts the leaders and keeps the dead ones in the save", function()
			expect(Leaders.alive(nil)).toBe(2)
			expect(Leaders.alive({ giver_lukash = true })).toBe(1)
			expect(Leaders.alive({ giver_lukash = true, giver_voronin = true })).toBe(0)
			local p = Profile.new(0)
			expect(Profile.sanitize(p, Quests.get, 1).fallen).toBe(nil)
			p.fallen = { giver_voronin = true, giver_doctor = true, giver_lukash = "yes" }
			local kept = Profile.sanitize(p, Quests.get, 1).fallen
			expect(kept.giver_voronin).toBe(true)
			expect(kept.giver_doctor).toBe(nil)
			expect(kept.giver_lukash).toBe(nil)
		end)

		it("a leader can only die after everything he gives or takes is closed by one quest", function()
			local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
			for _, def in Leaders.all() do
				expect(Npcs.get(def.archetype) ~= nil).toBe(true)
				for id, q in Quests.all() do
					if (q.giver == def.id or q.receiver == def.id) and id ~= def.quest then
						error(def.name .. " is still needed by " .. id)
					end
				end
			end
		end)

		it("every ending is kept by the save and has a scene of its own", function()
			local Scenes = H.module("ReplicatedStorage.Zone.Client.EndingLines")
			for id in Endings.all() do
				local p = Profile.new(0)
				p.ending = id
				expect(Profile.sanitize(p, Quests.get, 1).ending).toBe(id)
				local s = Scenes[id]
				if s == nil then
					error("no scene for " .. id)
				end
				local at = 0
				for _, line in s.lines do
					expect(line.from >= at and line.to > line.from).toBe(true)
					at = line.to
				end
				expect(at < s.dark and s.dark < s.title and s.title < s.finish).toBe(true)
			end
		end)
	end)

	describe("Story", function()
		for ending, path in PATHS do
			it("decides the signal " .. ending .. ", closes the others and goes on", function()
				local log = QL.newLog()
				for _, id in TRUNK do
					complete(log, id)
				end
				for _, id in path do
					complete(log, id)
				end
				expect(Quests.get(path[2]).signal).toBe(ending)
				for other, p in PATHS do
					if other ~= ending then
						for _, id in p do
							expect((QL.isAvailable(log, Quests.get(id), {}))).toBe(false)
						end
					end
				end
				for _, id in LAST do
					complete(log, id)
				end
				expect(table.concat(QL.earnedKeys(log, Quests.all()), ","):find("key_decoder", 1, true) ~= nil).toBe(
					true
				)
			end)
		end

		it("the main line is numbered in the order it is played", function()
			for i, id in TRUNK do
				expect(Quests.step(id)).toBe(i)
			end
			for _, path in PATHS do
				expect(Quests.step(path[1])).toBe(#TRUNK + 1)
				expect(Quests.step(path[2])).toBe(#TRUNK + 2)
			end
			for i, id in LAST do
				expect(Quests.step(id)).toBe(#TRUNK + 2 + i)
			end
			expect(Quests.step("side_scout_pda")).toBe(nil)
		end)

		it("a save from after the old ending goes on, errands done early stay done", function()
			local raw = Profile.new(0)
			raw.ending = "silence"
			for _, id in TRUNK do
				raw.quests.completed[id] = 1
			end
			for _, id in { "story_10_garrison", "story_11_silence", "side_reactor_heart" } do
				raw.quests.completed[id] = 1
			end
			local p = Profile.sanitize(raw, Quests.get, 1)
			expect(p.ending).toBe(nil)
			expect((QL.isAvailable(p.quests, Quests.get("side_control_room"), {}))).toBe(true)
			expect((QL.isAvailable(p.quests, Quests.get("main_polissya"), {}))).toBe(true)
			-- Монолит осмотрен раньше сюжета: ничего посреди главы не засчитано
			local early =
				QL.sanitize({ completed = { story_05_signal = 1, side_reactor_heart = 1 }, active = {} }, Quests.get)
			expect(early.completed.main_polissya).toBe(nil)
			expect((QL.isAvailable(early, Quests.get("main_polissya"), {}))).toBe(false)
		end)

		it("a save made before the reactor and the console got lower levels can still be finished", function()
			for id, steps in
				{
					side_reactor_heart = { "read_liquidator_log", "see_monolith_source" },
					side_control_room = { "find_eighth_capsule", "wake_console_line", "confront_control_core" },
				}
			do
				-- раньше в обоих заданиях было по две цели, и обе выполнены, но не сданы
				local log = QL.sanitize({ completed = {}, active = { [id] = { progress = { 1, 1 } } } }, Quests.get)
				local def = Quests.get(id)
				local function countOf()
					return 0
				end
				expect(QL.isComplete(def, log.active[id], countOf)).toBe(false)
				for _, step in steps do
					QL.record(log, Quests.get, "Interact", { step }, 1)
				end
				expect(QL.isComplete(def, log.active[id], countOf)).toBe(true)
			end
		end)

		it("a save from the middle of the story keeps its place when quests are inserted before it", function()
			local function load(completed, active)
				local raw = { completed = {}, active = {} }
				for _, id in completed do
					raw.completed[id] = 1
				end
				for _, id in active or {} do
					raw.active[id] = { progress = {}, acceptedAt = 0 }
				end
				return QL.sanitize(raw, Quests.get)
			end
			local early = {
				"story_01_first_steps",
				"story_01b_talk_wolf",
				"wolf_motor_pool",
				"story_02_depot",
				"story_03_first_artifact",
			}
			-- до вставленных заданий ничего не засчитано, даже если бывшее поручение уже сделано
			local log = load({ early[1], early[3], early[4], "side_kolos_pioneer" })
			expect(log.completed.story_01b_talk_wolf).toBe(1) -- catchUp для старых сохранений
			expect(log.completed.main_struck).toBe(nil)
			expect(log.completed.main_convoy).toBe(nil)
			-- взятое задание остаётся взятым, пропущенное перед ним засчитано (включая старый story_04_the_storm)
			log = load(
				{ early[1], early[2], early[3], early[4], early[5], "story_04_the_storm", "story_05_signal" },
				{ "story_06_dispatch_log" }
			)
			expect(log.completed.story_04_the_storm).toBe(nil) -- удалённый квест бури не мешает старому сохранению
			expect(log.completed.main_convoy).toBe(1)
			expect(log.completed.main_struck).toBe(nil)
			expect(log.active.story_06_dispatch_log ~= nil).toBe(true)
			-- маяк сдан, к Вельцу ещё не ходил: дальше идёт новая глава
			log = load({ "story_06_dispatch_log", "story_07_forest_beacon" })
			expect((QL.isAvailable(log, Quests.get("main_struck"), {}))).toBe(true)
			expect((QL.isAvailable(log, Quests.get("story_08_decoder"), {}))).toBe(false)
			-- прошёл дальше: ничего не возвращается
			log = load({ "story_06_dispatch_log", "story_07_forest_beacon", "story_08_decoder" }, { "story_09_depth" })
			expect(log.completed.main_struck).toBe(1)
			expect(log.completed.side_kolos_pioneer).toBe(1)
			expect((QL.isAvailable(log, Quests.get("main_struck"), {}))).toBe(false)
			-- «Глубина» уже взята: вся вторая глава засчитана, поля у станции погашены
			for _, id in { "main_lake", "main_witness", "main_doctor", "side_radar_burner" } do
				expect(log.completed[id]).toBe(1)
			end
			expect(QL.did(log, Quests.all(), "Interact", "cut_radar_feeder")).toBe(true)
			-- декодер взят, но не сдан: новые шаги впереди, озеро позади
			log = load({ "story_07_forest_beacon" }, { "story_08_decoder" })
			expect(log.completed.main_lake).toBe(1)
			expect(log.completed.main_witness).toBe(nil)
			expect(#log.active.story_08_decoder.progress).toBe(3)
			-- «Выжигатель» взят ещё как поручение: он остаётся взятым, а глава идёт своим чередом
			log = load({ "story_07_forest_beacon", "side_radar_group" }, { "side_radar_burner" })
			expect(log.active.side_radar_burner ~= nil).toBe(true)
			expect(log.completed.main_doctor).toBe(nil)
			-- проходящий новую игру ничего не получает даром
			log = load({ early[1], early[2], early[3], early[4], early[5], "story_05_signal" }, { "main_convoy" })
			expect(log.completed.main_convoy).toBe(nil)
		end)

		it("an objective in order waits for the ones before it", function()
			local log = QL.newLog()
			local def = Quests.get("main_convoy")
			log.completed.story_05_signal = 1
			QL.accept(log, def, {}, 0)
			QL.record(log, Quests.get, "Event", { "Clear:convoy_raid" })
			expect(log.active.main_convoy.progress[3]).toBe(0)
			QL.record(log, Quests.get, "Interact", { "take_convoy_recorder" })
			QL.record(log, Quests.get, "Interact", { "find_staff_truck" })
			QL.record(log, Quests.get, "Event", { "Clear:convoy_raid" })
			expect(QL.isComplete(def, log.active.main_convoy, plenty)).toBe(true)
		end)

		it("general reputation counts deeds, not factions", function()
			local Karma = H.module("ServerStorage.ZoneServer.Core.Karma")
			local Deeds = H.module("ServerStorage.ZoneServer.Data.Deeds")
			local main, all = 0, 0
			for id, value in Deeds do
				local q = Quests.get(id)
				if q == nil then
					error("deed without quest: " .. id)
				end
				all += value
				main += if q.story then value else 0
			end
			expect(main < Karma.Excellent).toBe(true)
			expect(all > Karma.Excellent).toBe(true)
			expect(Karma.name(0)).toBe("нейтрально")
			expect(Karma.name(Karma.Excellent)).toBe("отлично")
			expect(Karma.name(Karma.Terrible)).toBe("ужасно")
			expect(Karma.kill("Hostile")).toBe(0)
			expect(Karma.kill("Neutral") < 0).toBe(true)
			-- старое сохранение получает её за сделанное, новое хранит своё число
			local p = Profile.new(0)
			p.karma = nil
			p.quests.completed.side_works_aid = 1
			expect(Profile.sanitize(p, Quests.get, 1).karma).toBe(Deeds.side_works_aid)
			p.karma = -300
			expect(Profile.sanitize(p, Quests.get, 1).karma).toBe(-300)
		end)

		it("accepting one side locks the rest before completion", function()
			local log = QL.newLog()
			for _, id in TRUNK do
				complete(log, id)
			end
			expect((QL.accept(log, Quests.get("story_10_garrison"), {}, 0))).toBe(true)
			expect((QL.isAvailable(log, Quests.get("story_10_drifters"), {}))).toBe(false)
			expect((QL.abandon(log, Quests.get("story_10_garrison")))).toBe(false)
		end)

		it("every fate of the signal has a quest and every excluded quest exists", function()
			local used = {}
			for id, q in Quests.all() do
				if q.signal then
					expect(Endings.signal(q.signal) ~= nil).toBe(true)
					used[q.signal] = true
				end
				for _, other in q.excludes or {} do
					if Quests.get(other) == nil or other == id then
						error("bad exclude in " .. id)
					end
				end
			end
			for id in Endings.signals() do
				expect(used[id]).toBe(true)
			end
		end)

		local p0 = Profile.new(0)
		it("detects a profile from a newer build and migrates the old one", function()
			local p = Profile.new(0)
			expect(Profile.isNewer(p)).toBe(false)
			p.version += 1
			expect(Profile.isNewer(p)).toBe(true)
			expect(Profile.isNewer(nil)).toBe(false)
			expect(Profile.sanitize({ version = 1, playTime = 7 }, Quests.get, 1).playTime).toBe(7)
		end)

		it("every older version loads without losses", function()
			for version = 1, p0.version - 1 do
				local raw: any = Profile.new(0)
				raw.version = version
				raw.points = nil
				raw.inventory.money = 1234
				raw.quests.completed.story_01_first_steps = 1
				raw.kills = { rookie_stalker = 2, rookie_drifter = 1 }
				local count = 0
				for _ in raw.inventory.items do
					count += 1
				end
				local p = Profile.sanitize(raw, Quests.get, 1)
				expect(p.version).toBe(p0.version)
				expect(p.inventory.money).toBe(1234)
				expect(p.kills.rookie_drifter).toBe(3)
				for _ in p.inventory.items do
					count -= 1
				end
				expect(count).toBe(0)
				expect(p.inventory.equipment.Secondary ~= nil).toBe(true)
			end
		end)

		it("squads survive a save, junk does not", function()
			local p = Profile.new(0)
			p.alife = { drifters_a = { size = 1, region = "swamps", progress = 0, timer = 5 } }
			local again = Profile.sanitize(p, Quests.get, 1)
			expect(again.alife.drifters_a.size).toBe(1)
			p.ending = "nope"
			p.alife = 5
			again = Profile.sanitize(p, Quests.get, 1)
			expect(again.ending).toBe(nil)
			expect(again.alife).toBe(nil)
		end)

		it("a hunt for the extinct is counted, a trophy is not", function()
			local log = QL.newLog()
			QL.accept(log, Quests.get("story_01_first_steps"), {}, 0)
			local def = Quests.get("story_01_first_steps")
			QL.record(log, Quests.get, "Kill", { "mut_gnawer" }, 1)
			local function none()
				return 0
			end
			local list = QL.quarry(log, Quests.get, none)
			expect(#list).toBe(1)
			expect(list[1].left).toBe(2)
			expect(list[1].trophy).toBe(false)
			QL.credit(log, def, list[1].index, 2)
			expect(QL.isComplete(def, log.active[def.id], none)).toBe(true)
			expect(#QL.quarry(log, Quests.get, none)).toBe(0)
			log.active.side_tusker_hunt = { id = "side_tusker_hunt", progress = { 1 }, acceptedAt = 0 }
			local tusk = QL.quarry(log, Quests.get, none)
			expect(#tusk).toBe(1)
			expect(tusk[1].target).toBe("mut_tusker")
			expect(tusk[1].trophy).toBe(true)
		end)

		it("a save slot survives cleaning and opens again and again", function()
			local p = Profile.new(0)
			p.inventory.money = 500
			p.nests = { rail_dogs_01 = 2, junk = "x" }
			p.boxes = { box = 90.7 }
			p.anomalyTurn = 4
			p.stashes =
				{ rail_stash_bridge = "known", vil_stash_stove01 = "taken", nowhere = "known", swamp_stash_boat = 1 }
			local frozen = Profile.sanitize(p, Quests.get, 1)
			p.inventory.money = 3
			p.saves = {
				manual2 = { at = 10, place = "Свалка", pos = { 1, 2, 3 }, hour = 5, data = frozen },
				auto = { at = "soon", data = frozen },
				other = { at = 1, data = frozen },
			}
			local again = Profile.sanitize(p, Quests.get, 1)
			expect(again.inventory.money).toBe(3)
			expect(again.nests.rail_dogs_01).toBe(2)
			expect(again.nests.junk).toBe(nil)
			expect(again.boxes.box).toBe(90)
			expect(again.anomalyTurn).toBe(4)
			expect(again.stashes.rail_stash_bridge).toBe("known")
			expect(again.stashes.vil_stash_stove01).toBe("taken")
			expect(again.stashes.nowhere).toBe(nil)
			expect(again.stashes.swamp_stash_boat).toBe(nil)
			expect(again.saves.auto).toBe(nil)
			expect(again.saves.other).toBe(nil)
			expect(again.saves.manual2.pos[3]).toBe(3)
			for _ = 1, 2 do
				local back = Profile.open(again.saves.manual2, Quests.get, 1)
				expect(back.inventory.money).toBe(500)
				expect(back.nests.rail_dogs_01).toBe(2)
				expect(back.saves).toBe(nil)
				back.inventory.money = 0 -- загруженная игра слепок не портит
			end
			p.saves.manual2.pos = { 1, 0 / 0, 3 }
			expect(Profile.sanitize(p, Quests.get, 1).saves.manual2.pos).toBe(nil)
			-- прежняя единственная ячейка становится первой
			p.version = 5
			p.saves = { manual = { at = 4, data = frozen } }
			expect(Profile.sanitize(p, Quests.get, 1).saves.manual1.at).toBe(4)
		end)
	end)
end
