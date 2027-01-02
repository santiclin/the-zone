--!strict
-- Запускать в Edit (execute_luau или Command Bar), можно повторно.
-- OpenSight (Shared/Sight). На модели: вещь внутри сплошного корпуса машины, стена её не заслоняет, иначе её не достать.
-- На детали: сквозь неё видно и можно говорить, хотя пройти нельзя.
local NAMES = {
	"Quest_scrap_blackbox", -- радиомодуль внутри БТР ликвидаторов
	"WindowBlock", -- окошко Пидоровича (trader_den.luau)
}
local out = {}
for _, name in NAMES do
	local found = workspace.ZoneWorld:FindFirstChild(name, true)
	if found then
		found:SetAttribute("OpenSight", true)
	end
	table.insert(out, name .. ": " .. (if found then "ok" else "НЕТ НА КАРТЕ"))
end
return table.concat(out, "\n")
