--!strict
-- Аномалии (урон, импульсы, радиация) и артефакты (появление и подбор).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Items = require(Shared.Items)
local Config = require(Shared.Config)

local Anomalies = require(ServerStorage.ZoneServer.Data.Anomalies)
local AnomalyField = require(ServerStorage.ZoneServer.Core.AnomalyField)
local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local QuestLogic = require(ServerStorage.ZoneServer.Core.QuestLogic)
local Quests = require(ServerStorage.ZoneServer.Data.Quests)
local Throwing = require(ServerStorage.ZoneServer.Core.Throwing)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Markers = require(Lib.Markers)
local Signal = require(Lib.Signal)
local WorldBridge = require(Lib.WorldBridge)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)
local VitalsService = require(script.Parent.VitalsService)
local EnvironmentService = require(script.Parent.EnvironmentService)

type Session = PlayerService.Session

local AnomalyService = {}

AnomalyService.ArtifactTaken = Signal.new() :: Signal.Signal<Session, string>

type Anomaly = {
	inst: Instance,
	def: Anomalies.AnomalyDef,
	radius: number,
	damage: number,
	cooldown: number,
	armedAt: number,
	tier: number,
	artifactChance: number,
	artifact: Instance?,
	nextArtifactRoll: number,
	quietAfter: string?, -- ObjectiveId, после которого аномалия гаснет навсегда
	quiet: boolean?,
}

type ArtifactPoint = {
	inst: Instance,
	def: Anomalies.AnomalyDef?,
	tier: number,
	respawn: number,
	artifact: Instance?,
	nextRoll: number,
}

local anomalies: { [Instance]: Anomaly } = {} -- действующие
local sleeping: { [Instance]: Anomaly } = {} -- погасшие до одного из следующих выбросов
local turn = 0 -- сколько раз выбросы сдвигали аномалии
local asleep = AnomalyField.asleep(0) -- имена тех, кому сейчас положено спать
local points: { [Instance]: ArtifactPoint } = {}
local takeCallbacks: { [Instance]: () -> () } = {}
local folder: Folder
local rng = Random.new()
local TICK = 0.2
local nextQuiet = 0
local nextPromise = 0
local WIDE, EDGE = 60, 8 -- поле такого радиуса накрывает целое место; отступ наружу от его края
local ARTIFACT_CHANCE_MULT = 0.45 -- меньше артефактов в аномалиях
local MAX_ACTIVE_ARTIFACTS = 14 -- общий потолок одновременно лежащих на карте артефактов
local EASY_TIER = 2 -- до этого уровня аномалии годятся новичку
local DEEP = -20 -- ниже этой высоты начинаются подземелья
local CLEARANCE = 10 -- аномалия не загорается, пока игрок стоит ближе этого к её краю
local PROMISE_CHECK, PROMISE_PAUSE = 5, 600 -- секунды: как часто проверяем обещанный артефакт и пауза после подбора

local function rand(): number
	return rng:NextNumber()
end

-- ============================================================ артефакты

local HOVER = 0.8 -- высота артефакта над полом

local function createPickup(itemId: string, position: Vector3, onTaken: () -> ()): Instance
	local def = Items.get(itemId)
	local holder: Instance
	local assets = ReplicatedStorage.Zone:FindFirstChild("WorldAssets")
	local artFolder = assets and assets:FindFirstChild("Artifacts")
	local template = artFolder and artFolder:FindFirstChild(itemId)
	if template and (template:IsA("Model") or template:IsA("BasePart")) then
		local clone = template:Clone()
		if clone:IsA("Model") then
			clone:PivotTo(CFrame.new(position))
			for _, d in clone:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
				end
			end
		elseif clone:IsA("BasePart") then
			clone.Anchored = true
			clone.CanCollide = false
			clone.CFrame = CFrame.new(position)
		end
		holder = clone
	else
		local orb = Instance.new("Part")
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(0.9, 0.9, 0.9)
		orb.Material = Enum.Material.Neon
		orb.Color = if def then Config.Rarity[def.rarity].color else Color3.new(1, 1, 1)
		orb.Anchored = true
		orb.CanCollide = false
		orb.CFrame = CFrame.new(position)
		local light = Instance.new("PointLight")
		light.Color = orb.Color
		light.Range = 8
		light.Brightness = 1.5
		light.Parent = orb
		holder = orb
	end
	holder.Name = "Artifact_" .. itemId
	holder:SetAttribute("ItemId", itemId)
	holder.Parent = folder
	CollectionService:AddTag(holder, Tags.ArtifactPickup)
	takeCallbacks[holder] = onTaken
	holder.Destroying:Connect(function()
		takeCallbacks[holder] = nil
	end)
	local prompt = Markers.prompt(holder, {
		kind = "PickUp",
		action = "Подобрать",
		object = if def then def.name else itemId,
		holdDuration = 0.5,
		distance = 8,
	})
	if prompt then
		Markers.triggered(prompt, function(player)
			local s = PlayerService.alive(player)
			if s == nil or holder.Parent == nil then
				return
			end
			local ok, err = InventoryService.give(s, itemId, 1)
			if not ok then
				PlayerService.notify(player, "Warning", InventoryService.errorText(err))
				return
			end
			PlayerService.notify(
				player,
				"Success",
				"Найден артефакт: " .. (if def then def.name else itemId)
			)
			local cb = takeCallbacks[holder]
			takeCallbacks[holder] = nil
			holder:Destroy()
			if cb then
				cb()
			end
			AnomalyService.ArtifactTaken:Fire(s, itemId)
		end)
	end
	return holder
end

-- Ближайший видимый артефакт в радиусе range (для бродячих NPC всех фракций).
function AnomalyService.findVisibleArtifact(
	position: Vector3,
	range: number,
	ignore: { Instance }
): (Instance?, Vector3?, string?)
	local eye = position + Vector3.new(0, 2, 0)
	local best: Instance? = nil
	local bestPos: Vector3? = nil
	local bestId: string? = nil
	local bestDist = range
	for _, holder in folder:GetChildren() do
		local at = Markers.position(holder)
		local itemId = holder:GetAttribute("ItemId")
		if at == nil or type(itemId) ~= "string" or holder:GetAttribute("Promised") then
			continue
		end
		if math.abs(at.Y - position.Y) > 18 then
			continue
		end
		local dist = (at - position).Magnitude
		if dist >= bestDist then
			continue
		end
		local hit = Markers.raycast(eye, at - eye, ignore)
		if hit == nil or hit.Instance == holder or hit.Instance:IsDescendantOf(holder) then
			best, bestPos, bestId, bestDist = holder, at, itemId, dist
		end
	end
	return best, bestPos, bestId
end

-- NPC забирает найденный артефакт с земли. Возвращает id артефакта или nil, если его уже забрали.
function AnomalyService.npcTake(holder: Instance): string?
	if holder.Parent == nil or holder.Parent ~= folder then
		return nil
	end
	local itemId = holder:GetAttribute("ItemId")
	if type(itemId) ~= "string" or holder:GetAttribute("Promised") then
		return nil
	end
	local cb = takeCallbacks[holder]
	takeCallbacks[holder] = nil
	holder:Destroy()
	if cb then
		cb()
	end
	return itemId
end

function AnomalyService.activeCount(): (number, number)
	local n = 0
	for _ in anomalies do
		n += 1
	end
	return n, if folder then #folder:GetChildren() else 0
end

local function spawnAtPoint(p: ArtifactPoint, multiplier: number)
	if p.artifact and p.artifact.Parent then
		return
	end
	if #folder:GetChildren() >= MAX_ACTIVE_ARTIFACTS then
		return
	end
	local def = p.def
	if def == nil then
		return
	end
	local chance = math.clamp(Markers.num(p.inst, "SpawnChance", 0.5) * ARTIFACT_CHANCE_MULT * multiplier, 0, 1)
	if rand() > chance then
		return
	end
	local itemId = Anomalies.rollArtifact(def, p.tier, rand)
	local pos = Markers.position(p.inst)
	if itemId and pos then
		-- метки стоят на разной высоте: ставим на пол под ними
		p.artifact = createPickup(itemId, Markers.floor(pos, { folder }) + Vector3.new(0, HOVER, 0), function()
			p.artifact = nil
			p.nextRoll = os.clock() + p.respawn
		end)
	end
end

-- sure: положить обязательно, без броска и без общего потолка
local function spawnAtAnomaly(a: Anomaly, multiplier: number, sure: boolean?)
	if a.artifact and a.artifact.Parent then
		return
	end
	if not sure and #folder:GetChildren() >= MAX_ACTIVE_ARTIFACTS then
		return
	end
	if a.artifactChance <= 0 then
		return
	end
	if not sure and rand() > math.clamp(a.artifactChance * ARTIFACT_CHANCE_MULT * multiplier, 0, 1) then
		return
	end
	local itemId = Anomalies.rollArtifact(a.def, a.tier, rand)
	local center = Markers.position(a.inst)
	if itemId == nil or center == nil then
		return
	end
	local angle = rand() * math.pi * 2
	local r = a.radius * (0.3 + 0.4 * rand())
	local pos = Markers.floor(center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r), { folder })
	a.artifact = createPickup(itemId, pos + Vector3.new(0, HOVER, 0), function()
		a.artifact = nil
		a.nextArtifactRoll = os.clock() + 1500
	end)
end

-- Всплеск: самая близкая к точке at аномалия рождает count редких артефактов. Возвращает её середину и сами находки.
function AnomalyService.surge(at: Vector3, count: number): (Vector3?, { Instance })
	local best: Anomaly? = nil
	local bestDist = math.huge
	for inst, a in anomalies do
		local center = Markers.position(inst)
		if center and a.quietAfter == nil and a.artifactChance > 0 and center.Y > -30 then
			local d = ((center - at) * Vector3.new(1, 0, 1)).Magnitude
			if d < bestDist then
				best, bestDist = a, d
			end
		end
	end
	local center = if best then Markers.position(best.inst) else nil
	if best == nil or center == nil then
		return nil, {}
	end
	local out: { Instance } = {}
	local turn = rand() * math.pi * 2
	for i = 1, count do
		local itemId = Anomalies.rollArtifact(best.def, best.tier + 1, rand)
		if itemId then
			local angle = turn + i * math.pi * 2 / count
			local r = best.radius * (0.35 + 0.4 * rand())
			local pos = Markers.floor(center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r), { folder })
			table.insert(out, createPickup(itemId, pos + Vector3.new(0, HOVER, 0), function() end))
		end
	end
	return center, out
end

-- Повторно разыграть артефакты (после выброса).
function AnomalyService.respawnArtifacts(multiplier: number)
	for _, p in points do
		spawnAtPoint(p, multiplier)
	end
	for _, a in anomalies do
		spawnAtAnomaly(a, multiplier)
	end
end

-- ============================================================ урон

-- Разрядить аномалию: визуал мира и пауза до перевзвода.
local function release(a: Anomaly, pause: number)
	a.armedAt = os.clock() + pause
	a.inst:SetAttribute("IsActive", false)
	a.inst:SetAttribute("LastTriggeredAt", Workspace:GetServerTimeNow())
	WorldBridge.anomalyDischarge(a.inst)
	task.delay(pause, function()
		if a.inst.Parent and os.clock() >= a.armedAt - 0.05 then
			a.inst:SetAttribute("IsActive", true)
		end
	end)
end

-- Опасное место глазами NPC. Пси-поле и радиация обитателям Зоны не вредят.
export type Hazard = { x: number, y: number, z: number, radius: number, inst: Instance }

function AnomalyService.hazardsNear(position: Vector3, range: number): { Hazard }
	local out: { Hazard } = {}
	for inst, a in anomalies do
		if a.def.id == "Psi" or a.def.id == "Radiation" then
			continue
		end
		local center = Markers.position(inst)
		if center and (center - position).Magnitude <= range + a.radius then
			table.insert(out, { x = center.X, y = center.Y, z = center.Z, radius = a.radius, inst = inst })
		end
	end
	return out
end

-- NPC стоит в точке position: разрядить аномалию об него. Возвращает урон и его вид, 0 — мимо.
function AnomalyService.bite(hazard: Hazard, position: Vector3, dt: number): (number, string)
	local a = anomalies[hazard.inst]
	if a == nil or os.clock() < a.armedAt then
		return 0, ""
	end
	if (position - Vector3.new(hazard.x, hazard.y, hazard.z)).Magnitude > a.radius then
		return 0, ""
	end
	if a.def.mode == "Continuous" then
		return a.damage * dt, a.def.damageType
	end
	release(a, a.cooldown)
	return a.damage, a.def.damageType
end

-- Болт в точке position. true — аномалия сработала вхолостую. Поле, которое держит установка, болтом не сбить.
function AnomalyService.discharge(position: Vector3): boolean
	for inst, a in anomalies do
		local center = Markers.position(inst)
		if a.quietAfter or inst.Parent == nil or center == nil then
			continue
		end
		if os.clock() >= a.armedAt and (position - center).Magnitude <= a.radius then
			release(a, math.max(a.cooldown, Config.Throwing.BoltDisarmMin))
			return true
		end
	end
	return false
end

-- Ближайшее к position место на том же полу не ближе reach к центру аномалии. Некуда — сама position.
local function beside(position: Vector3, center: Vector3, reach: number): Vector3
	local away = (position - center) * Vector3.new(1, 0, 1)
	if (position - center).Magnitude >= reach then
		return position
	end
	local skip: { any } = { Workspace:FindFirstChild("ZoneNpcs") }
	for _, s in PlayerService.all() do
		table.insert(skip, s.character)
	end
	local dir = if away.Magnitude > 1 then away.Unit else Vector3.zAxis
	local chest = position + Vector3.new(0, 2, 0)
	for _, turn in { 0, 40, -40, 80, -80, 120, -120, 180 } do
		local side = CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(dir)
		local at = Vector3.new(center.X, chest.Y, center.Z) + side * reach
		if Markers.raycast(chest, at - chest, skip) == nil then -- не за стеной
			local floor = Markers.below(at, skip)
			if floor and math.abs(floor.Y - position.Y) < 10 then
				return floor + Vector3.new(0, 2, 0)
			end
		end
	end
	return position
end

-- Точка у края аномалии, если position внутри неё: за рюкзаком погибшего не надо идти на верную смерть.
function AnomalyService.outside(position: Vector3): Vector3
	local out = position
	for inst, a in anomalies do
		local center = Markers.position(inst)
		if center == nil or a.quiet then
			continue
		end
		if a.radius < WIDE then
			out = beside(out, center, a.radius + EDGE)
		elseif a.quietAfter and (out - center).Magnitude < a.radius + EDGE then
			local away = (out - center) * Vector3.new(1, 0, 1)
			local dir = if away.Magnitude > 1 then away.Unit else Vector3.zAxis
			local at = center + dir * (a.radius + EDGE)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { Workspace.Terrain }
			local hit = Workspace:Raycast(at + Vector3.new(0, 150, 0), Vector3.new(0, -300, 0), params)
			if hit then
				out = hit.Position + Vector3.new(0, 2, 0)
			end
		end
	end
	return out
end

-- Действующие аномалии на поверхности, где новичок может искать артефакт. Погашенных здесь нет.
local function isEasy(a: Anomaly): boolean
	local at = Markers.position(a.inst)
	return a.tier <= EASY_TIER and a.artifactChance > 0 and a.quietAfter == nil and at ~= nil and at.Y > DEEP
end

function AnomalyService.easySpots(): { Vector3 }
	local out: { Vector3 } = {}
	for _, a in anomalies do
		local at = Markers.position(a.inst)
		if at and isEasy(a) then
			table.insert(out, at)
		end
	end
	return out
end

-- Пока игрок ищет артефакт по заданию, он лежит в ближайшей к нему простой аномалии, и NPC его не уносят.
-- Иначе при пустой Зоне основная линия встаёт: артефакты появляются случайно и редко.
local promised: { [Player]: { a: Anomaly, nextAt: number } } = setmetatable({}, { __mode = "k" }) :: any
local function keepPromise(s: Session, now: number)
	local wants = false
	for id in s.profile.quests.active do
		local def = Quests.get(id)
		if def then
			for _, obj in def.objectives do
				wants = wants or (obj.kind == "Collect" and obj.source == "anomaly")
			end
		end
	end
	if not wants then
		promised[s.player] = nil
		return
	end
	if s.root == nil or InventoryCore.countOfCategory(s.profile.inventory, "Artifact") > 0 then
		return
	end
	local kept = promised[s.player]
	if kept == nil then
		local best: Anomaly?, bestDist = nil, math.huge
		for _, a in anomalies do
			local at = Markers.position(a.inst)
			local dist = if at then (at - s.root.Position).Magnitude else math.huge
			if dist < bestDist and isEasy(a) then
				best, bestDist = a, dist
			end
		end
		if best == nil then
			return
		end
		kept = { a = best, nextAt = 0 }
		promised[s.player] = kept
	end
	local a = kept.a
	if (a.artifact == nil or a.artifact.Parent == nil) and now >= kept.nextAt then
		kept.nextAt = now + PROMISE_PAUSE
		spawnAtAnomaly(a, 1, true)
	end
	if a.artifact then
		a.artifact:SetAttribute("Promised", true)
	end
end

-- ============================================================ смена после выброса

local function isPromised(a: Anomaly): boolean
	for _, kept in promised do
		if kept.a == a then
			return true
		end
	end
	return false
end

local function playerInside(a: Anomaly): boolean
	local center = Markers.position(a.inst)
	for _, s in PlayerService.all() do
		if center and s.root and (s.root.Position - center).Magnitude < a.radius + CLEARANCE then
			return true
		end
	end
	return false
end

-- Привести карту к раскладке asleep. Кому пока нельзя (игрок внутри, там ждёт артефакт по заданию), сменится позже.
local function settle()
	for inst, a in table.clone(anomalies) do
		if asleep[inst.Name] and not isPromised(a) then
			anomalies[inst] = nil
			sleeping[inst] = a
			a.armedAt = math.huge
			inst:SetAttribute("IsActive", false)
			inst:SetAttribute("Quiet", true)
		end
	end
	for inst, a in table.clone(sleeping) do
		if not asleep[inst.Name] and not playerInside(a) then
			sleeping[inst] = nil
			anomalies[inst] = a
			a.armedAt = 0
			inst:SetAttribute("Quiet", false)
			inst:SetAttribute("IsActive", true)
		end
	end
end

-- Выброс прошёл: в каждом районе одни аномалии гаснут, другие загораются. Уже лежащие артефакты остаются.
function AnomalyService.shift()
	turn = AnomalyField.next(turn)
	asleep = AnomalyField.asleep(turn)
	settle()
	for _, s in PlayerService.all() do
		PlayerService.markDirty(s, "Quests") -- метки «где искать артефакт»
	end
end

-- Раскладку помнит профиль. Вошедший к другим игрокам видит их Зону.
local function restoreTurn(s: Session)
	for _, other in PlayerService.all() do
		if other ~= s and other.loaded then
			return
		end
	end
	turn = AnomalyField.sanitize(s.profile.anomalyTurn)
	asleep = AnomalyField.asleep(turn)
	settle()
end

-- Аномалии, которые держит установка: игрок её отключил, и они погасли.
local function updateQuiet()
	local fell = false
	for inst, a in anomalies do
		local target = a.quietAfter
		if target == nil then
			continue
		end
		local quiet, known = false, false
		for _, s in PlayerService.all() do
			if s.loaded then
				known = true
				quiet = quiet or QuestLogic.did(s.profile.quests, Quests.all(), "Interact", target)
			end
		end
		if not known or quiet == a.quiet then
			continue
		end
		-- первый расчёт после входа в игру только восстанавливает прежнее состояние
		fell = fell or (quiet and a.quiet == false)
		a.quiet = quiet
		a.armedAt = if quiet then math.huge else 0
		inst:SetAttribute("IsActive", not quiet)
		inst:SetAttribute("Quiet", quiet)
	end
	if fell then
		for _, s in PlayerService.all() do
			PlayerService.notify(s.player, "Success", "Гул стих. Пси-поля погасли")
		end
	end
end

-- Детектор в рюкзаке: сила сигнала ближайшего артефакта, 0..1 с шагом 0.05.
local function updateDetector(s: Session, position: Vector3)
	local signal = 0
	if InventoryCore.countOf(s.profile.inventory, "tool_detector") > 0 then
		local nearest = math.huge
		for _, holder in folder:GetChildren() do
			local at = Markers.position(holder)
			if at then
				nearest = math.min(nearest, (at - position).Magnitude)
			end
		end
		signal = math.round(Throwing.signal(nearest, Config.Throwing.DetectorRange) * 20) / 20
	end
	if s.player:GetAttribute("ZoneArtifactSignal") ~= signal then
		s.player:SetAttribute("ZoneArtifactSignal", signal)
	end
end

local function trigger(a: Anomaly, s: Session, root: BasePart, center: Vector3)
	release(a, a.cooldown)
	VitalsService.damage(
		s.player,
		a.damage,
		a.def.damageType,
		{ source = a.def.name, sourcePosition = center, bleed = 0 }
	)
	if a.def.impulse then
		-- Толчок по горизонтали, подъём ограничен: иначе приземление само наносит урон от падения.
		local away = (root.Position - center) * Vector3.new(1, 0, 1)
		local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.zero
		local lift = math.min(math.abs(a.def.impulse) * 0.5, Config.Survival.FallDamageMinVelocity * 0.8)
		local impulse = (dir * a.def.impulse + Vector3.new(0, lift, 0)) * root.AssemblyMass
		Net.send(s.player, "AnomalyImpulse", impulse)
	end
end

local function tick(dt: number)
	local now = os.clock()
	for _, s in PlayerService.all() do
		if not s.loaded or s.dead or s.root == nil then
			continue
		end
		local root = s.root :: BasePart
		local pos = root.Position
		updateDetector(s, pos)
		for inst, a in anomalies do
			if inst.Parent == nil then
				continue
			end
			local center = Markers.position(inst)
			if center == nil then
				continue
			end
			local dist = (pos - center).Magnitude
			if a.def.mode == "Continuous" then
				if dist <= a.radius and now >= a.armedAt then
					local falloff = 1 - 0.5 * (dist / a.radius)
					if a.damage > 0 then
						VitalsService.damage(s.player, a.damage * dt * falloff, a.def.damageType, {
							source = a.def.name,
							sourcePosition = center,
							bleed = 0,
						})
					end
					if a.def.radiation then
						EnvironmentService.addRadiation(s, a.def.radiation * falloff)
					end
					if a.def.staminaDrain then
						local st = s.profile.stats
						st.stamina = math.max(0, st.stamina - a.def.staminaDrain * dt)
					end
				end
			elseif dist <= a.radius and now >= a.armedAt then
				trigger(a, s, root, center)
			end
		end
	end
	if now >= nextQuiet then
		nextQuiet = now + 1
		updateQuiet()
		settle()
	end
	if now >= nextPromise then
		nextPromise = now + PROMISE_CHECK
		for _, s in PlayerService.all() do
			if s.loaded and not s.dead then
				keepPromise(s, now)
			end
		end
	end
	-- плановое появление артефактов
	for _, p in points do
		if (p.artifact == nil or p.artifact.Parent == nil) and now >= p.nextRoll then
			p.nextRoll = now + p.respawn
			spawnAtPoint(p, 1)
		end
	end
	for _, a in anomalies do
		if (a.artifact == nil or a.artifact.Parent == nil) and now >= a.nextArtifactRoll then
			a.nextArtifactRoll = now + 1500
			spawnAtAnomaly(a, 1)
		end
	end
end

function AnomalyService.init()
	local f = Instance.new("Folder")
	f.Name = "ZoneArtifacts"
	f.Parent = Workspace
	folder = f

	Markers.each(Tags.Anomaly, function(inst)
		local typeName = Markers.str(inst, "AnomalyType")
		local def = Anomalies.resolve(typeName)
		if def == nil then
			warn(("[Zone] unknown AnomalyType '%s' on %s"):format(tostring(typeName), inst:GetFullName()))
			return
		end
		local quietAfter = Markers.str(inst, "QuietAfter")
		local a: Anomaly = {
			inst = inst,
			def = def,
			radius = Markers.num(inst, "Radius", def.radius),
			damage = Markers.num(inst, "Damage", def.damage),
			cooldown = Markers.num(inst, "TriggerCooldown", def.cooldown),
			armedAt = 0,
			tier = Markers.num(inst, "ArtifactTier", 1),
			artifactChance = Markers.num(inst, "ArtifactSpawnChance", 0),
			artifact = nil,
			nextArtifactRoll = 0,
			quietAfter = quietAfter,
			quiet = nil,
		}
		if asleep[inst.Name] then
			a.armedAt = math.huge
			sleeping[inst] = a
			inst:SetAttribute("Quiet", true)
		else
			anomalies[inst] = a
		end
		inst:SetAttribute("IsActive", not asleep[inst.Name])
	end, function(inst)
		anomalies[inst] = nil
		sleeping[inst] = nil
	end)

	PlayerService.Loaded:Connect(restoreTurn)
	PlayerService.Reset:Connect(restoreTurn)
	PlayerService.onBeforeSave(function(s)
		s.profile.anomalyTurn = turn
	end)

	Markers.each(Tags.ArtifactSpawn, function(inst)
		points[inst] = {
			inst = inst,
			def = Anomalies.resolve(Markers.str(inst, "AnomalyType")) or Anomalies.resolve("Thermal"),
			tier = Markers.num(inst, "Tier", 1),
			respawn = math.max(Markers.num(inst, "RespawnSeconds", 900), 1400),
			artifact = nil,
			nextRoll = 0,
		}
	end, function(inst)
		points[inst] = nil
	end)
end

function AnomalyService.start()
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(TICK)
			local now = os.clock()
			local dt = math.min(now - last, 1)
			last = now
			local ok, err = (pcall :: any)(tick, dt)
			if not ok then
				warn("[Zone] anomaly tick: " .. tostring(err))
			end
		end
	end)
end

return AnomalyService
