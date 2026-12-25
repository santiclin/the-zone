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
}

local Regions = {}

local defs: { [string]: RegionDef } = {}

local function add(r: RegionDef)
	defs[r.id] = r
end

add({ id = "drifters_camp", name = "Лагерь бродяг", x = 0, y = 12, z = 0, tier = 0, safe = true, links = { "railway_station", "swamps" } })
add({ id = "railway_station", name = "Железнодорожная станция", x = 0, y = 16, z = -340, tier = 1, links = { "drifters_camp", "swamps", "vehicle_graveyard", "dead_forest", "industrial_corridor", "research_institute" } })
add({ id = "swamps", name = "Болота", x = -380, y = 6, z = -80, tier = 1, links = { "drifters_camp", "railway_station", "military_base", "research_institute" } })
add({ id = "vehicle_graveyard", name = "Свалка техники", x = 360, y = 14, z = -260, tier = 2, links = { "railway_station", "abandoned_factory" } })
add({ id = "abandoned_factory", name = "Заброшенный завод", x = 440, y = 16, z = -640, tier = 2, links = { "vehicle_graveyard", "residential_district", "crossroads_hub" } })
add({ id = "military_base", name = "Заброшенная военная база", x = -460, y = 22, z = -560, tier = 3, links = { "swamps", "dead_forest", "research_institute", "radar" } })
add({ id = "dead_forest", name = "Мёртвый лес", x = -140, y = 20, z = -760, tier = 3, links = { "railway_station", "military_base", "residential_district", "industrial_corridor", "radar" } })
add({ id = "residential_district", name = "Припять", x = 220, y = 20, z = -1020, tier = 4, links = { "abandoned_factory", "dead_forest", "central_zone", "zaton" } })
add({ id = "central_zone", name = "ЧАЭС", x = 0, y = 28, z = -1380, tier = 5, links = { "residential_district", "radar" } })
add({ id = "radar", name = "Радар", x = -480, y = 24, z = -1160, tier = 4, links = { "military_base", "dead_forest", "central_zone" } })
add({ id = "zaton", name = "Затон", x = 316, y = 11, z = -1370, tier = 3, links = { "residential_district" } })
add({ id = "research_institute", name = "НИИ «Колос»", x = -440, y = 20, z = -320, tier = 3, links = { "railway_station", "swamps", "military_base" } })
add({ id = "industrial_corridor", name = "Промзона", x = -140, y = 17, z = -540, tier = 2, links = { "railway_station", "dead_forest", "crossroads_hub" } })
add({ id = "crossroads_hub", name = "Привал «Перекрёсток»", x = 140, y = 18, z = -640, tier = 1, safe = true, links = { "industrial_corridor", "abandoned_factory" } })
-- Подземные регионы намеренно отсутствуют: туда ведёт только портал, пешком отряды не проходят.

function Regions.get(id: string): RegionDef?
	return defs[id]
end

function Regions.all(): { [string]: RegionDef }
	return defs
end

return Regions
