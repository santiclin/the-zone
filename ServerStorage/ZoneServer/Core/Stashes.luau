--!strict
-- Чистая логика тайников: о каких игрок знает, какой назовёт следующая запись, что уже забрано.

export type Def = {
	id: string, -- ContainerId
	title: string,
	hint: string,
	loot: string, -- таблица лута
	named: string?, -- именная вещь поверх таблицы
	after: string?, -- задание, после которого тайник может попасться; nil — с начала игры
}

-- Profile.stashes: "known" — на карте стоит метка, "taken" — вещи забраны.
export type State = { [string]: string }

local Stashes = {}

-- Тайники, о которых ещё можно узнать. defs идут по ходу сюжета.
function Stashes.unknown(
	defs: { Def },
	state: State?,
	completed: { [string]: any },
	onMap: ((string) -> boolean)?
): { Def }
	local out: { Def } = {}
	for _, def in defs do
		local open = def.after == nil or completed[def.after] ~= nil
		if open and not (state and state[def.id]) and (onMap == nil or onMap(def.id)) then
			table.insert(out, def)
		end
	end
	return out
end

-- Выбрать один. Чем ближе он к месту игрока в сюжете, тем чаще: каждый прежний этап вдвое, втрое, вчетверо реже.
function Stashes.pick(from: { Def }, roll: number): Def?
	local weights: { number } = {}
	local total = 0
	local stage, later = 0, nil :: Def?
	for i = #from, 1, -1 do
		local def = from[i]
		if later and later.after ~= def.after then
			stage += 1
		end
		later = def
		weights[i] = 1 / (1 + stage)
		total += weights[i]
	end
	local left = roll * total
	for i, def in from do
		left -= weights[i]
		if left < 0 then
			return def
		end
	end
	return from[#from]
end

function Stashes.sanitize(raw: any, exists: (string) -> boolean): State?
	if type(raw) ~= "table" then
		return nil
	end
	local out: State = {}
	for id, state in raw do
		if type(id) == "string" and exists(id) and (state == "known" or state == "taken") then
			out[id] = state
		end
	end
	return if next(out) then out else nil
end

return Stashes
