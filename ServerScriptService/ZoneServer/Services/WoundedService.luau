--!strict
-- Раненые: просят помощи, игрок отдаёт аптечку, добивает или проходит мимо. Упал и умер он в AIService,
-- здесь подсказка, слова и последствия.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Wounded = require(ServerStorage.ZoneServer.Core.Wounded)
local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local Lines = require(ServerStorage.ZoneServer.Data.WoundedLines)

local Markers = require(script.Parent.Parent.Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)
local FactionService = require(script.Parent.FactionService)
local StashService = require(script.Parent.StashService)
local LootService = require(script.Parent.LootService)
local AIService = require(script.Parent.AIService)
local SmallTalkService = require(script.Parent.SmallTalkService)

type Session = PlayerService.Session

local WoundedService = {}

local W = Config.Wounded
local rng = Random.new()

type Case = { hostile: { [Player]: boolean }, nextPlea: number }
local cases: { [AIService.Npc]: Case } = {}

local function consequence(s: Session, npc: AIService.Npc, out: Wounded.Outcome)
	FactionService.change(s, npc.faction, out.faction)
	FactionService.deed(s, out.karma)
	if out.note then
		StashService.read(s)
	end
end

-- Враг остаётся без оружия: оно лежит там, где он упал.
local function disarm(npc: AIService.Npc)
	local drop = AIService.disarm(npc)
	if drop then
		local def = Items.get(drop.id)
		LootService.createStash(
			npc.root.Position,
			{ drop },
			0,
			{ kind = "Drop", lifetime = Config.AI.CorpseLifetime, label = if def then def.name else "" }
		)
	end
end

local function help(player: Player, npc: AIService.Npc)
	local s = PlayerService.alive(player)
	local case = cases[npc]
	if s == nil or s.held or case == nil or npc.down == nil then
		return
	end
	local inv = s.profile.inventory
	local id = Wounded.medicine(function(item)
		return InventoryCore.countOf(inv, item)
	end)
	if id == nil then
		PlayerService.notify(player, "Warning", "Нужна аптечка, а у вас её нет")
		return
	end
	if not InventoryCore.removeById(inv, id, 1) then
		return
	end
	InventoryService.changed(s)
	local hostile = case.hostile[player] == true
	if hostile then
		disarm(npc)
	end
	AIService.rise(npc)
	SmallTalkService.hush(npc.model)
	SmallTalkService.speak(player, npc.model, if hostile then Lines.foeThanks else Lines.thanks, true)
	PlayerService.notify(player, "Success", ("Вы спасли жизнь: %s"):format(npc.name))
	consequence(s, npc, Wounded.helped(hostile, rng:NextNumber()))
end

local function fell(npc: AIService.Npc)
	local case: Case = { hostile = {}, nextPlea = os.clock() + W.FirstPlea }
	for _, s in PlayerService.all() do
		-- до того, как убийство испортит отношения: иначе подстреленный нейтральный сразу стал бы врагом
		case.hostile[s.player] = FactionService.isHostile(s, npc.faction)
	end
	cases[npc] = case
	local prompt = Markers.prompt(npc.root, {
		kind = "Help",
		action = "Отдать аптечку",
		object = AIService.title(npc),
		holdDuration = W.HoldTime,
		distance = W.Reach,
	})
	if prompt then
		Markers.triggered(prompt, function(player)
			help(player, npc)
		end)
	end
end

local function perished(npc: AIService.Npc, killer: Player?)
	local case = cases[npc]
	cases[npc] = nil
	SmallTalkService.hush(npc.model)
	local s = if killer then PlayerService.ready(killer) else nil
	if case and s then
		consequence(s, npc, Wounded.finished(case.hostile[s.player] == true))
	end
end

local function plead(npc: AIService.Npc, case: Case, now: number)
	if now < case.nextPlea then
		return
	end
	for _, s in PlayerService.all() do
		if s.root and not s.dead and s.held == nil and (s.root.Position - npc.root.Position).Magnitude < W.Hear then
			case.nextPlea = now + rng:NextNumber(W.PleaMin, W.PleaMax)
			SmallTalkService.speak(
				s.player,
				npc.model,
				if case.hostile[s.player] then Lines.foePlea else Lines.plea
			)
			return
		end
	end
end

function WoundedService.init()
	AIService.Fell:Connect(fell)
	AIService.Perished:Connect(perished)
	PlayerService.Reset:Connect(function()
		AIService.clearWounded() -- новая игра или загрузка: раненых в сохранении нет
		table.clear(cases)
	end)
end

function WoundedService.start()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local now = os.clock()
			for npc, case in cases do
				local down = npc.down
				if npc.model.Parent == nil then
					cases[npc] = nil
				elseif down then
					if now >= down.till then
						AIService.expire(npc)
					else
						plead(npc, case, now)
					end
				end
			end
		end
	end)
end

return WoundedService
