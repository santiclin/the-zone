-- Люки и выходы из подземелий. Над крышками больше нет светящихся кубиков; наверх ведёт лестница в шахту с открытым люком
-- в потолке, из Саркофага выходят через ворота, к пульту и обратно через секретную дверь. Лампочки круглые.
-- Запуск: Studio, Edit, world_kit + lab_kit + этот скрипт. Повторный запуск безопасен, запускать после всех under_*.luau.
library(94962216089260, { "ExitShaft", "BlastGate2", "SecretDoor", "NppCorridor" })
local WR = WORLD.Regions
local DAY = C(178, 196, 208)

-- 1. Крышки люков снаружи: без фонариков
for _, p in CS:GetTagged("Zone_Portal") do
	if p:IsDescendantOf(workspace) and p:IsA("Model") then
		for _, n in { "Beacon", "WarningBeacon", "LampPost" } do
			local x = p:FindFirstChild(n)
			if x then x:Destroy() end
		end
	end
end
for _, d in WORLD:GetDescendants() do
	if d:IsA("Part") and d.Name:match("^Bulb%d*$") and d.Shape ~= Enum.PartType.Ball then
		local s = math.max(d.Size.X, d.Size.Y, d.Size.Z) * 1.1
		d.Shape = Enum.PartType.Ball
		d.Size = V3(s, s, s)
	end
	-- у подвесной лампы колба уже есть в модели, вторая рядом не нужна
	if d.Name == "PipeLamp" and d:IsA("Model") and d.Parent then
		local at = d:GetPivot().Position
		for _, b in d.Parent:GetChildren() do
			if b.Name == "Bulb" and b:IsA("Part") and (b.Position - at).Magnitude < 2.5 then b.Transparency = 1 end
		end
	end
end

-- огонёк на предмете задания: маленькая капля, а не светящийся квадрат
for _, q in CS:GetTagged("Zone_QuestObject") do
	for _, d in q:GetDescendants() do
		if d:IsA("Part") and d.Material == M.Neon and d.Transparency < 0.9 and d.Shape == Enum.PartType.Block and (d.Name == "Glow" or d.Name:match("LED$")) and d.Size.Magnitude < 1.6 then
			local s = math.clamp(math.min(d.Size.X, d.Size.Y, d.Size.Z) * 1.4, 0.16, 0.3)
			d.Shape = Enum.PartType.Ball
			d.Size = V3(s, s, s)
		end
	end
end

-- 2. Подсказка висит на невидимой детали у лестницы или двери, вид собран отдельно в Architecture
local function trigger(portal: Model, cf: CFrame, size: Vector3, arrival: CFrame)
	portal:ClearAllChildren()
	local t = part(portal, cf, size, M.SmoothPlastic, C(128, 128, 128), false)
	t.Name, t.Transparency, t.CastShadow, t.CanQuery = "Hatch", 1, false, true
	portal.PrimaryPart = t
	portal:SetAttribute("Arrival", arrival)
end
local function own(region: string, name: string): Model
	local a = WR[region].Architecture
	local old = a:FindFirstChild(name)
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = a
	return m
end

-- 3. Шахта: проём в потолке, лестница у стены +Z, сверху дневной свет
local function shaft(region: string, portalName: string, x: number, z: number, text: string)
	local arch = WR[region].Architecture
	local g = own(region, "ExitShaft")
	local ceil, floor
	for _, d in arch:GetDescendants() do
		if d:IsA("Part") and (d.Name == "Ceiling" or d.Name == "Floor") then
			local q = d.Position
			if math.abs(q.X - x) <= d.Size.X / 2 and math.abs(q.Z - z) <= d.Size.Z / 2 then
				if d.Name == "Ceiling" then ceil = d else floor = d end
			end
		end
	end
	assert(floor, "нет пола " .. region)
	local fy = floor.Position.Y + floor.Size.Y / 2
	local cy = g:GetAttribute("CeilingY")
	if ceil then
		cy = ceil.Position.Y - ceil.Size.Y / 2
		local a, b = ceil.Position - ceil.Size / 2, ceil.Position + ceil.Size / 2
		local h = 2.42
		for _, r in { { a.X, x - h, a.Z, b.Z }, { x + h, b.X, a.Z, b.Z }, { x - h, x + h, a.Z, z - h }, { x - h, x + h, z + h, b.Z } } do
			local c = ceil:Clone()
			c.Size = V3(r[2] - r[1], ceil.Size.Y, r[4] - r[3])
			c.CFrame = CF((r[1] + r[2]) / 2, ceil.Position.Y, (r[3] + r[4]) / 2)
			c.Name = "CeilingCut"
			c.Parent = ceil.Parent
		end
		ceil:Destroy()
	else
		-- повторный запуск: потолок уже разрезан
		for _, d in arch:GetDescendants() do
			if d.Name == "CeilingCut" and math.abs(d.Position.X - x) < 16 and math.abs(d.Position.Z - z) < 16 then cy = d.Position.Y - d.Size.Y / 2 end
		end
	end
	assert(cy, "нет потолка " .. region)
	-- лампа и трубы, висевшие на месте шахты, отъезжают в сторону
	for _, d in arch:GetChildren() do
		local q = if d:IsA("Model") then d:GetBoundingBox().Position elseif d:IsA("BasePart") then d.Position else nil
		local s = if d:IsA("Model") then d:GetExtentsSize() elseif d:IsA("BasePart") then d.Size else V3(99, 99, 99)
		if q and d ~= g and math.max(s.X, s.Z) < 5 and q.Y > fy + 4 and q.Y < cy + 2 and math.abs(q.X - x) < 3.4 and math.abs(q.Z - z) < 3.4 then
			d:PivotTo(CF(-6, 0, -4) * d:GetPivot())
		end
	end
	place(g, "ExitShaft", CF(x, cy, z) * yaw(180), { name = "Shaft", tint = { Concrete = C(112, 110, 102) } })
	local sky = part(g, CF(x, cy + 15.6, z) * CFrame.Angles(0, 0, math.pi / 2), V3(0.2, 9, 9), M.Neon, DAY:Lerp(C(0, 0, 0), 0.25), false)
	sky.Shape, sky.Name, sky.CastShadow = Enum.PartType.Cylinder, "Sky", false
	local lamp = part(g, CF(x, cy + 10.6, z), V3(0.4, 0.4, 0.4), M.SmoothPlastic, DAY, false)
	lamp.Transparency, lamp.Name, lamp.CanQuery = 1, "Daylight", false
	local s = Instance.new("SpotLight")
	s.Face, s.Angle, s.Range, s.Brightness, s.Color, s.Shadows = Enum.NormalId.Bottom, 46, 32, 5, DAY, true
	s.Parent = lamp
	light(lamp, DAY, 1.3, 14)
	local plateAt = CF(x + 1.9, fy + 6.2, z + 1.6) * yaw(180)
	part(g, CF(x + 1.3, fy + 6.2, z + 1.66), V3(1, 0.14, 0.08), M.Metal, C(70, 74, 70), false)
	plate(g, "ВЫХОД", plateAt, 1.7, 0.6, C(188, 180, 150), C(34, 80, 48))
	local p = WR[region].GameplayHooks[portalName]
	trigger(p, CF(x, fy + 4, z + 1.3), V3(2.6, 6, 1.4), CFrame.lookAt(V3(x, fy + 3.4, z - 3.6), V3(x, fy + 3.4, z - 12)))
	p:SetAttribute("InteractionText", "Подняться наверх")
	p:SetAttribute("DisplayName", text)
end
shaft("VaultBeta", "Portal_VaultBetaToSwamp", -380, -74, "Лестница на Болота")
shaft("InstituteCollector", "Portal_CollectorToInstitute", -440, -314, "Лестница к НИИ «Колос»")
shaft("UndergroundLab", "Portal_LabToFactory", 440, -634, "Лестница на Завод")
shaft("WorksArchive", "Portal_ArchiveToWorks", -577, -388, "Лестница во двор завода")
shaft("YantarWell", "Portal_WellToYantar", -634, 299, "Лестница в насосную")
shaft("VaultGamma", "Portal_VaultGammaToForest", -140, -754, "Лестница в Мёртвый лес")
shaft("LabX10", "Portal_X10ToRadar", -475, -1080, "Лестница к «Радару»")
shaft("LabX18", "Portal_X18ToValley", 640, -594, "Лестница в Тёмную долину")

-- 4. Саркофаг: наружу через бронированный затвор, к пульту и обратно через секретную дверь
do
	local g = own("SilentReactorInterior", "ExitGate")
	place(g, "BlastGate2", CF(0, -94.2, -1359.3) * yaw(180), { name = "Gate" })
	for _, s in { -1, 1 } do cage(g, s * 9.4, -85, -1359.2, 180, C(255, 206, 140), 1.6, 26) end
	plate(g, "К ПРОЛОМУ", CF(-9.6, -88.4, -1359.1) * yaw(180), 3, 0.8, C(188, 180, 150), C(34, 80, 48))
	local p = WR.SilentReactorInterior.GameplayHooks.Portal_ReactorToCentral
	trigger(p, CF(0, -90, -1361.6), V3(8, 8, 1.6), CFrame.lookAt(V3(0, -90.8, -1366), V3(0, -90.8, -1380)))
	p:SetAttribute("InteractionText", "Подняться к пролому")
	p:SetAttribute("DisplayName", "Затвор транспортного коридора")

	local d = own("SilentReactorInterior", "DecoderDoor")
	place(d, "SecretDoor", CF(94.5, -94.2, -1452) * yaw(-90), { name = "Door", tint = { Concrete = C(104, 102, 96) } })
	local q = WR.SilentReactorInterior.GameplayHooks.Portal_ReactorToControl
	trigger(q, CF(93, -90, -1452), V3(1.6, 7, 6), CFrame.lookAt(V3(88, -90.8, -1452), V3(70, -90.8, -1452)))

	local e = own("ChoirControl", "DecoderDoor")
	place(e, "SecretDoor", CF(180, -134.2, -1361.1) * yaw(180), { name = "Door", tint = { Concrete = C(104, 102, 96) } })
	local r = WR.ChoirControl.GameplayHooks.Portal_ControlToReactor
	trigger(r, CF(180, -130, -1362.6), V3(6, 7, 1.6), CFrame.lookAt(V3(180, -130.8, -1367), V3(180, -130.8, -1380)))
end
return "ок"
