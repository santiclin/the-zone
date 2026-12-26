--!strict
-- Ночь: насколько темно, как это меняет чувства NPC и сколько стоит сон. Чистая логика.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Zone.Shared.Config)

local C = Config.Night
local FROM, TO = Config.ALife.NightFrom, Config.ALife.NightTo

local Night = {}

function Night.is(hour: number): boolean
	return hour >= FROM or hour < TO
end

-- Темнота 0..1: за час до ночи начинает смеркаться, за час до утра светает.
function Night.darkness(hour: number): number
	local sinceDusk = (hour - (FROM - 1)) % 24
	local untilDawn = (TO - hour) % 24
	local length = (TO - (FROM - 1)) % 24
	if sinceDusk > length then
		return 0
	end
	return math.clamp(math.min(sinceDusk, untilDawn), 0, 1)
end

-- Множитель зрения. Зверь ночью видит дальше, человек ближе; игрока у костра видно как днём.
function Night.sight(kind: string, dark: number, lit: boolean): number
	if kind == "Mutant" then
		return 1 + C.MutantSight * dark
	end
	return if lit then 1 else 1 - C.HumanBlindness * dark
end

function Night.hearing(kind: string, dark: number): number
	return if kind == "Mutant" then 1 + C.MutantHearing * dark else 1
end

-- Сколько часов спать до утра. 0 — сейчас не ночь.
function Night.sleepHours(hour: number): number
	return if Night.is(hour) then (C.WakeAt - hour) % 24 else 0
end

export type Needs =
	{ health: number, maxHealth: number, food: number, water: number, stamina: number, radiation: number }

-- Сон меняет состояние: раны заживают, голод и жажда растут медленнее, чем наяву, но не до нуля.
function Night.sleep(stats: Needs, hours: number)
	local S = Config.Survival
	local seconds = hours * C.SecondsPerHour
	local function spend(value: number, rate: number): number
		return math.min(value, math.max(C.MinFoodWater, value - rate * seconds * C.Appetite))
	end
	stats.food = spend(stats.food, S.FoodDecayPerSecond)
	stats.water = spend(stats.water, S.WaterDecayPerSecond)
	stats.health = math.min(stats.maxHealth, stats.health + C.HealPerHour * hours)
	stats.radiation = math.max(0, stats.radiation - C.RadiationPerHour * hours)
	stats.stamina = S.MaxStamina
end

return Night
