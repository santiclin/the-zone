-- Трактирщик Матвей на перекрёстке торгует: между лагерем и дальней половиной карты не было
-- ни одной лавки, и к жилому району игрок приходил без патронов. TraderId прежний (giver_tavern),
-- поэтому его задания и сохранения не меняются.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")
local keeper = workspace.ZoneWorld.Regions.CrossroadsHub.GameplayHooks.QuestGiver_TavernKeeper

CollectionService:RemoveTag(keeper, "Zone_QuestGiver")
keeper:SetAttribute("GiverId", nil)
keeper:SetAttribute("TraderId", "giver_tavern")
keeper:SetAttribute("InventoryPool", "tavern_supply")
keeper:SetAttribute("DisplayName", "Матвей Котелок")
keeper:SetAttribute("BuyMultiplier", 1.15)
keeper:SetAttribute("SellMultiplier", 0.45)
keeper:SetAttribute("CanRepair", true)
CollectionService:AddTag(keeper, "Zone_Trader")
