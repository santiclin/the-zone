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
		local Passers = H.module("ReplicatedStorage.Zone.Client.PasserLines")
		it("everybody without a quest shares ten short phrases", function()
			local list = SmallTalk.phrases()
			expect(#list).toBe(10)
			local seen = {}
			for _, text in list do
				expect(seen[text]).toBe(nil)
				seen[text] = true
				expect(utf8.len(text) <= 70).toBe(true)
			end
		end)
		it("the same phrase does not sound twice in a row", function()
			expect(SmallTalk.pick({ "а", "б" }, nil, 0)).toBe("а")
			expect(SmallTalk.pick({ "а", "б" }, "а", 0)).toBe("б")
			expect(SmallTalk.pick({ "а", "б" }, "б", 1)).toBe("а")
			expect(SmallTalk.pick({ "а" }, "а", 0.5)).toBe("а")
		end)
		it("every phrase of a passer-by is recorded in both voices", function()
			local function voiced(letter, text)
				if H.renamed(text) then
					return
				end
				local clip = Passers[letter][text]
				if clip == nil or not (clip.to > clip.from) then
					error("no voice " .. letter .. " (scripts/audio/voices.py --passers): " .. text)
				end
			end
			for _, text in SmallTalk.phrases() do
				voiced("a", text)
				voiced("b", text)
			end
			for id, g in H.module("ServerStorage.ZoneServer.Data.Guests").all() do
				local letter = if id == "guest_witness" then "witness" else "guest"
				for _, text in
					{
						g.hello,
						g.take,
						g.early,
						g.free,
						g.follow or g.hello,
						g.arrived or g.hello,
						table.unpack(g.home),
					}
				do
					voiced(letter, text)
				end
			end
		end)
	end)

	describe("Dialogs", function()
		it("every line and greeting has a recorded voice", function()
			local Lines = H.module("ReplicatedStorage.Zone.Client.VoiceLines")
			local function voiced(who, text)
				if H.renamed(text) then
					return
				end
				local clip = Lines.talk[who] and Lines.talk[who][text]
				if clip == nil then
					error(who .. " has no voice (run scripts/audio/voices.py): " .. text)
				end
				if not (clip.to > clip.from) then
					error(who .. ": empty clip")
				end
			end
			local waiting = {} -- «к кому идти» новых заданий повторяет текст из Briefs
			for id, b in H.module("ServerStorage.ZoneServer.Data.Briefs").all() do
				if b.next and (H.silent.quests[id] or H.silent.next[id]) then
					waiting[b.next] = true
				end
			end
			for npc, tree in Dialogs.all() do
				if H.silent.people[npc] then
					continue
				end
				for _, node in tree do
					if not waiting[node.text] then
						voiced(npc, node.text)
					end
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
			local tree = Dialogs.get("giver_wolf")
			local log = { active = {}, completed = { story_03_first_artifact = 1 } }
			local function asks(): boolean
				local _, choices = Dialog.view(tree, "root", log)
				for _, c in choices do
					if c.text == "Где найти Гену?" then
						return Dialog.view(tree, Dialog.choose(tree, "root", c.index, log), log)
							== Briefs.get("story_03_first_artifact").next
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
			-- «и это тоже выполнено»: Крот пошлёт к Вельцу сам, только если запись Стрелка уже найдена
			local mole = Dialogs.get("giver_mole")
			local function sends(l)
				local _, list = Dialog.view(mole, "root", l)
				for _, c in list do
					if c.text == "Кому показать дело Стрелка?" then
						return true
					end
				end
				return false
			end
			expect(sends(log({ main_struck = true }))).toBe(false)
			expect(sends(log({ main_struck = true, side_kolos_pioneer = true }))).toBe(true)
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
