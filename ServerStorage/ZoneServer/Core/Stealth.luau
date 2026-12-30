--!strict
-- Скрытность: насколько игрока видно и слышно и когда удар в спину смертелен. По этим правилам и NPC
-- замечают игрока (AIService), и рисуются полоски на экране (StealthService). Чистая логика.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Zone.Shared.Config)
local Night = require(ServerStorage.ZoneServer.Core.Night)

local C = Config.Stealth

local Stealth = {}

-- Доля обычной дальности зрения, с которой заметят игрока.
function Stealth.sight(kind: string, crouching: boolean, dark: number, lit: boolean): number
	return (if crouching then Config.Movement.CrouchDetectMultiplier else 1) * Night.sight(kind, dark, lit)
end

-- Ближе этого игрока чувствуют и спиной. Человек не слышит того, кто крадётся; зверь чует всегда.
function Stealth.near(kind: string, crouching: boolean): number
	return if crouching and kind == "Human" then C.NearCrouched else C.Near
end

-- Как далеко слышно бег. hearing: слух NPC, armor: множитель костюма.
function Stealth.sprint(hearing: number, armor: number): number
	return hearing * Config.AI.HearingMultiplierSprint * armor
end

-- Полоска шума 0..1: полная от выстрела без глушителя.
function Stealth.loudness(radius: number): number
	return math.clamp(radius / Config.Combat.NoiseRadiusShot, 0, 1)
end

-- Игрок за спиной: look — куда смотрит NPC, away — от игрока к NPC.
function Stealth.behind(look: Vector3, away: Vector3): boolean
	local a = Vector3.new(look.X, 0, look.Z)
	local b = Vector3.new(away.X, 0, away.Z)
	if a.Magnitude < 0.01 or b.Magnitude < 0.01 then
		return false
	end
	return a.Unit:Dot(b.Unit) >= math.cos(math.rad(C.StabAngle))
end

export type Victim = {
	kind: string,
	guarded: boolean, -- командир, главарь или экзоскелет
	aware: boolean, -- заметил игрока, поднят по тревоге или с кем-то дерётся
}

function Stealth.kills(victim: Victim, look: Vector3, away: Vector3): boolean
	return victim.kind == "Human" and not victim.guarded and not victim.aware and Stealth.behind(look, away)
end

return Stealth
