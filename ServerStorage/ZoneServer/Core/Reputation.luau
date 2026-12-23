--!strict
-- Чистая логика репутации игрока у фракций.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Factions = require(Shared.Factions)

local R = Config.Reputation

export type Attitude = "Hostile" | "Neutral" | "Friendly"
export type ReputationMap = { [string]: number }

local Reputation = {}

function Reputation.new(): ReputationMap
	local rep: ReputationMap = {}
	for id, def in Factions.all() do
		rep[id] = def.startingReputation
	end
	return rep
end

function Reputation.sanitize(raw: any): ReputationMap
	local rep = Reputation.new()
	if type(raw) == "table" then
		for savedId, v in raw do
			-- resolve переводит прежние id фракций из старых сохранений
			local id = if type(savedId) == "string" then Factions.resolve(savedId) else nil
			if id and type(v) == "number" and v == v then
				rep[id] = math.clamp(math.floor(v), R.Min, R.Max)
			end
		end
	end
	return rep
end

function Reputation.get(rep: ReputationMap, faction: string): number
	local v = rep[faction]
	if v ~= nil then
		return v
	end
	local def = Factions.get(faction)
	return if def then def.startingReputation else 0
end

function Reputation.attitude(rep: ReputationMap, faction: string): Attitude
	if Factions.isAlwaysHostile(faction) then
		return "Hostile"
	end
	local v = Reputation.get(rep, faction)
	if v <= R.HostileBelow then
		return "Hostile"
	elseif v >= R.FriendlyAbove then
		return "Friendly"
	end
	return "Neutral"
end

function Reputation.change(rep: ReputationMap, faction: string, delta: number): number
	if not Factions.exists(faction) or Factions.isAlwaysHostile(faction) then
		return Reputation.get(rep, faction)
	end
	local v = math.clamp(Reputation.get(rep, faction) + delta, R.Min, R.Max)
	rep[faction] = v
	return v
end

-- Последствия убийства члена фракции. Возвращает изменения {faction -> delta}.
function Reputation.onKill(rep: ReputationMap, victimFaction: string): { [string]: number }
	local deltas: { [string]: number } = {}
	if Factions.isAlwaysHostile(victimFaction) or not Factions.exists(victimFaction) then
		return deltas
	end
	deltas[victimFaction] = -R.KillPenalty
	for id in Factions.all() do
		if id ~= victimFaction and not Factions.isAlwaysHostile(id) then
			local rel = Factions.relation(victimFaction, id)
			if rel > 0 then
				deltas[id] = -R.KillAllyPenalty
			elseif rel < 0 then
				deltas[id] = R.KillEnemyBonus
			end
		end
	end
	for id, d in deltas do
		Reputation.change(rep, id, d)
	end
	return deltas
end

return Reputation
