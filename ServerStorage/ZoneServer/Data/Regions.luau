--!strict
-- Граф регионов The Zone для фоновой симуляции. Координаты — docs/world-design.md §2.
-- Сервис симуляции берёт только те регионы, для которых на карте есть Zone_RegionVolume.

export type RegionDef = {
	id: string,
	name: string,
	x: number,
	y: number,
	z: number,
	tier: number, -- 0..5
	links: { string },
	safe: boolean?, -- сюда не заходят мутанты и враждебные отряды
	keeper: string?, -- чей это лагерь: враги хозяина обходят его стороной
	via: { [string]: { { number } } }?, -- точки (x, z) по пути к соседу, если прямая упирается в насыпь или забор
}

local Regions = {}

local defs: { [string]: RegionDef } = {}

local function add(r: RegionDef)
	defs[r.id] = r
end

-- Железнодорожная насыпь перегораживает карту. Отряды ходят под мостом (0, -340); игрок может пройти и в обход:
-- промоина (-335, -234), старый тоннель (-58, -340), водопропускная труба (480, -438). См. scripts/studio/rail_gaps.luau.
-- Южнее неё лагерь, болота и свалка, остальное севернее.
local GATE = { { 0, -290 }, { 0, -390 } }
local NORTH = {
	dead_forest = GATE,
	industrial_corridor = GATE,
	research_institute = { GATE[1], GATE[2], { -220, -392 } },
}

add({
	id = "drifters_camp",
	name = "Лагерь бродяг",
	x = 0,
	y = 12,
	z = 0,
	tier = 0,
	safe = true,
	links = { "railway_station", "swamps", "vehicle_graveyard" },
})
add({
	id = "railway_station",
	name = "Железнодорожная станция",
	x = -30,
	y = 16,
	z = -250,
	tier = 1,
	via = NORTH,
	links = {
		"drifters_camp",
		"swamps",
		"vehicle_graveyard",
		"dead_forest",
		"industrial_corridor",
		"research_institute",
	},
})
add({
	id = "swamps",
	name = "Болота",
	x = -380,
	y = 6,
	z = -80,
	tier = 1,
	links = { "drifters_camp", "railway_station", "yantar" },
})
add({
	id = "yantar",
	name = "Янтарь",
	x = -590,
	y = 13,
	z = 200,
	tier = 2,
	links = { "swamps" },
})
add({
	id = "vehicle_graveyard",
	name = "Свалка",
	x = 360,
	y = 14,
	z = -260,
	tier = 2,
	links = { "railway_station", "drifters_camp" },
})
add({
	id = "abandoned_factory",
	name = "Заброшенный завод",
	x = 440,
	y = 16,
	z = -640,
	tier = 2,
	links = { "residential_district", "crossroads_hub", "dark_valley", "freedom_camp" },
})
add({
	id = "military_base",
	name = "Заброшенная военная база",
	x = -460,
	y = 22,
	z = -560,
	tier = 3,
	links = { "dead_forest", "research_institute", "radar", "bloodsucker_village" },
})
add({
	id = "dead_forest",
	name = "Мёртвый лес",
	x = -140,
	y = 20,
	z = -760,
	tier = 3,
	links = { "railway_station", "military_base", "residential_district", "industrial_corridor", "radar" },
})
add({
	id = "residential_district",
	name = "Припять",
	x = 220,
	y = 20,
	z = -1020,
	tier = 4,
	links = { "abandoned_factory", "dead_forest", "central_zone", "zaton" },
})
add({
	id = "central_zone",
	name = "ЧАЭС",
	x = 0,
	y = 28,
	z = -1380,
	tier = 5,
	links = { "residential_district", "radar" },
})
add({
	id = "radar",
	name = "Радар",
	x = -480,
	y = 24,
	z = -1160,
	tier = 4,
	links = { "military_base", "dead_forest", "central_zone", "bloodsucker_village" },
})
add({
	id = "bloodsucker_village",
	name = "Деревня кровососов",
	x = -470,
	y = 12,
	z = -786,
	tier = 4,
	links = { "military_base", "radar" },
})
add({
	id = "dark_valley",
	name = "Тёмная долина",
	x = 624,
	y = 16,
	z = -634,
	tier = 3,
	links = { "abandoned_factory", "freedom_camp" },
})
add({
	id = "freedom_camp",
	name = "Лагерь «Свободы»",
	x = 520,
	y = 20,
	z = -536,
	tier = 1,
	keeper = "Freedom",
	links = { "abandoned_factory", "dark_valley" },
})
add({ id = "zaton", name = "Затон", x = 316, y = 11, z = -1370, tier = 3, links = { "residential_district" } })
add({
	id = "research_institute",
	name = "НИИ «Колос»",
	x = -440,
	y = 20,
	z = -320,
	tier = 3,
	links = { "railway_station", "military_base", "agroprom_works" },
})
add({
	id = "agroprom_works",
	name = "Завод «Агропром»",
	x = -600,
	y = 19,
	z = -334,
	tier = 2,
	links = { "research_institute" },
})
add({
	id = "industrial_corridor",
	name = "Промзона",
	x = -140,
	y = 17,
	z = -540,
	tier = 2,
	links = { "railway_station", "dead_forest", "crossroads_hub" },
})
add({
	id = "crossroads_hub",
	name = "Привал «Перекрёсток»",
	x = 140,
	y = 18,
	z = -640,
	tier = 1,
	safe = true,
	keeper = "Bulwark",
	-- на восток прямая упирается в забор привала: выходят южными воротами
	via = { abandoned_factory = { { 150, -712 }, { 236, -712 }, { 300, -686 } } },
	links = { "industrial_corridor", "abandoned_factory" },
})
-- Подземные регионы намеренно отсутствуют: туда ведёт только портал, пешком отряды не проходят.

function Regions.get(id: string): RegionDef?
	return defs[id]
end

-- Ломаная {x, y, z} от региона a к соседу b.
function Regions.path(a: RegionDef, b: RegionDef): { { number } }
	local out = { { a.x, a.y, a.z } }
	local there, back = a.via and a.via[b.id], b.via and b.via[a.id]
	if there then
		for _, p in there do
			table.insert(out, { p[1], a.y, p[2] })
		end
	elseif back then
		for i = #back, 1, -1 do
			table.insert(out, { back[i][1], b.y, back[i][2] })
		end
	end
	table.insert(out, { b.x, b.y, b.z })
	return out
end

-- Дорога между соседями идёт под мостом, через блокпост.
function Regions.throughGate(a: RegionDef, b: RegionDef): boolean
	local road = (a.via and a.via[b.id]) or (b.via and b.via[a.id])
	return road ~= nil and road[1] == GATE[1]
end

function Regions.all(): { [string]: RegionDef }
	return defs
end

return Regions
