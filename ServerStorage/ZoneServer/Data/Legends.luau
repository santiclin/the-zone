--!strict
-- Кто ходит в отрядах к началу игры: имена и счёт для рейтинга. Отряд → люди.
-- Погибшего сменяет новичок со своим именем (Data/NpcNames), поэтому список живёт только до первых потерь.

export type Legend = { name: string, score: number }

local crews: { [string]: { Legend } } = {
	drifters_a = {
		{ name = "Лёха Черпак", score = 210 },
		{ name = "Женя Щегол", score = 120 },
		{ name = "Паша Кефир", score = 70 },
	},
	drifters_b = {
		{ name = "Макар Дрезина", score = 1480 },
		{ name = "Степан Карбид", score = 1120 },
		{ name = "Захар Телогрейка", score = 860 },
	},
	hunters_a = {
		{ name = "Егерь", score = 2650 },
		{ name = "Тимур Семафор", score = 1240 },
	},
	loner_a = { { name = "Бирюк", score = 3050 } },
	loner_b = { { name = "Молчун", score = 2280 } },
	loner_c = { { name = "Игнат Компас", score = 1910 } },
	freedom_a = {
		{ name = "Ветеран Клён", score = 2120 },
		{ name = "Вольный Ветер", score = 1350 },
		{ name = "Весёлый Бубен", score = 940 },
	},
	freedom_b = {
		{ name = "Вольный Чиж", score = 1010 },
		{ name = "Весёлый Рыжик", score = 520 },
	},
	bulwark_a = {
		{ name = "Старший дозора Кремень", score = 2430 },
		{ name = "Дозорный Набат", score = 1560 },
		{ name = "Заставный Кряж", score = 1080 },
	},
	bulwark_b = {
		{ name = "Старший дозора Рубеж", score = 1690 },
		{ name = "Дозорный Засов", score = 890 },
		{ name = "Заставный Обух", score = 610 },
	},
	scavengers_a = {
		{ name = "Рустам Холера", score = 760 },
		{ name = "Гоша Заноза", score = 340 },
		{ name = "Вадик Окурок", score = 190 },
		{ name = "Славик Жмых", score = 90 },
	},
	scavengers_b = {
		{ name = "Жора Щербатый", score = 1820 },
		{ name = "Артур Рашпиль", score = 1170 },
		{ name = "Боря Мазут", score = 480 },
	},
	-- живут на базах и в отряды не ходят (People.Camps): их счёт растёт вместе с делами своих
	camp_drifters = {
		{ name = "Савелий Подкова", score = 1390 },
		{ name = "Нюра Сквозняк", score = 1050 },
		{ name = "Ефим Прокладка", score = 640 },
		{ name = "Филя Кочерга", score = 380 },
		{ name = "Тоха Бублик", score = 160 },
	},
	camp_bulwark = {
		{ name = "Старший дозора Гранит", score = 1740 },
		{ name = "Дозорный Шлагбаум", score = 970 },
		{ name = "Заставный Бруствер", score = 450 },
	},
	camp_freedom = {
		{ name = "Ветеран Репей", score = 1620 },
		{ name = "Вольный Скворец", score = 780 },
		{ name = "Весёлый Чайник", score = 310 },
	},
	researchers_a = {
		{ name = "Инженер Гербер", score = 720 },
		{ name = "Радиолог Орлич", score = 430 },
	},
}

return crews
