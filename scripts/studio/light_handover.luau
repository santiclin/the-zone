-- Картинку неба и света собирает клиент (ReplicatedStorage/Zone/Client/LightController).
-- Скрипт убирает из ZoneWorldAtmosphere всё, что писало в Lighting, Atmosphere, Clouds и цвет кадра,
-- и старый дождь, который шёл сквозь крыши: капли теперь рисует RainController.
-- На сервере остаются часы, погода, выброс и звук.
-- Запуск: Studio, режим Edit. Повторный запуск безопасен. После запуска сохранить место.
local target = game.ServerScriptService.ZoneWorld.ZoneWorldAtmosphere
local src: string = target.Source
if src:find("Zone.Client.RainController", 1, true) then return "уже установлено" end

-- Вырезать от начала одной строки до начала другой и поставить на это место замену.
local function cut(from: string, upto: string, instead: string)
	local i = src:find(from, 1, true)
	assert(i, "не найдено: " .. from)
	local j = src:find(upto, i + #from, true)
	assert(j, "не найдено: " .. upto)
	src = src:sub(1, i - 1) .. instead .. src:sub(j)
end

if not src:find("Zone.Client.LightController", 1, true) then
	cut("local atmo = ", "local runtimeVFX", "-- Свет, дымку, облака и цвет кадра ведёт клиент: Zone.Client.LightController.\n")
	if src:find("local function clientLight", 1, true) then
		cut("-- Картинку ведёт клиент (LightController), если", "-- Weather visual profiles", "")
	end
	cut("-- Weather visual profiles", "-- Start spatial AudioPlayers", [[
-- Weather profiles: дождь, ветер и гроза. Как погода выглядит, задано в LightController.
local WEATHER_PROFILES = {
	Overcast = { rainRate = 0, wind = 0.35, storm = false },
	Fog = { rainRate = 0, wind = 0.25, storm = false },
	LightRain = { rainRate = 90, wind = 0.55, storm = false },
	HeavyStorm = { rainRate = 220, wind = 0.90, storm = true },
	ClearDusk = { rainRate = 0, wind = 0.22, storm = false },
	BlowoutWarning = { rainRate = 0, wind = 0.75, storm = false },
	BlowoutActive = { rainRate = 0, wind = 1.0, storm = true },
	BlowoutAftermath = { rainRate = 25, wind = 0.30, storm = false },
}

]])
	cut("	if atmo ", "	for _, c in pairs(rainCanopies)", "")
	cut("		-- Crimson pulse flashes during peak", "		task.wait(1)", "")
	cut("		-- Dynamic night brightness balance", "		-- Position rain canopies", "")
	cut("		-- Storm lightning flashes", "		-- Weather transitions", "")
end

cut("-- Follow-player world rain canopy", "-- Reactive Anomaly", "-- Капли дождя рисует клиент: Zone.Client.RainController.\n\n")
cut("	for _, c in pairs(rainCanopies)", "	if rainAudio then", "")
cut("		-- Position rain canopies", "		local anyUnderground", "")
cut("			local char = plr.Character", "		end\n\n		pcall(function()", "")
target.Source = src
return "установлено"
