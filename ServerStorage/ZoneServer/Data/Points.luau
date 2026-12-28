--!strict
-- Точки, за которые воюют группировки. Гарнизон точки — маркеры Zone_NpcSpawn не дальше Radius от неё.
-- Блокпост у моста и автопарк сюда не входят: их зачищает только игрок.

export type PointDef = {
	id: string,
	name: string,
	region: string,
	x: number,
	y: number,
	z: number,
	owner: string, -- кто держит точку в начале игры
}

local defs: { PointDef } = {
	{
		id = "point_scrap",
		name = "Свалка",
		region = "vehicle_graveyard",
		x = 335,
		y = 15,
		z = -312,
		owner = "Scavengers",
	},
	{
		id = "point_factory",
		name = "Завод",
		region = "abandoned_factory",
		x = 428,
		y = 18,
		z = -626,
		owner = "Scavengers",
	},
	{
		id = "point_industrial",
		name = "Промзона",
		region = "industrial_corridor",
		x = -112,
		y = 17,
		z = -524,
		owner = "Scavengers",
	},
	{
		id = "point_forest",
		name = "Мёртвый лес",
		region = "dead_forest",
		x = -126,
		y = 15,
		z = -750,
		owner = "Bulwark",
	},
	{ id = "point_zaton", name = "Затон", region = "zaton", x = 325, y = 9, z = -1387, owner = "Drifters" },
	{
		id = "point_institute",
		name = "НИИ «Колос»",
		region = "research_institute",
		x = -440,
		y = 17,
		z = -300,
		owner = "Garrison",
	},
}

local Points = {}

function Points.all(): { PointDef }
	return defs
end

function Points.get(id: string): PointDef?
	for _, def in defs do
		if def.id == id then
			return def
		end
	end
	return nil
end

-- Кого группировка оставляет на захваченной точке. Нет в списке — точек не занимает.
local troops: { [string]: string } = {
	Drifters = "veteran_drifter",
	Scavengers = "bandit_raider",
	Garrison = "military_patrol",
	Bulwark = "veteran_drifter",
	Freedom = "veteran_drifter",
	Choir = "military_patrol",
}

function Points.troop(faction: string): string?
	return troops[faction]
end

return Points
