--!strict
-- Последняя сцена: слова Меченого (секунды звука луга) и границы сцены. Голос звучит в самой записи луга (scripts/audio/finale.py).
export type Line = { from: number, to: number, text: string }
local refusal: { Line } = {
	{ from = 31.4, to = 34.1, text = "Я не знаю, правильно я поступил или нет." },
	{ from = 36.2, to = 38.2, text = "И, наверное, никогда не узнаю." },
	{ from = 40.8, to = 42.9, text = "Но я сделал выбор." },
	{ from = 44.6, to = 46.2, text = "Надеюсь, он был верным." },
}
return { refusal = refusal, cuts = { 11.2, 19.7, 29.4, 48.4 }, dark = 57, title = 58.6, finish = 64.5 }
