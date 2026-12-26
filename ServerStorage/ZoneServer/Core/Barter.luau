--!strict
-- Отряд пришёл к торговцу: сдал находки, купил еду и патроны. Меняет только прилавок.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage.Zone.Shared.Items)

export type Slot = { count: number, max: number, condition: number? }
export type Stock = { [string]: Slot }

type Find = { id: string, count: number, weight: number, condition: number? }

local Barter = {}

-- Что отряды приносят с обходов.
Barter.finds = {
	{ id = "loot_scrap", count = 1, weight = 6 },
	{ id = "loot_hide", count = 1, weight = 5 },
	{ id = "med_bandage", count = 2, weight = 4 },
	{ id = "ammo_9x18", count = 20, weight = 4 },
	{ id = "ammo_545", count = 20, weight = 3 },
	{ id = "med_antirad", count = 1, weight = 3 },
	{ id = "grenade_burr", count = 1, weight = 2 },
	{ id = "pistol_vektor", count = 1, weight = 2, condition = 0.6 },
	{ id = "shotgun_hound", count = 1, weight = 1, condition = 0.55 },
	{ id = "art_shellstone", count = 1, weight = 1 },
} :: { Find }

local KEEP = 0.5 -- ниже этой доли полного запаса отряды полку не опустошают: игроку тоже надо
local EXTRA = 3 -- столько принесённых пачек одной вещи торговец держит сверх обычного

local function pick(rng: () -> number, buys: { string }): Find?
	local total = 0
	for _, f in Barter.finds do
		local def = Items.get(f.id)
		if def and table.find(buys, def.category) then
			total += f.weight
		end
	end
	local roll = rng() * total
	for _, f in Barter.finds do
		local def = Items.get(f.id)
		if def and table.find(buys, def.category) then
			roll -= f.weight
			if roll < 0 then
				return f
			end
		end
	end
	return nil
end

-- stock и order — прилавок торговца, buys — категории, которые он берёт. Возвращает id принесённого.
function Barter.visit(
	stock: Stock,
	order: { string },
	buys: { string },
	finds: number,
	size: number,
	rng: () -> number
): { string }
	local brought: { string } = {}
	for _ = 1, finds do
		local f = pick(rng, buys)
		if f == nil then
			break
		end
		local slot = stock[f.id]
		if slot == nil then
			slot = { count = 0, max = 0, condition = f.condition }
			stock[f.id] = slot
			table.insert(order, f.id)
		end
		if slot.count + f.count <= slot.max + f.count * EXTRA then
			slot.count += f.count
			table.insert(brought, f.id)
		end
	end
	for _, id in order do
		local slot, def = stock[id], Items.get(id)
		if slot and def and (def.category == "Consumable" or def.category == "Ammo") then
			local want = if def.category == "Ammo" then size * 10 else 1
			slot.count -= math.clamp(slot.count - math.ceil(slot.max * KEEP), 0, want)
		end
	end
	return brought
end

return Barter
