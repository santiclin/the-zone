--!strict
-- Личные настройки игрока: звук, чувствительность мыши, клавиши. Лежат в профиле отдельно от хода игры:
-- новая игра и загрузка сохранения их не меняют. Здесь же проверка, поэтому сервер не верит клиенту на слово.

export type Prefs = {
	sound: boolean,
	music: boolean,
	bob: boolean,
	fx: boolean,
	stealth: boolean, -- полоски шума и заметности
	fov: number,
	sens: number, -- множитель к чувствительности мыши Roblox
	musicVolume: number, -- 0..1
	soundVolume: number, -- 0..1
	keys: { [string]: string }, -- действие -> имя Enum.KeyCode
}
export type Action = { id: string, label: string, key: string }

local Prefs = {}

Prefs.SENS_MIN, Prefs.SENS_MAX = 0.1, 3
Prefs.FOV_MIN, Prefs.FOV_MAX = 65, 90

-- Порядок строк на странице «Управление».
Prefs.ACTIONS = {
	{ id = "Forward", label = "Вперёд", key = "W" },
	{ id = "Back", label = "Назад", key = "S" },
	{ id = "StepLeft", label = "Влево", key = "A" },
	{ id = "StepRight", label = "Вправо", key = "D" },
	{ id = "Jump", label = "Прыжок", key = "Space" },
	{ id = "Run", label = "Бег", key = "LeftShift" },
	{ id = "Crouch", label = "Присесть", key = "C" },
	{ id = "Left", label = "Наклон влево", key = "Q" },
	{ id = "Right", label = "Наклон вправо", key = "E" },
	{ id = "Use", label = "Действие", key = "F" },
	{ id = "Fire", label = "Выстрел, удар", key = "MouseLeftButton" },
	{ id = "Aim", label = "Прицел / тяжёлый удар", key = "MouseRightButton" },
	{ id = "Reload", label = "Перезарядка", key = "R" },
	{ id = "Underbarrel", label = "Подствольник", key = "V" },
	{ id = "Primary", label = "Основное оружие", key = "One" },
	{ id = "Secondary", label = "Пистолет", key = "Two" },
	{ id = "Melee", label = "Нож, дважды — убрать", key = "Three" },
	{ id = "Bolt", label = "Бросить болт", key = "T" },
	{ id = "Grenade", label = "Граната", key = "G" },
	{ id = "Bandage", label = "Бинт", key = "F1" },
	{ id = "Medkit", label = "Аптечка", key = "F2" },
	{ id = "Energy", label = "Энергетик", key = "F3" },
	{ id = "QuickSave", label = "Быстрое сохранение", key = "F5" },
	{ id = "QuickLoad", label = "Быстрая загрузка", key = "F8" },
	{ id = "Lamp", label = "Фонарь", key = "L" },
	{ id = "Nvg", label = "Ночное видение", key = "J" },
	{ id = "Glass", label = "Бинокль", key = "X" },
	{ id = "Bag", label = "Снаряжение", key = "B" },
	{ id = "PDA", label = "КПК", key = "M" },
	{ id = "Point", label = "Мини-карта", key = "N" },
	{ id = "Pause", label = "Пауза", key = "P" },
} :: { Action }

-- Эти клавиши Roblox забирает себе.
local RESERVED: { [string]: boolean } = {
	Unknown = true,
	None = true,
	Escape = true,
	F9 = true,
	F11 = true,
	F12 = true,
	Print = true,
	LeftMeta = true,
	RightMeta = true,
	LeftSuper = true,
	RightSuper = true,
	Menu = true,
}

-- Чем заменить обычную клавишу новой команды, если игрок отдал её другой.
local SPARE = { "F5", "F8", "F4", "F6", "F7", "F10", "J", "K", "U", "O", "Y", "H" }

function Prefs.keys(): { [string]: string }
	local out: { [string]: string } = {}
	for _, a in Prefs.ACTIONS do
		out[a.id] = a.key
	end
	return out
end

function Prefs.default(): Prefs
	return {
		sound = true,
		music = true,
		bob = true,
		fx = true,
		stealth = true,
		fov = 75,
		sens = 1,
		musicVolume = 1,
		soundVolume = 1,
		keys = Prefs.keys(),
	}
end

function Prefs.allowed(key: string): boolean
	return #key <= 24 and key:match("^%a%w*$") ~= nil and not RESERVED[key]
end

-- Назначить клавишу. Если она занята, прежнее действие получает освободившуюся: без клавиши никто не остаётся.
function Prefs.bind(keys: { [string]: string }, id: string, key: string): boolean
	local old = keys[id]
	if old == nil or not Prefs.allowed(key) then
		return false
	end
	for other, taken in keys do
		if taken == key and other ~= id then
			keys[other] = old
		end
	end
	keys[id] = key
	return true
end

function Prefs.sanitize(raw: any): Prefs
	local out = Prefs.default()
	if type(raw) ~= "table" then
		return out
	end
	local function flag(name: string, default: boolean): boolean
		local v = raw[name]
		return if type(v) == "boolean" then v else default
	end
	local function num(name: string, default: number, low: number, high: number): number
		local v = raw[name]
		return if type(v) == "number" and v == v then math.clamp(v, low, high) else default
	end
	out.sound, out.music = flag("sound", true), flag("music", true)
	out.bob, out.fx = flag("bob", true), flag("fx", true)
	out.stealth = flag("stealth", true)
	out.fov = num("fov", out.fov, Prefs.FOV_MIN, Prefs.FOV_MAX)
	out.sens = num("sens", 1, Prefs.SENS_MIN, Prefs.SENS_MAX)
	out.musicVolume = num("musicVolume", 1, 0, 1)
	out.soundVolume = num("soundVolume", 1, 0, 1)
	if type(raw.keys) == "table" then
		local used: { [string]: boolean } = {}
		local keys: { [string]: string } = {}
		for id, default in out.keys do
			local key = raw.keys[id]
			if key == nil then
				continue
			end
			keys[id] = if type(key) == "string" and Prefs.allowed(key) then key else default
			if used[keys[id]] then
				return out -- две команды на одной клавише: раскладка испорчена, берём обычную
			end
			used[keys[id]] = true
		end
		-- команда появилась позже, чем игрок настроил клавиши: её обычная клавиша может быть занята
		for _, a in Prefs.ACTIONS do
			if keys[a.id] then
				continue
			end
			local pick = a.key
			for _, spare in SPARE do
				if not used[pick] then
					break
				end
				pick = spare
			end
			if used[pick] then
				return out
			end
			keys[a.id], used[pick] = pick, true
		end
		out.keys = keys
	end
	return out
end

return Prefs
