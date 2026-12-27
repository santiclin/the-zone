-- Засады у самых порталов: игрок выходил под удар раньше, чем успевал осмотреться.
-- Подземелья расставляют своих сами (scripts/studio/under_*.luau), здесь только поверхность.
-- Логово кровососов Мёртвого леса стояло в 12 studs от люка «Гаммы». Видят они на 75, поэтому теперь до люка больше 90.
-- В конце печатает все логова ближе 40 studs к порталу. Запуск: Studio, режим Edit. Повторный запуск безопасен.
local CollectionService = game:GetService("CollectionService")
local lair = workspace.ZoneWorld.Regions:FindFirstChild("MutantSpawn_ShadeLair", true)
assert(lair and lair:IsA("BasePart"), "MutantSpawn_ShadeLair не найден")
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain }
local hit = workspace:Raycast(Vector3.new(-268, 80, -738), Vector3.new(0, -120, 0), ground)
assert(hit, "здесь нет земли")
lair.CFrame = CFrame.new(-268, hit.Position.Y + 1, -738)
lair:SetAttribute("TerritoryRadius", 28)
local out = { "логово: " .. tostring(lair.Position) }
for _, portal in CollectionService:GetTagged("Zone_Portal") do
	local at = portal:GetPivot().Position
	for _, tag in { "Zone_MutantSpawn", "Zone_NpcSpawn" } do
		for _, den in CollectionService:GetTagged(tag) do
			local d = (den:GetPivot().Position - at).Magnitude
			if d < 40 then table.insert(out, ("%s — %s: %d"):format(portal.Name, den.Name, d)) end
		end
	end
end
return table.concat(out, "\n")
