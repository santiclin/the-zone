--!strict
-- Описания оружия от первого лица. Только данные: сборка и анимация в WeaponController.
-- Обычный вид собирается из сеток WorldAssets.ViewWeapons; parts нужны, если сеток в месте нет.
-- Оси: -Z вперёд по стволу, +Y вверх. Начало координат — центр ствольной коробки.
-- sight — высота прицельной линии: при прицеливании она проходит через центр экрана.
export type Group = "body" | "mag" | "bolt" | "barrel"
export type Piece = { g: Group, m: string, s: Vector3, p: Vector3, tube: boolean?, tilt: number? }
export type Spec = {
	parts: { Piece },
	sight: number,
	muzzle: Vector3, -- дульный срез: вспышка и насадки
	rail: Vector3?, -- место прицела-модификации
	mag: Vector3?, -- место барабана-модификации
	right: Vector3, -- кисть на рукояти
	left: Vector3?, -- кисть на цевье; нет у ножа
	hinge: Vector3?, -- ось перелома стволов
	magMove: Vector3, -- куда уходит магазин при перезарядке
	boltMove: number, -- ход затвора назад
	kick: number, -- сила отдачи на экране
	reach: number, -- насколько дальше от камеры держать оружие
	pitch: number, -- скорость воспроизведения звука выстрела
	melee: boolean?,
}

local v = Vector3.new
local function box(g: Group, m: string, s: Vector3, p: Vector3, tilt: number?): Piece
	return { g = g, m = m, s = s, p = p, tilt = tilt }
end
-- Труба вдоль ствола: диаметр и длина.
local function tube(g: Group, m: string, d: number, length: number, p: Vector3): Piece
	return { g = g, m = m, s = v(length, d, d), p = p, tube = true }
end

local specs: { [string]: Spec } = {}

specs.knife_field = {
	parts = {
		box("body", "wood", v(0.1, 0.13, 0.4), v(0, 0, 0.06)),
		box("body", "steel", v(0.11, 0.14, 0.05), v(0, 0, 0.28)),
		box("body", "steel", v(0.09, 0.24, 0.05), v(0, 0, -0.16)),
		box("body", "blade", v(0.03, 0.15, 0.6), v(0, 0.01, -0.48)),
		box("body", "dark", v(0.034, 0.03, 0.46), v(0, 0.05, -0.43)),
		box("body", "blade", v(0.03, 0.1, 0.16), v(0, 0, -0.8), 18),
	},
	sight = 0.1,
	muzzle = v(0, 0, -0.88),
	right = v(0, -0.02, 0.1),
	magMove = Vector3.zero,
	boltMove = 0,
	kick = 1,
	reach = 0.25,
	pitch = 1,
	melee = true,
}

specs.pistol_vektor = {
	parts = {
		box("body", "dark", v(0.13, 0.1, 0.62), v(0, -0.03, -0.02)),
		box("body", "wood", v(0.15, 0.4, 0.2), v(0, -0.25, 0.22), 14),
		box("body", "dark", v(0.03, 0.03, 0.2), v(0, -0.18, 0.02)),
		box("body", "dark", v(0.03, 0.12, 0.03), v(0, -0.12, -0.08)),
		tube("body", "dark", 0.07, 0.1, v(0, 0.08, -0.4)),
		box("bolt", "steel", v(0.15, 0.15, 0.74), v(0, 0.09, 0)),
		box("bolt", "dark", v(0.154, 0.1, 0.12), v(0, 0.09, 0.27)),
		box("bolt", "dark", v(0.025, 0.045, 0.04), v(0, 0.1875, -0.32)),
		box("bolt", "dark", v(0.035, 0.045, 0.04), v(-0.042, 0.1875, 0.31)),
		box("bolt", "dark", v(0.035, 0.045, 0.04), v(0.042, 0.1875, 0.31)),
		box("mag", "dark", v(0.1, 0.36, 0.15), v(0, -0.28, 0.23), 14),
	},
	sight = 0.21,
	muzzle = v(0, 0.08, -0.45),
	right = v(0, -0.25, 0.24),
	left = v(-0.06, -0.3, 0.16),
	magMove = v(0, -0.75, 0.12),
	boltMove = 0.17,
	kick = 1.15,
	reach = 0.5,
	pitch = 1.25,
}

specs.smg_kestrel = {
	parts = {
		box("body", "steel", v(0.19, 0.22, 0.86), v(0, 0, 0)),
		box("body", "dark", v(0.15, 0.05, 0.8), v(0, 0.13, 0)),
		box("body", "dark", v(0.13, 0.36, 0.17), v(0, -0.26, 0.3), 16),
		box("body", "dark", v(0.17, 0.15, 0.34), v(0, -0.02, -0.58)),
		box("body", "dark", v(0.1, 0.26, 0.12), v(0, -0.2, -0.6)),
		tube("body", "dark", 0.09, 0.26, v(0, 0.03, -0.86)),
		tube("body", "steel", 0.12, 0.07, v(0, 0.03, -0.96)),
		box("body", "dark", v(0.03, 0.13, 0.04), v(0, 0.185, -0.7)),
		box("body", "dark", v(0.035, 0.06, 0.05), v(-0.055, 0.18, 0.3)),
		box("body", "dark", v(0.035, 0.06, 0.05), v(0.055, 0.18, 0.3)),
		box("body", "steel", v(0.03, 0.03, 0.5), v(-0.09, -0.02, 0.62)),
		box("body", "steel", v(0.03, 0.03, 0.5), v(0.09, -0.02, 0.62)),
		box("bolt", "blade", v(0.12, 0.05, 0.07), v(0.13, 0.05, -0.2)),
		box("mag", "dark", v(0.11, 0.52, 0.16), v(0, -0.34, -0.12)),
	},
	sight = 0.275,
	muzzle = v(0, 0.03, -0.9),
	rail = v(0, 0.155, 0.05),
	mag = v(0, -0.28, -0.12),
	right = v(0, -0.26, 0.32),
	left = v(0, -0.22, -0.6),
	magMove = v(0, -0.8, 0),
	boltMove = 0.2,
	kick = 0.55,
	reach = 0.3,
	pitch = 1.12,
}

specs.shotgun_hound = {
	parts = {
		box("body", "steel", v(0.24, 0.26, 0.4), v(0, -0.02, 0.05)),
		box("body", "wood", v(0.17, 0.24, 0.52), v(0, -0.15, 0.42), 24),
		box("body", "dark", v(0.03, 0.03, 0.24), v(0, -0.23, 0.08)),
		box("body", "dark", v(0.03, 0.1, 0.03), v(0, -0.19, -0.04)),
		box("body", "blade", v(0.04, 0.05, 0.1), v(0, 0.13, 0.2), -20),
		tube("barrel", "dark", 0.15, 1.3, v(-0.078, 0.05, -0.8)),
		tube("barrel", "dark", 0.15, 1.3, v(0.078, 0.05, -0.8)),
		box("barrel", "steel", v(0.05, 0.025, 1.28), v(0, 0.125, -0.8)),
		box("barrel", "wood", v(0.24, 0.15, 0.62), v(0, -0.06, -0.56)),
		box("barrel", "blade", v(0.03, 0.04, 0.03), v(0, 0.155, -1.41)),
		tube("mag", "brass", 0.11, 0.2, v(-0.078, 0.05, -0.28)),
		tube("mag", "brass", 0.11, 0.2, v(0.078, 0.05, -0.28)),
	},
	sight = 0.175,
	muzzle = v(0, 0.05, -1.45),
	right = v(0, -0.16, 0.4),
	left = v(0, -0.13, -0.58),
	hinge = v(0, -0.12, -0.16),
	magMove = v(0, 0.12, 0.55),
	boltMove = 0,
	kick = 2.1,
	reach = 0.25,
	pitch = 0.72,
}

specs.rifle_kvr = {
	parts = {
		box("body", "steel", v(0.23, 0.26, 1.05), Vector3.zero),
		box("body", "dark", v(0.19, 0.07, 0.87), v(0, 0.15, 0)),
		box("body", "wood", v(0.24, 0.2, 0.7), v(0, -0.02, -0.87)),
		box("body", "wood", v(0.17, 0.1, 0.56), v(0, 0.13, -0.82)),
		box("body", "dark", v(0.13, 0.38, 0.19), v(0, -0.3, 0.38), 16),
		box("body", "dark", v(0.03, 0.03, 0.24), v(0, -0.22, 0.16)),
		box("body", "wood", v(0.15, 0.22, 0.4), v(0, -0.05, 0.7), 6),
		tube("body", "dark", 0.1, 0.78, v(0, 0.02, -1.58)),
		tube("body", "steel", 0.14, 0.16, v(0, 0.02, -1.94)),
		box("body", "steel", v(0.035, 0.22, 0.05), v(0, 0.15, -1.77)),
		box("body", "dark", v(0.04, 0.07, 0.07), v(-0.063, 0.215, -0.35)),
		box("body", "dark", v(0.04, 0.07, 0.07), v(0.063, 0.215, -0.35)),
		box("bolt", "blade", v(0.13, 0.06, 0.09), v(0.16, 0.04, -0.23)),
		box("mag", "dark", v(0.17, 0.32, 0.28), v(0, -0.26, -0.24), -6),
		box("mag", "dark", v(0.165, 0.32, 0.27), v(0, -0.51, -0.31), -20),
	},
	sight = 0.26,
	muzzle = v(0, 0.02, -2.02),
	rail = v(0, 0.185, 0.05),
	mag = v(0, -0.32, -0.26),
	right = v(0, -0.3, 0.4),
	left = v(0, -0.16, -0.85),
	magMove = v(0, -0.85, -0.05),
	boltMove = 0.24,
	kick = 0.8,
	reach = 0.35,
	pitch = 1,
}

specs.dmr_lance = {
	parts = {
		box("body", "steel", v(0.22, 0.27, 1.2), Vector3.zero),
		box("body", "dark", v(0.18, 0.06, 1), v(0, 0.155, 0)),
		box("body", "wood", v(0.22, 0.22, 0.95), v(0, 0, -1.05)),
		box("body", "dark", v(0.224, 0.05, 0.6), v(0, 0.04, -1.05)),
		box("body", "wood", v(0.14, 0.36, 0.2), v(0, -0.28, 0.42), 18),
		box("body", "dark", v(0.03, 0.03, 0.24), v(0, -0.22, 0.2)),
		box("body", "wood", v(0.15, 0.24, 0.42), v(0, -0.06, 0.78), 6),
		tube("body", "dark", 0.09, 1.25, v(0, 0.03, -2.1)),
		tube("body", "steel", 0.12, 0.26, v(0, 0.03, -2.62)),
		box("body", "steel", v(0.03, 0.22, 0.05), v(0, 0.17, -2.4)),
		box("body", "dark", v(0.035, 0.07, 0.06), v(-0.055, 0.235, -0.42)),
		box("body", "dark", v(0.035, 0.07, 0.06), v(0.055, 0.235, -0.42)),
		box("bolt", "blade", v(0.13, 0.06, 0.1), v(0.15, 0.05, -0.2)),
		box("mag", "steel", v(0.16, 0.34, 0.34), v(0, -0.27, -0.2), -5),
	},
	sight = 0.28,
	muzzle = v(0, 0.03, -2.76),
	rail = v(0, 0.185, 0.05),
	right = v(0, -0.28, 0.44),
	left = v(0, -0.15, -0.98),
	magMove = v(0, -0.8, 0),
	boltMove = 0.26,
	kick = 1.5,
	reach = 0.4,
	pitch = 0.85,
}

-- Модификации. Точка отсчёта: muzzle, rail или mag оружия. aim — высота оптической оси над rail.
export type Fitting = { slot: string, parts: { Piece }, aim: number?, length: number?, quiet: boolean? }
local fittings: { [string]: Fitting } = {
	mod_damper = {
		slot = "Muzzle",
		parts = {
			tube("body", "dark", 0.17, 0.62, v(0, 0, -0.29)),
			tube("body", "cloth", 0.18, 0.34, v(0, 0, -0.27)),
		},
		length = 0.6,
		quiet = true,
	},
	mod_choke = {
		slot = "Muzzle",
		parts = {
			tube("barrel", "steel", 0.17, 0.2, v(-0.078, 0, -0.08)),
			tube("barrel", "steel", 0.17, 0.2, v(0.078, 0, -0.08)),
		},
		length = 0.18,
	},
	mod_sight = {
		slot = "Sight",
		parts = {
			box("body", "dark", v(0.13, 0.05, 0.3), v(0, 0.02, 0)),
			box("body", "dark", v(0.022, 0.2, 0.08), v(-0.1, 0.14, -0.05)),
			box("body", "dark", v(0.022, 0.2, 0.08), v(0.1, 0.14, -0.05)),
			box("body", "dark", v(0.222, 0.022, 0.08), v(0, 0.24, -0.05)),
			box("body", "glass", v(0.18, 0.18, 0.01), v(0, 0.14, -0.05)),
			box("body", "mark", v(0.005, 0.028, 0.005), v(0, 0.13, -0.06)),
			box("body", "mark", v(0.04, 0.005, 0.005), v(0, 0.145, -0.06)),
		},
		aim = 0.145,
	},
	mod_drum = {
		slot = "Magazine",
		parts = {
			box("mag", "dark", v(0.13, 0.26, 0.2), Vector3.zero),
			tube("mag", "steel", 0.46, 0.2, v(0, -0.26, 0)),
			tube("mag", "dark", 0.3, 0.22, v(0, -0.26, 0)),
		},
	},
}

return { specs = specs, fittings = fittings }
