--!strict
-- Награда словами: «300 рублей», «20 патронов 9x18», «Аптечка ×2». Одинаково в разговоре, КПК и на карте.

local Items = require(script.Parent.Items)
local Factions = require(script.Parent.Factions)
local Types = require(script.Parent.Types)

local Reward = {}

-- 1 рубль, 2 рубля, 5 рублей.
function Reward.plural(n: number, one: string, few: string, many: string): string
	local tens, ones = n % 100, n % 10
	if tens >= 11 and tens <= 14 then
		return many
	end
	return if ones == 1 then one elseif ones >= 2 and ones <= 4 then few else many
end

function Reward.item(id: string, count: number): string
	local def = Items.get(id)
	if def == nil then
		return id
	end
	if def.category == "Ammo" then
		local kind = string.gsub(def.name, "^%S+%s+", "") -- «Патроны 9x18» → «9x18»
		return ("%d %s %s"):format(
			count,
			Reward.plural(count, "патрон", "патрона", "патронов"),
			kind
		)
	end
	return def.name .. (if count > 1 then " ×" .. count else "")
end

function Reward.parts(r: Types.QuestReward): { string }
	local out: { string } = {}
	local money = r.money or 0
	if money > 0 then
		table.insert(out, ("%d %s"):format(money, Reward.plural(money, "рубль", "рубля", "рублей")))
	end
	local goods: { { id: string, count: number } } = r.items or {}
	for _, it in goods do
		table.insert(out, Reward.item(it.id, it.count))
	end
	local rep: { [string]: number } = r.reputation or {}
	local ids: { string } = {}
	for id in rep do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local def = Factions.get(id)
		local delta = rep[id]
		table.insert(
			out,
			("репутация «%s» %s%d"):format(
				if def then def.name else id,
				if delta > 0 then "+" else "−",
				math.abs(delta)
			)
		)
	end
	return out
end

function Reward.text(r: Types.QuestReward): string
	return table.concat(Reward.parts(r), ", ")
end

return Reward
