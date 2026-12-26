--!strict
-- Создание, миграция и санитизация профиля игрока.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)

local InventoryCore = require(script.Parent.Inventory)
local Survival = require(script.Parent.Survival)
local ReputationCore = require(script.Parent.Reputation)
local QuestLogic = require(script.Parent.QuestLogic)
local ALife = require(script.Parent.ALife)
local War = require(script.Parent.War)
local Endings = require(game:GetService("ServerStorage").ZoneServer.Data.Endings)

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
		respawnPoint = nil,
		introSeen = false,
		playTime = 0,
		deaths = 0,
		kills = {},
		createdAt = now,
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
	return {
		version = Config.Data.ProfileVersion,
		stats = Survival.sanitize(raw.stats),
		inventory = InventoryCore.sanitize(raw.inventory),
		quests = QuestLogic.sanitize(raw.quests, getQuest),
		reputation = ReputationCore.sanitize(raw.reputation),
		respawnPoint = if type(raw.respawnPoint) == "string" then raw.respawnPoint else nil,
		introSeen = raw.introSeen ~= false, -- в прежних сохранениях поля нет: игра уже начата
		playTime = if type(raw.playTime) == "number" then math.max(0, raw.playTime) else 0,
		deaths = if type(raw.deaths) == "number" then math.max(0, math.floor(raw.deaths)) else 0,
		kills = kills,
		createdAt = if type(raw.createdAt) == "number" then raw.createdAt else now,
		ending = if type(raw.ending) == "string" and Endings.get(raw.ending) then raw.ending else nil,
		alife = ALife.sanitize(raw.alife),
		points = War.sanitize(raw.points),
	}
end

return Profile
