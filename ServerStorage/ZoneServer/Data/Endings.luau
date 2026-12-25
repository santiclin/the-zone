--!strict
-- Концовки сюжета «Тихий сигнал». Наступает та, чьё финальное задание сдано.

export type EndingDef = { id: string, title: string, text: string }

local defs: { [string]: EndingDef } = {
	tuned = {
		id = "tuned",
		title = "Настройка",
		text = "Вельц подобрал ответную частоту. Сигнал больше не зовёт людей к реактору — теперь он отвечает на вопросы. Кто задаёт их следующим, доктор не говорит.",
	},
	silence = {
		id = "silence",
		title = "Тишина",
		text = "Передатчик замолчал. Гарнизон закрыл дело и удвоил посты. Впервые за годы в эфире нет ничего, и к этой тишине трудно привыкнуть.",
	},
	open_air = {
		id = "open_air",
		title = "Открытый эфир",
		text = "Записи «Глубины» ушли на всех частотах сразу. К утру о них знали по обе стороны периметра. Пидорович поставил вам стакан и сказал, что теперь дорога домой будет людной.",
	},
}

local Endings = {}

function Endings.get(id: string): EndingDef?
	return defs[id]
end

function Endings.all(): { [string]: EndingDef }
	return defs
end

return Endings
