--!strict
-- Движения оружия от первого лица: ключевые кадры и их чтение. Время каждого набора от 0 до 1.
-- Кадр оружия, магазина и затвора: { время, x, y, z, тангаж, рысканье, крен }, studs и градусы.
-- left: за что левая рука держится к этому времени: grip, mag, bolt, cover или pouch (подсумок ниже экрана).

export type Keys = { { number } }
export type Stops = { { t: number, at: string } }
export type Clip = {
	gun: Keys,
	mag: Keys?,
	bolt: Keys?, -- { время, доля хода }
	barrel: Keys?, -- { время, доля перелома }
	cover: Keys?, -- { время, насколько открыта крышка приёмника }
	drum: Keys?, -- { время, на сколько камор повёрнут барабан }
	left: Stops?,
	sounds: Stops?,
}

local ViewClips = {}

-- Плавная кривая через все кадры без выбросов: в остановках скорость нулевая.
function ViewClips.sample(keys: Keys, t: number, out: { number }): { number }
	local count = #keys
	local width = #keys[1] - 1
	if t <= keys[1][1] or count == 1 then
		return table.move(keys[1], 2, width + 1, 1, out)
	elseif t >= keys[count][1] then
		return table.move(keys[count], 2, width + 1, 1, out)
	end
	local i = 1
	while keys[i + 1][1] < t do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local before, after = keys[i - 1], keys[i + 2]
	local h = b[1] - a[1]
	local s = (t - a[1]) / h
	for c = 2, width + 1 do
		local slope = (b[c] - a[c]) / h
		local function tangent(other: { number }?, near: { number }): number
			if not other then
				return 0
			end
			local d = (near[c] - other[c]) / (near[1] - other[1])
			return if d * slope <= 0 then 0 else 2 * d * slope / (d + slope)
		end
		local m0, m1 = tangent(before, a) * h, tangent(after, b) * h
		local s2, s3 = s * s, s * s * s
		out[c - 1] = (2 * s3 - 3 * s2 + 1) * a[c] + (s3 - 2 * s2 + s) * m0 + (3 * s2 - 2 * s3) * b[c] + (s3 - s2) * m1
	end
	return out
end

-- Между какими хватами рука сейчас и насколько прошла путь.
function ViewClips.stop(stops: Stops, t: number): (string, string, number)
	local count = #stops
	if t <= stops[1].t then
		return stops[1].at, stops[1].at, 0
	end
	for i = 1, count - 1 do
		local a, b = stops[i], stops[i + 1]
		if t < b.t then
			local s = (t - a.t) / (b.t - a.t)
			return a.at, b.at, s * s * (3 - 2 * s)
		end
	end
	return stops[count].at, stops[count].at, 0
end

local REST = { 1, 0, 0, 0, 0, 0, 0 }
local START = { 0, 0, 0, 0, 0, 0, 0 }

-- Магазин в стороне от рукояти: автомат, пистолет-пулемёт, винтовка.
-- Полная перезарядка добавляет затвор, поэтому замена магазина в ней идёт быстрее.
local function long(empty: boolean): Clip
	local k = if empty then 0.72 else 1
	local clip: Clip = {
		gun = {
			START,
			{ 0.12 * k, -0.1, 0.1, 0.06, 13, 8, -20 },
			{ 0.24 * k, -0.1, 0.12, 0.06, 15, 9, -25 },
			{ 0.3 * k, -0.1, 0.07, 0.04, 10, 9, -22 },
			{ 0.48 * k, -0.08, 0.1, 0.06, 14, 7, -27 },
			{ 0.68 * k, -0.09, 0.09, 0.06, 13, 8, -24 },
			{ 0.73 * k, -0.09, 0.17, 0.05, 17, 8, -21 },
			{ 0.8 * k, -0.08, 0.1, 0.05, 12, 7, -18 },
		},
		mag = {
			START,
			{ 0.22 * k, 0, 0, 0, 0, 0, 0 },
			{ 0.28 * k, 0, -0.07, -0.03, 16, 0, 0 },
			{ 0.42 * k, -0.35, -1.5, 0.35, 48, 0, 14 },
			{ 0.48 * k, -0.35, -1.5, 0.35, 48, 0, 14 },
			{ 0.63 * k, -0.04, -0.28, -0.08, 24, 0, 4 },
			{ 0.69 * k, 0, -0.07, -0.03, 14, 0, 0 },
			{ 0.73 * k, 0, 0, 0, 0, 0, 0 },
			REST,
		},
		left = { { t = 0, at = "grip" }, { t = 0.03, at = "grip" }, { t = 0.17 * k, at = "mag" }, { t = 0.77 * k, at = "mag" } },
		sounds = { { t = 0.24 * k, at = "magOut" }, { t = 0.71 * k, at = "magIn" } },
	}
	local left, sounds = clip.left :: Stops, clip.sounds :: Stops
	if empty then
		table.insert(clip.gun, { 0.7, -0.1, 0.06, 0.05, 9, 12, 16 })
		table.insert(clip.gun, { 0.78, -0.1, 0.06, 0.13, 11, 12, 20 })
		table.insert(clip.gun, { 0.83, -0.08, 0.05, 0.0, 6, 9, 15 })
		clip.bolt = { { 0, 0 }, { 0.7, 0 }, { 0.785, 1 }, { 0.8, 1 }, { 0.825, 0 }, { 1, 0 } }
		table.insert(left, { t = 0.69, at = "bolt" })
		table.insert(left, { t = 0.8, at = "bolt" })
		table.insert(sounds, { t = 0.74, at = "rack" })
	end
	table.insert(clip.gun, REST)
	table.insert(left, { t = 0.97, at = "grip" })
	return clip
end

-- Магазин в рукояти: старый падает сам, левая рука приносит новый и возвращается туда, где была:
-- под рукоять, если пистолет держат двумя руками (both), или вниз.
local function pistol(empty: boolean, both: boolean): Clip
	local home = if both then "grip" else "pouch"
	local k = if empty then 0.78 else 1
	local clip: Clip = {
		gun = {
			START,
			{ 0.12 * k, -0.12, 0.2, -0.06, 16, 10, -22 },
			{ 0.2 * k, -0.14, 0.32, -0.1, 20, 12, -28 },
			{ 0.55 * k, -0.14, 0.31, -0.1, 17, 12, -30 },
			{ 0.66 * k, -0.14, 0.38, -0.08, 23, 12, -27 },
			{ 0.76 * k, -0.1, 0.2, -0.04, 12, 8, -16 },
		},
		mag = {
			START,
			{ 0.13 * k, 0, 0, 0, 0, 0, 0 },
			{ 0.3 * k, 0.02, -1.5, 0.3, 0, 0, 10 },
			{ 0.34 * k, -0.3, -1.5, 0.35, 0, 0, 0 },
			{ 0.52 * k, -0.02, -0.55, 0.1, 0, 0, 0 },
			{ 0.58 * k, 0, -0.36, 0.055, 0, 0, 0 },
			{ 0.66 * k, 0, 0, 0, 0, 0, 0 },
			REST,
		},
		left = { { t = 0, at = home }, { t = 0.04, at = home }, { t = 0.22 * k, at = "pouch" }, { t = 0.26 * k, at = "pouch" }, { t = 0.36 * k, at = "mag" }, { t = 0.7 * k, at = "mag" } },
		sounds = { { t = 0.14 * k, at = "magOut" }, { t = 0.64 * k, at = "magIn" } },
	}
	local left, sounds = clip.left :: Stops, clip.sounds :: Stops
	if empty then
		table.insert(clip.gun, { 0.7, -0.1, -0.06, -0.3, 8, 14, 8 })
		table.insert(clip.gun, { 0.78, -0.1, -0.05, -0.24, 10, 14, 10 })
		table.insert(clip.gun, { 0.83, -0.07, -0.03, -0.24, 3, 9, 6 })
		clip.bolt = { { 0, 1 }, { 0.72, 1 }, { 0.78, 1.15 }, { 0.795, 1.15 }, { 0.82, 0 }, { 1, 0 } }
		table.insert(left, { t = 0.69, at = "bolt" })
		table.insert(left, { t = 0.8, at = "bolt" })
		table.insert(sounds, { t = 0.8, at = "slide" })
	end
	table.insert(clip.gun, REST)
	table.insert(left, { t = 0.97, at = home })
	return clip
end

-- Двустволка: переломить, гильзы вылетают назад, два новых патрона, захлопнуть.
local double: Clip = {
	gun = {
		START,
		{ 0.08, -0.03, -0.03, 0.02, 3, 4, -5 },
		{ 0.2, -0.2, 0.1, -0.34, 19, 15, -13 },
		{ 0.3, -0.2, 0.08, -0.36, 16, 15, -12 },
		{ 0.56, -0.2, 0.07, -0.36, 15, 14, -14 },
		{ 0.62, -0.2, 0.05, -0.38, 12, 14, -13 },
		{ 0.75, -0.16, 0.06, -0.26, 15, 13, -11 },
		{ 0.84, -0.05, 0.1, 0.03, 9, 7, -4 },
		{ 0.89, -0.03, -0.03, 0.02, -2, 4, -2 },
		REST,
	},
	barrel = { { 0, 0 }, { 0.09, 0 }, { 0.19, 1.08 }, { 0.24, 1 }, { 0.74, 1 }, { 0.845, 0 }, { 1, 0 } },
	mag = {
		START,
		{ 0.17, 0, 0, 0, 0, 0, 0 },
		{ 0.22, 0.02, 0.08, 0.5, 20, 0, 0 },
		{ 0.29, 0.3, -0.2, 1.6, 120, 0, 0 },
		{ 0.33, -0.3, -1.3, 0.6, 0, 0, 0 },
		{ 0.4, -0.3, -1.3, 0.6, 0, 0, 0 },
		{ 0.51, -0.01, 0.03, 0.3, -4, 0, 0 },
		{ 0.6, 0, 0, 0, 0, 0, 0 },
		REST,
	},
	left = {
		{ t = 0, at = "grip" },
		{ t = 0.23, at = "grip" },
		{ t = 0.36, at = "pouch" },
		{ t = 0.4, at = "mag" },
		{ t = 0.61, at = "mag" },
		{ t = 0.73, at = "grip" },
		{ t = 1, at = "grip" },
	},
	sounds = { { t = 0.1, at = "open" }, { t = 0.19, at = "shellsOut" }, { t = 0.5, at = "shell1" }, { t = 0.57, at = "shell2" }, { t = 0.835, at = "close" } },
}

-- Помповый дробовик: ружьё набок, рука трижды подаёт патрон снизу. С пустым магазином в конце передёргивается цевьё.
local function pump(empty: boolean): Clip
	local clip: Clip = {
		gun = { START, { 0.08, -0.08, 0.1, 0.03, 12, 9, -24 } },
		mag = { START, { 0.05, 0, 0, 0, 0, 0, 0 } },
		left = { { t = 0, at = "grip" }, { t = 0.02, at = "grip" }, { t = 0.09, at = "pouch" } },
		sounds = {},
	}
	local gun, mag, left, sounds = clip.gun, clip.mag :: Keys, clip.left :: Stops, clip.sounds :: Stops
	local first, step = 0.09, if empty then 0.235 else 0.27
	for i = 0, 2 do
		local t = first + i * step
		table.insert(mag, { t, -0.2, -1.3, 0.3, 0, 0, 0 })
		table.insert(mag, { t + step * 0.45, -0.02, -0.24, 0.2, 14, 0, 0 })
		table.insert(mag, { t + step * 0.62, 0, -0.13, 0.12, 9, 0, 0 })
		table.insert(mag, { t + step * 0.78, 0, 0, 0, 0, 0, 0 })
		table.insert(left, { t = t + step * 0.1, at = "mag" })
		table.insert(left, { t = t + step * 0.74, at = "mag" })
		if i < 2 then
			table.insert(left, { t = t + step, at = "pouch" })
			table.insert(mag, { t + step * 0.88, 0, 0, 0, 0, 0, 0 })
		end
		table.insert(gun, { t + step * 0.5, -0.1, 0.11, 0.04, 13, 9, -29 })
		table.insert(gun, { t + step * 0.72, -0.09, 0.15, 0.03, 16, 9, -26 })
		table.insert(sounds, { t = t + step * 0.6, at = "shell1" })
	end
	table.insert(mag, REST)
	if empty then
		table.insert(left, { t = 0.87, at = "grip" })
		table.insert(gun, { 0.88, -0.05, 0.05, 0.04, 7, 5, -10 })
		table.insert(gun, { 0.93, -0.04, 0.07, 0.07, 9, 5, -8 })
		clip.bolt = { { 0, 0 }, { 0.875, 0 }, { 0.915, 1 }, { 0.93, 1 }, { 0.965, 0 }, { 1, 0 } }
		table.insert(sounds, { t = 0.875, at = "pumpBack" })
		table.insert(sounds, { t = 0.935, at = "pumpFront" })
	end
	table.insert(gun, REST)
	table.insert(left, { t = 0.98, at = "grip" })
	return clip
end

-- Ленточный пулемёт: откинуть крышку, снять коробку, поставить новую с лентой, захлопнуть.
local function belt(empty: boolean): Clip
	local k = if empty then 0.84 else 1
	local clip: Clip = {
		gun = {
			START,
			{ 0.08 * k, -0.14, 0.02, 0.1, 8, 12, -8 },
			{ 0.18 * k, -0.16, -0.02, 0.12, 6, 14, -12 },
			{ 0.27 * k, -0.15, 0.06, 0.1, 13, 13, -24 },
			{ 0.36 * k, -0.15, 0.02, 0.1, 9, 13, -20 },
			{ 0.55 * k, -0.14, 0.07, 0.1, 14, 12, -26 },
			{ 0.64 * k, -0.14, 0.12, 0.09, 16, 12, -22 },
			{ 0.78 * k, -0.16, 0.0, 0.12, 6, 14, -10 },
			{ 0.84 * k, -0.15, -0.05, 0.11, 2, 13, -8 },
		},
		mag = {
			START,
			{ 0.27 * k, 0, 0, 0, 0, 0, 0 },
			{ 0.31 * k, 0.03, -0.12, 0, 0, 0, 6 },
			{ 0.42 * k, -0.4, -1.7, 0.4, 24, 0, 20 },
			{ 0.48 * k, -0.4, -1.7, 0.4, 24, 0, 20 },
			{ 0.6 * k, 0.02, -0.26, 0, 6, 0, 6 },
			{ 0.65 * k, 0, 0, 0, 0, 0, 0 },
			REST,
		},
		cover = { { 0, 0 }, { 0.12 * k, 0 }, { 0.2 * k, 1 }, { 0.76 * k, 1 }, { 0.835 * k, 0 }, { 1, 0 } },
		left = {
			{ t = 0, at = "grip" },
			{ t = 0.02, at = "grip" },
			{ t = 0.11 * k, at = "cover" },
			{ t = 0.18 * k, at = "cover" },
			{ t = 0.26 * k, at = "mag" },
			{ t = 0.67 * k, at = "mag" },
			{ t = 0.76 * k, at = "cover" },
			{ t = 0.84 * k, at = "cover" },
		},
		sounds = {
			{ t = 0.12 * k, at = "open" },
			{ t = 0.28 * k, at = "magOut" },
			{ t = 0.63 * k, at = "magIn" },
			{ t = 0.7 * k, at = "belt" },
			{ t = 0.82 * k, at = "close" },
		},
	}
	local left, sounds = clip.left :: Stops, clip.sounds :: Stops
	if empty then
		table.insert(clip.gun, { 0.8, -0.12, 0.05, 0.08, 8, 12, 14 })
		table.insert(clip.gun, { 0.87, -0.12, 0.05, 0.16, 10, 12, 18 })
		table.insert(clip.gun, { 0.91, -0.08, 0.04, 0.02, 5, 8, 12 })
		clip.bolt = { { 0, 0 }, { 0.8, 0 }, { 0.87, 1 }, { 0.885, 1 }, { 0.91, 0 }, { 1, 0 } }
		table.insert(left, { t = 0.79, at = "bolt" })
		table.insert(left, { t = 0.885, at = "bolt" })
		table.insert(sounds, { t = 0.83, at = "rack" })
	end
	table.insert(clip.gun, REST)
	table.insert(left, { t = 0.98, at = "grip" })
	return clip
end

-- Револьверный гранатомёт: ствол вверх и вбок, гранаты по одной вкладываются в барабан спереди.
local function revolver(): Clip
	local clip: Clip = {
		gun = { START, { 0.1, -0.12, 0.04, 0.5, 24, 24, -26 } },
		mag = { START, { 0.05, 0, 0, 0, 0, 0, 0 } },
		drum = { { 0, 0 }, { 0.1, 0 } },
		left = { { t = 0, at = "grip" }, { t = 0.02, at = "grip" }, { t = 0.1, at = "pouch" } },
		sounds = { { t = 0.07, at = "open" } },
	}
	local gun, mag, left = clip.gun, clip.mag :: Keys, clip.left :: Stops
	local drum, sounds = clip.drum :: Keys, clip.sounds :: Stops
	local first, step = 0.11, 0.255
	for i = 0, 2 do
		local t = first + i * step
		table.insert(mag, { t, -0.35, -1.3, 0.2, 0, 0, 0 })
		table.insert(mag, { t + step * 0.4, -0.05, -0.1, -0.75, 0, 0, 0 })
		table.insert(mag, { t + step * 0.52, 0, 0, -0.55, 0, 0, 0 })
		table.insert(mag, { t + step * 0.7, 0, 0, 0, 0, 0, 0 })
		table.insert(left, { t = t + step * 0.1, at = "mag" })
		table.insert(left, { t = t + step * 0.6, at = "mag" })
		if i < 2 then
			table.insert(left, { t = t + step, at = "pouch" })
			table.insert(mag, { t + step * 0.86, 0, 0, 0, 0, 0, 0 })
		end
		table.insert(gun, { t + step * 0.45, -0.13, 0.05, 0.5, 25, 25, -30 })
		table.insert(gun, { t + step * 0.72, -0.12, 0.08, 0.54, 27, 25, -27 })
		table.insert(drum, { t + step * 0.72, i })
		table.insert(drum, { t + step * 0.92, i + 1 })
		table.insert(sounds, { t = t + step * 0.55, at = "shell1" })
	end
	table.insert(mag, REST)
	table.insert(drum, { 1, 3 })
	table.insert(gun, { 0.92, -0.04, 0.06, 0.12, 9, 7, -8 })
	table.insert(gun, REST)
	table.insert(sounds, { t = 0.88, at = "close" })
	table.insert(left, { t = 0.96, at = "grip" })
	return clip
end

-- РПГ: труба опускается дулом к левой руке, выстрел входит в неё спереди до щелчка.
local rocket: Clip = {
	gun = {
		START,
		{ 0.16, -0.3, -0.12, 0.95, 16, 20, -10 },
		{ 0.42, -0.32, -0.1, 0.98, 18, 22, -12 },
		{ 0.62, -0.31, -0.08, 1.06, 17, 21, -11 },
		{ 0.76, -0.3, -0.06, 1.1, 19, 20, -10 },
		{ 0.88, -0.08, 0.06, 0.3, 9, 8, -5 },
		REST,
	},
	mag = {
		{ 0, -0.6, -2.2, 0.6, -20, 0, 0 },
		{ 0.2, -0.6, -2.2, 0.6, -20, 0, 0 },
		{ 0.42, -0.12, -0.3, -0.72, -6, 0, 0 },
		{ 0.5, 0, 0, -0.62, 0, 0, 0 },
		{ 0.72, 0, 0, -0.03, 0, 0, 0 },
		{ 0.78, 0, 0, 0, 0, 0, 0 },
		REST,
	},
	left = {
		{ t = 0, at = "grip" },
		{ t = 0.03, at = "grip" },
		{ t = 0.16, at = "pouch" },
		{ t = 0.24, at = "mag" },
		{ t = 0.79, at = "mag" },
		{ t = 0.95, at = "grip" },
	},
	sounds = { { t = 0.5, at = "slide" }, { t = 0.72, at = "lock" } },
}

ViewClips.reload = {
	rifle_vintar = { long(false), long(true) },
	rifle_aks74u = { long(false), long(true) },
	rifle_tr301 = { long(false), long(true) },
	rifle_gauss = { long(false), long(true) },
	mg_pkm = { belt(false), belt(true) },
	pistol_hawk = { pistol(false, false), pistol(true, false) },
	launcher_rg6 = { revolver(), revolver() },
	launcher_rpg7 = { rocket, rocket },
	rifle_val = { long(false), long(true) },
	shotgun_chaser = { pump(false), pump(true) },
	rifle_kvr = { long(false), long(true) },
	smg_kestrel = { long(false), long(true) },
	dmr_lance = { long(false), long(true) },
	pistol_vektor = { pistol(false, true), pistol(true, true) },
	shotgun_hound = { double, double },
} :: { [string]: { Clip } }

-- Достать оружие: ствол поднимается из-под экрана, левая рука ложится на цевьё последней.
ViewClips.draw = {
	gun = {
		{ 0, 0.14, -0.95, 0.12, -58, -14, 26 },
		{ 0.5, 0.03, -0.12, 0.05, -4, -5, 9 },
		{ 0.74, -0.01, 0.045, 0.0, 4, 1, -3 },
		REST,
	},
	left = { { t = 0, at = "pouch" }, { t = 0.34, at = "pouch" }, { t = 0.8, at = "grip" }, { t = 1, at = "grip" } },
	sounds = { { t = 0.04, at = "draw" }, { t = 0.52, at = "ready" } },
} :: Clip

-- Убрать: рука отпускает цевьё, ствол уходит вниз.
ViewClips.holster = {
	gun = {
		START,
		{ 0.3, 0.02, 0.02, 0.03, 5, 3, -4 },
		{ 1, 0.12, -1, 0.1, -55, -12, 24 },
	},
	left = { { t = 0, at = "grip" }, { t = 0.15, at = "grip" }, { t = 0.75, at = "pouch" }, { t = 1, at = "pouch" } },
	sounds = { { t = 0.02, at = "holster" } },
} :: Clip

-- Осмотреть оружие, если долго стоишь на месте.
ViewClips.inspect = {
	gun = {
		START,
		{ 0.16, -0.14, 0.12, 0.05, 14, 18, -26 },
		{ 0.4, -0.15, 0.13, 0.06, 16, 21, -31 },
		{ 0.56, -0.17, 0.1, 0.06, 11, 24, 18 },
		{ 0.8, -0.17, 0.11, 0.06, 12, 26, 23 },
		REST,
	},
} :: Clip

-- Бросок левой рукой: оружие уходит вправо, рука замахивается и выбрасывает предмет.
ViewClips.toss = {
	gun = {
		START,
		{ 0.25, 0.12, -0.12, 0.08, -9, -10, 9 },
		{ 0.55, 0.1, -0.1, 0.05, -7, -8, 7 },
		REST,
	},
	left = {
		{ t = 0, at = "grip" },
		{ t = 0.24, at = "wind" },
		{ t = 0.29, at = "wind" },
		{ t = 0.4, at = "fling" },
		{ t = 0.52, at = "fling" },
		{ t = 0.72, at = "pouch" },
		{ t = 0.98, at = "grip" },
	},
	sounds = { { t = 0.28, at = "swing" } },
} :: Clip
ViewClips.TOSS_RELEASE = 0.36

-- Два удара ножом чередуются. Обратный хват, лезвие по костяшкам: режущий справа налево наискось
-- и колющий сверху вниз.
ViewClips.slashes = {
	{
		gun = {
			START,
			{ 0.2, 0.26, 0.3, 0.12, 36, -30, -16 },
			{ 0.38, -0.1, 0.16, -0.44, 40, 2, -42 },
			{ 0.52, -0.62, -0.12, -0.3, 26, 26, -30 },
			{ 0.68, -0.5, -0.22, -0.08, 12, 20, -12 },
			REST,
		},
		sounds = { { t = 0.2, at = "slash" } },
	},
	{
		gun = {
			START,
			{ 0.26, -0.06, 0.46, 0.14, 62, 6, -10 },
			{ 0.42, -0.24, 0.02, -0.56, 34, 10, 4 },
			{ 0.54, -0.26, -0.24, -0.5, 14, 10, 8 },
			{ 0.66, -0.2, -0.2, -0.2, 8, 6, 4 },
			REST,
		},
		sounds = { { t = 0.26, at = "slash" } },
	},
} :: { Clip }

-- Усиленный удар ножом (ПКМ): глубокий замах, сильный выпад вперёд, дольше возврат.
ViewClips.heavySlash = {
	gun = {
		START,
		{ 0.28, 0.28, 0.52, 0.26, 72, -24, -22 },
		{ 0.44, -0.2, 0.06, -0.82, 22, 18, -14 },
		{ 0.6, -0.34, -0.3, -0.64, 4, 22, -6 },
		{ 0.78, -0.2, -0.22, -0.24, 2, 10, -2 },
		REST,
	},
	sounds = { { t = 0.28, at = "slash" } },
} :: Clip

return ViewClips
