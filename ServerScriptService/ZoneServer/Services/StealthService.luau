--!strict
-- Полоски «Шум» и «Заметность»: сервер считает их по тем же правилам, по которым игрока видят и слышат NPC,
-- и кладёт в атрибуты игрока. Меняются не чаще пяти раз в секунду.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Zone.Shared.Config)

local AIService = require(script.Parent.AIService)
local PlayerService = require(script.Parent.PlayerService)

local StealthService = {}

local function put(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function step(value: number): number
	return math.round(value * 20) / 20
end

function StealthService.init() end

function StealthService.start()
	task.spawn(function()
		while true do
			task.wait(Config.Stealth.Refresh)
			for _, s in PlayerService.all() do
				local out = s.loaded and not s.dead and not s.staged and s.root ~= nil
				local noise, sight = 0, 0
				if out then
					noise, sight = AIService.exposure(s)
				end
				put(s.player, "ZoneNoise", step(noise))
				put(s.player, "ZoneSight", step(sight))
				put(s.player, "ZoneSpotted", out and AIService.tracked(s.player))
			end
		end
	end)
end

return StealthService
