--!strict
-- Отказ О-Сознанию: на каком шаге финал и кто откуда выходит. Чистая логика, всё выводится из журнала заданий,
-- поэтому бой продолжается и после гибели, и после загрузки сохранения.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Zone.Shared.Types)

local Finale = {}

Finale.Quest = "main_refusal"
Finale.Console = "confront_control_core" -- Zone_QuestObject пульта
Finale.Voice = "choir_voice" -- собеседник за пультом
Finale.Battle = "finale_battle"
Finale.Portal = "finale_portal"
Finale.Capsules = "finale_capsules"

export type Stage = "Battle" | "Portal" | "Capsules" | "Done"

-- Что сейчас делать и сколько уже сделано из скольких. nil: игрок ещё не отказал.
function Finale.stage(log: Types.QuestLog, def: Types.QuestDef): (Stage?, number, number)
	local progress = log.active[def.id]
	if progress == nil then
		return nil, 0, 0
	end
	for i, obj in def.objectives do
		local done = progress.progress[i] or 0
		if done < obj.count then
			local stage: Stage = if obj.target == Finale.Battle
				then "Battle"
				elseif obj.target == Finale.Portal then "Portal"
				else "Capsules"
			return stage, done, obj.count
		end
	end
	return "Done", 0, 0
end

-- Порталы ведут по кругу: из последнего выходят у первого.
function Finale.exit(index: number, count: number): number
	return index % count + 1
end

-- Откуда выйдет следующий боец: не вплотную к игроку и не с другого конца станции.
-- Возвращает номер портала. roll 0..1 выбирает среди четырёх ближайших подходящих.
function Finale.gate(portals: { Vector3 }, player: Vector3, near: number, roll: number): number?
	local order: { { index: number, gap: number } } = {}
	for i, at in portals do
		local gap = (at - player).Magnitude
		if gap >= near then
			table.insert(order, { index = i, gap = gap })
		end
	end
	if #order == 0 then
		return nil
	end
	table.sort(order, function(a, b)
		return a.gap < b.gap
	end)
	return order[math.clamp(math.floor(roll * math.min(4, #order)) + 1, 1, math.min(4, #order))].index
end

return Finale
