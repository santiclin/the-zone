--!strict
-- Запускать в Edit (execute_luau или Command Bar), можно повторно.
-- Одиночные деревья карты выводятся из режима SLIM (сборные облачные копии моделей, бета Roblox).
-- Документация Roblox советует SLIM для крупных построек и не советует для сотен мелких моделей. Дома и техника остаются в SLIM.
local TREES = { Prop_PineTree = true, Prop_AutumnTree = true, Prop_DeadTree = true }
local changed, kept = 0, 0
for _, item in workspace.ZoneWorld.Regions:GetDescendants() do
	if item:IsA("Model") and item.LevelOfDetail == Enum.ModelLevelOfDetail.SLIM then
		if TREES[(item.Name:gsub("_?%d+$", ""))] then
			item.LevelOfDetail = Enum.ModelLevelOfDetail.Automatic
			changed += 1
		else
			kept += 1
		end
	end
end
return `деревьев переведено: {changed}, в SLIM осталось построек и техники: {kept}`
