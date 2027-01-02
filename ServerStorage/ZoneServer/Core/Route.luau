--!strict
-- Следование по маршруту: какую точку держать целью. Чистая логика, высота не учитывается.

export type Point = { x: number, z: number, jump: boolean, rise: number? }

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

-- Высота прыжка под препятствие. Вниз и через порог зверь перемахивает низко, а не взлетает выше машины.
-- full — невысокий прыжок уже не помог.
Route.Leap = { Drop = 2, Low = 4, Spare = 1.5, Full = 7.5 }

function Route.leap(rise: number?, full: boolean?): number
	local L = Route.Leap
	if full then
		return L.Full
	elseif rise and rise < -L.Spare then
		return L.Drop
	end
	return math.clamp((rise or 0) + L.Spare, L.Low, L.Full)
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

export type Circle = { x: number, z: number, radius: number }

local function crossing(ax: number, az: number, bx: number, bz: number, circles: { Circle }): Circle?
	local best: Circle? = nil
	local near = math.huge
	for _, c in circles do
		local d = flat(ax, az, c.x, c.z)
		if d < near and not Route.avoids(ax, az, bx, bz, c.x, c.z, c.radius) then
			best, near = c, d
		end
	end
	return best
end

-- Куда шагнуть, чтобы обойти аномалии по дороге из a в b. nil — путь свободен.
-- Стоящего внутри круга выводит наружу. К цели внутри круга ведёт только до его края.
-- Третье значение — выбранная сторона обхода; её возвращают в keep, чтобы NPC не передумывал на полпути.
function Route.skirt(
	ax: number,
	az: number,
	bx: number,
	bz: number,
	circles: { Circle },
	keep: number?
): (number?, number?, number?)
	for _, c in circles do
		local d = flat(ax, az, c.x, c.z)
		if d < c.radius then
			local ux, uz = 1, 0
			if d > 0.1 then
				ux, uz = (ax - c.x) / d, (az - c.z) / d
			end
			return c.x + ux * (c.radius + 2), c.z + uz * (c.radius + 2), keep
		end
	end
	for _, c in circles do
		if flat(bx, bz, c.x, c.z) < c.radius then
			local d = flat(ax, az, c.x, c.z)
			local edge = c.radius + 0.5
			if d <= edge + 1 then
				return ax, az, nil -- уже у края: ближе не подходить
			end
			bx, bz = c.x + (ax - c.x) / d * edge, c.z + (az - c.z) / d * edge
			if crossing(ax, az, bx, bz, circles) == nil then
				return bx, bz, nil
			end
			break
		end
	end
	local c = crossing(ax, az, bx, bz, circles)
	if c == nil then
		return nil, nil, nil
	end
	-- По касательной к кругу чуть большего радиуса. Если за ним стоит ещё один, огибаем оба с той же стороны.
	local heading = math.atan2(bz - az, bx - ax)
	local function around(side: number): (number, number, number)
		local block: Circle? = c
		local turned, x, z = 0, bx, bz
		for _ = 1, 5 do
			local b = block
			if b == nil then
				return x, z, turned
			end
			local dx, dz = b.x - ax, b.z - az
			local d = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
			local wide = b.radius + 1
			local angle = math.atan2(dz, dx) + math.asin(math.min(1, wide / d)) * side
			local step = math.max(4, math.sqrt(math.max(0, d * d - wide * wide)) + 1)
			x, z = ax + math.cos(angle) * step, az + math.sin(angle) * step
			-- поворот от направления на цель, всегда в сторону обхода
			turned = math.max(turned, ((angle - heading) * side + math.pi) % (2 * math.pi) - math.pi)
			block = crossing(ax, az, x, z, circles)
		end
		return x, z, turned + math.pi -- так не пройти
	end
	local lx, lz, left = around(1)
	local rx, rz, right = around(-1)
	if keep == 1 then
		left -= math.pi * 0.75
	elseif keep == -1 then
		right -= math.pi * 0.75
	end
	if left <= right then
		return lx, lz, 1
	end
	return rx, rz, -1
end

return Route
