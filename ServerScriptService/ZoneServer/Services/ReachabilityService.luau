--!strict
-- Только Studio: при старте сверяет задания и торговцев с маркерами карты и пишет в Output, чего не хватает.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Items = require(Shared.Items)
local Factions = require(Shared.Factions)

local Reachability = require(ServerStorage.ZoneServer.Core.Reachability)
local Keys = require(ServerStorage.ZoneServer.Data.Keys)
local Anomalies = require(ServerStorage.ZoneServer.Data.Anomalies)
local LootTables = require(ServerStorage.ZoneServer.Data.LootTables)
local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)
local Quests = require(ServerStorage.ZoneServer.Data.Quests)
local Ringleaders = require(ServerStorage.ZoneServer.Data.Ringleaders)
local Stashes = require(ServerStorage.ZoneServer.Data.Stashes)
local Traders = require(ServerStorage.ZoneServer.Data.Traders)

local Markers = require(script.Parent.Parent.Lib.Markers)

local ReachabilityService = {}

local function boxes(): { Reachability.Box }
	local out: { Reachability.Box } = {}
	for _, inst in Markers.all(Tags.LootContainer) do
		local locked = Markers.bool(inst, "Locked", false)
		table.insert(out, {
			id = Markers.str(inst, "ContainerId", "") or "",
			needs = if locked then Markers.str(inst, "RequiredKeyId") else nil,
		})
	end
	return out
end

local function collect(): Reachability.WorldInfo
	local world: Reachability.WorldInfo = {
		npcs = {},
		regions = {},
		objectives = {},
		kills = {},
		items = {},
		shelter = #Markers.all(Tags.BlowoutShelter) > 0,
		arena = #Markers.all(Tags.ArenaPoint) > 0,
		posts = {},
		escorts = {},
		finale = {},
	}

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
	local function spawner(_inst: Instance, a: Npcs.Archetype?, faction: string?)
		if a then
			world.kills[a.id] = true
			world.kills["faction:" .. (faction or a.faction)] = true
			loot(a.lootTable)
			if a.attack.weaponId then
				item(a.attack.weaponId) -- оружие забирают с тела
				for _, other in (a.attack.rare or {}) :: { Npcs.RareGun } do
					item(other.id)
				end
			end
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
	for _, inst in Markers.all(Tags.Captive) do
		for _, name in { "TakeId", "FreeId" } do
			world.objectives[Markers.str(inst, name, "") or ""] = true
		end
		if Markers.bool(inst, "Escort", false) then
			world.escorts[Markers.str(inst, "GuestId", "") or ""] = true
		end
	end
	for _, inst in Markers.all(Tags.FinalePoint) do
		world.finale[Markers.str(inst, "Role", "") or ""] = true
	end
	for _, inst in Markers.all(Tags.NpcSpawn) do
		world.posts[Markers.str(inst, "Garrison", "") or ""] = true
	end
	for _, inst in Markers.all(Tags.MutantSpawn) do
		spawner(inst, Npcs.resolveMutant(Markers.str(inst, "MutantType")), nil)
	end
	for _, inst in Markers.all(Tags.NpcSpawn) do
		spawner(inst, Npcs.resolve(Markers.str(inst, "NpcArchetype")), Factions.resolve(Markers.str(inst, "Faction")))
	end
	for id in Reachability.keys(Quests.all(), boxes(), Keys.containers) do
		item(id)
	end
	for _, inst in Markers.all(Tags.LootContainer) do
		local key = if Markers.bool(inst, "Locked", false) then Markers.str(inst, "RequiredKeyId") else nil
		-- вещи из тайников с записью не в счёт: запись может и не попасться
		local tip = Stashes.get(Markers.str(inst, "ContainerId"))
		if tip == nil and (key == nil or world.items[key]) then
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
	return world
end

function ReachabilityService.report()
	local world = collect()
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
			warn(
				("[Zone] портал %s ведёт в никуда: TargetPortalId=%s"):format(
					inst:GetFullName(),
					target
				)
			)
		end
		if key and not world.items[key] then
			count += 1
			warn(
				("[Zone] портал %s закрыт: ключ %s негде добыть"):format(
					inst:GetFullName(),
					key
				)
			)
		end
	end

	local present: { [string]: boolean } = {}
	for _, box in boxes() do
		present[box.id] = true
		if box.needs and not world.items[box.needs] then
			count += 1
			warn(
				("[Zone] контейнер %s заперт: ключ %s негде добыть"):format(
					box.id,
					box.needs
				)
			)
		end
	end
	for _, tip in Stashes.all() do
		if not present[tip.id] then
			count += 1
			warn(("[Zone] нет ящика для тайника %s (%s)"):format(tip.id, tip.title))
		end
	end
	local camps: { [string]: boolean } = {}
	for _, inst in Markers.all(Tags.NpcSpawn) do
		camps[Markers.str(inst, "SpawnId", "") or ""] = true
	end
	for _, chief in Ringleaders.all() do
		if not camps[chief.spawn] then
			count += 1
			warn(
				("[Zone] главарю %s негде появиться: нет точки %s"):format(
					chief.name,
					chief.spawn
				)
			)
		end
	end
	for _, inst in Markers.all(Tags.LootContainer) do
		local id = Markers.str(inst, "ContainerId", "") or ""
		if Markers.bool(inst, "IsHiddenStash", false) and not Stashes.get(id) and not Keys.containers[id] then
			count += 1
			warn(("[Zone] спрятанный ящик %s не описан в Data/Stashes"):format(id))
		end
	end
	for id, key in Keys.containers do
		if not present[id] then
			count += 1
			warn(("[Zone] нет контейнера %s, в котором лежит %s"):format(id, key))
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
