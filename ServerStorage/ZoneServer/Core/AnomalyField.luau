--!strict
-- Какие фоновые аномалии сейчас спят. Каждый выброс сдвигает окно по списку района (Data/Anomalies): одни гаснут,
-- другие загораются, а число действующих остаётся прежним. Чистая логика: раскладка зависит только от номера turn.

local Anomalies = require(script.Parent.Parent.Data.Anomalies)

local AnomalyField = {}

AnomalyField.Period = 60 -- через столько выбросов раскладка повторяется: делится на длину каждого списка

-- Имена на карте тех, кто при таком turn не действует. 0 — новая игра.
function AnomalyField.asleep(turn: number): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, name in Anomalies.never() do
		out["Anomaly_" .. name] = true
	end
	for _, group in Anomalies.groups() do
		local size = #group.names
		for i, name in group.names do
			local place = (i - 1 - turn * group.awake) % size -- место в окне: первые awake действуют
			if place >= group.awake then
				out["Anomaly_" .. name] = true
			end
		end
	end
	return out
end

function AnomalyField.next(turn: number): number
	return (turn + 1) % AnomalyField.Period
end

-- Номер из сохранения. Прежние сохранения его не знают: раскладка новой игры.
function AnomalyField.sanitize(raw: any): number
	if type(raw) ~= "number" or raw ~= raw then
		return 0
	end
	return math.clamp(math.floor(raw), 0, AnomalyField.Period - 1)
end

return AnomalyField
