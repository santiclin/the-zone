--!strict
-- Создано scripts/audio/bandits.py, руками не править. Крики бандитов по видам и голосам, фраза стража бара.
export type Clip = { file: string, from: number, to: number }
local barks: { [string]: { [string]: { Clip } } } = {
	alert = {
		s1 = {
			{ file = "voice_bandit_1", from = 0.000, to = 1.968 }, -- Э, фраер! А ну стоять!
			{ file = "voice_bandit_1", from = 2.318, to = 4.269 }, -- Шухер, братва! Чужой!
			{ file = "voice_bandit_1", from = 4.619, to = 6.319 }, -- Вали его, пока не опомнился!
		},
		s2 = {
			{ file = "voice_bandit_2", from = 0.000, to = 2.020 }, -- Опа! Гляди, кто пришёл!
			{ file = "voice_bandit_2", from = 2.370, to = 4.451 }, -- Слышь, ты! Стволы на землю!
			{ file = "voice_bandit_2", from = 4.801, to = 6.944 }, -- Пацаны, у нас гости! Мочи!
		},
		s3 = {
			{ file = "voice_bandit_3", from = 0.000, to = 1.590 }, -- Э, ты с какого района?
			{ file = "voice_bandit_3", from = 1.940, to = 4.088 }, -- Атас, пацаны! У него ствол!
			{ file = "voice_bandit_3", from = 4.438, to = 6.493 }, -- О, лошара идёт! Щипай его!
		},
	},
	fight = {
		s1 = {
			{ file = "voice_bandit_1", from = 6.669, to = 8.094 }, -- Обходи эту шелупонь!
			{ file = "voice_bandit_1", from = 8.444, to = 10.160 }, -- Сбоку, сбоку заходи!
			{ file = "voice_bandit_1", from = 10.510, to = 12.096 }, -- Дави его, чего встали!
			{ file = "voice_bandit_1", from = 12.446, to = 13.916 }, -- Прикрой, я пустой!
		},
		s2 = {
			{ file = "voice_bandit_2", from = 7.294, to = 9.340 }, -- Обходи эту шелупонь, обходи!
			{ file = "voice_bandit_2", from = 9.690, to = 11.136 }, -- Не давай ему высунуться!
			{ file = "voice_bandit_2", from = 11.486, to = 13.455 }, -- Ща я тебя достану, бродяга!
			{ file = "voice_bandit_2", from = 13.805, to = 15.891 }, -- Маслят подкиньте, пустой я!
		},
		s3 = {
			{ file = "voice_bandit_3", from = 6.843, to = 8.628 }, -- Обходи, обходи эту шелупонь!
			{ file = "voice_bandit_3", from = 8.978, to = 10.912 }, -- Я слева, ты справа! Погнали!
			{ file = "voice_bandit_3", from = 11.262, to = 13.584 }, -- Чё ты прячешься? Выходи, побазарим!
			{ file = "voice_bandit_3", from = 13.934, to = 15.299 }, -- Заклинило, прикройте!
		},
	},
	hurt = {
		s1 = {
			{ file = "voice_bandit_1", from = 14.266, to = 16.161 }, -- А-ай! Маслину поймал!
			{ file = "voice_bandit_1", from = 16.511, to = 17.868 }, -- Зацепил, гад!
			{ file = "voice_bandit_1", from = 18.218, to = 19.936 }, -- Ох, бок прострелил!
			{ file = "voice_bandit_rough", from = 0.000, to = 2.509 }, -- Бляяяя! Я маслину поймал!
		},
		s2 = {
			{ file = "voice_bandit_2", from = 16.241, to = 18.108 }, -- Маслину поймал, пацаны!
			{ file = "voice_bandit_2", from = 18.458, to = 19.729 }, -- Ах ты, гнида!
			{ file = "voice_bandit_2", from = 20.079, to = 21.823 }, -- Дырявый я, дырявый!
			{ file = "voice_bandit_rough", from = 2.859, to = 5.501 }, -- Бляяяя! Я маслину поймал!
		},
		s3 = {
			{ file = "voice_bandit_3", from = 15.649, to = 17.478 }, -- Ай-ай-ай! Маслину поймал!
			{ file = "voice_bandit_3", from = 17.828, to = 19.053 }, -- Больно же, ты чё!
			{ file = "voice_bandit_3", from = 19.403, to = 21.609 }, -- Кровь... Пацаны, у меня кровь!
			{ file = "voice_bandit_rough", from = 5.851, to = 8.083 }, -- Бляяяя! Я маслину поймал!
		},
	},
	death = {
		s1 = {
			{ file = "voice_bandit_1", from = 20.286, to = 22.347 }, -- Всё, братва... отгулял.
			{ file = "voice_bandit_1", from = 22.697, to = 23.451 }, -- Амба...
		},
		s2 = {
			{ file = "voice_bandit_2", from = 22.173, to = 24.056 }, -- Мамке... не говорите.
			{ file = "voice_bandit_2", from = 24.406, to = 26.215 }, -- Приплыли...
		},
		s3 = {
			{ file = "voice_bandit_3", from = 21.959, to = 24.386 }, -- Пацаны... я всё.
			{ file = "voice_bandit_3", from = 24.736, to = 26.126 }, -- За что...
		},
	},
	lost = {
		s1 = {
			{ file = "voice_bandit_1", from = 23.801, to = 25.444 }, -- Куда делся этот фраер?
			{ file = "voice_bandit_1", from = 25.794, to = 28.113 }, -- Затихарился, крыса. Ищите!
		},
		s2 = {
			{ file = "voice_bandit_2", from = 26.565, to = 28.655 }, -- Слился, гад. Ну ничего.
			{ file = "voice_bandit_2", from = 29.005, to = 30.995 }, -- Да где он? Только что тут был!
		},
		s3 = {
			{ file = "voice_bandit_3", from = 26.476, to = 28.266 }, -- Э, а где он?
			{ file = "voice_bandit_rough", from = 8.433, to = 11.103 }, -- Зассал и смылся. Бывает.
		},
	},
	kill = {
		s1 = {
			{ file = "voice_bandit_1", from = 28.463, to = 29.865 }, -- Готов, фраер!
			{ file = "voice_bandit_1", from = 30.215, to = 31.981 }, -- Отбегался!
		},
		s2 = {
			{ file = "voice_bandit_2", from = 31.345, to = 33.237 }, -- Минус один, пацаны!
			{ file = "voice_bandit_2", from = 33.587, to = 36.091 }, -- Лежи, бродяга, не простудись.
		},
		s3 = {
			{ file = "voice_bandit_3", from = 28.616, to = 30.923 }, -- Чё, допрыгался?
			{ file = "voice_bandit_3", from = 31.273, to = 32.637 }, -- Видали, как я его?
		},
	},
	calm = {
		s1 = {
			{ file = "voice_bandit_1", from = 32.331, to = 36.121 }, -- Скучно, братва. Хоть бы лох какой прошёл.
			{ file = "voice_bandit_1", from = 36.471, to = 40.091 }, -- Кто мою тушёнку взял? Лучше сам признайся.
			{ file = "voice_bandit_1", from = 40.441, to = 43.511 }, -- Дождь этот... Все кости ломит.
		},
		s2 = {
			{ file = "voice_bandit_2", from = 36.441, to = 38.189 }, -- Слышь, займи до пятницы.
			{ file = "voice_bandit_2", from = 38.539, to = 41.309 }, -- Опять мне на шухере стоять. Нашли крайнего.
			{ file = "voice_bandit_2", from = 41.659, to = 45.021 }, -- Хабар поделим, и на Большую землю. Хватит с меня.
		},
		s3 = {
			{ file = "voice_bandit_3", from = 32.987, to = 33.925 }, -- Семки есть у кого?
			{ file = "voice_bandit_3", from = 34.275, to = 37.995 }, -- Прикинь, вчера в болоте кроссовок утопил. Новый!
			{ file = "voice_bandit_3", from = 38.345, to = 40.815 }, -- Тихо чё-то. Аж скучно.
		},
	},
}
local guard: { [string]: Clip } = {
	["Проходи, не задерживайся"] = { file = "voice_bar_guard", from = 0.000, to = 2.317 },
}
return { barks = barks, guard = guard }
