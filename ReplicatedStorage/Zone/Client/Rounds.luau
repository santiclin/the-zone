--!strict
-- Сколько патронов в магазине с учётом выстрелов, о которых сервер ещё не ответил.
-- Без этого на пустом магазине клиент успевал показать лишние выстрелы.
local WAIT = 1 -- секунд ждать ответа: столько выстрел считается потраченным
local Rounds = {}

export type Rounds = {
	left: (gun: string, loaded: number, now: number) -> number,
	spend: (now: number) -> (),
}

function Rounds.new(): Rounds
	local gun, known = "", 0
	local sent: { number } = {}
	return {
		-- loaded: число из последнего снимка инвентаря
		left = function(id: string, loaded: number, now: number): number
			if id ~= gun or loaded > known then
				table.clear(sent)
			end
			for _ = 1, math.min(#sent, known - loaded) do
				table.remove(sent, 1) -- эти выстрелы сервер уже учёл
			end
			gun, known = id, loaded
			while sent[1] and now - sent[1] > WAIT do
				table.remove(sent, 1)
			end
			return math.max(0, loaded - #sent)
		end,
		spend = function(now: number)
			table.insert(sent, now)
		end,
	}
end

return Rounds
