-- Убирает с карты прежний вид аномалий: искры, лампу и фон рисует и играет клиент
-- (Client/AnomalyController). Чистит и образцы в WorldAssets, и скрипт мира, который дёргал искры.
-- Можно запускать повторно.
local CollectionService = game:GetService("CollectionService")
local OLD = { IdleVFX = true, DischargeVFX = true, AnomalyLight = true, AmbientAudio = true, SpatialEmitter = true }

local removed = 0
local function clean(root)
	for _, d in root:GetDescendants() do
		if OLD[d.Name] or (d:IsA("Wire") and d.Name == "Wire") then
			d:Destroy()
			removed += 1
		end
	end
end
for _, model in CollectionService:GetTagged("Zone_Anomaly") do
	clean(model)
end
clean(game.ReplicatedStorage.Zone.WorldAssets.Anomalies)

local world = game.ServerScriptService.ZoneWorld.ZoneWorldAtmosphere
local source = world.Source
local from = source:find("-- Reactive Anomaly Discharge VFX watcher", 1, true)
local to = source:find("-- Weather & Blowout state machine", 1, true)
if from and to then
	world.Source = source:sub(1, from - 1)
		.. "-- Аномалии рисует и озвучивает клиент: Zone.Client.AnomalyController.\n\n"
		.. source:sub(to)
end
print("убрано объектов: " .. removed)
