--!nocheck
-- Таблицы баланса по настоящим данным и формулам игры. Пишет docs/balance.md.
-- Запуск из корня, после scripts/check.ps1 (нужен свежий sourcemap.json): .tools/lune.exe run scripts/balance.luau
local fs = require("@lune/fs")
local H = require("../tests/harness")

local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
local Combat = H.module("ServerStorage.ZoneServer.Core.Combat")
local Loot = H.module("ServerStorage.ZoneServer.Core.Loot")
local Economy = H.module("ServerStorage.ZoneServer.Core.Economy")
local Npcs = H.module("ServerStorage.ZoneServer.Data.Npcs")
local LootTables = H.module("ServerStorage.ZoneServer.Data.LootTables")
local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
local rng = H.rng(20261226)

local out = {}
local function line(s)
	table.insert(out, s or "")
end
local function row(cells)
	line("| " .. table.concat(cells, " | ") .. " |")
end
local function head(cells)
	row(cells)
	line("|" .. string.rep("---|", #cells))
end

local DISTANCE = 40
local GUNS = {
	"pistol_vektor",
	"pistol_hawk",
	"smg_kestrel",
	"shotgun_hound",
	"shotgun_chaser",
	"rifle_aks74u",
	"rifle_kvr",
	"rifle_tr301",
	"rifle_val",
	"rifle_vintar",
	"dmr_lance",
	"mg_pkm",
	"rifle_gauss",
}
local LAUNCHERS = { "launcher_rg6", "launcher_rpg7" }
local TARGETS = { "mut_gnawer", "bandit_raider", "military_patrol", "mut_tusker", "choir_exo", "mut_behemoth" }

-- Сколько выстрелов (все дробины попали) и сколько секунд от первого выстрела, с перезарядками.
local function kill(gun, ammo, npc, headshot)
	local w = Combat.loadout(gun.weapon, ammo.ammo)
	local force, depth = Combat.bite(ammo.ammo, w.pierce, npc.kind == "Human", npc.protection)
	local dmg = Combat.firearmDamage(w, ammo.ammo, 1, DISTANCE, headshot) * (w.pellets or 1) * force
	local real = Combat.mitigate(dmg, "Bullet", npc.protection, depth)
	local shots = math.max(1, math.ceil((npc.health - 1) / real + 1e-6)) -- остаток меньше единицы — смерть
	local reloads = math.floor((shots - 1) / w.magazine)
	return shots, (shots - 1) * 60 / w.rpm + reloads * w.reloadTime
end

line("# Баланс: цифры из игры")
line()
line("Собрано `scripts/balance.luau` по тем же модулям, что считает сервер. Это расчёт, а не плейтест: промахи игрока, укрытия и бегство врагов не учтены.")
line()
line(("## Убойность: выстрелов в корпус / в голову с %d studs, оружие целое, обычный патрон"):format(DISTANCE))
line()
line("В скобках: секунды стрельбы в корпус.")
line()
local cells = { "Оружие" }
for _, id in TARGETS do
	table.insert(cells, Npcs.get(id).name)
end
table.insert(cells, "Патронов на рейдера, ₽")
head(cells)
for _, id in GUNS do
	local gun = Items.get(id)
	local ammo = Items.get(gun.weapon.ammoTypes[1])
	local r = { gun.name }
	local cost = 0
	for _, t in TARGETS do
		local shots, time = kill(gun, ammo, Npcs.get(t), false)
		local heads = kill(gun, ammo, Npcs.get(t), true)
		table.insert(r, ("%d / %d (%.1f)"):format(shots, heads, time))
		if t == "bandit_raider" then
			cost = shots * ammo.basePrice
		end
	end
	table.insert(r, tostring(cost))
	row(r)
end
line()

line("## Второй вид патронов")
line()
line(
	("Выстрелов в корпус с %d studs: обычными → бронебойными (у дробовиков картечью → пулей). В скобках: цена этих патронов, ₽."):format(
		DISTANCE
	)
)
line()
local AGAINST = { "bandit_raider", "military_patrol", "choir_exo", "mut_tusker", "mut_behemoth" }
cells = { "Оружие" }
for _, id in AGAINST do
	table.insert(cells, Npcs.get(id).name)
end
head(cells)
for _, id in GUNS do
	local gun = Items.get(id)
	local types = gun.weapon.ammoTypes
	if types[2] then
		local plain, hard = Items.get(types[1]), Items.get(types[2])
		local r = { gun.name }
		for _, t in AGAINST do
			local a, b = kill(gun, plain, Npcs.get(t), false), kill(gun, hard, Npcs.get(t), false)
			table.insert(r, ("%d → %d (%d → %d)"):format(a, b, a * plain.basePrice, b * hard.basePrice))
		end
		row(r)
	end
end
line()

line("## Живучесть игрока: секунды до смерти от одного стрелка")
line()
line(("Дистанция %d studs, 100 здоровья, игрок стоит на месте. Среднее по шансу попадания, без кровотечения."):format(DISTANCE))
line()
local SUITS = { "", "armor_jacket", "armor_drifter", "armor_raincoat", "armor_garrison", "armor_assault", "armor_exo" }
cells = { "Враг" }
for _, id in SUITS do
	table.insert(cells, if id == "" then "без костюма" else Items.get(id).name)
end
head(cells)
for _, id in { "bandit_scout", "bandit_raider", "military_patrol", "choir_exo" } do
	local a = Npcs.get(id)
	local atk = a.attack
	local chance = atk.accuracy * (1 - 0.5 * math.min(1, DISTANCE / atk.range))
	local r = { a.name }
	for _, suit in SUITS do
		local prot = if suit == "" then nil else Items.get(suit).armor.protection
		local hit = Combat.mitigate(atk.damage, atk.damageType, prot, 0) * (atk.pellets or 1)
		table.insert(r, ("%.1f"):format(100 / hit / chance * atk.cooldown))
	end
	row(r)
end
line()

-- Средняя выручка с одного броска таблицы: деньги плюс продажа всего, что можно продать.
local ROLLS = 4000
local function worth(name, ratio)
	local tbl = LootTables.get(name)
	local total = 0
	for _ = 1, ROLLS do
		local drops, money = Loot.roll(tbl, rng)
		total += money
		for _, d in drops do
			local def = Items.get(d.id)
			total += Economy.sellPrice(def, d.condition, ratio, "Neutral") * d.count
		end
	end
	return total / ROLLS
end
-- Ящики на карте 26.12.2026: таблица, сколько штук, через сколько секунд наполняются снова.
local BOXES = {
	{ "village_basic", 4, 600 }, { "village_stash", 7, 1000 }, { "railway_cargo", 5, 700 }, { "medical_box", 1, 600 },
	{ "scrap_tech", 3, 880 }, { "swamp_cache", 3, 880 }, { "factory_industrial", 3, 1070 }, { "forest_hunter", 2, 1150 },
	{ "residential_apartment", 11, 1200 }, { "military_armory", 5, 1180 }, { "lab_classified", 2, 1200 },
	{ "central_legendary", 3, 1200 }, { "locked_armory", 1, 900 }, { "locked_lab", 1, 1200 }, { "locked_ship", 1, 1200 }, { "locked_store", 1, 1200 },
}
line("## Урон оружия")
line()
line("Целое оружие, обычный патрон, вблизи, без брони цели. Второе число: попадание в голову.")
line()
head({ "Оружие", "Урон в тело", "Урон в голову", "Выстрелов в минуту" })
for _, id in { "knife_field", table.unpack(GUNS) } do
	local d = Items.get(id)
	local w = d.weapon
	local ammo = w.ammoTypes and Items.get(w.ammoTypes[1]).ammo
	local n = w.pellets or 1
	row({
		d.name,
		("%.0f"):format(Combat.firearmDamage(w, ammo, 1, 0, false) * n),
		("%.0f"):format(Combat.firearmDamage(w, ammo, 1, 0, true) * n),
		tostring(w.rpm),
	})
end
line()
line("## Гранатомёты")
line()
line("Урон взрыва в центре, к краю радиуса падает до нуля. Точность и голова не важны.")
line()
head({ "Оружие", "Урон в центре", "Радиус, studs", "Зарядов", "Перезарядка, с" })
for _, id in LAUNCHERS do
	local d = Items.get(id)
	local w = d.weapon
	row({ d.name, tostring(w.damage), tostring(w.launch.radius), tostring(w.magazine), tostring(w.reloadTime) })
end
line()
line("## Здоровье врагов")
line()
head({ "Кто", "Здоровье", "Защита от пуль" })
local everyone = {}
for _, a in Npcs.all() do
	table.insert(everyone, a)
end
table.sort(everyone, function(a, b)
	return if a.health == b.health then a.id < b.id else a.health < b.health
end)
for _, a in everyone do
	row({
		a.name,
		tostring(a.health),
		("%.0f %%"):format(((a.protection and a.protection.Bullet) or 0) * 100),
	})
end
line()

line("## Доход с ящиков")
line()
line("Продажа торговцу с долей 0,5 и общим множителем скупки `Economy.SellPriceScale`, отношение нейтральное.")
line()
head({ "Таблица", "Ящиков", "Выручка с одного, ₽", "Со всех за обход, ₽" })
local sum = 0
for _, b in BOXES do
	local v = worth(b[1], 0.5)
	sum += v * b[2]
	row({ "`" .. b[1] .. "`", tostring(b[2]), ("%.0f"):format(v), ("%.0f"):format(v * b[2]) })
end
row({ "всего", "53", "", ("%.0f"):format(sum) })
line()

line("## Доход с убитых")
line()
line("Без оружия из рук: его можно снять отдельно.")
line()
head({ "Кто", "Выручка с тела, ₽", "Оружие в руках, ₽" })
for _, id in { "mut_gnawer", "mut_howler", "mut_tusker", "mut_behemoth", "bandit_scout", "bandit_raider", "military_patrol", "choir_exo" } do
	local a = Npcs.get(id)
	local gun = a.attack.weaponId and Items.get(a.attack.weaponId)
	row({
		a.name,
		if a.lootTable then ("%.0f"):format(worth(a.lootTable, 0.5)) else "—",
		if gun then tostring(Economy.sellPrice(gun, 0.55, 0.5, "Neutral")) else "—",
	})
end
line()

local story, side = 0, 0
for _, q in Quests.all() do
	if q.id:match("^story_1[01]") == nil and q.story then
		story += q.rewards.money or 0
	elseif not q.story then
		side += q.rewards.money or 0
	end
end
line("## Доход с заданий")
line()
line(("Сюжет до развилки: %d ₽. Развилка с концовкой: ещё 12 500–20 000 ₽. Разовые побочные: %d ₽."):format(story, side))
line()
local S = Config.Survival
line("## Еда и вода")
line()
line(("Сытость кончается за %.0f мин, вода за %.0f мин (бег ускоряет)."):format(100 / S.FoodDecayPerSecond / 60, 100 / S.WaterDecayPerSecond / 60))

fs.writeFile("docs/balance.md", table.concat(out, "\n") .. "\n")
print(table.concat(out, "\n"))
