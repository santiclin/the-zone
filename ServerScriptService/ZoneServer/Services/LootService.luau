--!strict
-- Лут: контейнеры карты, тайники (трупы, выброшенное, тайник после смерти, сброс припасов).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Zone.Shared
local Tags = require(Shared.Tags)
local Items = require(Shared.Items)

local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local LootCore = require(ServerStorage.ZoneServer.Core.Loot)
local LootTables = require(ServerStorage.ZoneServer.Data.LootTables)
local Keys = require(ServerStorage.ZoneServer.Data.Keys)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Metrics = require(Lib.Metrics)
local Markers = require(Lib.Markers)
local StashLook = require(Lib.StashLook)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)

type Session = PlayerService.Session
type LootDrop = LootCore.LootDrop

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
			partial = true,
		})
		if ok and added > 0 then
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

function LootService.createStash(position: Vector3?, drops: { LootDrop }, money: number, opts: StashOptions): Instance?
	if #drops == 0 and money <= 0 and opts.weapon == nil then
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
	}
	local prompt = Markers.prompt(holder, {
		kind = "Search",
		action = if opts.kind == "Drop" or opts.kind == "Ground" then "Подобрать" else "Обыскать",
		object = opts.label or "",
		holdDuration = if opts.kind == "Corpse" or opts.kind == "Supply" then 0.8 else 0.3,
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
		if stash.ownsHolder then
			holder:Destroy()
		end
	end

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
			holdDuration = 0.3,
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
				if stash.weapon == nil and #stash.drops == 0 and stash.money <= 0 then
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

local function searchContainer(c: Container, player: Player)
	local s = PlayerService.alive(player)
	if s == nil then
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
	local n = if count then math.min(count, item.count) else item.count
	local drop: LootDrop =
		{ id = item.id, count = n, condition = item.condition, mods = item.mods, upgrades = item.upgrades }
	local loaded, loadedAmmo = item.loaded or 0, item.loadedAmmo
	InventoryCore.remove(inv, uid, n)
	local drops: { LootDrop } = { drop }
	-- патроны из магазина возвращаются в рюкзак, а что не влезло — ложится рядом с оружием
	if loaded > 0 and loadedAmmo then
		local _, _, _, added = InventoryCore.add(inv, loadedAmmo, loaded, { force = true, partial = true })
		if added < loaded then
			table.insert(drops, { id = loadedAmmo, count = loaded - added })
		end
	end
	InventoryService.changed(s)
	local root = s.root :: BasePart
	-- не выбрасывать сквозь стену: предмет остаётся там, откуда его можно поднять
	local ahead = root.CFrame.LookVector * 3
	local blocked = Markers.raycast(root.Position, ahead, { s.character :: any, folder })
	local pos = if blocked then root.Position else root.Position + ahead
	LootService.createStash(pos, drops, 0, { kind = "Drop", lifetime = 600, label = itemName(drop.id) })
	return Net.ok(nil, "Выброшено")
end

function LootService.init()
	local f = Instance.new("Folder")
	f.Name = "ZoneLoot"
	f.Parent = Workspace
	folder = f

	Net.onInvoke("DropItem", dropItem)
	PlayerService.Loaded:Connect(restoreBoxes)
	PlayerService.Reset:Connect(restoreBoxes)
	PlayerService.onBeforeSave(function(s)
		s.profile.boxes = boxesLeft()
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

function LootService.start() end

return LootService
