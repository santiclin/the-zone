--!strict
-- События Зоны: что может случиться, где, при каких условиях и чем кончается. Проводит их EventService.
-- Деньги события не дают: только вещи, репутацию и рейтинг. %s в text — название места.

export type Side = { archetype: string, count: number, faction: string? }
export type Site = { name: string, region: string, x: number, y: number, z: number }

export type EventDef = {
	id: string,
	-- Drop — контейнер, Pack — стая идёт на игрока, Clash — свои против врагов, Raid — налёт на пост,
	-- Lair — логово, Crash — обломки с охраной, Surge — всплеск аномалий, Hunters — погоня за игроком
	kind: "Drop" | "Pack" | "Clash" | "Raid" | "Lair" | "Crash" | "Surge" | "Hunters",
	title: string,
	glyph: string,
	text: string, -- сообщение по радио
	hint: string, -- строка в КПК: что там делать
	done: string?, -- чем кончилось хорошо
	failed: string?, -- и чем плохо, в том числе без игрока
	weight: number,
	cooldown: number, -- не повторяется столько секунд
	life: number,
	maxTier: number, -- дальше этого уровня опасности не случается
	after: string?, -- задание, до которого рано
	minScore: number?, -- рейтинг игрока
	night: boolean?, -- true — только ночью, false — только днём
	near: number?, -- как далеко от игрока, studs
	far: number?,
	sites: { Site }?, -- свои места; без них — метки Zone_EventPoint
	friends: { Side }?,
	foes: { { Side } }?, -- один из составов
	rivals: number?, -- Drop: вероятность, что за грузом придёт кто-то ещё
	loot: string?, -- таблица: что лежит на месте
	gift: string?, -- таблица: чем благодарят
	reputation: { [string]: number }?,
	deed: number?, -- общая репутация
	score: number,
}

local FIRST = "story_01_first_steps"
local MIN = 60

local defs: { EventDef } = {
	{
		id = "supply_drop",
		kind = "Drop",
		title = "Сброс припасов",
		glyph = "stash",
		text = "%s: с вертолёта сбросили контейнер с припасами",
		hint = "Контейнер открыт для всех. За ним могут прийти и другие",
		weight = 10,
		cooldown = 10 * MIN,
		life = 8 * MIN,
		maxTier = 4,
		near = 120,
		far = 750,
		rivals = 0.45,
		foes = { { { archetype = "bandit_scout", count = 3 } }, { { archetype = "bandit_raider", count = 2 } } },
		loot = "supply_drop",
		score = 10,
	},
	{
		id = "mutant_pack",
		kind = "Pack",
		title = "Стая рядом",
		glyph = "skull",
		text = "Где-то рядом воет стая",
		hint = "Зверьё взяло ваш след. Встретьте его там, где есть куда отступить",
		weight = 7,
		cooldown = 15 * MIN,
		life = 5 * MIN,
		maxTier = 5,
		after = FIRST,
		score = 0,
	},
	{
		id = "sos_mutants",
		kind = "Clash",
		title = "Сигнал бедствия",
		glyph = "health",
		text = "%s: группа бродяг просит помощи, их окружает зверьё",
		hint = "Отбейте бродяг, пока кто-то из них жив",
		done = "Бродяги отбились. Без вас их бы сожрали",
		failed = "Группа, которая звала на помощь, больше не отвечает",
		weight = 9,
		cooldown = 14 * MIN,
		life = 9 * MIN,
		maxTier = 3,
		after = FIRST,
		near = 170,
		far = 650,
		friends = { { archetype = "rookie_drifter", count = 2 } },
		foes = {
			{ { archetype = "mut_howler", count = 4 } },
			{ { archetype = "mut_gnawer", count = 5 } },
			{ { archetype = "mut_tusker", count = 2 } },
		},
		gift = "event_thanks",
		reputation = { Drifters = 40 },
		deed = 10,
		score = 35,
	},
	{
		id = "sos_bandits",
		kind = "Clash",
		title = "Засада",
		glyph = "health",
		text = "%s: бандиты зажали двоих бродяг и ждут, когда у тех кончатся патроны",
		hint = "Зайдите бандитам в спину, пока бродяги держатся",
		done = "Засада перебита, бродяги живы",
		failed = "Бандиты дождались своего. Бродяг больше нет",
		weight = 9,
		cooldown = 14 * MIN,
		life = 9 * MIN,
		maxTier = 3,
		after = FIRST,
		near = 170,
		far = 650,
		friends = { { archetype = "veteran_drifter", count = 2 } },
		foes = { { { archetype = "bandit_scout", count = 4 } }, { { archetype = "bandit_raider", count = 3 } } },
		gift = "event_thanks",
		reputation = { Drifters = 40 },
		deed = 10,
		score = 40,
	},
	{
		id = "sos_freedom",
		kind = "Clash",
		title = "Патруль под огнём",
		glyph = "health",
		text = "%s: патруль «Свободы» нарвался на бойцов Хора и просит подмоги",
		hint = "Помогите патрулю отбиться",
		done = "Патруль «Свободы» вышел из боя. Лукашу об этом расскажут",
		failed = "Патруль «Свободы» погиб",
		weight = 5,
		cooldown = 20 * MIN,
		life = 9 * MIN,
		maxTier = 4,
		after = "story_05_signal",
		minScore = 500,
		near = 170,
		far = 700,
		friends = { { archetype = "veteran_drifter", faction = "Freedom", count = 2 } },
		foes = { { { archetype = "military_patrol", faction = "Choir", count = 3 } } },
		gift = "event_thanks",
		reputation = { Freedom = 45 },
		deed = 10,
		score = 55,
	},
	{
		id = "raid_post",
		kind = "Raid",
		title = "Налёт на пост",
		glyph = "shield",
		text = "%s: на пост бродяг идут бандиты",
		hint = "Помогите посту выстоять",
		done = "Налёт отбит, пост устоял",
		failed = "Пост бродяг разорён",
		weight = 7,
		cooldown = 22 * MIN,
		life = 10 * MIN,
		maxTier = 3,
		after = FIRST,
		near = 150,
		far = 700,
		sites = {
			{
				name = "Пост у северной дороги",
				region = "railway_station",
				x = 112,
				y = 20,
				z = -435,
			},
			{ name = "Пост у «Свалки»", region = "vehicle_graveyard", x = 174, y = 18, z = -189 },
			{ name = "Пост у болот", region = "drifters_camp", x = -92, y = 15, z = -33 },
			{ name = "Стоянка у «Скадовска»", region = "zaton", x = 328, y = 10, z = -1390 },
		},
		foes = {
			{ { archetype = "bandit_scout", count = 5 } },
			{ { archetype = "bandit_raider", count = 2 }, { archetype = "bandit_scout", count = 2 } },
		},
		gift = "event_thanks",
		reputation = { Drifters = 50 },
		deed = 15,
		score = 50,
	},
	{
		id = "lair",
		kind = "Lair",
		title = "Логово",
		glyph = "skull",
		text = "%s: зверьё устроило логово и рвёт всех, кто идёт мимо",
		hint = "Перебейте всех. Рядом лежат вещи тех, кто не дошёл",
		done = "Логово вычищено. Рюкзак погибшего теперь ваш",
		failed = "Стая снялась с места и ушла",
		weight = 8,
		cooldown = 14 * MIN,
		life = 12 * MIN,
		maxTier = 4,
		after = FIRST,
		near = 170,
		far = 700,
		foes = {
			{ { archetype = "mut_crawler", count = 4 } },
			{ { archetype = "mut_howler", count = 5 } },
			{ { archetype = "mut_tusker", count = 3 } },
			{ { archetype = "mut_bloater", count = 3 }, { archetype = "mut_gnawer", count = 2 } },
		},
		loot = "event_lair",
		reputation = { Drifters = 15 },
		deed = 5,
		score = 40,
	},
	{
		id = "lair_shade",
		kind = "Lair",
		title = "Кровосос на тропе",
		glyph = "skull",
		text = "%s: кровосос берёт одного за другим. Ходить только вдвоём",
		hint = "Он невидим, пока не бьёт. Держите спину у стены",
		done = "Кровосос мёртв. Тропа снова открыта",
		failed = "Кровосос насытился и ушёл",
		weight = 4,
		cooldown = 30 * MIN,
		life = 12 * MIN,
		maxTier = 4,
		after = "story_05_signal",
		minScore = 700,
		night = true,
		near = 170,
		far = 700,
		foes = { { { archetype = "mut_shade", count = 1 } } },
		loot = "event_lair",
		reputation = { Drifters = 30 },
		deed = 10,
		score = 70,
	},
	{
		id = "crash",
		kind = "Crash",
		title = "Упавший вертолёт",
		glyph = "grenade",
		text = "%s: упал военный вертолёт. К обломкам уже идут мародёры",
		hint = "Груз цел. Обломки горят, их видно издалека",
		done = "Мародёры перебиты, груз ваш",
		failed = "Обломки догорели, груз растащили",
		weight = 6,
		cooldown = 30 * MIN,
		life = 15 * MIN,
		maxTier = 5,
		after = "story_02_depot",
		near = 200,
		far = 1100,
		sites = {
			{ name = "За «Агропромом»", region = "agroprom_works", x = -640, y = 17, z = -530 },
			{
				name = "Между болотами и «Янтарём»",
				region = "swamps",
				x = -580,
				y = 10,
				z = -50,
			},
			{ name = "Западнее ЧАЭС", region = "radar", x = -340, y = 12, z = -1430 },
			{ name = "Окраина Припяти", region = "dead_forest", x = 110, y = 19, z = -920 },
			{
				name = "Дорога от завода в Припять",
				region = "abandoned_factory",
				x = 440,
				y = 19,
				z = -890,
			},
			{ name = "Юг «Затона»", region = "zaton", x = 320, y = 11, z = -1520 },
		},
		foes = {
			{ { archetype = "bandit_raider", count = 2 }, { archetype = "bandit_scout", count = 2 } },
			{ { archetype = "deserter", count = 3 } },
		},
		loot = "event_crash",
		score = 45,
	},
	{
		id = "surge",
		kind = "Surge",
		title = "Всплеск аномалий",
		glyph = "electric",
		text = "%s: детекторы зашкаливают, поле рождает артефакты одно за другим",
		hint = "Заберите артефакты, пока всплеск не стих. Поле в это время опаснее обычного",
		done = "Вы успели раньше всех",
		failed = "Всплеск стих, артефакты растащили",
		weight = 8,
		cooldown = 16 * MIN,
		life = 8 * MIN,
		maxTier = 4,
		after = "story_03_first_artifact",
		near = 130,
		far = 750,
		foes = { { { archetype = "mut_howler", count = 2 } }, { { archetype = "bandit_scout", count = 2 } } },
		rivals = 0.5,
		score = 20,
	},
	{
		id = "hunters",
		kind = "Hunters",
		title = "За вашу голову платят",
		glyph = "bullet",
		text = "Бандиты назначили цену за голову Меченого. Охотники уже вышли",
		hint = "Они знают, где вы были. Займите укрытие и встретьте их первым",
		done = "Охотники за головами мертвы. Желающих поубавится",
		failed = "Охотники потеряли ваш след",
		weight = 5,
		cooldown = 25 * MIN,
		life = 6 * MIN,
		maxTier = 5,
		after = "story_05_signal",
		minScore = 800,
		foes = {
			{ { archetype = "bandit_raider", count = 1 }, { archetype = "bandit_scout", count = 2 } },
			{ { archetype = "deserter", count = 2 } },
		},
		score = 60,
	},
}

local Events = {}

function Events.all(): { EventDef }
	return defs
end

function Events.get(id: string): EventDef?
	for _, def in defs do
		if def.id == id then
			return def
		end
	end
	return nil
end

return Events
