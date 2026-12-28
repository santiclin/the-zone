-- ART:witness
-- «Живой свидетель»: лаборант в дальнем стойле коровника, охрана внутри, погоня с востока.
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после dark_valley.luau и leaders.luau. Можно повторять.
local ID = "dark_valley"
local R = WORLD.Regions.DarkValley
local G, H = fresh(R.Architecture, "WitnessStall"), fresh(R.GameplayHooks, "Witness")
local shed = (R.Architecture.Cowshed :: Model):GetPivot()
furn(G, "Mattress", shed * CF(31.4, 0.24, 1.6) * yaw(6), { solid = false }); furn(G, "Can", shed * CF(28.6, 0.24, 1), { solid = false }); furn(G, "Papers", shed * CF(27.6, 0.4, 6.6) * yaw(40), { solid = false })
local lamp = furn(G, "Lantern", shed * CF(26.6, 0.4, 3.4), { solid = false })
local glow = part(lamp, shed * CF(26.6, 1.2, 3.4), V3(0.3, 0.4, 0.3), M.Neon, WARM, false)
light(glow, WARM, 1.6, 20)
-- пленник
local at = shed * CF(30.6, 0.24, 4.4) * yaw(90)
local m = (ASSETS.NPCModels.Researcher_Scientist :: any):Clone()
m.Name = "Captive_witness"
local root, hum = m.HumanoidRootPart, m:FindFirstChildOfClass("Humanoid")
m.PrimaryPart = root
m:PivotTo(at * CF(0, hum.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(m:GetPivot()))
for _, d in m:GetDescendants() do
	if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.Massless = d == root, d == root, d ~= root end
end
root.Transparency = 1
hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
local fire = WORLD.Regions:FindFirstChild("Campfire_Freedom", true):GetPivot().Position
local hx, hz = fire.X - 4.6, fire.Z + 4.2
local home = CFrame.lookAt(V3(hx, ground(hx, hz), hz), V3(fire.X, ground(hx, hz), fire.Z))
for k, v in {
	DisplayName = "Ларин", Faction = "Researchers", FloorY = at.Position.Y, Gait = "Calm", Look = "Researcher_Scientist", RegionId = ID, ZoneAct = "Bound", ZoneState = "Rest",
	GuestId = "guest_witness", QuestId = "main_witness", TakeId = "find_witness", TakeText = "Расспросить", FreeId = "free_witness", Garrison = "valley_shed", Escort = true, HomeAt = home, HomeAct = "Warm",
} do m:SetAttribute(k, v) end
m.Parent = H
m:AddTag("Zone_Actor")
m:AddTag("Zone_Captive")
-- охрана и погоня
R.GameplayHooks.NpcSpawn_ValleyShed:SetAttribute("Garrison", "valley_shed")
local function squad(name: string, x: number, z: number, y: number?, attrs: { [string]: any })
	attrs.SpawnId, attrs.RegionId, attrs.Faction, attrs.PatrolRouteId, attrs.RespawnSeconds, attrs.DangerTier = name, ID, "Scavengers", "", 900, 3
	mark(H, "Zone_NpcSpawn", "NpcSpawn_" .. name, CF(x, (y or ground(x, z)) + 2, z), V3(2, 1, 2), attrs)
end
squad("valley_shed_guard", 668, -692, 15.3, { NpcArchetype = "bandit_raider", Count = 1, PatrolRadius = 6, Garrison = "valley_shed" })
squad("valley_chase", 700, -672, nil, { NpcArchetype = "bandit_scout", Count = 3, PatrolRadius = 12, WakeAfter = "free_witness", Assault = true, Garrison = "valley_chase" })
return "Лаборант: " .. tostring(at.Position) .. ", у костра " .. tostring(home.Position)
