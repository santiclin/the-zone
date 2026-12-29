--!strict
-- Очередь слов одного человека: начатую фразу он договаривает. Новая ждёт своей очереди или пропадает. Чистая логика.

export type Mouth = { text: string?, till: number } -- что говорит и до какого времени

local GAP = 0.4 -- вдох между фразами
local LONGEST = 25 -- дольше этого ждать незачем: слова уже не к месту

local Speech = {}

function Speech.new(): Mouth
	return { text = nil, till = 0 }
end

function Speech.talking(mouth: Mouth?, now: number): boolean
	return mouth ~= nil and now < mouth.till
end

-- Занять рот фразой на seconds секунд. Возвращает, через сколько секунд её говорить; nil — не говорить вовсе.
-- patient: фраза важная и дождётся конца прежней, обычная болтовня пропадает.
function Speech.reserve(mouth: Mouth, now: number, text: string, seconds: number, patient: boolean): number?
	local wait = 0
	if now < mouth.till then
		if not patient or mouth.text == text or mouth.till - now > LONGEST then
			return nil
		end
		wait = mouth.till - now + GAP
	end
	mouth.text = text
	mouth.till = now + wait + seconds
	return wait
end

return Speech
