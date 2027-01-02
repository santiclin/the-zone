-- ART:x18_poltergeist
-- Полтергейсты в Х-18 (NEXT-14): в котельной (колонны и котлы закрывают) и в камерах, в стороне от пути задания.
-- Маркер места, отдельные вещи для броска. Запуск: Edit, world_kit + lab_kit + этот скрипт, после under_x18_deep.luau. Можно повторять.
local LX = WORLD.Regions.LabX18
local g = fresh(LX, "Haunted")
local G = hooks("LabX18")
local OX, OZ, YC = 640, -666, -154.2
local function P(x: number, y: number, z: number, deg: number?): CFrame return CF(OX + x, y, OZ + z) * yaw(deg or 0) end
local function ghost(id: string, name: string, x: number, z: number, sx: number, sy: number, sz: number, things: { { any } })
	mark(G, "Zone_Poltergeist", name, P(x, YC + 2.5 + sy / 2, z), V3(sx, sy, sz), { GhostId = id, RegionId = "lab_x18", RespawnSeconds = 1800 })
	for _, t in things do
		local p = prop(g, t[1], P(t[2], YC, t[3], t[4]))
		p:SetAttribute("GhostId", id)
		p:AddTag("Zone_PolterProp")
	end
end
ghost("x18_boiler", "Poltergeist_X18Boiler", 2, -91, 64, 7, 16, {
	{ "Barrel", -36.6, -101, 0 }, { "Barrel", -36.8, -98.2, 70 }, { "ArmyCrate", -12, -103, 12 }, { "WoodCrate", 12.4, -102.6, 80 },
	{ "ArmyCrate", 30, -99.4, -20 }, { "Barrel", 35.6, -90.6, 30 }, { "WoodCrate", 19.6, -79.6, 6 }, { "WoodCrate", -30, -80, 12 },
})
ghost("x18_cells", "Poltergeist_X18Cells", 54, 0, 40, 5, 10, {
	{ "WoodCrate", 34, -5, 8 }, { "ArmyCrate", 45.4, 5.2, 94 }, { "Barrel", 54.6, -5.4, 0 }, { "Barrel", 57.4, -5.5, 45 },
	{ "WoodCrate", 68, 5, -12 }, { "ArmyCrate", 73.6, -5, 4 },
})
return "полтергейсты: " .. tostring(#g:GetChildren()) .. " вещей"
