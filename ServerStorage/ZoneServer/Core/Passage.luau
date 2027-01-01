--!strict
-- Переход из одного места в другое: какую сцену показать, пока игрока переносят. Чистая логика.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Zone.Shared.Types)

local Passage = {}

-- Переходы, вид которых по высоте не угадать. Остальное — двери и лестницы.
local SPECIAL: { [string]: Types.PassageKind? } = {
	portal_boat_pier = "Boat",
	portal_boat_doctor = "Boat",
	portal_central_reactor_entry = "Gate",
	portal_reactor_central_exit = "Door",
	portal_reactor_control_entry = "Door",
	portal_control_reactor_exit = "Door",
}

function Passage.kind(portalId: string?, fromY: number, toY: number, deep: number): Types.PassageKind
	local special = if portalId then SPECIAL[portalId] else nil
	if special then
		return special :: any
	end
	return if math.abs(toY - fromY) >= deep then "Ladder" else "Door"
end

function Passage.down(fromY: number, toY: number): boolean
	return toY < fromY
end

-- Ответ клиента принимается, только когда игрок уже перенесён: иначе экран открылся бы в старом месте.
function Passage.over(moved: boolean, answered: boolean, waited: number, limit: number): boolean
	return moved and (answered or waited >= limit)
end

return Passage
