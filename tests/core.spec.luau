--!nocheck
return function(H)
	local Survival = H.module("ServerStorage.ZoneServer.Core.Survival")
	local Inv = H.module("ServerStorage.ZoneServer.Core.Inventory")
	local Combat = H.module("ServerStorage.ZoneServer.Core.Combat")
	local Economy = H.module("ServerStorage.ZoneServer.Core.Economy")
	local Loot = H.module("ServerStorage.ZoneServer.Core.Loot")
	local Rep = H.module("ServerStorage.ZoneServer.Core.Reputation")
	local QL = H.module("ServerStorage.ZoneServer.Core.QuestLogic")
	local Profile = H.module("ServerStorage.ZoneServer.Core.Profile")
	local Difficulty = H.module("ReplicatedStorage.Zone.Shared.Difficulty")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local describe, it, expect = H.describe, H.it, H.expect

	local function ctx(over)
		local c = {
			sprinting = false,
			moving = false,
			staminaIdleTime = 10,
			environmentRadiation = 0,
			radiationProtection = 0,
			artifacts = Inv.artifactEffects(Inv.new(0)),
			safeHeal = 0,
			safeRadClear = 0,
		}
		for k, v in over or {} do
			c[k] = v
		end
		return c
	end

	describe("Survival", function()
		it("food and water decay; starvation hurts", function()
			local s = Survival.newStats()
			s.food, s.water = 0, 50
			local r = Survival.tick(s, 10, ctx())
			expect(r.damage.Starvation).toBeNear(Config.Survival.StarvationDamagePerSecond * 10, 1e-6)
			expect(s.water < 50).toBeTruthy()
			expect(Survival.dominantCause(r)).toBe("Starvation")
		end)

		it("sprint drains stamina, rest regenerates", function()
			local s = Survival.newStats()
			Survival.tick(s, 2, ctx({ sprinting = true, moving = true }))
			expect(s.stamina).toBeNear(100 - 24, 1e-6)
			Survival.tick(s, 1, ctx({ staminaIdleTime = 0 }))
			expect(s.stamina).toBeNear(76, 1e-6) -- задержка регенерации
			Survival.tick(s, 1, ctx())
			expect(s.stamina).toBeNear(76 + Config.Survival.StaminaRegenPerSecond, 1e-6)
		end)

		it("radiation accumulates with protection and damages above threshold", function()
			local s = Survival.newStats()
			Survival.tick(s, 10, ctx({ environmentRadiation = 20, radiationProtection = 0.5 }))
			expect(s.radiation).toBeNear((10 - Config.Survival.RadiationDecayPerSecond) * 10, 1e-6)
			s.radiation = 1000
			local r = Survival.tick(s, 1, ctx())
			expect(r.damage.Radiation).toBeGreaterThan(3)
		end)

		it("worn artifacts stop natural decay until something absorbs their radiation", function()
			local function worn(rad)
				local s = Survival.newStats()
				s.radiation = 50
				local art = table.clone(ctx().artifacts)
				art.radiationPerSecond = rad
				Survival.tick(s, 10, ctx({ artifacts = art }))
				return s.radiation
			end
			expect(worn(0.3)).toBeNear(53, 1e-6)
			expect(worn(0)).toBeNear(50 - 10 * Config.Survival.RadiationDecayPerSecond, 1e-6)
			expect(worn(-0.1)).toBeNear(50 - 10 * (Config.Survival.RadiationDecayPerSecond + 0.1), 1e-6)
		end)

		it("bleeding damages and decays; consumables stop it", function()
			local s = Survival.newStats()
			s.bleeding = 4
			local r = Survival.tick(s, 1, ctx())
			expect(r.damage.Bleeding).toBeNear(4 * Config.Survival.BleedDamagePerPointPerSecond, 1e-6)
			Survival.applyConsumable(s, Items.get("med_bandage").consumable)
			expect(s.bleeding).toBe(0)
		end)

		it("health never drops below zero, regen when fed", function()
			local s = Survival.newStats()
			s.health = 50
			s.food, s.water = 90, 90
			Survival.tick(s, 10, ctx())
			expect(s.health).toBeNear(50 + Config.Survival.HealthRegenPerSecond * 10, 1e-6)
			Survival.applyDamage(s, 1000)
			expect(s.health).toBe(0)
		end)

		it("fall damage threshold", function()
			expect(Survival.fallDamage(30)).toBe(0)
			expect(Survival.fallDamage(-85)).toBeGreaterThan(30)
		end)
	end)

	describe("Alarm", function()
		local Alarm = H.module("ServerStorage.ZoneServer.Core.Alarm")
		it("mates join one by one, the nearest first", function()
			local delays = Alarm.queue({ 40, 10, 25 }, { first = 1, min = 2, max = 4 }, function()
				return 0.5
			end)
			expect(delays[2]).toBe(4)
			expect(delays[3]).toBe(7)
			expect(delays[1]).toBe(10)
			expect(#Alarm.queue({}, { first = 1, min = 2, max = 4 }, function()
				return 0
			end)).toBe(0)
		end)
		it("an old alarm does not hold anyone back", function()
			expect(Alarm.stale(nil, 100, 25)).toBe(true)
			expect(Alarm.stale(104, 100, 25)).toBe(false)
			expect(Alarm.stale(90, 100, 25)).toBe(false)
			expect(Alarm.stale(70, 100, 25)).toBe(true)
		end)
	end)

	describe("Combat", function()
		it("less than one point of health left is a kill", function()
			expect(Combat.remaining(110, 109.6)).toBe(0)
			expect(Combat.remaining(110, 200)).toBe(0)
			expect(Combat.remaining(110, 109)).toBe(1)
			expect(Combat.remaining(110, 10)).toBe(100)
		end)
		it("a ground slam fades with distance and misses whoever is in the air", function()
			expect(Combat.slamDamage(45, 3, 15, true)).toBe(45)
			expect(math.abs(Combat.slamDamage(45, 15, 15, true) - 18) < 0.01).toBe(true)
			expect(Combat.slamDamage(45, 15.1, 15, true)).toBe(0)
			expect(Combat.slamDamage(45, 3, 15, false)).toBe(0)
		end)

		it("a shot is head or body depending on spread", function()
			expect(Combat.aimedZone(0.3, true)).toBe("Head")
			expect(Combat.aimedZone(0.9, true)).toBe("Body")
			expect(Combat.aimedZone(3, true)).toBe(nil)
			expect(Combat.aimedZone(0.3, false)).toBe("Body")
		end)

		local kvr = Items.get("rifle_kvr").weapon
		local ammo = Items.get("ammo_545").ammo
		it("falloff and headshots", function()
			local near = Combat.firearmDamage(kvr, ammo, 1, 10, false)
			local far = Combat.firearmDamage(kvr, ammo, 1, kvr.range, false)
			local head = Combat.firearmDamage(kvr, ammo, 1, 10, true)
			expect(near).toBeNear(26, 1e-6)
			expect(far).toBeNear(26 * Config.Combat.MinDamageFalloff, 1e-6)
			expect(head).toBeNear(26 * kvr.headshotMultiplier, 1e-6)
		end)
		it("npc aim: slow start, only the first shooters are accurate", function()
			local AI = Config.AI
			expect(Combat.aimFactor(0, 0)).toBeNear(AI.AimStart, 1e-6)
			expect(Combat.aimFactor(AI.AimTime * 3, 0)).toBeNear(1, 1e-6)
			expect(Combat.aimFactor(AI.AimTime, AI.FocusLimit - 1)).toBeNear(1, 1e-6)
			expect(Combat.aimFactor(AI.AimTime, AI.FocusLimit)).toBeNear(AI.FocusPenalty, 1e-6)
		end)
		it("npc holds position: no twitching at the edge of range or sight", function()
			local hold = Config.AI.HoldTime
			expect(Combat.holdsPosition(false, 90, 85, 100, 0)).toBe(false)
			expect(Combat.holdsPosition(false, 80, 85, 100, 0)).toBe(true)
			expect(Combat.holdsPosition(false, 80, 85, 100, 0.2)).toBe(false)
			expect(Combat.holdsPosition(true, 95, 85, 100, hold * 0.9)).toBe(true)
			expect(Combat.holdsPosition(true, 95, 85, 100, hold * 1.1)).toBe(false)
			expect(Combat.holdsPosition(true, 101, 85, 100, 0)).toBe(false)
		end)
		it("armor mitigation and penetration", function()
			expect(Combat.mitigate(100, "Bullet", { Bullet = 0.5 }, 0)).toBeNear(50, 1e-6)
			expect(Combat.mitigate(100, "Bullet", { Bullet = 0.5 }, 0.5)).toBeNear(75, 1e-6)
			expect(Combat.mitigate(100, "Fire", { Bullet = 0.5 }, 0)).toBeNear(100, 1e-6)
			expect(Combat.mitigate(100, "Electric", { Electric = -0.1 }, 0)).toBeNear(110, 1e-6)
		end)
		it("fire rate and jams", function()
			expect(Combat.canFire(0, 0.05, 600)).toBeFalsy()
			expect(Combat.canFire(0, 0.09, 600)).toBeTruthy()
			expect(Combat.jamChance(1)).toBe(0)
			expect(Combat.jamChance(0)).toBeNear(Config.Combat.JamChanceAtZeroCondition, 1e-6)
		end)
	end)

	describe("Economy", function()
		local kvr = Items.get("rifle_kvr")
		it("condition and attitude affect prices", function()
			local full = Economy.buyPrice(kvr, 1, 1, "Neutral")
			expect(full).toBe(3800)
			expect(Economy.buyPrice(kvr, 1, 1, "Friendly") < full).toBeTruthy()
			expect(Economy.buyPrice(kvr, 0.5, 1, "Neutral") < full).toBeTruthy()
			expect(Economy.sellPrice(kvr, 1, 0.5, "Neutral")).toBe(475)
			expect(Economy.sellPrice(Items.get("quest_datapad"), nil, 0.5, "Neutral")).toBe(0)
			expect(Economy.repairCost(kvr, 1)).toBe(0)
			expect(Economy.repairCost(kvr, 0.5) > 0).toBeTruthy()
		end)
		it("selling never exceeds buying (no arbitrage)", function()
			for _, def in Items.all() do
				for _, att in { "Hostile", "Neutral", "Friendly" } do
					local buy = Economy.buyPrice(def, 1, 1.0, att)
					local sell = Economy.sellPrice(def, 1, 0.6, att)
					if sell > buy then
						error(def.id .. " arbitrage at " .. att)
					end
				end
			end
		end)
	end)

	describe("Loot", function()
		it("deterministic with seed and merges stacks", function()
			local tbl = {
				rolls = { 5, 5 },
				money = { 10, 10 },
				entries = { { id = "ammo_9x18", min = 2, max = 2, weight = 1 } },
			}
			local drops, money = Loot.roll(tbl, H.rng(1))
			expect(#drops).toBe(1)
			expect(drops[1].count).toBe(10)
			expect(money).toBe(10)
		end)
		it("a carried weapon is worn and partly loaded", function()
			local rng = H.rng(3)
			for _ = 1, 50 do
				local d = Loot.carried(rng, "pistol_vektor", 8, "ammo_9x18")
				expect(d.count).toBe(1)
				expect(d.condition >= 0.4 and d.condition <= 0.7).toBeTruthy()
				expect(d.loaded >= 0 and d.loaded <= 8 and d.loaded == math.floor(d.loaded)).toBeTruthy()
				expect(d.loadedAmmo).toBe("ammo_9x18")
			end
		end)
		it("rounds left in a dead man's gun are counted, an empty magazine gives none", function()
			local ammo, n = Loot.rounds({ id = "pistol_vektor", count = 1, loaded = 3, loadedAmmo = "ammo_9x18" })
			expect(ammo).toBe("ammo_9x18")
			expect(n).toBe(3)
			expect((Loot.rounds({ id = "pistol_vektor", count = 1, loaded = 0, loadedAmmo = "ammo_9x18" }))).toBe(nil)
			expect((Loot.rounds({ id = "med_bandage", count = 2 }))).toBe(nil)
		end)
		it("things left on a body stack only when they are alike", function()
			local drops =
				{ { id = "ammo_9x18", count = 10 }, { id = "pistol_vektor", count = 1, condition = 0.5, loaded = 3 } }
			Loot.put(drops, { id = "ammo_9x18", count = 5 })
			expect(#drops).toBe(2)
			expect(drops[1].count).toBe(15)
			Loot.put(drops, { id = "pistol_vektor", count = 1, condition = 0.5 })
			expect(#drops).toBe(3)
			Loot.put(drops, { id = "med_bandage", count = 2 })
			expect(drops[4].count).toBe(2)
		end)
		it("condition ranges respected", function()
			local tbl = {
				rolls = { 20, 20 },
				entries = { { id = "rifle_kvr", min = 1, max = 1, weight = 1, condition = { 0.4, 0.6 } } },
			}
			local drops = Loot.roll(tbl, H.rng(7))
			expect(#drops).toBe(20)
			for _, d in drops do
				if d.condition < 0.4 or d.condition > 0.6 then
					error("condition out of range " .. d.condition)
				end
			end
		end)
	end)

	describe("Reputation", function()
		it("keeps reputation saved under the old Ward id", function()
			local rep = Rep.sanitize({ Ward = 321, Drifters = 10 })
			expect(rep.Bulwark).toBe(321)
			expect(rep.Drifters).toBe(10)
			expect(rep.Ward == nil).toBeTruthy()
		end)

		it("killing scavengers pleases their enemies", function()
			local rep = Rep.new()
			local before = rep.Drifters
			local deltas = Rep.onKill(rep, "Scavengers")
			expect(deltas.Drifters).toBe(Config.Reputation.KillEnemyBonus)
			expect(rep.Drifters).toBe(before + Config.Reputation.KillEnemyBonus)
			expect(Rep.attitude(rep, "Scavengers")).toBe("Hostile")
		end)
		it("mutants never change reputation and are always hostile", function()
			local rep = Rep.new()
			local deltas = Rep.onKill(rep, "Mutants")
			expect(next(deltas)).toBe(nil)
			expect(Rep.attitude(rep, "Mutants")).toBe("Hostile")
		end)
		it("killing drifters angers drifters and allies", function()
			local rep = Rep.new()
			local deltas = Rep.onKill(rep, "Drifters")
			expect(deltas.Drifters).toBe(-Config.Reputation.KillPenalty)
			expect(deltas.Researchers).toBe(-Config.Reputation.KillAllyPenalty)
		end)
	end)

	describe("QuestLogic", function()
		it("says what to do first when a switch is pulled too early", function()
			local Real = H.module("ServerStorage.ZoneServer.Data.Quests")
			local def = Real.get("side_node_beta")
			local log = { active = { side_node_beta = { progress = { 1, 0, 0, 0 } } }, completed = {} }
			expect(QL.tooEarly(log, Real.get, "shutdown_beta_emitter")).toBe(def.objectives[2].text)
			expect(QL.tooEarly(log, Real.get, "cut_x16_power")).toBe(nil)
			log.active.side_node_beta.progress = { 1, 1, 1, 0 }
			expect(QL.tooEarly(log, Real.get, "shutdown_beta_emitter")).toBe(nil)
		end)

		it("remembers what the player switched off, during the quest and after it", function()
			local log, defs = QL.newLog(), Quests.all()
			local burner = Quests.get("side_radar_burner")
			local function off()
				return QL.did(log, defs, "Interact", "cut_radar_feeder")
			end
			expect(off()).toBe(false)
			log.completed.main_doctor = 1
			expect((QL.accept(log, burner, Rep.new(), 0))).toBeTruthy()
			QL.record(log, Quests.get, "Interact", { "stop_radar_console" })
			expect(off()).toBe(false)
			QL.record(log, Quests.get, "Interact", { "cut_radar_feeder" })
			expect(off()).toBe(true)
			log.active.side_radar_burner = nil
			log.completed.side_radar_burner = 1
			expect(off()).toBe(true)
		end)

		it("chain, kill progress, collect by inventory, finish", function()
			local log = QL.newLog()
			local rep = Rep.new()
			local q1 = Quests.get("story_01_first_steps")
			local q2 = Quests.get("story_02_depot")
			expect((QL.isAvailable(log, q2, rep))).toBeFalsy()
			expect((QL.accept(log, q1, rep, 0))).toBeTruthy()
			expect((QL.accept(log, q1, rep, 0))).toBeFalsy()
			local none = function()
				return 0
			end
			local changed = QL.record(log, Quests.get, "Kill", { "mut_gnawer", "faction:Mutants" })
			expect(#changed).toBe(1)
			QL.record(log, Quests.get, "Kill", { "mut_gnawer" }, 5)
			expect(log.active[q1.id].progress[1]).toBe(3)
			expect(QL.isComplete(q1, log.active[q1.id], none)).toBeTruthy()
			QL.finish(log, q1)
			expect((QL.isAvailable(log, q2, rep))).toBeFalsy() -- сначала разговор с Крейном и автопарк
			local talkWolf = Quests.get("story_01b_talk_wolf")
			expect((QL.accept(log, talkWolf, rep, 0))).toBeTruthy()
			QL.record(log, Quests.get, "Talk", { "giver_wolf" })
			expect(QL.isComplete(talkWolf, log.active[talkWolf.id], none)).toBeTruthy()
			QL.finish(log, talkWolf)
			local pool = Quests.get("wolf_motor_pool")
			expect((QL.accept(log, pool, rep, 0))).toBeTruthy()
			expect(#QL.record(log, Quests.get, "Event", { "Clear:motor_pool" })).toBe(1)
			expect(QL.did(log, Quests.all(), "Interact", "free_captive")).toBeFalsy()
			QL.record(log, Quests.get, "Interact", { "take_captive_flash" })
			QL.record(log, Quests.get, "Interact", { "free_captive" })
			expect(QL.isComplete(pool, log.active[pool.id], none)).toBeTruthy()
			QL.finish(log, pool)
			expect(QL.did(log, Quests.all(), "Interact", "free_captive")).toBeTruthy()
			expect((QL.isAvailable(log, q2, rep))).toBeTruthy()
			expect((QL.accept(log, q1, rep, 0))).toBeFalsy()

			local hunt = Quests.get("side_tusker_hunt")
			QL.accept(log, hunt, rep, 0)
			QL.record(log, Quests.get, "Kill", { "mut_tusker" })
			local count = 0
			local countOf = function(id)
				return if id == "loot_tusk" then count else 0
			end
			expect(QL.isComplete(hunt, log.active.side_tusker_hunt, countOf)).toBeFalsy()
			count = 1
			expect(QL.isComplete(hunt, log.active.side_tusker_hunt, countOf)).toBeTruthy()
			expect(QL.view(hunt, log.active.side_tusker_hunt, countOf, "Яков").ready).toBeTruthy()
			QL.finish(log, hunt)
			expect((QL.accept(log, hunt, rep, 0))).toBeFalsy() -- второй раз ни одно задание не берётся
		end)
		it("a save with a removed errand opens without it", function()
			local log = QL.sanitize({
				active = {
					side_hides = { progress = { 0 }, acceptedAt = 1 },
					story_01_first_steps = { progress = { 2 } },
				},
				completed = { side_medkits = 4 },
			}, Quests.get)
			expect(log.active.side_hides).toBe(nil)
			expect(log.completed.side_medkits).toBe(nil)
			expect(log.active.story_01_first_steps.progress[1]).toBe(2)
		end)
		it("quarry: a carcass needed for a Collect objective is hunted until the trophy is in the bag", function()
			local log = QL.newLog()
			expect(#QL.quarry(log, Quests.get, function()
				return 0
			end)).toBe(0)
			QL.accept(log, Quests.get("side_tusker_hunt"), Rep.new(), 0)
			QL.record(log, Quests.get, "Kill", { "mut_tusker" })
			local tusks = 0
			local function countOf(itemId: string): number
				return if itemId == "loot_tusk" then tusks else 0
			end
			expect(QL.quarry(log, Quests.get, countOf)[1].target).toBe("mut_tusker")
			tusks = 1
			expect(#QL.quarry(log, Quests.get, countOf)).toBe(0)
		end)
		it("story quests cannot be abandoned", function()
			local log = QL.newLog()
			local q1 = Quests.get("story_01_first_steps")
			QL.accept(log, q1, Rep.new(), 0)
			local ok, err = QL.abandon(log, q1)
			expect(ok).toBeFalsy()
			expect(err).toBe("LOCKED")
		end)
	end)

	describe("Keys", function()
		local Keys = H.module("ServerStorage.ZoneServer.Data.Keys")
		local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
		it("every key exists, has a hint and only one source", function()
			local sources = {}
			for _, id in Keys.containers do
				sources[id] = (sources[id] or 0) + 1
			end
			for _, def in Quests.all() do
				for _, obj in def.objectives do
					if obj.gives then
						expect(obj.kind).toBe("Interact")
						sources[obj.gives] = (sources[obj.gives] or 0) + 1
					end
				end
				for _, r in def.rewards.items or {} do
					if Items.isKey(r.id) then
						sources[r.id] = (sources[r.id] or 0) + 1
					end
				end
			end
			for id, n in sources do
				expect(Items.isKey(id)).toBe(true)
				expect(n).toBe(1)
				expect(#Keys.hint(id) > 0).toBeTruthy()
			end
			for id in Items.all() do
				if Items.isKey(id) and not sources[id] then
					error("key without a source: " .. id)
				end
			end
		end)
		it("old saves earn the keys of finished quests", function()
			local raw = Profile.new(5)
			raw.version = 2
			raw.quests.completed.story_08_decoder = 1
			raw.quests.active.story_09_depth = { progress = { 1, 0, 0 }, acceptedAt = 1 }
			local p = Profile.sanitize(raw, Quests.get, 9)
			local keys = QL.earnedKeys(p.quests, Quests.all())
			table.sort(keys)
			expect(table.concat(keys, ",")).toBe("key_lab_access")
			expect(#QL.earnedKeys(QL.newLog(), Quests.all())).toBe(0)
		end)
	end)

	describe("Profile", function()
		it("new profile has loaded pistol and equipment", function()
			local p = Profile.new(0)
			expect(p.inventory.activeWeapon).toBe("Secondary")
			local pistol = p.inventory.items[p.inventory.equipment.Secondary]
			expect(pistol.loaded).toBe(8)
			expect(p.inventory.equipment.Armor ~= nil).toBeTruthy()
			expect(p.inventory.equipment.Melee ~= nil).toBeTruthy()
		end)
		it("sanitize round-trips and survives garbage", function()
			local p = Profile.new(5)
			local again = Profile.sanitize(p, Quests.get, 9)
			expect(again.inventory.money).toBe(p.inventory.money)
			expect(again.createdAt).toBe(5)
			expect(again.introSeen).toBe(false)
			p.prefs.sens = 2
			p.prefs.fov = 0 / 0
			p.prefs.keys.Use = "Y"
			local prefs = Profile.sanitize(p, Quests.get, 9).prefs
			expect(prefs.sens).toBe(2)
			expect(prefs.fov).toBe(75)
			expect(prefs.keys.Use).toBe("Y")
			-- быстрое сохранение появилось позже, а F5 игрок уже отдал сумке
			p.prefs.keys.QuickSave, p.prefs.keys.Bag = nil, "F5"
			prefs = Profile.sanitize(p, Quests.get, 9).prefs
			expect(prefs.keys.Bag).toBe("F5")
			expect(prefs.keys.QuickSave).toBe("F4")
			p.prefs.keys.Bag = "Y" -- две команды на одной клавише
			expect(Profile.sanitize(p, Quests.get, 9).prefs.keys.Use).toBe("F")
			expect(Profile.sanitize({ playTime = 7 }, Quests.get, 1).introSeen).toBe(true)
			local fresh = Profile.sanitize("garbage", Quests.get, 9)
			expect(fresh.createdAt).toBe(9)
			local partial = Profile.sanitize({ stats = { health = -5, food = 1e9 } }, Quests.get, 1)
			expect(partial.stats.health).toBe(1)
			expect(partial.stats.food).toBe(100)
		end)
	end)

	describe("Difficulty", function()
		it("old saves and garbage fall back to stalker, the choice is kept", function()
			expect(Profile.sanitize({ playTime = 7 }, Quests.get, 1).difficulty).toBe("stalker")
			expect(Profile.sanitize({ difficulty = "god" }, Quests.get, 1).difficulty).toBe("stalker")
			expect(Profile.sanitize({ difficulty = "master" }, Quests.get, 1).difficulty).toBe("master")
		end)
		it("multipliers follow the design table", function()
			local want = { rookie = { 0.5, 0.6 }, stalker = { 0.75, 0.8 }, veteran = { 1, 1 }, master = { 1.3, 1.2 } }
			for id, row in want do
				for _, kind in { "Bullet", "Claw", "Melee" } do
					expect(Difficulty.damage(id, kind)).toBe(row[1])
				end
				for _, kind in { "Fire", "Radiation", "Bleeding" } do
					expect(Difficulty.damage(id, kind)).toBe(row[2])
				end
			end
		end)
		it("every next tier is harder, falls are the same", function()
			local before = nil
			for _, tier in Difficulty.TIERS do
				expect(Difficulty.damage(tier.id, "Fall")).toBe(1)
				if before then
					expect(tier.hurt > before.hurt and tier.harm > before.harm).toBe(true)
				end
				before = tier
			end
		end)
	end)

	describe("Poltergeist", function()
		local Flight = H.module("ReplicatedStorage.Zone.Shared.Poltergeist")
		local from, to = Vector3.new(0, 6, 0), Vector3.new(30, 3, 0)
		it("a thrown thing comes exactly where it was aimed", function()
			local v, t = Flight.aim(from, to, 60)
			expect((Flight.at(from, v, t) - to).Magnitude < 0.01).toBe(true)
			expect(Flight.at(from, v, t / 2).Y > 4.5).toBe(true) -- летит дугой
		end)
		it("a step aside is enough to dodge", function()
			expect(Flight.hits(to, to + Vector3.new(0, 1, 1), 2.4)).toBe(true)
			expect(Flight.hits(to, to + Vector3.new(0, 0, 4), 2.4)).toBe(false)
			expect(Flight.hits(to, to + Vector3.new(0, 6, 0), 2.4)).toBe(false)
		end)
		it("the thing hangs in the air before the throw", function()
			expect((Flight.lift(from, 4, 1) - from).Magnitude).toBe(4)
			expect((Flight.lift(from, 4, 0.6) - from).Magnitude).toBe(4)
		end)
	end)

	describe("Goggles", function()
		local Goggles = H.module("ServerStorage.ZoneServer.Core.Goggles")
		local C = H.module("ReplicatedStorage.Zone.Shared.Config").Goggles
		it("run dry and recharge by themselves", function()
			expect(Goggles.step(1, true, C.Work)).toBe(0)
			expect(Goggles.step(0, false, C.Recharge)).toBe(1)
			expect(Goggles.step(0, true, 1)).toBe(0)
			expect(Goggles.ready(0)).toBe(false)
			expect(Goggles.ready(0.5)).toBe(true)
		end)
	end)

	describe("Trek", function()
		local Trek = H.module("ServerStorage.ZoneServer.Core.Trek")
		local Guides = H.module("ServerStorage.ZoneServer.Data.Guides")
		local Traders = H.module("ServerStorage.ZoneServer.Data.Traders")
		local camp = Guides.camp("zaton_campfire_01")

		it("a longer road costs more money and time", function()
			expect(Trek.price(1400) > Trek.price(600)).toBe(true)
			expect(Trek.hours(1400) > Trek.hours(600)).toBe(true)
			expect(Trek.hours(0)).toBe(1)
		end)

		it("only leads to camps the player has been to", function()
			expect(Trek.known(camp, { done = {} })).toBe(false)
			expect(Trek.known(camp, { done = {}, camps = { zaton_campfire_01 = true } })).toBe(true)
			expect(Trek.known(camp, { done = {}, respawnPoint = "zaton_campfire_01" })).toBe(true)
			expect(Trek.known(camp, { done = { trader_skadovsk = true } })).toBe(true)
		end)

		it("hunger on the road never starves and never feeds", function()
			local stats = { food = 50, water = 3, stamina = 10 }
			Trek.walk(stats, 100)
			expect(stats.food).toBe(5)
			expect(stats.water).toBe(3)
		end)

		it("old and broken saves load", function()
			expect(Trek.sanitize(nil)).toBe(nil)
			expect(Trek.sanitize({ nowhere = true, yantar_01 = 1 })).toBe(nil)
			expect(Trek.sanitize({ yantar_01 = true }).yantar_01).toBe(true)
		end)

		it("every camp has a guide with a name and a story", function()
			for _, c in Guides.Camps do
				if Traders.giver(c.guide) == nil or Guides.Habits[c.guide] == nil then
					error("no guide for " .. c.id)
				end
				for _, who in c.givers do
					if Traders.get(who) == nil and Traders.giver(who) == nil then
						error("unknown giver " .. who)
					end
				end
			end
		end)
	end)
end
