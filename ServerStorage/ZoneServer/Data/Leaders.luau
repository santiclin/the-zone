--!strict
-- Командиры группировок. Пока их задание не закрыто, они нужны сюжету и пули их не берут.
-- Потом их можно убить: это видно людям (Karma), их группировке и Монолиту (Core/Wish).

export type LeaderDef = {
	id: string, -- GiverId на карте
	name: string,
	faction: string,
	quest: string, -- после этого задания он больше никому не нужен
	archetype: string,
	look: string, -- облик тот же, что у стоящего на карте
	fallen: string, -- что узнаёт игрок
}

local list: { LeaderDef } = {
	{
		id = "giver_voronin",
		name = "Воронин",
		faction = "Bulwark",
		quest = "main_struck",
		archetype = "leader",
		look = "Drifter_Armor",
		fallen = "Воронин мёртв. «Заслон» вам этого не забудет",
	},
	{
		id = "giver_lukash",
		name = "Лукаш",
		faction = "Freedom",
		quest = "main_witness",
		archetype = "leader",
		look = "Drifter_Vest",
		fallen = "Лукаш мёртв. «Свобода» вам этого не забудет",
	},
}

local Leaders = {}

function Leaders.all(): { LeaderDef }
	return list
end

function Leaders.get(id: string?): LeaderDef?
	for _, def in list do
		if def.id == id then
			return def
		end
	end
	return nil
end

-- Сколько командиров живо. fallen: Profile.fallen.
function Leaders.alive(fallen: { [string]: boolean }?): number
	local n = 0
	for _, def in list do
		if not (fallen and fallen[def.id]) then
			n += 1
		end
	end
	return n
end

function Leaders.sanitize(raw: any): { [string]: boolean }?
	if type(raw) ~= "table" then
		return nil
	end
	local out: { [string]: boolean } = {}
	for _, def in list do
		if raw[def.id] == true then
			out[def.id] = true
		end
	end
	return if next(out) then out else nil
end

return Leaders
