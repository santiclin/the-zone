--!strict
-- Статистика по событиям мира: вход, смерти, убийства, регионы. Деньги и задания пишут сами сервисы через Lib/Metrics.
-- Личных данных в событиях нет: только id предметов, заданий, регионов и причин смерти.

local Metrics = require(script.Parent.Parent.Lib.Metrics)
local AIService = require(script.Parent.AIService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local PlayerService = require(script.Parent.PlayerService)
local VitalsService = require(script.Parent.VitalsService)

local MetricsService = {}

-- Регион пишется один раз за вход в игру: иначе прогулка по границе забьёт лимит событий.
local seen: { [Player]: { [string]: boolean } } = {}

function MetricsService.init()
	PlayerService.Loaded:Connect(function(s)
		if not s.profile.introSeen then
			Metrics.onboarding(s.player, "Joined")
		end
	end)
	PlayerService.Removing:Connect(function(s)
		seen[s.player] = nil
	end)
	VitalsService.Died:Connect(function(s, cause, killer)
		Metrics.event(s.player, "Death", 1, cause, killer or "none", s.region or "none")
	end)
	AIService.NpcKilled:Connect(function(player, archetype)
		if player then
			Metrics.event(player, "Kill", 1, archetype)
		end
	end)
	EnvironmentService.RegionEntered:Connect(function(s, id)
		-- первый регион приходит раньше Loaded
		local mine = seen[s.player] or {}
		seen[s.player] = mine
		if not mine[id] then
			mine[id] = true
			Metrics.event(s.player, "RegionVisited", 1, id)
		end
	end)
end

function MetricsService.start() end

return MetricsService
