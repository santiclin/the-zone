--!nocheck
return function(H)
	local Dialog = H.module("ServerStorage.ZoneServer.Core.Dialog")
	local Dialogs = H.module("ServerStorage.ZoneServer.Data.Dialogs")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local Traders = H.module("ServerStorage.ZoneServer.Data.Traders")
	local Shelter = H.module("ServerStorage.ZoneServer.Core.Shelter")
	local describe, it, expect = H.describe, H.it, H.expect
	local function log(completed, active)
		return { completed = completed or {}, active = active or {} }
	end

	describe("SmallTalk", function()
		local SmallTalk = H.module("ServerStorage.ZoneServer.Data.SmallTalk")
		local Factions = H.module("ReplicatedStorage.Zone.Shared.Factions")
		it("everyone can talk about everything and every link leads somewhere", function()
			for faction in SmallTalk.voices() do
				expect(Factions.get(faction) ~= nil).toBe(true)
				for _, news in { {}, { "раз" }, { "раз", "два", "три" } } do
					for i = 1, 40 do
						local tree = SmallTalk.build(
							faction,
							"Имя " .. i,
							{ region = "swamps", news = news, night = i % 2 == 0, resting = i % 3 == 0 }
						)
						for _, node in tree do
							expect(type(node.text)).toBe("string")
							expect(#node.text > 0).toBe(true)
							for _, o in node.options or {} do
								if tree[o.to] == nil then
									error(faction .. ": missing node " .. o.to)
								end
							end
						end
						expect(tree.tip2 == nil or tree.tip2.text ~= tree.tip.text).toBe(true)
						expect(tree["news" .. #news] ~= nil or #news == 0).toBe(true)
					end
				end
			end
		end)
		it("the same person always tells the same story", function()
			local ctx = { news = {}, night = false, resting = false }
			local a = SmallTalk.build("Drifters", "Лёха Шпала", ctx)
			expect(SmallTalk.build("Drifters", "Лёха Шпала", ctx).story.text).toBe(a.story.text)
			local other = false
			for i = 1, 20 do
				other = other or SmallTalk.build("Drifters", "Гриша " .. i, ctx).story.text ~= a.story.text
			end
			expect(other).toBe(true)
		end)
		it("every place on the map has something said about it", function()
			local Regions = H.module("ServerStorage.ZoneServer.Data.Regions")
			for id in Regions.all() do
				if SmallTalk.places()[id] == nil then
					error("nothing to say about " .. id)
				end
			end
		end)
	end)

	describe("Dialogs", function()
		it("every line and greeting has a recorded voice", function()
			local Lines = H.module("ReplicatedStorage.Zone.Client.VoiceLines")
			local function voiced(who, text)
				local clip = Lines.talk[who] and Lines.talk[who][text]
				if clip == nil then
					error(who .. " has no voice (run scripts/audio/voices.py): " .. text)
				end
				if not (clip.to > clip.from) then
					error(who .. ": empty clip")
				end
			end
			for npc, tree in Dialogs.all() do
				for _, node in tree do
					voiced(npc, node.text)
				end
				voiced(npc, (Traders.get(npc) or Traders.giver(npc)).greeting)
			end
		end)
		it("every link, quest and speaker exists and every node can be reached", function()
			for npc, tree in Dialogs.all() do
				if Traders.get(npc) == nil and Traders.giver(npc) == nil then
					error("unknown speaker " .. npc)
				end
				local seen, queue = { root = true }, { "root" }
				if tree.intro then
					seen.intro = true
					table.insert(queue, "intro")
					for _, q in tree.intro.when do
						if Quests.get(q) == nil then
							error(npc .. ": missing quest " .. q)
						end
					end
				end
				while #queue > 0 do
					local id = table.remove(queue)
					for _, o in tree[id].options or {} do
						if tree[o.to] == nil then
							error(npc .. ": missing node " .. o.to)
						end
						for _, q in o.when or {} do
							if Quests.get(q) == nil then
								error(npc .. ": missing quest " .. q)
							end
						end
						if not seen[o.to] then
							seen[o.to] = true
							table.insert(queue, o.to)
						end
					end
				end
				for id in tree do
					if not seen[id] then
						error(npc .. ": unreachable node " .. id)
					end
				end
			end
		end)

		it("guests with their own story have every line and no dead ends", function()
			for id, g in H.module("ServerStorage.ZoneServer.Data.Guests").all() do
				for _, key in { "hello", "take", "early", "free" } do
					if type(g[key]) ~= "string" or utf8.len(g[key]) < 15 then
						error(id .. ": empty " .. key)
					end
				end
				local seen, queue = { root = true }, { "root" }
				while #queue > 0 do
					local node = g.tree[table.remove(queue)]
					for _, o in node.options or {} do
						if g.tree[o.to] == nil then
							error(id .. ": missing node " .. o.to)
						end
						if not seen[o.to] then
							seen[o.to] = true
							table.insert(queue, o.to)
						end
					end
				end
				for node in g.tree do
					expect(seen[node]).toBe(true)
				end
			end
		end)

		it("shows lines by quest progress", function()
			local tree = Dialogs.get("trader_yakov")
			local function has(l, text)
				local _, choices = Dialog.view(tree, "root", l)
				for _, c in choices do
					if c.text:find(text, 1, true) then
						return true
					end
				end
				return false
			end
			expect(has(log(), "новичку")).toBe(true)
			expect(has(log({ story_02_depot = true }), "новичку")).toBe(false)
			expect(has(log(), "Глубине")).toBe(false)
			expect(has(log({ story_09_depth = true }), "Глубине")).toBe(true)
		end)

		it("opens with the introduction until the first quest is taken", function()
			local tree = Dialogs.get("trader_yakov")
			local first = "story_01_first_steps"
			expect(Dialog.start(tree, log())).toBe("intro")
			expect(Dialog.start(tree, log({}, { [first] = {} }))).toBe("root")
			expect(Dialog.start(tree, log({ [first] = true }))).toBe("root")
			expect(Dialog.start(Dialogs.get("trader_lab"), log())).toBe("root")
			expect(Dialog.choose(tree, "intro", 1, log())).toBe("jobs")
			expect(Dialog.choose(tree, "intro", 0, log())).toBe("root")
		end)

		it("follows a choice, returns to the start and refuses hidden lines", function()
			local tree = Dialogs.get("trader_yakov")
			expect(Dialog.choose(tree, "root", 1, log())).toBe("start")
			expect(Dialog.choose(tree, "start", 1, log())).toBe("north")
			expect(Dialog.choose(tree, "north", 0, log())).toBe("root")
			expect(Dialog.choose(tree, "root", 6, log())).toBe(nil)
			expect(Dialog.choose(tree, "root", 99, log())).toBe(nil)
			local _, choices = Dialog.view(tree, "north", log())
			expect(choices[#choices].index).toBe(0)
		end)
	end)

	describe("Shelter", function()
		local places = { { x = 100, y = 10, z = 0 }, { x = 30, y = -80, z = 0 }, { x = 60, y = 5, z = 0 } }
		it("ranks shelters by distance and skips the lab below", function()
			local all = Shelter.ranked(places, 0, 12, 0, 150, 25)
			expect(#all).toBe(2)
			expect(all[1]).toBe(3)
			expect(all[2]).toBe(1)
			expect(#Shelter.ranked(places, 0, 12, 0, 40, 25)).toBe(0)
		end)
	end)
end
