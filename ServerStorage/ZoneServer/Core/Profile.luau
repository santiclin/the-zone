--!strict
-- Создание, миграция и санитизация профиля игрока.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)
local Prefs = require(Shared.Prefs)
local Difficulty = require(Shared.Difficulty)

local InventoryCore = require(script.Parent.Inventory)
local Survival = require(script.Parent.Survival)
local ReputationCore = require(script.Parent.Reputation)
local QuestLogic = require(script.Parent.QuestLogic)
local Finale = require(script.Parent.Finale)
local Karma = require(script.Parent.Karma)
local ALife = require(script.Parent.ALife)
local War = require(script.Parent.War)
local Rating = require(script.Parent.Rating)
local People = require(script.Parent.People)
local Trek = require(script.Parent.Trek)
local AnomalyField = require(script.Parent.AnomalyField)
local Endings = require(game:GetService("ServerStorage").ZoneServer.Data.Endings)
local Leaders = require(game:GetService("ServerStorage").ZoneServer.Data.Leaders)
local Ringleaders = require(game:GetService("ServerStorage").ZoneServer.Data.Ringleaders)
local StashesCore = require(script.Parent.Stashes)
local Chest = require(script.Parent.Chest)
local Stashes = require(game:GetService("ServerStorage").ZoneServer.Data.Stashes)

type ProfileData = Types.ProfileData

export type KitEntry = { id: string, count: number, equip: boolean?, condition: number? }

local Profile = {}

-- Стартовый набор новичка.
Profile.StarterKit = {
	{ id = "knife_field", count = 1, equip = true },
	{ id = "pistol_vektor", count = 1, equip = true, condition = 0.85 },
	{ id = "ammo_9x18", count = 40 },
	{ id = "armor_jacket", count = 1, equip = true, condition = 0.9 },
	{ id = "med_bandage", count = 3 },
	{ id = "med_kit", count = 2 },
	{ id = "food_bread", count = 2 },
	{ id = "drink_water", count = 2 },
	{ id = "tool_bolt", count = 15 },
} :: { KitEntry }

function Profile.new(now: number): ProfileData
	local inv = InventoryCore.new(Config.Inventory.StartingMoney)
	for _, entry in Profile.StarterKit do
		local ok, _, uids = InventoryCore.add(inv, entry.id, entry.count, { condition = entry.condition, force = true })
		if ok and entry.equip and uids[1] then
			InventoryCore.equip(inv, uids[1])
		end
	end
	-- пистолет активен и заряжен
	local pistol = inv.equipment["Secondary"]
	if pistol then
		local item = inv.items[pistol]
		item.loaded = 8
		item.loadedAmmo = "ammo_9x18"
		inv.activeWeapon = "Secondary"
	end
	return {
		version = Config.Data.ProfileVersion,
		stats = Survival.newStats(),
		inventory = inv,
		quests = QuestLogic.newLog(),
		reputation = ReputationCore.new(),
		karma = 0,
		rating = 0,
		respawnPoint = nil,
		introSeen = false,
		playTime = 0,
		deaths = 0,
		kills = {},
		createdAt = now,
		prefs = Prefs.default(),
		difficulty = Difficulty.DEFAULT,
	}
end

-- Миграции по версиям. Каждая функция принимает сырые данные версии N и возвращает N+1.
local migrations: { [number]: (any) -> any } = {
	-- 1 → 2: добавлены необязательные поля ending и alife
	[1] = function(raw)
		return raw
	end,
	-- 2 → 3: ключи. Поля прежние, заслуженные ключи при входе выдаёт QuestService;
	-- номер вырос, чтобы старая сборка не выбросила из рюкзака незнакомые ей предметы
	[2] = function(raw)
		return raw
	end,
	-- 3 → 4: необязательные upgrades у предметов и points. Без них всё как прежде
	[3] = function(raw)
		return raw
	end,
	-- 4 → 5: необязательные saves, nests и boxes
	[4] = function(raw)
		return raw
	end,
	-- 5 → 6: ручных ячеек пять, прежняя единственная стала первой; необязательные prefs
	[5] = function(raw)
		local saves = raw.saves
		if type(saves) == "table" and saves.manual ~= nil then
			saves.manual1 = saves.manual1 or saves.manual
			saves.manual = nil
		end
		return raw
	end,
	-- 6 → 7: необязательная karma и новые задания в середине сюжета (QuestLogic.catchUp)
	[6] = function(raw)
		return raw
	end,
	-- 7 → 8: бой финала стал в четыре раза длиннее. Законченный остаётся законченным, начатый сохраняет свою долю
	[7] = function(raw)
		local active = if type(raw.quests) == "table" then raw.quests.active else nil
		local refusal = if type(active) == "table" then active.main_refusal else nil
		local progress = if type(refusal) == "table" then refusal.progress else nil
		if type(progress) == "table" and type(progress[1]) == "number" then
			progress[1] *= 4
		end
		return raw
	end,
	-- 8 → 9: необязательный chest. Номер вырос, чтобы старая сборка не стёрла сложенное в ящик
	[8] = function(raw)
		return raw
	end,
}

-- Прежние id архетипов в счётчике убийств.
local renamedKills: { [string]: string } = {
	rookie_stalker = "rookie_drifter",
	veteran_stalker = "veteran_drifter",
	campfire_stalker = "campfire_drifter",
}

-- Профиль записан более новой сборкой. Его нельзя ни очищать, ни сохранять: потеряются новые поля.
function Profile.isNewer(raw: any): boolean
	return type(raw) == "table" and type(raw.version) == "number" and raw.version > Config.Data.ProfileVersion
end

function Profile.migrate(raw: any): any
	if type(raw) ~= "table" then
		return raw
	end
	local v = if type(raw.version) == "number" then raw.version else 1
	while v < Config.Data.ProfileVersion do
		local step = migrations[v]
		if step then
			raw = step(raw)
		end
		v += 1
		raw.version = v
	end
	return raw
end

-- Числа по строковым ключам: живые в логовах, остаток времени у ящиков.
local function numbers(raw: any, most: number, limit: number): { [string]: number }?
	if type(raw) ~= "table" then
		return nil
	end
	local out: { [string]: number } = {}
	local n = 0
	for k, v in raw do
		if type(k) == "string" and #k <= 80 and type(v) == "number" and v == v and n < limit then
			out[k] = math.clamp(math.floor(v), 0, most)
			n += 1
		end
	end
	return out
end

Profile.Slots = { "manual1", "manual2", "manual3", "manual4", "manual5", "quick", "auto", "finale" }

-- Слепки проверяются только снаружи: сам профиль внутри чистится при загрузке.
local function slots(raw: any): { [string]: Types.SaveSlot }?
	if type(raw) ~= "table" then
		return nil
	end
	local out: { [string]: Types.SaveSlot } = {}
	for _, kind in Profile.Slots do
		local r = raw[kind]
		if type(r) == "table" and type(r.at) == "number" and type(r.data) == "table" then
			local pos: { number }? = nil
			if type(r.pos) == "table" then
				local x, y, z = r.pos[1], r.pos[2], r.pos[3]
				if type(x) == "number" and type(y) == "number" and type(z) == "number" and x + y + z == x + y + z then
					pos = { x, y, z }
				end
			end
			if kind == "finale" then
				r.data.ending = nil -- перед развязкой ничего ещё не решено, даже если история уже кончалась раньше
			end
			out[kind] = {
				at = r.at,
				place = if type(r.place) == "string" then r.place else nil,
				pos = pos,
				hour = if type(r.hour) == "number" then math.clamp(r.hour, 0, 24) else nil,
				data = r.data,
			}
		end
	end
	return if next(out) then out else nil
end

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = copy(v)
	end
	return out
end

-- Профиль из слепка. Сам слепок не меняется: к нему можно вернуться ещё раз.
function Profile.open(slot: Types.SaveSlot, getQuest: (string) -> Types.QuestDef?, now: number): ProfileData
	local data = copy(slot.data)
	data.saves = nil
	data.prefs = nil
	return Profile.sanitize(data, getQuest, now)
end

function Profile.sanitize(raw: any, getQuest: (string) -> Types.QuestDef?, now: number): ProfileData
	if type(raw) ~= "table" then
		return Profile.new(now)
	end
	raw = Profile.migrate(raw)
	local kills: { [string]: number } = {}
	if type(raw.kills) == "table" then
		for k, v in raw.kills do
			if type(k) == "string" and type(v) == "number" then
				local id = renamedKills[k] or k
				kills[id] = (kills[id] or 0) + math.max(0, math.floor(v))
			end
		end
	end
	local quests = QuestLogic.sanitize(raw.quests, getQuest)
	local ending: string? = if type(raw.ending) == "string" and Endings.get(raw.ending) then raw.ending else nil
	Finale.close(quests, ending)
	return {
		version = Config.Data.ProfileVersion,
		stats = Survival.sanitize(raw.stats),
		inventory = InventoryCore.sanitize(raw.inventory),
		quests = quests,
		reputation = ReputationCore.sanitize(raw.reputation),
		karma = Karma.sanitize(raw.karma, quests),
		rating = Rating.sanitize(raw.rating, kills, quests, getQuest),
		people = People.sanitize(raw.people),
		respawnPoint = if type(raw.respawnPoint) == "string" then raw.respawnPoint else nil,
		introSeen = raw.introSeen ~= false, -- в прежних сохранениях поля нет: игра уже начата
		playTime = if type(raw.playTime) == "number" then math.max(0, raw.playTime) else 0,
		deaths = if type(raw.deaths) == "number" then math.max(0, math.floor(raw.deaths)) else 0,
		kills = kills,
		createdAt = if type(raw.createdAt) == "number" then raw.createdAt else now,
		ending = ending,
		fallen = Leaders.sanitize(raw.fallen),
		alife = ALife.sanitize(raw.alife),
		points = War.sanitize(raw.points),
		nests = numbers(raw.nests, 12, 400),
		trophies = Ringleaders.sanitize(raw.trophies),
		boxes = numbers(raw.boxes, 86400, 400),
		chest = Chest.sanitize(raw.chest, Config.Chest.Size),
		stashes = StashesCore.sanitize(raw.stashes, function(id)
			return Stashes.get(id) ~= nil
		end),
		camps = Trek.sanitize(raw.camps),
		anomalyTurn = AnomalyField.sanitize(raw.anomalyTurn),
		saves = slots(raw.saves),
		prefs = Prefs.sanitize(raw.prefs),
		difficulty = Difficulty.get(raw.difficulty).id,
	}
end

return Profile
