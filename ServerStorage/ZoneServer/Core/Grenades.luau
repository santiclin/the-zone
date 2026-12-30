--!strict
-- Гранаты врагов: когда пора выкуривать игрока из укрытия и по какой дуге бросать. Чистая логика.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Zone.Shared.Config)

local C = Config.EnemyGrenade

local Grenades = {}

-- Игрок засел: at — где, since — с какого момента его никто не видит, nextAt — раньше не бросать.
export type Den = { at: Vector3, since: number, tick: number, nextAt: number }

function Grenades.den(at: Vector3, now: number): Den
	return { at = at, since = now, tick = now, nextAt = 0 }
end

-- Отсчёт начинается заново, если игрока увидели, он перешёл в другое место или бой прерывался.
function Grenades.track(den: Den, at: Vector3, now: number, visible: boolean)
	if visible or now - den.tick > C.Forget or (at - den.at).Magnitude > C.Room then
		den.at = at
		den.since = now
	end
	den.tick = now
end

-- "Wait": стоять и ждать, "Throw": бросать, nil: гранаты не будет.
function Grenades.decide(den: Den, now: number, distance: number): string?
	if distance < C.Near or distance > C.Far then
		return nil
	end
	local unseen = now - den.since
	if unseen < C.Hold or now + math.max(0, C.Unseen - unseen) < den.nextAt then
		return nil
	end
	return if unseen >= C.Unseen then "Throw" else "Wait"
end

-- Скорость, с которой предмет из from окажется в to через time секунд.
function Grenades.velocity(from: Vector3, to: Vector3, time: number, gravity: number): Vector3
	return (to - from) / time + Vector3.new(0, gravity * time / 2, 0)
end

-- Где он будет через at секунд.
function Grenades.point(from: Vector3, velocity: Vector3, at: number, gravity: number): Vector3
	return from + velocity * at - Vector3.new(0, gravity * at * at / 2, 0)
end

return Grenades
