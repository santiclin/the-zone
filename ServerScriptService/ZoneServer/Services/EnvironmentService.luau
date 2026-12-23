--!strict
-- Объёмы карты: безопасные зоны, укрытия, радиационные зоны, регионы.
-- Каждый тик заполняет поля окружения в сессии игрока.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tags = require(ReplicatedStorage.Zone.Shared.Tags)

local Lib = script.Parent.Parent.Lib
local Markers = require(Lib.Markers)
local Signal = require(Lib.Signal)
local PlayerService = require(script.Parent.PlayerService)

type Session = PlayerService.Session

local EnvironmentService = {}

-- (session, regionId, displayName)
EnvironmentService.RegionEntered = Signal.new() :: Signal.Signal<Session, string, string>

type SafeZone = { part: BasePart, heal: number, radClear: number, combat: boolean, shelter: boolean }
type RadZone = { part: BasePart, rate: number, falloff: number }
type Region = { part: BasePart, id: string, name: string, volume: number }

local safeZones: { [BasePart]: SafeZone } = {}
local shelters: { [BasePart]: boolean } = {}
local radZones: { [BasePart]: RadZone } = {}
local regions: { [BasePart]: Region } = {}

local TICK = 0.25

local function asPart(inst: Instance): BasePart?
	return if inst:IsA("BasePart") then inst else nil
end

function EnvironmentService.safeZoneAt(position: Vector3): SafeZone?
	for part, z in safeZones do
		if part.Parent and Markers.contains(part, position) then
			return z
		end
	end
	return nil
end

-- Бой запрещён в этой точке (безопасная зона с DisableCombat).
function EnvironmentService.isCombatDisabled(position: Vector3): boolean
	local z = EnvironmentService.safeZoneAt(position)
	return z ~= nil and not z.combat
end

function EnvironmentService.isSheltered(position: Vector3): boolean
	for part in shelters do
		if part.Parent and Markers.contains(part, position) then
			return true
		end
	end
	local z = EnvironmentService.safeZoneAt(position)
	return z ~= nil and z.shelter
end

function EnvironmentService.radiationAt(position: Vector3): number
	local total = 0
	for part, z in radZones do
		if part.Parent == nil then
			continue
		end
		local d = Markers.distanceTo(part, position)
		if d <= 0 then
			total += z.rate
		elseif z.falloff > 0 and d < z.falloff then
			total += z.rate * (1 - d / z.falloff)
		end
	end
	return total
end

function EnvironmentService.regionAt(position: Vector3): Region?
	local best: Region? = nil
	for part, r in regions do
		if part.Parent and Markers.contains(part, position) then
			if best == nil or r.volume < best.volume then
				best = r
			end
		end
	end
	return best
end

-- Сюда AnomalyService добавляет радиацию аномалий за текущий тик.
local anomalyRadiation: { [Session]: number } = {}

function EnvironmentService.addRadiation(s: Session, rate: number)
	anomalyRadiation[s] = (anomalyRadiation[s] or 0) + rate
end

local function update(s: Session)
	local root = s.root
	if root == nil then
		return
	end
	local pos = root.Position
	local safe = EnvironmentService.safeZoneAt(pos)
	s.inSafeZone = safe ~= nil
	s.combatDisabled = safe ~= nil and not safe.combat
	s.safeHeal = if safe then safe.heal else 0
	s.safeRadClear = if safe then safe.radClear else 0
	s.inShelter = EnvironmentService.isSheltered(pos)
	s.envRadiation = EnvironmentService.radiationAt(pos) + (anomalyRadiation[s] or 0)
	anomalyRadiation[s] = nil

	local region = EnvironmentService.regionAt(pos)
	local regionId = if region then region.id else nil
	if regionId ~= s.region then
		s.region = regionId
		s.player:SetAttribute("ZoneRegion", regionId or "")
		if region then
			EnvironmentService.RegionEntered:Fire(s, region.id, region.name)
		end
	end
	local char = s.character
	if char then
		if char:GetAttribute("ZoneInShelter") ~= s.inShelter then
			char:SetAttribute("ZoneInShelter", s.inShelter)
		end
		if char:GetAttribute("ZoneInSafeZone") ~= s.inSafeZone then
			char:SetAttribute("ZoneInSafeZone", s.inSafeZone)
		end
	end
end

function EnvironmentService.init()
	Markers.each(Tags.SafeZone, function(inst)
		local part = asPart(inst)
		if part then
			safeZones[part] = {
				part = part,
				heal = Markers.num(inst, "HealPerSec", 0.5),
				radClear = Markers.num(inst, "RadClearPerSec", 2),
				combat = not Markers.bool(inst, "DisableCombat", true),
				shelter = Markers.bool(inst, "BlowoutShelter", false),
			}
		end
	end, function(inst)
		safeZones[inst :: any] = nil
	end)
	Markers.each(Tags.BlowoutShelter, function(inst)
		local part = asPart(inst)
		if part then
			shelters[part] = true
		end
	end, function(inst)
		shelters[inst :: any] = nil
	end)
	Markers.each(Tags.RadiationZone, function(inst)
		local part = asPart(inst)
		if part then
			radZones[part] = {
				part = part,
				rate = Markers.num(inst, "RadPerSec", 5),
				falloff = Markers.num(inst, "FalloffRadius", 0),
			}
		end
	end, function(inst)
		radZones[inst :: any] = nil
	end)
	Markers.each(Tags.RegionVolume, function(inst)
		local part = asPart(inst)
		local id = Markers.str(inst, "RegionId")
		if part and id then
			regions[part] = {
				part = part,
				id = id,
				name = Markers.str(inst, "DisplayName", id) or id,
				volume = Markers.volume(part),
			}
		end
	end, function(inst)
		regions[inst :: any] = nil
	end)
	PlayerService.Removing:Connect(function(s)
		anomalyRadiation[s] = nil
	end)
end

function EnvironmentService.start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, s in PlayerService.all() do
				if s.loaded and not s.dead then
					local ok, err = (pcall :: any)(update, s)
					if not ok then
						warn("[Zone] environment update: " .. tostring(err))
					end
				end
			end
		end
	end)
end

return EnvironmentService
