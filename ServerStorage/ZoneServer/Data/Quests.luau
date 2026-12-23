--!strict
-- Сюжетные и побочные задания. Оригинальный сюжет.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Zone.Shared.Types)

type QuestDef = Types.QuestDef

local defs: { [string]: QuestDef } = {}
local order: { string } = {}

local function add(q: QuestDef)
	assert(defs[q.id] == nil, "duplicate quest " .. q.id)
	defs[q.id] = q
	table.insert(order, q.id)
end

-- ============================================================ сюжет: «Тихий сигнал»

add({
	id = "story_01_first_steps",
	title = "Первые шаги",
	description = "Яков говорит, что грызуны совсем обнаглели и подходят к самому лагерю. Проредите стаю — и он поверит, что из вас выйдет толк.",
	giver = "trader_yakov",
	story = true,
	objectives = {
		{ kind = "Kill", target = "mut_gnawer", count = 3, text = "Убить грызунов" },
	},
	rewards = {
		money = 400,
		items = { { id = "med_kit", count = 2 }, { id = "ammo_9x18", count = 30 } },
		reputation = { Drifters = 50 },
	},
})

add({
	id = "story_02_depot",
	title = "Разведка депо",
	description = "У старого депо засели падальщики и грабят всех, кто идёт к лагерю. Доберитесь до депо и разберитесь с ними.",
	giver = "trader_yakov",
	story = true,
	requires = { "story_01_first_steps" },
	objectives = {
		{ kind = "Reach", target = "railway_station", count = 1, text = "Добраться до депо" },
		{ kind = "Kill", target = "faction:Scavengers", count = 3, text = "Убить падальщиков" },
	},
	rewards = {
		money = 900,
		items = { { id = "shotgun_hound", count = 1 }, { id = "ammo_12g", count = 24 } },
		reputation = { Drifters = 80 },
	},
})

add({
	id = "story_03_first_artifact",
	title = "Дар Зоны",
	description = "Яков хочет проверить, умеете ли вы работать у аномалий. Найдите и принесите любой артефакт. Не лезьте в аномалию без нужды.",
	giver = "trader_yakov",
	story = true,
	requires = { "story_02_depot" },
	consumeCollected = true,
	objectives = {
		{ kind = "Collect", target = "category:Artifact", count = 1, text = "Принести артефакт" },
	},
	rewards = {
		money = 1500,
		items = { { id = "armor_drifter", count = 1 } },
		reputation = { Drifters = 100 },
	},
})

add({
	id = "story_04_the_storm",
	title = "Пережить бурю",
	description = "Скоро грянет выброс. Найдите укрытие, переждите его и возвращайтесь к Якову. Он хочет рассказать о сигнале.",
	giver = "trader_yakov",
	story = true,
	requires = { "story_03_first_artifact" },
	objectives = {
		{ kind = "Event", target = "EmissionSurvived", count = 1, text = "Пережить выброс" },
		{ kind = "Talk", target = "trader_yakov", count = 1, text = "Поговорить с Яковом" },
	},
	rewards = {
		money = 1200,
		items = { { id = "helmet_gasmask", count = 1 }, { id = "med_antirad", count = 2 } },
		reputation = { Drifters = 120 },
	},
})

add({
	id = "story_05_signal",
	title = "Тихий сигнал",
	description = "Связист Гена ловит странную передачу со стороны вышки. Почините ретранслятор, чтобы понять, откуда она идёт.",
	giver = "giver_tower",
	story = true,
	requires = { "story_04_the_storm" },
	objectives = {
		{ kind = "Interact", target = "tower_relay", count = 1, text = "Починить ретранслятор на вышке" },
	},
	rewards = {
		money = 2000,
		items = { { id = "rifle_kvr", count = 1 }, { id = "ammo_545", count = 60 } },
		reputation = { Drifters = 150 },
	},
})

-- ============================================================ побочные

add({
	id = "side_hides",
	title = "Шкуры на выделку",
	description = "Якову нужны шкуры грызунов. Платит честно, берёт всегда.",
	giver = "trader_yakov",
	story = false,
	repeatable = true,
	consumeCollected = true,
	objectives = {
		{ kind = "Collect", target = "loot_hide", count = 3, text = "Принести шкуры грызунов" },
	},
	rewards = { money = 350, reputation = { Drifters = 15 } },
})

add({
	id = "side_scav_bounty",
	title = "Награда за падальщиков",
	description = "Каждый убитый падальщик — меньше ограбленных новичков. Яков платит за работу.",
	giver = "trader_yakov",
	story = false,
	repeatable = true,
	requires = { "story_01_first_steps" },
	objectives = {
		{ kind = "Kill", target = "faction:Scavengers", count = 5, text = "Убить падальщиков" },
	},
	rewards = { money = 700, items = { { id = "ammo_9x18", count = 40 } }, reputation = { Drifters = 30 } },
})

add({
	id = "side_medkits",
	title = "Лекарства для лагеря",
	description = "Фельдшеру Нике не хватает аптечек. Принесите пару — она отблагодарит препаратами от радиации.",
	giver = "giver_medic",
	story = false,
	repeatable = true,
	consumeCollected = true,
	objectives = {
		{ kind = "Collect", target = "med_kit", count = 2, text = "Принести аптечки" },
	},
	rewards = { items = { { id = "med_antirad", count = 2 } }, money = 150, reputation = { Drifters = 40, Researchers = 20 } },
})

add({
	id = "side_tusker_hunt",
	title = "Охота на секача",
	description = "Секач повадился к ручью и уже покалечил двоих. Убейте зверя и принесите клык как доказательство.",
	giver = "giver_medic",
	story = false,
	consumeCollected = true,
	objectives = {
		{ kind = "Kill", target = "mut_tusker", count = 1, text = "Убить секача" },
		{ kind = "Collect", target = "loot_tusk", count = 1, text = "Принести клык" },
	},
	rewards = { money = 900, items = { { id = "med_kit_army", count = 1 } }, reputation = { Drifters = 60 } },
})

add({
	id = "side_lab_samples",
	title = "Образцы для лаборатории",
	description = "Доктор Вельц изучает влияние Зоны на живые ткани. Ему нужны клыки мутантов.",
	giver = "trader_lab",
	story = false,
	repeatable = true,
	consumeCollected = true,
	objectives = {
		{ kind = "Collect", target = "loot_tusk", count = 2, text = "Принести клыки" },
	},
	rewards = { money = 600, reputation = { Researchers = 50 } },
})

local Quests = {}

function Quests.get(id: string): QuestDef?
	return defs[id]
end

function Quests.all(): { [string]: QuestDef }
	return defs
end

function Quests.order(): { string }
	return order
end

-- Квесты, которые выдаёт данный NPC (в порядке объявления).
function Quests.byGiver(giverId: string): { QuestDef }
	local out = {}
	for _, id in order do
		local q = defs[id]
		if q.giver == giverId then
			table.insert(out, q)
		end
	end
	return out
end

return Quests
