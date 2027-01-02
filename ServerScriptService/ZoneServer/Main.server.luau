--!strict
-- Точка входа сервера The Zone. Порядок важен: сервисы инициализируются по зависимостям.

local Net = require(script.Parent.Lib.Net)
local Services = script.Parent.Services

type Service = { init: () -> (), start: () -> () }

local order: { ModuleScript } = {
	Services.DevService, -- первым: в Studio строит полигон до сканирования маркеров
	Services.DataService,
	Services.PlayerService,
	Services.InventoryService,
	Services.VitalsService,
	Services.EnvironmentService,
	Services.FactionService,
	Services.RadioService,
	Services.StashService,
	Services.LootService,
	Services.AIService,
	Services.CombatService,
	Services.AnomalyService,
	Services.ThrowService,
	Services.GrenadeService,
	Services.PoltergeistService,
	Services.GogglesService,
	Services.TacticsService,
	Services.QuestService,
	Services.ArenaService,
	Services.TraderService,
	Services.RatingService,
	Services.RoutineService,
	Services.WorldEventService,
	Services.ALifeService,
	Services.EventService,
	Services.SmallTalkService,
	Services.ChatterService,
	Services.StealthService,
	Services.WoundedService,
	Services.BodyService,
	Services.CaptiveService,
	Services.PassageService,
	Services.RespawnService,
	Services.GuideService,
	Services.SaveService,
	Services.LeaderService,
	Services.FinaleService,
	Services.MetricsService, -- только слушает остальных
	Services.ReachabilityService, -- последним: только отчёт в Output
}

local started = os.clock()
Net.init()

local loaded: { { name: string, service: Service } } = {}
for _, module in order do
	local service = (require :: any)(module) :: Service
	table.insert(loaded, { name = module.Name, service = service })
end

for _, entry in loaded do
	local ok, err = (pcall :: any)(entry.service.init)
	if not ok then
		warn(("[Zone] %s.init failed: %s"):format(entry.name, tostring(err)))
	end
end
for _, entry in loaded do
	local ok, err = (pcall :: any)(entry.service.start)
	if not ok then
		warn(("[Zone] %s.start failed: %s"):format(entry.name, tostring(err)))
	end
end

print(("[Zone] сервер запущен за %.2f с, сервисов: %d"):format(os.clock() - started, #loaded))
