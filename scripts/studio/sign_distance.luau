--!strict
-- Запускать в Edit (execute_luau или Command Bar), можно повторно. После roads, roadside, worn_roads, rail_embankment, signs.
-- Вывески без предела дальности рисовались сквозь лес за полкилометра: до 933 отрисовок за кадр у лагеря бродяг.
-- Предел зависит от размера щита: надпись гаснет, когда прочесть её уже нельзя.
local PER_STUD, NEAR, FAR = 22, 90, 320
local out = {}
for _, gui in workspace.ZoneWorld:GetDescendants() do
	if gui:IsA("SurfaceGui") and gui.MaxDistance == 0 then
		local board = gui.Adornee or gui.Parent
		if board and board:IsA("BasePart") then
			gui.MaxDistance = math.clamp(math.round(board.Size.Magnitude * PER_STUD), NEAR, FAR)
			table.insert(out, `{board.Name} {gui.MaxDistance}`)
		end
	end
end
return `вывесок с пределом: {#out}. {table.concat(out, ", ")}`
