--!strict
-- Проводники: в каких лагерях стоят, куда водят и что говорят. Лагерь — точка Zone_PlayerSpawn (SpawnId).

export type Camp = {
	id: string, -- SpawnId
	name: string,
	into: string, -- «отведи меня …»
	guide: string, -- GiverId проводника, который стоит здесь
	givers: { string }, -- сдал кому-то из них задание: значит, в лагере уже был
}

local Guides = {}

-- Порядок строк в разговоре.
Guides.Camps = {
	{
		id = "village_campfire_01",
		name = "Лагерь бродяг",
		into = "в лагерь бродяг",
		guide = "guide_village",
		givers = { "trader_yakov", "giver_wolf", "giver_tower", "giver_medic" },
	},
	{
		id = "swamp_campfire_01",
		name = "Болота",
		into = "на Болота, к учёным",
		guide = "guide_swamps",
		givers = { "trader_lab" },
	},
	{
		id = "crossroads_campfire_01",
		name = "Привал «Перекрёсток»",
		into = "на «Перекрёсток»",
		guide = "guide_crossroads",
		givers = { "giver_tavern", "giver_arena", "giver_voronin" },
	},
	{
		id = "works_01",
		name = "Завод «Агропром»",
		into = "на «Агропром»",
		guide = "guide_works",
		givers = { "giver_mole" },
	},
	{
		id = "yantar_01",
		name = "Янтарь",
		into = "на «Янтарь»",
		guide = "guide_yantar",
		givers = {},
	},
	{
		id = "zaton_campfire_01",
		name = "Затон",
		into = "на «Затон»",
		guide = "guide_zaton",
		givers = { "trader_skadovsk" },
	},
} :: { Camp }

Guides.How = "А как ты ходишь?"
-- Что отвечает каждый, если спросить, как он ходит.
Guides.Habits = {
	guide_village = "Тихо. Ставлю ногу туда, где вчера прошёл и не умер. За три года ни одного клиента не потерял, а двое, которые пошли короче, до сих пор идут.",
	guide_swamps = "По кочкам, где осока жёсткая. Мягкая врёт: сверху трава, снизу метра два воды. Меня дед учил, а его утка.",
	guide_crossroads = "Сначала слушаю, потом иду. Если птицы замолчали, сажусь и курю. Птица в Зоне умнее любого прибора, и батарейка у неё не садится.",
	guide_works = "Вдоль бетона. Завод большой, стены длинные, за стеной тебя не видно. Открытое место перехожу на рассвете, когда у часовых глаза слипаются.",
	guide_yantar = "С хорошей головой и плохой памятью. Тут лучше не запоминать, что слышал по дороге. Мне за это даже доплачивали, но я забыл кто.",
	guide_zaton = "По старому фарватеру. Воды нет, а русло осталось, в нём ветер дует мимо и собаки следа не берут. Раньше я тут баржи водил, теперь вот людей.",
}

Guides.Ask =
	"Куда тебе? Веду только туда, где ты уже был: чужой дороги ноги не помнят."
Guides.Nowhere =
	"Вести тебя некуда: ты ещё нигде не был. Походи сам, а обратно дорогу я найду."
Guides.Gone = "Иди след в след. Остановлюсь я, остановишься и ты."

-- Почему сейчас не поведёт.
Guides.Refusals = {
	Money = "Это %d рублей, а у тебя столько нет. В долг не вожу: вдруг не дойдём, с кого потом спрашивать.",
	Emission = "Слышишь, небо гудит? Сейчас прячутся, а не гуляют. Приходи, когда стихнет.",
	Bleeding = "С тебя капает. Сначала перевяжись: собаки такой след за километр берут.",
	Weight = "Куда ты столько нагрёб? С таким мешком мы и до поворота не дойдём. Сбрось лишнее.",
	Hostiles = "Рядом чужие. Пока они здесь, я с места не сойду.",
	Besieged = "Там сейчас стреляют. Поищи другое место или подожди.",
	Escort = "Ты же не один, за тобой человек идёт. Доведи его, потом поговорим.",
	Finale = "На станции такое творится, что туда и обратно дороги нет. Заканчивай, что начал.",
}

function Guides.camp(id: string): Camp?
	for _, c in Guides.Camps do
		if c.id == id then
			return c
		end
	end
	return nil
end

-- Лагерь, где стоит этот проводник.
function Guides.home(guide: string): Camp?
	for _, c in Guides.Camps do
		if c.guide == guide then
			return c
		end
	end
	return nil
end

return Guides
