-- NEXT-04: тайники там, где их ещё не было (подсказки и добыча: Data/Stashes.luau).
-- Запуск: Edit, после motor_pool.luau, works.luau, yantar.luau и zaton.luau. Помощники не нужны, можно повторять.
-- Остальные 24 тайника стоят на карте с прежних работ: ящики с IsHiddenStash.
local R = workspace.ZoneWorld.Regions
local sample = R.ResidentialDistrict.GameplayHooks.Loot_prip_stash_ferris

local spots = {
	{ "MotorPool", "motor_pool", "pool_stash_bus", "Рюкзак за автобусом", 2, 311, -88 },
	{ "AgropromWorks", "agroprom_works", "works_stash_chimney", "Рюкзак у трубы", 3, -683, -345 },
	{ "Yantar", "yantar", "yantar_stash_truck", "Тайник у грузовика", 3, -650, 299 },
}
local out = {}
for _, spot in spots do
	local region, regionId, id, title, tier, x, z = table.unpack(spot)
	local hooks = R[region]:FindFirstChild("GameplayHooks") or R[region]
	local old = hooks:FindFirstChild("Loot_" .. id)
	if old then
		old:Destroy()
	end
	local box = sample:Clone()
	box.Name = "Loot_" .. id
	for name, value in { ContainerId = id, RegionId = regionId, DisplayName = title, Tier = tier } do
		box:SetAttribute(name, value)
	end
	box.Parent = hooks
	local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0))
	local offset = sample:GetPivot().Position.Y - (select(1, sample:GetBoundingBox()).Position.Y - sample:GetExtentsSize().Y / 2)
	box:PivotTo(CFrame.new(x, hit.Position.Y + offset, z) * CFrame.Angles(0, x % 6, 0))
	table.insert(out, ("%s на %s, y %.1f"):format(id, hit.Instance:GetFullName(), hit.Position.Y))
end
return table.concat(out, "\n")
