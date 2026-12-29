--!strict
-- Какое желание исполнит Монолит. Игрок его не выбирает: камень судит по тому, кого он убил, сколько
-- накопил и что о нём говорят. Чистая логика, условия проверяются сверху вниз.

local Karma = require(script.Parent.Karma)

local Wish = {}

Wish.Stone = "interact_reactor_core" -- Zone_QuestObject Монолита
Wish.Voice = "stone_voice" -- собеседник
Wish.Rich = 25000

-- alive: сколько командиров (Data/Leaders) ещё живо.
function Wish.grant(alive: number, money: number, karma: number): string
	if alive <= 0 then
		return "power"
	elseif money >= Wish.Rich then
		return "wealth"
	elseif karma >= Karma.Excellent then
		return "clean"
	elseif karma <= Karma.VeryBad then
		return "mankind"
	end
	return "immortality"
end

return Wish
