--!strict
-- AI мутантов и NPC: появление по маркерам, патруль, обнаружение, преследование, атака, бегство.

local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Config = require(Shared.Config)
local Factions = require(Shared.Factions)
local Ranks = require(Shared.Ranks)

local Combat = require(ServerStorage.ZoneServer.Core.Combat)
local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local QuestLogic = require(ServerStorage.ZoneServer.Core.QuestLogic)
local Quests = require(ServerStorage.ZoneServer.Data.Quests)
local Route = require(ServerStorage.ZoneServer.Core.Route)
local Night = require(ServerStorage.ZoneServer.Core.Night)
local Alarm = require(ServerStorage.ZoneServer.Core.Alarm)
local Stealth = require(ServerStorage.ZoneServer.Core.Stealth)
local Wounded = require(ServerStorage.ZoneServer.Core.Wounded)
local People = require(ServerStorage.ZoneServer.Core.People)
local Rating = require(ServerStorage.ZoneServer.Core.Rating)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)
local NpcNames = require(ServerStorage.ZoneServer.Data.NpcNames)
local Ringleaders = require(ServerStorage.ZoneServer.Data.Ringleaders)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Markers = require(Lib.Markers)
local Signal = require(Lib.Signal)
local Rig = require(Lib.Rig)
local PlayerService = require(script.Parent.PlayerService)
local VitalsService = require(script.Parent.VitalsService)
local FactionService = require(script.Parent.FactionService)
local LootService = require(script.Parent.LootService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local AnomalyService = require(script.Parent.AnomalyService)

type Session = PlayerService.Session
type Archetype = Npcs.Archetype

export type NpcState = "Idle" | "Patrol" | "Alert" | "Chase" | "Attack" | "Cover" | "Flee" | "Rest" | "Down" | "Dead"

-- Точка карты с обитателями. Убитые сюда не возвращаются: место занимают только те, кто пришёл
-- из других мест (ALifeService), а число живых хранится в профиле.
type Spawner = {
	id: string,
	marker: Instance,
	archetype: Archetype,
	faction: string,
	count: number,
	radius: number,
	assetHint: string?,
	alive: number,
	pending: { number }, -- кто ещё подойдёт: смена на захваченной точке или боец, которому не хватило места
	awake: boolean,
	reserve: number, -- сколько живых ждёт, пока точка спит
	post: string?, -- GuardPost: бойцы поста, "Gate" — держат проход на север
	after: string?, -- WakeAfter: до этого шага задания здесь никого
	delay: number, -- WakeDelay: столько секунд после шага игроку дают перевязаться
	dueAt: number?, -- когда выйдет время WakeDelay
	quietAfter: string?, -- QuietAfter: после этого шага здесь больше никого
	assault: boolean, -- Assault: пришли за игроком, а не жить здесь
	assaultUntil: number, -- до этого времени потерявшие игрока снова идут к нему
	assaultAfter: number, -- игрок погиб: облава даёт ему прийти в себя и только потом идёт снова
	garrison: string?, -- Garrison: чьё это место, для целей «Clear:<id>»
	quest: string?, -- ForQuest: люди приходят на помощь, пока задание взято, и остаются после него
	rallyAt: Vector3?, -- RallyAt: куда идут, когда игрок подойдёт к месту сбора
	rallied: boolean,
	leaveAfter: string?, -- LeaveAfter: после этого шага задания помощники уходят
	leaveAt: Vector3?, -- LeaveAt: куда уходят и где остаются жить
	left: boolean,
}

export type SpawnOptions = {
	faction: string?,
	spawner: Spawner?,
	radius: number?,
	lifetime: number?,
	assetHint: string?,
	fromSky: boolean?, -- высота точки приблизительная: искать поверхность сверху
	must: boolean?, -- выходит, даже если людей в Зоне уже предельно много
	anchor: Vector3?, -- точка на карте: место появления должно быть видно от неё, а не за стеной
	onRemoved: ((npc: any, died: boolean) -> ())?,
	bout: Player?, -- бой на арене: противник один этот игрок
	sworn: boolean?, -- пришёл игроку на помощь: пули игрока его не ранят и не злят
	name: string?, -- имя вместо случайного
	weapon: string?, -- ствол вместо случайного
	score: number?, -- счёт в рейтинге; без него ранг даёт архетип
}

export type Wound = { position: Vector3, direction: Vector3, headshot: boolean }

type Seat = { at: Vector3, look: Vector3, leaveAt: number, reached: boolean }
type Errand = { at: Vector3, look: Vector3, leaveAt: number, reached: boolean } -- дойти, постоять, вернуться

export type Npc = {
	id: string,
	name: string, -- у людей своё имя, у мутантов название вида
	archetype: Archetype,
	faction: string,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	health: number,
	maxHealth: number,
	state: NpcState,
	target: Player?,
	foe: Npc?, -- враждебный NPC, с которым идёт бой
	foeLastSeen: number,
	nextFoeScan: number,
	chasePos: Vector3, -- где NPC был, когда погоня последний раз продвинулась
	chaseSince: number,
	chaseTick: number,
	chaseTarget: any, -- за кем погоня: при смене цели отсчёт начинается заново
	scanOffset: number,
	ignored: { [any]: number }, -- недостижимая цель (Player или Npc) -> до какого времени
	coverUntil: number,
	nextCoverAt: number,
	onRemoved: ((npc: any, died: boolean) -> ())?,
	lastSeen: number,
	lastKnown: Vector3?,
	home: Vector3,
	slot: Vector3, -- своё место в строю: у отряда дом общий, а стоять в одной точке нельзя
	radius: number,
	goal: Vector3?,
	dest: Vector3?, -- куда NPC идёт сейчас
	sent: Vector3?, -- последняя точка, отданная Humanoid
	sentAt: number,
	route: { Route.Point }?, -- обход препятствия
	routeIndex: number,
	routeGoal: Vector3,
	nextPathAt: number,
	stallPos: Vector3, -- где NPC был при последней проверке движения
	stallAt: number,
	hopPos: Vector3, -- где в последний раз прыгал, чтобы сдвинуться
	hopAt: number,
	needPath: boolean, -- цель может быть на другом этаже: не верить прямой линии
	shelters: { Vector3 }?, -- укрытия на время выброса, от ближнего к дальнему
	shelterIndex: number,
	pathing: boolean,
	nearPlayer: boolean,
	nextNearCheck: number,
	hazards: { AnomalyService.Hazard }, -- аномалии поблизости
	skirtSide: number?, -- с какой стороны обходит аномалию
	nextMoveAt: number,
	lastAttack: number,
	aimAt: Player?, -- в кого целится, с какого момента и когда стрелял последний раз
	aimSince: number,
	aimTick: number,
	burst: number, -- сколько выстрелов осталось в очереди
	fleeUntil: number,
	broke: boolean, -- уже бежал в этом бою: второй раз стрелок не бежит
	waitGoal: Vector3?, -- дойти до цели нельзя: ждёт, глядя на эту точку
	turner: AlignOrientation, -- поворачивает тело к watch
	watch: Vector3?, -- куда смотреть, стоя или отступая боком; nil — по ходу движения
	clearAt: number, -- когда цель последний раз была на линии огня
	hurtAt: number,
	dodgeUntil: number,
	nextDodgeAt: number,
	reach: number, -- доля дальности, с которой стреляет: у каждого своя, чтобы не сбиваться в кучу
	onFoe: boolean, -- сейчас занят враждебным NPC, а не игроком
	staggerUntil: number, -- ранен: пошатнулся, не стреляет и не бежит
	nextStagger: number,
	wound: Wound?, -- последнее попадание, для падения тела
	seat: Seat?, -- место у костра, куда NPC идёт или где сидит
	nextRestAt: number,
	nextRegenAt: number,
	camping: boolean, -- отряд встал на ночёвку: от костра надолго не отходит
	errand: Errand?,
	standHip: number, -- HipHeight стоящего
	pace: number, -- нужная скорость; WalkSpeed подходит к ней постепенно
	nextSpread: number,
	aside: Vector3?, -- куда отходит от соседа
	huntedBy: Player?, -- за кем гнался последним: приведённый к своим засчитывается этому игроку
	huntUntil: number, -- гонится за игроком: мирный лагерь его не останавливает и не защищает
	strikes: number, -- сколько раз замахнулся: по смене числа клиент показывает удар
	aggro: { [Player]: number },
	joinAt: { [Player]: number }, -- с какого момента вступает в бой с игроком, которого заметил товарищ
	caller: Npc?, -- кто поднял тревогу
	rouse: Vector3?, -- вот-вот вступит: остановился и повернулся на шум
	spawner: Spawner?,
	expiresAt: number?,
	listen: { player: Player, till: number }?, -- игрок с ним разговаривает
	den: { home: Vector3, till: number }?, -- вышел на охоту: где его логово и когда пора назад
	finds: { string }, -- артефакты, найденные NPC в аномалиях по пути
	artTarget: { holder: Instance, pos: Vector3, since: number }?, -- замеченный артефакт, к которому идёт NPC
	nextArtScan: number,
	alive: boolean,
	stealthParts: { BasePart },
	bout: Player?, -- боец арены: ни с кем другим не дерётся, добычи с него нет
	sworn: boolean?, -- SpawnOptions.sworn
	slayer: Player?, -- игрок, которому засчитана его смерть
	slayerName: string?, -- кто его добил, если это был не игрок
	chat: { at: Vector3, till: number }?, -- разговаривает с соседом: стоит и смотрит на него
	staunch: boolean, -- раненым не бывает: арена, финал, командиры
	down: { till: number, safe: number }?, -- лежит раненый: когда умрёт и с какого момента его можно добить
	spared: boolean?, -- спасённый: ни с кем не дерётся, уходит
	goneAt: number, -- с этого момента спасённый пропадает и недалеко от игрока
	waryUntil: number, -- рядом нашли тело: не отдыхает и глядит по сторонам
}

local AIService = {}

-- (killer: Player?, archetypeId, faction, position)
AIService.NpcKilled = Signal.new() :: Signal.Signal<Player?, string, string, Vector3>
-- Раненый упал: сразу после этого придёт NpcKilled, убитым он считается уже сейчас.
AIService.Fell = Signal.new() :: Signal.Signal<Npc>
-- Раненый или спасённый умер. NpcKilled за него второй раз не приходит.
AIService.Perished = Signal.new() :: Signal.Signal<Npc, Player?>
-- Тело легло: приходит за каждого умершего ровно один раз.
AIService.Died = Signal.new() :: Signal.Signal<Npc>
-- Место, где раненых не бывает (финальный бой). Ставит FinaleService.
AIService.merciless = (function()
	return false
end) :: (position: Vector3) -> boolean
AIService.fallChance = Config.Wounded.Chance -- меняет только DevService
-- Стрелок занят гранатой и должен стоять. Ставит GrenadeService.
AIService.lob = (
	function()
		return false
	end
) :: (npc: Npc, s: Session, goal: Vector3, visible: boolean, now: number) -> boolean

-- Тактика: куда стать, когда выглянуть, где искать. Ставит TacticsService.
export type Contact = {
	id: any, -- Player или Npc
	at: Vector3, -- где противник; если его не видно, то где видели последний раз
	visible: boolean,
	dist: number,
	busy: boolean, -- перезаряжается или лечится
}
export type Order = {
	go: Vector3?,
	pace: number,
	look: Vector3?, -- nil: бежит, глядя по ходу
	fire: boolean,
	spray: Vector3?, -- бить очередями сюда, противника не видя
	state: NpcState,
}
AIService.tactics = (function()
	return nil
end) :: (npc: Npc, contact: Contact, now: number) -> Order?
AIService.lost = (function() end) :: (npc: Npc, at: Vector3, now: number) -> () -- противник пропал
AIService.comb = (function()
	return nil, nil
end) :: (npc: Npc, now: number) -> (Vector3?, Vector3?)
AIService.prowl = (function(_npc, _id, at)
	return at
end) :: (npc: Npc, id: any, at: Vector3, now: number) -> Vector3
AIService.darting = (function()
	return false
end) :: (npc: Npc, now: number) -> boolean

-- Нашёл тело или насторожен: куда идти или, стоя, куда смотреть. Ставит BodyService.
AIService.wary = (function()
	return nil, nil
end) :: (npc: Npc, now: number) -> (Vector3?, Vector3?)

local A = Config.AI
local A_TOLERANCE = Config.Combat.AimTolerance
local npcs: { [string]: Npc } = {}
local fallen: { [string]: Npc } = {} -- лежащие раненые: для ИИ их нет, их видят только пули и WoundedService
local spawners: { Spawner } = {}
local nextId = 0
local folder: Folder
local rng = Random.new()

type Noise = { position: Vector3, radius: number, player: Player, time: number }
local noises: { Noise } = {}

-- Сколько занимает один шаг ИИ (для проверки нагрузки): среднее и худшее с прошлого вопроса, мс.
local spent, worst, ticks = 0, 0, 0
function AIService.load(): { npcs: number, average: number, worst: number, ticks: number }
	local out =
		{ npcs = AIService.count(), average = spent / math.max(1, ticks) * 1000, worst = worst * 1000, ticks = ticks }
	spent, worst, ticks = 0, 0, 0
	return out
end

function AIService.count(): number
	local n = 0
	for _ in npcs do
		n += 1
	end
	return n
end

function AIService.get(id: string): Npc?
	return npcs[id]
end

function AIService.all(): { [string]: Npc }
	return npcs
end

-- В кого можно попасть: живой или лежащий раненый.
function AIService.mortal(npc: Npc): boolean
	return npc.alive or npc.down ~= nil
end

-- Живые и раненые не дальше radius от точки: кого достанет взрыв.
function AIService.within(center: Vector3, radius: number): { Npc }
	local out: { Npc } = {}
	for _, list in { npcs, fallen } do
		for _, npc in list do
			if AIService.mortal(npc) and (npc.root.Position - center).Magnitude < radius then
				table.insert(out, npc)
			end
		end
	end
	return out
end

-- NPC по любой части модели.
function AIService.fromPart(part: Instance): Npc?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		local id = model:GetAttribute("NpcId")
		if type(id) == "string" then
			return npcs[id] or fallen[id]
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- Указать NPC противника: идёт туда, где тот сейчас, дальше действует по тому, что видит и слышит.
function AIService.sic(npc: Npc, player: Player, position: Vector3)
	npc.target = player
	npc.lastKnown = position
	npc.lastSeen = os.clock()
end

function AIService.noise(position: Vector3, radius: number, player: Player)
	table.insert(noises, { position = position, radius = radius, player = player, time = os.clock() })
end

-- ============================================================ модель

local function findAsset(names: { string? }): Model?
	local assets = ServerStorage:FindFirstChild("ZoneWorldAssets")
	if assets == nil then
		return nil
	end
	for _, folderName in { "MutantModels", "NPCModels" } do
		local f = assets:FindFirstChild(folderName)
		if f then
			for _, name in names do
				if name then
					local m = f:FindFirstChild(name)
					if
						m
						and m:IsA("Model")
						and m:FindFirstChildOfClass("Humanoid")
						and m:FindFirstChild("HumanoidRootPart")
					then
						return m
					end
				end
			end
		end
	end
	return nil
end

local function buildFallback(a: Archetype): Model
	local model = Instance.new("Model")
	local size = a.body.size
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = size
	root.Color = a.body.color
	root.Material = Enum.Material.SmoothPlastic
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.CanCollide = true
	root.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Color = a.body.color:Lerp(Color3.new(0, 0, 0), 0.25)
	head.Material = Enum.Material.SmoothPlastic
	head.CanCollide = false
	head.Massless = true
	if a.body.quadruped then
		head.Size = Vector3.new(size.X * 0.7, size.Y * 0.7, size.X * 0.8)
		head.CFrame = root.CFrame * CFrame.new(0, size.Y * 0.2, -size.Z / 2 - head.Size.Z / 2 + 0.1)
	else
		head.Size = Vector3.new(size.X * 0.6, size.X * 0.6, size.X * 0.6)
		head.CFrame = root.CFrame * CFrame.new(0, size.Y / 2 + head.Size.Y / 2, 0)
	end
	head.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = root

	-- «глаза», чтобы было видно, куда смотрит
	local eye = Instance.new("Part")
	eye.Name = "Eyes"
	eye.Size = Vector3.new(head.Size.X * 0.8, head.Size.Y * 0.18, 0.1)
	eye.Material = Enum.Material.Neon
	eye.Color = if a.kind == "Mutant" then Color3.fromRGB(255, 60, 40) else Color3.fromRGB(230, 230, 200)
	eye.CanCollide = false
	eye.CanQuery = false
	eye.Massless = true
	eye.CFrame = head.CFrame * CFrame.new(0, head.Size.Y * 0.15, -head.Size.Z / 2 - 0.05)
	eye.Parent = model
	local w2 = Instance.new("WeldConstraint")
	w2.Part0 = head
	w2.Part1 = eye
	w2.Parent = head

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = if a.body.quadruped then 0.8 else 1.2
	humanoid.Parent = model
	model.PrimaryPart = root
	return model
end

-- Модели из ZoneWorldAssets могут быть собраны как статичные (Anchored).
-- Humanoid двигает только незакреплённую сборку: снимаем Anchored и
-- приваривать к корню всё, что не соединено с ним суставами.
-- NPC проходят друг сквозь друга: столкнувшись, двое сцеплялись намертво. Расходятся они сами, см. spread.
local GROUP = "ZoneNpc"
local BODIES = "ZoneBody" -- тела убитых у клиента

local function prepareAsset(model: Model, root: BasePart)
	local parts: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			table.insert(parts, d)
		end
	end
	-- граф суставов внутри модели (GetConnectedParts вне Workspace не работает)
	local edges: { [BasePart]: { BasePart } } = {}
	local function link(a: any, b: any)
		if typeof(a) == "Instance" and typeof(b) == "Instance" and a:IsA("BasePart") and b:IsA("BasePart") then
			edges[a] = edges[a] or {}
			edges[b] = edges[b] or {}
			table.insert(edges[a], b)
			table.insert(edges[b], a)
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("JointInstance") then
			link(d.Part0, d.Part1)
		elseif d:IsA("WeldConstraint") then
			link(d.Part0, d.Part1)
		elseif d:IsA("RigidConstraint") or d:IsA("AnimationConstraint") then
			local a, b = d.Attachment0, d.Attachment1
			-- крепление может лежать внутри кости, поэтому ищем деталь выше по дереву
			link(a and a:FindFirstAncestorWhichIsA("BasePart"), b and b:FindFirstAncestorWhichIsA("BasePart"))
		end
	end
	local connected: { [BasePart]: boolean } = { [root] = true }
	local queue: { BasePart } = { root }
	while #queue > 0 do
		local p = table.remove(queue) :: BasePart
		local neighbours: { BasePart } = edges[p] or {}
		for _, q in neighbours do
			if not connected[q] then
				connected[q] = true
				table.insert(queue, q)
			end
		end
	end
	for _, p in parts do
		if not connected[p] then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = p
			weld.Parent = p
		end
		if p ~= root then
			p.Massless = true
			p.CanCollide = false
		end
	end
	root.CanCollide = true
	root.CollisionGroup = GROUP
	model.PrimaryPart = root
end

-- Сидящий ниже стоящего: клип посадки (Client/ActorAnimator) опускает подошвы на эту долю роста корня над полом.
local SEATED = 0.67

-- Сесть или встать плавно: резкая смена высоты подбрасывала тело.
local function settle(npc: Npc, height: number)
	TweenService
		:Create(
			npc.humanoid,
			TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ HipHeight = height }
		)
		:Play()
end

local function setState(npc: Npc, state: NpcState)
	if npc.state ~= state then
		if state == "Rest" or state == "Down" then
			local half = npc.root.Size.Y / 2
			settle(npc, (npc.standHip + half) * SEATED - half)
		elseif npc.state == "Rest" or npc.state == "Down" then
			settle(npc, npc.standHip)
		end
		if state ~= "Rest" and state ~= "Patrol" and state ~= "Idle" then
			npc.seat = nil
		end
		npc.state = state
		npc.model:SetAttribute("ZoneState", state)
		if npc.archetype.stealth then
			local hidden = state == "Patrol" or state == "Idle" or state == "Alert"
			npc.model:SetAttribute("ZoneStealth", hidden)
			for _, p in npc.stealthParts do
				p.Transparency = if hidden then 0.85 else 0
			end
		end
	end
end

-- Человек в своём уме: прячется, отдыхает, разговаривает. Зомбированный этого не умеет.
local function thinking(npc: Npc): boolean
	return npc.archetype.kind == "Human" and not npc.archetype.mindless
end

-- Имена живых и ещё лежащих на карте людей. Модель удалена — имя снова свободно.
local usedNames: { [string]: Model } = {}
-- Имена людей из отрядов: случайному бойцу такое не достанется. Ставит ALifeService.
AIService.known = (function()
	return false
end) :: (name: string) -> boolean

local function nameFor(a: Archetype, faction: string, model: Model): string
	if a.kind ~= "Human" or a.mindless then
		return a.name
	end
	for name, owner in usedNames do
		if owner.Parent == nil then
			usedNames[name] = nil
		end
	end
	local taken: { [string]: any } = setmetatable({}, {
		__index = function(_: any, name: string)
			return usedNames[name] or AIService.known(name)
		end,
	}) :: any
	local name = NpcNames.pick(faction, taken, function(n)
		return rng:NextInteger(1, n)
	end)
	if name == nil then
		return a.name
	end
	usedNames[name] = model
	return name
end

-- Что у человека в руках: обычно оружие архетипа, изредка редкий ствол.
local function heldWeapon(model: Model, a: Archetype): string?
	local given = model:GetAttribute("ZoneWeapon")
	return if type(given) == "string" then given else a.attack.weaponId
end

function AIService.spawn(a: Archetype, position: Vector3, opts: SpawnOptions?): Npc?
	local o: SpawnOptions = opts or {}
	if AIService.count() >= A.MaxActiveNpcs and not o.must then
		return nil
	end
	local worn: { [string]: number } = {}
	if a.looks then
		for _, other in npcs do
			local look = other.model:GetAttribute("Look")
			if other.alive and type(look) == "string" then
				worn[look] = (worn[look] or 0) + 1
			end
		end
	end
	local look = Npcs.pickLook(a.looks, worn, function(n)
		return rng:NextInteger(1, n)
	end)
	local asset = findAsset({ o.assetHint, look, a.model, Npcs.legacyModel(a.model) })
	local model: Model = if asset then asset:Clone() else buildFallback(a)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	if asset then
		prepareAsset(model, root)
		if a.kind == "Human" then
			Rig.giveWeapon(model, root, o.weapon or Npcs.pickWeapon(a.attack, rng:NextNumber()))
		end
	end
	nextId += 1
	local id = "npc" .. tostring(nextId)
	local faction = o.faction or a.faction
	local factionDef = Factions.get(faction)

	local name = o.name or nameFor(a, faction, model)
	model.Name = name
	humanoid.MaxHealth = a.health
	humanoid.Health = a.health
	humanoid.WalkSpeed = a.walkSpeed
	humanoid.UseJumpPower = false -- высоту каждого прыжка задаёт steer
	humanoid.JumpHeight = Route.leap(0)
	humanoid.BreakJointsOnDeath = false
	-- столкнувшись, двое NPC «лезли» друг по другу на сотню studs вверх и падали оттуда
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	model:SetAttribute("NpcId", id)
	model:SetAttribute("Look", look or a.model)
	model:SetAttribute("Archetype", a.id)
	if a.mindless then
		model:SetAttribute("Gait", "Shamble")
	end
	model:SetAttribute("Faction", faction)
	model:SetAttribute(
		"DisplayName",
		name .. (if factionDef and a.kind == "Human" and not a.mindless then " (" .. factionDef.name .. ")" else "")
	)
	if a.kind == "Human" and not a.mindless and People.ranked(faction) then
		model:SetAttribute("Rank", Ranks.of(o.score or Rating.standing(a.id)).low)
	end
	model:SetAttribute("ZoneHealth", a.health)
	model:SetAttribute("ZoneMaxHealth", a.health)
	model:SetAttribute("ZoneState", "Idle")
	model:SetAttribute("ZoneWindup", a.attack.windup or 0)

	local bodyHeight = root.Size.Y / 2 + humanoid.HipHeight + root.Size.Y
	local width = math.max(root.Size.X, root.Size.Z)
	local ground = Markers.freeGround(position, o.fromSky == true, width, bodyHeight, { folder }, o.anchor, function(at)
		-- два тела в одном месте физика расталкивает с огромной скоростью
		for _, other in npcs do
			local need = 1.5 + (width + math.max(other.root.Size.X, other.root.Size.Z)) / 2
			if
				(other.root.Position - at).Magnitude < need + 4
				and ((other.root.Position - at) * Vector3.new(1, 0, 1)).Magnitude < need
			then
				return true
			end
		end
		return false
	end)
	-- Считаем от корпуса: точка привязки у моделей стоит у ног, и тело появлялось на высоту бедра выше пола.
	-- Под низкой крышей физика выталкивала его наверх.
	model:PivotTo(
		CFrame.new(ground + Vector3.new(0, root.Size.Y / 2 + humanoid.HipHeight + 0.1, 0))
			* CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0)
			* root.CFrame:ToObjectSpace(model:GetPivot())
	)
	model.Parent = folder
	CollectionService:AddTag(model, Tags.Npc)
	pcall(function()
		root:SetNetworkOwner(nil)
	end)

	local pivot = Instance.new("Attachment")
	pivot.Name = "ZoneTurn"
	pivot.Parent = root
	local turner = Instance.new("AlignOrientation")
	turner.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turner.Attachment0 = pivot
	turner.MaxTorque = 1e6
	turner.Responsiveness = 40
	turner.MaxAngularVelocity = A.TurnSpeed
	turner.Enabled = false
	turner.Parent = root

	local stealthParts: { BasePart } = {}
	if a.stealth then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and (asset == nil or d.Name ~= "HumanoidRootPart") then
				table.insert(stealthParts, d)
			end
		end
	end

	local npc: Npc = {
		id = id,
		name = name,
		archetype = a,
		faction = faction,
		model = model,
		humanoid = humanoid,
		root = root,
		health = a.health,
		maxHealth = a.health,
		state = "Idle",
		target = nil,
		foe = nil,
		foeLastSeen = 0,
		nextFoeScan = os.clock() + rng:NextNumber(0, A.FoeScanInterval),
		chasePos = ground,
		chaseSince = 0,
		chaseTick = 0,
		chaseTarget = nil,
		scanOffset = 0,
		ignored = {},
		coverUntil = 0,
		nextCoverAt = 0,
		onRemoved = o.onRemoved,
		lastSeen = 0,
		lastKnown = nil,
		home = ground,
		slot = CFrame.Angles(0, nextId * 2.399, 0).LookVector * (3 + nextId % 3 * 1.5),
		radius = o.radius or 20,
		goal = nil,
		dest = nil,
		sent = nil,
		sentAt = 0,
		route = nil,
		routeIndex = 1,
		routeGoal = ground,
		nextPathAt = 0,
		stallPos = Vector3.zero,
		stallAt = 0,
		hopPos = Vector3.zero,
		hopAt = 0,
		needPath = false,
		shelters = nil,
		shelterIndex = 1,
		pathing = false,
		nearPlayer = false,
		nextNearCheck = 0,
		hazards = {},
		nextMoveAt = os.clock() + rng:NextNumber(0, 2),
		lastAttack = 0,
		aimAt = nil,
		aimSince = 0,
		aimTick = 0,
		burst = 0,
		fleeUntil = 0,
		broke = false,
		waitGoal = nil,
		turner = turner,
		watch = nil,
		clearAt = 0,
		hurtAt = 0,
		dodgeUntil = 0,
		nextDodgeAt = 0,
		reach = rng:NextNumber(0.6, 0.88),
		onFoe = false,
		staggerUntil = 0,
		nextStagger = 0,
		wound = nil,
		seat = nil,
		nextRestAt = if o.bout then math.huge else os.clock() + rng:NextNumber(0, A.RestFirst),
		nextRegenAt = 0,
		camping = false,
		errand = nil,
		standHip = humanoid.HipHeight,
		pace = a.walkSpeed,
		nextSpread = 0,
		aside = nil,
		huntUntil = 0,
		strikes = 0,
		aggro = {},
		joinAt = {},
		caller = nil,
		rouse = nil,
		spawner = o.spawner,
		expiresAt = if o.lifetime then os.clock() + o.lifetime else nil,
		finds = {},
		artTarget = nil,
		nextArtScan = os.clock() + rng:NextNumber(2, 6),
		alive = true,
		stealthParts = stealthParts,
		bout = o.bout,
		sworn = o.sworn,
		staunch = o.must == true or o.bout ~= nil or o.sworn == true,
		down = nil,
		spared = nil,
		goneAt = 0,
		waryUntil = 0,
	}
	npcs[id] = npc
	if a.stealth then
		npc.state = "Dead" -- форсировать применение невидимости
		setState(npc, "Idle")
	end
	return npc
end

-- Не получилось сейчас: попробовать позже, а не терять место навсегда
local function retryLater(sp: Spawner, wait: number)
	table.insert(sp.pending, os.clock() + wait)
end

local function removed(npc: Npc, died: boolean)
	local callback = npc.onRemoved
	npc.onRemoved = nil
	if callback then
		callback(npc, died)
	end
end

local function despawn(npc: Npc)
	npcs[npc.id] = nil
	npc.alive = false
	removed(npc, false)
	local sp = npc.spawner
	if sp then -- провалился под карту: это не гибель, он вернётся
		sp.alive = math.max(0, sp.alive - 1)
		retryLater(sp, 30)
	end
	if npc.model.Parent then
		npc.model:Destroy()
	end
end

-- Убрать NPC без смерти, добычи и события NpcKilled (отряд ушёл в фоновую симуляцию).
function AIService.despawn(npc: Npc)
	if npc.alive then
		despawn(npc)
	end
end

-- «Лёха Черпак, опытный». У солдат, Хора и зверей рангов нет.
function AIService.title(npc: Npc): string
	local rank = npc.model:GetAttribute("Rank")
	return if type(rank) == "string" then npc.name .. ", " .. rank else npc.name
end

-- ============================================================ урон и смерть

local function unprompt(npc: Npc)
	for _, name in { "ZonePrompt_Talk", "ZonePrompt_Help" } do
		local prompt = npc.root:FindFirstChild(name)
		if prompt then
			prompt:Destroy()
		end
	end
end

-- Кому засчитать: бандита добили бродяги, но привёл его игрок.
local function blame(npc: Npc, killer: Player?): Player?
	local credit = killer or (if os.clock() < npc.huntUntil then npc.huntedBy else nil)
	npc.slayer = credit
	npc.slayerName = if credit == nil and npc.foe then npc.foe.name else nil
	return credit
end

-- Упал раненым. Для заданий, отряда и точки карты он убит уже сейчас: иначе «убей N» можно сломать,
-- вылечив последнего.
local function collapse(npc: Npc, killer: Player?)
	local now = os.clock()
	local pos = npc.root.Position
	npc.alive = false
	npcs[npc.id] = nil
	fallen[npc.id] = npc
	npc.down = { till = now + Config.Wounded.Life, safe = now + Config.Wounded.Grace }
	npc.health = 1
	npc.humanoid.Health = 1
	npc.model:SetAttribute("ZoneHealth", 1)
	npc.humanoid.WalkSpeed = 0
	npc.humanoid:MoveTo(pos)
	npc.humanoid.AutoRotate = false
	npc.turner.Enabled = false
	npc.root.CanCollide = false -- бой идёт через него, а не спотыкается
	npc.dest = nil
	npc.sent = nil
	npc.route = nil
	npc.goal = nil
	setState(npc, "Down")
	unprompt(npc)
	if npc.spawner then
		npc.spawner.alive = math.max(0, npc.spawner.alive - 1)
		npc.spawner = nil
	end
	local credit = blame(npc, killer)
	npc.foe = nil
	npc.target = nil
	removed(npc, true)
	AIService.Fell:Fire(npc)
	AIService.NpcKilled:Fire(credit, npc.archetype.id, npc.faction, pos)
end

local function die(npc: Npc, killer: Player?)
	if not AIService.mortal(npc) then
		return
	end
	local counted = npc.down ~= nil or npc.spared == true
	npc.alive = false
	npc.down = nil
	npc.turner:Destroy() -- иначе тело не ляжет
	npcs[npc.id] = nil
	fallen[npc.id] = nil
	setState(npc, "Dead")
	npc.model:SetAttribute("ZoneHealth", 0)
	npc.humanoid.Health = 0
	npc.humanoid:MoveTo(npc.root.Position)
	CollectionService:RemoveTag(npc.model, Tags.Npc)
	unprompt(npc)
	local pos = npc.root.Position
	-- тело роняет клиент: ему нужны направление и место попадания
	local wound = npc.wound
	if wound then
		npc.model:SetAttribute("ZoneFall", wound.direction)
		npc.model:SetAttribute("ZoneFallAt", wound.position)
		npc.model:SetAttribute("ZoneFallHead", wound.headshot)
	end
	Rig.lay(npc.model, npc.humanoid, npc.root, Markers.below(pos, { folder }) or pos)
	CollectionService:AddTag(npc.model, Tags.Corpse)
	npc.model:SetAttribute("DiedAt", os.time())
	if npc.spawner then
		npc.spawner.alive = math.max(0, npc.spawner.alive - 1)
	end
	local held = npc.model:FindFirstChild("Weapon")
	local weapon =
		LootService.carried(heldWeapon(npc.model, npc.archetype), if held and held:IsA("Model") then held else nil)
	if npc.bout == nil and (npc.archetype.lootTable or weapon or #npc.finds > 0) then
		local drops, money = {}, 0
		if npc.archetype.lootTable then
			drops, money = LootService.roll(npc.archetype.lootTable)
		end
		for _, artId in npc.finds do
			table.insert(drops, { id = artId, count = 1 })
		end
		local human = npc.archetype.kind == "Human" and npc.sworn == nil
		LootService.createStash(nil, drops, money, {
			note = human and rng:NextNumber() < Config.Stashes.NoteChance,
			weapon = weapon,
			kind = "Corpse",
			adornee = npc.root,
			label = AIService.title(npc),
			lifetime = A.CorpseLifetime,
			menu = npc.archetype.kind ~= "Mutant",
		})
	end
	task.delay(A.CorpseLifetime, function()
		if npc.model.Parent then
			npc.model:Destroy()
		end
	end)
	AIService.Died:Fire(npc)
	if counted then
		npc.slayer = killer or npc.slayer
		AIService.Perished:Fire(npc, killer)
		return
	end
	local credit = blame(npc, killer)
	removed(npc, true)
	if npc.bout then
		return -- победа на арене заданиям, счёту убитых и репутации не засчитывается
	end
	AIService.NpcKilled:Fire(credit, npc.archetype.id, npc.faction, pos)
end

local function playerWithin(position: Vector3, radius: number): boolean
	for _, s in PlayerService.all() do
		if s.root and (s.root.Position - position).Magnitude < radius then
			return true
		end
	end
	return false
end

-- Показать попадание тем, кто рядом: кровь, рывок тела, вскрик.
local function showWound(npc: Npc, wound: Wound, killed: boolean)
	Net.sendAll("NpcHit", npc.model, wound.position, wound.direction, wound.headshot, killed)
end

-- Урон NPC. Возвращает (нанесённый урон, убит ли).
-- Заметивший игрока поднимает своих: они вступают по одному, ближние раньше.
local function raiseAlarm(npc: Npc, player: Player, now: number)
	npc.joinAt[player] = now
	npc.caller = nil
	local mates: { Npc }, distances: { number } = {}, {}
	for _, other in npcs do
		if
			other ~= npc
			and other.alive
			and other.target ~= player
			and other.faction == npc.faction
			and other.archetype.kind == npc.archetype.kind
			and other.bout == npc.bout
		then
			local gap = (other.root.Position - npc.root.Position).Magnitude
			if gap < A.AlarmRange and Alarm.stale(other.joinAt[player], now, A.AlarmMemory) then
				table.insert(mates, other)
				table.insert(distances, gap)
			end
		end
	end
	local pace = if npc.archetype.kind == "Human" then A.AlarmHuman else A.AlarmBeast
	for i, delay in
		Alarm.queue(distances, pace, function()
			return rng:NextNumber()
		end)
	do
		mates[i].joinAt[player] = now + delay
		mates[i].caller = npc
	end
end

function AIService.damage(
	npc: Npc,
	amount: number,
	damageType: string,
	attacker: Player?,
	penetration: number?,
	attackerNpc: Npc?
): (number, boolean)
	local down = npc.down
	if down then
		if os.clock() < down.safe then
			return 0, false
		end
		die(npc, attacker)
		return amount, true
	end
	if not npc.alive or (attacker and npc.sworn) then
		return 0, false
	end
	local dmg = Combat.mitigate(amount, damageType, npc.archetype.protection, penetration)
	if attackerNpc then
		dmg *= npc.archetype.npcDamage or 1
	end
	npc.health = Combat.remaining(npc.health, dmg)
	npc.humanoid.Health = math.max(npc.health, 0.01)
	npc.model:SetAttribute("ZoneHealth", math.floor(npc.health))
	if attacker or attackerNpc then
		npc.hurtAt = os.clock()
	end
	if attackerNpc then
		local from = (npc.root.Position - attackerNpc.root.Position) * Vector3.new(1, 0, 1)
		local dir = if from.Magnitude > 0.1 then from.Unit else npc.root.CFrame.LookVector
		npc.wound = {
			position = npc.root.Position + Vector3.new(0, npc.root.Size.Y * 0.2, 0),
			direction = dir,
			headshot = false,
		}
	end
	local ordinary = damageType == "Direct" -- пуля и нож игрока (AIService.shoot)
		or (attackerNpc ~= nil and attackerNpc.archetype.kind == "Human" and damageType == "Bullet")
	local falls = npc.health <= 0
		and Wounded.falls({
			thinking = thinking(npc),
			barred = npc.staunch
				or npc.spared == true
				or (npc.spawner ~= nil and Ringleaders.get(npc.spawner.id) ~= nil)
				or AIService.merciless(npc.root.Position),
		}, {
			ordinary = ordinary,
			headshot = npc.wound ~= nil and npc.wound.headshot,
		}, AIService.fallChance, rng:NextNumber())
	if attackerNpc and playerWithin(npc.root.Position, 200) then
		showWound(npc, npc.wound :: Wound, npc.health <= 0 and not falls)
	end
	-- под огнём двоих не метаться между ними: новый враг, только если прежнего не видно
	local free = npc.foe == nil or not (npc.foe :: Npc).alive or os.clock() - npc.foeLastSeen > A.HurtMemory
	if attackerNpc and attackerNpc.alive and free and (npc.ignored[attackerNpc] or 0) <= os.clock() then
		npc.foe = attackerNpc
		npc.foeLastSeen = os.clock()
	end
	if attacker then
		npc.aggro[attacker] = os.clock()
		if not npc.archetype.passive and not npc.spared then
			if npc.target ~= attacker then
				raiseAlarm(npc, attacker, os.clock())
			end
			npc.target = attacker
			npc.lastSeen = os.clock()
			local char = attacker.Character
			local r = char and char:FindFirstChild("HumanoidRootPart")
			if r and r:IsA("BasePart") then
				npc.lastKnown = r.Position
			end
		end
		-- соседи той же фракции вступаются
		for _, other in npcs do
			if other ~= npc and other.faction == npc.faction and other.archetype.kind == npc.archetype.kind then
				if not other.sworn and (other.root.Position - npc.root.Position).Magnitude < 45 then
					other.aggro[attacker] = os.clock()
				end
			end
		end
	end
	if falls then
		collapse(npc, attacker)
		return dmg, true
	elseif npc.health <= 0 then
		die(npc, attacker)
		return dmg, true
	end
	return dmg, false
end

-- Попадание игрока: урон оружия за вычетом брони, рана и заминка.
function AIService.shoot(
	npc: Npc,
	amount: number,
	damageType: string,
	attacker: Player,
	penetration: number,
	wound: Wound
): (number, boolean)
	if not AIService.mortal(npc) or npc.sworn then
		return 0, false
	end
	local a = npc.archetype
	local dmg = Combat.mitigate(amount, damageType, a.protection, penetration)
	npc.wound = wound
	local now = os.clock()
	if now >= npc.nextStagger and dmg >= npc.maxHealth * 0.15 then
		npc.staggerUntil = now + A.StaggerTime
		npc.nextStagger = npc.staggerUntil + A.StaggerPause
		npc.burst = 0
	end
	local applied, killed = AIService.damage(npc, dmg, "Direct", attacker)
	showWound(npc, wound, killed and npc.down == nil)
	return applied, killed
end

-- Раненый не дождался помощи.
function AIService.expire(npc: Npc)
	if npc.down then
		npc.wound = nil
		die(npc, nil)
	end
end

-- Отобрать оружие. Возвращает его для добычи.
function AIService.disarm(npc: Npc): LootService.LootDrop?
	local weapon = LootService.carried(heldWeapon(npc.model, npc.archetype), nil)
	npc.model:SetAttribute("ZoneWeapon", "")
	local held = npc.model:FindFirstChild("Weapon")
	if held then
		held:Destroy()
	end
	return if weapon then weapon.drop else nil
end

-- Раненому помогли: встаёт, больше ни с кем не дерётся и уходит (depart).
function AIService.rise(npc: Npc)
	if npc.down == nil then
		return
	end
	local now = os.clock()
	npc.down = nil
	npc.spared = true
	npc.goneAt = now + Config.Wounded.LeaveTime
	npc.expiresAt = nil
	npc.den = nil
	npc.errand = nil
	npc.seat = nil
	npc.fleeUntil = 0
	npc.staggerUntil = now + 0.9 -- встаёт
	npc.nextMoveAt = 0
	npc.huntUntil = 0
	table.clear(npc.aggro)
	table.clear(npc.joinAt)
	fallen[npc.id] = nil
	npcs[npc.id] = npc
	npc.alive = true
	unprompt(npc)
	npc.health = npc.maxHealth * Config.Wounded.Health
	npc.humanoid.Health = npc.health
	npc.model:SetAttribute("ZoneHealth", math.floor(npc.health))
	npc.root.CanCollide = true
	npc.pace = npc.archetype.walkSpeed
	setState(npc, "Idle")
end

-- Убрать лежащих и спасённых без следа.
function AIService.clearWounded()
	for _, npc in table.clone(fallen) do
		fallen[npc.id] = nil
		npc.down = nil
		npc.model:Destroy()
	end
	for _, npc in table.clone(npcs) do
		if npc.spared then
			despawn(npc)
		end
	end
end

-- Враг, который был под прицелом у клиента, и расстояние до него. nil, если клиент ошибся:
-- враг мёртв, слишком далеко от линии выстрела или за стеной.
function AIService.aimed(
	part: any,
	origin: Vector3,
	direction: Vector3,
	range: number,
	ignore: { Instance }
): (Npc?, number)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not part:IsDescendantOf(folder) then
		return nil, 0
	end
	local npc = AIService.fromPart(part)
	if npc == nil or not AIService.mortal(npc) then
		return nil, 0
	end
	local along = (npc.root.Position - origin):Dot(direction)
	if along <= 0 or along > range + A_TOLERANCE then
		return nil, 0
	end
	local closest = origin + direction * along
	if (closest - npc.root.Position).Magnitude > A_TOLERANCE then
		return nil, 0
	end
	local skip = table.clone(ignore)
	table.insert(skip, folder)
	local head = npc.model:FindFirstChild("Head")
	local points = { closest, npc.root.Position }
	if head and head:IsA("BasePart") then
		table.insert(points, head.Position)
	end
	for _, at in points do
		if Markers.raycast(origin, at - origin, skip) == nil then
			return npc, along
		end
	end
	return nil, 0
end

-- NPC в конусе перед точкой (для ближнего боя).
function AIService.inCone(origin: Vector3, direction: Vector3, range: number, angleDeg: number): { Npc }
	local out = {}
	local cosLimit = math.cos(math.rad(angleDeg / 2))
	local dir = direction.Unit
	for _, list in { npcs, fallen } do
		for _, npc in list do
			local to = npc.root.Position - origin
			local dist = to.Magnitude
			local reach = range + math.max(npc.root.Size.X, npc.root.Size.Z) / 2
			if dist <= reach and (dist < 1 or dir:Dot(to.Unit) >= cosLimit) then
				table.insert(out, npc)
			end
		end
	end
	table.sort(out, function(a: Npc, b: Npc)
		if a.alive ~= b.alive then
			return a.alive -- сначала тот, кто на ногах
		end
		return (a.root.Position - origin).Magnitude < (b.root.Position - origin).Magnitude
	end)
	return out
end

-- ============================================================ восприятие

-- Игрок недавно ранил этого NPC или его товарища.
local function wronged(npc: Npc, player: Player): boolean
	local t = npc.aggro[player]
	return t ~= nil and os.clock() - t < A.GrudgeTime
end

local function isHostileTo(npc: Npc, s: Session): boolean
	if npc.bout then
		return npc.bout == s.player
	end
	if npc.archetype.passive or npc.sworn or npc.spared then
		return false
	end
	return wronged(npc, s.player) or FactionService.isHostile(s, npc.faction)
end

-- Сколько живых противников этого игрока рядом с точкой (в том числе невидимых).
function AIService.hostilesNear(s: Session, position: Vector3, radius: number): number
	local n = 0
	for _, npc in npcs do
		if npc.alive and (npc.root.Position - position).Magnitude < radius and isHostileTo(npc, s) then
			n += 1
		end
	end
	return n
end

local dark = 0 -- темнота 0..1, обновляется раз в секунду
local lit: { [Player]: boolean } = {} -- кого освещает костёр или свой фонарь
local nextDark = 0
local DEEP = -30 -- в подземельях ночи нет

local function updateDark(now: number)
	if now < nextDark then
		return
	end
	nextDark = now + 1
	dark = Night.darkness(Lighting.ClockTime)
	table.clear(lit)
	if dark <= 0 then
		return
	end
	for _, s in PlayerService.all() do
		if s.root == nil then
			continue
		end
		if s.character and s.character:GetAttribute("ZoneLamp") == true then
			lit[s.player] = true
			continue
		end
		for _, fire in CollectionService:GetTagged(Tags.Campfire) do
			local at = Markers.position(fire)
			if
				at
				and fire:GetAttribute("IsLit") ~= false
				and (at - s.root.Position).Magnitude < Config.Night.FireLight
			then
				lit[s.player] = true
				break
			end
		end
	end
end

local function darkFor(npc: Npc): number
	return if npc.root.Position.Y > DEEP then dark else 0
end

local function canSee(npc: Npc, s: Session, dist: number): boolean
	local a = npc.archetype
	local head = s.head or s.root
	if head == nil then
		return false
	end
	if dist > a.detectRange * Stealth.sight(a.kind, s.crouching, darkFor(npc), lit[s.player] == true) then
		return false
	end
	local eye = npc.root.Position + Vector3.new(0, npc.root.Size.Y * 0.4, 0)
	local to = head.Position - eye
	if a.fov < 360 then
		local look = npc.root.CFrame.LookVector
		local flat = Vector3.new(to.X, 0, to.Z)
		if flat.Magnitude > 0.1 then
			local cos = look:Dot(flat.Unit)
			if cos < math.cos(math.rad(a.fov / 2)) and dist > Stealth.near(a.kind, s.crouching) then
				return false
			end
		end
	end
	local hit = Markers.raycast(eye, to, { npc.model, folder })
	if hit == nil then
		return true
	end
	local char = s.character
	return char ~= nil and hit.Instance:IsDescendantOf(char)
end

local function heard(npc: Npc, s: Session, dist: number, now: number): boolean
	local range = npc.archetype.hearingRange * Night.hearing(npc.archetype.kind, darkFor(npc))
	for _, n in noises do
		if n.player == s.player and now - n.time < 1 then
			if (n.position - npc.root.Position).Magnitude <= math.min(n.radius, range) then
				return true
			end
		end
	end
	return s.sprinting and s.moving and dist <= Stealth.sprint(range, InventoryCore.hearing(s.profile.inventory))
end

-- Насколько игрока сейчас слышно и видно людям, 0..1. Те же правила, что в heard и canSee.
function AIService.exposure(s: Session): (number, number)
	local now = os.clock()
	local radius = 0
	for _, n in noises do
		if n.player == s.player and now - n.time < 1 then
			radius = math.max(radius, n.radius)
		end
	end
	if s.sprinting and s.moving then
		radius = math.max(radius, Stealth.sprint(Config.Stealth.Ear, InventoryCore.hearing(s.profile.inventory)))
	end
	local root = s.root
	local night = if root and root.Position.Y > DEEP then dark else 0
	return Stealth.loudness(radius), Stealth.sight("Human", s.crouching, night, lit[s.player] == true)
end

-- Кто-то заметил этого игрока и дерётся с ним или ищет его.
function AIService.tracked(player: Player): boolean
	for _, npc in npcs do
		if npc.alive and npc.target == player then
			return true
		end
	end
	return false
end

-- Удар ножом в спину тому, кто не заметил игрока. Тихая смерть: тревоги нет, раненым он не падает.
-- false: удар обычный.
function AIService.stab(npc: Npc, s: Session, wound: Wound): boolean
	local root = s.root
	if root == nil or not npc.alive or npc.sworn then
		return false
	end
	local now = os.clock()
	local victim: Stealth.Victim = {
		kind = npc.archetype.kind,
		guarded = npc.archetype.guarded == true or (npc.spawner ~= nil and Ringleaders.get(npc.spawner.id) ~= nil),
		aware = npc.target ~= nil or npc.foe ~= nil or now < (npc.joinAt[s.player] or 0),
	}
	if not Stealth.kills(victim, npc.root.CFrame.LookVector, npc.root.Position - root.Position) then
		return false
	end
	for _, other in npcs do
		if other ~= npc and other.faction == npc.faction and other.archetype.kind == "Human" and not other.sworn then
			local gap = (other.root.Position - npc.root.Position).Magnitude
			if gap < Config.Stealth.Witness and canSee(other, s, (other.root.Position - root.Position).Magnitude) then
				other.aggro[s.player] = now
			end
		end
	end
	npc.wound = wound
	npc.health = 0
	npc.model:SetAttribute("ZoneSilent", true) -- клиент: без крика
	showWound(npc, wound, true)
	die(npc, s.player)
	return true
end

local function isIgnored(npc: Npc, target: any, now: number): boolean
	local untilTime = npc.ignored[target]
	if untilTime and now >= untilTime then
		npc.ignored[target] = nil
		return false
	end
	return untilTime ~= nil
end

-- DisableCombat: в лагере на игрока не нападают, пока он сам не ранил кого-нибудь.
local function playerTruce(npc: Npc, player: Player, root: BasePart): boolean
	if npc.bout or wronged(npc, player) or os.clock() < npc.huntUntil then
		return false
	end
	return EnvironmentService.isCombatDisabled(root.Position) or EnvironmentService.isCombatDisabled(npc.root.Position)
end

-- Между NPC и игроком нет стены.
local function clearToPlayer(npc: Npc, s: Session): boolean
	local root = s.root
	if root == nil then
		return false
	end
	local eye = npc.root.Position + Vector3.new(0, npc.root.Size.Y * 0.4, 0)
	local hit = Markers.raycast(eye, root.Position - eye, { folder })
	return hit == nil or (s.character ~= nil and hit.Instance:IsDescendantOf(s.character))
end

-- Возвращает цель и то, видит или слышит ли её NPC прямо сейчас (иначе он помнит её по инерции).
local function chooseTarget(npc: Npc, now: number): (Session?, boolean)
	local best: Session? = nil
	local bestDist = math.huge
	local bestPerceived = false
	for _, s in PlayerService.all() do
		if not s.loaded or s.dead or s.staged or s.root == nil then
			continue
		end
		local root = s.root :: BasePart
		if not isHostileTo(npc, s) or isIgnored(npc, s.player, now) then
			continue
		end
		if playerTruce(npc, s.player, root) then
			continue
		end
		local dist = (root.Position - npc.root.Position).Magnitude
		-- товарищ уже поднял тревогу: ждать своей очереди, если игрок не подошёл вплотную
		local joinAt = npc.joinAt[s.player]
		if joinAt and npc.target ~= s.player and dist > A.AlarmClose then
			if now < joinAt then
				if joinAt - now < A.AlarmLook then
					npc.rouse = root.Position
				end
				continue
			end
			local caller = npc.caller
			if caller and caller.alive and caller.target == s.player and caller.lastKnown then
				-- сам мог и не видеть: идёт туда, где игрока видел товарищ
				npc.target = s.player
				npc.lastKnown = caller.lastKnown
				npc.lastSeen = now
			end
			npc.caller = nil
		end
		-- бойцов поста можно увести за собой: обиженные, они гонятся дальше и дольше
		local tenacity = if npc.spawner and npc.spawner.post and wronged(npc, s.player) then A.PostTenacity else 1
		local keep = npc.target == s.player
			and dist <= npc.archetype.detectRange * 1.6 * tenacity
			and now - npc.lastSeen < A.LoseTargetAfter * tenacity
		local perceived = canSee(npc, s, dist) or heard(npc, s, dist, now)
		if (keep or perceived) and dist < bestDist then
			best = s
			bestDist = dist
			bestPerceived = perceived
		end
	end
	return best, bestPerceived
end

-- ============================================================ действия

local function moveTo(npc: Npc, position: Vector3, run: boolean)
	npc.pace = if run then npc.archetype.runSpeed else npc.archetype.walkSpeed
	npc.dest = position
	npc.needPath = false
end

-- Команда даётся один раз: повторный MoveTo «на месте» каждый тик заставлял NPC топтаться и вертеться.
local function stop(npc: Npc)
	if npc.dest == nil and npc.sent == nil then
		return
	end
	npc.dest = nil
	npc.route = nil
	npc.sent = nil
	npc.humanoid:MoveTo(npc.root.Position)
	npc.humanoid:Move(Vector3.zero)
end

local pathJobs = 0
local emission = false -- идёт предупреждение или сам выброс

-- Построить обход к цели. Расчёт асинхронный: до ответа NPC продолжает идти по прямой.
local function requestPath(npc: Npc, dest: Vector3, now: number)
	if npc.pathing or now < npc.nextPathAt or pathJobs >= A.PathJobs then
		return
	end
	npc.pathing = true
	npc.nextPathAt = now + A.PathRetry
	pathJobs += 1
	task.spawn(function()
		local size = npc.root.Size
		local wide = math.max(size.X, size.Z) / 2
		local function compute(radius: number): (boolean, Path)
			local path = PathfindingService:CreatePath({
				AgentRadius = radius,
				AgentHeight = 5,
				AgentCanJump = true,
			})
			local ok = pcall(function()
				path:ComputeAsync(npc.root.Position, dest)
			end)
			return ok, path
		end
		-- в укрытие ведут узкие двери: там запас от стен минимальный
		local ok, path = compute(if npc.needPath then wide + 0.1 else math.max(2, wide + 0.5))
		if ok and not npc.needPath and wide < 1.5 and path.Status ~= Enum.PathStatus.Success then
			ok, path = compute(1) -- лестницы и двери в домах уже обычного запаса
		end
		pathJobs -= 1
		npc.pathing = false
		if not npc.alive or npc.dest == nil then
			return
		end
		if not ok or path.Status ~= Enum.PathStatus.Success then
			if emission and npc.needPath then
				npc.shelterIndex += 1 -- сюда не дойти: пробуем следующее укрытие
				npc.nextPathAt = os.clock()
			else
				npc.nextPathAt = os.clock() + A.PathRetry * 2
			end
			return
		end
		local points: { Route.Point } = {}
		local from: number? = nil
		for _, w in path:GetWaypoints() do
			local p = w.Position
			table.insert(points, {
				x = p.X,
				z = p.Z,
				jump = w.Action == Enum.PathWaypointAction.Jump,
				rise = if from then p.Y - from else nil,
			})
			from = p.Y
		end
		npc.route = points
		npc.routeIndex = 1
		npc.routeGoal = dest
	end)
end

-- Стена на пути: луч на высоте пояса. Пологий склон стеной не считается.
local function wallAhead(npc: Npc, dest: Vector3): boolean
	local from = npc.root.Position
	local flat = Vector3.new(dest.X - from.X, 0, dest.Z - from.Z)
	if flat.Magnitude < 2 then
		return false
	end
	local hit = Markers.raycast(from, flat.Unit * math.min(flat.Magnitude, A.PathLookAhead), { folder })
	if hit == nil or hit.Normal.Y > 0.5 then
		return false
	end
	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	return model == nil or model:FindFirstChildOfClass("Humanoid") == nil
end

-- Цель почти над головой или под ногами: по прямой не дойти, нужна лестница.
local function otherFloor(npc: Npc, dest: Vector3): boolean
	local offset = dest - npc.root.Position
	return math.abs(offset.Y) > 7 and offset.X * offset.X + offset.Z * offset.Z < 900
end

-- Куда отойти от тех, кто стоит слишком близко. Длина: 0 — места хватает, 1 — тела совпали.
local function pressure(npc: Npc): Vector3
	local sum = Vector3.zero
	local from = npc.root.Position
	local mine = math.max(npc.root.Size.X, npc.root.Size.Z) / 2
	for id, other in npcs do
		if other ~= npc and other.alive then
			local gap = from - other.root.Position
			local need = mine + math.max(other.root.Size.X, other.root.Size.Z) / 2 + A.Spacing
			local flat = Vector3.new(gap.X, 0, gap.Z)
			if math.abs(gap.Y) < 5 and flat.Magnitude < need then
				-- оба в одной точке: расходятся в разные стороны
				local away = if flat.Magnitude > 0.2
					then flat.Unit
					else Vector3.new(if npc.id < id then 1 else -1, 0, 0.3).Unit
				sum += away * (1 - flat.Magnitude / need)
			end
		end
	end
	return if sum.Magnitude > 1 then sum.Unit else sum
end

-- Занята ли точка: там стоит, сидит или туда идёт другой.
local function occupied(npc: Npc, point: Vector3, room: number): boolean
	local function near(at: Vector3): boolean
		local gap = at - point
		return math.abs(gap.Y) < 6 and Vector3.new(gap.X, 0, gap.Z).Magnitude < room
	end
	for _, other in npcs do
		if other ~= npc and other.alive then
			local seat = other.seat
			if near(if seat then seat.at else other.goal or other.root.Position) then
				return true
			end
		end
	end
	return false
end

-- Стоящий вплотную к другому делает шаг в сторону, не отворачиваясь от цели.
local function spread(npc: Npc, now: number)
	local aside = npc.aside
	if aside and now > npc.dodgeUntil then
		npc.aside = nil
		if npc.dest == aside then
			stop(npc) -- отошёл или упёрся: иначе старая цель не даст отойти ещё раз
		end
	end
	if now < npc.nextSpread or npc.dest ~= nil or npc.state == "Rest" or now < npc.staggerUntil then
		return
	end
	npc.nextSpread = now + 0.3
	local push = pressure(npc)
	if push.Magnitude < 0.3 then
		return
	end
	local from = npc.root.Position
	local step = push.Unit * 3
	if Markers.raycast(from, step * 1.3, { folder }) then
		step = push.Unit:Cross(Vector3.yAxis) * 3 -- за спиной стена
	end
	npc.nextSpread = now + A.SpreadPause
	npc.dodgeUntil = now + 0.7
	npc.route = nil
	npc.pace = npc.archetype.walkSpeed
	npc.dest = from + step
	npc.aside = npc.dest
	npc.needPath = false
end

-- Аномалии, которые этот NPC сейчас обходит. Зверь в погоне дороги не разбирает: его можно заманить.
local function shunned(npc: Npc): { Route.Circle }
	local out: { Route.Circle } = {}
	if npc.archetype.kind == "Mutant" and (npc.state == "Chase" or npc.state == "Attack") then
		return out
	end
	for _, h in npc.hazards do
		if math.abs(h.y - npc.root.Position.Y) < h.radius then
			-- если NPC идёт за артефактом прямо внутри этой аномалии, не отворачиваем его от цели
			local art = npc.artTarget
			if
				art
				and ((art.pos - Vector3.new(h.x, art.pos.Y, h.z)) * Vector3.new(1, 0, 1)).Magnitude <= h.radius + 4
			then
				continue
			end
			table.insert(out, { x = h.x, z = h.z, radius = h.radius + A.HazardMargin })
		end
	end
	return out
end

local function inside(circles: { Route.Circle }, x: number, z: number): boolean
	for _, c in circles do
		if (x - c.x) ^ 2 + (z - c.z) ^ 2 < c.radius ^ 2 then
			return true
		end
	end
	return false
end

-- Точка патруля не должна попадать в аномалию.
local function inHazard(npc: Npc, point: Vector3): boolean
	for _, h in npc.hazards do
		if ((point - Vector3.new(h.x, point.Y, h.z)) * Vector3.new(1, 0, 1)).Magnitude < h.radius + A.HazardMargin then
			return true
		end
	end
	return false
end

-- Аномалия бьёт любого, кто в неё вошёл. Если зверя привёл игрок, добыча его.
local function sting(npc: Npc)
	for _, h in npc.hazards do
		local pos = npc.root.Position
		local amount, kind = AnomalyService.bite(h, pos, A.TickRate)
		if amount > 0 then
			local away = (pos - Vector3.new(h.x, pos.Y, h.z)) * Vector3.new(1, 0, 1)
			local dir = if away.Magnitude > 0.1 then away.Unit else npc.root.CFrame.LookVector
			npc.wound = { position = pos, direction = dir, headshot = false }
			local _, killed = AIService.damage(npc, amount * A.HazardDamage, kind)
			if (killed or amount > 5) and playerWithin(pos, 200) then
				showWound(npc, npc.wound :: Wound, killed)
			end
			if killed then
				return
			end
		end
	end
end

-- Каждый тик вести NPC к dest: напрямую или по точкам обхода.
local function steer(npc: Npc, now: number)
	local dest = npc.dest
	if dest == nil then
		return
	end
	local pos = npc.root.Position
	if now >= npc.nextNearCheck then
		npc.nextNearCheck = now + 1
		npc.nearPlayer = playerWithin(pos, A.PathRange)
		npc.hazards = AnomalyService.hazardsNear(pos, A.HazardRange)
	end
	local target = dest
	local shun = shunned(npc)
	local route = npc.route
	-- упёрся в угол или столб: маршрут строится заново с этого места
	if (pos - npc.stallPos).Magnitude > 1 then
		npc.stallPos = pos
		npc.stallAt = now
	elseif route and now - npc.stallAt > A.RouteStall then
		npc.stallAt = now
		-- не помог ни прыжок по маршруту, ни прошлый с этого же места: теперь в полную силу
		local point = route[npc.routeIndex]
		local again = now - npc.hopAt < 10 and ((pos - npc.hopPos) * Vector3.new(1, 0, 1)).Magnitude < 2
		npc.hopAt, npc.hopPos = now, pos
		npc.route = nil
		route = nil
		npc.humanoid.JumpHeight = Route.leap(0, again or point ~= nil and point.jump)
		npc.humanoid.Jump = true
	end
	if route and not Route.valid(npc.routeGoal.X, npc.routeGoal.Z, dest.X, dest.Z, 8) then
		npc.route = nil
		route = nil
	end
	if route then
		local index = Route.advance(route, npc.routeIndex, pos.X, pos.Z, if npc.needPath then 1.5 else 3)
		-- маршрут аномалий не знает: точки внутри них пропускаются, остальное сделает обход
		while index and index < #route and #shun > 0 and inside(shun, route[index].x, route[index].z) do
			index += 1
		end
		if index then
			npc.routeIndex = index
			local point = route[index]
			target = Vector3.new(point.x, pos.Y, point.z)
			if point.jump and (target - pos).Magnitude < 5 then
				npc.humanoid.JumpHeight = Route.leap(point.rise)
				npc.humanoid.Jump = true
			end
		else
			npc.route = nil
		end
	elseif npc.nearPlayer and (npc.needPath or otherFloor(npc, dest) or wallAhead(npc, dest)) then
		requestPath(npc, dest, now)
		if npc.needPath then
			return -- по прямой в укрытие не попасть: ждём маршрут
		end
	end
	if #shun > 0 then
		local x, z, side = Route.skirt(pos.X, pos.Z, target.X, target.Z, shun, npc.skirtSide)
		npc.skirtSide = side
		if x and z then
			target = Vector3.new(x, pos.Y, z)
		end
	end
	-- идущие рядом расходятся на ходу, а не толкаются плечами
	local offset = target - pos
	if npc.aside == nil and not npc.needPath and offset.Magnitude > 2 then
		local push = pressure(npc)
		-- по маршруту идут вдоль стен: в стену не сворачивать
		if push.Magnitude > 0.05 and (route == nil or Markers.raycast(pos, push.Unit * 3, { folder }) == nil) then
			target = pos + offset.Unit * math.min(offset.Magnitude, 12) + push * (if route then 5 else 7)
		end
	end
	-- MoveTo сам прекращается через 8 с, поэтому цель иногда повторяется
	local sent = npc.sent
	if sent == nil or (sent - target).Magnitude > 0.5 or now - npc.sentAt > 4 then
		npc.sent = target
		npc.sentAt = now
		npc.humanoid:MoveTo(target)
	end
end

-- Бежать к цели. false — NPC топчется на месте, цель недостижима.
local function chase(npc: Npc, target: any, position: Vector3, now: number): boolean
	if npc.chaseTarget ~= target or now - npc.chaseTick > 1 or (npc.root.Position - npc.chasePos).Magnitude > 3 then
		npc.chasePos = npc.root.Position
		npc.chaseSince = now
	end
	npc.chaseTarget = target
	npc.chaseTick = now
	if now - npc.chaseSince > A.StuckAfter then
		return false
	end
	moveTo(npc, position, true)
	setState(npc, "Chase")
	return true
end

local function runFrom(npc: Npc, threat: Vector3, now: number)
	local away = npc.root.Position - threat
	local flat = Vector3.new(away.X, 0, away.Z)
	local dir = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(1, 0, 0)
	moveTo(npc, npc.root.Position + dir * 45, true)
	npc.fleeUntil = now + 5
	setState(npc, "Flee")
end

-- Бросить недостижимую цель и отойти, чтобы не стоять мишенью под уступом.
local function giveUp(npc: Npc, target: any, position: Vector3, now: number)
	npc.ignored[target] = now + A.IgnoreDuration
	npc.target = nil
	npc.foe = nil
	npc.chaseTick = 0
	npc.chaseTarget = nil
	runFrom(npc, position, now)
end

-- Смотреть на точку. Поворачивает плавно applyWatch, шаги при этом не разворачивают тело.
local function face(npc: Npc, position: Vector3)
	npc.watch = position
end

local function facing(npc: Npc, position: Vector3): boolean
	local to = (position - npc.root.Position) * Vector3.new(1, 0, 1)
	local look = npc.root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if to.Magnitude < 1 or look.Magnitude < 0.01 then
		return true
	end
	return look.Unit:Dot(to.Unit) >= math.cos(math.rad(A.FaceAngle))
end

-- Повернуть тело к watch или вернуть поворот самому Humanoid. Менять root.CFrame нельзя:
-- пока тело поворачивают так, Humanoid не может сделать ни шага.
local function applyWatch(npc: Npc)
	local at = npc.watch
	local free = at == nil
	if npc.humanoid.AutoRotate ~= free then
		npc.humanoid.AutoRotate = free
	end
	if at then
		local p = npc.root.Position
		local flat = Vector3.new(at.X, p.Y, at.Z)
		if (flat - p).Magnitude > 0.5 then
			npc.turner.CFrame = CFrame.lookAt(Vector3.zero, flat - p)
		end
	end
	if npc.turner.Enabled == free then
		npc.turner.Enabled = not free
	end
end

-- Шаг в сторону упёрся бы в другого NPC: стрелки часто стоят рядом.
local function crowded(npc: Npc, step: Vector3): boolean
	local from = npc.root.Position
	for _, other in npcs do
		if other ~= npc and other.alive then
			local at = other.root.Position
			if (at - from - step).Magnitude < 3 or (at - from - step / 2).Magnitude < 3 then
				return true
			end
		end
	end
	return false
end

-- Стоять под огнём нельзя: после попадания шаг в сторону, лицом к стрелку. Иначе стоять.
local function holdOrDodge(npc: Npc, threat: Vector3, now: number)
	face(npc, threat)
	if now < npc.dodgeUntil then
		return
	end
	if now - npc.hurtAt < A.HurtMemory and now >= npc.nextDodgeAt and thinking(npc) then
		npc.nextDodgeAt = now + A.DodgeCooldown
		local from = npc.root.Position
		local to = (threat - from) * Vector3.new(1, 0, 1)
		if to.Magnitude > 1 then
			local side = to.Unit:Cross(Vector3.yAxis) * (if rng:NextNumber() < 0.5 then -A.DodgeStep else A.DodgeStep)
			for _, step in { side, -side } do
				local floor = Markers.below(from + step, { folder })
				local level = npc.root.Size.Y / 2 + npc.standHip
				if
					floor
					and math.abs(from.Y - level - floor.Y) < 3
					and not crowded(npc, step)
					and Markers.raycast(from, step * 1.2, { folder }) == nil
				then
					npc.dodgeUntil = now + A.DodgeTime
					npc.route = nil
					moveTo(npc, from + step, true)
					npc.pace = math.min(npc.pace, A.JogSpeed)
					return
				end
			end
		end
	end
	stop(npc)
end

local function swing(npc: Npc)
	npc.strikes += 1
	npc.model:SetAttribute("ZoneStrike", npc.strikes)
end

-- Начать или продолжить прицеливание. Возвращает множитель меткости.
local function takeAim(npc: Npc, player: Player, now: number): number
	if npc.aimAt ~= player or now - npc.aimTick > A.AimForget then
		npc.aimAt = player
		npc.aimSince = now
	end
	npc.aimTick = now
	local rank = 0
	for _, other in npcs do
		if
			other ~= npc
			and other.alive
			and other.aimAt == player
			and now - other.aimTick < A.AimForget
			and now - other.lastAttack < A.FocusMemory -- спрятавшийся очереди не держит
			and other.aimSince < npc.aimSince
		then
			rank += 1
		end
	end
	-- опытный наводит быстрее новичка
	local skill = Config.Tactics.Skill[npc.archetype.id] or 0.4
	return Combat.aimFactor((now - npc.aimSince) * (0.8 + skill), rank)
end

-- Пора ли бить. Автоматы стреляют очередями с паузами, остальные по готовности оружия.
local function trigger(npc: Npc, now: number): boolean
	local atk = npc.archetype.attack
	local automatic = atk.kind ~= "Melee" and atk.cooldown < A.BurstCooldown
	if now - npc.lastAttack < (if automatic and npc.burst <= 0 then A.BurstPause else atk.cooldown) then
		return false
	end
	if automatic then
		npc.burst = (if npc.burst <= 0 then rng:NextInteger(A.BurstMin, A.BurstMax) else npc.burst) - 1
	end
	npc.lastAttack = now
	return true
end

-- Выполнить приказ тактики. Возвращает, можно ли стрелять по видимой цели.
local function obey(npc: Npc, order: Order, now: number): boolean
	local go = order.go
	if go and ((go - npc.root.Position) * Vector3.new(1, 0, 1)).Magnitude > 1 then
		moveTo(npc, go, true)
		npc.pace = order.pace
	elseif now >= npc.dodgeUntil then
		stop(npc)
	end
	if order.look then
		face(npc, order.look)
		-- держит угол на мушке: прицел не сбивается, но и не становится точнее
		if npc.aimAt and now - npc.aimTick <= A.AimForget then
			npc.aimTick = now
			npc.aimSince = math.max(npc.aimSince, now - Config.Tactics.Steady)
		end
	end
	setState(npc, order.state)
	local spray = order.spray
	if spray and facing(npc, spray) and trigger(npc, now) then
		swing(npc)
		local at = spray + Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(-1, 1.5), rng:NextNumber(-2, 2))
		Net.sendAll(
			"ShotFired",
			npc.model,
			Rig.muzzle(npc.model) or npc.root.Position,
			{ at },
			heldWeapon(npc.model, npc.archetype) or ""
		)
	end
	return order.fire and spray == nil
end

local slam: (npc: Npc, radius: number) -> ()

local function attack(npc: Npc, s: Session, dist: number, now: number)
	local a = npc.archetype
	local atk = a.attack
	local target = s.root :: BasePart
	face(npc, target.Position)
	if not facing(npc, target.Position) or not trigger(npc, now) then
		return
	end
	swing(npc)
	if atk.slam then
		task.delay(atk.windup or 0, slam, npc, atk.slam)
	elseif atk.kind == "Melee" then
		local function strike()
			if not npc.alive or s.dead or s.staged or s.root == nil then
				return
			end
			-- за время замаха игрок мог уйти за стену или в безопасную зону
			if playerTruce(npc, s.player, s.root) or not clearToPlayer(npc, s) then
				return
			end
			local d = ((s.root :: BasePart).Position - npc.root.Position).Magnitude
			if d <= atk.range + 2 + math.max(npc.root.Size.X, npc.root.Size.Z) / 2 then
				VitalsService.damage(s.player, atk.damage, atk.damageType, {
					source = npc.name,
					sourcePosition = npc.root.Position,
				})
			end
		end
		if atk.windup and atk.windup > 0 then
			task.delay(atk.windup, strike)
		else
			strike()
		end
	else
		local accuracy = atk.accuracy or 0.5
		local chance = accuracy * (1 - 0.5 * math.clamp(dist / atk.range, 0, 1))
		if s.sprinting and s.moving then
			chance *= 0.7
		end
		if atk.damageType == "Bullet" then
			chance *= takeAim(npc, s.player, now)
		end
		local origin = npc.root.Position + Vector3.new(0, npc.root.Size.Y * 0.35, 0)
		local endpoints: { Vector3 } = {}
		local pellets = atk.pellets or 1
		local total = 0
		local aimPart = (s.head or target) :: BasePart
		for _ = 1, pellets do
			if rng:NextNumber() < chance then
				total += atk.damage
				table.insert(endpoints, aimPart.Position)
			else
				local miss = target.Position
					+ Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-2, 3), rng:NextNumber(-4, 4))
				table.insert(endpoints, miss)
			end
		end
		if atk.damageType == "Bullet" then
			Net.sendAll(
				"ShotFired",
				npc.model,
				Rig.muzzle(npc.model) or origin,
				endpoints,
				heldWeapon(npc.model, npc.archetype) or ""
			)
		end
		if total > 0 then
			VitalsService.damage(s.player, total, atk.damageType, {
				source = npc.name,
				sourcePosition = origin,
				penetration = 0.1,
			})
		end
	end
end

-- ============================================================ бой NPC между собой

local function clearLine(from: Npc, to: Npc): boolean
	local eye = from.root.Position + Vector3.new(0, from.root.Size.Y * 0.4, 0)
	return Markers.raycast(eye, to.root.Position - eye, { folder }) == nil
end

-- Боец поста на своём месте.
local function posted(npc: Npc): boolean
	local sp = npc.spawner
	return sp ~= nil and sp.post ~= nil and (npc.root.Position - npc.home).Magnitude < A.PostRange
end

-- Соседние точки живут бок о бок годами: сами друг на друга не ходят, дерутся, лишь столкнувшись вплотную.
-- Мёртвых никто не заменит, и иначе Зона пустела бы за час без участия игрока.
local function neighbours(a: Npc, b: Npc): boolean
	return a.spawner ~= nil
		and b.spawner ~= nil
		and a.foe ~= b
		and b.foe ~= a
		and (a.root.Position - b.root.Position).Magnitude > A.NeighbourRange
end

-- DisableCombat действует и на бой NPC между собой. Кто вбежал туда за игроком, защиты не получает.
local function truce(a: Npc, b: Npc): boolean
	if a.bout or b.bout then
		return true
	end
	-- помощники игрока пришли именно за этим постом
	if (a.spawner and a.spawner.rallied) or (b.spawner and b.spawner.rallied) then
		return false
	end
	if posted(a) or posted(b) then
		return true
	end
	local now = os.clock()
	if now < a.huntUntil or now < b.huntUntil then
		return false
	end
	if neighbours(a, b) then
		return true
	end
	return EnvironmentService.isCombatDisabled(a.root.Position) or EnvironmentService.isCombatDisabled(b.root.Position)
end

local function validFoe(npc: Npc, foe: Npc?): Npc?
	if foe and foe.alive and foe.root.Parent and not truce(npc, foe) and not isIgnored(npc, foe, os.clock()) then
		if (foe.root.Position - npc.root.Position).Magnitude <= npc.archetype.detectRange * 1.4 then
			return foe
		end
	end
	return nil
end

-- Ближайший видимый враг, с которым можно драться. За один поиск до четырёх лучей; если все
-- кандидаты за стеной, следующий поиск продолжит со следующего.
local function scanFoe(npc: Npc, now: number): Npc?
	local current = validFoe(npc, npc.foe)
	npc.foe = current
	if npc.archetype.passive or now < npc.nextFoeScan then
		return current
	end
	npc.nextFoeScan = now + A.FoeScanInterval
	for target, untilTime in npc.ignored do
		if now >= untilTime then
			npc.ignored[target] = nil -- не держать ссылки на удалённых NPC
		end
	end
	local nearer = math.huge -- сменить видимого врага можно только на того, кто заметно ближе
	if current then
		if clearLine(npc, current) then
			npc.foeLastSeen = now
			nearer = (current.root.Position - npc.root.Position).Magnitude * 0.6
		elseif now - npc.foeLastSeen > A.LoseTargetAfter then
			npc.foe = nil -- давно за стеной: бросить погоню
		end
	end
	local candidates: { { npc: Npc, dist: number } } = {}
	for _, other in npcs do
		if other ~= npc and other.alive and not other.spared and Factions.relation(npc.faction, other.faction) < 0 then
			local d = (other.root.Position - npc.root.Position).Magnitude
			if
				d < math.min(npc.archetype.detectRange, nearer)
				and not isIgnored(npc, other, now)
				and not truce(npc, other)
			then
				table.insert(candidates, { npc = other, dist = d })
			end
		end
	end
	table.sort(candidates, function(x, y)
		return x.dist < y.dist
	end)
	local first = if npc.scanOffset < #candidates then npc.scanOffset else 0
	npc.scanOffset = first + 4
	for i = first + 1, math.min(first + 4, #candidates) do
		local other = candidates[i].npc
		if clearLine(npc, other) then
			npc.foe = other
			npc.foeLastSeen = now
			npc.scanOffset = 0
			break
		end
	end
	return npc.foe
end

-- Удар по земле: волна достаёт игрока и враждебных NPC вокруг.
function slam(npc: Npc, radius: number)
	if not npc.alive then
		return
	end
	local atk = npc.archetype.attack
	local center = Markers.floor(npc.root.Position + npc.root.CFrame.LookVector * 2, { folder })
	for _, s in PlayerService.all() do
		local root = s.root
		if
			not s.loaded
			or s.dead
			or s.staged
			or root == nil
			or playerTruce(npc, s.player, root)
			or not clearToPlayer(npc, s)
		then
			continue
		end
		local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		local grounded = humanoid == nil or humanoid.FloorMaterial ~= Enum.Material.Air
		local dmg = Combat.slamDamage(atk.damage, (root.Position - center).Magnitude, radius, grounded)
		if dmg > 0 then
			VitalsService.damage(
				s.player,
				dmg,
				atk.damageType,
				{ source = npc.name, sourcePosition = npc.root.Position }
			)
		end
	end
	-- список копируется: убитый удаляется из него прямо в цикле
	for _, foe in table.clone(npcs) do
		if
			foe ~= npc
			and foe.alive
			and Factions.relation(npc.faction, foe.faction) < 0
			and not truce(npc, foe)
			and clearLine(npc, foe)
		then
			local dmg = Combat.slamDamage(atk.damage, (foe.root.Position - center).Magnitude, radius, true)
			if dmg > 0 then
				AIService.damage(foe, dmg, atk.damageType, nil, nil, npc)
			end
		end
	end
	Net.sendAll("Slam", center, radius)
end

local function attackFoe(npc: Npc, foe: Npc, dist: number, now: number)
	local atk = npc.archetype.attack
	face(npc, foe.root.Position)
	if not facing(npc, foe.root.Position) or not trigger(npc, now) then
		return
	end
	swing(npc)
	if atk.slam then
		task.delay(atk.windup or 0, slam, npc, atk.slam)
		return
	elseif atk.kind == "Melee" then
		task.delay(atk.windup or 0, function()
			if npc.alive and foe.alive and not truce(npc, foe) and clearLine(npc, foe) then
				local d = (foe.root.Position - npc.root.Position).Magnitude
				if d <= atk.range + 2 + (npc.root.Size.Z + foe.root.Size.Z) / 2 then
					AIService.damage(foe, atk.damage, atk.damageType, nil, nil, npc)
				end
			end
		end)
		return
	end
	local origin = npc.root.Position + Vector3.new(0, npc.root.Size.Y * 0.35, 0)
	local chance = (atk.accuracy or 0.5) * (1 - 0.5 * math.clamp(dist / atk.range, 0, 1))
	local endpoints: { Vector3 } = {}
	local total = 0
	for _ = 1, atk.pellets or 1 do
		if rng:NextNumber() < chance then
			total += atk.damage
			table.insert(endpoints, foe.root.Position)
		else
			table.insert(
				endpoints,
				foe.root.Position + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-2, 3), rng:NextNumber(-4, 4))
			)
		end
	end
	if atk.damageType == "Bullet" and playerWithin(origin, 600) then
		Net.sendAll(
			"ShotFired",
			npc.model,
			Rig.muzzle(npc.model) or origin,
			endpoints,
			heldWeapon(npc.model, npc.archetype) or ""
		)
	end
	if total > 0 then
		AIService.damage(foe, total, atk.damageType, nil, 0.1, npc)
	end
end

local function fightFoe(npc: Npc, foe: Npc, now: number)
	local atk = npc.archetype.attack
	local pos = foe.root.Position
	local dist = (pos - npc.root.Position).Magnitude
	local melee = atk.kind == "Melee"
	local reach = atk.range + (npc.root.Size.Z + foe.root.Size.Z) / 2
	local clear = clearLine(npc, foe)
	if clear then
		npc.clearAt = now
	end
	local held = npc.state == "Attack" and npc.onFoe
	npc.onFoe = true
	if not melee and npc.nearPlayer and thinking(npc) then
		local order = AIService.tactics(npc, { id = foe, at = pos, visible = clear, dist = dist, busy = false }, now)
		if order then
			if obey(npc, order, now) and clear then
				attackFoe(npc, foe, dist, now)
			end
			return
		end
	end
	if
		not Combat.holdsPosition(
			held,
			dist,
			if melee then reach else atk.range * npc.reach,
			if melee then reach + 1 else atk.range,
			if clear then 0 else now - npc.clearAt
		)
	then
		if not chase(npc, foe, pos, now) then
			giveUp(npc, foe, pos, now)
		end
	else
		holdOrDodge(npc, pos, now)
		setState(npc, "Attack")
		if clear then
			attackFoe(npc, foe, dist, now)
		end
	end
end

-- Точка рядом, закрытая от угрозы стеной или рельефом.
local function findCover(npc: Npc, threat: Vector3): Vector3?
	local origin = npc.root.Position
	local best: Vector3? = nil
	local bestDist = math.huge
	local offset = rng:NextNumber() * math.pi * 2
	for i = 0, 7 do
		local angle = offset + i * math.pi / 4
		local r = rng:NextNumber(8, 20)
		local step = Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		local p = origin + step
		local blocked = Markers.raycast(p, threat - p, { folder })
		-- последние studs у самой угрозы не считаются: луч упирается в неё саму
		if blocked and (blocked.Position - threat).Magnitude > 6 and r < bestDist then
			if Markers.raycast(origin, step, { folder }) == nil then
				best = p
				bestDist = r
			end
		end
	end
	return best
end

-- Раненый стрелок уходит за укрытие. true — тик потрачен на укрытие.
local function takeCover(npc: Npc, threat: Vector3, now: number): boolean
	if now < npc.coverUntil then
		local dest = npc.dest
		if dest == nil or ((dest - npc.root.Position) * Vector3.new(1, 0, 1)).Magnitude < 1.5 then
			stop(npc)
			face(npc, threat)
		end
		setState(npc, "Cover")
		return true
	end
	if
		not thinking(npc)
		or npc.archetype.attack.kind ~= "Ranged"
		or npc.health / npc.maxHealth > A.CoverHealth
		or now < npc.nextCoverAt
		or now - npc.hurtAt > A.HurtMemory
	then
		return false
	end
	npc.nextCoverAt = now + A.CoverCooldown
	local cover = findCover(npc, threat)
	if cover == nil then
		return false
	end
	npc.coverUntil = now + A.CoverDuration
	moveTo(npc, cover, true)
	setState(npc, "Cover")
	return true
end

function AIService.inCombat(npc: Npc): boolean
	return npc.target ~= nil or npc.foe ~= nil
end

-- За игроком прямо сейчас кто-то гонится.
function AIService.hunted(player: Player): boolean
	local now = os.clock()
	for _, npc in npcs do
		if npc.alive and npc.huntedBy == player and now < npc.huntUntil then
			return true
		end
	end
	return false
end

-- Гуляя без дела, никто не ходит через костёр.
local FIRE_RADIUS = 3.6
local function awayFromFire(from: Vector3, to: Vector3): boolean
	for _, fire in CollectionService:GetTagged(Tags.Campfire) do
		local at = Markers.position(fire)
		if
			at
			and math.abs(at.Y - from.Y) < 12
			and not Route.avoids(from.X, from.Z, to.X, to.Z, at.X, at.Z, FIRE_RADIUS)
		then
			return false
		end
	end
	return true
end

-- Свободное место у горящего костра рядом с домом.
local SEAT_RADIUS = 5
local SEAT_REACH = 14 -- дальше этого от костра мест не бывает
type Place = { at: Vector3, look: Vector3, log: boolean }

-- Места у костра: сначала на брёвнах, лицом к огню, потом просто на земле по кругу. Высоту потом даёт пол.
-- Само бревно за спиной находит клиент (SeatPose), сервер лишь ставит человека вплотную перед ним.
local function seatRing(at: Vector3): { Place }
	local out: { Place } = {}
	for _, part in workspace:GetPartBoundsInRadius(at, 11) do
		local trunk = part.Name == "Solid" and part.Parent ~= nil and part.Parent.Name == "Log"
		if not (trunk or string.find(part.Name, "^CampLog")) then
			continue
		end
		local size = part.Size
		local long, depth = math.max(size.X, size.Z), math.min(size.X, size.Z)
		local axis = part.CFrame:VectorToWorldSpace(if size.X >= size.Z then Vector3.xAxis else Vector3.zAxis)
		local along = axis * Vector3.new(1, 0, 1)
		if long < 2.5 or along.Magnitude < 0.9 then
			continue -- пенёк или стоящее торчком
		end
		along = along.Unit
		local front = along:Cross(Vector3.yAxis)
		if front:Dot(at - part.Position) < 0 then
			front = -front
		end
		local half = long / 2 - 1.1
		local shifts: { number } = if half > 1.2 then { -1.5, 1.5 } else { 0 }
		for _, shift in shifts do
			local spot = part.Position + axis * math.clamp(shift, -half, half) + front * (depth / 2 + 1.1)
			-- к огню сидят лицом, а не боком и не вплотную
			local fire = (at - spot) * Vector3.new(1, 0, 1)
			if fire.Magnitude > 3.2 and fire.Unit:Dot(front) > 0.35 then
				table.insert(out, { at = spot, look = spot + front * 6, log = true })
			end
		end
	end
	rng:Shuffle(out)
	local first = rng:NextInteger(0, 5)
	for i = 0, 5 do
		local angle = (first + i) * math.pi / 3
		table.insert(
			out,
			{ at = at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * SEAT_RADIUS, look = at, log = false }
		)
	end
	return out
end
local function findSeat(npc: Npc): Seat?
	for _, fire in CollectionService:GetTagged(Tags.Campfire) do
		local at = Markers.position(fire)
		if at == nil or fire:GetAttribute("IsLit") == false or (at - npc.home).Magnitude > A.RestRange then
			continue
		end
		local hearth = Markers.floor(at + Vector3.new(0, 2, 0), { folder, fire })
		for _, seat in seatRing(at) do
			local spot = Markers.floor(Vector3.new(seat.at.X, hearth.Y + 2, seat.at.Z), { folder })
			local free = math.abs(spot.Y - hearth.Y) < 1.2
				and Markers.isClear(spot, if seat.log then 1 else 1.8, 4, { folder })
			for _, other in npcs do
				local taken = other.seat
				-- на месте может просто стоять кто-то, кому сидеть не положено
				local at = if taken then taken.at elseif other.dest == nil then other.root.Position else nil
				if
					at
					and other ~= npc
					and ((at - spot) * Vector3.new(1, 0, 1)).Magnitude < 2.5
					and math.abs(at.Y - spot.Y) < 6
				then
					free = false
					break
				end
			end
			if free and awayFromFire(npc.root.Position, spot) then
				return { at = spot, look = seat.look, leaveAt = 0, reached = false }
			end
		end
	end
	return nil
end

local function restPause(npc: Npc): number
	return if npc.camping then rng:NextNumber(3, 9) else rng:NextNumber(A.RestPauseMin, A.RestPauseMax)
end

-- Послать бойца к торговцу: он встаёт перед ним, ждёт и возвращается к отряду.
function AIService.send(npc: Npc, seller: PVInstance)
	local trader = seller:GetPivot()
	local look = trader.Position
	local skip: { any } = { folder, seller }
	local level = Markers.floor(look, skip).Y
	task.spawn(function()
		for _, distance in { 6, 8, 10 } do
			for _, turn in { 0, 0.5, -0.5 } do
				local toward = (trader * CFrame.Angles(0, turn, 0)).LookVector * Vector3.new(1, 0, 1)
				local spot = Markers.floor(look + toward.Unit * distance, skip)
				-- стойка и прилавок не пол
				if math.abs(spot.Y - level) > 1.2 or not Markers.isClear(spot, 1.8, 4, skip) then
					continue
				end
				local size = npc.root.Size
				local path = PathfindingService:CreatePath({
					AgentRadius = math.max(size.X, size.Z) / 2 + 0.1,
					AgentHeight = 5,
					AgentCanJump = true,
				})
				local ok = pcall(function()
					path:ComputeAsync(npc.root.Position, spot)
				end)
				if not npc.alive then
					return
				end
				if ok and path.Status == Enum.PathStatus.Success then
					npc.seat = nil
					npc.errand = { at = spot, look = look, leaveAt = os.clock() + 60, reached = false }
					return
				end
			end
		end
	end)
end

local function runErrand(npc: Npc, now: number): boolean
	local errand = npc.errand
	if errand == nil then
		return false
	end
	if now > errand.leaveAt then
		npc.errand = nil
		return false
	end
	if ((errand.at - npc.root.Position) * Vector3.new(1, 0, 1)).Magnitude > 2 and not errand.reached then
		moveTo(npc, errand.at, false)
		npc.needPath = npc.nearPlayer -- торговцы сидят в помещениях: по прямой туда не попасть
		setState(npc, "Patrol")
		return true
	end
	if not errand.reached then
		errand.reached = true
		errand.leaveAt = now + rng:NextNumber(8, 14)
		npc.goal = nil
		stop(npc)
	end
	face(npc, errand.look)
	setState(npc, "Idle")
	return true
end

-- true — NPC идёт к костру или сидит у него.
local function rest(npc: Npc, now: number): boolean
	if now < npc.waryUntil then
		npc.seat = nil
		return false
	end
	local seat = npc.seat
	if seat == nil then
		if not thinking(npc) or now < npc.nextRestAt then
			return false
		end
		npc.nextRestAt = now + restPause(npc)
		local found = findSeat(npc)
		if found == nil then
			return false
		end
		found.leaveAt = now + 25 -- столько есть на дорогу
		npc.seat = found
		seat = found
	end
	local place = seat :: Seat
	local offset = place.at - npc.root.Position
	-- садится на самом месте; если к нему не подойти вплотную, хватит и того, где встал
	local gap = Vector3.new(offset.X, 0, offset.Z).Magnitude
	local there = gap < (if place.reached then 2.2 elseif now - npc.stallAt > 1.2 then 1.6 else 0.7)
	if now > place.leaveAt or (place.reached and not there) then
		npc.seat = nil
		npc.nextRestAt = now + restPause(npc)
		return false
	end
	if not there then
		moveTo(npc, place.at, false)
		setState(npc, "Patrol")
		return true
	end
	if not place.reached then
		place.reached = true
		place.leaveAt = now + rng:NextNumber(A.RestMin, A.RestMax)
		npc.goal = nil
		stop(npc)
	end
	face(npc, place.look)
	setState(npc, "Rest")
	return true
end

-- true — стоит и говорит с соседом. Сидящий у костра остаётся сидеть.
local function chatting(npc: Npc, now: number): boolean
	local chat = npc.chat
	if chat == nil then
		return false
	end
	if now > chat.till then
		npc.chat = nil
		return false
	end
	local seat = npc.seat
	if seat and seat.reached then
		seat.leaveAt = math.max(seat.leaveAt, now + 2)
		return false
	end
	if npc.seat or npc.errand then
		return false -- идёт к костру или по делу: договорит на ходу
	end
	npc.goal = nil
	stop(npc)
	face(npc, chat.at)
	setState(npc, "Idle")
	return true
end

-- Повернуться к собеседнику и постоять с ним seconds секунд.
function AIService.converse(npc: Npc, at: Vector3, seconds: number)
	npc.chat = { at = at, till = os.clock() + seconds }
end

-- true — стоит и слушает игрока. Сидящий у костра остаётся сидеть.
local function attend(npc: Npc, now: number): boolean
	local listen = npc.listen
	if listen == nil then
		return false
	end
	local character = listen.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if now > listen.till or root == nil or not root:IsA("BasePart") then
		npc.listen = nil
		return false
	end
	local seat = npc.seat
	if seat and seat.reached then
		seat.leaveAt = math.max(seat.leaveAt, now + 2)
		return false
	end
	npc.goal = nil
	stop(npc)
	face(npc, root.Position)
	setState(npc, "Idle")
	return true
end

function AIService.listen(npc: Npc, player: Player, seconds: number)
	npc.listen = { player = player, till = os.clock() + seconds }
end

-- Готов ли этот человек поговорить с игроком.
function AIService.sociable(npc: Npc, s: Session): boolean
	return npc.alive
		and thinking(npc)
		and npc.bout == nil
		and not npc.spared
		and not AIService.inCombat(npc)
		and (npc.state == "Idle" or npc.state == "Patrol" or npc.state == "Rest")
		and not isHostileTo(npc, s)
end

-- Поиск артефактов в зоне видимости: любой бродячий NPC любой человеческой фракции может заметить
-- артефакт в аномалии, подойти и забрать его себе в лут.
local ART_SCAN_RANGE = 75
local ART_MAX_CARRY = 3
local function scavengeArtifact(npc: Npc, now: number): boolean
	if not thinking(npc) or npc.bout ~= nil or (npc.spawner and npc.spawner.post ~= nil) then
		npc.artTarget = nil
		return false
	end
	local art = npc.artTarget
	if art then
		if art.holder.Parent == nil or now - art.since > 25 then
			npc.artTarget = nil
			return false
		end
		local gap = ((art.pos - npc.root.Position) * Vector3.new(1, 0, 1)).Magnitude
		if gap <= 7 then
			local taken = AnomalyService.npcTake(art.holder)
			if taken then
				table.insert(npc.finds, taken)
			end
			npc.artTarget = nil
			npc.nextArtScan = now + 20
			stop(npc)
			setState(npc, "Idle")
			return true
		end
		moveTo(npc, art.pos, false)
		setState(npc, "Patrol")
		return true
	end
	if npc.seat ~= nil or #npc.finds >= ART_MAX_CARRY or now < npc.nextArtScan then
		return false
	end
	npc.nextArtScan = now + rng:NextNumber(3, 5)
	local range = math.min(npc.archetype.detectRange, ART_SCAN_RANGE)
	local holder, pos = AnomalyService.findVisibleArtifact(npc.root.Position, range, { folder })
	if holder == nil or pos == nil then
		return false
	end
	for _, other in npcs do
		if other ~= npc and other.alive and other.artTarget and other.artTarget.holder == holder then
			return false
		end
	end
	npc.artTarget = { holder = holder, pos = pos, since = now }
	npc.goal = nil
	moveTo(npc, pos, false)
	setState(npc, "Patrol")
	return true
end

local function patrol(npc: Npc, now: number)
	if rest(npc, now) then
		return
	end
	if npc.goal and (npc.root.Position - npc.goal).Magnitude > 3 and now < npc.nextMoveAt + 10 then
		setState(npc, "Patrol")
		return
	end
	if npc.goal then -- пришёл: цель снята, теперь можно посторониться
		npc.goal = nil
		stop(npc)
	end
	if now < npc.nextMoveAt then
		setState(npc, "Idle")
		return
	end
	local goal: Vector3? = nil
	for _ = 1, 6 do
		local angle = rng:NextNumber() * math.pi * 2
		local r = rng:NextNumber() * npc.radius
		local point = npc.home + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		if awayFromFire(npc.root.Position, point) and not inHazard(npc, point) and not occupied(npc, point, 5) then
			goal = point
			break
		end
	end
	npc.nextMoveAt = now + rng:NextNumber(A.PatrolIdleMin, A.PatrolIdleMax)
	if goal == nil then
		setState(npc, "Idle")
		return
	end
	npc.goal = goal
	moveTo(npc, goal, false)
	setState(npc, "Patrol")
end

-- Зверь под открытым небом во время самого выброса.
local lethal = false
local function exposed(npc: Npc): boolean
	local pos = npc.root.Position
	return npc.archetype.kind == "Mutant" and pos.Y > DEEP and not EnvironmentService.isSheltered(pos)
end

-- Секунда выброса: мутанты под открытым небом гибнут, каждый в свой срок.
function AIService.scorch(dt: number)
	for _, npc in table.clone(npcs) do
		if npc.alive and exposed(npc) then
			npc.wound = nil
			AIService.damage(
				npc,
				npc.maxHealth * dt / Config.Emission.MutantLethalTime * rng:NextNumber(0.4, 1.6),
				"Emission"
			)
		end
	end
end

-- Мечется, не разбирая дороги, и забывает о добыче.
local function panic(npc: Npc, now: number): boolean
	if not lethal or not exposed(npc) then
		return false
	end
	npc.target = nil
	npc.foe = nil
	runFrom(npc, npc.root.Position + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * 10, now)
	npc.fleeUntil = now + rng:NextNumber(1.2, 3)
	return true
end

-- На время выброса люди бегут в укрытия. Вызывает WorldEventService при смене фазы.
function AIService.setEmission(active: boolean, deadly: boolean)
	lethal = deadly
	if emission == active then
		return
	end
	emission = active
	for _, npc in npcs do
		npc.shelters = nil
		npc.shelterIndex = 1
	end
end

-- true — тик потрачен на укрытие от выброса.
local function hide(npc: Npc, now: number): boolean
	if not emission or npc.bout or not thinking(npc) then
		return false
	end
	local spots: { Vector3 } = npc.shelters or EnvironmentService.sheltersNear(npc.root.Position, A.ShelterRange)
	npc.shelters = spots
	local spot: Vector3? = spots[npc.shelterIndex]
	if spot == nil then
		return false
	end
	if not EnvironmentService.isSheltered(npc.root.Position) then
		moveTo(npc, spot, true)
		npc.needPath = true
		setState(npc, "Flee")
		return true
	end
	-- внутри: стоять на месте и отвечать только тем, кого видно
	stop(npc)
	local s = chooseTarget(npc, now)
	local root = s and s.root
	if s and root then
		local dist = (root.Position - npc.root.Position).Magnitude
		if dist <= npc.archetype.attack.range and canSee(npc, s, dist) then
			setState(npc, "Attack")
			attack(npc, s, dist, now)
			return true
		end
	end
	setState(npc, "Idle")
	return true
end

-- Спасённый уходит подальше от игрока и пропадает, когда его никто не видит.
local function depart(npc: Npc, now: number)
	local W = Config.Wounded
	local at = npc.root.Position
	if not playerWithin(at, W.Unseen) or (now > npc.goneAt and not playerWithin(at, W.Close)) then
		despawn(npc)
		return
	end
	if npc.goal == nil or (at - npc.goal).Magnitude < 6 or now >= npc.nextMoveAt then
		local away = npc.root.CFrame.LookVector
		for _, s in PlayerService.all() do
			if s.root then
				away = at - s.root.Position
			end
		end
		away *= Vector3.new(1, 0, 1)
		-- упёрся: пробовать любую сторону
		local turn = if npc.goal and (at - npc.chasePos).Magnitude < 6 then math.pi else 0.7
		local dir = CFrame.Angles(0, rng:NextNumber(-turn, turn), 0)
			* (if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis)
		npc.goal = at + dir * rng:NextNumber(40, 60)
		npc.chasePos = at
		npc.nextMoveAt = now + 10
	end
	moveTo(npc, npc.goal :: Vector3, false)
	npc.pace = A.JogSpeed
	setState(npc, "Patrol")
end

local function think(npc: Npc, now: number)
	local a = npc.archetype
	if npc.expiresAt and now > npc.expiresAt and npc.target == nil and npc.foe == nil then
		despawn(npc)
		return
	end
	-- провалился под карту или выброшен физикой далеко за её край
	if npc.root.Position.Y < Workspace.FallenPartsDestroyHeight + 20 or npc.root.Position.Y > npc.home.Y + 600 then
		despawn(npc)
		return
	end

	if now < npc.staggerUntil then
		stop(npc)
		return
	end
	npc.watch = nil
	local den = npc.den
	if den and now > den.till and npc.target == nil and npc.foe == nil then
		npc.home = den.home -- след потерян, пора в логово
		npc.den = nil
	end

	-- бегство
	if npc.fleeUntil > now then
		setState(npc, "Flee")
		return
	end
	if npc.broke and npc.health / npc.maxHealth > 0.6 then
		npc.broke = false
	end
	if a.fleeHealth and not npc.broke and npc.health / npc.maxHealth <= a.fleeHealth and npc.target then
		local t = npc.target
		local char = t and t.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then
			npc.target = nil
			if t and thinking(npc) and a.attack.kind ~= "Melee" and not npc.bout then
				npc.broke = true
				AIService.lost(npc, r.Position, now) -- отдышится и вернётся искать
			end
			runFrom(npc, r.Position, now)
			return
		end
	end

	if hide(npc, now) or panic(npc, now) then
		return
	end
	if npc.spared then
		depart(npc, now)
		return
	end

	-- раненый или мирный NPC бежит и от враждебного NPC
	local foe = scanFoe(npc, now)
	if foe and a.fleeHealth and npc.health / npc.maxHealth <= a.fleeHealth then
		npc.foe = nil
		runFrom(npc, foe.root.Position, now)
		return
	end

	npc.rouse = nil
	local s, perceived = chooseTarget(npc, now)
	local wasOnFoe = npc.onFoe
	-- игрок важнее, если враждебный NPC не стоит заметно ближе
	if foe and not a.passive then
		local foeDist = (foe.root.Position - npc.root.Position).Magnitude
		local playerDist = if s and s.root then (s.root.Position - npc.root.Position).Magnitude else math.huge
		if foeDist < playerDist * (if npc.onFoe then 0.9 else 0.6) then
			local minded = npc.nearPlayer and thinking(npc) and a.attack.kind ~= "Melee" -- укрытия ему ищет тактика
			if minded or not takeCover(npc, foe.root.Position, now) then
				fightFoe(npc, foe, now)
			end
			return
		end
	end
	npc.onFoe = false
	if s == nil then
		local t = npc.target
		if t and npc.lastKnown and now - npc.lastSeen < A.LoseTargetAfter and not isIgnored(npc, t, now) then
			-- идти к последней известной позиции
			moveTo(npc, npc.lastKnown, true)
			setState(npc, "Alert")
			return
		end
		if t and npc.lastKnown and thinking(npc) and not npc.bout and not isIgnored(npc, t, now) then
			local gone = PlayerService.alive(t) -- погибшего и ушедшего в лагерь не ищут
			if gone and not EnvironmentService.isCombatDisabled(npc.lastKnown) then
				AIService.lost(npc, npc.lastKnown, now)
			end
		end
		npc.target = nil
		local rouse = npc.rouse
		if rouse and npc.seat == nil then
			stop(npc)
			face(npc, rouse)
			setState(npc, "Alert")
			return
		end
		if
			a.regen
			and foe == nil
			and npc.health < npc.maxHealth
			and now - npc.hurtAt > A.RegenDelay
			and now >= npc.nextRegenAt
		then
			npc.nextRegenAt = now + 1
			npc.health = math.min(npc.maxHealth, npc.health + npc.maxHealth * a.regen)
			npc.humanoid.Health = npc.health
			npc.model:SetAttribute("ZoneHealth", math.floor(npc.health))
		end
		if attend(npc, now) then
			return
		end
		local go, look = AIService.wary(npc, now)
		if go == nil and look == nil then
			go, look = AIService.comb(npc, now)
		end
		if go then
			moveTo(npc, go, false)
			npc.pace = A.JogSpeed
			npc.needPath = npc.nearPlayer
			setState(npc, "Alert")
			return
		elseif look then
			stop(npc)
			face(npc, look)
			setState(npc, "Alert")
			return
		end
		if chatting(npc, now) or runErrand(npc, now) or scavengeArtifact(npc, now) then
			return
		end
		-- далеко от дома — вернуться. К костру отпускают и дальше: иначе на границе NPC разворачивался
		-- каждый шаг ИИ, то к огню, то к дому, и дёргался на месте.
		local leash = npc.radius * 2.5
		local seat = npc.seat
		if seat and (seat.at - npc.home).Magnitude < A.RestRange + SEAT_REACH then
			leash = math.max(leash, (seat.at - npc.home).Magnitude + 6)
		end
		if (npc.root.Position - npc.home).Magnitude > leash then
			npc.seat = nil
			local place = npc.home + npc.slot
			npc.goal = place
			moveTo(npc, place, false)
			if thinking(npc) then
				npc.pace = A.JogSpeed
			end
			setState(npc, "Patrol")
			return
		end
		patrol(npc, now)
		return
	end

	local root = s.root :: BasePart
	if npc.target ~= s.player then
		raiseAlarm(npc, s.player, now)
	end
	npc.target = s.player
	npc.huntUntil = now + A.HuntTime
	npc.huntedBy = s.player
	if perceived or npc.lastKnown == nil then
		npc.lastSeen = now
		npc.lastKnown = root.Position
	end
	-- не видя игрока, NPC бежит туда, где видел его в последний раз
	local goal = npc.lastKnown :: Vector3
	local dist = (root.Position - npc.root.Position).Magnitude
	local atk = a.attack
	if atk.kind ~= "Melee" and thinking(npc) then
		local visible = canSee(npc, s, dist)
		if visible then
			npc.clearAt = now
		end
		if AIService.lob(npc, s, goal, visible, now) then
			stop(npc)
			face(npc, goal)
			setState(npc, "Alert")
			return
		end
		local contact: Contact = {
			id = s.player,
			at = if visible then root.Position else goal,
			visible = visible,
			dist = if visible then dist else (goal - npc.root.Position).Magnitude,
			-- щелчок магазина и возню с аптечкой слышно только вблизи
			busy = (s.reloading or s.using ~= nil) and (visible or dist < Config.Tactics.HearBusy),
		}
		local order = AIService.tactics(npc, contact, now)
		if order then
			if obey(npc, order, now) and visible then
				attack(npc, s, dist, now)
			end
			return
		end
	end
	if takeCover(npc, root.Position, now) then
		return
	end

	local held = npc.state == "Attack" and not wasOnFoe
	if atk.kind == "Melee" then
		local reach = atk.range + math.max(npc.root.Size.X, npc.root.Size.Z) / 2
		local dash = a.kind == "Mutant" and AIService.darting(npc, now)
		if dash or dist > (if held then reach + 1 else reach) or not clearToPlayer(npc, s) then
			local way = if a.kind == "Mutant" then AIService.prowl(npc, s.player, goal, now) else goal
			if not chase(npc, s.player, way, now) then
				giveUp(npc, s.player, root.Position, now)
			end
		else
			if now >= npc.dodgeUntil then
				stop(npc)
			end
			setState(npc, "Attack")
			attack(npc, s, dist, now)
			AIService.prowl(npc, s.player, goal, now) -- заметить удар: после него отскакивают
		end
	else
		local visible = canSee(npc, s, dist)
		if visible then
			npc.clearAt = now
		end
		if AIService.lob(npc, s, goal, visible, now) then
			stop(npc)
			face(npc, goal)
			setState(npc, "Alert")
			return
		end
		if
			not Combat.holdsPosition(
				held,
				dist,
				atk.range * npc.reach,
				atk.range,
				if visible then 0 else now - npc.clearAt
			)
		then
			local waited = npc.waitGoal
			if waited and (goal - waited).Magnitude > 6 then
				npc.waitGoal = nil
				npc.chaseTarget = nil -- цель перешла: попробовать дойти снова
			end
			if not chase(npc, s.player, goal, now) then
				if dist <= atk.range and now - npc.hurtAt > A.HurtMemory then
					-- ближе не подойти, но и не стреляют: ждать, глядя туда, где видел игрока
					stop(npc)
					npc.waitGoal = npc.waitGoal or goal
					face(npc, goal)
					setState(npc, "Alert")
				else
					giveUp(npc, s.player, root.Position, now)
				end
			end
		else
			holdOrDodge(npc, if visible then root.Position else goal, now)
			setState(npc, "Attack")
			if visible then
				attack(npc, s, dist, now)
			end
		end
	end
end

-- ============================================================ спавнеры

local function playerNear(position: Vector3, radius: number): boolean
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") and (r.Position - position).Magnitude < radius then
			return true
		end
	end
	return false
end

local SPAWN_GAP = 2.5 -- от середины тела до стены, studs
local LEFT_RADIUS = 12 -- по стольку гуляют помощники, вернувшись к своим

local function spawnWalls(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local skip: { Instance } = { folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	return params
end

local function spawnFrom(sp: Spawner)
	-- место для отрядов фоновой симуляции точки карты не занимают
	if AIService.count() >= A.MaxActiveNpcs - Config.ALife.MaxOnlineNpcs then
		retryLater(sp, 5)
		return
	end
	local center = if sp.left then sp.leaveAt else Markers.position(sp.marker)
	if center == nil then
		return
	end
	local angle = rng:NextNumber() * math.pi * 2
	local r = rng:NextNumber() * math.min(sp.radius, 8)
	local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local wall = Workspace:Raycast(center, dir * (r + SPAWN_GAP), spawnWalls())
	if wall then -- метка в комнате: за стену не выносить
		r = math.max(0, wall.Distance - SPAWN_GAP)
	end
	local pos = center + dir * r
	local chief = Ringleaders.get(sp.id)
	local npc = AIService.spawn(sp.archetype, pos, {
		faction = sp.faction,
		spawner = sp,
		radius = sp.radius,
		assetHint = sp.assetHint,
		anchor = center,
		name = if chief then chief.name else Markers.str(sp.marker, "NpcName"),
		weapon = chief and chief.weapon,
	})
	if npc then
		sp.alive += 1
		if sp.left then
			npc.radius = LEFT_RADIUS
		elseif sp.rallied and sp.rallyAt then
			npc.home = sp.rallyAt
		end
	else
		-- достигнут лимит NPC
		retryLater(sp, 5)
	end
end

local function addSpawner(inst: Instance, a: Archetype, faction: string, assetHint: string?, radiusAttr: string)
	local sp: Spawner = {
		id = Markers.str(inst, "SpawnId", inst.Name) or inst.Name,
		marker = inst,
		archetype = a,
		faction = faction,
		count = math.clamp(math.floor(Markers.num(inst, "Count", 1)), 1, 12),
		radius = Markers.num(inst, radiusAttr, 25),
		assetHint = assetHint,
		alive = 0,
		pending = {},
		awake = false,
		reserve = 0,
		post = Markers.str(inst, "GuardPost"),
		after = Markers.str(inst, "WakeAfter"),
		delay = Markers.num(inst, "WakeDelay", 0),
		dueAt = nil,
		quietAfter = Markers.str(inst, "QuietAfter"),
		assault = inst:GetAttribute("Assault") == true,
		assaultUntil = 0,
		assaultAfter = 0,
		garrison = Markers.str(inst, "Garrison"),
		quest = Markers.str(inst, "ForQuest"),
		rallyAt = nil,
		rallied = false,
		leaveAfter = Markers.str(inst, "LeaveAfter"),
		leaveAt = nil,
		left = false,
	}
	local rally = inst:GetAttribute("RallyAt")
	sp.rallyAt = if typeof(rally) == "Vector3" then rally else nil
	local leave = inst:GetAttribute("LeaveAt")
	sp.leaveAt = if typeof(leave) == "Vector3" then leave else nil
	sp.reserve = sp.count
	table.insert(spawners, sp)
end

-- LeaveAfter: дело сделано, помощники уходят к своим. На поле боя им больше нечего делать.
local function updateLeave()
	for _, sp in spawners do
		local step, goal = sp.leaveAfter, sp.leaveAt
		if step == nil or goal == nil then
			continue
		end
		local gone, someone = false, false
		for _, s in PlayerService.all() do
			if s.loaded then
				someone = true
				gone = gone or QuestLogic.did(s.profile.quests, Quests.all(), "Interact", step)
			end
		end
		if not someone or gone == sp.left then
			continue
		end
		sp.left = gone
		if not gone then
			sp.rallied = false -- загружено сохранение, где бой ещё впереди
		end
		local center = Markers.position(sp.marker)
		for _, npc in npcs do
			if npc.spawner == sp then
				npc.home = if gone then goal else center or npc.home
				npc.radius = if gone then LEFT_RADIUS else sp.radius
				npc.seat = nil
				npc.goal = nil
				npc.nextRestAt = os.clock() + rng:NextNumber(A.RestPauseMin, A.RestPauseMax)
			end
		end
	end
end

-- Точки вдали от игрока спят: NPC там нет, помнится только, сколько их живо.
-- Иначе большая карта упирается в MaxActiveNpcs и думает за тех, кого никто не видит.
local function wake(sp: Spawner)
	sp.awake = true
	if sp.assault and sp.assaultUntil == 0 then
		sp.assaultUntil = os.clock() + A.AssaultTime
	end
	local n = sp.reserve
	sp.reserve = 0
	for _ = 1, n do
		local ok, err = (pcall :: any)(spawnFrom, sp)
		if not ok then
			warn(("[Zone] spawn %s error: %s"):format(sp.marker:GetFullName(), tostring(err)))
		end
	end
end

local function sleep(sp: Spawner)
	local mine: { Npc } = {}
	for _, npc in npcs do
		if npc.spawner == sp and npc.alive then
			-- ушедших за игроком не убирать у него на глазах
			if playerNear(npc.root.Position, A.SleepRange) then
				return
			end
			table.insert(mine, npc)
		end
	end
	sp.awake = false
	sp.reserve = #mine
	sp.alive = 0
	for _, npc in mine do
		npc.spawner = nil -- это не гибель: места в очереди не занимает
		despawn(npc)
	end
end

-- Взято ли задание хоть у кого-то, а с done — сдано ли оно.
local function questState(id: string): (boolean, boolean)
	local active, done = false, false
	for _, s in PlayerService.all() do
		if s.loaded then
			active = active or s.profile.quests.active[id] ~= nil
			done = done or s.profile.quests.completed[id] ~= nil
		end
	end
	return active, done
end

-- Облава по заданию приходит один раз: отбил её, больше на этом месте никого.
local function beaten(sp: Spawner): boolean
	local post = if sp.assault and sp.after then sp.garrison else nil
	if post == nil then
		return false
	end
	for _, s in PlayerService.all() do
		if s.loaded and QuestLogic.did(s.profile.quests, Quests.all(), "Event", "Clear:" .. post) then
			return true
		end
	end
	return false
end

-- Сделал ли хоть кто-то этот шаг задания.
local function stepDone(target: string): boolean
	for _, s in PlayerService.all() do
		if s.loaded and QuestLogic.did(s.profile.quests, Quests.all(), "Interact", target) then
			return true
		end
	end
	return false
end

-- Очнуться в этой точке — снова попасть под огонь: рядом враг, её видит стрелок или до неё дойдёт облава.
function AIService.besieged(s: Session, position: Vector3): boolean
	local D = Config.Death
	local head = position + Vector3.new(0, 4, 0)
	for _, npc in npcs do
		if not npc.alive or not isHostileTo(npc, s) then
			continue
		end
		local dist = (npc.root.Position - position).Magnitude
		if dist < D.RespawnClearRadius then
			return true
		end
		if npc.archetype.attack.kind == "Ranged" and dist < D.RespawnGunRadius then
			local eye = npc.root.Position + Vector3.new(0, npc.root.Size.Y * 0.4, 0)
			if Markers.raycast(eye, head - eye, { folder }) == nil then
				return true
			end
		end
	end
	-- облава, пока игрок далеко, спит вместе со своей точкой и проснётся, как только он очнётся рядом
	for _, sp in spawners do
		local center = if sp.assault and sp.alive + sp.reserve > 0 then Markers.position(sp.marker) else nil
		local called = center ~= nil
			and (sp.after == nil or stepDone(sp.after))
			and not beaten(sp)
			and FactionService.isHostile(s, sp.faction)
		if center and called and (center - position).Magnitude < D.RespawnGunRadius then
			return true
		end
	end
	return false
end

-- WakeAfter: эти люди приходят, только когда игрок сделал шаг задания. ForQuest: когда он взял задание.
-- WakeDelay: не сразу. Отсчёт идёт с первой проверки, то есть пока игрок рядом.
local function arrived(sp: Spawner): boolean
	if sp.quietAfter and stepDone(sp.quietAfter) then
		return false
	end
	if sp.quest then
		local active, done = questState(sp.quest)
		if not (active or done) then
			return false
		end
	end
	local target = sp.after
	if target == nil then
		return true
	end
	if beaten(sp) or not stepDone(target) then
		return false
	end
	local due = sp.dueAt or os.clock() + sp.delay
	sp.dueAt = due
	return os.clock() >= due
end

-- QuietAfter: шаг сделан, обитатели уходят. Кто дерётся или стоит на виду, остаётся, пока игрок рядом.
local function dismiss(sp: Spawner)
	local mine: { Npc } = {}
	for _, npc in npcs do
		local busy = npc.target ~= nil or npc.foe ~= nil
		if npc.spawner == sp and npc.alive and not busy and not playerNear(npc.root.Position, A.QuietRange) then
			table.insert(mine, npc)
		end
	end
	for _, npc in mine do
		npc.spawner = nil -- это не гибель
		sp.alive -= 1
		despawn(npc)
	end
end

-- Assault: облава идёт к игроку, даже когда ещё не видит его. Убежавшего далеко не преследует.
local function updateAssault(now: number)
	for _, sp in spawners do
		local center = if sp.assault
				and sp.awake
				and sp.assaultUntil == 0
				and now >= sp.assaultAfter
			then Markers.position(sp.marker)
			else nil
		if center == nil or sp.alive == 0 then
			continue
		end
		for _, s in PlayerService.all() do
			local root = if PlayerService.alive(s.player) then s.root else nil
			if root and (root.Position - center).Magnitude < A.AssaultRange then
				sp.assaultUntil = now + A.AssaultTime
			end
		end
	end
	for _, npc in npcs do
		local sp = npc.spawner
		if sp == nil or now >= sp.assaultUntil or not npc.alive or npc.target or npc.foe then
			continue
		end
		local prey: Session?, near = nil, A.AssaultRange
		for _, s in PlayerService.all() do
			local root = if PlayerService.alive(s.player) then s.root else nil
			local dist = if root then (root.Position - npc.root.Position).Magnitude else math.huge
			if dist < near then
				prey, near = s, dist
			end
		end
		if prey and prey.root then
			AIService.sic(npc, prey.player, prey.root.Position)
		end
	end
end

-- ForQuest: помощники ждут на месте сбора. Подошёл игрок с заданием — идут на пост, который до этого не трогали.
local function updateRally()
	for _, sp in spawners do
		local quest, goal = sp.quest, sp.rallyAt
		if quest == nil or goal == nil or sp.rallied or sp.left or not sp.awake then
			continue
		end
		local center = Markers.position(sp.marker)
		local active, done = questState(quest)
		local near: Player? = nil
		for _, s in PlayerService.all() do
			local root = if PlayerService.alive(s.player) then s.root else nil
			if center and root and (root.Position - center).Magnitude < Markers.num(sp.marker, "RallyRange", 24) then
				near = s.player
			end
		end
		if not done and not (active and near) then
			continue
		end
		for _, other in spawners do -- вся группа поднимается разом
			if other.quest ~= quest or other.rallied then
				continue
			end
			other.rallied = true
			for _, npc in npcs do
				if npc.spawner == other then
					npc.home = other.rallyAt or npc.home
					npc.seat = nil
					npc.goal = nil
				end
			end
			local line = Markers.str(other.marker, "RallyLine")
			if near and line and not done then
				PlayerService.notify(near, "Quest", line, 8)
			end
		end
	end
end

local function updateSleep()
	local woken = 0
	for _, sp in spawners do
		local pos = if sp.marker.Parent then Markers.position(sp.marker) else nil
		if pos == nil then
			continue
		end
		if sp.awake then
			if not playerNear(pos, A.SleepRange) then
				sleep(sp)
			elseif sp.quietAfter and sp.alive > 0 and stepDone(sp.quietAfter) then
				dismiss(sp)
			end
		elseif woken < A.WakePerTick and playerNear(pos, A.WakeRange) and arrived(sp) then
			wake(sp)
			woken += 1
		end
	end
end

-- Главарь убит, а ствол его никто не взял: вернётся. Ствол взят: место пусто навсегда.
local chiefDue: { [string]: number } = {}

local function updateChief(sp: Spawner, chief: Ringleaders.Ringleader, now: number)
	local wanted = false
	for _, s in PlayerService.all() do
		wanted = wanted or s.loaded and Ringleaders.wanted(chief, s.profile.trophies)
	end
	if not wanted then
		table.clear(sp.pending)
		chiefDue[sp.id] = nil
	elseif #sp.pending > 0 or (if sp.awake then sp.alive else sp.reserve) > 0 then
		chiefDue[sp.id] = nil
	elseif chiefDue[sp.id] == nil then
		chiefDue[sp.id] = now + A.ChiefReturn
	elseif now >= chiefDue[sp.id] then
		chiefDue[sp.id] = nil
		table.insert(sp.pending, now)
	end
end

local function updateSpawners(now: number)
	for _, sp in spawners do
		local chief = Ringleaders.get(sp.id)
		if chief then
			updateChief(sp, chief, now)
		end
		if #sp.pending == 0 or sp.marker.Parent == nil then
			continue
		end
		for i = #sp.pending, 1, -1 do
			if now < sp.pending[i] then
				continue
			end
			if not sp.awake then
				table.remove(sp.pending, i)
				sp.reserve = math.min(sp.reserve + 1, sp.count)
				continue
			end
			local pos = Markers.position(sp.marker)
			if pos and not playerNear(pos, A.SpawnDistance) then
				table.remove(sp.pending, i)
				if sp.alive < sp.count and not beaten(sp) then
					spawnFrom(sp)
				end
			end
		end
	end
end

-- ============================================================ население карты

local function living(sp: Spawner): number
	return (if sp.awake then sp.alive else sp.reserve) + #sp.pending
end

export type Match = (archetypeId: string, faction: string) -> boolean

-- Сколько подходящих живёт на точках карты и ходит с отрядами рядом с игроком.
function AIService.population(match: Match): number
	local n = 0
	for _, npc in npcs do
		if npc.alive and npc.bout == nil and not npc.spared and match(npc.archetype.id, npc.faction) then
			n += 1
		end
	end
	for _, sp in spawners do
		if match(sp.archetype.id, sp.faction) then
			n += #sp.pending + (if sp.awake then 0 else sp.reserve)
		end
	end
	return n
end

-- Живых и мест на всех точках карты.
-- Отладка: вид вымер, живых нет ни рядом, ни на спящих точках.
function AIService.cull(match: Match): number
	local n = 0
	for _, sp in spawners do
		if match(sp.archetype.id, sp.faction) then
			n += #sp.pending + sp.reserve
			table.clear(sp.pending)
			sp.reserve = 0
		end
	end
	for _, npc in table.clone(npcs) do
		if npc.alive and npc.bout == nil and match(npc.archetype.id, npc.faction) then
			AIService.damage(npc, 1e6, "Bleeding", nil, nil, nil)
			n += 1
		end
	end
	return n
end

function AIService.census(): (number, number)
	local alive, places = 0, 0
	for _, sp in spawners do
		alive += living(sp)
		places += sp.count
	end
	return alive, places
end

-- Тяжело раненный убежал далеко от своей точки: место он больше не держит, гоняться за ним по карте не нужно.
local function deserted(npc: Npc): boolean
	local sp, limit = npc.spawner, npc.archetype.fleeHealth
	local center = if sp then Markers.position(sp.marker) else nil
	return center ~= nil
		and limit ~= nil
		and npc.health / npc.maxHealth <= limit
		and (npc.root.Position - center).Magnitude > A.DesertRange
end

-- Сколько живых держит место (Garrison) и где их точки. nil: такого места на карте нет.
function AIService.holders(garrison: string): (number?, { Vector3 })
	local left: number? = nil
	local spots: { Vector3 } = {}
	for _, sp in spawners do
		if sp.garrison == garrison then
			local n = living(sp)
			for _, npc in npcs do
				if n > 0 and npc.spawner == sp and npc.alive and deserted(npc) then
					n -= 1
				end
			end
			left = (left or 0) + n
			local at = if n > 0 then Markers.position(sp.marker) else nil
			if at then
				table.insert(spots, at)
			end
		end
	end
	return left, spots
end

-- Есть ли кто живой на точке этого маркера.
function AIService.inhabited(marker: Instance): boolean
	for _, sp in spawners do
		if sp.marker == marker then
			return living(sp) > 0 and arrived(sp)
		end
	end
	return false
end

-- Точки, где кого-то убили: SpawnId -> сколько осталось.
function AIService.nests(): { [string]: number }
	local out: { [string]: number } = {}
	for _, sp in spawners do
		local n = living(sp)
		if n < sp.count then
			out[sp.id] = n
		end
	end
	return out
end

-- Расставить население заново: новая игра или загрузка. Точки проснутся сами, когда игрок подойдёт.
function AIService.populate(saved: { [string]: number }?)
	local left: { [string]: number } = saved or {}
	local old: { Npc } = {}
	for _, npc in npcs do
		if npc.spawner then
			table.insert(old, npc)
		end
	end
	for _, npc in old do
		npc.spawner = nil
		despawn(npc)
	end
	for _, sp in spawners do
		sp.alive = 0
		sp.awake = false
		sp.pending = {}
		sp.assaultUntil = 0 -- загружен слепок до облавы: она должна прийти заново
		sp.dueAt = nil
		sp.rallied = false
		sp.reserve = math.clamp(left[sp.id] or sp.count, 0, sp.count)
	end
end

-- Загрузка слепка: убитые после него снова живы, их тел быть не должно.
function AIService.clearBodies(at: number)
	for _, body in CollectionService:GetTagged(Tags.Corpse) do
		local died = body:GetAttribute("DiedAt")
		if type(died) == "number" and died >= at then
			body:Destroy()
		end
	end
end

export type Vacancy = { id: string, at: Vector3, archetype: string, faction: string, human: boolean }

-- Опустевшие места, которые могут занять пришлые. Посты с GuardPost зачищены навсегда, облава здесь и не жила,
-- а убитого главаря не заменит никто.
function AIService.vacancies(): { Vacancy }
	local out: { Vacancy } = {}
	for _, sp in spawners do
		local at = if sp.marker.Parent then Markers.position(sp.marker) else nil
		if
			at
			and at.Y > DEEP
			and not sp.awake
			and sp.post == nil
			and not sp.assault
			and living(sp) < sp.count
			and Ringleaders.get(sp.id) == nil
		then
			table.insert(out, {
				id = sp.id,
				at = at,
				archetype = sp.archetype.id,
				faction = sp.faction,
				-- у зомбированных фракция мутантов: без этой оговорки их место занимали крысы
				human = sp.archetype.kind == "Human" and not sp.archetype.mindless,
			})
		end
	end
	return out
end

-- Один пришедший остаётся жить на точке.
function AIService.settle(id: string): boolean
	for _, sp in spawners do
		if sp.id == id and not sp.awake and living(sp) < sp.count then
			sp.reserve += 1
			return true
		end
	end
	return false
end

-- Мутанты с окрестных точек идут на след: настоящие, уже живущие рядом. Не дождавшись добычи, возвращаются в логово.
function AIService.hunt(
	kinds: { [string]: boolean },
	target: Vector3,
	near: number,
	far: number,
	most: number,
	seconds: number
): { Npc }
	local found: { { npc: Npc, d: number } } = {}
	for _, npc in npcs do
		if npc.alive and npc.spawner and npc.den == nil and kinds[npc.archetype.id] and not AIService.inCombat(npc) then
			local at = npc.root.Position
			local d = (at - target).Magnitude
			if d >= near and d <= far and at.Y > DEEP then
				table.insert(found, { npc = npc, d = d })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.d < b.d
	end)
	local out: { Npc } = {}
	for i = 1, math.min(most, #found) do
		local npc = found[i].npc
		npc.den = { home = npc.home, till = os.clock() + seconds }
		npc.home = target
		npc.goal = nil
		table.insert(out, npc)
	end
	return out
end

-- ============================================================ гарнизоны точек

export type Garrison = {
	count: () -> number, -- живых сейчас
	awake: () -> boolean, -- бойцы настоящие, а не запись
	lose: () -> (), -- минус один в фоновом бою
	-- точка сменила хозяина. shift — смена подходит по одному; без неё место займут бойцы самого отряда
	take: (faction: string, archetype: Archetype, shift: boolean) -> (),
	restore: (faction: string, archetype: Archetype) -> (), -- хозяин из сохранения: гарнизон полный
}

-- Точки спавна людей не дальше radius от места — один гарнизон. nil: на карте там никого нет.
function AIService.garrison(at: Vector3, radius: number): Garrison?
	local mine: { Spawner } = {}
	for _, sp in spawners do
		local pos = Markers.position(sp.marker)
		if pos and sp.archetype.kind == "Human" and not sp.archetype.mindless and (pos - at).Magnitude <= radius then
			table.insert(mine, sp)
		end
	end
	if #mine == 0 then
		return nil
	end
	local natives: { [Spawner]: { faction: string, archetype: Archetype } } = {}
	for _, sp in mine do
		natives[sp] = { faction = sp.faction, archetype = sp.archetype }
	end
	local function hand(sp: Spawner, faction: string, archetype: Archetype)
		local native = natives[sp]
		sp.faction = faction
		sp.archetype = if faction == native.faction then native.archetype else archetype
		-- по маркеру хозяина узнают задания и костры
		sp.marker:SetAttribute("Faction", faction)
		sp.marker:SetAttribute("NpcArchetype", sp.archetype.id)
		sp.pending = {}
	end
	return {
		restore = function(faction, archetype)
			for _, sp in mine do
				if sp.faction == faction then
					if not sp.awake then
						sp.reserve = sp.count
						sp.pending = {}
					end
					continue
				end
				local old: { Npc } = {}
				for _, npc in npcs do
					if npc.spawner == sp then
						table.insert(old, npc)
					end
				end
				for _, npc in old do
					npc.spawner = nil
					despawn(npc)
				end
				hand(sp, faction, archetype)
				sp.alive = 0
				sp.awake = false -- проснётся сама, если игрок рядом
				sp.reserve = sp.count
			end
		end,
		count = function()
			local n = 0
			for _, sp in mine do
				n += if sp.awake then sp.alive else sp.reserve
			end
			return n
		end,
		awake = function()
			for _, sp in mine do
				if sp.awake then
					return true
				end
			end
			return false
		end,
		lose = function()
			for _, sp in mine do
				if not sp.awake and sp.reserve > 0 then
					sp.reserve -= 1
					return
				end
			end
		end,
		take = function(faction, archetype, shift)
			for _, sp in mine do
				-- прежние бойцы больше не вернутся, новые подходят по одному
				hand(sp, faction, archetype)
				sp.reserve = 0
				for i = sp.alive + 1, if shift then sp.count else 0 do
					table.insert(sp.pending, os.clock() + (i - 1) * Config.War.Reinforce)
				end
			end
		end,
	}
end

-- Фракция, которая сейчас держит проход (точки с GuardPost = "Gate"). nil: пост перебит, проход открыт.
function AIService.gateKeeper(): string?
	for _, sp in spawners do
		if sp.post == "Gate" and (if sp.awake then sp.alive else sp.reserve) > 0 then
			return sp.faction
		end
	end
	return nil
end

-- ============================================================ жизненный цикл

function AIService.init()
	for _, group in { GROUP, BODIES } do
		if not PhysicsService:IsCollisionGroupRegistered(group) then
			PhysicsService:RegisterCollisionGroup(group)
		end
	end
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	PhysicsService:CollisionGroupSetCollidable(GROUP, BODIES, false)
	local f = Instance.new("Folder")
	f.Name = "ZoneNpcs"
	f.Parent = Workspace
	folder = f

	Markers.each(Tags.MutantSpawn, function(inst)
		local value = Markers.str(inst, "MutantType")
		local a = Npcs.resolveMutant(value)
		if a == nil then
			warn(("[Zone] unknown MutantType '%s' on %s"):format(tostring(value), inst:GetFullName()))
			return
		end
		addSpawner(inst, a, a.faction, value, "TerritoryRadius")
	end)

	Markers.each(Tags.NpcSpawn, function(inst)
		local value = Markers.str(inst, "NpcArchetype")
		local a = Npcs.resolve(value)
		if a == nil then
			warn(("[Zone] unknown NpcArchetype '%s' on %s"):format(tostring(value), inst:GetFullName()))
			return
		end
		local faction = Factions.resolve(Markers.str(inst, "Faction")) or a.faction
		addSpawner(inst, a, faction, nil, "PatrolRadius")
	end)

	-- смерть игрока закрывает счёты: иначе в лагере его ждали бы у точки возрождения
	VitalsService.Died:Connect(function(s: Session)
		for _, sp in spawners do
			if sp.assault then
				sp.assaultUntil = 0
				sp.assaultAfter = os.clock() + A.AssaultPause + sp.delay -- второй волной и во второй раз
			end
		end
		for _, npc in npcs do
			npc.aggro[s.player] = nil
			npc.joinAt[s.player] = nil
			if npc.target == s.player then
				npc.target = nil
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		for _, npc in npcs do
			npc.aggro[player] = nil
			npc.joinAt[player] = nil
			npc.ignored[player] = nil
			if npc.target == player then
				npc.target = nil
			end
		end
	end)
end

function AIService.start()
	task.spawn(function()
		while true do
			task.wait(A.TickRate)
			local now = os.clock()
			-- убрать старый шум
			local i = 1
			while i <= #noises do
				if now - noises[i].time > 1.5 then
					table.remove(noises, i)
				else
					i += 1
				end
			end
			updateDark(now)
			for _, npc in npcs do
				if npc.alive and npc.model.Parent then
					sting(npc)
					if not npc.alive then
						continue
					end
					local ok, err = (pcall :: any)(think, npc, now)
					if npc.alive then
						applyWatch(npc)
					end
					if ok and npc.alive then
						spread(npc, now)
						ok, err = (pcall :: any)(steer, npc, now)
						-- разгон: скорость меняется ступеньками
						local gain = if npc.archetype.kind == "Human" then A.HumanAcceleration else A.Acceleration
						local speed, most = npc.humanoid.WalkSpeed, gain * A.TickRate
						if speed ~= npc.pace then
							npc.humanoid.WalkSpeed = speed + math.clamp(npc.pace - speed, -most, most)
						end
					end
					if not ok then
						warn("[Zone] AI think error: " .. tostring(err))
					end
				elseif npc.model.Parent == nil then
					npcs[npc.id] = nil
					npc.alive = false
					removed(npc, false)
					local sp = npc.spawner
					if sp then
						sp.alive = math.max(0, sp.alive - 1)
						retryLater(sp, 30)
					end
				end
			end
			updateLeave()
			updateSleep()
			updateAssault(now)
			updateRally()
			updateSpawners(now)
			local took = os.clock() - now
			spent += took
			worst = math.max(worst, took)
			ticks += 1
		end
	end)
end

return AIService
