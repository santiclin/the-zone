--!strict
-- Пленный на карте (тег Zone_Captive): сидит связанный, отдаёт вещь, после освобождения сам уходит в лагерь и остаётся там.
-- Своего сохранения у него нет: где он сейчас, решают шаги задания игрока (TakeId, FreeId).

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
local TraderService = require(script.Parent.TraderService)

type Session = PlayerService.Session

local CaptiveService = {}

local PACE = 13 -- бежит домой, studs/с
local SEATED = 0.67 -- та же посадка, что у людей у костра (AIService)
local STEP = 4 -- за сколько секунд надо дойти до следующей точки пути
-- Запас от стен при каждой новой попытке: в узкие двери проходит только малый. Потом пленный добирается сам, вне глаз игрока.
local TRIES = { 1.6, 1, 0.5, 1, 0.5, 0.5 }
local SEEN = 90 -- ближе этого переставлять его нельзя: игрок увидит
local TICK = 0.6

type Stage = "Bound" | "Take" | "Untie" | "Walking" | "Home"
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
		elseif stage == "Take" then "Забрать флешку"
		else "Поговорить"
	c.model:SetAttribute("ZoneState", if stage == "Home" or stage == "Walking" then "Idle" else "Rest")
	c.model:SetAttribute(
		"ZoneAct",
		if stage == "Home" then Markers.str(c.model, "HomeAct", "") elseif stage == "Walking" then "" else "Bound"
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

-- Поставить туда, где он должен быть по журналу игрока.
local function restore(s: Session)
	for _, c in captives do
		if did(s, c, "FreeId") then
			arrive(c)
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

local function goHome(c: Captive)
	c.trip += 1
	local trip = c.trip
	setStage(c, "Walking")
	put(c, c.seat, false)
	task.wait(0.9) -- встаёт, разминает руки
	if c.trip ~= trip then
		return
	end
	c.root.Anchored = false
	pcall(function()
		c.root:SetNetworkOwner(nil)
	end)
	c.humanoid.WalkSpeed = PACE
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

local function chat(player: Player, c: Captive, text: string?)
	TraderService.chat(player, c.guest.id, {
		name = c.name,
		faction = Markers.str(c.model, "Faction", "Drifters") or "Drifters",
		look = Markers.str(c.model, "Look"),
		tree = if text then { root = { text = text } } else c.guest.tree,
		where = function()
			return if c.stage == "Walking" then nil else c.root.Position
		end,
	})
end

local function use(player: Player, c: Captive)
	local s = PlayerService.alive(player)
	if s == nil or s.held then
		return
	end
	if c.stage == "Home" then
		chat(player, c, nil)
		return
	end
	local stage: Stage = boundStage(s, c)
	if stage == "Take" then
		QuestService.interact(s, Markers.str(c.model, "TakeId", "") or "")
		setStage(c, boundStage(s, c))
		chat(player, c, c.guest.take)
	elseif stage == "Untie" then
		local left = AIService.holders(Markers.str(c.model, "Garrison", "") or "")
		if left and left > 0 then
			chat(player, c, c.guest.early)
			return
		end
		QuestService.interact(s, Markers.str(c.model, "FreeId", "") or "")
		PlayerService.notify(player, "Quest", ("%s: «%s»"):format(c.name, c.guest.free), 8)
		task.spawn(goHome, c)
	else
		chat(player, c, c.guest.hello)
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
					if c.stage ~= "Walking" and c.stage ~= "Home" then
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
