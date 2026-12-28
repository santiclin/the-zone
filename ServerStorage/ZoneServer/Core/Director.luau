--!strict
-- Какое событие случится следующим и где. Чистая логика: сервис передаёт положение дел, получает выбор.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Ranks = require(ReplicatedStorage.Zone.Shared.Ranks)
local Events = require(ServerStorage.ZoneServer.Data.Events)

type EventDef = Events.EventDef

export type Situation = {
	now: number, -- секунды
	night: boolean,
	score: number,
	completed: { [string]: any },
	last: { [string]: number }, -- когда каждое событие было в прошлый раз
	previous: string?, -- какое было последним: подряд не повторяется
	running: { [string]: boolean }, -- виды, которые идут сейчас
}

export type Spot = { name: string, region: string, tier: number, x: number, y: number, z: number }

local Director = {}

function Director.fits(def: EventDef, s: Situation): boolean
	if def.after and s.completed[def.after] == nil then
		return false
	end
	if def.minScore and s.score < def.minScore then
		return false
	end
	if def.night ~= nil and def.night ~= s.night then
		return false
	end
	if s.running[def.kind] or s.previous == def.id then
		return false
	end
	local last = s.last[def.id]
	return last == nil or s.now - last >= def.cooldown
end

function Director.choose(defs: { EventDef }, s: Situation, rng: () -> number): EventDef?
	local pool: { EventDef } = {}
	local total = 0
	for _, def in defs do
		if Director.fits(def, s) then
			table.insert(pool, def)
			total += def.weight
		end
	end
	local roll = rng() * total
	for _, def in pool do
		roll -= def.weight
		if roll <= 0 then
			return def
		end
	end
	return nil
end

-- Насколько опасное место по силам игроку с таким счётом.
function Director.reach(score: number): number
	local _, index = Ranks.of(score)
	return index + 1
end

-- Место события: по расстоянию от игрока, по силам ему и не рядом с другим событием.
function Director.place(
	def: EventDef,
	spots: { Spot },
	x: number,
	z: number,
	score: number,
	busy: { Spot },
	rng: () -> number
): Spot?
	local near, far = def.near or 0, def.far or math.huge
	local tier = math.min(def.maxTier, Director.reach(score))
	local fits: { Spot } = {}
	for _, spot in spots do
		local d = math.sqrt((spot.x - x) ^ 2 + (spot.z - z) ^ 2)
		local free = d >= near and d <= far and spot.tier <= tier
		for _, other in busy do
			free = free and math.sqrt((spot.x - other.x) ^ 2 + (spot.z - other.z) ^ 2) > 150
		end
		if free then
			table.insert(fits, spot)
		end
	end
	if #fits == 0 then
		return nil
	end
	return fits[math.clamp(math.floor(rng() * #fits) + 1, 1, #fits)]
end

return Director
