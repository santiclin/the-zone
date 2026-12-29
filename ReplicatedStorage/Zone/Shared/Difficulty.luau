--!strict
-- Сложность (TZ_NEXT.md, 0.2). Меняется только урон по игроку: оружие и здоровье врагов настраивал владелец.
-- «Ветеран» — прежний баланс. В старых сохранениях поля нет, для них это «Сталкер». Падения одинаковы для всех.

export type Tier = {
	id: string,
	name: string,
	text: string,
	hurt: number, -- урон от пуль, когтей и ударов
	harm: number, -- урон аномалий и выброса, доза радиации, кровотечение
}

local Difficulty = {}

Difficulty.DEFAULT = "stalker"
Difficulty.TIERS = {
	{
		id = "rookie",
		name = "Новичок",
		text = "Враги бьют вдвое слабее, аномалии прощают ошибку. Чтобы узнать историю.",
		hurt = 0.5,
		harm = 0.6,
	},
	{
		id = "stalker",
		name = "Сталкер",
		text = "Зона опасна, но справедлива: из засады можно выйти живым, если не стоять на месте.",
		hurt = 0.75,
		harm = 0.8,
	},
	{
		id = "veteran",
		name = "Ветеран",
		text = "Пара точных очередей убивает. Без укрытий и аптечек далеко не уйти.",
		hurt = 1,
		harm = 1,
	},
	{
		id = "master",
		name = "Мастер",
		text = "Ошибок не прощают ни люди, ни аномалии. Для тех, кто Зону уже прошёл.",
		hurt = 1.3,
		harm = 1.2,
	},
} :: { Tier }

local FIGHT: { [string]: boolean } = { Bullet = true, Claw = true, Melee = true }

local byId: { [string]: Tier } = {}
for _, tier in Difficulty.TIERS do
	byId[tier.id] = tier
end

function Difficulty.valid(id: any): boolean
	return type(id) == "string" and byId[id] ~= nil
end

function Difficulty.get(id: any): Tier
	return if type(id) == "string" and byId[id] then byId[id] else byId[Difficulty.DEFAULT]
end

-- Номер строки в меню.
function Difficulty.index(id: any): number
	return table.find(Difficulty.TIERS, Difficulty.get(id)) or 1
end

function Difficulty.damage(id: any, damageType: string): number
	if damageType == "Fall" then
		return 1
	end
	local tier = Difficulty.get(id)
	return if FIGHT[damageType] then tier.hurt else tier.harm
end

return Difficulty
