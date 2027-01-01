--!strict
-- Лут: контейнеры карты, тайники (трупы, выброшенное, тайник после смерти, сброс припасов), личный ящик.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Types = require(Shared.Types)
local Items = require(Shared.Items)
local Config = require(Shared.Config)

local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local LootCore = require(ServerStorage.ZoneServer.Core.Loot)
local Chest = require(ServerStorage.ZoneServer.Core.Chest)
local LootTables = require(ServerStorage.ZoneServer.Data.LootTables)
local Keys = require(ServerStorage.ZoneServer.Data.Keys)
local Stashes = require(ServerStorage.ZoneServer.Data.Stashes)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Metrics = require(Lib.Metrics)
local Markers = require(Lib.Markers)
local StashLook = require(Lib.StashLook)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)
local Ringleaders = require(ServerStorage.ZoneServer.Data.Ringleaders)
local StashService = require(script.Parent.StashService)

type Session = PlayerService.Session
export type LootDrop = LootCore.LootDrop

local LootService = {}

local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end

export type StashOptions = {
	kind: "Corpse" | "Death" | "Drop" | "Supply" | "Ground",
	owner: Player?,
	lifetime: number?,
	label: string?,
	adornee: Instance?, -- повесить prompt на существующий объект (труп) вместо ящика
	weapon: CarriedWeapon?, -- оружие убитого: достаётся при обыске тела или поднимается отдельно
	menu: boolean?, -- обыск открывает окно с двумя рюкзаками вместо «забрать всё»
	note: boolean?, -- в КПК убитого запись о тайнике (StashService); видна только в окне обыска
}

export type CarriedWeapon = {
	drop: LootDrop,
	model: Model?, -- выпавшее из рук оружие, исчезает, когда его забрали
}

type Stash = {
	drops: { LootDrop },
	money: number,
	owner: Player?,
	holder: Instance,
	prompt: ProximityPrompt?,
	ownsHolder: boolean,
	weapon: CarriedWeapon?,
	weaponPrompt: ProximityPrompt?,
	note: boolean, -- запись в КПК ещё не прочитана
	drag: boolean?, -- тело человека: его можно оттащить (BodyService)
	chest: boolean?, -- личный ящик: drops — это profile.chest, пустым он не исчезает
	label: string,
	endsAt: number,
	close: () -> (),
	takeWeapon: (Session) -> (string, boolean),
}

type Container = {
	inst: Instance,
	tableName: string,
	respawn: number,
	contents: { LootDrop }?,
	money: number,
	emptyUntil: number,
	locked: boolean,
	keyId: string?,
}

local containers: { [Instance]: Container } = {}
-- Открытые тайники: когда появились (os.time) и как их убрать
local stashes: { [Instance]: { at: number, close: () -> () } } = {}
local folder: Folder
-- Кто чей рюкзак сейчас перебирает
local viewing: { [Player]: Stash } = {}

local function itemName(id: string): string
	local def = Items.get(id)
	return if def then def.name else id
end

-- «Ключ от сейфа базы», но без вторых кавычек у «Глубины».
local function quoted(id: string): string
	local name = itemName(id)
	return if name:find("«", 1, true) then name else "«" .. name .. "»"
end

-- Перенести предметы в инвентарь. Возвращает (оставшиеся, текст полученного, был ли перегруз).
function LootService.transfer(s: Session, drops: { LootDrop }, money: number): ({ LootDrop }, string, boolean)
	local got: { string } = {}
	local remaining: { LootDrop } = {}
	local blocked = false
	for _, d in drops do
		local ok, err, added = InventoryService.give(s, d.id, d.count, {
			condition = d.condition,
			mods = d.mods,
			upgrades = d.upgrades,
			loaded = d.loaded,
			loadedAmmo = d.loadedAmmo,
			glLoaded = d.glLoaded,
			partial = true,
		})
		if ok and added > 0 then
			if Ringleaders.isTrophy(d.id) then
				local trophies = s.profile.trophies or {}
				trophies[d.id] = true
				s.profile.trophies = trophies
			end
			table.insert(got, itemName(d.id) .. (if added > 1 then " ×" .. added else ""))
		end
		local left = d.count - (if ok then added else 0)
		if left > 0 then
			blocked = blocked or err == "OVERWEIGHT" or err == "NO_SPACE" or (ok and added < d.count)
			local rest = table.clone(d)
			rest.count = left
			table.insert(remaining, rest)
		end
	end
	if money > 0 then
		InventoryService.addMoney(s, money)
		Metrics.money(s.player, money, s.profile.inventory.money, "Gameplay", "loot")
		table.insert(got, tostring(money) .. " руб.")
	end
	return remaining, table.concat(got, ", "), blocked
end

local function describeResult(s: Session, text: string, blocked: boolean)
	if text ~= "" then
		PlayerService.notify(s.player, "Success", "Получено: " .. text)
	end
	if blocked then
		PlayerService.notify(
			s.player,
			"Warning",
			"Не всё влезло — рюкзак полон или слишком тяжёл"
		)
	elseif text == "" then
		PlayerService.notify(s.player, "Info", "Пусто")
	end
end

-- ============================================================ тайники

-- Оружие, которое убитый держал в руках. nil: драться ему было нечем.
function LootService.carried(weaponId: string?, model: Model?): CarriedWeapon?
	local def = Items.get(weaponId or "")
	local stats = def and def.weapon
	if def == nil or stats == nil then
		return nil
	end
	local ammo = if stats.ammoTypes then stats.ammoTypes[1] else nil
	return { drop = LootCore.carried(roll, def.id, stats.magazine or 0, ammo), model = model }
end

local function seen(key: number, d: LootDrop): Types.LootItem
	local ammo, loaded = LootCore.rounds(d)
	return {
		key = key,
		id = d.id,
		count = d.count,
		condition = d.condition,
		upgrades = d.upgrades,
		loaded = if ammo then loaded else nil,
	}
end

-- Что лежит в тайнике, для окна обыска.
local function viewOf(stash: Stash): Types.LootView
	local items: { Types.LootItem } = {}
	if stash.weapon then
		local d = stash.weapon.drop
		table.insert(items, seen(0, d))
	end
	for i, d in stash.drops do
		table.insert(items, seen(i, d))
	end
	return {
		title = stash.label,
		endsAt = stash.endsAt,
		items = items,
		note = stash.note,
		cells = if stash.chest then Config.Chest.Size else nil,
		drag = stash.drag,
	}
end

local function bare(stash: Stash): boolean
	return not stash.chest and #stash.drops == 0 and stash.weapon == nil and not stash.note
end

local function openStash(s: Session, stash: Stash)
	if s.held then
		return -- снаряжение арены чужое
	end
	if stash.money > 0 then
		local _, text = LootService.transfer(s, {}, stash.money)
		stash.money = 0
		PlayerService.notify(s.player, "Success", "Получено: " .. text)
	end
	stash.note = stash.note and StashService.any(s) -- все тайники уже известны: читать нечего
	if bare(stash) then
		stash.close()
		return
	end
	viewing[s.player] = stash
	Net.send(s.player, "LootOpen", viewOf(stash))
end

function LootService.createStash(position: Vector3?, drops: { LootDrop }, money: number, opts: StashOptions): Instance?
	if #drops == 0 and money <= 0 and opts.weapon == nil and not opts.note then
		return nil
	end
	local holder: Instance
	local ownsHolder = false
	if opts.adornee then
		holder = opts.adornee
	else
		local at = position or Vector3.zero
		-- контейнер падает с неба, остальное остаётся на том же этаже, что и игрок
		local ground: Vector3
		if opts.kind == "Supply" then
			ground = Markers.ground(at, { folder })
			-- под местом сброса дом или столб: до крыши игрок не доберётся
			if ground.Y > at.Y + 8 then
				ground = Markers.below(at, { folder }) or at
			end
		else
			local exclude: { any } = { folder, Workspace:FindFirstChild("ZoneNpcs") }
			for _, s in PlayerService.all() do
				if s.character then
					table.insert(exclude, s.character)
				end
			end
			ground = Markers.below(at, exclude) or at
		end
		local first = drops[1]
		holder = StashLook.build(opts.kind, first and first.id, ground, roll() * math.pi * 2, folder)
		ownsHolder = true
	end
	holder:SetAttribute("StashKind", opts.kind)
	CollectionService:AddTag(holder, Tags.Stash)

	local stash: Stash = {
		drops = drops,
		money = money,
		owner = opts.owner,
		holder = holder,
		prompt = nil,
		ownsHolder = ownsHolder,
		weapon = opts.weapon,
		weaponPrompt = nil,
		note = opts.note == true,
		drag = opts.kind == "Corpse" and opts.menu == true,
		label = opts.label or "",
		endsAt = Workspace:GetServerTimeNow() + (opts.lifetime or math.huge),
		close = function() end,
		takeWeapon = function()
			return "", false
		end,
	}
	local prompt = Markers.prompt(holder, {
		kind = "Search",
		action = if opts.kind == "Drop" or opts.kind == "Ground" then "Подобрать" else "Обыскать",
		object = opts.label or "",
		holdDuration = if opts.kind == "Corpse" or opts.kind == "Death"
			then 0
			elseif opts.kind == "Supply" then 0.8
			else 0.3,
		distance = 9,
	})
	stash.prompt = prompt

	local function dropWeaponPrompt()
		if stash.weaponPrompt then
			stash.weaponPrompt:Destroy()
			stash.weaponPrompt = nil
		end
	end
	local function close()
		dropWeaponPrompt()
		if stash.prompt then
			stash.prompt:Destroy()
			stash.prompt = nil
		end
		CollectionService:RemoveTag(holder, Tags.Stash)
		stashes[holder] = nil
		for player, open in viewing do
			if open == stash then
				viewing[player] = nil
				Net.send(player, "InteractionClosed")
			end
		end
		if stash.ownsHolder then
			holder:Destroy()
		end
	end

	stash.close = close
	stashes[holder] = { at = os.time(), close = close }

	-- Забрать оружие убитого. Возвращает (текст полученного, не влезло ли).
	local function takeWeapon(s: Session): (string, boolean)
		local weapon = stash.weapon
		if weapon == nil then
			return "", false
		end
		local remaining, text, blocked = LootService.transfer(s, { weapon.drop }, 0)
		if #remaining == 0 then
			stash.weapon = nil
			dropWeaponPrompt()
			if weapon.model then
				weapon.model:Destroy()
			end
		end
		return text, blocked
	end
	stash.takeWeapon = takeWeapon

	if prompt then
		Markers.triggered(prompt, function(player)
			local s = PlayerService.alive(player)
			if s == nil then
				return
			end
			if stash.owner and stash.owner ~= player and stash.owner.Parent ~= nil then
				PlayerService.notify(player, "Warning", "Это не ваш тайник")
				return
			end
			if opts.menu then
				openStash(s, stash)
				return
			end
			local gun, noRoom = takeWeapon(s)
			local remaining, text, blocked = LootService.transfer(s, stash.drops, stash.money)
			stash.drops = remaining
			stash.money = 0
			describeResult(s, if gun ~= "" and text ~= "" then gun .. ", " .. text else gun .. text, blocked or noRoom)
			if #remaining == 0 and stash.weapon == nil then
				close()
			end
		end)
	end
	local carried = stash.weapon
	local handle = carried and carried.model and carried.model:FindFirstChild("Handle")
	if carried and handle then
		local pick = Markers.prompt(handle, {
			kind = "Search",
			action = "Подобрать",
			object = itemName(carried.drop.id),
			holdDuration = 0,
			distance = 7,
		})
		stash.weaponPrompt = pick
		if pick then
			Markers.triggered(pick, function(player)
				local s = PlayerService.alive(player)
				if s == nil or stash.weapon == nil then
					return
				end
				local text, blocked = takeWeapon(s)
				describeResult(s, text, blocked)
				if bare(stash) and stash.money <= 0 then
					close()
				end
			end)
		end
	end
	if opts.lifetime then
		task.delay(opts.lifetime, function()
			if stashes[holder] then
				close()
			end
		end)
	end
	return holder
end

-- Загрузка слепка: всё, что выпало и было брошено после него, снова в рюкзаке или в живых руках.
function LootService.rewind(at: number)
	for _, stash in table.clone(stashes) do
		if stash.at >= at then
			stash.close()
		end
	end
end

-- Бросить таблицу лута (для AI/событий).
function LootService.roll(tableName: string, multiplier: number?): ({ LootDrop }, number)
	local tbl = LootTables.get(tableName)
	if tbl == nil then
		warn("[Zone] unknown loot table " .. tostring(tableName))
		return {}, 0
	end
	return LootCore.roll(tbl, roll, multiplier)
end

-- ============================================================ контейнеры карты

-- Ящик пуст ещё left секунд; 0 — полон.
local function drain(c: Container, left: number)
	c.contents = nil
	c.emptyUntil = if left > 0 then os.clock() + left else 0
	c.inst:SetAttribute("ZoneEmpty", left > 0)
	if left > 0 then
		local due = c.emptyUntil
		task.delay(left, function()
			if c.inst.Parent and c.emptyUntil == due then
				c.inst:SetAttribute("ZoneEmpty", false)
			end
		end)
	end
end

-- Тайник из записи в КПК: полон, только если о нём прочитали, и отдаёт вещи один раз.
local function searchStash(s: Session, id: string, tableName: string, named: string?)
	if not StashService.known(s, id) then
		PlayerService.notify(s.player, "Info", "Здесь ничего нет")
		return
	end
	StashService.take(s, id)
	local drops, money = LootService.roll(tableName)
	if named then
		table.insert(drops, 1, { id = named, count = 1, condition = 0.85 }) -- первой, чтобы хватило места
	end
	local left, text, blocked = LootService.transfer(s, drops, money)
	describeResult(s, text, blocked)
	if #left > 0 and s.root then
		LootService.createStash(
			s.root.Position,
			left,
			0,
			{ kind = "Drop", lifetime = 600, label = "Вещи из тайника" }
		)
		PlayerService.notify(
			s.player,
			"Info",
			"Остальное лежит у ваших ног, минут на десять"
		)
	end
end

local function searchContainer(c: Container, player: Player)
	local s = PlayerService.alive(player)
	if s == nil then
		return
	end
	local tip = Stashes.get(Markers.str(c.inst, "ContainerId"))
	if tip then
		if s.held == nil then
			searchStash(s, tip.id, tip.loot, tip.named)
		end
		return
	end
	local now = os.clock()
	if c.locked and c.keyId then
		if InventoryCore.countOf(s.profile.inventory, c.keyId) <= 0 then
			PlayerService.notify(
				player,
				"Warning",
				("Заперто. Нужен %s. %s"):format(quoted(c.keyId), Keys.hint(c.keyId)),
				6
			)
			return
		end
	end
	-- ключ лежит здесь, пока его не заберут, даже если сам ящик уже пуст
	local key = Keys.containers[Markers.str(c.inst, "ContainerId", "") or ""]
	if key and InventoryService.grantKey(s, key) then
		PlayerService.notify(player, "Quest", "Найден ключ: " .. itemName(key), 5)
	end
	if now < c.emptyUntil then
		PlayerService.notify(player, "Info", "Пусто. Загляните позже")
		return
	end
	if c.contents == nil then
		local drops, money = LootService.roll(c.tableName)
		c.contents = drops
		c.money = money
	end
	local remaining, text, blocked = LootService.transfer(s, c.contents or {}, c.money)
	c.contents = remaining
	c.money = 0
	describeResult(s, text, blocked)
	if #remaining == 0 then
		drain(c, c.respawn)
	end
end

-- Пустые ящики помнит профиль: иначе вход в игру или загрузка наполняли бы их заново.
local function restoreBoxes(s: Session)
	local boxes: { [string]: number } = s.profile.boxes or {}
	for inst, c in containers do
		c.contents = nil
		c.money = 0
		c.locked = Markers.bool(inst, "Locked", false)
		drain(c, boxes[Markers.str(inst, "ContainerId", "") or ""] or 0)
	end
end

local function boxesLeft(): { [string]: number }
	local out: { [string]: number } = {}
	local now = os.clock()
	for inst, c in containers do
		local id = Markers.str(inst, "ContainerId")
		if id and c.emptyUntil > now then
			out[id] = math.ceil(c.emptyUntil - now)
		end
	end
	return out
end

local function dropItem(player: Player, uid: any, count: any)
	if not Net.isString(uid) or (count ~= nil and not Net.isCount(count)) then
		return Net.fail("INVALID_ARGS")
	end
	local s = PlayerService.alive(player)
	if s == nil then
		return Net.fail("DEAD", "Недоступно")
	end
	if s.held then
		return Net.fail("LOCKED", "Это снаряжение арены")
	end
	local inv = s.profile.inventory
	local item = InventoryCore.get(inv, uid)
	if item == nil then
		return Net.fail("NOT_FOUND", "Предмет не найден")
	end
	if Items.isKey(item.id) then
		return Net.fail("LOCKED", "Это ещё пригодится")
	end
	local drops = LootCore.takeOut(inv, item, if count then math.min(count, item.count) else item.count)
	InventoryService.changed(s)
	local root = s.root :: BasePart
	-- не выбрасывать сквозь стену: предмет остаётся там, откуда его можно поднять
	local ahead = root.CFrame.LookVector * 3
	local blocked = Markers.raycast(root.Position, ahead, { s.character :: any, folder })
	local pos = if blocked then root.Position else root.Position + ahead
	LootService.createStash(pos, drops, 0, { kind = "Drop", lifetime = 600, label = itemName(drops[1].id) })
	return Net.ok(nil, "Выброшено")
end

-- ============================================================ окно обыска

local REACH = 14 -- подсказка срабатывает с девяти, запас на шаг назад
local MOST = 40 -- столько разных вещей помещается у убитого
local NO_ROOM = "Не влезает: рюкзак полон или слишком тяжёл"

-- Тайник, который игрок сейчас вправе перебирать.
local function opened(player: Player): (Session?, Stash?)
	local s = PlayerService.alive(player)
	local stash = viewing[player]
	if s == nil or stash == nil or s.held then
		return nil, nil
	end
	local root, holder = s.root, stash.holder
	if root == nil or holder.Parent == nil or not holder:IsA("PVInstance") then
		return nil, nil
	end
	if (root.Position - holder:GetPivot().Position).Magnitude > REACH then
		return nil, nil
	end
	if stash.chest then
		-- всегда из текущего профиля: после загрузки сохранения прежний список уже чужой
		s.profile.chest = s.profile.chest or {}
		stash.drops = s.profile.chest :: any
	end
	return s, stash
end

-- Тело, которое игрок сейчас обыскивает.
function LootService.searched(player: Player): Instance?
	local _, stash = opened(player)
	return if stash and stash.drag then stash.holder else nil
end

local function gone(): Types.ActionResult
	return Net.fail("TOO_FAR", "Отсюда уже не достать")
end

-- Итог действия: пустое тело закрывает окно, иначе клиент получает новый список.
local function settle(player: Player, stash: Stash, text: string): Types.ActionResult
	if bare(stash) then
		stash.close()
		if text ~= "" then
			PlayerService.notify(player, "Success", text)
		end
		return Net.ok(nil, text)
	end
	return Net.ok(viewOf(stash), text)
end

local function lootTake(player: Player, key: any, id: any, count: any): Types.ActionResult
	if type(key) ~= "number" or key ~= key or not Net.isString(id) or (count ~= nil and not Net.isCount(count)) then
		return Net.fail("INVALID_ARGS")
	end
	local s, stash = opened(player)
	if s == nil or stash == nil then
		return gone()
	end
	if key == 0 then
		if stash.weapon == nil or stash.weapon.drop.id ~= id then
			return Net.fail("NOT_FOUND", "Этого здесь уже нет")
		end
		local text = stash.takeWeapon(s)
		if text == "" then
			return Net.fail("OVERWEIGHT", NO_ROOM)
		end
		return settle(player, stash, "Взято: " .. text)
	end
	local drop = stash.drops[key]
	if drop == nil or drop.id ~= id then
		return Net.fail("NOT_FOUND", "Этого здесь уже нет")
	end
	local part = table.clone(drop)
	part.count = math.min(count or drop.count, drop.count)
	local rest, text = LootService.transfer(s, { part }, 0)
	local taken = part.count - (if rest[1] then rest[1].count else 0)
	if taken <= 0 then
		return Net.fail("OVERWEIGHT", NO_ROOM)
	end
	drop.count -= taken
	if drop.count <= 0 then
		table.remove(stash.drops, key)
	end
	return settle(player, stash, "Взято: " .. text)
end

-- Вынуть патроны, не забирая оружие. Не влезшие остаются в магазине.
local function lootUnload(player: Player, key: any, id: any): Types.ActionResult
	if type(key) ~= "number" or key ~= key or not Net.isString(id) then
		return Net.fail("INVALID_ARGS")
	end
	local s, stash = opened(player)
	if s == nil or stash == nil then
		return gone()
	end
	local drop: LootDrop? = if key == 0 then stash.weapon and stash.weapon.drop else stash.drops[key]
	if drop == nil or drop.id ~= id then
		return Net.fail("NOT_FOUND", "Этого здесь уже нет")
	end
	local ammo, loaded = LootCore.rounds(drop)
	if ammo == nil then
		return Net.fail("EMPTY", "Магазин пуст")
	end
	local rest, text = LootService.transfer(s, { { id = ammo, count = loaded } }, 0)
	if text == "" then
		return Net.fail("OVERWEIGHT", NO_ROOM)
	end
	drop.loaded = if rest[1] then rest[1].count else 0
	return settle(player, stash, "Взято: " .. text)
end

-- Прочитать запись о тайнике. Текст с подсказкой показывает StashService.
local function lootRead(player: Player): Types.ActionResult
	local s, stash = opened(player)
	if s == nil or stash == nil then
		return gone()
	end
	if not stash.note then
		return Net.fail("NOT_FOUND", "Записей больше нет")
	end
	stash.note = false
	local def = StashService.read(s)
	return settle(player, stash, if def then "" else "Ничего нового")
end

local function lootTakeAll(player: Player): Types.ActionResult
	local s, stash = opened(player)
	if s == nil or stash == nil then
		return gone()
	end
	if stash.chest then
		return Net.fail("INVALID_ARGS")
	end
	local read = stash.note
	if read then
		stash.note = false
		StashService.read(s)
	end
	local gun, noRoom = stash.takeWeapon(s)
	local rest, text, blocked = LootService.transfer(s, stash.drops, 0)
	stash.drops = rest
	local got = if gun ~= "" and text ~= "" then gun .. ", " .. text else gun .. text
	if got == "" then
		if read and #rest == 0 and stash.weapon == nil then
			return settle(player, stash, "")
		end
		return Net.fail("OVERWEIGHT", NO_ROOM)
	end
	return settle(
		player,
		stash,
		if blocked or noRoom then "Не всё влезло. Взято: " .. got else "Взято: " .. got
	)
end

local function lootPut(player: Player, uid: any, count: any): Types.ActionResult
	if not Net.isString(uid) or (count ~= nil and not Net.isCount(count)) then
		return Net.fail("INVALID_ARGS")
	end
	local s, stash = opened(player)
	if s == nil or stash == nil then
		return gone()
	end
	local inv = s.profile.inventory
	local item = InventoryCore.get(inv, uid)
	if item == nil then
		return Net.fail("NOT_FOUND", "Предмет не найден")
	end
	if Items.isKey(item.id) or (stash.chest and Items.isStory(item.id)) then
		return Net.fail("LOCKED", "Это ещё пригодится")
	end
	if InventoryCore.equippedSlotOf(inv, uid) then
		return Net.fail("EQUIPPED", "Сначала снимите это с себя")
	end
	if stash.chest then
		local want = math.min(count or item.count, item.count)
		local stored = Chest.store(stash.drops, inv, uid, count, Config.Chest.Size)
		if stored == 0 then
			return Net.fail("NO_SPACE", "Ящик полон")
		end
		InventoryService.changed(s)
		return Net.ok(
			viewOf(stash),
			if stored < want
				then "Ящик полон. Убрано ×" .. stored
				else "Убрано в ящик: " .. itemName(item.id)
		)
	end
	if #stash.drops >= MOST then
		return Net.fail("NO_SPACE", "Сюда больше не влезет")
	end
	local name = itemName(item.id)
	for _, drop in LootCore.takeOut(inv, item, if count then math.min(count, item.count) else item.count) do
		LootCore.put(stash.drops, drop)
	end
	InventoryService.changed(s)
	return Net.ok(viewOf(stash), "Положено: " .. name)
end

-- Личный ящик: у каждого игрока своё содержимое, открывается тем же окном, что обыск.
local function openChest(s: Session, inst: Instance)
	if s.held then
		PlayerService.notify(s.player, "Warning", "Сейчас на вас снаряжение арены")
		return
	end
	viewing[s.player] = {
		drops = {},
		money = 0,
		holder = inst,
		ownsHolder = false,
		note = false,
		chest = true,
		label = Markers.str(inst, "DisplayName", "Личный ящик") or "Личный ящик",
		endsAt = math.huge,
		close = function() end,
		takeWeapon = function()
			return "", false
		end,
	}
	local _, stash = opened(s.player)
	if stash then
		Net.send(s.player, "LootOpen", viewOf(stash))
	end
end

-- Загрузка или новая игра: открытый рюкзак остался в прежней жизни.
local function stopViewing(s: Session)
	if viewing[s.player] then
		viewing[s.player] = nil
		Net.send(s.player, "InteractionClosed")
	end
end

function LootService.init()
	local f = Instance.new("Folder")
	f.Name = "ZoneLoot"
	f.Parent = Workspace
	folder = f

	Net.onInvoke("DropItem", dropItem)
	Net.onInvoke("LootTake", lootTake)
	Net.onInvoke("LootUnload", lootUnload)
	Net.onInvoke("LootTakeAll", lootTakeAll)
	Net.onInvoke("LootPut", lootPut)
	Net.onInvoke("LootRead", lootRead)
	-- тот же канал слушает TraderService: у торговли и обыска одна кнопка «закрыть»
	Net.listen("CloseInteraction", function(player)
		viewing[player] = nil
	end)
	PlayerService.Removing:Connect(function(s)
		viewing[s.player] = nil
	end)
	PlayerService.Loaded:Connect(restoreBoxes)
	PlayerService.Reset:Connect(restoreBoxes)
	PlayerService.Reset:Connect(stopViewing)
	PlayerService.onBeforeSave(function(s)
		s.profile.boxes = boxesLeft()
	end)

	Markers.each(Tags.Chest, function(inst)
		local prompt = Markers.prompt(inst, {
			kind = "Search",
			action = "Открыть",
			object = Markers.str(inst, "DisplayName", "") or "",
		})
		if prompt then
			Markers.triggered(prompt, function(player)
				local s = PlayerService.alive(player)
				if s then
					openChest(s, inst)
				end
			end)
		end
	end)

	Markers.each(Tags.LootContainer, function(inst)
		local tableName = Markers.str(inst, "LootTable", "village_basic") or "village_basic"
		local c: Container = {
			inst = inst,
			tableName = tableName,
			respawn = Markers.num(inst, "RespawnSeconds", 900),
			contents = nil,
			money = 0,
			emptyUntil = 0,
			locked = Markers.bool(inst, "Locked", false),
			keyId = Markers.str(inst, "RequiredKeyId"),
		}
		containers[inst] = c
		local prompt = Markers.prompt(inst, {
			kind = "Search",
			action = if c.locked and c.keyId then "Открыть" else "Обыскать",
			object = Markers.str(inst, "DisplayName", "") or "",
			holdDuration = 0.6,
		})
		if prompt then
			Markers.triggered(prompt, function(player)
				searchContainer(c, player)
			end)
		end
	end, function(inst)
		containers[inst] = nil
	end)
end

-- Отошёл от тела или погиб — окно закрывается.
function LootService.start()
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player in table.clone(viewing) do
				if opened(player) == nil then
					viewing[player] = nil
					Net.send(player, "InteractionClosed")
				end
			end
		end
	end)
end

return LootService
