--!strict
-- Объёмы карты: безопасные зоны, укрытия, радиационные зоны, регионы.
-- Каждый тик заполняет поля окружения в сессии игрока.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tags = require(ReplicatedStorage.Zone.Shared.Tags)
local Shelter = require(game:GetService("ServerStorage").ZoneServer.Core.Shelter)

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
local REGION_EDGE = 8 -- на столько надо отойти от места, чтобы оно сменилось соседним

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

-- В этой точке NPC первыми не нападают (безопасная зона с DisableCombat).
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

-- Точки внутри укрытий поблизости, от ближнего к дальнему.
function EnvironmentService.sheltersNear(position: Vector3, range: number): { Vector3 }
	local parts: { BasePart } = {}
	local places: { Shelter.Place } = {}
	local function add(part: BasePart)
		if part.Parent then
			table.insert(parts, part)
			table.insert(places, { x = part.Position.X, y = part.Position.Y, z = part.Position.Z })
		end
	end
	for part in shelters do
		add(part)
	end
	for part, z in safeZones do
		if z.shelter then
			add(part)
		end
	end
	local spots: { Vector3 } = {}
	for _, index in Shelter.ranked(places, position.X, position.Y, position.Z, range, 25) do
		-- разные NPC встают в разных местах, чтобы не толкаться в одной точке
		local part = parts[index]
		local offset =
			Vector3.new((math.random() - 0.5) * part.Size.X * 0.5, 0, (math.random() - 0.5) * part.Size.Z * 0.5)
		table.insert(spots, Markers.floor((part.CFrame * CFrame.new(offset)).Position))
	end
	return spots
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

-- Игрок только что вышел за границу места: оно ещё не сменилось, иначе на границе название мигает.
local function lingers(id: string?, position: Vector3): boolean
	if id == nil then
		return false
	end
	for part, r in regions do
		if r.id == id and part.Parent then
			local d = Markers.distanceTo(part, position)
			if d > 0 and d <= REGION_EDGE then
				return true
			end
		end
	end
	return false
end

-- Сюда AnomalyService добавляет радиацию аномалий за текущий тик.
local anomalyRadiation: { [Session]: number } = {}

function EnvironmentService.addRadiation(s: Session, rate: number)
	anomalyRadiation[s] = (anomalyRadiation[s] or 0) + rate
end

-- Другой сервис может заглушить фон: в бою финала порталы тянут радиацию в себя. Аномалии фонят как всегда.
EnvironmentService.hushed = function(_s: Session): boolean
	return false
end

local function update(s: Session)
	local root = s.root
	if root == nil then
		return
	end
	local pos = root.Position
	local safe = if s.held then nil else EnvironmentService.safeZoneAt(pos) -- на ринге лагерь не лечит
	s.inSafeZone = safe ~= nil
	s.safeHeal = if safe then safe.heal else 0
	s.safeRadClear = if safe then safe.radClear else 0
	s.inShelter = EnvironmentService.isSheltered(pos)
	s.envRadiation = (if EnvironmentService.hushed(s) then 0 else EnvironmentService.radiationAt(pos))
		+ (anomalyRadiation[s] or 0)
	anomalyRadiation[s] = nil

	local region = EnvironmentService.regionAt(pos)
	local regionId = if region then region.id else nil
	if regionId ~= s.region and not lingers(s.region, pos) then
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
