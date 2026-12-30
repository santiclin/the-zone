--!strict
-- Здоровье, выживание, урон, смерть и скорость передвижения игроков.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Difficulty = require(Shared.Difficulty)

local Core = ServerStorage.ZoneServer.Core
local InventoryCore = require(Core.Inventory)
local Survival = require(Core.Survival)
local Combat = require(Core.Combat)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Signal = require(Lib.Signal)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)

type Session = PlayerService.Session

export type DamageOptions = {
	source: string?, -- имя/архетип источника (для DeathInfo)
	sourcePosition: Vector3?,
	penetration: number?,
	bleed: number?, -- добавочное кровотечение до сопротивления
	ignoreArmor: boolean?,
}

local VitalsService = {}

-- (session, cause, killerName, position)
VitalsService.Died = Signal.new() :: Signal.Signal<Session, string, string?, Vector3>

local S = Config.Survival
local M = Config.Movement

-- Игрок только вошёл и, скорее всего, ещё в меню: пока он не сдвинется, голод и раны ждут. true — тела ещё нет.
local resting: { [Player]: Vector3 | boolean } = {}

local function isResting(s: Session, root: BasePart): boolean
	local from = resting[s.player]
	if from == nil then
		return false
	end
	if typeof(from) ~= "Vector3" then
		resting[s.player] = root.Position
		return true
	end
	if ((root.Position - from) * Vector3.new(1, 0, 1)).Magnitude < 3 then
		return true
	end
	resting[s.player] = nil
	return false
end

-- Арена: вместо смерти бойца уносят с ринга. true — игрок остался жив.
VitalsService.knockout = nil :: ((Session) -> boolean)?

-- Ноль здоровья у Humanoid уже смерть, а с ринга уносят живым.
local function shown(s: Session): number
	return math.max(s.profile.stats.health, if s.held then 1 else 0)
end

-- Всё, что даёт чит-код: полное здоровье, никакой крови, полные силы.
local function restore(s: Session)
	local st = s.profile.stats
	st.health, st.bleeding, st.stamina = st.maxHealth, 0, S.MaxStamina
	if s.humanoid and s.humanoid.Health > 0 then
		s.humanoid.Health = st.health
	end
end

function VitalsService.kill(s: Session, cause: string, killer: string?)
	if s.dead then
		return
	end
	if (s.god or s.staged) and s.humanoid and s.humanoid.Health > 0 then
		restore(s)
		return
	end
	if VitalsService.knockout and VitalsService.knockout(s) then
		return
	end
	s.dead = true
	s.using = nil
	s.sprinting = false
	s.sprintRequested = false
	s.crouching = false
	s.reloading = false
	s.reloadToken += 1
	s.profile.stats.health = 0
	local position = if s.root then s.root.Position else Vector3.zero
	if s.humanoid then
		s.humanoid.Health = 0
	end
	s.player:SetAttribute("ZoneDead", true)
	PlayerService.markDirty(s, "State")
	VitalsService.Died:Fire(s, cause, killer, position)
end

-- Нанести урон игроку с учётом брони. Возвращает фактический урон.
function VitalsService.damage(player: Player, amount: number, damageType: string, opts: DamageOptions?): number
	local s = PlayerService.alive(player)
	if s == nil or amount <= 0 or s.god then
		return 0
	end
	amount *= Difficulty.damage(s.profile.difficulty, damageType)
	local o: DamageOptions = opts or {}
	local inv = s.profile.inventory
	local dmg = amount
	if not o.ignoreArmor then
		dmg = Combat.mitigate(amount, damageType, InventoryCore.protection(inv), o.penetration)
		if damageType == "Bullet" or damageType == "Claw" or damageType == "Melee" then
			if InventoryCore.degradeArmor(inv, amount) then
				InventoryService.changed(s)
			end
		end
	end
	local applied = Survival.applyDamage(s.profile.stats, dmg)
	local bleed = o.bleed or Combat.bleedAmount(damageType, dmg)
	if bleed > 0 then
		Survival.addBleeding(s.profile.stats, bleed, InventoryCore.artifactEffects(inv).bleedingResist)
	end
	if s.humanoid then
		s.humanoid.Health = shown(s)
	end
	s.lastDamageBy = o.source
	if applied > 0 and (damageType == "Claw" or damageType == "Melee") then
		InventoryService.stopUse(s) -- удар выбивает из рук, пуля нет
	end
	Net.send(player, "DamageTaken", applied, damageType, o.sourcePosition)
	PlayerService.markDirty(s, "State")
	if s.profile.stats.health <= 0 then
		VitalsService.kill(s, damageType, o.source)
	end
	return applied
end

function VitalsService.heal(s: Session, amount: number)
	local st = s.profile.stats
	st.health = math.clamp(st.health + amount, 0, st.maxHealth)
	if s.humanoid then
		s.humanoid.Health = st.health
	end
	PlayerService.markDirty(s, "State")
end

local function updateMovement(s: Session)
	local humanoid = s.humanoid
	if humanoid == nil then
		return
	end
	local inv = s.profile.inventory
	local weight = InventoryCore.weight(inv)
	local maxW = InventoryCore.maxWeight(inv)
	local hardW = InventoryCore.hardWeight(inv)
	local overweight = weight > maxW
	local busy = os.clock() < s.busyUntil

	local canSprint = s.sprintRequested
		and not s.crouching
		and not busy
		and not s.reloading
		and Survival.canSprint(s.profile.stats, overweight)
	-- спринт продолжается, пока есть выносливость (порог нужен только для старта)
	if
		s.sprinting
		and s.sprintRequested
		and not s.crouching
		and not overweight
		and not busy
		and s.profile.stats.stamina > 0
	then
		canSprint = true
	end
	if s.burden or InventoryCore.noSprint(inv) then
		canSprint = false
	end
	s.sprinting = canSprint

	local speed: number
	if weight > hardW then
		speed = M.HardOverweightSpeed
	elseif overweight then
		speed = M.OverweightSpeed
	elseif s.sprinting then
		speed = M.SprintSpeed
	else
		speed = M.WalkSpeed
	end
	if s.crouching then
		speed = math.min(speed, M.CrouchSpeed)
	end
	if busy then
		speed = math.min(speed, M.WalkSpeed * 0.6)
	end
	speed *= InventoryCore.speedMultiplier(inv) * (if s.burden then Config.Bodies.Drag else 1)
	if humanoid.WalkSpeed ~= speed then
		humanoid.WalkSpeed = speed
	end
	-- из приседа не прыгают: клиент сначала встаёт (SetCrouch false)
	local jump = if s.profile.stats.stamina >= S.StaminaMinToJump
			and weight <= hardW
			and not s.crouching
			and not s.burden
		then M.JumpHeight
		else 0
	if humanoid.JumpHeight ~= jump then
		humanoid.JumpHeight = jump
	end
	local char = s.character
	if char then
		if char:GetAttribute("ZoneSprinting") ~= s.sprinting then
			char:SetAttribute("ZoneSprinting", s.sprinting)
		end
		local stance = if s.crouching then "Crouch" else "Stand"
		if char:GetAttribute("ZoneStance") ~= stance then
			char:SetAttribute("ZoneStance", stance)
		end
	end
end

-- Сменить стойку. Встать можно всегда; присесть нельзя в воздухе. Присед отменяет спринт.
function VitalsService.setCrouch(s: Session, crouching: boolean)
	if crouching and s.humanoid and s.humanoid.FloorMaterial == Enum.Material.Air then
		return -- в воздухе стойка не меняется
	end
	if s.crouching == crouching then
		return
	end
	s.crouching = crouching
	if crouching then
		s.sprintRequested = false
	end
	updateMovement(s)
	PlayerService.markDirty(s, "State")
end

local function tick(dt: number)
	for _, s in PlayerService.all() do
		if not s.loaded or s.dead or s.root == nil or s.humanoid == nil then
			continue
		end
		local root = s.root :: BasePart
		if isResting(s, root) then
			updateMovement(s)
			continue
		end
		local v = root.AssemblyLinearVelocity
		s.moving = Vector3.new(v.X, 0, v.Z).Magnitude > 2
		local spending = s.sprinting and s.moving
		if spending then
			s.staminaIdle = 0
		else
			s.staminaIdle += dt
		end
		local inv = s.profile.inventory
		local tier = Difficulty.get(s.profile.difficulty)
		local result = Survival.tick(s.profile.stats, dt, {
			sprinting = s.sprinting,
			moving = s.moving,
			staminaIdleTime = s.staminaIdle,
			environmentRadiation = s.envRadiation * tier.harm,
			radiationProtection = InventoryCore.protection(inv).Radiation or 0,
			artifacts = InventoryCore.artifactEffects(inv),
			safeHeal = s.safeHeal,
			safeRadClear = s.safeRadClear,
			harm = tier.harm,
		})
		if s.god or s.staged then
			restore(s)
		end
		local humanoid = s.humanoid :: Humanoid
		if math.abs(humanoid.Health - s.profile.stats.health) > 0.05 then
			humanoid.Health = shown(s)
		end
		if s.profile.stats.health <= 0 then
			VitalsService.kill(s, Survival.dominantCause(result) or "Starvation", nil)
		else
			updateMovement(s)
		end
	end
end

local function hookCharacter(s: Session)
	local humanoid = s.humanoid
	local root = s.root
	if humanoid == nil or root == nil then
		return
	end
	local peakFall = 0
	humanoid.StateChanged:Connect(function(_, new)
		if s.dead then
			return
		end
		if new == Enum.HumanoidStateType.Jumping then
			if Survival.spendStamina(s.profile.stats, S.StaminaJumpCost) then
				s.staminaIdle = 0
			end
		elseif new == Enum.HumanoidStateType.Freefall then
			peakFall = 0
		elseif new == Enum.HumanoidStateType.Landed then
			local dmg = Survival.fallDamage(peakFall)
			peakFall = 0
			if dmg > 0 then
				VitalsService.damage(s.player, dmg, "Fall", { ignoreArmor = true, bleed = 0 })
			end
		end
	end)
	-- пиковая скорость падения (на сервере персонаж реплицируется с клиента)
	task.spawn(function()
		while humanoid.Parent and not s.dead do
			local vy = root.AssemblyLinearVelocity.Y
			if vy < peakFall then
				peakFall = vy
			end
			task.wait(0.05)
		end
	end)
	humanoid.Died:Connect(function()
		-- смерть не через сервер (упал в пропасть, сброс персонажа)
		if not s.dead then
			VitalsService.kill(s, "Fall", nil)
		end
	end)
end

function VitalsService.init()
	PlayerService.Loaded:Connect(function(s)
		resting[s.player] = true
	end)
	PlayerService.Removing:Connect(function(s)
		resting[s.player] = nil
	end)
	Net.onEvent("SetSprint", 10, 10, function(player: Player, sprinting: any)
		if type(sprinting) ~= "boolean" then
			return
		end
		local s = PlayerService.alive(player)
		if s then
			s.sprintRequested = sprinting
			-- спринт поднимает из приседа
			if sprinting and s.crouching then
				s.crouching = false
			end
			updateMovement(s)
		end
	end)
	Net.onEvent("Cheat", 2, 3, function(player: Player, code: any)
		local s = PlayerService.ready(player)
		if s == nil or code ~= "GOD" then
			return
		end
		s.god = not s.god
		if s.god and not s.dead then
			restore(s)
		end
		PlayerService.markDirty(s, "State")
		PlayerService.notify(player, "Info", if s.god then "GOD включён" else "GOD выключен", 2.5)
	end)
	Net.onEvent("SetLamp", 6, 6, function(player: Player, on: any)
		local s = PlayerService.alive(player)
		if type(on) == "boolean" and s and s.character then
			s.character:SetAttribute("ZoneLamp", on)
		end
	end)
	Net.onEvent("SetCrouch", 10, 10, function(player: Player, crouching: any)
		if type(crouching) ~= "boolean" then
			return
		end
		local s = PlayerService.alive(player)
		if s then
			VitalsService.setCrouch(s, crouching)
		end
	end)
	PlayerService.CharacterSpawned:Connect(function(s)
		s.crouching = false
		hookCharacter(s)
	end)
end

function VitalsService.start()
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(S.TickRate)
			local now = os.clock()
			local dt = math.min(now - last, 1)
			last = now
			tick(dt)
		end
	end)
end

return VitalsService
