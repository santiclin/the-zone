--!strict
-- Чистая боевая математика: урон, броня, падение урона с дистанцией, разброс, клин.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)

local C = Config.Combat

local Combat = {}

-- Множитель урона от дистанции: 1 до 40% дальности, далее линейно до MinDamageFalloff.
function Combat.falloff(distance: number, range: number): number
	if range <= 0 then
		return 1
	end
	local t = distance / range
	if t <= 0.4 then
		return 1
	end
	if t >= 1 then
		return C.MinDamageFalloff
	end
	local k = (t - 0.4) / 0.6
	return 1 + (C.MinDamageFalloff - 1) * k
end

-- Множитель от состояния оружия: изношенное оружие бьёт слабее (до -30%).
function Combat.conditionDamageFactor(condition: number?): number
	return 0.7 + 0.3 * math.clamp(condition or 1, 0, 1)
end

-- Урон одной пули/дробины до брони.
function Combat.firearmDamage(
	weapon: Types.WeaponStats,
	ammo: Types.AmmoStats?,
	condition: number?,
	distance: number,
	headshot: boolean
): number
	local dmg = weapon.damage * (if ammo then ammo.damageMultiplier else 1)
	dmg *= Combat.falloff(distance, weapon.range)
	dmg *= Combat.conditionDamageFactor(condition)
	if headshot then
		dmg *= weapon.headshotMultiplier
	end
	return dmg
end

-- Ствол с тем, чем он заряжен: пуля вместо картечи меняет разброс, дальность и число попаданий.
function Combat.loadout(weapon: Types.WeaponStats, ammo: Types.AmmoStats?): Types.WeaponStats
	local slug = if ammo then ammo.slug else nil
	local pellets = weapon.pellets or 1
	if slug == nil or pellets <= 1 then
		return weapon
	end
	local out = table.clone(weapon)
	out.damage = weapon.damage * pellets
	out.pellets = 1
	out.spread = math.min(weapon.spread, slug.spread)
	out.range = math.max(weapon.range, slug.range)
	return out
end

-- Чем пуля отличается для этой цели: множитель урона и пробитие. pierce: особенность ствола.
-- Бронебойная теряет силу на голом теле и на звере, а по бронежилету бьёт в полную.
function Combat.bite(
	ammo: Types.AmmoStats?,
	pierce: number?,
	human: boolean,
	protection: Types.Protection?
): (number, number)
	local least = pierce or 0
	if ammo == nil or ammo.hide == nil then
		return 1, math.max(if ammo then ammo.penetration else 0, least)
	end
	if not human then
		return 1, math.max(ammo.hide, least)
	end
	local armor = protection and protection.Bullet or 0
	local k = math.clamp(armor / C.PierceArmor, 0, 1)
	return 1 + (1 / ammo.damageMultiplier - 1) * k, math.max(ammo.penetration, least)
end

-- Меткость NPC по игроку: held — сколько секунд он уже ведёт огонь, rank — сколько
-- его товарищей начали стрелять раньше.
function Combat.aimFactor(held: number, rank: number): number
	local A = Config.AI
	local k = A.AimStart + (1 - A.AimStart) * math.clamp(held / A.AimTime, 0, 1)
	return if rank >= A.FocusLimit then k * A.FocusPenalty else k
end

-- Остаётся ли NPC на месте и ведёт огонь. held — уже стоит на позиции: тогда запас по дальности
-- больше и короткая потеря цели из виду не в счёт, иначе он дёргался бы на границе.
function Combat.holdsPosition(held: boolean, dist: number, near: number, far: number, unseen: number): boolean
	if held then
		return dist <= far and unseen <= Config.AI.HoldTime
	end
	return dist <= near and unseen <= 0
end

-- Снижение урона защитой. penetration снижает эффективность пулевой защиты.
function Combat.mitigate(
	damage: number,
	damageType: string,
	protection: Types.Protection?,
	penetration: number?
): number
	if protection == nil then
		return damage
	end
	local p = protection[damageType] or 0
	if damageType == "Bullet" then
		p *= 1 - math.clamp(penetration or 0, 0, 1)
	end
	return damage * (1 - math.clamp(p, -0.5, 0.95)) -- ниже нуля: артефакт делает хуже
end

-- Здоровье NPC после урона. Остаток меньше единицы — смерть: на 0,4 здоровья не нужен ещё один патрон.
function Combat.remaining(health: number, damage: number): number
	local left = health - damage
	return if left < 1 then 0 else left
end

-- Удар по земле: рядом в полную силу, к краю слабее. Кто в воздухе, того не задевает.
function Combat.slamDamage(damage: number, distance: number, radius: number, grounded: boolean): number
	if not grounded or distance > radius then
		return 0
	end
	return damage * math.clamp(1.4 - distance / radius, 0.4, 1)
end

-- Куда пришлась пуля, если разброс увёл её на off studs от точки прицеливания.
function Combat.aimedZone(off: number, atHead: boolean): ("Head" | "Body")?
	if atHead and off <= C.HeadRadius then
		return "Head"
	end
	return if off <= C.BodyRadius then "Body" else nil
end

function Combat.fireInterval(rpm: number): number
	return 60 / math.max(1, rpm)
end

-- Разрешён ли следующий выстрел с учётом допустимого джиттера сети.
function Combat.canFire(lastShot: number, now: number, rpm: number): boolean
	return now - lastShot >= Combat.fireInterval(rpm) * C.FireRateTolerance
end

-- Шанс клина: 0 при состоянии выше порога, растёт до JamChanceAtZeroCondition.
function Combat.jamChance(condition: number?): number
	local c = math.clamp(condition or 1, 0, 1)
	if c >= C.JamConditionThreshold then
		return 0
	end
	return C.JamChanceAtZeroCondition * (1 - c / C.JamConditionThreshold)
end

-- Итоговый разброс в градусах.
function Combat.spread(weapon: Types.WeaponStats, condition: number?, sprinting: boolean, sights: boolean?): number
	local s = weapon.spread * C.SpreadScale
	s *= 1 + (1 - math.clamp(condition or 1, 0, 1)) * (C.ConditionSpreadMultiplier - 1)
	if sprinting then
		s *= C.SprintSpreadMultiplier
	elseif sights then
		s *= C.AimSpreadMultiplier
	end
	return s
end

-- Шанс кровотечения от удара: когти и пули режут чаще.
function Combat.bleedAmount(damageType: string, damage: number): number
	if damageType == "Claw" then
		return damage * 0.12
	elseif damageType == "Bullet" then
		return damage * 0.06
	elseif damageType == "Melee" then
		return damage * 0.05
	end
	return 0
end

function Combat.isHeadshotPart(partName: string): boolean
	return table.find(C.HeadshotZoneNames, partName) ~= nil
end

return Combat
