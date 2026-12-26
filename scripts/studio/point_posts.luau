-- Пост «Заслона» у костра в Мёртвом лесу: гарнизон точки point_forest (ServerStorage.ZoneServer.Data.Points).
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")

local hooks = workspace.ZoneWorld.Regions.DeadForest.GameplayHooks
local NAME = "NpcSpawn_ForestPost"
local old = hooks:FindFirstChild(NAME)
if old then
	old:Destroy()
end
local sample = workspace.ZoneWorld.Regions.IndustrialCorridor.GameplayHooks.NpcSpawn_WildMercs
local post = sample:Clone()
post.Name = NAME
for key, value in {
	NpcArchetype = "veteran_drifter",
	Faction = "Bulwark",
	Count = 3,
	PatrolRadius = 12,
	RespawnSeconds = 360,
	RegionId = "dead_forest",
	SpawnId = "forest_post_01",
	DangerTier = 3,
} do
	post:SetAttribute(key, value)
end
local x, z = -119, -743
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }
local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
assert(hit, "под точкой нет земли")
post:PivotTo(CFrame.new(hit.Position + Vector3.new(0, 3, 0)))
post.Parent = hooks

-- логово псов стояло в сорока шагах от поста, и гарнизон таял при каждом появлении игрока
local dogs = hooks.MutantSpawn_ForestDogs
local den = workspace:Raycast(Vector3.new(-42, 200, -712), Vector3.new(0, -400, 0), params)
assert(den, "под логовом нет земли")
dogs:PivotTo(CFrame.new(den.Position + Vector3.new(0, 3, 0)))
return ("%s: %s, теги %s"):format(NAME, tostring(post:GetPivot().Position), table.concat(CollectionService:GetTags(post), ","))
