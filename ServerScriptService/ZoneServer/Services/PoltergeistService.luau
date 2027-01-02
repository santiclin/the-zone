--!strict
-- Полтергейст: невидимка, который поднимает вещи и бросает их в игрока. Место и размах задаёт маркер Zone_Poltergeist,
-- бросает он только вещи с тегом Zone_PolterProp: сюжетные и лутовые предметы не трогает.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Tags = require(Shared.Tags)
local Flight = require(Shared.Poltergeist)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local VitalsService = require(script.Parent.VitalsService)
local CombatService = require(script.Parent.CombatService)
local ThrowService = require(script.Parent.ThrowService)

local PoltergeistService = {}

local C = Config.Poltergeist
local NAME = "Полтергейст"
local TICK = 0.1

type Prop = { part: BasePart, home: CFrame, held: boolean, moved: boolean }
type Ghost = {
	id: string,
	zone: BasePart,
	respawn: number,
	props: { Prop },
	core: Part?,
	health: number,
	from: Vector3,
	to: Vector3,
	began: number,
	seconds: number,
	nextThrow: number,
	backAt: number,
	emptySince: number,
}

local ghosts: { [Instance]: Ghost } = {}
local loose: { [string]: { Prop } } = {} -- вещи, чей хозяин ещё не найден
local folder: Folder
local rng = Random.new()

local function clock(): number
	return Workspace:GetServerTimeNow()
end

-- Луч по стенам и мебели: люди, звери и бросаемые вещи не мешают.
local function wall(g: Ghost, from: Vector3, way: Vector3): RaycastResult?
	local skip: { Instance } = { folder }
	for _, p in g.props do
		table.insert(skip, p.part)
	end
	for _, s in PlayerService.all() do
		if s.character then
			table.insert(skip, s.character)
		end
	end
	local npcs = Workspace:FindFirstChild("ZoneNpcs")
	if npcs then
		table.insert(skip, npcs)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	params.RespectCanCollide = true
	params.IgnoreWater = true
	return Workspace:Raycast(from, way, params)
end

local function position(g: Ghost): Vector3
	return Flight.drift(g.from, g.to, g.began, g.seconds, clock())
end

-- Плыть к точке: клиент читает атрибуты и рисует движение сам.
local function drift(g: Ghost, to: Vector3, speed: number)
	local core = g.core
	if not core then
		return
	end
	local from = position(g)
	g.from, g.to, g.began, g.seconds = from, to, clock(), (to - from).Magnitude / speed
	core:SetAttribute("From", from)
	core:SetAttribute("To", to)
	core:SetAttribute("Began", g.began)
	core:SetAttribute("Seconds", g.seconds)
end

-- Сквозь игрока он не плавает: пузырь перед самым лицом закрыл бы весь экран.
local function crowds(from: Vector3, to: Vector3): boolean
	local way = to - from
	for _, s in PlayerService.all() do
		if s.root then
			local k = math.clamp((s.root.Position - from):Dot(way) / math.max(way:Dot(way), 0.01), 0, 1)
			if k > 0 and (from + way * k - s.root.Position).Magnitude < C.Shy then
				return true
			end
		end
	end
	return false
end

local function wander(g: Ghost, speed: number)
	local size = g.zone.Size
	local here = position(g)
	for _ = 1, 8 do
		local spot = g.zone.CFrame
			* Vector3.new(
				(rng:NextNumber() - 0.5) * size.X,
				(rng:NextNumber() - 0.5) * size.Y,
				(rng:NextNumber() - 0.5) * size.Z
			)
		local way = spot - here
		if way.Magnitude > 6 and not crowds(here, spot) and not wall(g, here, way + way.Unit * 2.5) then
			drift(g, spot, speed)
			return
		end
	end
end

local function appear(g: Ghost)
	local core = Instance.new("Part")
	core.Name = "Poltergeist"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.one * C.Size
	core.Material = Enum.Material.Glass
	core.Color = Color3.fromRGB(190, 206, 214)
	core.Transparency = 0.9 -- прозрачнее 0.95 пули сервера пролетают насквозь (Markers.raycast)
	core.Anchored = true
	core.CanCollide = false
	core.CanTouch = false
	core.CastShadow = false
	core.Position = g.zone.Position
	core.Parent = folder
	g.core, g.health = core, C.Health
	g.from, g.to, g.began, g.seconds = g.zone.Position, g.zone.Position, clock(), 0
	g.nextThrow = os.clock() + C.Pause.Max
	core:AddTag(Tags.Ghost)
	wander(g, C.Speed)
end

-- Где вещь ляжет, если упадёт отсюда. nil: под ней пусто или тесно, пусть вернётся на своё место.
local function settle(g: Ghost, prop: Prop, at: Vector3): CFrame?
	local size = prop.part.Size
	local under = wall(g, at, Vector3.yAxis * -40)
	if not under or under.Normal.Y < 0.7 then
		return nil
	end
	local land = CFrame.new(under.Position + Vector3.yAxis * (size.Y / 2))
		* CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	for i = 0, 3 do
		local side = CFrame.Angles(0, i * math.pi / 2, 0).LookVector * (math.max(size.X, size.Z) * 0.6)
		if wall(g, land.Position, side) then
			return nil
		end
	end
	for _, other in g.props do
		local gap = other.part.Position - land.Position
		if
			other ~= prop
			and not other.held
			and math.abs(gap.Y) < 3
			and Vector3.new(gap.X, 0, gap.Z).Magnitude < 3.6
		then
			return nil
		end
	end
	return land
end

-- Прямо под собой, а если там занято — рядом.
local function floorUnder(g: Ghost, prop: Prop, at: Vector3): CFrame?
	local land = settle(g, prop, at)
	for i = 1, 10 do
		if land then
			return land
		end
		local aside = CFrame.Angles(0, rng:NextNumber(0, 6.28), 0).LookVector * (2 + i * 0.5)
		if not wall(g, at, aside) then
			land = settle(g, prop, at + aside)
		end
	end
	return land
end

-- Вещь падает, где её отпустили.
local function release(g: Ghost, prop: Prop, at: CFrame)
	local land = floorUnder(g, prop, at.Position) or prop.home
	Net.sendAll("Poltergeist", "fall", prop.part, at, Vector3.zero, 0, land)
	task.wait(Flight.drop(at.Y - land.Y))
	prop.part.CFrame = land
	prop.held, prop.moved = false, true
end

local function throw(g: Ghost, prop: Prop, victim: PlayerService.Session, rise: number)
	local part = prop.part
	local start = part.CFrame
	prop.held = true
	part.CanCollide = false
	if g.core then
		g.core:SetAttribute("Lifting", clock() + C.Lift)
	end
	Net.sendAll("Poltergeist", "lift", part, start, Vector3.yAxis * rise, C.Lift, nil)
	task.wait(C.Lift)
	local from = start + Vector3.yAxis * rise
	local root = victim.root
	if g.core == nil or victim.dead or not root then
		release(g, prop, from)
		return
	end

	-- стена на пути: вещь бьётся об неё и падает рядом
	local velocity, reach = Flight.aim(from.Position, root.Position, C.Fling)
	local radius = math.max(part.Size.X, part.Size.Z) / 2
	local seconds, last = reach + 0.6, from.Position
	local t = 0
	while t < reach + 0.6 do
		t += 1 / 30
		local next = Flight.at(from.Position, velocity, t)
		if wall(g, last, next - last) then
			seconds = t
			last -= (next - last).Unit * radius
			break
		end
		last = next
	end
	local land = floorUnder(g, prop, last) or prop.home
	Net.sendAll("Poltergeist", "fly", part, from, velocity, seconds, land)

	local began = os.clock()
	while os.clock() - began < seconds do
		task.wait()
		local at = Flight.at(from.Position, velocity, os.clock() - began)
		for player, s in PlayerService.all() do
			local body = s.root
			if body and not s.dead and Flight.hits(at, body.Position, C.Reach) then
				VitalsService.damage(player, C.Damage, "Melee", { source = NAME, sourcePosition = from.Position })
				release(g, prop, from.Rotation + at)
				return
			end
		end
	end
	task.wait(Flight.drop(last.Y - land.Y))
	part.CFrame = land
	prop.held, prop.moved = false, true
end

-- Кого и чем: игрок на виду у поднятой вещи. За колонной или стеной его не достать.
local function choose(g: Ghost): (Prop?, PlayerService.Session?, number)
	for _, s in PlayerService.all() do
		local root = s.root
		if s.dead or not root or not s.character or Markers.distanceTo(g.zone, root.Position) > C.Edge then
			continue
		end
		local ready: { { prop: Prop, rise: number } } = {}
		for _, p in g.props do
			local gap = (p.part.Position - root.Position).Magnitude
			if p.held or gap > C.Far or gap < C.Near then
				continue
			end
			local roof = wall(g, p.part.Position, Vector3.yAxis * (Flight.RISE + 2))
			local rise = if roof then math.max(0, roof.Distance - 2) else Flight.RISE
			if
				rise > 1.5
				and not wall(
					g,
					p.part.Position + Vector3.yAxis * rise,
					root.Position - p.part.Position - Vector3.yAxis * rise
				)
			then
				table.insert(ready, { prop = p, rise = rise })
			end
		end
		if #ready > 0 then
			local pick = ready[rng:NextInteger(1, #ready)]
			return pick.prop, s, pick.rise
		end
	end
	return nil, nil, 0
end

local function hurt(s: PlayerService.Session, g: Ghost, damage: number)
	local core = g.core
	if not core then
		return
	end
	g.health -= damage
	local at, gone = position(g), g.health <= 0
	core:SetAttribute("Hurt", (core:GetAttribute("Hurt") or 0) :: number + 1)
	Net.send(
		s.player,
		"HitConfirm",
		0,
		{ { position = at, damage = math.floor(damage), headshot = false, killed = gone } }
	)
	if gone then
		g.core = nil
		g.backAt = os.clock() + g.respawn
		Net.sendAll("Poltergeist", "gone", nil, CFrame.new(at), Vector3.zero, 0, nil)
		core:Destroy()
		PlayerService.notify(s.player, "Info", "Полтергейст рассеялся")
	else
		wander(g, C.Dodge)
	end
end

local function tidy(g: Ghost)
	for _, p in g.props do
		if p.moved and not p.held then
			p.part.CFrame, p.part.CanCollide, p.moved = p.home, true, false
		end
	end
end

local function step(g: Ghost)
	local now = os.clock()
	local near = false
	for _, s in PlayerService.all() do
		near = near or (s.root ~= nil and Markers.distanceTo(g.zone, s.root.Position) < C.Wake)
	end
	if near then
		g.emptySince = now
	elseif now - g.emptySince > C.Tidy then
		tidy(g)
		if g.core == nil and now > g.backAt then
			appear(g)
		end
		return
	end
	local core = g.core
	if not near or not core then
		return
	end
	core.Position = position(g)
	local pressed = false
	for _, s in PlayerService.all() do
		pressed = pressed or (s.root ~= nil and (s.root.Position - core.Position).Magnitude < C.Shy)
	end
	if clock() - g.began >= (if pressed then math.min(g.seconds, 0.5) else g.seconds) then
		wander(g, if pressed then C.Dodge else C.Speed)
	end
	if now < g.nextThrow then
		return
	end
	local prop, victim, rise = choose(g)
	if prop and victim then
		g.nextThrow = now + C.Lift + rng:NextNumber(C.Pause.Min, C.Pause.Max)
		task.spawn(throw, g, prop, victim, rise)
	else
		g.nextThrow = now + 0.7
	end
end

local function adopt(id: string, prop: Prop)
	for _, g in ghosts do
		if g.id == id then
			table.insert(g.props, prop)
			return
		end
	end
	loose[id] = loose[id] or {}
	table.insert(loose[id], prop)
end

function PoltergeistService.init()
	folder = Instance.new("Folder")
	folder.Name = "ZoneGhosts"
	folder.Parent = Workspace

	Markers.each(Tags.Poltergeist, function(inst)
		local id = Markers.str(inst, "GhostId")
		if not inst:IsA("BasePart") or not id or ghosts[inst] then
			return
		end
		ghosts[inst] = {
			id = id,
			zone = inst,
			respawn = Markers.num(inst, "RespawnSeconds", 1800),
			props = loose[id] or {},
			core = nil,
			health = C.Health,
			from = inst.Position,
			to = inst.Position,
			began = 0,
			seconds = 0,
			nextThrow = 0,
			backAt = 0,
			emptySince = -C.Tidy,
		}
		loose[id] = nil
	end)
	Markers.each(Tags.PolterProp, function(inst)
		local id = Markers.str(inst, "GhostId")
		if inst:IsA("BasePart") and id then
			adopt(id, { part = inst, home = inst.CFrame, held = false, moved = false })
		end
	end)

	table.insert(CombatService.struck, function(s, part, damage)
		for _, g in ghosts do
			if part == g.core then
				hurt(s, g, damage)
				return true
			end
		end
		return false
	end)
	ThrowService.burst:Connect(function(player, at, radius, damage)
		local s = if player then PlayerService.alive(player) else nil
		if s == nil then
			return
		end
		for _, g in ghosts do
			if g.core and (position(g) - at).Magnitude < radius * 0.8 then
				hurt(s, g, damage * 0.6)
			end
		end
	end)
end

function PoltergeistService.start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, g in ghosts do
				step(g)
			end
		end
	end)
end

return PoltergeistService
