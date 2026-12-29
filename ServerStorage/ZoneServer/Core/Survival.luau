--!strict
-- Чистая логика выживания: голод, жажда, выносливость, радиация, кровотечение, регенерация.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)
local InventoryCore = require(script.Parent.Inventory)

type SurvivalStats = Types.SurvivalStats
type ArtifactAggregate = InventoryCore.ArtifactAggregate

local S = Config.Survival

export type Context = {
	sprinting: boolean,
	moving: boolean,
	staminaIdleTime: number, -- сколько секунд выносливость не тратилась
	environmentRadiation: number, -- доза/с от зон и аномалий (до защиты)
	radiationProtection: number, -- 0..1
	artifacts: ArtifactAggregate,
	safeHeal: number, -- HP/с в безопасной зоне
	safeRadClear: number, -- доза/с вывода в безопасной зоне
	harm: number?, -- множитель кровотечения (Shared/Difficulty). Доза радиации приходит уже умноженной
}

export type TickResult = {
	damage: { [string]: number }, -- DamageType -> урон за тик
	total: number,
}

local Survival = {}

function Survival.newStats(): SurvivalStats
	return {
		health = S.MaxHealth,
		maxHealth = S.MaxHealth,
		food = 80,
		water = 80,
		stamina = S.MaxStamina,
		radiation = 0,
		bleeding = 0,
	}
end

function Survival.sanitize(raw: any): SurvivalStats
	local s = Survival.newStats()
	if type(raw) ~= "table" then
		return s
	end
	local function num(v: any, default: number, lo: number, hi: number): number
		if type(v) ~= "number" or v ~= v then
			return default
		end
		return math.clamp(v, lo, hi)
	end
	s.maxHealth = S.MaxHealth
	s.health = num(raw.health, s.health, 1, s.maxHealth)
	s.food = num(raw.food, s.food, 0, S.MaxFood)
	s.water = num(raw.water, s.water, 0, S.MaxWater)
	s.stamina = num(raw.stamina, s.stamina, 0, S.MaxStamina)
	s.radiation = num(raw.radiation, 0, 0, S.MaxRadiation)
	s.bleeding = num(raw.bleeding, 0, 0, S.MaxBleeding)
	return s
end

local function addDamage(result: TickResult, kind: string, amount: number)
	if amount <= 0 then
		return
	end
	result.damage[kind] = (result.damage[kind] or 0) + amount
	result.total += amount
end

-- Продвинуть статы на dt секунд. Здоровье не опускается ниже 0; смерть определяет вызывающий.
function Survival.tick(stats: SurvivalStats, dt: number, ctx: Context): TickResult
	local result: TickResult = { damage = {}, total = 0 }
	local art = ctx.artifacts

	-- голод и жажда
	local mult = if ctx.sprinting and ctx.moving then S.SprintFoodWaterMultiplier else 1
	stats.food = math.max(0, stats.food - S.FoodDecayPerSecond * mult * dt)
	stats.water = math.max(0, stats.water - S.WaterDecayPerSecond * mult * dt)
	if stats.food <= 0 then
		addDamage(result, "Starvation", S.StarvationDamagePerSecond * dt)
	end
	if stats.water <= 0 then
		addDamage(result, "Dehydration", S.DehydrationDamagePerSecond * dt)
	end

	-- выносливость
	if ctx.sprinting and ctx.moving then
		stats.stamina = math.max(0, stats.stamina - S.StaminaSprintCostPerSecond * dt)
	elseif ctx.staminaIdleTime >= S.StaminaRegenDelay then
		local regen = S.StaminaRegenPerSecond * (1 + art.staminaRegen)
		if stats.food < 20 or stats.water < 20 then
			regen *= 0.5
		end
		stats.stamina = math.min(S.MaxStamina, stats.stamina + regen * dt)
	end

	-- радиация
	local incoming = ctx.environmentRadiation * (1 - math.clamp(ctx.radiationProtection, 0, 1))
	-- пока надетые артефакты в сумме излучают, доза сама не выходит: нужен артефакт-поглотитель или антирад
	local decay = if art.radiationPerSecond > 0 then 0 else S.RadiationDecayPerSecond
	local delta = incoming + art.radiationPerSecond - decay - ctx.safeRadClear
	stats.radiation = math.clamp(stats.radiation + delta * dt, 0, S.MaxRadiation)
	if stats.radiation > S.RadiationDamageThreshold then
		local severity = (stats.radiation - S.RadiationDamageThreshold) / (S.MaxRadiation - S.RadiationDamageThreshold)
		addDamage(result, "Radiation", S.RadiationDamagePerSecondAtMax * severity * dt)
	end

	-- кровотечение
	if stats.bleeding > 0 then
		addDamage(result, "Bleeding", stats.bleeding * S.BleedDamagePerPointPerSecond * (ctx.harm or 1) * dt)
		local decay = S.BleedDecayPerSecond * (1 + art.bleedingResist * 4)
		stats.bleeding = math.max(0, stats.bleeding - decay * dt)
	end

	-- лечение
	local heal = art.healthPerSecond + ctx.safeHeal
	if stats.food >= S.HealthRegenMinFoodWater and stats.water >= S.HealthRegenMinFoodWater and stats.bleeding <= 0 then
		heal += S.HealthRegenPerSecond
	end

	stats.health = math.clamp(stats.health + heal * dt - result.total, 0, stats.maxHealth)
	return result
end

-- Причина смерти: тип с наибольшим уроном в тике.
function Survival.dominantCause(result: TickResult): string?
	local best: string? = nil
	local bestValue = 0
	for kind, v in result.damage do
		if v > bestValue then
			best = kind
			bestValue = v
		end
	end
	return best
end

function Survival.applyConsumable(stats: SurvivalStats, c: Types.ConsumableStats)
	stats.health = math.clamp(stats.health + (c.health or 0), 0, stats.maxHealth)
	stats.food = math.clamp(stats.food + (c.food or 0), 0, S.MaxFood)
	stats.water = math.clamp(stats.water + (c.water or 0), 0, S.MaxWater)
	stats.stamina = math.clamp(stats.stamina + (c.stamina or 0), 0, S.MaxStamina)
	stats.radiation = math.clamp(stats.radiation + (c.radiation or 0), 0, S.MaxRadiation)
	stats.bleeding = math.clamp(stats.bleeding + (c.bleeding or 0), 0, S.MaxBleeding)
end

-- Нанести урон (уже с учётом брони). Возвращает фактический урон.
function Survival.applyDamage(stats: SurvivalStats, amount: number): number
	if amount <= 0 then
		return 0
	end
	local before = stats.health
	stats.health = math.max(0, stats.health - amount)
	return before - stats.health
end

function Survival.addBleeding(stats: SurvivalStats, amount: number, resist: number)
	if amount <= 0 then
		return
	end
	stats.bleeding = math.clamp(stats.bleeding + amount * (1 - math.clamp(resist, 0, 1)), 0, S.MaxBleeding)
end

function Survival.canSprint(stats: SurvivalStats, overweight: boolean): boolean
	return not overweight and stats.stamina >= S.StaminaMinToSprint
end

function Survival.spendStamina(stats: SurvivalStats, amount: number): boolean
	if stats.stamina < amount then
		return false
	end
	stats.stamina -= amount
	return true
end

-- Урон от падения по вертикальной скорости приземления.
function Survival.fallDamage(velocity: number): number
	local v = math.abs(velocity)
	if v < S.FallDamageMinVelocity then
		return 0
	end
	return (v - S.FallDamageMinVelocity) * S.FallDamagePerVelocity
end

return Survival
