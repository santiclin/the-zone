--!strict
-- Тревога в отряде: заметил один, остальные подтягиваются по очереди, ближние раньше.
local Alarm = {}

export type Pace = { first: number, min: number, max: number } -- пауза до первого и между следующими, секунды

-- Через сколько секунд вступит каждый: distances — расстояния до заметившего, roll возвращает 0..1.
function Alarm.queue(distances: { number }, pace: Pace, roll: () -> number): { number }
	local order: { number } = {}
	for i in distances do
		order[i] = i
	end
	table.sort(order, function(a: number, b: number): boolean
		return if distances[a] == distances[b] then a < b else distances[a] < distances[b]
	end)
	local delays: { number } = table.create(#distances, 0)
	local at = pace.first
	for _, i in order do
		at += pace.min + (pace.max - pace.min) * roll()
		delays[i] = at
	end
	return delays
end

-- Очередь прошлой тревоги больше не действует.
function Alarm.stale(joinAt: number?, now: number, memory: number): boolean
	return joinAt == nil or now - joinAt > memory
end

return Alarm
