-- УСТАРЕЛ 26.12.2026: бункер перенесён в холм (bunker_hill.luau). Не запускать: координаты прежние.
-- Старт новой игры в бункере Якова: точка появления внутри, лицом к прилавку.
-- До Якова 9 studs: разговор по F открывается с 10, подходить не нужно.
-- Прежние точки у костра и у входа остаются для возрождения.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")
local hooks = workspace.ZoneWorld.Regions.DriftersCamp.GameplayHooks
local bunker = workspace.ZoneWorld.Regions.DriftersCamp.Architecture.TraderBunker_Yakov
local floor = bunker:FindFirstChild("Floor", true)
assert(floor, "пол бункера не найден")

local spawnPart = hooks:FindFirstChild("PlayerSpawn_BunkerInside")
if spawnPart == nil then
	spawnPart = Instance.new("Part")
	spawnPart.Name = "PlayerSpawn_BunkerInside"
end
spawnPart.Anchored = true
spawnPart.CanCollide = false
spawnPart.CanTouch = false
spawnPart.CanQuery = false
spawnPart.CastShadow = false
spawnPart.Transparency = 1
spawnPart.Size = Vector3.new(3, 0.4, 3)
spawnPart.Position = Vector3.new(-46, floor.Position.Y + floor.Size.Y / 2 + 0.4, 38)
spawnPart:SetAttribute("SpawnId", "yakov_bunker_01")
spawnPart:SetAttribute("RegionId", "drifters_camp")
spawnPart:SetAttribute("FacingYaw", 90)
spawnPart.Parent = hooks
CollectionService:AddTag(spawnPart, "Zone_PlayerSpawn")

for _, inst in CollectionService:GetTagged("Zone_PlayerSpawn") do
	inst:SetAttribute("IsDefault", inst == spawnPart)
end
