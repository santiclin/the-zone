--!strict
-- Репутация игрока у фракций и отношение NPC к игроку.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Factions = require(Shared.Factions)

local ReputationCore = require(ServerStorage.ZoneServer.Core.Reputation)

local PlayerService = require(script.Parent.PlayerService)

type Session = PlayerService.Session

local FactionService = {}

function FactionService.attitude(s: Session, faction: string): ReputationCore.Attitude
	return ReputationCore.attitude(s.profile.reputation, faction)
end

function FactionService.isHostile(s: Session, faction: string): boolean
	return FactionService.attitude(s, faction) == "Hostile"
end

function FactionService.change(s: Session, faction: string, delta: number)
	if delta == 0 then
		return
	end
	local before = FactionService.attitude(s, faction)
	ReputationCore.change(s.profile.reputation, faction, delta)
	local after = FactionService.attitude(s, faction)
	PlayerService.markDirty(s, "Reputation")
	if before ~= after then
		local def = Factions.get(faction)
		local name = if def then def.name else faction
		local text = if after == "Hostile"
			then name .. " теперь враждебны к вам"
			elseif after == "Friendly" then name .. " теперь относятся к вам дружелюбно"
			else name .. " теперь нейтральны к вам"
		PlayerService.notify(s.player, if after == "Hostile" then "Danger" else "Info", text)
	end
end

-- Игрок убил члена фракции.
function FactionService.onKill(s: Session, victimFaction: string)
	local before: { [string]: ReputationCore.Attitude } = {}
	for id in Factions.all() do
		before[id] = FactionService.attitude(s, id)
	end
	local deltas = ReputationCore.onKill(s.profile.reputation, victimFaction)
	if next(deltas) == nil then
		return
	end
	PlayerService.markDirty(s, "Reputation")
	for id in deltas do
		local after = FactionService.attitude(s, id)
		if after ~= before[id] and after == "Hostile" then
			local def = Factions.get(id)
			PlayerService.notify(s.player, "Danger", (if def then def.name else id) .. " теперь враждебны к вам")
		end
	end
end

local function snapshot(s: Session): Types.ReputationSnapshot
	local out: Types.ReputationSnapshot = {}
	for id in Factions.all() do
		if not Factions.isAlwaysHostile(id) then
			out[id] = {
				value = ReputationCore.get(s.profile.reputation, id),
				attitude = FactionService.attitude(s, id),
			}
		end
	end
	return out
end

function FactionService.init()
	PlayerService.registerSnapshot("Reputation", "ReputationSync", snapshot, 0.5)
end

function FactionService.start() end

return FactionService
