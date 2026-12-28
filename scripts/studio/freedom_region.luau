-- ART:freedom_region
-- Граница региона «Лагерь «Свободы»» (freedom_camp) у стены завода: отряды «Свободы» считают его домом.
-- Запуск: Studio, режим Edit, execute_luau или Command Bar. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")
local markers = workspace.ZoneWorld.WorldMarkers
local NAME = "Region_FreedomCamp"
local old = markers:FindFirstChild(NAME)
if old then
	old:Destroy()
end
local part = markers.Region_AbandonedFactory:Clone()
part.Name = NAME
part.Size = Vector3.new(72, 120, 52) -- меньше завода, поэтому внутри него главнее
part.Position = Vector3.new(522, 55, -530)
for key, value in { RegionId = "freedom_camp", DisplayName = "Лагерь «Свободы»", DangerTier = 1, AmbientProfile = "industrial", FogDensityBias = 0.05 } do
	part:SetAttribute(key, value)
end
part.Parent = markers
return NAME .. " " .. tostring(CollectionService:HasTag(part, "Zone_RegionVolume"))
