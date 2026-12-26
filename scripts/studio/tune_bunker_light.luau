-- УСТАРЕЛ 26.12.2026: бункер перенесён в холм (bunker_hill.luau). Не запускать: координаты прежние.
-- Свет в бункере Якова: три лампы вместе пересвечивали комнату до белого.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local bunker = workspace.ZoneWorld.Regions.DriftersCamp.Architecture.TraderBunker_Yakov
for name, value in {
	TraderFillLight = { brightness = 0.35, range = 14 },
	CeilingBulb = { brightness = 0.55, range = 24 },
	DeskLamp = { brightness = 0.9, range = 12 },
} do
	local part = bunker:FindFirstChild(name, true)
	assert(part, name .. " не найден")
	local light = part:FindFirstChildOfClass("PointLight")
	assert(light, "нет PointLight у " .. name)
	light.Brightness = value.brightness
	light.Range = value.range
	light.Shadows = name ~= "TraderFillLight"
end
