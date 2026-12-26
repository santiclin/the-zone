--!strict
-- Выбор укрытия от выброса. Чистая логика.

export type Place = { x: number, y: number, z: number }

local Shelter = {}

-- Индексы укрытий в пределах range, от ближнего к дальнему. Укрытия дальше maxHeight
-- по высоте (подземелья, куда ведёт только портал) не подходят.
function Shelter.ranked(
	places: { Place },
	x: number,
	y: number,
	z: number,
	range: number,
	maxHeight: number
): { number }
	local distance: { [number]: number } = {}
	local out: { number } = {}
	for i, p in places do
		local d = math.sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2)
		if d <= range and math.abs(p.y - y) <= maxHeight then
			distance[i] = d
			table.insert(out, i)
		end
	end
	table.sort(out, function(a, b)
		return distance[a] < distance[b]
	end)
	return out
end

return Shelter
