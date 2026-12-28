--!nocheck
-- Подробные рассказы о заданиях и строка награды.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Briefs = H.module("ServerStorage.ZoneServer.Data.Briefs")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local Traders = H.module("ServerStorage.ZoneServer.Data.Traders")
	local Reward = H.module("ReplicatedStorage.Zone.Shared.Reward")
	local Lines = H.module("ReplicatedStorage.Zone.Client.VoiceLines")

	describe("Briefs", function()
		it("every quest is explained in full and every brief has its quest", function()
			for id in Quests.all() do
				local b = Briefs.get(id)
				if b == nil then
					error("no brief: " .. id)
				end
				for _, key in { "about", "where", "why", "danger", "yes", "thanks" } do
					local text = b[key]
					if type(text) ~= "string" or utf8.len(text) < 15 then
						error(id .. ": empty " .. key)
					end
				end
				if utf8.len(b.about) + utf8.len(b.where) + utf8.len(b.why) + utf8.len(b.danger) < 250 then
					error(id .. ": too short")
				end
			end
			for id in Briefs.all() do
				if Quests.get(id) == nil then
					error("brief without quest: " .. id)
				end
			end
		end)

		it("everyone who gives or receives quests can talk about work", function()
			for _, q in Quests.all() do
				for _, who in { q.giver, q.receiver or q.giver } do
					local m = Briefs.manner(who)
					if m == nil or m.more == "" or m.wait == "" or m.none == "" then
						error("no manner: " .. who)
					end
					if Traders.get(who) == nil and Traders.giver(who) == nil then
						error("unknown person " .. who)
					end
				end
			end
		end)

		it("the story never leaves the player without the next person to go to", function()
			local after = {}
			for _, q in Quests.all() do
				for _, id in q.requires or {} do
					after[id] = after[id] or {}
					table.insert(after[id], q)
				end
				for _, id in q.requiresAny or {} do
					after[id] = after[id] or {}
					table.insert(after[id], q)
				end
			end
			for id, b in Briefs.all() do
				expect((b.next ~= nil) == (b.lead ~= nil)).toBe(true)
				for _, to in if b.lead then b.lead.to else {} do
					if Quests.get(to) == nil then
						error(id .. ": leads to missing quest " .. to)
					end
				end
				local done = Quests.get(id)
				local who = done.receiver or done.giver
				-- следующий шаг сюжета у другого человека: предыдущий обязан к нему послать
				for _, q in after[id] or {} do
					if q.story and done.story and q.giver ~= who then
						if b.lead == nil or table.find(b.lead.to, q.id) == nil then
							error(id .. ": nobody tells the player about " .. q.id)
						end
					end
				end
			end
		end)

		it("every line has a recorded voice of the one who says it", function()
			local function voiced(who, text)
				if H.renamed(text) then
					return
				end
				local clip = Lines.talk[who] and Lines.talk[who][text]
				if clip == nil or not (clip.to > clip.from) then
					error(who .. " has no voice (scripts/audio/voices.py --only " .. who .. " --briefs): " .. text)
				end
			end
			for id, b in Briefs.all() do
				if H.silent.quests[id] then
					continue
				end
				local q = Quests.get(id)
				for _, key in { "about", "where", "why", "danger", "yes" } do
					voiced(q.giver, b[key])
				end
				voiced(q.receiver or q.giver, b.thanks)
				if b.next and not H.silent.next[id] then
					voiced(q.receiver or q.giver, b.next)
				end
			end
			for who, m in Briefs.manners() do
				if H.silent.people[who] then
					continue
				end
				voiced(who, m.more)
				voiced(who, m.wait)
				voiced(who, m.none)
			end
		end)
	end)

	describe("Reward", function()
		it("reads like a sentence", function()
			expect(Reward.text({ money = 300, items = { { id = "ammo_9x18", count = 20 } } })).toBe(
				"300 рублей, 20 патронов 9x18"
			)
			expect(Reward.text({ money = 901, items = { { id = "med_kit", count = 1 } } })).toBe(
				"901 рубль, Аптечка"
			)
			expect(Reward.item("ammo_545", 62)).toBe("62 патрона 5.45x39")
			expect(Reward.item("med_kit", 2)).toBe("Аптечка ×2")
			expect(Reward.text({ reputation = { Drifters = 50, Garrison = -80 } })).toBe(
				"репутация «Бродяги» +50, репутация «Гарнизон» −80"
			)
			expect(Reward.text({})).toBe("")
			expect(Reward.plural(11, "a", "b", "c")).toBe("c")
			expect(Reward.plural(3, "a", "b", "c")).toBe("b")
		end)
	end)
end
