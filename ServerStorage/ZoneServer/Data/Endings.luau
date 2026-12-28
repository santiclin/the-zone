--!strict
-- Чем кончается сюжет. Сначала решается судьба сигнала (выбор стороны), игра после этого идёт дальше:
-- за сигналом стоят люди в реакторе. Концовка наступает у Монолита или за пультом.

export type EndingDef = { id: string, title: string, text: string }

local signals: { [string]: EndingDef } = {
	tuned = {
		id = "tuned",
		title = "Настройка",
		text = "Вельц подобрал ответную частоту. Сигнал больше не зовёт людей к реактору, теперь он отвечает на вопросы. Кто задаёт их следующим, доктор не говорит.",
	},
	silence = {
		id = "silence",
		title = "Тишина",
		text = "Передатчик у пролома замолчал. Гарнизон закрыл дело и удвоил посты. Люди спят по ночам. Те, кто говорил через передатчик, никуда не делись.",
	},
	open_air = {
		id = "open_air",
		title = "Открытый эфир",
		text = "Записи «Глубины» ушли на всех частотах сразу. К утру о них знали по обе стороны периметра. Теперь никто не скажет, что его не предупреждали.",
	},
}

local defs: { [string]: EndingDef } = {
	refusal = {
		id = "refusal",
		title = "Отказ",
		text = "Капсулы пусты, и над станцией впервые за много лет тихо. Зона осталась, но её больше никто не ведёт. Меченого искали среди живых и среди мёртвых. Не нашли.",
	},
}

local Endings = {}

function Endings.get(id: string): EndingDef?
	return defs[id]
end

function Endings.all(): { [string]: EndingDef }
	return defs
end

function Endings.signal(id: string): EndingDef?
	return signals[id]
end

function Endings.signals(): { [string]: EndingDef }
	return signals
end

return Endings
