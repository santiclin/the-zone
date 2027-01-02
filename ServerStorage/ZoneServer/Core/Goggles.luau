--!strict
-- Заряд прибора ночного видения: 0..1. Чистая логика.
local Config = require(game:GetService("ReplicatedStorage").Zone.Shared.Config)
local C = Config.Goggles

local Goggles = {}

function Goggles.step(charge: number, on: boolean, dt: number): number
	return math.clamp(charge + (if on then -dt / C.Work else dt / C.Recharge), 0, 1)
end

-- Севший прибор включится, только когда наберёт немного заряда: иначе он мигал бы каждую секунду.
function Goggles.ready(charge: number): boolean
	return charge >= C.Least
end

return Goggles
