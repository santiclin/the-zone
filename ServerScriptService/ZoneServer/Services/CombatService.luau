--!strict
-- Стрельба, ближний бой, перезарядка и смена оружия с серверной валидацией.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Upgrades = require(Shared.Upgrades)

local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local Combat = require(ServerStorage.ZoneServer.Core.Combat)
local WeaponMods = require(ServerStorage.ZoneServer.Core.WeaponMods)
local Survival = require(ServerStorage.ZoneServer.Core.Survival)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)
local VitalsService = require(script.Parent.VitalsService)
local AIService = require(script.Parent.AIService)
local ThrowService = require(script.Parent.ThrowService)

type Session = PlayerService.Session

local C = Config.Combat
local CombatService = {}

-- Попадание не в NPC, а во что-то на карте: этим занимается тот, кто его расставил. true: предмет его.
CombatService.struck = {} :: { (PlayerService.Session, BasePart, number) -> boolean }
local function strike(s: PlayerService.Session, part: BasePart, damage: number)
	for _, take in CombatService.struck do
		if take(s, part, damage) then
			return
		end
	end
end
local rng = Random.new()

local function spreadDirection(dir: Vector3, degrees: number): (Vector3, number)
	if degrees <= 0 then
		return dir, 0
	end
	local cf = CFrame.lookAt(Vector3.zero, dir)
	local angle = math.rad(degrees) * math.sqrt(rng:NextNumber()) -- равномерно по кругу
	local roll = rng:NextNumber() * math.pi * 2
	return (cf * CFrame.Angles(0, 0, roll) * CFrame.Angles(angle, 0, 0)).LookVector, angle
end

local function charactersToIgnore(s: Session): { Instance }
	local list: { Instance } = {}
	if s.character then
		table.insert(list, s.character)
	end
	if not C.AllowPvP then
		for _, p in Players:GetPlayers() do
			if p ~= s.player and p.Character then
				table.insert(list, p.Character)
			end
		end
	end
	return list
end

local function notifyThrottled(s: Session, key: string, kind: Types.NotifyKind, text: string)
	local now = os.clock()
	if now - (s.lastSent[key] or 0) > 2 then
		s.lastSent[key] = now
		PlayerService.notify(s.player, kind, text, 2)
	end
end

-- ============================================================ стрельба

type NpcHit = { npc: AIService.Npc, damage: number, headshot: boolean, position: Vector3 }

local function fire(player: Player, shotId: any, origin: any, direction: any, aimed: any, sights: any, underbarrel: any)
	if type(shotId) ~= "number" or not Net.isVector(origin) or not Net.isVector(direction) then
		return
	end
	local s = PlayerService.alive(player)
	if s == nil then
		return
	end
	local dirVec = direction :: Vector3
	if dirVec.Magnitude < 0.5 or dirVec.Magnitude > 1.5 then
		return
	end
	dirVec = dirVec.Unit
	local originVec = origin :: Vector3
	local head = (s.head or s.root) :: BasePart
	if (originVec - head.Position).Magnitude > C.MaxOriginOffset then
		originVec = head.Position
	elseif Markers.raycast(head.Position, originVec - head.Position, charactersToIgnore(s)) then
		originVec = head.Position -- точка выстрела за стеной
	end
	if s.reloading or os.clock() < s.busyUntil then
		return
	end
	local inv = s.profile.inventory
	local item, def = InventoryCore.activeWeapon(inv)
	if item == nil or def == nil or def.weapon == nil or def.weapon.kind ~= "Firearm" then
		return
	end
	local weapon = WeaponMods.effective(def.weapon, item.mods, item.upgrades)
	local now = os.clock()
	if underbarrel == true then
		local ub = WeaponMods.underbarrel(item.mods)
		if ub == nil then
			return
		end
		if not Combat.canFire(s.lastShot, now, 60) then
			return
		end
		if (item.condition or 1) <= 0 then
			notifyThrottled(s, "broken", "Danger", "Оружие сломано — нужен ремонт")
			return
		end
		if (item.glLoaded or 0) <= 0 then
			return
		end
		local ignore = charactersToIgnore(s)
		if ThrowService.blocked(originVec, dirVec, ignore) then
			notifyThrottled(s, "close", "Warning", "Слишком близко: посечёт самого")
			return
		end
		s.lastShot = now
		item.glLoaded = 0
		item.condition = math.max(0, (item.condition or 1) - weapon.conditionLossPerShot * 2)
		InventoryService.changed(s)
		s.lastNoise = now
		AIService.noise(originVec, C.NoiseRadiusShot, player)
		Net.sendAllExcept(player, "ShotFired", s.character, originVec, {}, "launcher_rg6")
		ThrowService.fire(
			player,
			def.id,
			def.name,
			ub.damage * Combat.conditionDamageFactor(item.condition),
			ub.launch,
			originVec,
			dirVec,
			ignore
		)
		return
	end
	if not Combat.canFire(s.lastShot, now, weapon.rpm) then
		return
	end
	if s.jammed[item.uid] then
		notifyThrottled(s, "jam", "Warning", "Оружие заклинило — перезарядитесь (R)")
		return
	end
	if (item.loaded or 0) <= 0 then
		return
	end
	if (item.condition or 1) <= 0 and not weapon.tough then
		notifyThrottled(s, "broken", "Danger", "Оружие сломано — нужен ремонт")
		return
	end
	local launch = weapon.launch
	if launch and ThrowService.blocked(originVec, dirVec, charactersToIgnore(s)) then
		notifyThrottled(s, "close", "Warning", "Слишком близко: посечёт самого")
		return
	end
	s.lastShot = now
	if not weapon.tough and rng:NextNumber() < Combat.jamChance(item.condition) * Upgrades.jam(item.upgrades) then
		s.jammed[item.uid] = true
		notifyThrottled(s, "jam", "Warning", "Оружие заклинило — перезарядитесь (R)")
		InventoryService.changed(s)
		return
	end

	item.loaded = (item.loaded or 1) - 1
	item.condition = math.max(0, (item.condition or 1) - weapon.conditionLossPerShot)
	InventoryService.changed(s)

	local ammoDef = if item.loadedAmmo then Items.get(item.loadedAmmo) else nil
	local ammo = if ammoDef then ammoDef.ammo else nil
	weapon = Combat.loadout(weapon, ammo)
	local spread = Combat.spread(weapon, item.condition, s.sprinting and s.moving, sights == true)
	if s.crouching and not s.moving then
		spread *= Config.Movement.CrouchSpreadMultiplier
	end
	local ignore = charactersToIgnore(s)
	if launch then
		local dir = spreadDirection(dirVec, spread)
		local damage = weapon.damage
			* (if ammo then ammo.damageMultiplier else 1)
			* Combat.conditionDamageFactor(item.condition)
		s.lastNoise = now
		AIService.noise(originVec, C.NoiseRadiusShot * (weapon.noise or 1), player)
		Net.sendAllExcept(player, "ShotFired", s.character, originVec, {}, def.id)
		ThrowService.fire(player, def.id, def.name, damage, launch, originVec, dir, ignore)
		return
	end
	local hits: { Types.HitInfo } = {}
	local endpoints: { Vector3 } = {}
	local pellets = weapon.pellets or 1
	local perNpc: { [string]: NpcHit } = {}
	local marked, reach = AIService.aimed(aimed, originVec, dirVec, weapon.range, ignore)
	local atHead = marked ~= nil and Combat.isHeadshotPart(aimed.Name)

	local function wound(npc: AIService.Npc, position: Vector3, headshot: boolean)
		local distance = (position - originVec).Magnitude
		local dmg = Combat.firearmDamage(weapon, ammo, item.condition, distance, headshot)
		local acc = perNpc[npc.id]
		if acc then
			acc.damage += dmg
			acc.headshot = acc.headshot or headshot
		else
			perNpc[npc.id] = { npc = npc, damage = dmg, headshot = headshot, position = position }
		end
	end

	for _ = 1, pellets do
		local dir, angle = spreadDirection(dirVec, spread)
		-- Игрок видит врага с задержкой и в движении, которого нет на сервере, поэтому луч сервера
		-- по нему часто промахивается. Засчитываем то, что было под прицелом, с учётом разброса.
		if marked then
			local zone = Combat.aimedZone(reach * math.tan(angle), atHead)
			if zone then
				local at = originVec + dir * reach
				table.insert(endpoints, at)
				wound(marked, at, zone == "Head")
				continue
			end
		end
		local result = Markers.raycast(originVec, dir * weapon.range, ignore)
		if result then
			table.insert(endpoints, result.Position)
			local npc = AIService.fromPart(result.Instance)
			if npc and AIService.mortal(npc) then
				wound(npc, result.Position, Combat.isHeadshotPart(result.Instance.Name))
			elseif npc == nil then
				local gap = (result.Position - originVec).Magnitude
				strike(s, result.Instance, Combat.firearmDamage(weapon, ammo, item.condition, gap, false))
			end
		else
			table.insert(endpoints, originVec + dir * weapon.range)
		end
	end

	local clean = false -- попал ли хоть кому-то в голову
	for id, acc in perNpc do
		clean = clean or acc.headshot
		local kind = acc.npc.archetype
		local force, pierce = Combat.bite(ammo, weapon.pierce, kind.kind == "Human", kind.protection)
		local applied, killed =
			AIService.shoot(acc.npc, acc.damage * force, "Bullet", player, pierce, {
				position = acc.position,
				direction = dirVec,
				headshot = acc.headshot,
			})
		table.insert(hits, {
			position = acc.position,
			targetId = id,
			damage = math.floor(applied * 10) / 10,
			headshot = acc.headshot,
			killed = killed,
		})
	end

	if weapon.refund and clean then
		item.loaded = math.min((item.loaded or 0) + 1, weapon.magazine or 1)
		InventoryService.changed(s)
	end

	s.lastNoise = now
	AIService.noise(originVec, C.NoiseRadiusShot * (weapon.noise or 1) * WeaponMods.noise(item.mods), player)
	Net.send(player, "HitConfirm", shotId, hits)
	Net.sendAllExcept(player, "ShotFired", s.character, originVec, endpoints, def.id)
end

-- ============================================================ ближний бой

local function melee(player: Player, direction: any, heavy: any)
	if not Net.isVector(direction) then
		return
	end
	local s = PlayerService.alive(player)
	if s == nil or os.clock() < s.busyUntil then
		return
	end
	local dirVec = direction :: Vector3
	if dirVec.Magnitude < 0.1 then
		return
	end
	local inv = s.profile.inventory
	local item, def = InventoryCore.activeWeapon(inv)
	local damage = C.FistDamage
	local rpm = C.FistRpm
	local range = C.MeleeRange
	local staminaCost = 5
	local headMult = 1.5
	local isHeavy = false
	if item and def and def.weapon then
		if def.weapon.kind ~= "Melee" then
			return -- удар прикладом не реализован: только нож или кулаки
		end
		damage = def.weapon.damage * Combat.conditionDamageFactor(item.condition)
		rpm = def.weapon.rpm
		range = def.weapon.range
		staminaCost = def.weapon.staminaCost or 6
		headMult = def.weapon.headshotMultiplier
		if heavy == true then
			isHeavy = true
			damage *= 2.5
			staminaCost = math.round(staminaCost * 1.8)
		end
	end
	local now = os.clock()
	if not Combat.canFire(s.lastMelee, now, rpm) then
		return
	end
	if not Survival.spendStamina(s.profile.stats, staminaCost) then
		notifyThrottled(s, "stamina", "Warning", "Нет сил")
		return
	end
	-- Усиленный удар ножом перезаряжается в 2 раза дольше (для любого следующего удара).
	s.lastMelee = now + (if isHeavy then 60 / rpm else 0)
	s.staminaIdle = 0
	local root = s.root :: BasePart
	local flat = Vector3.new(dirVec.X, 0, dirVec.Z)
	if flat.Magnitude < 0.05 then
		flat = root.CFrame.LookVector
	end
	local targets = AIService.inCone(root.Position, flat, range, C.MeleeAngle)
	local hits: { Types.HitInfo } = {}
	local loud = C.NoiseRadiusMelee
	local target = targets[1]
	if target then
		local at = target.root.Position + Vector3.new(0, target.root.Size.Y * 0.3, 0)
		local left = target.health
		local headshot = false
		local applied, killed = left, true
		if
			def and AIService.stab(target, s, { position = at, direction = flat.Unit, headshot = false })
		then
			loud = Config.Stealth.StabNoise
		else
			headshot = rng:NextNumber() < 0.15
			applied, killed = AIService.shoot(target, damage * (if headshot then headMult else 1), "Melee", player, 0, {
				position = at,
				direction = flat.Unit,
				headshot = headshot,
			})
		end
		table.insert(hits, {
			position = target.root.Position,
			targetId = target.id,
			damage = math.floor(applied * 10) / 10,
			headshot = headshot,
			killed = killed,
		})
		if item and item.condition and def and def.weapon then
			item.condition = math.max(0, item.condition - def.weapon.conditionLossPerShot)
			InventoryService.changed(s)
		end
	else
		local from = (s.head or root) :: BasePart
		local result = Markers.raycast(from.Position, dirVec.Unit * (range + 2), charactersToIgnore(s))
		if result then
			strike(s, result.Instance, damage)
		end
	end
	AIService.noise(root.Position, loud, player)
	Net.send(player, "HitConfirm", -1, hits)
	PlayerService.markDirty(s, "State")
end

-- ============================================================ перезарядка

-- Второе значение: прежний вид кончился, но магазин не пуст, а в рюкзаке есть другой. Сам он не меняется.
local function pickAmmo(
	inv: Types.Inventory,
	item: Types.ItemInstance,
	weapon: Types.WeaponStats
): (string?, boolean)
	local types: { string } = weapon.ammoTypes or {}
	local last = item.loadedAmmo
	if last and table.find(types, last) then
		if InventoryCore.countOf(inv, last) > 0 then
			return last, false
		end
		if (item.loaded or 0) > 0 then
			for _, id in types do
				if InventoryCore.countOf(inv, id) > 0 then
					return nil, true
				end
			end
		end
	end
	for _, id in types do
		if InventoryCore.countOf(inv, id) > 0 then
			return id, false
		end
	end
	return nil, false
end

-- wanted: игрок удержал перезарядку и просит другой вид патронов.
local function reload(player: Player, underbarrel: any, wanted: any)
	local s = PlayerService.alive(player)
	if s == nil or s.reloading or os.clock() < s.busyUntil then
		return
	end
	local inv = s.profile.inventory
	local item, def = InventoryCore.activeWeapon(inv)
	if item == nil or def == nil or def.weapon == nil or def.weapon.kind ~= "Firearm" then
		return
	end
	if underbarrel == true then
		local ub = WeaponMods.underbarrel(item.mods)
		if ub == nil or (item.glLoaded or 0) >= 1 then
			return
		end
		if InventoryCore.countOf(inv, ub.ammo) <= 0 then
			notifyThrottled(s, "noammo", "Warning", "Нет гранат для подствольника")
			return
		end
		local duration = ub.reloadTime
		s.reloadToken += 1
		local token = s.reloadToken
		s.reloading = true
		s.sprintRequested = false
		PlayerService.refreshCharacterAttributes(s)
		Net.send(player, "ReloadState", true, duration)
		PlayerService.markDirty(s, "State")
		local uid = item.uid
		task.delay(duration, function()
			if s.reloadToken ~= token or s.dead then
				return
			end
			s.reloading = false
			local cur = InventoryCore.get(inv, uid)
			local active = InventoryCore.activeWeapon(inv)
			if cur and active == cur then
				InventoryCore.loadUnderbarrel(inv, uid)
				InventoryService.changed(s)
			end
			PlayerService.refreshCharacterAttributes(s)
			Net.send(player, "ReloadState", false, 0)
			PlayerService.markDirty(s, "State")
		end)
		return
	end
	local weapon = WeaponMods.effective(def.weapon, item.mods, item.upgrades)
	local magazine = weapon.magazine or 0
	local jammed = s.jammed[item.uid] == true
	local other: string? = nil
	if
		Net.isString(wanted)
		and wanted ~= item.loadedAmmo
		and table.find(weapon.ammoTypes or {}, wanted)
		and InventoryCore.countOf(inv, wanted) > 0
	then
		other = wanted
	end
	if (item.loaded or 0) >= magazine and not jammed and other == nil then
		return
	end
	local picked, spare = pickAmmo(inv, item, weapon)
	local ammoId = other or picked
	if ammoId == nil and not jammed then
		notifyThrottled(
			s,
			"noammo",
			"Warning",
			if spare
				then "Таких патронов больше нет. Удержите перезарядку, чтобы сменить вид"
				else "Нет подходящих патронов"
		)
		return
	end
	local duration = weapon.reloadTime or 2
	s.reloadToken += 1
	local token = s.reloadToken
	s.reloading = true
	s.sprintRequested = false
	PlayerService.refreshCharacterAttributes(s)
	Net.send(player, "ReloadState", true, duration)
	PlayerService.markDirty(s, "State")
	local uid = item.uid
	task.delay(duration, function()
		if s.reloadToken ~= token or s.dead then
			return
		end
		s.reloading = false
		local cur = InventoryCore.get(inv, uid)
		local active = InventoryCore.activeWeapon(inv)
		if cur and active == cur then
			s.jammed[uid] = nil
			if ammoId then
				local ok, err = InventoryCore.load(inv, uid, ammoId)
				if not ok and err == "NO_SPACE" then
					notifyThrottled(
						s,
						"noroom",
						"Warning",
						"Прежним патронам нет места в рюкзаке"
					)
				end
			end
			InventoryService.changed(s)
		end
		PlayerService.refreshCharacterAttributes(s)
		Net.send(player, "ReloadState", false, 0)
		PlayerService.markDirty(s, "State")
	end)
end

-- Убрать оружие из рук.
function CombatService.holster(s: Session)
	InventoryCore.setActiveWeapon(s.profile.inventory, nil)
	if s.reloading then
		s.reloadToken += 1
		s.reloading = false
		Net.send(s.player, "ReloadState", false, 0)
	end
	InventoryService.changed(s)
end

local function switchWeapon(player: Player, slot: any)
	if slot ~= nil and not Net.isString(slot) then
		return
	end
	local s = PlayerService.alive(player)
	if s == nil then
		return
	end
	local ok = InventoryCore.setActiveWeapon(s.profile.inventory, slot)
	if not ok then
		return
	end
	InventoryService.stopUse(s)
	if s.reloading then
		s.reloadToken += 1
		s.reloading = false
		Net.send(player, "ReloadState", false, 0)
	end
	InventoryService.changed(s)
end

function CombatService.init()
	Net.onEvent("FireWeapon", 20, 20, fire)
	Net.onEvent("MeleeAttack", 4, 4, melee)
	Net.onEvent("Reload", 2, 3, reload)
	Net.onEvent("SwitchWeapon", 5, 5, switchWeapon)
end

function CombatService.start()
	VitalsService.Died:Connect(function(s)
		s.jammed = {}
	end)
end

return CombatService
