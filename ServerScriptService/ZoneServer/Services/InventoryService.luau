--!strict
-- Запросы инвентаря: использование, экипировка, раскладка. Выдача предметов другим сервисам.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Items = require(Shared.Items)

local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local Survival = require(ServerStorage.ZoneServer.Core.Survival)
local WeaponMods = require(ServerStorage.ZoneServer.Core.WeaponMods)

local Net = require(script.Parent.Parent.Lib.Net)
local PlayerService = require(script.Parent.PlayerService)

type Session = PlayerService.Session

local InventoryService = {}

local ERR_TEXT: { [string]: string } = {
	OVERWEIGHT = "Слишком тяжело",
	NO_SPACE = "Рюкзак полон",
	NOT_FOUND = "Предмет не найден",
	NOT_EQUIPPABLE = "Это нельзя надеть",
	NO_SLOT = "Пояс занят: сначала снимите артефакт",
	INVALID_ARGS = "Неверный запрос",
	BUSY = "Вы заняты",
	NOT_COMPATIBLE = "Не подходит к этому оружию",
	MOD_SLOT_BUSY = "Это место на оружии занято",
	DEAD = "Вы мертвы",
	EMPTY = "В магазине пусто",
	FULL = "Магазин полон",
}

function InventoryService.errorText(err: string?): string
	return if err then (ERR_TEXT[err] or err) else ""
end

function InventoryService.changed(s: Session)
	PlayerService.markDirty(s, "Inventory")
	PlayerService.refreshCharacterAttributes(s)
end

-- Выдать предметы игроку. partial=true — сколько влезет.
function InventoryService.give(
	s: Session,
	id: string,
	count: number,
	opts: InventoryCore.AddOptions?
): (boolean, string?, number)
	local ok, err, _, added = InventoryCore.add(s.profile.inventory, id, count, opts)
	if ok and added > 0 then
		InventoryService.changed(s)
	end
	return ok, err, added
end

-- Выдать ключ, если его ещё нет. Вес не мешает, нужно только место.
function InventoryService.grantKey(s: Session, id: string): boolean
	if InventoryCore.countOf(s.profile.inventory, id) > 0 then
		return false
	end
	local ok = InventoryService.give(s, id, 1, { force = true })
	if not ok then
		PlayerService.notify(
			s.player,
			"Warning",
			"Для ключа нет места в рюкзаке. Освободите ячейку"
		)
	end
	return ok
end

function InventoryService.addMoney(s: Session, amount: number)
	s.profile.inventory.money = math.max(0, s.profile.inventory.money + math.floor(amount))
	InventoryService.changed(s)
end

local function guard(player: Player): (Session?, any)
	local s = PlayerService.ready(player)
	if s == nil then
		return nil, Net.fail("NOT_READY", "Загрузка…")
	end
	if s.dead then
		return nil, Net.fail("DEAD", ERR_TEXT.DEAD)
	end
	return s, nil
end

-- Прервать лечение или еду: вещь остаётся целой.
function InventoryService.stopUse(s: Session)
	local using = s.using
	if using then
		s.using = nil
		s.busyUntil = os.clock() + 0.25
		Net.send(s.player, "ItemUsed", using.id, 0)
	end
end

local function useItem(player: Player, uid: any)
	if not Net.isString(uid) then
		return Net.fail("INVALID_ARGS")
	end
	local s, fail = guard(player)
	if s == nil then
		return fail
	end
	local now = os.clock()
	if now < s.busyUntil then
		return Net.fail("BUSY", ERR_TEXT.BUSY)
	end
	local inv = s.profile.inventory
	local item = InventoryCore.get(inv, uid)
	if item == nil then
		return Net.fail("NOT_FOUND", ERR_TEXT.NOT_FOUND)
	end
	local def = Items.get(item.id)
	if def == nil then
		return Net.fail("NOT_FOUND", ERR_TEXT.NOT_FOUND)
	end
	-- оружие/броня по «использованию» экипируются
	if def.consumable == nil then
		if Items.equipSlotKind(def) then
			local ok, err = InventoryCore.equip(inv, uid)
			if not ok then
				return Net.fail(err or "NOT_EQUIPPABLE", InventoryService.errorText(err))
			end
			InventoryService.changed(s)
			return Net.ok(nil, "Надето: " .. def.name)
		end
		return Net.fail("NOT_EQUIPPABLE", "Нельзя использовать")
	end
	if s.burden or s.reloading then
		return Net.fail("BUSY", "Руки заняты")
	end
	local consumable = def.consumable
	local useTime = consumable.useTime or 1
	local using = { id = def.id }
	s.using = using
	s.busyUntil = now + useTime
	s.sprintRequested = false
	Net.send(player, "ItemUsed", def.id, useTime)
	local itemId = def.id
	task.delay(useTime, function()
		local cur = PlayerService.alive(player)
		if cur == nil or cur ~= s or s.using ~= using then
			return
		end
		s.using = nil
		local still = InventoryCore.get(inv, uid)
		if still == nil or still.id ~= itemId then
			return
		end
		InventoryCore.remove(inv, uid, 1)
		Survival.applyConsumable(s.profile.stats, consumable)
		InventoryService.changed(s)
		PlayerService.markDirty(s, "State")
	end)
	return Net.ok(nil, "Использую: " .. def.name)
end

-- Снаряжение сменилось: перезарядка сорвана, клиент должен об этом узнать.
local function cancelReload(s: Session)
	s.reloadToken += 1
	if s.reloading then
		s.reloading = false
		Net.send(s.player, "ReloadState", false, 0)
		PlayerService.markDirty(s, "State")
	end
end

local function equipItem(player: Player, uid: any, slot: any)
	if not Net.isString(uid) or (slot ~= nil and not Net.isString(slot)) then
		return Net.fail("INVALID_ARGS")
	end
	local s, fail = guard(player)
	if s == nil then
		return fail
	end
	if os.clock() < s.busyUntil then
		return Net.fail("BUSY", ERR_TEXT.BUSY)
	end
	local ok, err, equippedSlot = InventoryCore.equip(s.profile.inventory, uid, slot)
	if not ok then
		return Net.fail(err or "NOT_EQUIPPABLE", InventoryService.errorText(err))
	end
	cancelReload(s)
	InventoryService.changed(s)
	return Net.ok({ slot = equippedSlot }, "Надето")
end

local function unequipItem(player: Player, slot: any)
	if not Net.isString(slot) then
		return Net.fail("INVALID_ARGS")
	end
	local s, fail = guard(player)
	if s == nil then
		return fail
	end
	local ok, err = InventoryCore.unequip(s.profile.inventory, slot)
	if not ok then
		return Net.fail(err or "NOT_FOUND", InventoryService.errorText(err))
	end
	cancelReload(s)
	InventoryService.changed(s)
	return Net.ok(nil, "Снято")
end

local function moveItem(player: Player, uid: any, slot: any)
	if not Net.isString(uid) or type(slot) ~= "number" then
		return Net.fail("INVALID_ARGS")
	end
	local s, fail = guard(player)
	if s == nil then
		return fail
	end
	local ok, err = InventoryCore.move(s.profile.inventory, uid, slot)
	if not ok then
		return Net.fail(err or "INVALID_ARGS", InventoryService.errorText(err))
	end
	InventoryService.changed(s)
	return Net.ok()
end

local function splitStack(player: Player, uid: any, count: any)
	if not Net.isString(uid) or not Net.isCount(count) then
		return Net.fail("INVALID_ARGS")
	end
	local s, fail = guard(player)
	if s == nil then
		return fail
	end
	local ok, err, newUid = InventoryCore.split(s.profile.inventory, uid, count)
	if not ok then
		return Net.fail(err or "INVALID_ARGS", InventoryService.errorText(err))
	end
	InventoryService.changed(s)
	return Net.ok({ uid = newUid })
end

local function changeMods(player: Player, weaponUid: any, arg: any, attach: boolean)
	if not Net.isString(weaponUid) or not Net.isString(arg) then
		return Net.fail("INVALID_ARGS")
	end
	local s, fail = guard(player)
	if s == nil then
		return fail
	end
	if s.reloading or os.clock() < s.busyUntil then
		return Net.fail("BUSY", ERR_TEXT.BUSY)
	end
	local inv = s.profile.inventory
	local ok: boolean, err: string?
	if attach then
		ok, err = InventoryCore.attachMod(inv, weaponUid, arg)
	else
		ok, err = InventoryCore.detachMod(inv, weaponUid, arg)
	end
	if not ok then
		return Net.fail(err or "INVALID_ARGS", InventoryService.errorText(err))
	end
	InventoryService.changed(s)
	return Net.ok(nil, if attach then "Установлено" else "Снято")
end

-- Оружие лежит в рюкзаке или в руках: магазин разряжают и набивают прямо из инвентаря.
-- Набивка занимает столько же, сколько перезарядка, поэтому в бою она не быстрее клавиши R.
local UNLOAD_TIME = 0.6
local function changeRounds(player: Player, weaponUid: any, ammoId: string?)
	local s, fail = guard(player)
	if s == nil then
		return fail
	end
	if s.reloading or os.clock() < s.busyUntil then
		return Net.fail("BUSY", ERR_TEXT.BUSY)
	end
	local inv = s.profile.inventory
	local item = InventoryCore.get(inv, weaponUid)
	local def = item and Items.get(item.id)
	if item == nil or def == nil or def.weapon == nil then
		return Net.fail("NOT_FOUND", ERR_TEXT.NOT_FOUND)
	end
	local ok: boolean, err: string?, moved: number
	if ammoId then
		ok, err, moved = InventoryCore.load(inv, weaponUid, ammoId)
	else
		ok, err, moved = InventoryCore.unload(inv, weaponUid)
	end
	if not ok then
		return Net.fail(err or "INVALID_ARGS", InventoryService.errorText(err))
	end
	local pause = UNLOAD_TIME
	if ammoId then
		pause = WeaponMods.effective(def.weapon, item.mods, item.upgrades).reloadTime or 2
	end
	s.busyUntil = os.clock() + pause
	InventoryService.changed(s)
	return Net.ok(
		{ count = moved },
		(if ammoId then "В магазин: %d патр." else "Из магазина: %d патр."):format(moved)
	)
end

function InventoryService.init()
	Net.onEvent("StopUse", 5, 5, function(player)
		local s = PlayerService.alive(player)
		if s then
			InventoryService.stopUse(s)
		end
	end)
	Net.onInvoke("UnloadWeapon", function(player, weaponUid)
		if not Net.isString(weaponUid) then
			return Net.fail("INVALID_ARGS")
		end
		return changeRounds(player, weaponUid, nil)
	end)
	Net.onInvoke("LoadWeapon", function(player, weaponUid, ammoId)
		if not Net.isString(weaponUid) or not Net.isString(ammoId) then
			return Net.fail("INVALID_ARGS")
		end
		return changeRounds(player, weaponUid, ammoId)
	end)
	Net.onInvoke("AttachMod", function(player, weaponUid, modUid)
		return changeMods(player, weaponUid, modUid, true)
	end)
	Net.onInvoke("DetachMod", function(player, weaponUid, slot)
		return changeMods(player, weaponUid, slot, false)
	end)
	Net.onInvoke("UseItem", useItem)
	Net.onInvoke("EquipItem", equipItem)
	Net.onInvoke("UnequipItem", unequipItem)
	Net.onInvoke("MoveItem", moveItem)
	Net.onInvoke("SplitStack", splitStack)
end

function InventoryService.start() end

return InventoryService
