-- Подписи торговца из лагеря на карте. Имена объектов и TraderId прежние: на них держатся код и сохранения.
-- Чтобы сменить имя ещё раз, поправьте NAME и OF. Повторный запуск безопасен.
local NAME, OF = "Пидорович", "Пидоровича"

local camp = workspace.ZoneWorld.Regions.DriftersCamp
local bunker = camp.Architecture.TraderBunker_Yakov
for _, npc in { bunker.Trader_Yakov, game.ServerStorage.ZoneWorldAssets.NPCModels.Trader_Yakov } do
	npc:SetAttribute("DisplayName", NAME)
	local hum = npc:FindFirstChildOfClass("Humanoid")
	if hum and hum.DisplayName ~= "" then
		hum.DisplayName = NAME
	end
end
bunker.BunkerRadio_Quest:SetAttribute("DisplayName", "Рация " .. OF)
camp.GameplayHooks.Shelter_TraderBunker:SetAttribute("DisplayName", "Бункер " .. OF)
