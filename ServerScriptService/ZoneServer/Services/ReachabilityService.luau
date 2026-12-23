--!strict
-- Только Studio: при старте сверяет задания и торговцев с маркерами карты и пишет в Output, чего не хватает.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Items = require(Shared.Items)
local Factions = require(Shared.Factions)
local Config = require(Shared.Config)

local Reachability = require(ServerStorage.ZoneServer.Core.Reachability)
local Anomalies = require(ServerStorage.ZoneServer.Data.Anomalies)
local LootTables = require(ServerStorage.ZoneServer.Data.LootTables)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)
local Quests = require(ServerStorage.ZoneServer.Data.Quests)
local Traders = require(ServerStorage.ZoneServer.Data.Traders)

local Markers = require(script.Parent.Parent.Lib.Markers)

local ReachabilityService = {}

local function collect(): (Reachability.WorldInfo, number)
	local world: Reachability.WorldInfo = {
		npcs = {},
		regions = {},
		objectives = {},
		kills = {},
		items = {},
		shelter = #Markers.all(Tags.BlowoutShelter) > 0,
	}
	local npcTotal = 0

	local function item(id: string)
		local def = Items.get(id)
		if def then
			world.items[id] = true
			world.items["category:" .. def.category] = true
		end
	end
	local function loot(tableName: string?)
		local tbl = LootTables.get(tableName)
		if tbl then
			for _, e in tbl.entries do
				item(e.id)
			end
			if tbl.guaranteed then
				for _, e in tbl.guaranteed do
					item(e.id)
				end
			end
		end
	end
	local function spawner(inst: Instance, a: Npcs.Archetype?, faction: string?)
		if a then
			npcTotal += math.clamp(math.floor(Markers.num(inst, "Count", 1)), 1, 12)
			world.kills[a.id] = true
			world.kills["faction:" .. (faction or a.faction)] = true
			loot(a.lootTable)
		end
	end
	local function artifacts(typeName: string?, tier: number)
		local def = Anomalies.resolve(typeName)
		if def then
			for _, a in def.artifacts do
				if tier >= a.minTier then
					item(a.id)
				end
			end
		end
	end

	for _, inst in Markers.all(Tags.Trader) do
		local id = Traders.resolveMarker(Markers.str(inst, "TraderId"), Markers.str(inst, "InventoryPool"))
		world.npcs[id] = true
		local def = Traders.get(id)
		local pool = Traders.pool(Markers.str(inst, "InventoryPool") or (if def then def.pool else nil))
		if pool then
			for _, entry in pool.stock do
				item(entry.id)
			end
		end
	end
	for _, inst in Markers.all(Tags.QuestGiver) do
		local id = Markers.str(inst, "GiverId")
		if id then
			world.npcs[id] = true
		end
	end
	for _, inst in Markers.all(Tags.RegionVolume) do
		local id = Markers.str(inst, "RegionId")
		if id and inst:IsA("BasePart") then
			world.regions[id] = true
		end
	end
	for _, inst in Markers.all(Tags.QuestObject) do
		local id = Markers.str(inst, "ObjectiveId")
		if id then
			world.objectives[id] = true
		end
	end
	for _, inst in Markers.all(Tags.MutantSpawn) do
		spawner(inst, Npcs.resolveMutant(Markers.str(inst, "MutantType")), nil)
	end
	for _, inst in Markers.all(Tags.NpcSpawn) do
		spawner(inst, Npcs.resolve(Markers.str(inst, "NpcArchetype")), Factions.resolve(Markers.str(inst, "Faction")))
	end
	for _, inst in Markers.all(Tags.LootContainer) do
		if not (Markers.bool(inst, "Locked", false) and Markers.str(inst, "RequiredKeyId")) then
			loot(Markers.str(inst, "LootTable", "village_basic"))
		end
	end
	for _, inst in Markers.all(Tags.ArtifactSpawn) do
		artifacts(Markers.str(inst, "AnomalyType", "Thermal"), Markers.num(inst, "Tier", 1))
	end
	for _, inst in Markers.all(Tags.Anomaly) do
		if Markers.num(inst, "ArtifactSpawnChance", 0) > 0 then
			artifacts(Markers.str(inst, "AnomalyType"), Markers.num(inst, "ArtifactTier", 1))
		end
	end
	return world, npcTotal
end

function ReachabilityService.report()
	local world, npcTotal = collect()
	local problems = Reachability.check(Quests.all(), world)
	local count = 0

	for id, def in Traders.allTraders() do
		if not world.npcs[id] then
			count += 1
			warn(("[Zone] торговец %s (%s): нет Zone_Trader с TraderId=%s"):format(id, def.name, id))
		end
	end
	for _, id in Quests.order() do
		local list = problems[id]
		if list then
			count += 1
			warn(("[Zone] задание %s непроходимо: %s"):format(id, table.concat(list, "; ")))
		end
	end

	-- порталы, которыми нельзя воспользоваться
	local portals = Markers.all(Tags.Portal)
	local portalIds: { [string]: boolean } = {}
	for _, inst in portals do
		portalIds[Markers.str(inst, "PortalId", "") or ""] = true
	end
	for _, inst in portals do
		local key = Markers.str(inst, "RequiresKeyId")
		local target = Markers.str(inst, "TargetPortalId", "") or ""
		if target == "" or not portalIds[target] then
			count += 1
			warn(("[Zone] портал %s ведёт в никуда: TargetPortalId=%s"):format(inst:GetFullName(), target))
		end
		if key and not world.items[key] then
			count += 1
			warn(("[Zone] портал %s закрыт: ключ %s негде добыть"):format(inst:GetFullName(), key))
		end
	end

	-- объекты карты, которые не нужны ни одному заданию
	local used: { [string]: boolean } = {}
	for _, def in Quests.all() do
		for _, obj in def.objectives do
			if obj.kind == "Interact" then
				used[obj.target] = true
			end
		end
	end
	local unused: { string } = {}
	for id in world.objectives do
		if not used[id] then
			table.insert(unused, id)
		end
	end
	table.sort(unused)
	if #unused > 0 then
		print("[Zone] Zone_QuestObject без задания: " .. table.concat(unused, ", "))
	end

	local mapLimit = Config.AI.MaxActiveNpcs - Config.ALife.MaxOnlineNpcs
	if npcTotal > mapLimit then
		print(("[Zone] точки спавна просят %d NPC, лимит %d: часть появится по мере гибели других"):format(
			npcTotal,
			mapLimit
		))
	end
	if count == 0 then
		print("[Zone] проверка карты: все задания и торговцы доступны")
	end
end

function ReachabilityService.init() end

function ReachabilityService.start()
	if RunService:IsStudio() then
		ReachabilityService.report()
	end
end

return ReachabilityService
