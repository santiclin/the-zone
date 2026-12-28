-- ART:convoy
-- «Колонна молчит»: штабной автобус у крана на «Свалке», самописец в будке копателей, облава падальщиков.
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после scrap_hills.luau. Можно повторять.
local ID = "vehicle_graveyard"
local R = WORLD.Regions.VehicleGraveyard
local A, H = fresh(R, "Convoy"), fresh(R, "ConvoyHooks")
local function at(x: number, z: number, deg: number): CFrame return CF(x, ground(x, z), z) * yaw(deg) end
local ARMY = C(74, 84, 62)

-- автобус стоит носом к колонне, штаб работал через боковую дверь
local bus = at(384, -322, 78)
place(A, "Bus", bus, { far = true, tint = { Metal = ARMY, CorrodedMetal = C(92, 76, 58) } })
local ROOF = 8.75
rod(A, (bus * CF(2, ROOF - 0.4, 9)).Position, (bus * CF(2, ROOF + 11, 9)).Position, 0.22, M.Metal, C(96, 98, 92))
rod(A, (bus * CF(-2, ROOF - 0.4, -6)).Position, (bus * CF(-2.6, ROOF + 7, -7)).Position, 0.16, M.Metal, C(96, 98, 92))
for i = 0, 2 do -- растяжки к крыше
	local a = i * math.pi * 2 / 3
	rod(A, (bus * CF(2, ROOF + 8, 9)).Position, (bus * CF(2 + math.cos(a) * 1.7, ROOF - 0.2, 9 + math.sin(a) * 5)).Position, 0.05, M.Metal, C(60, 60, 56))
end
furn(A, "Dish", bus * CF(-0.6, ROOF - 0.2, 1) * yaw(40), { scale = 0.2, solid = false })
plate(A, "ШТАБ", bus * CF(4.32, 8.9, 7) * yaw(90), 4, 0.9, ARMY, C(214, 206, 176))
-- рабочее место у борта: стол, рация, выдранные провода
local function by(x: number, z: number, deg: number): CFrame
	local p = (bus * CF(x, 0, z)).Position
	return CF(p.X, ground(p.X, p.Z), p.Z) * yaw(78 + deg)
end
furn(A, "Desk", by(8.6, 1, -90)); den(A, "ArmyRadio", by(8.6, 2.2, -90) * CF(0, 3, 0), { solid = false }); furn(A, "Papers", by(8.6, -0.6, -70) * CF(0, 3, 0), { solid = false })
prop(A, "ArmyCrate", by(8.4, 6.6, 12), ARMY); prop(A, "ArmyCrate", by(10.6, -5, -20), ARMY); prop(A, "Barrel", by(6.6, -8.4, 0), C(84, 92, 70)); put(A, "PaperSpill", by(12, 1.6, 40)); furn(A, "Sandbags", by(16, 3, 90))
local slot = bus * CF(4.32, 3.9, 1)
part(A, slot, V3(0.12, 1.7, 2.4), M.Metal, C(26, 26, 24), false)
for i, q in { { -0.7, -1.3, C(150, 44, 34) }, { -0.2, -1.9, C(36, 36, 34) }, { 0.4, -1.1, C(176, 148, 52) }, { 0.8, -1.7, C(52, 76, 110) } } do
	rod(A, (slot * CF(0, 0.3, q[1])).Position, (slot * CF(0.5, q[2], q[1] + 0.2 * i - 0.4)).Position, 0.09, M.Rubber, q[3])
end
for i = 0, 3 do -- следы и обрывки к будке копателей
	local x, z = 408 + i * 14, -306 + i * 19
	put(A, "PaperSpill", at(x, z, i * 70), { scale = 0.6 })
end

local function find(name: string, cf: CFrame, attrs: { [string]: any })
	attrs.RegionId, attrs.QuestId = ID, "main_convoy"
	local q = copy(H, "Quest_swamp_eco_beacon", name, cf, attrs)
	for _, d in q:GetDescendants() do -- нужна только подсказка: предмет уже стоит на месте
		if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
	end
end
find("Quest_staff_truck", bus * CF(5.6, 3.6, 1), { ObjectiveId = "find_staff_truck", DisplayName = "Штабная машина", InteractionText = "Осмотреть" })
-- самописец: на ящике под навесом будки (scrap_hills.luau, стоянка копателей)
local camp = at(462, -226, 24)
local crate = camp * CF(5.6, 0.3, -4.4) * yaw(4)
prop(A, "ArmyCrate", crate, ARMY)
local top = PROPS.ArmyCrate.Size.Y
local box = crate * CF(0, top + 0.55, 0) * yaw(14)
part(A, box, V3(2.1, 1.1, 1.5), M.Metal, C(172, 92, 38), false)
for s = -1, 1, 2 do part(A, box * CF(s * 0.85, 0, 0), V3(0.16, 1.18, 1.58), M.Metal, C(56, 56, 52), false) end
part(A, box * CF(0, 0.62, 0), V3(0.9, 0.12, 0.2), M.Metal, C(56, 56, 52), false)
rod(A, (box * CF(1.1, 0, 0.3)).Position, (box * CF(1.7, -0.6, 0.7)).Position, 0.09, M.Rubber, C(150, 44, 34))
find("Quest_convoy_recorder", box, { ObjectiveId = "take_convoy_recorder", DisplayName = "Самописец колонны", InteractionText = "Забрать самописец" })

local function raid(name: string, x: number, z: number, who: string, count: number)
	mark(H, "Zone_NpcSpawn", "NpcSpawn_" .. name, CF(x, ground(x, z) + 2, z), V3(2, 1, 2), {
		SpawnId = name, RegionId = ID, Faction = "Scavengers", NpcArchetype = who, Count = count, PatrolRadius = 12, PatrolRouteId = "",
		RespawnSeconds = 900, DangerTier = 2, WakeAfter = "take_convoy_recorder", Assault = true, Garrison = "convoy_raid",
	})
end
raid("convoy_raid_road", 408, -238, "bandit_scout", 2)
raid("convoy_raid_hills", 508, -276, "bandit_raider", 1)
R.GameplayHooks.NpcSpawn_ScrapBandits:SetAttribute("Count", 3) -- ангар рядом со штабной машиной: вчетвером они убивали на подходе
return ("Колонна: деталей %d"):format(#A:GetDescendants())
