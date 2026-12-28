--!strict
-- Фразы людей без заданий и товара. Общие для всех: игрок нажал «Поговорить», человек сказал одну случайную.
-- Озвучивает scripts/audio/voices.py --passers. Новая фраза без записи не пройдёт tests/dialog.spec.

local SmallTalk = {}

local phrases: { string } = {
	"Как оно, сталкер?",
	"Здорово, бродяга. Живой, и уже хорошо.",
	"Удачной охоты, сталкер.",
	"Не стой на открытом месте, примета плохая.",
	"Хабар есть? Нет? Вот и у меня нет.",
	"Болт дешевле ноги. Кидай, не жалей.",
	"Тихо сегодня. Не нравится мне это.",
	"Ещё одна ходка, и домой. Третий год так говорю.",
	"Патроны береги. И себя заодно.",
	"Ну, бывай. Может, ещё свидимся.",
}

function SmallTalk.phrases(): { string }
	return phrases
end

-- Одна фраза, но не та, что звучала только что. roll от 0 до 1.
function SmallTalk.pick(list: { string }, last: string?, roll: number): string
	local i = math.clamp(math.floor(roll * #list) + 1, 1, #list)
	if list[i] == last then
		i = i % #list + 1
	end
	return list[i]
end

return SmallTalk
