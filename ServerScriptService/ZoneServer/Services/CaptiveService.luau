--!strict
-- Пленный на карте (тег Zone_Captive): сидит связанный, отдаёт вещь, после освобождения сам уходит в лагерь и остаётся там.
-- Своего сохранения у него нет: где он сейчас, решают шаги задания игрока (TakeId, FreeId).
-- Escort: сам дороги не знает и идёт за игроком, пока тот не доведёт его до места (событие «Escort:<GuestId>»).

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Tags = require(ReplicatedStorage.Zone.Shared.Tags)
local Guests = require(ServerStorage.ZoneServer.Data.Guests)
local Quests = require(ServerStorage.ZoneServer.Data.Quests)
local QuestLogic = require(ServerStorage.ZoneServer.Core.QuestLogic)

local Markers = require(script.Parent.Parent.Lib.Markers)
local AIService = require(script.Parent.AIService)
local PlayerService = require(script.Parent.PlayerService)
local QuestService = require(script.Parent.QuestService)
local SmallTalkService = require(script.Parent.SmallTalkService)

type Session = PlayerService.Session

local CaptiveService = {}

local PACE = 13 -- бежит домой, studs/с
local SEATED = 0.67 -- та же посадка, что у людей у костра (AIService)
local STEP = 4 -- за сколько секунд надо дойти до следующей точки пути
-- Запас от стен при каждой новой попытке: в узкие двери проходит только малый. Потом пленный добирается сам, вне глаз игрока.
local TRIES = { 1.6, 1, 0.5, 1, 0.5, 0.5 }
local SEEN = 90 -- ближе этого переставлять его нельзя: игрок увидит
local TICK = 0.6
local BESIDE = 9 -- ближе к игроку не подходит
local HEARS = 75 -- дальше этого он игрока потерял: стоит и ждёт
local ARRIVED = 26 -- столько до места, когда дорога закончена
local CRUMB = 7 -- через сколько studs запоминается путь игрока
local STUCK = 6 -- столько секунд на месте, и он догоняет по следам

type Stage = "Bound" | "Take" | "Untie" | "Follow" | "Walking" | "Home"
type Captive = {
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	guest: Guests.Guest,
	name: string,
	prompt: ProximityPrompt,
	seat: CFrame, -- точка пола, где он сидит
	home: CFrame,
	stand: number, -- HipHeight стоя
	escort: string?, -- событие, когда игрок его довёл
	stage: Stage,
	trip: number, -- номер дороги: загрузка сохранения отменяет прежнюю
}
local captives: { Captive } = {}

local function put(c: Captive, floor: CFrame, seated: boolean)
	local half = c.root.Size.Y / 2
	local hip = if seated then (c.stand + half) * SEATED - half else c.stand
	c.root.AssemblyLinearVelocity = Vector3.zero
	c.root.Anchored = true
	c.humanoid.HipHeight = hip
	c.root.CFrame = floor + Vector3.new(0, hip + half, 0)
end

local function setStage(c: Captive, stage: Stage)
	c.stage = stage
	local p = c.prompt
	p.Enabled = stage ~= "Walking"
	p.HoldDuration = if stage == "Untie" then 2.5 elseif stage == "Take" then 1 else 0
	p.ActionText = if stage == "Untie"
		then "Развязать"
		elseif stage == "Take" then Markers.str(c.model, "TakeText", "Забрать флешку")
			or "Забрать флешку"
		else "Поговорить"
	local up = stage == "Home" or stage == "Walking" or stage == "Follow"
	c.model:SetAttribute("ZoneState", if up then "Idle" else "Rest")
	c.model:SetAttribute(
		"ZoneAct",
		if stage == "Home" then Markers.str(c.model, "HomeAct", "") elseif up then "" else "Bound"
	)
end

local function did(s: Session, c: Captive, attribute: string): boolean
	local target = Markers.str(c.model, attribute)
	return target ~= nil and QuestLogic.did(s.profile.quests, Quests.all(), "Interact", target)
end

local function boundStage(s: Session, c: Captive): Stage
	local quest = Markers.str(c.model, "QuestId", "") or ""
	if s.profile.quests.active[quest] == nil then
		return "Bound"
	end
	return if did(s, c, "TakeId") then "Untie" else "Take"
end

local function arrive(c: Captive)
	c.trip += 1
	put(c, c.home, false)
	setStage(c, "Home")
end

-- Развязан, но до места ещё не доведён.
local function lost(s: Session, c: Captive): boolean
	return c.escort ~= nil and not QuestLogic.did(s.profile.quests, Quests.all(), "Event", c.escort)
end

local lead: (c: Captive) -> ()

-- Поставить туда, где он должен быть по журналу игрока.
local function restore(s: Session)
	for _, c in captives do
		SmallTalkService.hush(c.model)
		if did(s, c, "FreeId") then
			if lost(s, c) then
				task.spawn(lead, c)
			else
				arrive(c)
			end
		else
			c.trip += 1
			put(c, c.seat, true)
			setStage(c, boundStage(s, c))
		end
	end
end

local function watched(at: Vector3): boolean
	for _, s in PlayerService.all() do
		if s.root and (s.root.Position - at).Magnitude < SEEN then
			return true
		end
	end
	return false
end

-- Пройти по точкам пути. false: застрял, путь нужен новый.
local function follow(c: Captive, trip: number, points: { PathWaypoint }): boolean
	for i = 2, #points do
		local to = points[i]
		if to.Action == Enum.PathWaypointAction.Jump then
			c.humanoid.Jump = true
		end
		c.humanoid:MoveTo(to.Position)
		local deadline = os.clock() + STEP
		while ((to.Position - c.root.Position) * Vector3.new(1, 0, 1)).Magnitude > 1.6 do
			task.wait(0.05)
			if c.trip ~= trip then
				return true
			end
			if os.clock() > deadline then
				return false
			end
		end
	end
	return true
end

-- Встать и пойти. false: за это время всё переиграли.
local function rise(c: Captive, stage: Stage): (boolean, number)
	c.trip += 1
	local trip = c.trip
	setStage(c, stage)
	put(c, c.seat, false)
	task.wait(0.9) -- встаёт, разминает руки
	if c.trip ~= trip then
		return false, trip
	end
	c.root.Anchored = false
	pcall(function()
		c.root:SetNetworkOwner(nil)
	end)
	c.humanoid.WalkSpeed = PACE
	return true, trip
end

-- Дойти до своего места и остаться там.
local function walkHome(c: Captive, trip: number)
	for _, radius in TRIES do
		local path = PathfindingService:CreatePath({ AgentRadius = radius, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function()
			path:ComputeAsync(c.root.Position, c.home.Position)
		end)
		if c.trip ~= trip then
			return
		end
		if ok and path.Status == Enum.PathStatus.Success then
			local done = follow(c, trip, path:GetWaypoints())
			if c.trip ~= trip then
				return
			end
			if done then
				arrive(c)
				return
			end
		end
	end
	-- пути нет: на глазах у игрока не исчезает
	c.root.AssemblyLinearVelocity = Vector3.zero
	while c.trip == trip and (watched(c.root.Position) or watched(c.home.Position)) do
		task.wait(1)
	end
	if c.trip == trip then
		arrive(c)
	end
end

local function goHome(c: Captive)
	local ok, trip = rise(c, "Walking")
	if ok then
		walkHome(c, trip)
	end
end

-- Одна фраза субтитром, как у любого прохожего. Слова по делу ждут, пока он договорит прежние.
local function say(player: Player, c: Captive, ...: string)
	SmallTalkService.speak(player, c.model, { ... }, c.stage ~= "Home")
end

-- За кем он идёт: живой игрок рядом, который его развязал.
local function leaderOf(c: Captive): Session?
	for _, s in PlayerService.all() do
		if s.loaded and s.root and PlayerService.alive(s.player) and did(s, c, "FreeId") then
			if (s.root.Position - c.root.Position).Magnitude < HEARS then
				return s
			end
		end
	end
	return nil
end

-- Шаг за игроком: путь считается заново каждый раз, потому что цель не стоит.
local function stepTo(c: Captive, trip: number, goal: Vector3)
	for _, radius in { 1.6, 0.5 } do
		local path = PathfindingService:CreatePath({ AgentRadius = radius, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function()
			path:ComputeAsync(c.root.Position, goal)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			local until_ = os.clock() + TICK
			local points = path:GetWaypoints()
			for i = 2, #points do
				if points[i].Action == Enum.PathWaypointAction.Jump then
					c.humanoid.Jump = true
				end
				c.humanoid:MoveTo(points[i].Position)
				while ((points[i].Position - c.root.Position) * Vector3.new(1, 0, 1)).Magnitude > 1.6 do
					task.wait(0.05)
					if c.trip ~= trip or os.clock() > until_ then
						return
					end
				end
			end
			return
		end
	end
	c.humanoid:MoveTo(goal)
	task.wait(TICK)
end

lead = function(c: Captive)
	local ok, trip = rise(c, "Follow")
	if not ok then
		return
	end
	local crumbs: { Vector3 } = {} -- где прошёл игрок: там точно можно пройти
	local still, last = os.clock(), c.root.Position
	local following = false
	while c.trip == trip do
		if (c.root.Position - c.home.Position).Magnitude < ARRIVED then
			for _, s in PlayerService.all() do
				if s.loaded and did(s, c, "FreeId") then
					QuestService.recordEvent(s, c.escort or "")
					say(s.player, c, c.guest.arrived or c.guest.free)
				end
			end
			setStage(c, "Walking")
			walkHome(c, trip)
			return
		end
		local s = leaderOf(c)
		local goal = if s and s.root then s.root.Position else nil
		if (goal ~= nil) ~= following then
			following = goal ~= nil
			for _, other in PlayerService.all() do
				PlayerService.markDirty(other, "Quests") -- метка на карте: он сам или место, куда его вести
			end
		end
		if goal then
			local tail = crumbs[#crumbs]
			if #crumbs == 0 or (tail - goal).Magnitude > CRUMB then
				table.insert(crumbs, goal)
				if #crumbs > 12 then
					table.remove(crumbs, 1)
				end
			end
		end
		if (c.root.Position - last).Magnitude > 2 then
			still, last = os.clock(), c.root.Position
		end
		if goal == nil or (goal - c.root.Position).Magnitude < BESIDE then
			c.humanoid:MoveTo(c.root.Position)
			still = os.clock()
			task.wait(0.3)
		elseif os.clock() - still > STUCK and #crumbs > 1 then
			-- застрял за забором: выходит на след игрока, за его спиной
			local back = crumbs[math.max(1, #crumbs - 2)]
			c.root.CFrame = CFrame.new(back + Vector3.new(0, 0.5, 0))
			c.root.AssemblyLinearVelocity = Vector3.zero
			still = os.clock()
			task.wait(0.2)
		else
			stepTo(c, trip, goal)
		end
	end
end

local function use(player: Player, c: Captive)
	local s = PlayerService.alive(player)
	if s == nil or s.held then
		return
	end
	if c.stage == "Home" then
		say(player, c, table.unpack(c.guest.home))
		return
	end
	if c.stage == "Follow" then
		say(player, c, c.guest.follow or c.guest.free)
		return
	end
	local stage: Stage = boundStage(s, c)
	if stage == "Take" then
		QuestService.interact(s, Markers.str(c.model, "TakeId", "") or "")
		setStage(c, boundStage(s, c))
		say(player, c, c.guest.take)
	elseif stage == "Untie" then
		local left = AIService.holders(Markers.str(c.model, "Garrison", "") or "")
		if left and left > 0 then
			say(player, c, c.guest.early)
			return
		end
		QuestService.interact(s, Markers.str(c.model, "FreeId", "") or "")
		say(player, c, c.guest.free)
		task.spawn(if c.escort then lead else goHome, c)
	else
		say(player, c, c.guest.hello)
	end
end

local function register(inst: Instance)
	local guest = Guests.get(Markers.str(inst, "GuestId"))
	local home = inst:GetAttribute("HomeAt")
	if not inst:IsA("Model") or guest == nil or typeof(home) ~= "CFrame" then
		warn("[Zone] пленный без GuestId или HomeAt: " .. inst:GetFullName())
		return
	end
	local root = inst:FindFirstChild("HumanoidRootPart")
	local humanoid = inst:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) then
		return
	end
	local name = Markers.str(inst, "DisplayName", "Пленный") or "Пленный"
	local prompt =
		Markers.prompt(inst, { kind = "Captive", action = "Поговорить", object = name, distance = 7 })
	if prompt == nil then
		return
	end
	humanoid.BreakJointsOnDeath = false
	for _, state in
		{ Enum.HumanoidStateType.Climbing, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll }
	do
		humanoid:SetStateEnabled(state, false)
	end
	local c: Captive = {
		model = inst,
		root = root,
		humanoid = humanoid,
		guest = guest,
		name = name,
		prompt = prompt,
		seat = root.CFrame - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0),
		home = home,
		stand = humanoid.HipHeight,
		escort = if Markers.bool(inst, "Escort", false) then "Escort:" .. guest.id else nil,
		stage = "Bound",
		trip = 0,
	}
	table.insert(captives, c)
	put(c, c.seat, true)
	setStage(c, "Bound")
	Markers.triggered(prompt, function(player)
		use(player, c)
	end)
end

-- Ведёт ли игрок кого-то за собой прямо сейчас.
function CaptiveService.leads(s: Session): boolean
	for _, c in captives do
		if c.stage == "Follow" and leaderOf(c) == s then
			return true
		end
	end
	return false
end

function CaptiveService.init()
	Markers.each(Tags.Captive, register)
	PlayerService.Loaded:Connect(restore)
	PlayerService.Reset:Connect(restore)
end

-- Задание могли взять или бросить: подсказка меняется вместе с журналом.
function CaptiveService.start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, s in PlayerService.all() do
				if not s.loaded then
					continue
				end
				for _, c in captives do
					if c.stage ~= "Walking" and c.stage ~= "Home" and c.stage ~= "Follow" then
						local stage: Stage = boundStage(s, c)
						if stage ~= c.stage then
							setStage(c, stage)
						end
					end
				end
			end
		end
	end)
end

return CaptiveService
