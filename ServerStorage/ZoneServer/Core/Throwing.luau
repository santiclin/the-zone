--!strict
-- Чистая математика метательных предметов.

local Throwing = {}

-- Доля урона взрыва: полный урон в ближней трети радиуса, дальше линейный спад до нуля на границе.
function Throwing.blastFactor(distance: number, radius: number): number
	if radius <= 0 or distance >= radius then
		return 0
	end
	local core = radius / 3
	if distance <= core then
		return 1
	end
	return 1 - (distance - core) / (radius - core)
end

-- Сигнал детектора 0..1: чем ближе артефакт, тем сильнее.
function Throwing.signal(distance: number, range: number): number
	if range <= 0 or distance >= range then
		return 0
	end
	return 1 - distance / range
end

return Throwing
