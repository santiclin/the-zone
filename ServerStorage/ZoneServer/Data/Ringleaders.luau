--!strict
-- Главари банд. Дерутся как обычные налётчики, но в руках у них именной ствол, и он остаётся на теле.
-- spawn: SpawnId маркера Zone_NpcSpawn с Count = 1. Убитый возвращается, пока игрок не взял его ствол
-- (Profile.trophies): главаря могли убить без игрока, а тело лежит недолго.

export type Ringleader = {
	spawn: string,
	name: string,
	weapon: string,
}

local list: { Ringleader } = {
	{ spawn = "scrap_chief", name = "Аршин", weapon = "smg_steady" }, -- копатели на «Свалке»
	{ spawn = "valley_chief", name = "Жернов", weapon = "shotgun_slug" }, -- «Тёмная долина», хозяин долговой тетради
}

local bySpawn: { [string]: Ringleader } = {}
for _, def in list do
	bySpawn[def.spawn] = def
end

local Ringleaders = {}

function Ringleaders.all(): { Ringleader }
	return list
end

function Ringleaders.get(spawn: string?): Ringleader?
	return bySpawn[spawn or ""]
end

-- Ствол главаря, который игрок ещё не брал. trophies: Profile.trophies.
function Ringleaders.wanted(def: Ringleader, trophies: { [string]: boolean }?): boolean
	return not (trophies and trophies[def.weapon])
end

function Ringleaders.isTrophy(itemId: string): boolean
	for _, def in list do
		if def.weapon == itemId then
			return true
		end
	end
	return false
end

function Ringleaders.sanitize(raw: any): { [string]: boolean }?
	if type(raw) ~= "table" then
		return nil
	end
	local out: { [string]: boolean } = {}
	for _, def in list do
		if raw[def.weapon] == true then
			out[def.weapon] = true
		end
	end
	return if next(out) then out else nil
end

return Ringleaders
