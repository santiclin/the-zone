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
	description = "Пидорович говорит, что грызуны совсем обнаглели и подходят к самому лагерю. Ближайшие стаи — в поле к западу от лагеря и у дороги на север. Проредите их — и он поверит, что из вас выйдет толк.",
	giver = "trader_yakov",
	story = true,
	objectives = {
		{
			kind = "Kill",
			target = "mut_gnawer",
			count = 3,
			text = "Убить грызунов",
			hint = "Грызуны — это крысы размером с собаку. Стаи держатся в поле к западу от лагеря и у дороги на север, не доходя станции",
		},
	},
	rewards = {
		money = 200,
		items = { { id = "med_kit", count = 2 }, { id = "ammo_9x18", count = 30 } },
		reputation = { Drifters = 50 },
	},
})

add({
	id = "story_01b_talk_wolf",
	title = "Поговорить с Крейном",
	description = "Пидорович велел подняться в лагерь и поговорить с Крейном — он тут за старшего и собирает людей в дело.",
	giver = "trader_yakov",
	receiver = "giver_wolf",
	auto = true,
	story = true,
	requires = { "story_01_first_steps" },
	since = { "wolf_motor_pool" },
	objectives = {
		{
			kind = "Talk",
			target = "giver_wolf",
			count = 1,
			text = "Поговорить с Крейном",
			hint = "Поднимитесь из бункера наверх — Крейн стоит у костра в центре лагеря",
		},
	},
	rewards = {},
})

add({
	id = "wolf_motor_pool",
	title = "Автопарк",
	description = "Бандиты засели в автопарке к востоку от лагеря и держат там Шустрого, курьера Пидоровича. Крейн послал туда Петруху с двумя бродягами. Им нужен ещё один ствол.",
	giver = "giver_wolf",
	story = true,
	requires = { "story_01b_talk_wolf" },
	objectives = {
		{
			kind = "Event",
			target = "Clear:motor_pool",
			count = 1,
			text = "Выбить бандитов из автопарка",
			hint = "Выйдите из лагеря на дорогу к свалке и у указателя сверните направо. Петруха ждёт у брёвен, не доходя ворот. Проверьте боксы и диспетчерскую: внутри тоже сидят",
		},
		{
			kind = "Interact",
			target = "take_captive_flash",
			count = 1,
			text = "Забрать флешку у Шустрого",
			hint = "Шустрого держат в диспетчерской, на втором этаже. Лестница у задней стены",
		},
		{
			kind = "Interact",
			target = "free_captive",
			count = 1,
			text = "Освободить Шустрого",
			hint = "Он привязан к батарее. Развяжите его, когда во дворе станет тихо: дорогу домой он знает",
		},
	},
	rewards = {
		money = 300,
		items = { { id = "ammo_9x18", count = 40 }, { id = "med_kit", count = 1 } },
		reputation = { Drifters = 80 },
	},
})

add({
	id = "wolf_flash_drive",
	title = "Флешка Шустрого",
	receiver = "trader_yakov",
	description = "Шустрый нёс флешку Пидоровичу и не дошёл. Крейн просит закончить его дорогу.",
	giver = "giver_wolf",
	story = false,
	requires = { "wolf_motor_pool" },
	objectives = {
		{
			kind = "Talk",
			target = "trader_yakov",
			count = 1,
			text = "Отнести флешку Пидоровичу",
			hint = "Пидорович у себя в бункере, спуск на юге лагеря",
		},
	},
	rewards = { money = 250, items = { { id = "grenade_burr", count = 2 } }, reputation = { Drifters = 20 } },
})

add({
	id = "story_02_depot",
	title = "Разведка депо",
	description = "У старого депо засели падальщики и грабят всех, кто идёт к лагерю. Доберитесь до депо и разберитесь с ними.",
	giver = "giver_wolf",
	story = true,
	requires = { "wolf_motor_pool" },
	objectives = {
		{
			kind = "Reach",
			target = "railway_station",
			count = 1,
			text = "Добраться до депо",
			hint = "Станция — к северу от лагеря, по дороге",
		},
		{
			kind = "Kill",
			target = "faction:Scavengers",
			count = 3,
			text = "Убить падальщиков",
			hint = "Блокпост под мостом к северу от станции. Тяжело одному — раньте их и бегите в лагерь: бродяги помогут",
		},
	},
	rewards = {
		money = 450,
		items = { { id = "shotgun_hound", count = 1 }, { id = "ammo_12g", count = 24 } },
		reputation = { Drifters = 80 },
	},
})

add({
	id = "story_03_first_artifact",
	title = "Дар Зоны",
	description = "Крейн хочет проверить, умеете ли вы работать у аномалий. Найдите и принесите любой артефакт. Не лезьте в аномалию без нужды.",
	giver = "giver_wolf",
	story = true,
	requires = { "story_02_depot" },
	consumeCollected = true,
	objectives = {
		{
			kind = "Collect",
			target = "category:Artifact",
			count = 1,
			text = "Принести артефакт",
			source = "anomaly",
			hint = "Артефакты лежат у самых аномалий. Купите у Пидоровича детектор: рядом с находкой сигнал под мини-картой растёт. Болт на миг разряжает аномалию. Пусто — идите к следующей",
		},
	},
	rewards = {
		money = 750,
		items = {
			{ id = "armor_drifter", count = 1 },
			{ id = "helmet_gasmask", count = 1 },
			{ id = "med_antirad", count = 2 },
		},
		reputation = { Drifters = 100 },
	},
})

add({
	id = "story_05_signal",
	title = "Тихий сигнал",
	description = "Связист Гена ловит странную передачу со стороны вышки. Почините ретранслятор, чтобы понять, откуда она идёт.",
	giver = "giver_tower",
	story = true,
	requires = { "story_03_first_artifact" },
	objectives = {
		{
			kind = "Interact",
			target = "tower_relay",
			count = 1,
			text = "Починить ретранслятор на вышке",
			hint = "Вышка стоит у северных ворот лагеря, рядом с Геной",
		},
	},
	rewards = {
		money = 1000,
		items = { { id = "rifle_kvr", count = 1 }, { id = "ammo_545", count = 60 } },
		reputation = { Drifters = 150 },
	},
})

-- Вторая глава: откуда идёт сигнал.

add({
	id = "main_convoy",
	title = "Колонна молчит",
	description = "Ретранслятор ловит ещё и маячок военной колонны, которая четыре года ржавеет на «Свалке». Найдите её штабную машину и принесите Гене самописец.",
	giver = "giver_tower",
	story = true,
	requires = { "story_05_signal" },
	since = { "story_06_dispatch_log" },
	objectives = {
		{
			kind = "Interact",
			target = "find_staff_truck",
			count = 1,
			text = "Осмотреть штабную машину",
			hint = "«Свалка», к востоку от лагеря. Штабной автобус с антенной на крыше стоит у подъёмного крана, рядом с бронемашинами",
			note = "Самописца нет: блок вырвали вместе с проводами. Следы ведут на восток, к будке копателей.",
		},
		{
			kind = "Interact",
			target = "take_convoy_recorder",
			count = 1,
			text = "Забрать самописец у копателей",
			hint = "Будка копателей стоит за краном, перед холмами мусора. Самописец на ящике у входа. Копатели вооружены",
			note = "Самописец у вас. На плёнке чужой голос: «Меченый прошёл, пропустите его». Со стороны дороги кто-то бежит.",
		},
		{
			kind = "Event",
			target = "Clear:convoy_raid",
			count = 1,
			inOrder = true,
			text = "Отбиться от падальщиков",
			hint = "Они бегут к будке с дороги и от холмов. Не стойте на открытом месте: спрячьтесь за бульдозер или грузовик",
		},
	},
	rewards = {
		money = 1000,
		items = { { id = "ammo_545", count = 60 }, { id = "med_kit", count = 2 } },
		reputation = { Drifters = 80 },
	},
})

add({
	id = "story_06_dispatch_log",
	title = "Последняя смена",
	description = "Ретранслятор ожил, и Гена узнал позывной: им пользовалась станция. Найдите журнал диспетчера — в нём должны быть часы передач.",
	giver = "giver_tower",
	story = true,
	requires = { "main_convoy" },
	objectives = {
		{
			kind = "Interact",
			target = "find_dispatch_log",
			count = 1,
			text = "Найти журнал диспетчера",
			hint = "Кирпичное депо на станции, к северу от лагеря. Журнал внутри",
		},
	},
	rewards = { money = 800, items = { { id = "med_antirad", count = 2 } }, reputation = { Drifters = 80 } },
})

add({
	id = "story_07_forest_beacon",
	title = "Голос в лесу",
	description = "По журналу, сигнал передавали через маяк в Мёртвом лесу. Дойдите до него и снимите запись. У маяка давит на голову: подлечитесь заранее и не стойте там. Ночью в лесу воют — идите днём.",
	giver = "giver_tower",
	story = true,
	requires = { "story_06_dispatch_log" },
	objectives = {
		{
			kind = "Reach",
			target = "dead_forest",
			count = 1,
			text = "Дойти до Мёртвого леса",
			hint = "Пройдите под мостом на север. Лес — к западу от привала «Перекрёсток»",
		},
		{
			kind = "Interact",
			target = "find_forest_beacon",
			count = 1,
			text = "Найти лесной маяк",
			hint = "Маяк стоит у антенн в глубине леса. Рядом радиация и пси-поле: не задерживайтесь",
		},
	},
	rewards = { money = 1100, items = { { id = "med_kit_army", count = 1 } }, reputation = { Drifters = 100 } },
})

add({
	id = "main_struck",
	title = "Вычеркнутый",
	description = "Командир «Заслона» ведёт списки всех, кто ходил к реактору. В одном из них имя вычеркнули. Дело этой группы лежит в архиве под заводом «Агропром», а замок архива ждёт тока.",
	giver = "giver_voronin",
	receiver = "giver_mole",
	story = true,
	requires = { "story_07_forest_beacon" },
	since = { "story_08_decoder" },
	objectives = {
		{
			kind = "Interact",
			target = "start_archive_power",
			count = 1,
			text = "Дать ток в архив завода",
			hint = "Завод «Агропром», западнее НИИ «Колос». Щит стоит у трансформатора, в дальнем углу двора за конторой",
			note = "Щит загудел. За конторой щёлкнул замок архива.",
		},
		{
			kind = "Reach",
			target = "works_archive",
			count = 1,
			text = "Спуститься в архив",
			hint = "Бетонный домик с надписью «Архив» во дворе завода, за конторой. Без тока дверь не откроется",
		},
		{
			kind = "Interact",
			target = "read_archive_card",
			count = 1,
			inOrder = true,
			text = "Найти карточку группы",
			hint = "Лестница вниз за дальней комнатой, там читальный зал. Карточка в выдвинутом ящике «С», справа от входа. Между стеллажами ползуны",
			note = "«С». Стрелок и ещё двое, дело № 17. Поперёк карточки штамп: передано в хранилище, хранить вечно.",
		},
		{
			kind = "Interact",
			target = "open_archive_vault",
			count = 1,
			inOrder = true,
			text = "Открыть хранилище",
			hint = "Ярус В. Лестница под галереей, дверь с красной табличкой «Спецхран». Пульт внизу, на посту охраны",
			note = "Засовы ушли в стену. Круглая дверь в конце спецхрана открыта.",
		},
		{
			kind = "Interact",
			target = "take_strelok_file",
			count = 1,
			inOrder = true,
			text = "Забрать дело группы",
			hint = "Круглая дверь в конце спецхрана, стол в середине хранилища. Там кто-то ходит: держитесь спиной к стене. Наверх быстрее подъёмником у печи",
			note = "Группа из трёх человек: Стрелок, Клык, Призрак. Первое имя вычеркнуто. Рядом рисунок: метка на руке. Такая же, как у вас.",
		},
	},
	rewards = {
		money = 1200,
		items = { { id = "med_kit_army", count = 1 }, { id = "ammo_12g", count = 24 } },
		reputation = { Bulwark = 150, Drifters = 40 },
	},
})

add({
	id = "side_kolos_pioneer",
	title = "Первопроходец",
	description = "Стрелок, чьё имя вычеркнули, раньше всех спустился под институт и оставил там запись. Крот знает, где его нора. Запись нужно найти и отнести доктору Вельцу.",
	giver = "giver_mole",
	receiver = "trader_lab",
	story = true,
	requires = { "main_struck" },
	since = { "story_08_decoder" },
	objectives = {
		{
			kind = "Reach",
			target = "institute_collector",
			count = 1,
			text = "Спуститься в коллектор",
			hint = "Бетонный домик с надписью «Коллектор» во дворе НИИ. Люк внутри",
		},
		{
			kind = "Interact",
			target = "read_strelok_map",
			count = 1,
			text = "Осмотреть нору Стрелка",
			hint = "Зал с упавшими плитами, пролом в правой стене. За ним нора Стрелка, карта на столе. В лужах кислота",
			note = "Записи здесь нет. На карте обведён нижний ярус: «Убежище. Идти через шахту за насосной, затвор держать закрытым».",
		},
		{
			kind = "Interact",
			target = "open_col_sluice",
			count = 1,
			inOrder = true,
			text = "Поднять затвор",
			hint = "Из зала бетонной трубой в насосную, за ней шахта с винтовой лестницей. Внизу по тоннелю до перекрёстка, налево в большую насосную. Пульт в диспетчерской, за стеклом. В караулке на перекрёстке солдаты",
			note = "Где-то дальше по тоннелю загудел винт. Затвор поднят, он в конце тоннеля.",
		},
		{
			kind = "Interact",
			target = "find_pioneer_flashdrive",
			count = 1,
			inOrder = true,
			text = "Найти запись Стрелка",
			hint = "Под затвором лестница в затопленный резервуар. Идите по мосткам на другую сторону, в воде ток. Там убежище, запись на столе у карты",
			note = "«Если ты это слышишь, значит, я опять всё забыл. Узлов два: «Бета» и «Гамма»...» Голос на записи ваш.",
		},
	},
	rewards = {
		money = 1250,
		items = { { id = "med_kit_army", count = 1 } },
		reputation = { Researchers = 80, Drifters = 60 },
	},
})

add({
	id = "main_lake",
	title = "Озеро помнит",
	description = "Призрак, один из троих в группе Стрелка, ушёл на «Янтарь» с людьми Круглова. Последний раз их видели у насосной. Под ней затопленный колодец, и что-то в нём до сих пор звучит.",
	giver = "trader_lab",
	story = true,
	requires = { "side_kolos_pioneer" },
	since = { "story_08_decoder" },
	objectives = {
		{
			kind = "Interact",
			target = "start_yantar_pump",
			count = 1,
			text = "Запустить насос",
			hint = "«Янтарь», юго-западнее болот. Насосная стоит на южном берегу, щит внутри, в щитовой: вторая дверь слева. Во дворе бродят зомбированные",
			note = "Насос захлебнулся и пошёл. Внизу уходит вода. Люк в полу насосной теперь можно открыть.",
		},
		{
			kind = "Interact",
			target = "take_psi_helmet",
			count = 1,
			finds = "helmet_psi",
			text = "Спуститься в колодец и найти пси-шлем",
			hint = "Люк в полу насосной. Внизу первая комната, шлем лежит на верстаке",
			note = "Пси-шлем у вас в рюкзаке. Наденьте его, прежде чем идти дальше по тоннелю: без него поле убьёт за несколько секунд.",
		},
		{
			kind = "Interact",
			target = "open_well_drain",
			count = 1,
			text = "Открыть сброс в фильтровальной",
			hint = "За тоннелем с пси-полем насосный зал, лестница вниз в его западной стене. Фильтровальная за водоводами, штурвал на мостках над отстойниками",
			note = "Штурвал поддался с третьего раза. За гермодверью загудело: вода уходит с нижнего яруса.",
		},
		{
			kind = "Interact",
			target = "read_well_log",
			count = 1,
			inOrder = true,
			text = "Прочитать журнал группы",
			hint = "Гермодверь в шлюзе за фильтровальной. Внизу стоянка людей Круглова, журнал на столе",
			note = "Последняя запись: «Колокол отвечает раньше, чем мы спрашиваем. Призрак ушёл к нему один». Дальше страницы пустые.",
		},
		{
			kind = "Interact",
			target = "find_ghost_record",
			count = 1,
			inOrder = true,
			text = "Найти Призрака",
			hint = "За галереей замеров зал с колоколом. Идите вдоль стены: над водой пси-поле. Призрак в камере тишины, за залом",
			note = "Призрак сидит у стены. На диктофоне один голос: «Стрелок, если вспомнишь меня, вспомни и Доктора. Он живёт за Затоном. К антенне без него не ходи».",
		},
	},
	rewards = {
		money = 1300,
		items = { { id = "med_kit_army", count = 1 }, { id = "med_antirad", count = 2 } },
		reputation = { Researchers = 90, Drifters = 30 },
	},
})

add({
	id = "story_08_decoder",
	title = "Чужая азбука",
	description = "Запись с маяка не похожа ни на один известный код. Доктор Вельц берётся её прочесть, но ему нужны детали декодера и проба на живой линии.",
	giver = "trader_lab",
	story = true,
	requires = { "main_lake" },
	objectives = {
		{
			kind = "Interact",
			target = "find_decoder_parts",
			count = 1,
			text = "Найти детали декодера",
			hint = "Припять, дом № 7 у колеса обозрения. Детали отдали радиомастеру, он жил в этом доме. Номер его квартиры ищите внутри",
			note = "Все детали на месте. Остался пробный пуск: радиоузел в доме культуры «Энергетик», севернее по той же улице.",
		},
		{
			kind = "Interact",
			target = "test_decoder",
			count = 1,
			inOrder = true,
			text = "Включить декодер в радиоузле",
			hint = "Дом культуры «Энергетик», зрительный зал. Щит радиоузла на сцене. На сигнал придут люди Хора",
			note = "Декодер щёлкает и делит шум на слова. Одно повторяется чаще других: «капсула». Потом линия говорит: «слышим вас». Снаружи шаги.",
		},
		{
			kind = "Event",
			target = "Clear:pripyat_echo",
			count = 1,
			inOrder = true,
			text = "Отбиться от Хора",
			hint = "Они идут к дому культуры. Встаньте за сценой или в дверях и бейте по одному",
		},
	},
	rewards = {
		money = 1400,
		items = { { id = "ammo_545", count = 90 }, { id = "med_antirad", count = 1 } },
		reputation = { Researchers = 120 },
	},
})

add({
	id = "main_witness",
	title = "Живой свидетель",
	description = "Банда из «Тёмной долины» держит в коровнике человека в белом халате. Он работал в Х-18 и знает, что лежит в капсулах. Лукаш хочет его вытащить.",
	giver = "giver_lukash",
	story = true,
	requires = { "story_08_decoder" },
	since = { "story_09_depth" },
	objectives = {
		{
			kind = "Interact",
			target = "find_witness",
			count = 1,
			text = "Найти лаборанта",
			hint = "«Тёмная долина», длинный коровник у силосной башни. Лаборант в дальнем стойле. Можно зайти с торца",
		},
		{
			kind = "Interact",
			target = "free_witness",
			count = 1,
			text = "Перебить охрану и развязать его",
			hint = "Пока в коровнике есть живые бандиты, он не пойдёт",
		},
		{
			kind = "Event",
			target = "Escort:guest_witness",
			count = 1,
			inOrder = true,
			text = "Довести лаборанта до лагеря «Свободы»",
			hint = "Он идёт за вами. Лагерь Лукаша к северо-западу от долины, за выездом. Отстанет, вернитесь за ним: он ждёт на месте. За вами будет погоня",
		},
	},
	rewards = {
		money = 1500,
		items = { { id = "med_kit_army", count = 1 }, { id = "ammo_12g", count = 24 } },
		reputation = { Freedom = 150, Drifters = 40 },
	},
})

add({
	id = "main_doctor",
	title = "Болотный лекарь",
	description = "Призрак просил найти Доктора. Кохан возит ему соль и бинты, но в гости не ходит: говорит, что тот сам выбирает, кого пускать. Лодка к его берегу стоит у причала.",
	giver = "trader_skadovsk",
	receiver = "giver_doctor",
	story = true,
	requires = { "main_witness" },
	since = { "story_09_depth" },
	objectives = {
		{
			kind = "Interact",
			target = "find_doctor_boat",
			count = 1,
			text = "Осмотреть лодку Доктора",
			hint = "Причал севернее «Скадовска», у старого крана. Лодка привязана к крайней свае",
			note = "На скамье записка: «Кому плохо, греби на восток, на мой огонь. Кому хорошо, лодку не трогай». Теперь на ней можно переплыть озеро.",
		},
		{
			kind = "Interact",
			target = "doctor_exam",
			count = 1,
			finds = "med_kit_army", -- со стола Доктора: первые гости уже идут
			camp = true,
			text = "Показать Доктору метку на руке",
			hint = "Дом на восточном берегу «Затона». Можно на лодке, можно в обход по берегу. Садитесь к столу под лампой",
			note = "«Этот шов накладывал я. Здравствуй, Стрелок. Сиди тихо: за тобой пришли. Не за мной же».",
		},
		{
			kind = "Event",
			target = "Clear:doctor_house",
			count = 1,
			inOrder = true,
			text = "Защитить дом Доктора",
			hint = "Сначала человек с юга, через полминуты двое с севера. Стены дома держат пулю, окна нет. Аптечка со стола Доктора у вас в рюкзаке",
		},
	},
	rewards = {
		money = 1650,
		items = { { id = "med_kit_army", count = 2 }, { id = "med_antirad", count = 2 } },
		reputation = { Drifters = 80 },
	},
})

add({
	id = "side_radar_burner",
	title = "Выжигатель",
	description = "Антенна на «Радаре» закрывает дорогу к ЧАЭС: чем ближе к ней, тем меньше хочется уходить. Остановите пси-установку в лаборатории Х-10 под двором, затем снимите питание наверху: тогда поля погаснут и у антенны, и у станции.",
	giver = "giver_doctor",
	receiver = "trader_lab",
	story = true,
	requires = { "main_doctor" },
	since = { "story_09_depth" },
	objectives = {
		{
			kind = "Interact",
			target = "take_x10_pass",
			count = 1,
			text = "Найти пропуск оператора",
			hint = "«Радар», северо-запад карты. Люк Х-10 в бетонном домике у западного забора двора. Внизу зал с башней, за ним пультовая и лестница на ярус Б. Пропуск в казарме, на столе дежурного",
			note = "Пропуск третьей смены, допуск к нижнему ярусу. Фотография выцвела вся, кроме глаз.",
		},
		{
			kind = "Interact",
			target = "cut_x10_diesel",
			count = 1,
			inOrder = true,
			text = "Заглушить дизели",
			hint = "Гермодверь в конце тёмного коридора, пропуск у вас. Внизу дизельная, пульт на балконе. От дизелей питается замок антенного зала",
			note = "Дизели встали один за другим. В тоннеле щёлкнуло: магниты отпустили дверь.",
		},
		{
			kind = "Interact",
			target = "stop_radar_console",
			count = 1,
			inOrder = true,
			text = "Остановить передачу на пульте",
			hint = "Антенный зал за кабельным тоннелем. Пульт на площадке у дальней стены, лестницы по краям. Идите вдоль стен: у мачты пси-поле",
			note = "Гул стих, и в коридорах стало пусто. Наверху лязгнул люк: сюда спускаются. Есть полминуты, чтобы перевязаться и перезарядиться.",
		},
		{
			kind = "Interact",
			target = "cut_radar_feeder",
			count = 1,
			text = "Обесточить антенну",
			hint = "Наверх поднимет клеть за антенным залом, в зале с башней встретят. Во дворе рубильник в щитовой под самой антенной: между пси-полями есть просвет",
		},
	},
	rewards = {
		money = 2000,
		items = { { id = "med_kit_army", count = 2 } },
		reputation = { Drifters = 120, Researchers = 60 },
	},
})

add({
	id = "story_09_depth",
	title = "«Глубина»",
	description = "Сигнал отвечает на запросы из лаборатории под заводом. Найдите карту доступа, спуститесь в «Глубину» и вынесите документы.",
	giver = "trader_lab",
	story = true,
	requires = { "side_radar_burner" },
	objectives = {
		{
			kind = "Interact",
			target = "find_lab_access",
			count = 1,
			gives = "key_lab_access",
			text = "Найти карту доступа",
			hint = "Завод к востоку от привала. Карта в цехе с турбинами",
		},
		{
			kind = "Reach",
			target = "underground_lab",
			count = 1,
			text = "Спуститься в «Глубину»",
			hint = "Люк рядом с цехом, с восточной стороны. Открывается картой доступа",
		},
		{
			kind = "Interact",
			target = "take_depth_badge",
			count = 1,
			text = "Найти пропуск охраны",
			hint = "Документы на столе в последней комнате, но без шифроблокнота их не прочесть, а он на ярусе В. Лестница вниз за душевыми, слева от коридора. Пропуск у начальника охраны, он лежит в приёмном зале, у двери к шахте",
			note = "Пропуск в кармане, рука на кобуре. Кобура пустая. Дверь к шахте теперь откроется.",
		},
		{
			kind = "Interact",
			target = "take_depth_cipher",
			count = 1,
			inOrder = true,
			text = "Забрать шифроблокнот",
			hint = "Гермодверь в приёмном зале, за ней шахта. Внизу пройдите подъёмную и хранилище контейнеров, комната связи за ним",
			note = "На каждой странице блокнота вопрос и ответ. Почерк один и тот же.",
		},
		{
			kind = "Interact",
			target = "start_depth_lift",
			count = 1,
			inOrder = true,
			text = "Подать питание на подъёмник",
			hint = "Щитовая рядом с комнатой связи. Подъёмник за подъёмной, он поднимет прямо в пульт",
			note = "Внизу вздохнула лебёдка. Подъёмник ждёт за подъёмной.",
		},
		{
			kind = "Interact",
			target = "recover_depth_docs",
			count = 1,
			inOrder = true,
			text = "Забрать документы",
			hint = "Пульт начальника смены: последняя комната за залом с колбами. Документы на столе, рядом сейф. Там кровосос",
		},
	},
	rewards = { money = 2100, reputation = { Researchers = 120, Drifters = 60 } },
})

-- Развилка: документы можно отдать только одной стороне.

local BRANCHES = { "story_10_researchers", "story_10_garrison", "story_10_drifters" }

local function branch(q: QuestDef)
	local others: { string } = {}
	for _, id in BRANCHES do
		if id ~= q.id then
			table.insert(others, id)
		end
	end
	q.excludes = others
	add(q)
end

branch({
	id = "story_10_researchers",
	title = "Ответная частота",
	description = "Вельц уверен, что с сигналом можно говорить. Включите полевой маяк, чтобы он подобрал частоту. Взяв это задание, вы отдаёте документы исследователям.",
	giver = "trader_lab",
	story = true,
	requires = { "story_09_depth" },
	objectives = {
		{
			kind = "Interact",
			target = "activate_eco_beacon",
			count = 1,
			text = "Включить полевой маяк",
			hint = "Болота к западу от лагеря. Маяк у разрушенного причала, на мостках",
		},
	},
	rewards = { money = 1500, reputation = { Researchers = 200, Garrison = -80 } },
})

branch({
	id = "story_10_garrison",
	title = "Приказ о тишине",
	description = "Сомов хочет, чтобы передатчик замолчал навсегда. Заряд лежит в ящике на борту разбитого вертолёта. Взяв это задание, вы отдаёте документы Гарнизону.",
	giver = "trader_garrison",
	story = true,
	requires = { "story_09_depth" },
	objectives = {
		{
			kind = "Interact",
			target = "recover_mi8_box",
			count = 1,
			text = "Забрать ящик с вертолёта",
			hint = "Разбитый вертолёт лежит на военной базе, к северо-западу от лагеря",
		},
	},
	rewards = { money = 2500, reputation = { Garrison = 250, Researchers = -120 } },
})

branch({
	id = "story_10_drifters",
	title = "Всем, кто слышит",
	description = "Крейн считает, что о «Глубине» должны узнать все. Нужна мощная рация из бронемашины. Взяв это задание, вы оставляете документы бродягам.",
	giver = "giver_wolf",
	story = true,
	requires = { "story_09_depth" },
	objectives = {
		{
			kind = "Interact",
			target = "recover_btr_radio",
			count = 1,
			text = "Снять рацию с бронемашины",
			hint = "Свалка к северо-востоку от лагеря. Ищите колонну бронемашин",
		},
	},
	rewards = { money = 1250, reputation = { Drifters = 200, Garrison = -150 } },
})

add({
	id = "story_11_tuned",
	title = "Настройка",
	description = "Дойдите до реактора и передайте ответ Вельца там, откуда идёт сигнал. Потом дождитесь, что он скажет.",
	giver = "trader_lab",
	story = true,
	requires = { "story_10_researchers" },
	signal = "tuned",
	objectives = {
		{
			kind = "Reach",
			target = "central_zone",
			count = 1,
			text = "Дойти до ЧАЭС",
			hint = "ЧАЭС — на самом севере, за Припятью. У дороги перед станцией привал: отдохните у костра, чтобы после гибели очнуться там. Возьмите антирад и аптечки",
		},
		{
			kind = "Interact",
			target = "reach_reactor_core",
			count = 1,
			text = "Передать ответ у реактора",
			hint = "Транспортный коридор в стене реактора, ворота открыты. Щит связи на левой площадке, у перил. Там сильная радиация",
			note = "Запись кончилась, и коридор ответил. Не Вельцу. «Стрелок. Ключ ты оставил в двадцать шестом. Мы подождём». Внизу лязгнул затвор.",
		},
		{
			kind = "Event",
			target = "Clear:npp_gate",
			count = 1,
			inOrder = true,
			text = "Отбить атаку из реактора",
			hint = "Затвор внизу открылся, Хор поднимается по коридору. Держитесь у створок ворот",
		},
	},
	rewards = { money = 3000, items = { { id = "art_lodestar", count = 1 } }, reputation = { Researchers = 300 } },
})

add({
	id = "story_11_silence",
	title = "Тишина",
	description = "Дойдите до реактора и заставьте передатчик замолчать.",
	giver = "trader_garrison",
	story = true,
	requires = { "story_10_garrison" },
	signal = "silence",
	objectives = {
		{
			kind = "Reach",
			target = "central_zone",
			count = 1,
			text = "Дойти до ЧАЭС",
			hint = "ЧАЭС — на самом севере, за Припятью. У дороги перед станцией привал: отдохните у костра, чтобы после гибели очнуться там. Возьмите антирад и аптечки",
		},
		{
			kind = "Interact",
			target = "reach_reactor_core",
			count = 1,
			text = "Заложить заряд у реактора",
			hint = "Транспортный коридор в стене реактора, ворота открыты. Щит связи на левой площадке, у перил. Там сильная радиация",
			note = "Передатчик захлебнулся. В тишине, без всякого приёмника, голос сказал: «Это был только рупор, Стрелок. Ключ ты оставил в двадцать шестом». Внизу лязгнул затвор.",
		},
		{
			kind = "Event",
			target = "Clear:npp_gate",
			count = 1,
			inOrder = true,
			text = "Отбить атаку из реактора",
			hint = "Затвор внизу открылся, Хор поднимается по коридору. Держитесь у створок ворот",
		},
	},
	rewards = { money = 3750, items = { { id = "armor_garrison", count = 1 } }, reputation = { Garrison = 300 } },
})

add({
	id = "story_11_open_air",
	title = "Открытый эфир",
	description = "Дойдите до реактора и пустите записи «Глубины» через сам передатчик.",
	giver = "giver_wolf",
	story = true,
	requires = { "story_10_drifters" },
	signal = "open_air",
	objectives = {
		{
			kind = "Reach",
			target = "central_zone",
			count = 1,
			text = "Дойти до ЧАЭС",
			hint = "ЧАЭС — на самом севере, за Припятью. У дороги перед станцией привал: отдохните у костра, чтобы после гибели очнуться там. Возьмите антирад и аптечки",
		},
		{
			kind = "Interact",
			target = "reach_reactor_core",
			count = 1,
			text = "Подключить рацию у реактора",
			hint = "Транспортный коридор в стене реактора, ворота открыты. Щит связи на левой площадке, у перил. Там сильная радиация",
			note = "Запись пошла на всех частотах, и её перебили: «Спасибо, что представил нас, Стрелок. Ключ ты оставил в двадцать шестом». Внизу лязгнул затвор.",
		},
		{
			kind = "Event",
			target = "Clear:npp_gate",
			count = 1,
			inOrder = true,
			text = "Отбить атаку из реактора",
			hint = "Затвор внизу открылся, Хор поднимается по коридору. Держитесь у створок ворот",
		},
	},
	rewards = { money = 3000, items = { { id = "art_moonglass", count = 1 } }, reputation = { Drifters = 300 } },
})

-- Ветки сходятся: сигналом говорили те, кто внутри, и они назвали место.

add({
	id = "main_polissya",
	title = "Номер в «Полісье»",
	description = "Голос из реактора сказал: «Ключ ты оставил в двадцать шестом». Доктор помнит это число: Меченый повторял его в бреду. Номер 26 в припятской гостинице снимал Стрелок.",
	giver = "giver_doctor",
	story = true,
	requiresAny = { "story_11_tuned", "story_11_silence", "story_11_open_air" },
	objectives = {
		{
			kind = "Interact",
			target = "find_hotel_room",
			count = 1,
			text = "Найти номер 26",
			hint = "Гостиница «Полісся» в центре Припяти, восточнее дома культуры. Лестница слева от стойки, второй этаж, дверь направо по коридору. На столе магнитофон",
			note = "Голос на плёнке ваш: «Если я это слушаю, значит, меня вернули пустым. Камень в реакторе — картинка. Настоящая дверь рядом, за щитовой. Прибор в отдушине, у кровати».",
		},
		{
			kind = "Interact",
			target = "take_strelok_decoder",
			count = 1,
			inOrder = true,
			gives = "key_decoder",
			text = "Достать прибор из отдушины",
			hint = "Сорванная решётка у пола, у кровати, в том же номере",
			note = "Декодер Стрелка собран аккуратнее, чем у Вельца, и ещё тёплый. На корпусе выцарапано: «Не проси. Спроси». Внизу, в вестибюле, хрустнуло стекло.",
		},
		{
			kind = "Event",
			target = "Clear:hotel_raid",
			count = 1,
			inOrder = true,
			text = "Отбиться от Хора в гостинице",
			hint = "Они поднимаются по лестнице. Держите коридор или уходите через окно на козырёк",
		},
	},
	rewards = {
		money = 3250,
		items = { { id = "med_kit_army", count = 2 }, { id = "ammo_545", count = 120 } },
		reputation = { Drifters = 80 },
	},
})

add({
	id = "side_reactor_heart",
	title = "Третий рубильник",
	description = "Стрелок записал: камень в реакторе — картинка. Доктор хочет, чтобы вы посмотрели на неё своими глазами и ничего у неё не просили.",
	giver = "giver_doctor",
	story = true,
	requires = { "main_polissya" },
	objectives = {
		{
			kind = "Reach",
			target = "silent_reactor_interior",
			count = 1,
			text = "Войти в Саркофаг",
			hint = "ЧАЭС, транспортный коридор в стене реактора. Внизу бронированный затвор. Возьмите антирад и лучшую броню",
		},
		{
			kind = "Interact",
			target = "interact_reactor_core",
			count = 1,
			text = "Осмотреть Монолит",
			hint = "Он в середине большого зала за входным коридором. Зал держит Хор, обойти его можно боковыми коридорами",
		},
		{
			kind = "Interact",
			target = "read_liquidator_log",
			count = 1,
			inOrder = true,
			text = "Найти журнал ликвидаторов",
			hint = "Если камень — картинка, её кто-то показывает снизу. Лестница вниз под складом Хора, за западным коридором. Стоянка ликвидаторов сразу за санпропускником, журнал на столе",
			note = "Сорок фамилий, у каждой сорок секунд. На последней странице код шлюза.",
		},
		{
			kind = "Interact",
			target = "see_monolith_source",
			count = 1,
			inOrder = true,
			text = "Найти, что показывает Монолит",
			hint = "Шлюз в паросбросном коридоре, за подреакторной. За ним тоннели Хора, по рельсам до поворота направо, в зал под камнем. Там охрана",
			note = "Линзы, лампа и луч в потолок. Над ним стоит камень, которого нет. Клеть в щитовую за восточной дверью.",
		},
	},
	rewards = { money = 3500, items = { { id = "med_antirad", count = 4 } }, reputation = { Drifters = 120 } },
})

add({
	id = "side_control_room",
	title = "Кто сидит у пульта",
	description = "За щитовой Саркофага есть дверь, которую открывает прибор Стрелка. За ней те, кто показывает картинку и говорит голосами. Дойдите до пульта.",
	giver = "giver_doctor",
	story = true,
	requires = { "side_reactor_heart" }, -- за дверь пускает декодер из номера 26
	objectives = {
		{
			kind = "Reach",
			target = "choir_control",
			count = 1,
			text = "Пройти за секретную дверь",
			hint = "Дверь в щитовой, она за восточным коридором Саркофага. Рядом с ней кодовый замок",
		},
		{
			kind = "Interact",
			target = "find_eighth_capsule",
			count = 1,
			text = "Найти восьмую капсулу",
			hint = "Пульт не отвечает: его линия отключена внизу. Лестница в дизельной, за залом управления. На ярусе Б пройдите подготовку, за ней зал запасных капсул. Восьмая стоит отдельно, на возвышении",
			note = "Внутри чисто. На стекле карандашом: «Стрелку, когда вернётся».",
		},
		{
			kind = "Interact",
			target = "wake_console_line",
			count = 1,
			inOrder = true,
			text = "Подключить линию к пульту",
			hint = "Гермодверь в караульной теперь признает своего. Караульная за баками питания. Внизу машинный зал, щит линий у барабана",
			note = "Семь огней горели и раньше. Восьмой зажёгся до того, как вы отпустили рубильник.",
		},
		{
			kind = "Interact",
			target = "confront_control_core",
			count = 1,
			inOrder = true,
			text = "Подключиться к пульту",
			hint = "Клеть возле машинного зала поднимет прямо в зал управления. Пульт посередине",
		},
	},
	rewards = { money = 4000, items = { { id = "art_moonglass", count = 1 } }, reputation = { Drifters = 200 } },
})

-- Канонический финал. Начинается сам, когда игрок отказал О-Сознанию у пульта (FinaleService).
add({
	id = "main_refusal",
	title = "Отказ",
	description = "О-Сознанию вы отказали, и оно подняло против вас всех, кто его слышит. Станция стала полем боя, а порталы на ней ведут друг в друга.",
	giver = "giver_doctor",
	auto = true,
	story = true,
	requires = { "side_control_room" },
	objectives = {
		{
			kind = "Event",
			target = "finale_battle",
			count = 80, -- сумма Config.Finale.Phases
			text = "Отбить станцию у О-Сознания",
			hint = "Бой идёт по участкам: двор, крыши, недостроенный блок, западный двор. Метка показывает, куда они ударили сейчас. Порталы ведут по кругу, на землю и на крыши. Патроны лежат в ящиках и у убитых",
		},
		{
			kind = "Event",
			target = "finale_portal",
			count = 1,
			text = "Войти в последний портал",
			hint = "Светлый портал у главных ворот станции",
			inOrder = true,
		},
		{
			kind = "Event",
			target = "finale_capsules",
			count = 7,
			text = "Разбить капсулы О-Сознания",
			hint = "Семь капсул по кругу зала. Стекло берут пули, нож и гранаты. Если вы погибли, портал у ворот ещё открыт",
			inOrder = true,
		},
	},
	rewards = {},
})

-- ============================================================ побочные

add({
	id = "side_scout_pda",
	title = "Не вернулся к ужину",
	description = "Разведчик Крейна ушёл и пропал. Найдите его планшет: родным нужна хоть какая-то ясность.",
	giver = "giver_wolf",
	story = false,
	requires = { "story_01_first_steps" },
	objectives = {
		{
			kind = "Interact",
			target = "find_scout_pda",
			count = 1,
			text = "Найти планшет разведчика",
			hint = "Разбитый «Урал» у дороги на север, между лагерем и станцией. Рядом с ним аномалия и радиация",
		},
	},
	rewards = { money = 300, reputation = { Drifters = 40 } },
})

add({
	id = "side_scout_notes",
	title = "Последняя запись",
	description = "В планшете упомянуты бумажные заметки. Мама македонки просит прочесть их: разведчик жаловался на странную болезнь.",
	giver = "giver_medic",
	story = false,
	requires = { "side_scout_pda" },
	objectives = {
		{
			kind = "Interact",
			target = "read_scout_notes",
			count = 1,
			text = "Прочесть заметки разведчика",
			hint = "Хижина разведчика стоит в северо-восточном углу лагеря",
		},
	},
	rewards = { money = 250, items = { { id = "med_antirad", count = 2 } }, reputation = { Drifters = 40 } },
})

add({
	id = "side_bunker_radio",
	title = "Частота бункера",
	description = "Гена просит послушать старый приёмник в бункере и записать, что в нём шипит по ночам.",
	giver = "giver_tower",
	story = false,
	objectives = {
		{
			kind = "Interact",
			target = "listen_bunker_radio",
			count = 1,
			text = "Послушать приёмник в бункере",
			hint = "Приёмник стоит в бункере Пидоровича",
		},
	},
	rewards = { money = 150, reputation = { Drifters = 20 } },
})

add({
	id = "side_tusker_hunt",
	title = "Охота на секача",
	description = "Секач повадился к ручью и уже покалечил двоих. Убейте зверя и принесите клык как доказательство.",
	giver = "giver_medic",
	story = false,
	consumeCollected = true,
	objectives = {
		{
			kind = "Kill",
			target = "mut_tusker",
			count = 1,
			text = "Убить секача",
			hint = "Ближайший бродит к северо-западу от лагеря",
		},
		{
			kind = "Collect",
			target = "loot_tusk",
			count = 1,
			text = "Принести клык",
			source = "mut_tusker",
			hint = "Обыщите тушу секача",
		},
	},
	rewards = { money = 450, items = { { id = "med_kit_army", count = 1 } }, reputation = { Drifters = 60 } },
})

-- ============================================================ «Четыре рубильника»: привал, НИИ «Колос» и узлы сигнала

add({
	id = "side_kolos_docs",
	title = "Бумаги «Колоса»",
	description = "Матвей Бодяг, хозяин привала, говорит, что по ночам в институте горит свет, хотя тока там нет. Сходите и заберите документы, пока их не вывезли.",
	giver = "giver_tavern",
	story = false,
	requires = { "story_02_depot" },
	objectives = {
		{
			kind = "Reach",
			target = "research_institute",
			count = 1,
			text = "Добраться до НИИ «Колос»",
			hint = "НИИ стоит к северо-западу от лагеря, за болотами. От станции туда идёт грунтовка",
		},
		{
			kind = "Interact",
			target = "steal_institute_docs",
			count = 1,
			text = "Забрать документы института",
			hint = "Главный корпус, первый этаж. Архив — прямо напротив входа",
		},
	},
	rewards = { money = 700, items = { { id = "med_antirad", count = 2 } }, reputation = { Drifters = 50 } },
})

add({
	id = "side_behemoth_hunt",
	title = "Тяжёлые шаги",
	description = "У Матвея на привале по ночам звенит посуда: в промзоне, у западного края, поселился бегемот. Зверь бьёт ногой по земле, и валит всех, кто стоит рядом. Держитесь дальше и не жалейте патронов.",
	giver = "giver_tavern",
	story = false,
	requires = { "story_02_depot" },
	objectives = {
		{
			kind = "Kill",
			target = "mut_behemoth",
			count = 1,
			text = "Убить бегемота в промзоне",
			hint = "Промзона за мостом, западный край. Держитесь не ближе двадцати шагов",
		},
	},
	rewards = { money = 1750, items = { { id = "med_kit_army", count = 2 } }, reputation = { Drifters = 90 } },
})

add({
	id = "side_node_beta",
	title = "Узел «Бета»",
	description = "Запись описывает два узла, которые усиливают сигнал. Вельц хочет измерить, что изменится, если один отключить. Вход в «Бету» — под заводом на «Янтаре». Вокруг завода пси-поле: без шлема туда нельзя.",
	giver = "trader_lab",
	story = false,
	requires = { "side_kolos_pioneer", "main_lake" },
	objectives = {
		{
			kind = "Reach",
			target = "vault_beta",
			count = 1,
			text = "Найти лабораторию Х-16, узел «Бета»",
			hint = "Завод к востоку от озера «Янтарь». Наденьте пси-шлем из колодца: вокруг завода пси-поле. Люк в яме большого цеха, по трапу вниз",
		},
		{
			kind = "Interact",
			target = "cut_x16_power",
			count = 1,
			text = "Снять питание установки",
			hint = "Этаж Б, машинный зал. Из прихожей прямо через зал образцов и шлюз на лестницу. Щит на дальней стене зала, под красной лампой",
			note = "Генераторы замолчали. Установка держится на блокировке, её снимают из кабинетов на другой стороне шахты.",
		},
		{
			kind = "Interact",
			target = "open_x16_lock",
			count = 1,
			inOrder = true,
			text = "Снять блокировку",
			hint = "Этаж Б, кабинет начальника объекта. Из машинного зала к шахте, по кольцу мостков на другую сторону и налево. Пульт у стены, под красной лампой",
			note = "Блокировка снята. Рубильник внизу теперь сработает. Лестница на этаж В в том же коридоре, напротив выхода с мостков.",
		},
		{
			kind = "Interact",
			target = "shutdown_beta_emitter",
			count = 1,
			inOrder = true,
			text = "Отключить излучатель «Бета»",
			hint = "Этаж В: насосная, зал труб, шлюз и дно шахты с пси-мозгом. Там кукловод, прячьтесь за бетоном. Пультовая за шахтой, рубильник на дальней стене",
			note = "Рубильник внизу. Замок аварийной лестницы рядом с пультовой щёлкнул: по ней можно подняться прямо ко входу.",
		},
	},
	rewards = { money = 1300, items = { { id = "ammo_545", count = 90 } }, reputation = { Researchers = 80 } },
})

add({
	id = "side_node_gamma",
	title = "Узел «Гамма»",
	description = "После «Беты» сигнал не ослаб, а сменил ритм, будто заметил. Второй узел стоит под Мёртвым лесом. Лес держит «Хор»: в кожаной куртке и с одним рожком туда лучше не ходить. Вельц просит не задерживаться внизу.",
	giver = "trader_lab",
	story = false,
	requires = { "side_node_beta" },
	objectives = {
		{
			kind = "Reach",
			target = "vault_gamma",
			count = 1,
			text = "Найти узел «Гамма»",
			hint = "Вход в глубине Мёртвого леса, рядом с маяком. Нужны бронекостюм, аптечки и сотни две патронов",
		},
		{
			kind = "Interact",
			target = "cut_gamma_cables",
			count = 1,
			text = "Снять ток с кабельных ярусов",
			hint = "Рубильник в антенном зале не сдвинуть, пока внизу крутятся кольца поля. Спуск на кабельные ярусы со склада, пролом в коридоре слева. Тоннель под током: обходите лужи. Пульт в трансформаторном зале",
			note = "Тоннель погас, а гул остался. Он идёт снизу.",
		},
		{
			kind = "Interact",
			target = "stop_gamma_field",
			count = 1,
			inOrder = true,
			text = "Остановить кольца поля",
			hint = "Аккумуляторная напротив трансформаторов, за ней гермодверь и шахта. Внизу зал с медными кольцами, пульт за стеклом",
			note = "Кольца встали. Воздух ещё минуту держал их форму.",
		},
		{
			kind = "Interact",
			target = "disable_gamma_array",
			count = 1,
			inOrder = true,
			text = "Отключить антенный узел «Гамма»",
			hint = "Клеть рядом с пультом поля поднимет прямо в антенный зал. Рубильник у дальней стены. Там кровососы",
		},
	},
	rewards = { money = 1600, items = { { id = "med_kit_army", count = 2 } }, reputation = { Researchers = 100 } },
})

-- ============================================================ «Затон»: «Скадовск» и его берега

add({
	id = "side_scrap_hot",
	title = "Горячий груз",
	description = "Крейн вспомнил про свинцовый контейнер, который кто-то закопал на «Свалке» и не вернулся. Лежит он на самом большом холме, а холм звенит так, что счётчик захлёбывается.",
	giver = "giver_wolf",
	story = false,
	requires = { "story_02_depot" },
	objectives = {
		{
			kind = "Interact",
			target = "find_hot_container",
			count = 1,
			text = "Забрать контейнер с вершины",
			hint = "Самый высокий холм «Свалки», восточнее бронемашин. Возьмите антирад и не задерживайтесь",
		},
	},
	rewards = { money = 550, items = { { id = "med_antirad", count = 2 } }, reputation = { Drifters = 30 } },
})

add({
	id = "side_valley_ledger",
	title = "Долговая тетрадь",
	description = "Банда из «Тёмной долины» собирает дань с бродяг и всё пишет в тетрадь. Матвей хочет, чтобы тетради не стало: нет записи, нет и долга.",
	giver = "giver_tavern",
	story = false,
	requires = { "story_05_signal" },
	objectives = {
		{
			kind = "Reach",
			target = "dark_valley",
			count = 1,
			text = "Дойти до «Тёмной долины»",
			hint = "Старая ферма за заводом. Во двор завода не суйтесь: обойдите его с юга, вдоль железной дороги",
		},
		{
			kind = "Interact",
			target = "find_valley_ledger",
			count = 1,
			text = "Забрать тетрадь из конторы",
			hint = "Кирпичная контора колхоза, стол главаря. Банда держит двор, заходить можно и в обход",
		},
	},
	rewards = { money = 950, items = { { id = "ammo_545", count = 60 } }, reputation = { Drifters = 60 } },
})

add({
	id = "side_works_aid",
	title = "Помощь Кроту",
	receiver = "giver_mole",
	description = "За институтом, на ремонтном заводе «Агропрома», держится группа Крота. К ним ходят дезертиры и с каждым разом злее. Дойдите до завода и помогите отбиться.",
	giver = "giver_tavern",
	story = false,
	requires = { "story_02_depot" },
	objectives = {
		{
			kind = "Reach",
			target = "agroprom_works",
			count = 1,
			text = "Дойти до завода «Агропром»",
			hint = "Западнее НИИ «Колос». От ворот института к заводу ведёт асфальт, над цехом видно кирпичную трубу",
		},
		{
			kind = "Interact",
			target = "call_works_radio",
			count = 1,
			text = "Вызвать подмогу по радиостанции",
			hint = "Контора завода, второй этаж, комната справа от лестницы. Передачу услышат не только свои: приготовьтесь заранее",
		},
		{
			kind = "Kill",
			target = "deserter",
			count = 6,
			text = "Отбить облаву дезертиров",
			hint = "Они придут с севера, через дыру в заборе за цехом. С антресоли цеха видно пролом в стене",
		},
	},
	rewards = {
		money = 750,
		items = { { id = "med_kit_army", count = 1 }, { id = "ammo_545", count = 60 } },
		reputation = { Drifters = 70 },
	},
})

add({
	id = "side_works_boiler",
	title = "Тепло для завода",
	description = "Облава отбита, но ночевать на заводе холодно. Крот просит растопить котёл. Из теплотрассы за котельной кто-то скребётся, и тепло ему тоже понравится.",
	giver = "giver_mole",
	story = false,
	requires = { "side_works_aid" },
	objectives = {
		{
			kind = "Interact",
			target = "light_works_boiler",
			count = 1,
			text = "Растопить котёл",
			hint = "Кирпичная котельная у высокой трубы, напротив цеха",
		},
		{
			kind = "Kill",
			target = "mut_crawler",
			count = 4,
			text = "Перебить ползунов",
			hint = "Полезут со склона за котельной. Прыгают на грудь: стойте спиной к стене",
		},
		{
			kind = "Interact",
			target = "find_works_ledger",
			count = 1,
			text = "Забрать журнал директора",
			hint = "Контора, второй этаж, кабинет слева от лестницы",
		},
	},
	rewards = {
		money = 650,
		items = { { id = "med_kit", count = 2 }, { id = "ammo_12g", count = 24 } },
		reputation = { Drifters = 50 },
	},
})

add({
	id = "side_yantar_probes",
	title = "Голос озера",
	description = "На «Янтаре», за болотами, стоит полевой лагерь учёных. Приборы вокруг озера перестали передавать данные. Вельцу нужны показания со всех трёх.",
	giver = "trader_lab",
	story = false,
	requires = { "story_03_first_artifact" },
	objectives = {
		{
			kind = "Reach",
			target = "yantar",
			count = 1,
			text = "Дойти до «Янтаря»",
			hint = "Юго-западнее болот, тропа ведёт от костра на дороге. Лагерь учёных стоит на северном берегу озера",
		},
		{
			kind = "Interact",
			target = "read_yantar_east",
			count = 1,
			text = "Снять показания восточного прибора",
			hint = "Тренога с красным огоньком на склоне к востоку от воды",
		},
		{
			kind = "Interact",
			target = "read_yantar_west",
			count = 1,
			text = "Снять показания западного прибора",
			hint = "Западный берег, под холмом. Рядом кислота: проверяйте дорогу болтами",
		},
		{
			kind = "Interact",
			target = "read_yantar_south",
			count = 1,
			text = "Снять показания южного прибора",
			hint = "Южный берег, у насосной. За ней бродят зомбированные: они медленные, но вооружены",
		},
	},
	rewards = { money = 450, items = { { id = "med_antirad", count = 2 } }, reputation = { Researchers = 60 } },
})

add({
	id = "side_yantar_zombies",
	title = "Группа Круглова",
	description = "Группа Круглова ушла на «Янтарь» и перестала отвечать. Люди живы, но это уже не они. Нужен журнал группы и тишина у насосной.",
	giver = "trader_lab",
	story = false,
	requires = { "side_yantar_probes" },
	objectives = {
		{
			kind = "Kill",
			target = "zombie",
			count = 4,
			text = "Упокоить зомбированных",
			hint = "Двор насосной на южном берегу «Янтаря». Держите дистанцию: вблизи они попадают чаще",
		},
		{
			kind = "Interact",
			target = "find_yantar_log",
			count = 1,
			text = "Забрать журнал группы",
			hint = "Стол дежурного внутри насосной, первая дверь слева от ворот",
		},
	},
	rewards = {
		money = 800,
		items = { { id = "med_kit_army", count = 1 } },
		reputation = { Researchers = 90, Drifters = 30 },
	},
})

add({
	id = "side_x18_journal",
	title = "Стучат снизу",
	description = "В тетради банды была строчка: «за коровником стучат снизу». Под «Тёмной долиной» лежит лаборатория Х-18, где выращивали первых мутантов. Вельцу нужен журнал опытов.",
	giver = "trader_lab",
	story = false,
	requires = { "side_valley_ledger" },
	objectives = {
		{
			kind = "Reach",
			target = "lab_x18",
			count = 1,
			text = "Спуститься в лабораторию Х-18",
			hint = "«Тёмная долина»: бетонный домик за длинным коровником, с северной стороны. Люк внутри",
		},
		{
			kind = "Interact",
			target = "read_x18_note",
			count = 1,
			text = "Осмотреть кабинет заведующего",
			hint = "Через зал с колбами и коридор за ним. В зале ползуны, на складе рядом с кабинетом кровосос",
			note = "Журнала нет, на столе записка: «Переехал вниз, к стенду. Код от шлюза у оператора». Лестница вниз за складом.",
		},
		{
			kind = "Interact",
			target = "take_x18_code",
			count = 1,
			inOrder = true,
			text = "Найти код от шлюза",
			hint = "Этаж Б, операторская над стендом. С лестницы через пост и боксы испытаний, по мосткам налево. Тетрадь на столе посередине",
			note = "В тетради четыре цифры, обведены трижды. Шлюз на другой стороне мостков.",
		},
		{
			kind = "Interact",
			target = "recover_x18_journal",
			count = 1,
			inOrder = true,
			text = "Найти журнал опытов",
			hint = "Этаж В: котельная, коридор, стенд с большой колбой и кабинет за ним. У колбы ходит бегемот: его можно ослабить с мостков сверху или обойти за бетоном, в узкие двери он не пролезет",
			note = "Журнал у вас. Аварийная лестница рядом с кабинетом открылась, по ней можно подняться прямо ко входу.",
		},
	},
	rewards = { money = 1800, items = { { id = "med_kit_army", count = 2 } }, reputation = { Researchers = 100 } },
})

add({
	id = "side_zaton_parcel",
	title = "Посылка на «Скадовск»",
	receiver = "trader_skadovsk",
	description = "Матвей держит связь с Коханом, хозяином сухогруза на «Затоне». Связь кончилась вместе с последним курьером. Дойдите до «Скадовска» и передайте, что бар ещё стоит.",
	giver = "giver_tavern",
	story = false,
	requires = { "story_03_first_artifact" },
	objectives = {
		{
			kind = "Reach",
			target = "zaton",
			count = 1,
			text = "Дойти до «Затона»",
			hint = "Север карты, за жилым районом Припяти",
		},
		{
			kind = "Talk",
			target = "trader_skadovsk",
			count = 1,
			text = "Поговорить с Коханом",
			hint = "Кохан в кубрике «Скадовска». На палубу ведёт трап с западного берега",
		},
	},
	rewards = { money = 600, items = { { id = "med_antirad", count = 2 } }, reputation = { Drifters = 40 } },
})

add({
	id = "side_zaton_shore",
	title = "Чистый берег",
	description = "Пузыри облюбовали южный берег и ползут к трапу. Кохан платит за каждого, кто больше не ползёт.",
	giver = "trader_skadovsk",
	story = false,
	requires = { "side_zaton_parcel" },
	objectives = {
		{
			kind = "Kill",
			target = "mut_bloater",
			count = 3,
			text = "Убить трёх пузырей",
			hint = "Держатся на южном берегу «Затона», за баржей",
		},
	},
	rewards = { money = 700, items = { { id = "ammo_12g", count = 24 } }, reputation = { Drifters = 40 } },
})

add({
	id = "side_zaton_barge",
	title = "Последний рейс",
	description = "Баржа стоит на мели с самой аварии. Кохан уверен, что везла она не щебень, и хочет увидеть накладную.",
	giver = "trader_skadovsk",
	story = false,
	requires = { "side_zaton_shore" },
	objectives = {
		{
			kind = "Interact",
			target = "find_barge_manifest",
			count = 1,
			text = "Забрать накладную с баржи",
			hint = "Баржа у южного берега «Затона». Накладная на палубе, перед рубкой",
		},
	},
	rewards = { money = 900, items = { { id = "med_kit_army", count = 1 } }, reputation = { Drifters = 50 } },
})

add({
	id = "side_zaton_watch",
	title = "Ночная вахта",
	description = "По накладной груз сняли и унесли на северный берег. Туда же ушёл Гребень с двумя вахтенными, и третью ночь его фонарь не мигает. Там, где он стоял, теперь ползуны.",
	giver = "trader_skadovsk",
	story = false,
	requires = { "side_zaton_barge" },
	objectives = {
		{
			kind = "Kill",
			target = "mut_crawler",
			count = 3,
			text = "Убить трёх ползунов",
			hint = "Северный берег «Затона», по ту сторону воды",
		},
		{
			kind = "Interact",
			target = "find_watch_pda",
			count = 1,
			text = "Найти КПК Гребня",
			hint = "У погасшего костра на северном берегу",
		},
	},
	rewards = {
		money = 1400,
		items = { { id = "med_kit_army", count = 1 }, { id = "ammo_545", count = 90 } },
		reputation = { Drifters = 80 },
	},
})

-- ============================================================ «Радар»: антенна, которая зовёт

add({
	id = "side_radar_group",
	title = "Рыжий лес",
	description = "Гена поймал позывной группы Лося: одна и та же фраза, каждые сорок секунд, четвёртые сутки. Передают из Рыжего леса, у самой антенны. Живые так не говорят.",
	giver = "giver_tower",
	story = false,
	requires = { "story_07_forest_beacon" },
	objectives = {
		{
			kind = "Reach",
			target = "radar",
			count = 1,
			text = "Дойти до «Радара»",
			hint = "Северо-запад карты, дальше военной базы и Мёртвого леса",
		},
		{
			kind = "Interact",
			target = "find_group_recorder",
			count = 1,
			text = "Найти рацию группы Лося",
			hint = "Стоянка в Рыжем лесу, к югу от забора. Лес фонит: возьмите антирад",
		},
	},
	rewards = { money = 1100, items = { { id = "med_antirad", count = 3 } }, reputation = { Drifters = 60 } },
})

add({
	id = "side_radar_puppeteer",
	title = "Кукловод",
	description = "Антенна молчит, а люди у забора всё равно идут на север. Вельц считает, что там остался приёмник, и этот приёмник живой.",
	giver = "trader_lab",
	story = false,
	requires = { "side_radar_burner" },
	objectives = {
		{
			kind = "Kill",
			target = "mut_puppeteer",
			count = 1,
			text = "Убить кукловода",
			hint = "Рыжий лес, к западу от двора «Радара». Бьёт на расстоянии: держите между вами дерево",
		},
	},
	rewards = {
		money = 1900,
		items = { { id = "armor_marathon", count = 1 }, { id = "art_moonglass", count = 1 } },
		reputation = { Researchers = 100 },
	},
})

add({
	id = "side_radar_roster",
	title = "Полроты",
	description = "Полроты Сомова ушло на музыку в лес. Последней стояла рота, что охраняла «Радар». Прапорщику нужен ротный журнал: кого считать живым, а кого вычеркнуть.",
	giver = "trader_garrison",
	story = false,
	requires = { "story_07_forest_beacon" },
	objectives = {
		{
			kind = "Interact",
			target = "find_radar_roster",
			count = 1,
			text = "Забрать ротный журнал",
			hint = "Казарма «Радара», стол в дальнем углу",
		},
	},
	rewards = {
		money = 1300,
		items = { { id = "rifle_elder", count = 1 }, { id = "ammo_545", count = 90 } },
		reputation = { Garrison = 80 },
	},
})

-- ============================================================ арена: бои описаны в Data/Arena

add({
	id = "arena_1",
	title = "Арена: разминка",
	description = "Арни держит арену в ангаре у «Перекрёстка». Начинают все одинаково: пистолет, куртка и один падальщик напротив.",
	giver = "giver_arena",
	story = false,
	requires = { "story_02_depot" },
	objectives = {
		{
			kind = "Event",
			target = "arena_1",
			count = 1,
			text = "Победить падальщика",
			hint = "Ворота ринга — в ангаре арены на «Перекрёстке», за спиной у Арни. Свои вещи на бой не понадобятся",
		},
	},
	rewards = { money = 250, reputation = { Drifters = 20 } },
})

add({
	id = "arena_2",
	title = "Арена: двое на одного",
	description = "Публике понравилось. Теперь против вас выйдут двое, а у вас будет обрез. Не давайте им стрелять с двух сторон.",
	giver = "giver_arena",
	story = false,
	requires = { "arena_1" },
	objectives = {
		{
			kind = "Event",
			target = "arena_2",
			count = 1,
			text = "Победить двух падальщиков",
			hint = "Ворота ринга — в ангаре арены на «Перекрёстке», за спиной у Арни. Свои вещи на бой не понадобятся",
		},
	},
	rewards = { money = 450, reputation = { Drifters = 20 } },
})

add({
	id = "arena_3",
	title = "Арена: псарня",
	description = "Трое воющих псов не ели четыре дня. Арни даёт дробовик и советует держать спину у стены.",
	giver = "giver_arena",
	story = false,
	requires = { "arena_2" },
	objectives = {
		{
			kind = "Event",
			target = "arena_3",
			count = 1,
			text = "Перестрелять псов",
			hint = "Ворота ринга — в ангаре арены на «Перекрёстке», за спиной у Арни. Свои вещи на бой не понадобятся",
		},
	},
	rewards = { money = 650, reputation = { Drifters = 30 } },
})

add({
	id = "arena_4",
	title = "Арена: дезертиры",
	description = "Трое солдат сбежали из Гарнизона и задолжали Арни за еду. Стреляют они лучше падальщиков, зато вам выдадут автомат и бронежилет.",
	giver = "giver_arena",
	story = false,
	requires = { "arena_3" },
	objectives = {
		{
			kind = "Event",
			target = "arena_4",
			count = 1,
			text = "Победить троих дезертиров",
			hint = "Ворота ринга — в ангаре арены на «Перекрёстке», за спиной у Арни. Свои вещи на бой не понадобятся",
		},
	},
	rewards = { money = 1000, reputation = { Drifters = 40 } },
})

add({
	id = "arena_5",
	title = "Арена: гость из деревни",
	description = "Люди Арни привезли клетку из деревни за военной базой. В клетке пусто, но она раскачивается.",
	giver = "giver_arena",
	story = false,
	requires = { "arena_4" },
	objectives = {
		{
			kind = "Event",
			target = "arena_5",
			count = 1,
			text = "Убить кровососа",
			hint = "Ворота ринга — в ангаре арены на «Перекрёстке», за спиной у Арни. Свои вещи на бой не понадобятся",
		},
	},
	rewards = { money = 1250, reputation = { Drifters = 50 } },
})

add({
	id = "arena_6",
	title = "Арена: последний бой",
	description = "Двое налётчиков и боец Хора в экзоскелете. После этого боя драться на арене будет не с кем.",
	giver = "giver_arena",
	story = false,
	requires = { "arena_5" },
	objectives = {
		{
			kind = "Event",
			target = "arena_6",
			count = 1,
			text = "Победить троих противников",
			hint = "Ворота ринга — в ангаре арены на «Перекрёстке», за спиной у Арни. Свои вещи на бой не понадобятся",
		},
	},
	rewards = { money = 2000, reputation = { Drifters = 80 } },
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

-- Квесты, которые выдаёт или принимает данный NPC (в порядке объявления).
function Quests.byGiver(giverId: string): { QuestDef }
	local out = {}
	for _, id in order do
		local q = defs[id]
		if q.giver == giverId or q.receiver == giverId then
			table.insert(out, q)
		end
	end
	return out
end

-- Какое это по счёту задание основной линии. Стороны развилки стоят на одном месте. nil: поручение.
function Quests.step(id: string): number?
	local def = defs[id]
	if def == nil or not def.story then
		return nil
	end
	local before = 0
	local requires: { string } = def.requires or {}
	for _, req in requires do
		before = math.max(before, Quests.step(req) or 0)
	end
	local any: { string } = def.requiresAny or {}
	for _, req in any do
		before = math.max(before, Quests.step(req) or 0)
	end
	return before + 1
end

return Quests
