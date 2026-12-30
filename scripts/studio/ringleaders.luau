-- NEXT-06: главари банд (Data/Ringleaders). Каждый занимает место одного из трёх бандитов рядом: врагов больше не становится.
-- Запуск: Edit, после scrap_hills.luau и dark_valley.luau. Помощники не нужны, можно повторять.
local R = workspace.ZoneWorld.Regions
local CHIEFS = {
	{ like = R.VehicleGraveyard.ScrapHooks.NpcSpawn_ScrapDiggers, name = "NpcSpawn_ScrapChief", id = "scrap_chief", x = 480.8, z = -217 },
	{ like = R.DarkValley.GameplayHooks.NpcSpawn_ValleyYard, name = "NpcSpawn_ValleyChief", id = "valley_chief", x = 638, z = -638 },
}
local log = {}
for _, c in CHIEFS do
	local old = c.like.Parent:FindFirstChild(c.name)
	if old then
		old:Destroy()
	end
	local mark = c.like:Clone()
	mark.Name = c.name
	mark:SetAttribute("SpawnId", c.id)
	mark:SetAttribute("Count", 1)
	mark:SetAttribute("PatrolRadius", 8)
	mark.Position = Vector3.new(c.x, c.like.Position.Y, c.z)
	mark.Parent = c.like.Parent
	c.like:SetAttribute("Count", 2)
	table.insert(log, c.id .. " " .. tostring(mark.Position))
end
return table.concat(log, "\n")
