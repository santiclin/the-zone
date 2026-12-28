--!strict
-- Последние сцены: слова (секунды звука сцены) и её границы. cuts: склейки через тёмный кадр, dark: конец темнеет.
-- В refusal голос звучит в самой записи луга (scripts/audio/finale.py), слова остальных пока идут текстом
-- поверх звука из scripts/audio/wishes.py. Кто говорит, пишется в who: без него это Меченый.
export type Line = { from: number, to: number, text: string, who: string? }
export type Scene = { lines: { Line }, cuts: { number }, dark: number, title: number, finish: number, sound: string }

local STONE, CHOIR, DOCTOR = "Монолит", "О-Сознание", "Доктор"

local scenes: { [string]: Scene } = {
	refusal = {
		lines = {
			{ from = 31.4, to = 34.1, text = "Я не знаю, правильно я поступил или нет." },
			{ from = 36.2, to = 38.2, text = "И, наверное, никогда не узнаю." },
			{ from = 40.8, to = 42.9, text = "Но я сделал выбор." },
			{ from = 44.6, to = 46.2, text = "Надеюсь, он был верным." },
		},
		cuts = { 11.2, 19.7, 29.4, 48.4 },
		dark = 57,
		title = 58.6,
		finish = 64.5,
		sound = "MEADOW",
	},
	power = {
		lines = {
			{ from = 1.8, to = 4.8, text = "Двое здесь командовали. Ты убрал обоих.", who = STONE },
			{ from = 6.8, to = 9.4, text = "Значит, теперь решать буду я." },
			{ from = 12.4, to = 15.4, text = "Решай. Отсюда видно всё.", who = STONE },
			{ from = 31.0, to = 34.0, text = "Меня слышно? Эй... Меня кто-нибудь слышит?" },
		},
		cuts = { 5.6, 10.8, 18.6, 24.2, 29.6 },
		dark = 36.4,
		title = 38,
		finish = 43,
		sound = "WISH_POWER",
	},
	wealth = {
		lines = {
			{ from = 1.8, to = 4.8, text = "Ты считал всё. Даже чужие патроны.", who = STONE },
			{ from = 6.8, to = 9.4, text = "Хочу больше никогда не считать." },
			{ from = 13.2, to = 15.6, text = "Золото... Да его тут до потолка!" },
			{ from = 27.0, to = 29.0, text = "Стой. Это же просто гайки." },
		},
		cuts = { 5.6, 10.8, 17.4, 22.4, 26.4 },
		dark = 38,
		title = 39.4,
		finish = 44,
		sound = "WISH_WEALTH",
	},
	clean = {
		lines = {
			{ from = 1.8, to = 4.6, text = "Ты устал от неё сильнее всех.", who = STONE },
			{ from = 6.6, to = 9.4, text = "Пусть Зоны не будет. Совсем." },
			{ from = 16.0, to = 18.6, text = "Тихо... И счётчик молчит." },
			{ from = 20.6, to = 23.0, text = "Ну вот. Теперь можно домой." },
			{ from = 34.4, to = 37.2, text = "Как же здесь светло." },
		},
		cuts = { 5.6, 25.0, 31.6 },
		dark = 40.4,
		title = 41.8,
		finish = 46.5,
		sound = "WISH_CLEAN",
	},
	mankind = {
		lines = {
			{ from = 1.8, to = 4.8, text = "В тебе столько злости, что хватит на всех.", who = STONE },
			{ from = 6.8, to = 9.4, text = "Тогда пусть никого не останется." },
			{ from = 28.4, to = 30.6, text = "Эй! Есть кто живой?" },
		},
		cuts = { 5.6, 10.8, 16.0, 20.4, 24.6 },
		dark = 34.2,
		title = 36.4,
		finish = 41,
		sound = "WISH_MANKIND",
	},
	immortality = {
		lines = {
			{ from = 1.8, to = 4.8, text = "Ты боишься только одного. Я вижу чего.", who = STONE },
			{ from = 6.8, to = 9.4, text = "Я не хочу умирать. Никогда." },
			{ from = 12.6, to = 14.8, text = "Тогда стой.", who = STONE },
		},
		cuts = { 5.6, 10.8, 19.4, 25.0, 34.6 },
		dark = 39.4,
		title = 41,
		finish = 45.5,
		sound = "WISH_IMMORTALITY",
	},
	joined = {
		lines = {
			{ from = 2.4, to = 5.2, text = "Мы подвинулись. Места хватит.", who = CHOIR },
			{ from = 8.2, to = 11.6, text = "Если я ошибся, пусть мне об этом скажет кто-то живой." },
			{ from = 15.4, to = 17.8, text = "Теперь мы тоже слышим дождь.", who = CHOIR },
			{ from = 28.6, to = 31.4, text = "Не скули. Живой он, твой бродяга.", who = DOCTOR },
			{ from = 33.4, to = 37.0, text = "Просто ушёл туда, куда нам с тобой не дойти.", who = DOCTOR },
			{ from = 40.4, to = 43.8, text = "Слышишь, как тихо стало? Это он старается.", who = DOCTOR },
		},
		cuts = { 6.8, 13.0, 23.4, 32.4, 38.6, 45.0 },
		dark = 50.6,
		title = 52.2,
		finish = 57.5,
		sound = "WISH_JOINED",
	},
}

return scenes
