-- Точки возрождения у дальних костров. Отдых сохраняет ближайшую к костру точку, а все точки
-- стояли в стартовом лагере: после смерти в Мёртвом лесу игрок шёл назад 850 studs.
-- У костров на свалке и в лесу точки нет намеренно: рядом враги, оттуда вернёт к перекрёстку.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")
local regions = workspace.ZoneWorld.Regions

local POINTS = {
	{ region = "CrossroadsHub", regionId = "crossroads_hub", id = "crossroads_campfire_01", fire = "Campfire_CrossroadsHub" },
	{ region = "Swamps", regionId = "swamps", id = "swamp_campfire_01", fire = "Campfire_SwampOutpost" },
}

-- В лесу точка была и не прижилась: рядом логово теневиков
local old = regions.DeadForest.GameplayHooks:FindFirstChild("PlayerSpawn_DeadForest")
if old then
	old:Destroy()
end

for _, p in POINTS do
	local hooks = regions[p.region].GameplayHooks
	local fire = hooks[p.fire]
	local center = if fire:IsA("Model") then fire:GetPivot().Position else fire.Position
	-- к востоку от огня площадка свободна у обоих костров
	local from = center + Vector3.new(8, 10, 0)
	local ground = workspace:Raycast(from, Vector3.new(0, -20, 0))
	assert(ground, "нет земли у костра " .. p.fire)
	local name = "PlayerSpawn_" .. p.region
	local part = hooks:FindFirstChild(name) or Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(3, 0.4, 3)
	part.Position = ground.Position + Vector3.new(0, 0.4, 0)
	part:SetAttribute("SpawnId", p.id)
	part:SetAttribute("RegionId", p.regionId)
	part:SetAttribute("FacingYaw", 90) -- лицом к огню
	part:SetAttribute("IsDefault", false)
	part.Parent = hooks
	CollectionService:AddTag(part, "Zone_PlayerSpawn")
end
