--!strict
-- Ранги сталкеров по очкам рейтинга. Очки считает сервер (Core/Rating, Core/People).

export type Rank = {
	id: string,
	name: string,
	low: string, -- то же внутри фразы: «Лёха Черпак, опытный»
	from: number, -- с какого счёта
}

local Ranks = {}

local list: { Rank } = {
	{ id = "novice", name = "Новичок", low = "новичок", from = 0 },
	{ id = "skilled", name = "Опытный", low = "опытный", from = 250 },
	{ id = "veteran", name = "Ветеран", low = "ветеран", from = 800 },
	{ id = "master", name = "Мастер", low = "мастер", from = 1800 },
	{ id = "legend", name = "Легенда Зоны", low = "легенда Зоны", from = 3200 },
}

function Ranks.all(): { Rank }
	return list
end

-- Ранг и его номер, начиная с первого.
function Ranks.of(score: number): (Rank, number)
	local index = 1
	for i, r in list do
		if score >= r.from then
			index = i
		end
	end
	return list[index], index
end

function Ranks.next(score: number): Rank?
	local _, index = Ranks.of(score)
	return list[index + 1]
end

return Ranks
