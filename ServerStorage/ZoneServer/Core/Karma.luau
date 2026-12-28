--!strict
-- Общая репутация: не отношение группировок, а то, каким человеком стал игрок. Растёт от помощи людям
-- (Data/Deeds), падает за убийство тех, кто на него не нападал. От неё зависит, что ответит Монолит.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Zone.Shared.Types)
local Deeds = require(script.Parent.Parent.Data.Deeds)

local Karma = {}

Karma.Id = "Karma" -- ключ в снимке репутации
Karma.Excellent = 500
Karma.Terrible = -500
Karma.VeryBad = -350

local MOST = 1000
local VERY_GOOD = 350
local NOTICED = 150 -- дальше этого о человеке уже говорят
local MURDER = -75

function Karma.add(value: number, delta: number): number
	return math.clamp(value + delta, -MOST, MOST)
end

-- Сколько стоит убитый: мирный или друг много, враг ничего.
function Karma.kill(attitude: string): number
	return if attitude == "Hostile" then 0 else MURDER
end

function Karma.name(value: number): string
	if value >= Karma.Excellent then
		return "отлично"
	elseif value >= VERY_GOOD then
		return "очень хорошо"
	elseif value >= NOTICED then
		return "хорошо"
	elseif value <= Karma.Terrible then
		return "ужасно"
	elseif value <= Karma.VeryBad then
		return "очень плохо"
	elseif value <= -NOTICED then
		return "плохо"
	end
	return "нейтрально"
end

function Karma.attitude(value: number): "Hostile" | "Neutral" | "Friendly"
	return if value >= NOTICED then "Friendly" elseif value <= -NOTICED then "Hostile" else "Neutral"
end

-- В прежних сохранениях шкалы нет: она считается по уже сделанным заданиям.
function Karma.sanitize(raw: any, quests: Types.QuestLog): number
	if type(raw) == "number" and raw == raw then
		return Karma.add(math.floor(raw), 0)
	end
	local sum = 0
	for id in quests.completed do
		sum += Deeds[id] or 0
	end
	return Karma.add(sum, 0)
end

return Karma
