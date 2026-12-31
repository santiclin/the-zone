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

-- О-Сознание уничтожено: капсулы разбиты навсегда, пульт и Монолит молчат.
function Finale.over(log: Types.QuestLog): boolean
	return log.completed[Finale.Quest] ~= nil
end

-- Отказ доведён до конца. Прежде игра после этого возвращалась к пульту с одной лишь записью об итоге,
-- поэтому такая запись в старом сохранении тоже значит, что О-Сознания нет.
function Finale.close(log: Types.QuestLog, ending: string?)
	if ending == "refusal" then
		log.active[Finale.Quest] = nil
		log.completed[Finale.Quest] = log.completed[Finale.Quest] or 1
	end
end

-- Порталы ведут по кругу: из последнего выходят у первого.
function Finale.exit(index: number, count: number): number
	return index % count + 1
end

local LEVEL = 14 -- на такой разнице высот ещё одна крыша

export type Phase = { count: number, foes: number, exo: number, allies: number }

-- На каком участке бой и сколько павших до его начала.
function Finale.phase(phases: { Phase }, fallen: number): (number, number)
	local before = 0
	for i, p in phases do
		if fallen < before + p.count or i == #phases then
			return i, before
		end
		before += p.count
	end
	return 1, 0
end

-- Сколько врагов идёт сразу, если игрок уже погибал на этом участке. Счёт участка от этого не меняется.
function Finale.foes(plan: Phase, falls: number, fewest: number): number
	return math.max(math.min(fewest, plan.foes), plan.foes - falls)
end

-- Рядом ли союзник: на той же крыше, а не под ней.
function Finale.beside(ally: Vector3, player: Vector3, reach: number): boolean
	return math.abs(ally.Y - player.Y) < LEVEL and (ally - player).Magnitude < reach
end

-- Откуда выйдет следующий боец: не вплотную к игроку и не с другого конца станции. Возвращает номер портала.
-- roll 0..1 выбирает среди четырёх ближайших подходящих. С reach три бойца из четырёх выходят на высоте игрока,
-- если там есть портал не дальше reach: на крышу приходят на крышу, а не под неё.
local SAME = 0.75

local function pick(order: { { index: number, gap: number } }, roll: number): number?
	if #order == 0 then
		return nil
	end
	table.sort(order, function(a, b)
		return a.gap < b.gap
	end)
	local most = math.min(4, #order)
	return order[math.clamp(math.floor(roll * most) + 1, 1, most)].index
end

function Finale.gate(portals: { Vector3 }, player: Vector3, near: number, roll: number, reach: number?): number?
	local all: { { index: number, gap: number } } = {}
	local level: { { index: number, gap: number } } = {}
	for i, at in portals do
		local gap = (at - player).Magnitude
		if gap >= near then
			table.insert(all, { index = i, gap = gap })
			if reach and gap <= reach and math.abs(at.Y - player.Y) < LEVEL then
				table.insert(level, { index = i, gap = gap })
			end
		end
	end
	if #level == 0 then
		return pick(all, roll)
	elseif roll < SAME then
		return pick(level, roll / SAME)
	end
	return pick(all, (roll - SAME) / (1 - SAME))
end

return Finale
