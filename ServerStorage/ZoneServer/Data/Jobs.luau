--!strict
-- Дела, за которые берутся отряды: что об этом говорят в эфире и у костров.
-- Подстановки: {team} — группировка, {where} — куда ушли, {from} — откуда.

export type Kind = "Clear" | "Fetch" | "Escort"
export type JobDef = {
	title: string, -- в КПК
	hint: string,
	glyph: string,
	start: string,
	done: string,
	lost: string, -- отряд погиб
	talk: string, -- продолжение фразы «{team} …»
	danger: boolean,
}

local Jobs = {}

Jobs.defs = {
	Clear = {
		title = "Отряд чистит логово",
		hint = "Там зверьё. Можно помочь: об этом узнают",
		glyph = "skull",
		start = "{from}: отряд «{team}» взялся вычистить логово. Место: {where}",
		done = "{where}: логово пустое, до выброса там тихо. Сделал отряд «{team}»",
		lost = "Отряд «{team}» не вернулся из логова. Место: {where}",
		talk = "ушли чистить логово",
		danger = true,
	},
	Fetch = {
		title = "Отряд ищет артефакт",
		hint = "Идут к аномалиям и обратно. Артефакт потом ляжет на прилавок",
		glyph = "chemical",
		start = "{from}: отряд «{team}» подрядился принести артефакт. Ищут здесь: {where}",
		done = "{from}: отряд «{team}» принёс артефакт. Он уже на прилавке",
		lost = "Отряд «{team}» ушёл за артефактом и пропал. Место: {where}",
		talk = "ушли за артефактом",
		danger = false,
	},
	Escort = {
		title = "Отряд ведёт учёного",
		hint = "Учёный замеряет поля, бойцы его прикрывают",
		glyph = "people",
		start = "{from}: отряд «{team}» повёл учёного на замеры. Место: {where}",
		done = "{from}: учёный вернулся с замеров живым. Вёл отряд «{team}»",
		lost = "Учёный и отряд «{team}» с замеров не вернулись. Место: {where}",
		talk = "повели учёного на замеры",
		danger = false,
	},
} :: { [Kind]: JobDef }

-- Артефакт принесли туда, где его не купят.
Jobs.Kept = "{from}: отряд «{team}» вернулся с артефактом. Оставили себе"
-- Учёный погиб, а отряд цел.
Jobs.ScholarLost = "{where}: учёный погиб. Отряд «{team}» возвращается без него"
Jobs.Scholar = "Учёный с приборами"
Jobs.Thanks = "«{team}»: спасибо за помощь. Это запомнят"

-- Кому поручают. Бандиты, Хор и звери чужих дел не делают.
Jobs.Teams = { Drifters = true, Freedom = true, Bulwark = true, Garrison = true } :: { [string]: boolean }

-- Что приносят с поиска.
Jobs.Artifacts = { "art_battery", "art_veinroot", "art_twist", "art_droplet", "art_cinder", "art_shellstone" }

function Jobs.fill(text: string, words: { [string]: string }): string
	return (text:gsub("{(%a+)}", words))
end

return Jobs
