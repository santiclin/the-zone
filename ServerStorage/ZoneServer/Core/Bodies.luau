--!strict
-- Тела убитых: кто их замечает и как осматривается. Чистая логика.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(ReplicatedStorage.Zone.Shared.Config).Bodies

local Bodies = {}

-- Попадает ли тело в поле зрения: look — куда смотрит человек, to — от его глаз до тела.
function Bodies.inView(look: Vector3, to: Vector3, fov: number, range: number): boolean
	if to.Magnitude > range then
		return false
	end
	local ahead = Vector3.new(look.X, 0, look.Z)
	local flat = Vector3.new(to.X, 0, to.Z)
	if fov >= 360 or flat.Magnitude < C.Underfoot or ahead.Magnitude < 0.01 then
		return true
	end
	return ahead.Unit:Dot(flat.Unit) >= math.cos(math.rad(fov / 2))
end

-- Сам был в этом бою: тело товарища его не удивит. fought — когда он дрался последний раз.
function Bodies.expected(diedAt: number, fought: number): boolean
	return fought >= diedAt - C.Fight
end

-- Куда сместится тело, если его держат за конец длины rope. nil: ещё не натянулось.
function Bodies.trail(at: Vector3, holder: Vector3, rope: number): Vector3?
	local flat = (at - holder) * Vector3.new(1, 0, 1)
	if flat.Magnitude <= rope then
		return nil
	end
	return holder + flat.Unit * rope
end

local TURNS = { 0, 75, -65, 150, -140, 25 }

-- Куда смотреть осматривающемуся на шаге step, если сначала он смотрел в сторону first.
function Bodies.glance(first: Vector3, step: number): Vector3
	local flat = Vector3.new(first.X, 0, first.Z)
	local base = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	return CFrame.Angles(0, math.rad(TURNS[step % #TURNS + 1]), 0):VectorToWorldSpace(base)
end

return Bodies
