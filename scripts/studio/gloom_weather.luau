-- Погода «мгла» (Gloom) на сервере: ветер и место в розыгрыше погоды. Вид задан в Client/LightController.
-- Запуск: Studio, режим Edit. Повторный запуск безопасен. После запуска сохранить место.
local target = game.ServerScriptService.ZoneWorld.ZoneWorldAtmosphere
local src: string = target.Source
if src:find("Gloom", 1, true) then return "уже установлено" end

local function swap(old: string, new: string)
	local i, j = src:find(old, 1, true)
	assert(i and j, "не найдено: " .. old)
	src = src:sub(1, i - 1) .. new .. src:sub(j + 1)
end

local dusk = "	ClearDusk = { rainRate = 0, wind = 0.22, storm = false },\n"
swap(dusk, dusk .. "	Gloom = { rainRate = 0, wind = 0.6, storm = false }, -- мгла: свинцовое небо, ветер\n")
swap('"HeavyStorm", "ClearDusk" }', '"HeavyStorm", "ClearDusk", "Gloom", "Gloom" }')
game:GetService("ScriptEditorService"):UpdateSourceAsync(target, function() return src end)
return "установлено"
