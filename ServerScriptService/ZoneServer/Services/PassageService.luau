--!strict
-- Переход через люк, лодку, ворота или дверь. Клиент гасит экран и показывает сцену, сервер в это время
-- переносит игрока. Пока сцена идёт, игрока для мира нет: ни урона, ни врагов (Session.staged).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local C = require(Shared.Config).Passage
local Passage = require(ServerStorage.ZoneServer.Core.Passage)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local PlayerService = require(script.Parent.PlayerService)

type Session = PlayerService.Session

local PassageService = {}

-- answered: клиент сказал, что сцена кончилась
local going: { [Player]: { answered: boolean } } = {}

-- Сцена на лодке и у ворот снимается в настоящем мире: он не должен выгрузиться, когда игрок уже на другой стороне.
local function lend(player: Player, spots: { Vector3 }): { BasePart }
	local out: { BasePart } = {}
	for _, at in spots do
		local part = Instance.new("Part")
		part.Name = "ZoneSceneFocus"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency = 1
		part.Position = at
		part.Parent = workspace
		pcall(function()
			player:AddReplicationFocus(part)
		end)
		table.insert(out, part)
	end
	return out
end

local function giveBack(player: Player, parts: { BasePart })
	for _, part in parts do
		pcall(function()
			player:RemoveReplicationFocus(part)
		end)
		part:Destroy()
	end
end

-- Перенести игрока в to со сценой. from — где он стоит, name — куда идёт, portalId — откуда вход.
-- hours — дорога с проводником: столько часов проходит; moved вызывается, пока экран чёрный.
function PassageService.go(
	s: Session,
	portalId: string?,
	name: string,
	from: Vector3,
	to: CFrame,
	hours: number?,
	moved: (() -> ())?
)
	local player = s.player
	if going[player] then
		return
	end
	local mine = { answered = false }
	going[player] = mine
	s.staged = true
	local kind: Types.PassageKind = if hours then "Walk" else Passage.kind(portalId, from.Y, to.Position.Y, C.Deep)
	local far: { BasePart } = {}
	if kind == "Boat" or kind == "Gate" then
		far = lend(player, { from, from:Lerp(to.Position, 0.5) })
	end
	local view: Types.PassageView = {
		kind = kind :: any,
		down = Passage.down(from.Y, to.Position.Y),
		depth = math.abs(to.Position.Y - from.Y),
		name = name,
		from = from,
		to = to,
		hours = hours,
	}
	Net.send(player, "Passage", view)
	task.wait(C.Cover)
	local started = os.clock()
	if player.Parent and not s.dead then
		PlayerService.teleport(s, to)
		if moved then
			moved()
		end
	end
	while
		player.Parent
		and not s.dead
		and not Passage.over(true, mine.answered, os.clock() - started, C.Limit[kind] or 12)
	do
		task.wait(0.05)
	end
	giveBack(player, far)
	if going[player] == mine then
		going[player] = nil
		s.staged = false
	end
end

function PassageService.busy(player: Player): boolean
	return going[player] ~= nil
end

function PassageService.start() end

function PassageService.init()
	Net.onEvent("PassageDone", 2, 3, function(player)
		local mine = going[player]
		if mine then
			mine.answered = true
		end
	end)
	PlayerService.Removing:Connect(function(s)
		going[s.player] = nil
	end)
end

return PassageService
