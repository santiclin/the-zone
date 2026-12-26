--!strict
-- Арена у «Перекрёстка». Бой назначает Арни (задание arena_*), на ринг выпускают у ворот.
-- Дерутся выданным снаряжением: своё лежит в Session.held, его же видит сохранение.
-- Проигравшего выносят живым, со всеми его вещами; бой можно повторить.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tags = require(ReplicatedStorage.Zone.Shared.Tags)
local Config = require(ReplicatedStorage.Zone.Shared.Config)
local Arena = require(ServerStorage.ZoneServer.Data.Arena)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)
local VitalsService = require(script.Parent.VitalsService)
local AIService = require(script.Parent.AIService)
local QuestService = require(script.Parent.QuestService)

type Session = PlayerService.Session
type Bout = {
	s: Session,
	fight: Arena.Fight,
	foes: { AIService.Npc },
	left: number,
	phase: "Ready" | "Fight" | "Won",
}

local ArenaService = {}

local C = Config.Arena
local bout: Bout? = nil
local openAt = 0 -- ворота открываются не сразу: кнопка, которой ушли с ринга, ещё зажата
local rng = Random.new()

local function points(role: string): { CFrame }
	local out: { CFrame } = {}
	for _, inst in Markers.all(Tags.ArenaPoint) do
		if inst:IsA("BasePart") and Markers.str(inst, "Role") == role then
			table.insert(out, inst.CFrame)
		end
	end
	return out
end

local function sound(name: string)
	for _, inst in Markers.all(Tags.Arena) do
		local s = inst:FindFirstChild(name)
		if s and s:IsA("Sound") then
			s:Play()
		end
	end
end

local function inside(position: Vector3): boolean
	for _, inst in Markers.all(Tags.Arena) do
		if inst:IsA("BasePart") and Markers.contains(inst, position) then
			return true
		end
	end
	return false
end

-- Руки пусты, перезарядка и заклинивание остались с прежним снаряжением.
local function swapped(s: Session)
	s.reloadToken += 1
	s.reloading = false
	s.jammed = {}
	s.busyUntil = 0
	s.interaction = nil
	if s.humanoid then
		s.humanoid.Health = math.max(1, s.profile.stats.health)
	end
	InventoryService.changed(s)
	PlayerService.markDirty(s, "State")
end

local function giveBack(s: Session)
	local held = s.held
	if held == nil then
		return
	end
	s.held = nil
	held.inventory.money = s.profile.inventory.money
	s.profile.inventory = held.inventory
	s.profile.stats = held.stats
	swapped(s)
end

local function clearRing(b: Bout)
	for _, npc in b.foes do
		npc.onRemoved = nil
		AIService.despawn(npc)
		if npc.model.Parent then
			npc.model:Destroy() -- тела с ринга уносят
		end
	end
	table.clear(b.foes)
end

local function out(s: Session)
	openAt = os.clock() + C.GatePause
	local exit = points("Exit")[1]
	if exit then
		PlayerService.teleport(s, exit)
	end
end

local function lose(b: Bout, text: string)
	if bout ~= b then
		return
	end
	bout = nil
	giveBack(b.s)
	clearRing(b)
	sound("Gong")
	out(b.s)
	PlayerService.notify(b.s.player, "Warning", text, 6)
end

local function win(b: Bout)
	if bout ~= b or b.phase ~= "Fight" then
		return
	end
	b.phase = "Won"
	b.s.profile.stats.bleeding = 0 -- победителя перевязывают
	sound("Gong")
	sound("Cheer")
	PlayerService.notify(b.s.player, "Quest", "Победа! Бой «" .. b.fight.title .. "» ваш", 5)
	QuestService.recordEvent(b.s, b.fight.id)
	task.delay(C.VictoryPause, function()
		if bout ~= b then
			return
		end
		bout = nil
		giveBack(b.s)
		clearRing(b)
		out(b.s)
	end)
end

local function release(b: Bout): boolean
	local gates = points("Foe")
	local player = b.s.player
	local index = rng:NextInteger(1, #gates)
	for _, group in b.fight.foes do
		local a = Npcs.get(group.archetype)
		for _ = 1, if a then group.count else 0 do
			index = index % #gates + 1
			local npc = AIService.spawn(a :: any, gates[index].Position, {
				radius = C.RingRadius,
				anchor = gates[index].Position,
				bout = player,
				onRemoved = function(_, died)
					if bout ~= b then
						return
					end
					b.left -= 1
					if died and b.left <= 0 then
						win(b)
					end
				end,
			})
			if npc then
				b.left += 1
				table.insert(b.foes, npc)
				if b.s.root then
					AIService.sic(npc, player, b.s.root.Position)
				end
			end
		end
	end
	return b.left > 0
end

local function enter(player: Player)
	local s = PlayerService.alive(player)
	if s == nil or s.held or os.clock() < openAt then
		return
	end
	if bout then
		PlayerService.notify(player, "Info", "Ринг занят. Подождите конца боя")
		return
	end
	local fight, won = Arena.booked(s.profile.quests)
	if fight == nil then
		PlayerService.notify(
			player,
			"Info",
			"Ворота закрыты. О боях договариваются с Арни",
			5
		)
		return
	end
	if won then
		PlayerService.notify(player, "Info", "Этот бой уже выигран. Приз у Арни", 5)
		return
	end
	local starts = points("Player")
	if #starts == 0 or #points("Foe") == 0 then
		PlayerService.notify(player, "Warning", "Арена закрыта")
		return
	end
	local b: Bout = { s = s, fight = fight, foes = {}, left = 0, phase = "Ready" }
	bout = b
	local own = s.profile.inventory
	s.held = { inventory = own, stats = table.clone(s.profile.stats) }
	s.profile.inventory = Arena.outfit(fight)
	s.profile.inventory.money = own.money -- кошелёк при себе
	local st = s.profile.stats
	st.health = st.maxHealth
	st.stamina = Config.Survival.MaxStamina
	st.bleeding = 0
	st.radiation = 0
	swapped(s)
	PlayerService.notify(
		player,
		"Quest",
		("Бой «%s». Свои вещи вы сдали, снаряжение выдано"):format(fight.title),
		C.Countdown
	)
	PlayerService.teleport(s, starts[1])
	task.wait(C.Countdown)
	if bout ~= b then
		return
	end
	b.phase = "Fight"
	if not release(b) then
		lose(b, "Противник не вышел. Бой перенесён")
		return
	end
	sound("Gong")
	PlayerService.notify(player, "Danger", "Гонг! Бой начался", 3)
end

local function leave(player: Player)
	local b = bout
	if b and b.s.player == player then
		if b.phase ~= "Won" then
			lose(b, "Вы ушли с ринга. Бой можно повторить")
		end
		return
	end
	local s = PlayerService.alive(player)
	if s then
		out(s)
	end
end

function ArenaService.init()
	VitalsService.knockout = function(s)
		if s.held == nil then
			return false
		end
		local b = bout
		if b and b.s == s and b.phase == "Won" then
			s.profile.stats.health = 1 -- победа уже засчитана
			return true
		end
		if b and b.s == s then
			lose(b, "Вас вынесли с ринга. Вещи при вас, бой можно повторить")
		else
			giveBack(s)
			out(s)
		end
		return true
	end
	PlayerService.Removing:Connect(function(s)
		local b = bout
		if b and b.s == s then
			bout = nil -- вещи не возвращаем: сохранение само берёт их из held
			clearRing(b)
		end
	end)
	PlayerService.Reset:Connect(function(s)
		local b = bout
		if b and b.s == s then
			bout = nil
			clearRing(b)
		end
	end)
	Markers.each(Tags.ArenaPoint, function(inst)
		local role = Markers.str(inst, "Role")
		if role ~= "Gate" and role ~= "Leave" then
			return
		end
		local prompt = Markers.prompt(inst, {
			kind = "Interact",
			action = if role == "Gate" then "Выйти на ринг" else "Уйти с ринга",
			object = "Арена",
			holdDuration = if role == "Gate" then 0.6 else 1.5,
			distance = 9,
		})
		if prompt then
			Markers.triggered(prompt, if role == "Gate" then enter else leave)
		end
	end)
end

function ArenaService.start()
	task.spawn(function()
		while true do
			task.wait(1)
			-- персонажа унесло с ринга мимо ворот: бой не выигран, вещи возвращаются
			local b = bout
			local root = b and b.s.root
			if b == nil or b.phase ~= "Fight" or root == nil or root.Parent == nil then
				continue
			end
			if not inside(root.Position) then
				lose(b, "Вы оказались вне ринга. Бой можно повторить")
				continue
			end
			-- отсидеться за блоком нельзя: потерявший игрока противник идёт его искать
			for _, npc in b.foes do
				if npc.alive and npc.target == nil then
					AIService.sic(npc, b.s.player, root.Position)
				end
			end
		end
	end)
end

return ArenaService
