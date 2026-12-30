--!strict
-- Личный ящик в лагере: что игрок сложил на хранение. Живёт в профиле и сохраняется вместе с рюкзаком,
-- поэтому загрузка возвращает оба к одному моменту. Ячейка: одна стопка или одна вещь с состоянием.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Zone.Shared.Types)
local Items = require(ReplicatedStorage.Zone.Shared.Items)
local InventoryCore = require(script.Parent.Inventory)
local Loot = require(script.Parent.Loot)

export type Cells = { Loot.LootDrop }

local Chest = {}

local function stackable(d: Loot.LootDrop): boolean
	return d.condition == nil and d.mods == nil and d.upgrades == nil and d.loaded == nil
end

-- Переложить count штук из рюкзака. Возвращает, сколько поместилось: остальное остаётся в рюкзаке.
function Chest.store(cells: Cells, inv: Types.Inventory, uid: string, count: number?, size: number): number
	local item = InventoryCore.get(inv, uid)
	local def = item and Items.get(item.id)
	if item == nil or def == nil then
		return 0
	end
	local want = math.min(count or item.count, item.count)
	local drop = Loot.whole(item)
	local left = want
	if stackable(drop) then
		for _, cell in cells do
			if left > 0 and cell.id == drop.id and stackable(cell) and cell.count < def.maxStack then
				local n = math.min(left, def.maxStack - cell.count)
				cell.count += n
				left -= n
			end
		end
		while left > 0 and #cells < size do
			local n = math.min(left, def.maxStack)
			table.insert(cells, { id = drop.id, count = n })
			left -= n
		end
	elseif #cells < size then
		drop.count = want
		table.insert(cells, drop)
		left = 0
	end
	if left < want then
		InventoryCore.remove(inv, uid, want - left)
	end
	return want - left
end

-- Содержимое из сохранения. Проверка та же, что у вещей в рюкзаке; незнакомое и сюжетное отбрасывается.
function Chest.sanitize(raw: any, size: number): Cells?
	if type(raw) ~= "table" then
		return nil
	end
	local out: Cells = {}
	for i = 1, size do
		local item = InventoryCore.clean(raw[i], "chest")
		if item and not Items.isStory(item.id) then
			table.insert(out, Loot.whole(item))
		end
	end
	return if #out > 0 then out else nil
end

return Chest
