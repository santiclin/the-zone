--!strict
-- Полёт вещей, которые бросает полтергейст. Одна формула у сервера (урон) и у клиента (картинка).
local Poltergeist = {}

local G = 70
local UP = Vector3.yAxis
Poltergeist.RISE = 4.2 -- на столько вещь поднимается перед броском

-- Бросок в точку: начальная скорость и время полёта до неё.
function Poltergeist.aim(from: Vector3, to: Vector3, speed: number): (Vector3, number)
	local time = math.clamp((to - from).Magnitude / speed, 0.3, 1.4)
	return (to - from) / time + UP * (G * time / 2), time
end

function Poltergeist.at(from: Vector3, velocity: Vector3, t: number): Vector3
	return from + velocity * t - UP * (G * t * t / 2)
end

-- Подъём: рывок вверх, потом вещь висит и дрожит. k от 0 до 1.
function Poltergeist.lift(from: Vector3, rise: number, k: number): Vector3
	local up = 1 - (1 - math.clamp(k / 0.6, 0, 1)) ^ 3
	return from + UP * (rise * up)
end

-- Сколько секунд вещь падает с высоты height.
function Poltergeist.drop(height: number): number
	return math.sqrt(2 * math.max(height, 0) / G)
end

-- Задела ли вещь человека. body: середина тела.
function Poltergeist.hits(at: Vector3, body: Vector3, reach: number): boolean
	local gap = at - body
	return math.abs(gap.Y) < 3.4 and Vector3.new(gap.X, 0, gap.Z).Magnitude < reach
end

-- Место невидимки: между точками он плывёт ровно. Клиент считает его сам по атрибутам.
function Poltergeist.drift(from: Vector3, to: Vector3, began: number, seconds: number, now: number): Vector3
	return from:Lerp(to, if seconds > 0 then math.clamp((now - began) / seconds, 0, 1) else 1)
end

return Poltergeist
