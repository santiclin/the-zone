--!strict
-- Дорога с проводником: цена, время и что за это время уходит. Чистая логика.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Zone.Shared.Config)
local Guides = require(ServerStorage.ZoneServer.Data.Guides)
local C = Config.Guide

local Trek = {}

function Trek.price(distance: number): number
	return math.round((C.Fee + distance * C.PerStud) / 10) * 10
end

function Trek.hours(distance: number): number
	return math.max(1, math.round(distance / C.StudsPerHour))
end

export type Past = { camps: { [string]: boolean }?, respawnPoint: string?, done: { [string]: boolean } }

-- Был ли игрок в лагере. done — заказчики, которым он уже сдавал задания: в прежних сохранениях списка лагерей нет.
function Trek.known(camp: Guides.Camp, past: Past): boolean
	if (past.camps and past.camps[camp.id]) or past.respawnPoint == camp.id then
		return true
	end
	for _, who in camp.givers do
		if past.done[who] then
			return true
		end
	end
	return false
end

export type Needs = { food: number, water: number, stamina: number }

-- В дороге голод и жажда идут как обычно, но до нуля не доводят.
function Trek.walk(stats: Needs, hours: number)
	local S, seconds = Config.Survival, hours * Config.Night.SecondsPerHour
	local function spend(value: number, rate: number): number
		return math.min(value, math.max(Config.Night.MinFoodWater, value - rate * seconds))
	end
	stats.food = spend(stats.food, S.FoodDecayPerSecond)
	stats.water = spend(stats.water, S.WaterDecayPerSecond)
end

function Trek.sanitize(raw: any): { [string]: boolean }?
	if type(raw) ~= "table" then
		return nil
	end
	local out: { [string]: boolean } = {}
	for _, c in Guides.Camps do
		if raw[c.id] == true then
			out[c.id] = true
		end
	end
	return if next(out) then out else nil
end

return Trek
