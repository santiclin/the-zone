--!strict
-- Тайники Зоны: id совпадает с ContainerId ящика на карте (Zone_LootContainer).
-- О тайнике узнают из записи в КПК убитого человека. Пока записи нет, ящик пуст. Каждый отдаёт вещи один раз.
-- hint пишет хозяин тайника для себя: одна-две фразы, по которым место можно найти.

local Core = require(script.Parent.Parent.Core.Stashes)

export type Def = Core.Def

local list: { Def } = {}

local function add(id: string, after: string?, loot: string, title: string, hint: string, named: string?)
	table.insert(list, { id = id, after = after, loot = loot, title = title, hint = hint, named = named })
end

-- Окраина: с начала игры
add(
	"vil_stash_bunkerroof03",
	nil,
	"stash_near",
	"Крыша бункера",
	"Над бункером Пидоровича торчит вентиляция. За ней и лежит, снизу не видно."
)
add(
	"vil_stash_stove01",
	nil,
	"stash_near",
	"За печкой",
	"Крайний дом в лагере бродяг, печь у стены. Просунуть руку за неё."
)
add(
	"vil_stash_wreck02",
	nil,
	"stash_near",
	"Багажник",
	"Ржавая легковушка у лагеря. Багажник не заперт, просто никто не смотрит."
)

-- Станция и болота
add(
	"rail_stash_bridge",
	"wolf_motor_pool",
	"stash_near",
	"Под мостом",
	"Железнодорожный мост к северу от станции. Спуститься под него и глянуть у опоры. Там тихий пистолет.",
	"pistol_hush"
)
add(
	"road_farm_01",
	"wolf_motor_pool",
	"stash_near",
	"Печь на хуторе",
	"Разбитый хутор к западу от дороги, за насыпью. В печи давно не топят."
)
add(
	"swamp_stash_boat",
	"wolf_motor_pool",
	"stash_near",
	"Лодка на болоте",
	"Старая лодка у протоки на болотах. Под лавкой сухо, и куртка там не простая.",
	"armor_hush"
)

add(
	"pool_stash_bus",
	"wolf_motor_pool",
	"stash_near",
	"Автобус в автопарке",
	"Автопарк, жёлтый автобус у забора. Рюкзак между ним и битыми легковушками."
)

-- Свалка
add(
	"road_camp_01",
	"story_03_first_artifact",
	"stash_near",
	"Брошенная стоянка",
	"Стоянка у дороги на «Свалку». Хозяева ушли налегке, вещи остались."
)
add(
	"scrap_stash_crane",
	"story_05_signal",
	"stash_mid",
	"Под краном",
	"Большой кран на «Свалке». Искать у самого основания."
)
add(
	"scrap_stash_hill_big",
	"story_05_signal",
	"stash_mid",
	"Вершина холма",
	"Самый высокий холм «Свалки», рюкзак наверху. Фонит, без антирада не лезть."
)
add(
	"scrap_stash_hill_far",
	"story_05_signal",
	"stash_mid",
	"Дальний холм",
	"Дальний холм «Свалки», за большим. Свёрток под железным листом."
)

-- Завод и лес
add(
	"fac_stash_trans",
	"story_06_dispatch_log",
	"stash_mid",
	"Шкаф электрика",
	"Заброшенный завод, трансформаторы во дворе. Электрик прятал своё между ними. С пистолетом он не расставался.",
	"pistol_return"
)
add(
	"for_stash_ravine",
	"story_06_dispatch_log",
	"stash_mid",
	"Овраг в лесу",
	"Мёртвый лес к западу от «Перекрёстка». На дне оврага, под корнями."
)

add(
	"works_stash_chimney",
	"story_06_dispatch_log",
	"stash_mid",
	"Труба котельной",
	"«Агропром», высокая кирпичная труба. Рюкзак с дальней от двора стороны, под лестницей."
)

-- НИИ, «Тёмная долина», «Затон», хутор
add(
	"col_pioneer_stash",
	"side_kolos_pioneer",
	"stash_mid",
	"Коллектор НИИ",
	"Двор НИИ «Колос», домик с надписью «Коллектор», люк внутри. Внизу, в стороне от тоннеля."
)
add(
	"yantar_stash_truck",
	"side_kolos_pioneer",
	"stash_mid",
	"Грузовик у «Янтаря»",
	"«Янтарь», насосная на берегу. За ней грузовик, рюкзак у заднего колеса."
)
add(
	"valley_stash_silo",
	"main_lake",
	"stash_mid",
	"Силосная башня",
	"«Тёмная долина», башня у длинного коровника. Рюкзак внутри, на дне, рядом дробовик.",
	"shotgun_rush"
)
add(
	"zaton_stash_far",
	"main_lake",
	"stash_mid",
	"Дальний берег",
	"«Затон», восточный берег, до самого края. Рюкзак в траве у воды."
)
add(
	"hamlet_stash_tower",
	"story_08_decoder",
	"stash_mid",
	"Водонапорная башня",
	"Деревня кровососов, башня на краю. Лестница цела, на площадке комбинезон, тяжёлый, как гиря.",
	"armor_lead"
)

-- Радар и Припять
add(
	"radar_stash_forest",
	"side_radar_burner",
	"stash_far",
	"Рыжий лес",
	"Рыжий лес перед «Радаром». Рюкзак у дерева, в стороне от дороги."
)
add(
	"radar_stash_antenna",
	"side_radar_burner",
	"stash_far",
	"Под антенной",
	"«Радар», самая большая антенна. У бетонного основания лежит винтовка, от которой броня не спасает.",
	"dmr_awl"
)
add(
	"prip_stash_bus",
	"side_radar_burner",
	"stash_far",
	"Автобус в Припяти",
	"Припять, брошенный автобус на въезде. Рюкзак рядом с ним."
)
add(
	"prip_stash_ferris",
	"side_radar_burner",
	"stash_far",
	"Колесо обозрения",
	"Припять, парк. У колеса, где раньше сидел кассир."
)
add(
	"prip_stash_stadium",
	"side_radar_burner",
	"stash_far",
	"Раздевалка стадиона",
	"Припять, стадион, раздевалка под трибунами. Сумка так и стоит."
)
add(
	"prip_stash_store",
	"side_radar_burner",
	"stash_far",
	"Склад универмага",
	"Припять, универмаг на площади. Через весь зал, в дальнем конце, за стеллажом."
)

-- ЧАЭС
add(
	"cen_stash_cooling",
	"story_09_depth",
	"stash_far",
	"Бак на станции",
	"Двор ЧАЭС, бак охлаждения. Наверх ведёт лестница, там и спрятано."
)
add(
	"cen_stash_core",
	"story_09_depth",
	"stash_far",
	"Тихий реактор",
	"ЧАЭС, у стены Тихого реактора. Оставил тот, кто пришёл сюда первым."
)

local byId: { [string]: Def } = {}
for _, def in list do
	byId[def.id] = def
end

local Stashes = {}

function Stashes.get(id: string?): Def?
	return byId[id or ""]
end

-- По ходу сюжета: от ранних к поздним.
function Stashes.all(): { Def }
	return list
end

return Stashes
