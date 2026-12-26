--!strict
-- Чистая логика цен: покупка, продажа, ремонт с учётом состояния и отношения фракции.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)

local E = Config.Economy

local Economy = {}

export type Attitude = "Hostile" | "Neutral" | "Friendly"

local function conditionValue(def: Types.ItemDef, condition: number?): number
	if not def.hasCondition then
		return 1
	end
	return 0.2 + 0.8 * math.clamp(condition or 1, 0, 1)
end

-- Цена, которую игрок платит торговцу за 1 шт.
function Economy.buyPrice(def: Types.ItemDef, condition: number?, buyMultiplier: number, attitude: Attitude): number
	local mult = buyMultiplier
	if attitude == "Friendly" then
		mult *= 1 - E.FriendlyDiscount
	elseif attitude == "Hostile" then
		mult *= 1 + E.HostilePenalty
	end
	return math.max(1, math.ceil(def.basePrice * conditionValue(def, condition) * mult))
end

-- Цена, которую торговец платит игроку за 1 шт. Квестовые предметы и бесплатные не покупаются (0).
function Economy.sellPrice(def: Types.ItemDef, condition: number?, sellMultiplier: number, attitude: Attitude): number
	if def.category == "Quest" or def.basePrice <= 0 then
		return 0
	end
	local mult = sellMultiplier * E.SellPriceScale
	if attitude == "Friendly" then
		mult *= 1 + E.FriendlyDiscount * 0.5
	elseif attitude == "Hostile" then
		mult *= 1 - E.HostilePenalty
	end
	return math.max(1, math.floor(def.basePrice * conditionValue(def, condition) * mult))
end

function Economy.repairCost(def: Types.ItemDef, condition: number?): number
	if not def.hasCondition then
		return 0
	end
	local missing = 1 - math.clamp(condition or 1, 0, 1)
	if missing <= 0.001 then
		return 0
	end
	return math.max(1, math.ceil(def.basePrice * E.RepairCostRatio * missing))
end

-- Цена работы мастера: друзьям дешевле, чужим дороже.
function Economy.upgradePrice(cost: number, attitude: Attitude): number
	local mult = if attitude == "Friendly"
		then 1 - E.FriendlyDiscount
		elseif attitude == "Hostile" then 1 + E.HostilePenalty
		else 1
	return math.ceil(cost * mult)
end

-- Прибавка к цене продажи за сделанные улучшения: работа окупается только частью.
function Economy.upgradeResale(value: number, sellMultiplier: number): number
	return math.floor(value * sellMultiplier * E.SellPriceScale * 0.5)
end

return Economy
