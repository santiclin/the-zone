--!nocheck
-- Целостность игровых данных: все ссылки на предметы/архетипы/квесты существуют.
return function(H)
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Factions = H.module("ReplicatedStorage.Zone.Shared.Factions")
	local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
	local LootTables = H.module("ServerStorage.ZoneServer.Data.LootTables")
	local Traders = H.module("ServerStorage.ZoneServer.Data.Traders")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local Anomalies = H.module("ServerStorage.ZoneServer.Data.Anomalies")
	local Stashes = H.module("ServerStorage.ZoneServer.Data.Stashes")
	local StashesCore = H.module("ServerStorage.ZoneServer.Core.Stashes")
	local Keys = H.module("ServerStorage.ZoneServer.Data.Keys")
	local Field = H.module("ServerStorage.ZoneServer.Core.AnomalyField")
	local describe, it, expect = H.describe, H.it, H.expect

	local function mustItem(id, where)
		if not Items.exists(id) then
			error("unknown item '" .. tostring(id) .. "' in " .. where)
		end
	end

	describe("Data integrity", function()
		it("items are well-formed", function()
			for id, def in Items.all() do
				expect(def.id).toBe(id)
				if def.weight < 0 or def.maxStack < 1 or def.basePrice < 0 then
					error("bad numbers in " .. id)
				end
				if def.category == "Weapon" and not def.weapon then
					error("weapon without stats " .. id)
				end
				if def.weapon and def.weapon.ammoTypes then
					for _, a in def.weapon.ammoTypes do
						mustItem(a, id)
						if Items.get(a).category ~= "Ammo" then
							error(a .. " is not ammo")
						end
					end
				end
				if def.hasCondition and def.maxStack ~= 1 then
					error("condition items must not stack: " .. id)
				end
			end
		end)

		it("money is paid only for quests, never found", function()
			for name, tbl in LootTables.all() do
				if tbl.money then
					error("money in loot table " .. name)
				end
			end
		end)

		it("stashes from notes are described once, opened by real quests and never pay money", function()
			local seen = {}
			for _, def in Stashes.all() do
				expect(seen[def.id]).toBe(nil)
				seen[def.id] = true
				expect(Stashes.get(def.id)).toBe(def)
				if def.after and not Quests.get(def.after) then
					error("unknown quest for stash " .. def.id)
				end
				if Keys.containers[def.id] then
					error("a key lies in stash " .. def.id .. ": it would be locked behind a random note")
				end
				local tbl = LootTables.get(def.loot)
				if tbl == nil or tbl.money or tbl.emptyChance or not tbl.guaranteed then
					error("bad loot for stash " .. def.id)
				end
				expect(#def.hint > 0 and #def.title > 0).toBe(true)
			end
			expect(#Stashes.all() >= 25).toBe(true)
		end)

		it("a note names an unknown stash of the current part of the story", function()
			local defs = {
				{ id = "a", title = "", hint = "", loot = "" },
				{ id = "b", title = "", hint = "", loot = "", after = "q1" },
				{ id = "c", title = "", hint = "", loot = "", after = "q2" },
			}
			local function ids(state, completed, onMap)
				local out = {}
				for _, def in StashesCore.unknown(defs, state, completed, onMap) do
					table.insert(out, def.id)
				end
				return table.concat(out)
			end
			expect(ids(nil, {})).toBe("a")
			expect(ids(nil, { q1 = 1 })).toBe("ab")
			expect(ids({ a = "known", b = "taken" }, { q1 = 1, q2 = 1 })).toBe("c")
			expect(ids(nil, { q1 = 1 }, function(id)
				return id ~= "a"
			end)).toBe("b")
			local open = StashesCore.unknown(defs, nil, { q1 = 1 })
			-- поздний вдвое чаще раннего
			expect(StashesCore.pick(open, 0.3).id).toBe("a")
			expect(StashesCore.pick(open, 0.4).id).toBe("b")
			expect(StashesCore.pick(open, 0.999).id).toBe("b")
			expect(StashesCore.pick({}, 0.5)).toBe(nil)
		end)

		it("loot tables reference real items", function()
			for name, tbl in LootTables.all() do
				for _, e in tbl.entries do
					mustItem(e.id, "loot " .. name)
					if e.min > e.max or e.weight <= 0 then
						error("bad entry in " .. name)
					end
				end
				for _, e in tbl.guaranteed or {} do
					mustItem(e.id, "loot " .. name)
				end
			end
		end)

		it("all CONTRACTS §2.6 loot table names resolve", function()
			for _, name in
				{
					"village_basic",
					"village_stash",
					"railway_cargo",
					"swamp_cache",
					"scrap_tech",
					"factory_industrial",
					"military_armory",
					"forest_hunter",
					"pripyat_apartment",
					"lab_classified",
					"central_legendary",
					"medical_box",
				}
			do
				if LootTables.get(name) == nil then
					error("missing loot table " .. name)
				end
			end
		end)

		it("npc archetypes valid", function()
			for id, a in Npcs.all() do
				if not Factions.exists(a.faction) then
					error("bad faction for " .. id)
				end
				if a.lootTable and not LootTables.get(a.lootTable) then
					error("bad loot table for " .. id)
				end
				if a.attack.weaponId then
					mustItem(a.attack.weaponId, id)
					local total = 0
					for _, other in a.attack.rare or {} do
						mustItem(other.id, id)
						total += other.chance
					end
					expect(total < 0.6).toBe(true) -- чаще всего в руках обычный ствол
				end
			end
			for _, t in { "BlindDog", "Pseudodog", "Flesh", "Boar", "Snork", "Bloodsucker", "Controller", "Gnawer" } do
				if Npcs.resolveMutant(t) == nil then
					error("mutant type not resolvable " .. t)
				end
			end
		end)

		it("old map archetypes resolve to the renamed ones", function()
			for old, new in
				{
					rookie_stalker = "rookie_drifter",
					veteran_stalker = "veteran_drifter",
					campfire_stalker = "campfire_drifter",
				}
			do
				expect(Npcs.resolve(old).id).toBe(new)
			end
		end)

		it("map faction values resolve", function()
			for _, f in
				{
					"Loners",
					"Ecologists",
					"Duty",
					"Freedom",
					"Bandits",
					"Military",
					"Monolith",
					"Ward",
					"Bulwark",
					"Drifters",
				}
			do
				if Factions.resolve(f) == nil then
					error("faction not resolvable " .. f)
				end
			end
		end)

		it("anomaly values resolve and artifacts exist", function()
			for _, t in { "Electro", "Burner", "Vortex", "Springboard", "FruitPunch", "PsiField", "Arc", "Radiation" } do
				if Anomalies.resolve(t) == nil then
					error("anomaly not resolvable " .. t)
				end
			end
			for id, def in Anomalies.all() do
				for _, a in def.artifacts do
					mustItem(a.id, "anomaly " .. id)
					if Items.get(a.id).category ~= "Artifact" then
						error(a.id .. " is not an artifact")
					end
				end
			end
		end)

		it("every emission moves the anomalies but keeps their number", function()
			local function awake(turn: number): { [string]: boolean }
				local asleep, out = Field.asleep(turn), {}
				for _, group in Anomalies.groups() do
					local n = 0
					for _, name in group.names do
						if not asleep["Anomaly_" .. name] then
							out[name] = true
							n += 1
						end
					end
					expect(n).toBe(group.awake)
				end
				return out
			end
			local met: { [string]: boolean } = {}
			for turn = 0, Field.Period - 1 do
				local now, later = awake(turn), awake(Field.next(turn))
				for name in now do
					met[name] = true
				end
				for id, group in Anomalies.groups() do
					local moved = false
					for _, name in group.names do
						moved = moved or now[name] ~= later[name]
					end
					if not moved then
						error(("group %s stands still at turn %d"):format(id, turn))
					end
				end
				-- поля из заданий горят всегда, дуги тоннеля не горят вместе
				local asleep = Field.asleep(turn)
				for _, name in { "Anomaly_well_psi_01", "Anomaly_well_psi_02", "Anomaly_for_psi_01" } do
					expect(asleep[name]).toBe(nil)
				end
				expect(asleep.Anomaly_works_vortex_01).toBe(true)
				expect(now.tunnel_arc_1 and now.tunnel_arc_2).toBe(nil)
			end
			for id, group in Anomalies.groups() do
				for i, name in group.names do
					if not met[name] then
						error(id .. " never wakes " .. name)
					end
					expect(Field.asleep(0)["Anomaly_" .. name] == nil).toBe(i <= group.awake)
				end
			end
			expect(Field.sanitize(nil)).toBe(0)
			expect(Field.sanitize(7.9)).toBe(7)
			expect(Field.sanitize(-3)).toBe(0)
			expect(Field.sanitize(0 / 0)).toBe(0)
			expect(Field.sanitize(math.huge)).toBe(Field.Period - 1)
		end)

		it("traders and pools valid", function()
			for id, t in Traders.allTraders() do
				if not Traders.pool(t.pool) then
					error("trader " .. id .. " has bad pool")
				end
				if not Factions.exists(t.faction) then
					error("trader " .. id .. " has bad faction")
				end
				if t.sellMultiplier >= t.buyMultiplier then
					error("trader " .. id .. " allows arbitrage")
				end
			end
			for id, p in Traders.allPools() do
				for _, s in p.stock do
					mustItem(s.id, "pool " .. id)
				end
			end
			expect(Traders.pool("cordon_starter") ~= nil).toBeTruthy()
		end)

		it("quests reference valid givers, items, archetypes, prerequisites", function()
			for id, q in Quests.all() do
				if not Traders.get(q.giver) and not Traders.giver(q.giver) then
					error("quest " .. id .. " bad giver " .. q.giver)
				end
				if q.receiver and not Traders.get(q.receiver) and not Traders.giver(q.receiver) then
					error("quest " .. id .. " bad receiver " .. q.receiver)
				end
				for _, r in q.requires or {} do
					if not Quests.get(r) then
						error("quest " .. id .. " requires unknown " .. r)
					end
				end
				for _, r in q.requiresAny or {} do
					if not Quests.get(r) then
						error("quest " .. id .. " requires unknown " .. r)
					end
				end
				for _, o in q.objectives do
					-- игрок должен знать, где искать цель, и подпись не должна занимать пол-экрана
					if o.kind ~= "Talk" and (o.hint == nil or utf8.len(o.hint) > 215) then
						error("quest " .. id .. ": no hint or too long: " .. o.text)
					end
					if o.count < 1 then
						error("quest " .. id .. " objective count")
					end
					if o.kind == "Collect" and not o.target:match("^category:") then
						mustItem(o.target, "quest " .. id)
					elseif o.kind == "Kill" then
						local f = o.target:match("^faction:(.+)$")
						if f then
							if not Factions.exists(f) then
								error("quest " .. id .. " bad faction " .. f)
							end
						elseif not Npcs.get(o.target) then
							error("quest " .. id .. " bad archetype " .. o.target)
						end
					elseif o.kind == "Talk" then
						if not Traders.get(o.target) and not Traders.giver(o.target) then
							error("quest " .. id .. " bad talk target")
						end
					end
				end
				for _, it2 in q.rewards.items or {} do
					mustItem(it2.id, "reward " .. id)
				end
				for f in q.rewards.reputation or {} do
					if not Factions.exists(f) then
						error("quest " .. id .. " bad reward faction " .. f)
					end
				end
			end
		end)

		it("rare guns are drawn by their own chances", function()
			local attack =
				{ weaponId = "smg_kestrel", rare = { { id = "a", chance = 0.2 }, { id = "b", chance = 0.1 } } }
			expect(Npcs.pickWeapon(attack, 0.1)).toBe("a")
			expect(Npcs.pickWeapon(attack, 0.25)).toBe("b")
			expect(Npcs.pickWeapon(attack, 0.31)).toBe("smg_kestrel")
			expect(Npcs.pickWeapon({}, 0)).toBe(nil)
		end)

		it("every item has a picture in the atlas", function()
			local Art = H.module("ReplicatedStorage.Zone.Client.Art")
			for id in Items.all() do
				if not Art.has(id) then
					error("no icon for " .. id)
				end
			end
		end)
	end)
end
