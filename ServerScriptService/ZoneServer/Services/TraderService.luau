--!strict
-- Торговцы и квестодатели: открытие окна, покупка, продажа, ремонт.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Tags = require(Shared.Tags)
local Items = require(Shared.Items)
local Upgrades = require(Shared.Upgrades)
local Config = require(Shared.Config)
local Factions = require(Shared.Factions)

local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local Barter = require(ServerStorage.ZoneServer.Core.Barter)
local Economy = require(ServerStorage.ZoneServer.Core.Economy)
local Traders = require(ServerStorage.ZoneServer.Data.Traders)
local Dialogs = require(ServerStorage.ZoneServer.Data.Dialogs)
local Dialog = require(ServerStorage.ZoneServer.Core.Dialog)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Metrics = require(Lib.Metrics)
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)
local FactionService = require(script.Parent.FactionService)
local QuestService = require(script.Parent.QuestService)
local VitalsService = require(script.Parent.VitalsService)

type Session = PlayerService.Session

local TraderService = {}

-- Что делает разговор, дошедший до узла с act. Заполняют другие сервисы.
TraderService.acts = {} :: { [string]: (PlayerService.Session) -> () }

-- Разговоры, которые собираются на ходу, а не лежат в Data/Dialogs (проводники).
-- choose: nil вместо текста — такой реплики больше нет.
export type Script = {
	view: (s: PlayerService.Session, npcId: string) -> (string, { Types.DialogChoice }),
	choose: (s: PlayerService.Session, npcId: string, index: number) -> (string?, { Types.DialogChoice }),
}
TraderService.scripts = {} :: { [string]: Script }

type StockSlot = Barter.Slot

type Trader = {
	id: string,
	name: string,
	faction: string,
	greeting: string,
	buyMultiplier: number,
	sellMultiplier: number,
	canRepair: boolean,
	workshop: { [string]: number },
	buysCategories: { string },
	stock: { [string]: StockSlot },
	order: { string },
	inst: Instance,
	restockAt: number,
}

type Giver = { id: string, name: string, faction: string, greeting: string, inst: Instance }

local function attitudeOf(s: Session, faction: string): Economy.Attitude
	return FactionService.attitude(s, faction) :: any
end

local traders: { [string]: Trader } = {}
local rng = Random.new()
local givers: { [string]: Giver } = {}

local function restock(t: Trader, poolId: string)
	local pool = Traders.pool(poolId) or Traders.pool("village_starter")
	if pool == nil then
		return
	end
	t.buysCategories = pool.buysCategories
	for _, entry in pool.stock do
		local slot = t.stock[entry.id]
		if slot == nil then
			t.stock[entry.id] = { count = entry.count, max = entry.count, condition = entry.condition }
			table.insert(t.order, entry.id)
		else
			slot.count = math.max(slot.count, entry.count)
			slot.max = entry.count
		end
	end
	t.restockAt = os.clock() + Config.Economy.RestockInterval
end

local function anchorPosition(inst: Instance): Vector3
	return Markers.position(inst) or Vector3.zero
end

local function within(s: Session, position: Vector3): boolean
	local root = s.root
	return root ~= nil and (root.Position - position).Magnitude <= Config.Economy.InteractDistance + 4
end

-- Реплика и варианты ответа для текущего места в разговоре.
local function talk(s: Session, npcId: string, fallback: string): (string, { Types.DialogChoice })
	local script = TraderService.scripts[npcId]
	if script then
		local text, choices = script.view(s, npcId)
		return fallback .. " " .. text, choices
	end
	local tree = Dialogs.get(npcId)
	if tree == nil then
		return fallback, {}
	end
	local node = if s.interaction and s.interaction.id == npcId then s.interaction.node else nil
	return Dialog.view(tree, node or "root", s.profile.quests)
end

-- Откуда начать разговор: при первой встрече со знакомства.
local function firstNode(s: Session, npcId: string): string?
	local tree = Dialogs.get(npcId)
	return if tree then Dialog.start(tree, s.profile.quests) else nil
end

-- Что этот мастер может сделать с предметом.
local function upgradesFor(
	t: Trader,
	item: Types.ItemInstance,
	def: Types.ItemDef,
	attitude: Economy.Attitude
): { Types.UpgradeOffer }
	local out: { Types.UpgradeOffer } = {}
	local skill = t.workshop[def.category] or 0
	if skill <= 0 then
		return out
	end
	for _, u in Upgrades.forItem(def) do
		local level = if item.upgrades then item.upgrades[u.id] or 0 else 0
		local offer: Types.UpgradeOffer = { id = u.id, name = u.name, note = u.note, level = level, max = u.max }
		if level < u.max then
			local tier = Upgrades.tierFor(u, level + 1)
			if tier <= skill then
				offer.price = Economy.upgradePrice(Upgrades.cost(def, u, level + 1), attitude)
			else
				local master = Traders.masterFor(def.category, tier)
				offer.locked = if master then "Делает " .. master else "Никто не возьмётся"
			end
		end
		table.insert(out, offer)
	end
	return out
end

-- Сколько торговец заплатит за предмет игрока вместе с улучшениями.
local function sellUnit(t: Trader, item: Types.ItemInstance, def: Types.ItemDef, attitude: Economy.Attitude): number
	local price = Economy.sellPrice(def, item.condition, t.sellMultiplier, attitude)
	return if price > 0 then price + Economy.upgradeResale(Upgrades.value(def, item.upgrades), t.sellMultiplier) else 0
end

local function traderView(s: Session, t: Trader): Types.TraderView
	local attitude: Economy.Attitude = attitudeOf(s, t.faction)
	local stock: { Types.TraderStockEntry } = {}
	for _, id in t.order do
		local slot = t.stock[id]
		local def = Items.get(id)
		if slot and def and slot.count > 0 then
			table.insert(stock, {
				id = id,
				count = slot.count,
				price = Economy.buyPrice(def, slot.condition, t.buyMultiplier, attitude),
				condition = slot.condition,
			})
		end
	end
	local sellPrices: { [string]: number } = {}
	local repairPrices: { [string]: number } = {}
	local upgrades: { [string]: { Types.UpgradeOffer } } = {}
	for uid, item in s.profile.inventory.items do
		local def = Items.get(item.id)
		if def then
			if
				table.find(t.buysCategories, def.category)
				and InventoryCore.equippedSlotOf(s.profile.inventory, uid) == nil
			then
				local price = sellUnit(t, item, def, attitude)
				if price > 0 then
					sellPrices[uid] = price
				end
			end
			if t.canRepair then
				local cost = Economy.repairCost(def, item.condition)
				if cost > 0 then
					repairPrices[uid] = cost
				end
			end
			local offers = upgradesFor(t, item, def, attitude)
			if #offers > 0 then
				upgrades[uid] = offers
			end
		end
	end
	local offers, turnIns, active = QuestService.offersFor(s, t.id)
	local text, choices = talk(s, t.id, t.greeting)
	return {
		traderId = t.id,
		name = t.name,
		faction = t.faction,
		attitude = attitude,
		stock = stock,
		buysCategories = t.buysCategories :: any,
		sellPrices = sellPrices,
		repairPrices = repairPrices,
		upgrades = upgrades,
		greeting = text,
		choices = choices,
		questOffers = offers,
		questTurnIns = turnIns,
		questActive = active,
	}
end

local function dialogView(s: Session, g: Giver): Types.DialogView
	local offers, turnIns, active = QuestService.offersFor(s, g.id)
	local text, choices = talk(s, g.id, g.greeting)
	return {
		giverId = g.id,
		name = g.name,
		faction = g.faction,
		greeting = text,
		choices = choices,
		questOffers = offers,
		questTurnIns = turnIns,
		questActive = active,
	}
end

local function choose(player: Player, npcId: any, index: any)
	if not Net.isString(npcId) or type(index) ~= "number" or index ~= math.floor(index) then
		return Net.fail("INVALID_ARGS")
	end
	local s = PlayerService.alive(player)
	local it = s and s.interaction
	if s == nil or it == nil or it.id ~= npcId or not within(s, it.position) then
		return Net.fail("TOO_FAR", "Подойдите ближе")
	end
	local script = TraderService.scripts[npcId]
	if script then
		local said, list = script.choose(s, npcId, index)
		return if said
			then Net.ok({ text = said, choices = list })
			else Net.fail("NOT_FOUND", "Разговор изменился")
	end
	local tree = Dialogs.get(npcId)
	local node = tree and Dialog.choose(tree, it.node or "root", index, s.profile.quests)
	if tree == nil or node == nil then
		return Net.fail("NOT_FOUND", "Разговор изменился")
	end
	it.node = node
	local text, choices = Dialog.view(tree, node, s.profile.quests)
	local act = tree[node].act
	local run = if act then TraderService.acts[act] else nil
	if run then
		run(s)
	end
	return Net.ok({ text = text, choices = choices })
end

-- Переслать актуальное окно (после сделки или изменения квестов).
local function refresh(s: Session)
	local it = s.interaction
	if it == nil then
		return
	end
	if it.kind == "Trader" then
		local t = traders[it.id]
		if t then
			Net.send(s.player, "TraderOpen", traderView(s, t))
		end
	else
		local g = givers[it.id]
		if g then
			Net.send(s.player, "DialogOpen", dialogView(s, g))
		end
	end
end

local function closeInteraction(s: Session, notifyClient: boolean)
	if s.interaction then
		s.interaction = nil
		if notifyClient then
			Net.send(s.player, "InteractionClosed")
		end
	end
end

local function openTrader(player: Player, t: Trader)
	local s = PlayerService.alive(player)
	if s == nil or s.held then
		return -- с ринга через сетку не торгуют и заданий не сдают
	end
	if FactionService.isHostile(s, t.faction) then
		PlayerService.notify(player, "Danger", t.name .. " не станет с вами разговаривать")
		return
	end
	if os.clock() >= t.restockAt then
		restock(
			t,
			Markers.str(t.inst, "InventoryPool", nil) or (Traders.get(t.id) or { pool = "village_starter" }).pool
		)
	end
	s.interaction = { kind = "Trader", id = t.id, position = anchorPosition(t.inst), node = firstNode(s, t.id) }
	QuestService.talked(s, t.id)
	Net.send(player, "TraderOpen", traderView(s, t))
end

local function openGiver(player: Player, g: Giver)
	local s = PlayerService.alive(player)
	if s == nil or s.held then
		return -- с ринга через сетку не торгуют и заданий не сдают
	end
	if FactionService.isHostile(s, g.faction) then
		PlayerService.notify(player, "Danger", g.name .. " не станет с вами разговаривать")
		return
	end
	s.interaction = { kind = "Dialog", id = g.id, position = anchorPosition(g.inst), node = firstNode(s, g.id) }
	QuestService.talked(s, g.id)
	Net.send(player, "DialogOpen", dialogView(s, g))
end

-- ============================================================ сделки

local function tradeGuard(player: Player, traderId: any): (Session?, Trader?, any)
	if not Net.isString(traderId) then
		return nil, nil, Net.fail("INVALID_ARGS")
	end
	local s = PlayerService.alive(player)
	if s == nil then
		return nil, nil, Net.fail("DEAD", "Недоступно")
	end
	local t = traders[traderId]
	if t == nil then
		return nil, nil, Net.fail("NOT_FOUND", "Торговец не найден")
	end
	local it = s.interaction
	if it == nil or it.kind ~= "Trader" or it.id ~= t.id or not within(s, it.position) then
		return nil, nil, Net.fail("TOO_FAR", "Подойдите к торговцу")
	end
	if FactionService.isHostile(s, t.faction) then
		return nil, nil, Net.fail("HOSTILE", "Торговец не хочет иметь с вами дел")
	end
	return s, t, nil
end

local function buy(player: Player, traderId: any, itemId: any, count: any)
	if not Net.isString(itemId) or not Net.isCount(count, 500) then
		return Net.fail("INVALID_ARGS")
	end
	local s, t, fail = tradeGuard(player, traderId)
	if s == nil or t == nil then
		return fail
	end
	local slot = t.stock[itemId]
	local def = Items.get(itemId)
	if slot == nil or def == nil or slot.count < count then
		return Net.fail("OUT_OF_STOCK", "Нет в наличии")
	end
	local price = Economy.buyPrice(def, slot.condition, t.buyMultiplier, attitudeOf(s, t.faction)) * count
	local inv = s.profile.inventory
	if inv.money < price then
		return Net.fail("NOT_ENOUGH_MONEY", "Недостаточно денег")
	end
	local ok, err = InventoryCore.add(inv, itemId, count, { condition = slot.condition })
	if not ok then
		return Net.fail(err or "NO_SPACE", InventoryService.errorText(err))
	end
	inv.money -= price
	Metrics.money(player, -price, inv.money, "Shop", itemId)
	slot.count -= count
	InventoryService.changed(s)
	refresh(s)
	return Net.ok(
		nil,
		("Куплено: %s%s за %d руб."):format(def.name, if count > 1 then " ×" .. count else "", price)
	)
end

local function sell(player: Player, traderId: any, uid: any, count: any)
	if not Net.isString(uid) or not Net.isCount(count, 500) then
		return Net.fail("INVALID_ARGS")
	end
	local s, t, fail = tradeGuard(player, traderId)
	if s == nil or t == nil then
		return fail
	end
	local inv = s.profile.inventory
	local item = InventoryCore.get(inv, uid)
	if item == nil or item.count < count then
		return Net.fail("NOT_FOUND", "Предмет не найден")
	end
	if InventoryCore.equippedSlotOf(inv, uid) then
		return Net.fail("EQUIPPED", "Сначала снимите предмет")
	end
	if item.mods then
		return Net.fail("HAS_MODS", "Сначала снимите модификации")
	end
	local def = Items.get(item.id)
	if def == nil or not table.find(t.buysCategories, def.category) then
		return Net.fail("NOT_ACCEPTED", "Торговец такое не берёт")
	end
	local unit = sellUnit(t, item, def, attitudeOf(s, t.faction))
	if unit <= 0 then
		return Net.fail("NOT_ACCEPTED", "Это не продаётся")
	end
	local earned = unit * count
	local condition = item.condition
	local itemId = item.id
	-- патроны из магазина остаются у игрока
	if item.loaded and item.loaded > 0 and item.loadedAmmo then
		InventoryCore.add(inv, item.loadedAmmo, item.loaded, { force = true, partial = true })
		item.loaded = 0
	end
	InventoryCore.remove(inv, uid, count)
	inv.money += earned
	Metrics.money(player, earned, inv.money, "Shop", itemId)
	-- проданное попадает в ассортимент торговца
	local slot = t.stock[itemId]
	if slot then
		slot.count += count
	else
		t.stock[itemId] = { count = count, max = 0, condition = condition }
		table.insert(t.order, itemId)
	end
	InventoryService.changed(s)
	refresh(s)
	return Net.ok({ money = earned }, ("Продано: %s за %d руб."):format(def.name, earned))
end

local function repair(player: Player, traderId: any, uid: any)
	if not Net.isString(uid) then
		return Net.fail("INVALID_ARGS")
	end
	local s, t, fail = tradeGuard(player, traderId)
	if s == nil or t == nil then
		return fail
	end
	if not t.canRepair then
		return Net.fail("NOT_ACCEPTED", "Этот торговец не чинит")
	end
	local inv = s.profile.inventory
	local item = InventoryCore.get(inv, uid)
	local def = item and Items.get(item.id)
	if item == nil or def == nil then
		return Net.fail("NOT_FOUND", "Предмет не найден")
	end
	local cost = Economy.repairCost(def, item.condition)
	if cost <= 0 then
		return Net.fail("INVALID_ARGS", "Ремонт не нужен")
	end
	if inv.money < cost then
		return Net.fail("NOT_ENOUGH_MONEY", "Недостаточно денег")
	end
	inv.money -= cost
	Metrics.money(player, -cost, inv.money, "Shop", "repair_" .. item.id)
	item.condition = 1
	s.jammed[uid] = nil
	InventoryService.changed(s)
	refresh(s)
	return Net.ok({ cost = cost }, ("Отремонтировано: %s за %d руб."):format(def.name, cost))
end

local function upgrade(player: Player, traderId: any, uid: any, upgradeId: any)
	if not Net.isString(uid) or not Net.isString(upgradeId) then
		return Net.fail("INVALID_ARGS")
	end
	local s, t, fail = tradeGuard(player, traderId)
	if s == nil or t == nil then
		return fail
	end
	local inv = s.profile.inventory
	local item = InventoryCore.get(inv, uid)
	local def = item and Items.get(item.id)
	if item == nil or def == nil then
		return Net.fail("NOT_FOUND", "Предмет не найден")
	end
	if s.reloading or os.clock() < s.busyUntil then
		return Net.fail("BUSY", InventoryService.errorText("BUSY"))
	end
	for _, offer in upgradesFor(t, item, def, attitudeOf(s, t.faction)) do
		if offer.id == upgradeId then
			if offer.price == nil then
				return Net.fail("NOT_ACCEPTED", offer.locked or "Больше тут ничего не сделать")
			end
			local ok, err = InventoryCore.upgrade(inv, uid, offer.id, offer.price)
			if not ok then
				return Net.fail(
					err or "INVALID_ARGS",
					if err == "NOT_ENOUGH_MONEY"
						then "Недостаточно денег"
						else "Не получилось"
				)
			end
			Metrics.money(player, -offer.price, inv.money, "Shop", "upgrade_" .. offer.id)
			InventoryService.changed(s)
			refresh(s)
			return Net.ok(
				{ cost = offer.price },
				("%s: %s, ступень %d"):format(def.name, offer.name, offer.level + 1)
			)
		end
	end
	return Net.fail("NOT_ACCEPTED", "Мастер за такое не берётся")
end

-- ============================================================ маркеры

local function registerTrader(inst: Instance)
	local id = Traders.resolveMarker(Markers.str(inst, "TraderId"), Markers.str(inst, "InventoryPool"))
	if traders[id] then
		warn(("[Zone] второй торговец %s на карте: %s"):format(id, inst:GetFullName()))
	end
	local def = Traders.get(id)
	local poolId = Markers.str(inst, "InventoryPool") or (if def then def.pool else "village_starter")
	local faction = Factions.resolve(Markers.str(inst, "Faction")) or (if def then def.faction else "Drifters")
	local t: Trader = {
		id = id,
		-- имя из данных: им же подписаны задания («вас ждёт …»)
		name = if def then def.name else (Markers.str(inst, "DisplayName") or id),
		faction = faction,
		greeting = if def then def.greeting else "Чего надо?",
		buyMultiplier = Markers.num(inst, "BuyMultiplier", if def then def.buyMultiplier else 1),
		sellMultiplier = Markers.num(inst, "SellMultiplier", if def then def.sellMultiplier else 0.5),
		canRepair = Markers.bool(inst, "CanRepair", if def then def.canRepair else false),
		workshop = if def then def.workshop or {} else {},
		buysCategories = {},
		stock = {},
		order = {},
		inst = inst,
		restockAt = 0,
	}
	-- защита от арбитража: продать дороже, чем купить, нельзя
	t.sellMultiplier = math.min(t.sellMultiplier, t.buyMultiplier * 0.9)
	restock(t, poolId)
	traders[id] = t
	local prompt =
		Markers.prompt(inst, { kind = "Trade", action = "Торговать", object = t.name, distance = 10 })
	if prompt then
		Markers.triggered(prompt, function(player)
			openTrader(player, t)
		end)
	end
end

local function registerGiver(inst: Instance)
	local id = Markers.str(inst, "GiverId")
	if id == nil then
		return
	end
	local def = Traders.giver(id)
	local g: Giver = {
		id = id,
		name = if def then def.name else (Markers.str(inst, "DisplayName") or id),
		faction = if def then def.faction else "Drifters",
		greeting = if def then def.greeting else "…",
		inst = inst,
	}
	givers[id] = g
	local prompt =
		Markers.prompt(inst, { kind = "Talk", action = "Поговорить", object = g.name, distance = 10 })
	if prompt then
		Markers.triggered(prompt, function(player)
			openGiver(player, g)
		end)
	end
end

-- Отряд симуляции торгует в регионе. Возвращает имя торговца и его тело, чтобы бойцу было куда подойти.
function TraderService.squadVisit(
	regionId: string,
	faction: string,
	finds: number,
	size: number
): (string?, PVInstance?)
	for _, t in traders do
		if Markers.str(t.inst, "RegionId") == regionId and Factions.relation(faction, t.faction) >= 0 then
			Barter.visit(t.stock, t.order, t.buysCategories, finds, size, function()
				return rng:NextNumber()
			end)
			for _, s in PlayerService.all() do
				if s.interaction and s.interaction.id == t.id then
					refresh(s)
				end
			end
			local inst = t.inst
			return t.name, if inst:IsA("PVInstance") then inst else nil
		end
	end
	return nil, nil
end

-- Отряд принёс вещь по заказу: она ложится на прилавок. false: здесь такое не берут.
function TraderService.deliver(regionId: string, faction: string, itemId: string): boolean
	local def = Items.get(itemId)
	for _, t in traders do
		if
			def
			and Markers.str(t.inst, "RegionId") == regionId
			and Factions.relation(faction, t.faction) >= 0
			and table.find(t.buysCategories, def.category)
		then
			local slot = t.stock[itemId]
			if slot == nil then
				t.stock[itemId] = { count = 1, max = 0 }
				table.insert(t.order, itemId)
			elseif slot.count < 2 then
				slot.count += 1
			end
			for _, s in PlayerService.all() do
				if s.interaction and s.interaction.id == t.id then
					refresh(s)
				end
			end
			return true
		end
	end
	return false
end

-- Регион -> фракции его торговцев.
function TraderService.markets(): { [string]: { string } }
	local out: { [string]: { string } } = {}
	for _, t in traders do
		local region = Markers.str(t.inst, "RegionId")
		if region then
			out[region] = out[region] or {}
			table.insert(out[region], t.faction)
		end
	end
	return out
end

-- Открыть торговца/квестодателя для игрока по id (отладочный хук и будущие диалоги).
function TraderService.open(player: Player, id: string): boolean
	local t = traders[Traders.canonicalId(id)]
	if t then
		openTrader(player, t)
		return true
	end
	local g = givers[id]
	if g then
		openGiver(player, g)
		return true
	end
	return false
end

function TraderService.init()
	Net.onInvoke("DialogChoose", choose)
	Net.onInvoke("Buy", buy)
	Net.onInvoke("Sell", sell)
	Net.onInvoke("Repair", repair)
	PlayerService.Reset:Connect(function()
		for _, t in traders do
			t.restockAt = 0 -- новая игра: прилавок с начала
		end
	end)
	Net.onInvoke("Upgrade", upgrade)
	Net.onEvent("CloseInteraction", 5, 5, function(player: Player)
		local s = PlayerService.get(player)
		if s then
			closeInteraction(s, false)
		end
	end)
	QuestService.onOffersChanged = refresh
	VitalsService.Died:Connect(function(s)
		closeInteraction(s, true)
	end)
	Markers.each(Tags.Trader, registerTrader)
	Markers.each(Tags.QuestGiver, registerGiver)
end

function TraderService.start()
	-- закрывать окна, если игрок ушёл
	task.spawn(function()
		while true do
			task.wait(1)
			for _, s in PlayerService.all() do
				local it = s.interaction
				if it and (s.dead or not within(s, it.position)) then
					closeInteraction(s, true)
				end
			end
		end
	end)
end

return TraderService
