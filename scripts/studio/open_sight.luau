--!strict
-- Запускать в Edit (execute_luau или Command Bar), можно повторно.
-- Вещи внутри сплошного корпуса машины: стена их не заслоняет, иначе их не достать (Shared/Sight).
local NAMES = { "Quest_scrap_blackbox" } -- радиомодуль внутри БТР ликвидаторов
local out = {}
for _, name in NAMES do
	local found = workspace.ZoneWorld:FindFirstChild(name, true)
	if found then
		found:SetAttribute("OpenSight", true)
	end
	table.insert(out, name .. ": " .. (if found then "ok" else "НЕТ НА КАРТЕ"))
end
return table.concat(out, "\n")
