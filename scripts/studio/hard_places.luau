-- NEXT-01: места, где бот без GOD погибал раз за разом (docs/status/claude.md, 29.12.2026).
-- Запуск: Edit, после npp.luau, npp_gate.luau, under_x10.luau и doctor.luau. Помощники не нужны, можно повторять.
local R = workspace.ZoneWorld.Regions

-- Ворота ЧАЭС. Кровососы слышат бой за сто с лишним studs и прибегали к обоим постам сразу.
-- Теперь они живут у градирни, в 170 от дороги: сторожат тайник на баке.
local npp = R.CentralZone.GameplayHooks
local shade = npp.MutantSpawn_CentralShade
shade.CFrame = CFrame.new(-185, 30, -1365)
shade:SetAttribute("TerritoryRadius", 40)
-- Держать оборону велят у створок, то есть внутри зоны: при 40 в секунду это смертельная доза за полминуты.
npp.RadZone_CentralCore:SetAttribute("RadPerSec", 12)

-- Х-10. После пульта кровососы уходят, а Хор спускается не сразу: раньше он вставал в 28 studs от игрока.
local lab = R.LabX10.GameplayHooks
for _, name in { "MutantSpawn_X10Shades", "MutantSpawn_X10ShadeArchive" } do
	lab[name]:SetAttribute("QuietAfter", "stop_radar_console")
end
lab.NpcSpawn_X10Choir:SetAttribute("WakeDelay", 30)

-- Дом Доктора: сначала один с юга, через полминуты двое с севера.
R.Zaton.GameplayHooks.Doctor.NpcSpawn_doctor_raid_north:SetAttribute("WakeDelay", 30)

-- Туннель промзоны: укрытие от выброса занимало его целиком вместе с двумя «Горнилами», и спрятавшийся сгорал.
-- Восточная половина теперь пустая, укрытие в ней; в западной «Горнило» осталось.
local wild = R.IndustrialCorridor.GameplayHooks
local retired = game:GetService("ServerStorage").ZoneWorldAssets.Retired
for _, name in { "Anomaly_wild_thermal_02", "ArtifactSpawn_wild_thermal_02" } do
	local old = wild:FindFirstChild(name, true)
	if old then
		old.Parent = retired
	end
end
local shelter = wild:FindFirstChild("Shelter_WildTunnel", true)
shelter.Size = Vector3.new(20, 10, 12)
shelter.CFrame = CFrame.new(-184, 22.6, -512)
return "трудные места: ворота ЧАЭС, Х-10, дом Доктора, туннель промзоны"
