--!strict
-- Следование по маршруту: какую точку держать целью. Чистая логика, высота не учитывается.

export type Point = { x: number, z: number, jump: boolean }

local Route = {}

local function flat(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- Индекс следующей точки или nil, если маршрут пройден.
-- Точка пройдена, если NPC рядом с ней или уже миновал её по направлению к следующей.
function Route.advance(points: { Point }, index: number, x: number, z: number, reach: number): number?
	local i = index
	while i <= #points do
		local p = points[i]
		local passed = flat(x, z, p.x, p.z) <= reach
		local after = points[i + 1]
		if not passed and after and flat(x, z, p.x, p.z) <= reach * 2 then
			passed = (x - p.x) * (after.x - p.x) + (z - p.z) * (after.z - p.z) > 0
		end
		if not passed then
			return i
		end
		i += 1
	end
	return nil
end

-- Маршрут ещё годится, пока цель не ушла далеко от точки, к которой он построен.
function Route.valid(goalX: number, goalZ: number, x: number, z: number, tolerance: number): boolean
	return flat(goalX, goalZ, x, z) <= tolerance
end

-- Отрезок пути обходит круг (костёр) стороной. Если начало уже внутри, важно лишь выйти наружу.
function Route.avoids(ax: number, az: number, bx: number, bz: number, cx: number, cz: number, radius: number): boolean
	if flat(bx, bz, cx, cz) < radius then
		return false
	end
	if flat(ax, az, cx, cz) < radius then
		return true
	end
	local dx, dz = bx - ax, bz - az
	local length = dx * dx + dz * dz
	local t = if length > 0 then math.clamp(((cx - ax) * dx + (cz - az) * dz) / length, 0, 1) else 0
	return flat(ax + dx * t, az + dz * t, cx, cz) >= radius
end

return Route
