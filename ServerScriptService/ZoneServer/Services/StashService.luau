--!strict
-- Тайники, о которых узнают из записей в КПК убитых: что игрок знает и что уже забрал.
-- Сами ящики и окно обыска ведёт LootService.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Types = require(Shared.Types)

local Core = require(ServerStorage.ZoneServer.Core.Stashes)
local Stashes = require(ServerStorage.ZoneServer.Data.Stashes)

local Markers = require(script.Parent.Parent.Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)

type Session = PlayerService.Session

local StashService = {}

local rng = Random.new()
local places: { [string]: Vector3? } = {}

local function onMap(id: string): boolean
	return places[id] ~= nil
end

local function unknown(s: Session): { Core.Def }
	return Core.unknown(Stashes.all(), s.profile.stashes, s.profile.quests.completed, onMap)
end

-- Осталось ли о чём прочитать.
function StashService.any(s: Session): boolean
	return #unknown(s) > 0
end

local function set(s: Session, id: string, state: string)
	local stashes: Core.State = s.profile.stashes or {}
	stashes[id] = state
	s.profile.stashes = stashes
	PlayerService.markDirty(s, "Stashes")
end

-- Прочитать запись: на карте появляется метка. nil — все тайники уже известны.
function StashService.read(s: Session): Core.Def?
	local def = Core.pick(unknown(s), rng:NextNumber())
	if def then
		set(s, def.id, "known")
		PlayerService.notify(
			s.player,
			"Quest",
			("Тайник «%s» отмечен на карте. %s"):format(def.title, def.hint),
			9
		)
	end
	return def
end

function StashService.known(s: Session, id: string): boolean
	local stashes: Core.State = s.profile.stashes or {}
	return stashes[id] == "known"
end

function StashService.take(s: Session, id: string)
	set(s, id, "taken")
end

local function snapshot(s: Session): Types.StashSnapshot
	local out: { Types.StashView } = {}
	for _, def in Stashes.all() do
		local at = places[def.id]
		if at and StashService.known(s, def.id) then
			table.insert(out, { id = def.id, title = def.title, hint = def.hint, x = at.X, z = at.Z })
		end
	end
	return out
end

function StashService.init()
	Markers.each(Tags.LootContainer, function(inst)
		local id = Markers.str(inst, "ContainerId", "") or ""
		if Stashes.get(id) then
			places[id] = Markers.position(inst)
		end
	end)
	PlayerService.registerSnapshot("Stashes", "StashSync", snapshot, 0.3)
end

function StashService.start() end

return StashService
