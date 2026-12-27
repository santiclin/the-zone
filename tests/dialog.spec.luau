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
		local Passers = H.module("ReplicatedStorage.Zone.Client.PasserLines")
		it("a passer-by says one short phrase, by the fire and at night there are more of them", function()
			for faction, v in SmallTalk.voices() do
				expect(Factions.get(faction) ~= nil).toBe(true)
				local day = SmallTalk.phrases(faction, { night = false, resting = false })
				local all = SmallTalk.phrases(faction, { night = true, resting = true })
				expect(#day >= 4).toBe(true)
				expect(#all).toBe(#v.any + #v.fire + #v.night)
				for _, text in all do
					expect(utf8.len(text) <= 70).toBe(true)
				end
			end
			local list = SmallTalk.phrases("Drifters", { night = false, resting = false })
			expect(table.find(list, "Как оно, сталкер?") ~= nil).toBe(true)
			expect(SmallTalk.phrases("Unknown", { night = false, resting = false })[1]).toBe(list[1])
		end)
		it("the same phrase does not sound twice in a row", function()
			expect(SmallTalk.pick({ "а", "б" }, nil, 0)).toBe("а")
			expect(SmallTalk.pick({ "а", "б" }, "а", 0)).toBe("б")
			expect(SmallTalk.pick({ "а", "б" }, "б", 1)).toBe("а")
			expect(SmallTalk.pick({ "а" }, "а", 0.5)).toBe("а")
		end)
		it("every phrase of a passer-by is recorded in both voices", function()
			local function voiced(text)
				for _, letter in { "a", "b" } do
					local clip = Passers[letter][text]
					if clip == nil or not (clip.to > clip.from) then
						error("no voice " .. letter .. " (scripts/audio/voices.py --passers): " .. text)
					end
				end
			end
			for _, v in SmallTalk.voices() do
				for _, list in { v.any, v.fire, v.night } do
					for _, text in list do
						voiced(text)
					end
				end
			end
			for _, g in H.module("ServerStorage.ZoneServer.Data.Guests").all() do
				for _, text in { g.hello, g.take, g.early, g.free, table.unpack(g.home) } do
					voiced(text)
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
						for key, value in o.when or {} do
							for _, q in if key == "fresh" then value else { value } do
								if Quests.get(q) == nil then
									error(npc .. ": missing quest " .. q)
								end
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

		it("guests with their own story have every line", function()
			for id, g in H.module("ServerStorage.ZoneServer.Data.Guests").all() do
				for _, key in { "hello", "take", "early", "free" } do
					if type(g[key]) ~= "string" or utf8.len(g[key]) < 15 then
						error(id .. ": empty " .. key)
					end
				end
				expect(#g.home >= 3).toBe(true)
			end
		end)
		it("whoever sends the player on can repeat where until the new job is taken", function()
			local Briefs = H.module("ServerStorage.ZoneServer.Data.Briefs")
			local tree = Dialogs.get("trader_yakov")
			local log = { active = {}, completed = { story_04_the_storm = 1 } }
			local function asks(): boolean
				local _, choices = Dialog.view(tree, "root", log)
				for _, c in choices do
					if c.text == "Где найти Гену?" then
						return Dialog.view(tree, Dialog.choose(tree, "root", c.index, log), log)
							== Briefs.get("story_04_the_storm").next
					end
				end
				return false
			end
			expect(asks()).toBe(true)
			log.active.story_05_signal = {}
			expect(asks()).toBe(false)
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
			local function index(id)
				for i, o in tree.root.options do
					if o.to == id then
						return i
					end
				end
				error("no option " .. id)
			end
			expect(Dialog.choose(tree, "root", index("start"), log())).toBe("start")
			expect(Dialog.choose(tree, "start", 1, log())).toBe("north")
			expect(Dialog.choose(tree, "north", 0, log())).toBe("root")
			expect(Dialog.choose(tree, "root", index("depth"), log())).toBe(nil)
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
