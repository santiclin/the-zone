-- ART:kit
-- Ставит предметы из scripts/blender/kit.py на место «кубиков». Старая деталь остаётся невидимой: столкновения, теги, свет и лучи прежние.
-- Запуск в Edit: сетки лежат в ServerStorage.ZoneWorldAssets.PropMeshes.Kit (первый раз берутся из Workspace.ArtStaging.P_KitA/P_KitB). Можно запускать повторно.
local CEN = {["Bed__CorrodedMetal"]=Vector3.new(0.0000,0.5850,0.0000),
["Cabinet__CorrodedMetal"]=Vector3.new(0.0000,0.0100,-0.0750),
["Cabinet__Metal"]=Vector3.new(0.0000,-0.1000,1.1201),
["Cabinet__Plastic"]=Vector3.new(0.0000,0.5550,1.1100),
["Cabinet__Rubber"]=Vector3.new(0.1743,4.0220,-0.4925),
["Desk__CorrodedMetal"]=Vector3.new(0.0000,-0.0500,1.5800),
["Desk__Wood"]=Vector3.new(-0.0015,0.0823,0.0023),
["Desk__WoodPlanks"]=Vector3.new(0.0000,-0.1000,0.0000),
["Dish__CorrodedMetal"]=Vector3.new(-0.0396,0.0000,0.0000),
["Dish__Metal"]=Vector3.new(1.9000,0.0000,0.0000),
["Gondola__CorrodedMetal"]=Vector3.new(0.0000,-1.4594,0.0232),
["Gondola__Metal"]=Vector3.new(0.0000,-0.3000,0.0000),
["Gondola__Plastic"]=Vector3.new(0.0000,1.7750,0.0000),
["Gondola__WoodPlanks"]=Vector3.new(0.0000,-1.0550,0.0000),
["Lantern__CorrodedMetal"]=Vector3.new(0.0000,0.0908,0.0000),
["Lantern__Glass"]=Vector3.new(0.0000,0.0000,0.0000),
["Locker__CorrodedMetal"]=Vector3.new(0.0000,-0.3500,0.0450),
["Locker__Metal"]=Vector3.new(0.0000,0.0000,0.0144),
["Mattress__Fabric"]=Vector3.new(0.0000,-0.0656,0.0000),
["Mattress__Leather"]=Vector3.new(0.0655,0.3630,-2.6536),
["Mattress__Rubber"]=Vector3.new(0.0000,0.1215,1.6200),
["Pallets__WoodPlanks"]=Vector3.new(0.0691,-0.0250,0.0014),
["Shade__Metal"]=Vector3.new(0.0000,0.3500,0.0000),
["Shade__Plastic"]=Vector3.new(0.0000,1.1750,0.0000),
["Spool__CorrodedMetal"]=Vector3.new(0.0000,1.5350,0.0000),
["Spool__WoodPlanks"]=Vector3.new(0.0000,0.0000,0.0000),
["Tube__Metal"]=Vector3.new(0.0000,-0.0049,0.0000),
["Bandage__Fabric"]=Vector3.new(0.0000,-0.0002,-0.0252),
["Boat__Wood"]=Vector3.new(-0.0000,0.2315,0.0133),
["Boat__WoodPlanks"]=Vector3.new(0.0000,0.1599,0.0000),
["Boulder1__Rock"]=Vector3.new(0.0518,0.0944,-0.0183),
["Boulder2__Rock"]=Vector3.new(-0.0738,-0.0329,-0.0192),
["Boulder3__Rock"]=Vector3.new(-0.0692,-0.0712,-0.1146),
["Can__Fabric"]=Vector3.new(0.0000,0.0000,0.0000),
["Can__Metal"]=Vector3.new(0.0000,0.0000,0.0000),
["Case__CorrodedMetal"]=Vector3.new(0.0000,0.0200,0.0945),
["Case__Metal"]=Vector3.new(0.0000,-0.0150,0.0000),
["Guitar__Metal"]=Vector3.new(0.0000,1.2871,0.1943),
["Guitar__Plastic"]=Vector3.new(0.0000,1.2615,0.2375),
["Guitar__Wood"]=Vector3.new(0.0000,1.1137,0.0250),
["Guitar__WoodPlanks"]=Vector3.new(0.0000,0.0000,0.0000),
["Hatch__CorrodedMetal"]=Vector3.new(0.0000,-0.0250,0.0000),
["Hatch__Metal"]=Vector3.new(0.0000,0.2698,-0.1969),
["Horn__CorrodedMetal"]=Vector3.new(0.0000,0.0000,0.0000),
["Log__Wood"]=Vector3.new(0.0000,0.1842,-0.0086),
["Log__WoodPlanks"]=Vector3.new(0.0000,-0.0005,0.0000),
["Mailboxes__CorrodedMetal"]=Vector3.new(0.0000,0.0000,0.0125),
["Mailboxes__Metal"]=Vector3.new(0.0000,0.0000,1.0200),
["Papers__Fabric"]=Vector3.new(0.0000,0.0140,0.0000),
["Papers__Leather"]=Vector3.new(0.0000,0.0739,0.0000),
["Papers__Plaster"]=Vector3.new(0.0239,0.0000,-0.0079),
["PDA__Metal"]=Vector3.new(0.0175,0.0450,-0.2050),
["PDA__Plastic"]=Vector3.new(0.0000,0.0000,0.0000),
["PDA__Rubber"]=Vector3.new(0.0000,-0.0100,0.0000),
["Pills__Metal"]=Vector3.new(0.2800,0.0000,0.0000),
["Pills__Plaster"]=Vector3.new(-0.1000,0.0000,0.0000),
["Pills__Plastic"]=Vector3.new(-0.0800,0.0000,0.0000),
["Relay__CorrodedMetal"]=Vector3.new(0.6000,2.9000,0.0000),
["Relay__Metal"]=Vector3.new(0.0000,0.0909,0.0000),
["Relay__Plastic"]=Vector3.new(0.0359,0.5391,0.6000),
["Relay__Rubber"]=Vector3.new(-0.0501,-2.2054,-0.1492),
["Rubble__Brick"]=Vector3.new(0.5486,-0.3817,0.2584),
["Rubble__Concrete"]=Vector3.new(0.0476,-0.4684,0.0181),
["Rubble__CorrodedMetal"]=Vector3.new(-0.1054,0.3583,-0.3706),
["Sandbags__Fabric"]=Vector3.new(0.0045,-0.0487,0.0045),
["SignPlate__CorrodedMetal"]=Vector3.new(0.0000,0.0000,-0.1058),
["SignPlate__Metal"]=Vector3.new(0.0000,0.0000,0.0650),
["StoveFront__CorrodedMetal"]=Vector3.new(-0.0040,-0.3875,0.0841),
["WellCrib__CorrodedMetal"]=Vector3.new(0.9000,2.3097,1.8000),
["WellCrib__Wood"]=Vector3.new(0.0000,0.1291,0.0000),
["WellCrib__WoodPlanks"]=Vector3.new(0.0000,1.6200,0.0000),
["BlastDoor__CorrodedMetal"]=Vector3.new(0.0000,0.0000,0.0000),
["BlastDoor__Metal"]=Vector3.new(0.0000,0.0000,0.0000),
["Bolt__CorrodedMetal"]=Vector3.new(0.0000,0.0000,0.0000),
["Bolt__Metal"]=Vector3.new(0.1950,0.0000,0.0000),
["Crust__Slate"]=Vector3.new(0.2666,0.0389,-0.0749),
["GrenadeA__CorrodedMetal"]=Vector3.new(0.0796,0.2277,0.0000),
["GrenadeA__Metal"]=Vector3.new(0.0000,-0.1500,0.0000),
["GrenadeB__CorrodedMetal"]=Vector3.new(0.0796,0.2277,0.0000),
["GrenadeB__Metal"]=Vector3.new(-0.0000,-0.1500,0.0000),
["PoleTop__CorrodedMetal"]=Vector3.new(0.0000,-0.4577,0.0000),
["PoleTop__Plaster"]=Vector3.new(0.0000,0.5900,0.0000),
["PoleTop__Wood"]=Vector3.new(0.0000,-0.0026,0.0069),
["Puddle__Slate"]=Vector3.new(-0.0476,-0.0050,-0.1685),
["Rack__CorrodedMetal"]=Vector3.new(0.0000,-0.0020,0.0000),
["Rack__Fabric"]=Vector3.new(2.8949,1.1099,-0.0467),
["Rack__Glass"]=Vector3.new(1.9666,0.2232,0.0923),
["Rack__Leather"]=Vector3.new(3.0592,2.0736,0.0586),
["Rack__Metal"]=Vector3.new(0.2888,0.2203,0.3128),
["Rack__Plaster"]=Vector3.new(-0.6300,-0.8800,0.0214),
["Rack__Wood"]=Vector3.new(-1.9865,1.2968,0.0891),
["Rack__WoodPlanks"]=Vector3.new(0.0014,-0.2530,0.0012),
["Radio__Fabric"]=Vector3.new(-0.4200,0.0600,0.5900),
["Radio__Metal"]=Vector3.new(0.0100,0.0600,0.6075),
["Radio__Plastic"]=Vector3.new(0.0000,-0.3003,0.0700),
["Radio__Wood"]=Vector3.new(0.0000,0.0325,0.0000),
["Turbine__CorrodedMetal"]=Vector3.new(0.0000,0.4483,-0.0652),
["Turbine__Metal"]=Vector3.new(0.4759,0.7345,0.1057),
["Wheelset__CorrodedMetal"]=Vector3.new(0.0000,0.0000,0.0000),
}

local M = Enum.Material
local C = Color3.fromRGB
local W = workspace.ZoneWorld
local store = game.ServerStorage.ZoneWorldAssets.PropMeshes
local kit = store:FindFirstChild("Kit")
local staging = workspace:FindFirstChild("ArtStaging")
if staging and staging:FindFirstChild("P_KitA") then
	if kit then kit:Destroy() end
	kit = Instance.new("Folder")
	kit.Name = "Kit"
	kit.Parent = store
	for _, n in { "P_KitA", "P_KitB", "P_KitC" } do
		for _, p in staging[n]:GetDescendants() do
			if p:IsA("MeshPart") and CEN[p.Name] then
				local c = p:Clone()
				c:ClearAllChildren()
				c.PivotOffset = CFrame.identity
				c.CFrame = CFrame.new(CEN[p.Name])
				c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, false, false, false
				c.CollisionFidelity = Enum.CollisionFidelity.Box
				c.Parent = kit
			end
		end
	end
end

-- исходные размеры предметов в осях Roblox
local DIM = {
	Gondola = { 4.2, 4.6, 3.8 }, Dish = { 2.2, 22, 22 }, Shade = { 1, 1, 1 }, Tube = { 2.4, 0.4, 1 }, Lantern = { 0.7, 0.9, 0.7 },
	Bed = { 3.4, 1.3, 7.2 }, Mattress = { 3.1, 0.6, 6.8 }, Locker = { 2.2, 6.2, 2.2 }, Cabinet = { 5.2, 7.2, 2.4 }, Desk = { 8, 3, 3.4 },
	Spool = { 4.8, 3, 4.8 }, Pallets = { 6.4, 2.8, 4.6 }, Sandbags = { 6.5, 2.8, 2.2 }, Rubble = { 6.5, 2.2, 5 },
	Boulder1 = { 2, 2, 2 }, Boulder2 = { 2, 2, 2 }, Boulder3 = { 2, 2, 2 }, Log = { 6.2, 1.4, 1.4 }, Boat = { 5.2, 1.8, 12.5 },
	WellCrib = { 4.6, 3.2, 4.6 }, Hatch = { 6.2, 0.7, 6.2 }, Guitar = { 1.5, 1.8, 0.45 }, Mailboxes = { 8.5, 4.2, 1.2 }, StoveFront = { 1, 1, 1 },
	Horn = { 1.6, 1.2, 2.2 }, Relay = { 2, 3, 1.2 }, PDA = { 0.85, 0.16, 1.2 }, Case = { 1.2, 0.4, 1.4 }, Papers = { 1.3, 0.3, 1.6 },
	Can = { 0.42, 0.5, 0.5 }, Bandage = { 0.4, 0.35, 0.35 }, Pills = { 0.75, 0.24, 0.24 }, SignPlate = { 2.6, 2.1, 0.14 },
	Rack = { 12, 7.2, 1.8 }, Radio = { 2, 1, 1.4 }, Turbine = { 14, 8, 8 }, PoleTop = { 4.4, 0.4, 0.4 }, BlastDoor = { 0.8, 7.4, 5.2 },
	Puddle = { 12, 0.18, 12 }, Crust = { 12, 1, 12 }, Wheelset = { 1, 1, 1 }, GrenadeA = { 0.9, 1.05, 0.9 }, GrenadeB = { 0.9, 1.05, 0.9 }, Bolt = { 0.9, 0.4, 0.4 },
}
local TINT = {
	CorrodedMetal = C(124, 112, 100), Metal = C(120, 124, 118), WoodPlanks = C(120, 102, 82), Wood = C(100, 84, 68), Fabric = C(116, 110, 88),
	Plastic = C(38, 38, 36), Rubber = C(52, 54, 48), Leather = C(150, 142, 124), Concrete = C(128, 126, 118), Brick = C(132, 104, 90),
	Rock = C(112, 112, 106), Slate = C(70, 68, 64), Glass = C(200, 190, 160), Plaster = C(196, 186, 160),
}
local count = 0
for _, d in W:GetDescendants() do
	if d.Name == "ZoneSkin" then d:Destroy() end
end

local function put(parent: Instance, cf: CFrame, size: Vector3, item: string, colors: any?)
	local dim = DIM[item]
	local s = Vector3.new(size.X / dim[1], size.Y / dim[2], size.Z / dim[3])
	local model = Instance.new("Model")
	model.Name = "ZoneSkin"
	for _, src in kit:GetChildren() do
		local name, mat = src.Name:match("^(%w+)__(%w+)$")
		if name == item then
			local m = src:Clone()
			m.Name = mat
			m.Size = src.Size * s
			m.CFrame = cf * CFrame.new(CEN[src.Name] * s) * CFrame.Angles(0, math.pi, 0) -- импорт GLB разворачивает сетку на 180°
			m.Material = (M :: any)[mat]
			m.Color = (colors and colors[mat]) or TINT[mat]
			if mat == "Glass" then m.Transparency = 0.55 end
			if size.Magnitude < 2.5 then m.CastShadow = false end
			m.Parent = model
			count += 1
		end
	end
	model.Parent = parent
	return model
end

-- вписать предмет в деталь; rot: поворот на 0/90/180/270 вокруг Y, size: размеры вместо размеров детали
local function fit(p: BasePart, item: string, rot: number?, size: Vector3?, colors: any?)
	local s = size or p.Size
	local r = rot or 0
	p.Transparency = 1
	p.CastShadow = false
	return put(p.Parent :: Instance, p.CFrame * CFrame.Angles(0, math.rad(r), 0), if r % 180 == 90 then Vector3.new(s.Z, s.Y, s.X) else s, item, colors)
end

-- светящаяся деталь уменьшается до лампочки, свет внутри неё не меняется
local function bulb(p: BasePart, size: Vector3)
	if p:IsA("Part") and size.X == size.Z then p.Shape = Enum.PartType.Ball end
	p.Size = size
	p.CastShadow = false
end

local rng = Random.new(7)

-- след аномалии: лужа кислоты или вывороченный грунт вместо ровного круга
local function mark(p: BasePart)
	local acid = p.Color.G > p.Color.R * 1.5 or p:GetAttribute("ZoneAcid")
	p:SetAttribute("ZoneAcid", acid or nil)
	local flat = p.CFrame * CFrame.Angles(0, 0, -math.pi / 2)
	if flat.UpVector.Y < 0 then flat *= CFrame.Angles(math.pi, 0, 0) end
	p.Transparency = 1
	if acid then
		local m = put(p.Parent :: Instance, flat, Vector3.new(p.Size.Y, 0.22, p.Size.Z), "Puddle", { Slate = C(74, 104, 38) })
		for _, k in m:GetChildren() do
			local b = k :: BasePart
			b.Material, b.Transparency, b.Reflectance = M.Glass, 0.18, 0.12
			b.CastShadow = false
		end
	else
		local burnt = p.Material == M.CrackedLava
		put(p.Parent :: Instance, flat * CFrame.new(0, 0.15, 0), Vector3.new(p.Size.Y, 1, p.Size.Z), "Crust", { Slate = if burnt then C(48, 40, 34) else C(92, 86, 76) })
	end
end
local parts = {}
for _, p in W:GetDescendants() do
	if p:IsA("BasePart") and not p:FindFirstAncestor("ZoneDetails") then table.insert(parts, p) end
end
local function sideways(p: BasePart): number
	return if p.Size.Z > p.Size.X then 90 else 0
end
for _, p in parts do
	local n = p.Name
	local s = p.Size
	if p:IsA("MeshPart") then
		continue
	elseif n:match("^Cabin%d+$") then
		fit(p, "Gondola", rng:NextInteger(0, 3) * 90, nil, { CorrodedMetal = C(168, 142, 84), Plastic = C(120, 96, 62) })
	elseif n == "Dish" then
		local flip = if p.CFrame.RightVector.Y < 0 then 180 else 0
		fit(p, "Dish", flip, nil, { CorrodedMetal = C(150, 154, 146) })
	elseif n:match("_Lamp$") then
		put(p.Parent :: Instance, p.CFrame * CFrame.new(0, 0.08, 0) , Vector3.new(2.4, 0.4, 1), "Tube")
		p.Size = Vector3.new(2.1, 0.12, 0.14)
	elseif p.Material == M.Neon and (n:match("Bulb$") or n == "HallLamp" or n == "DepotLamp" or n == "InstLamp" or n == "AmberLamp" or n == "HQLamp") then
		put(p.Parent :: Instance, p.CFrame, Vector3.one * (if n == "HallLamp" then 1.6 else 1), "Shade", { Metal = C(84, 98, 86) })
		bulb(p, Vector3.one * (if n == "HallLamp" then 0.6 else 0.36))
	elseif p.Material == M.Neon and (n:match("Lantern$") or n == "WatchLamp" or n == "DeskLamp") then
		local h = if p:GetAttribute("ZoneLampHeight") then p:GetAttribute("ZoneLampHeight") else s.Y
		p:SetAttribute("ZoneLampHeight", h)
		put(p.Parent :: Instance, p.CFrame, Vector3.new(0.78, 1, 0.78) * h, "Lantern", { CorrodedMetal = C(96, 82, 66) })
		bulb(p, Vector3.one * 0.2)
	elseif n:match("^BunkFrame") or n == "CotFrame" then
		fit(p, "Bed")
	elseif n:match("^BunkMattress") or n == "Mattress" then
		fit(p, "Mattress", nil, nil, { Fabric = C(150, 144, 124), Rubber = C(92, 90, 72), Leather = C(150, 146, 134) })
		for _, k in (p.Parent :: Instance):GetChildren() do
			if k.Name == "ZoneSkin" then
				local b = k:FindFirstChild("Rubber") :: any
				if b and k:FindFirstChild("Leather") then 
					b.Material = M.Fabric;
					(k :: any).Leather.Material = M.Fabric
				end
			end
		end
	elseif n:match("^Locker_") then
		fit(p, "Locker", nil, nil, { Metal = C(96, 106, 96) })
	elseif n:match("^ControlCabinet") then
		fit(p, "Cabinet", 180, nil, { CorrodedMetal = C(110, 118, 108), Metal = C(126, 130, 120) })
	elseif n:match("^GaugePanel") then
		p.Transparency = 1
	elseif n == "CommandTable" or n == "ArchiveDesk" or n == "DispatchDesk" then
		fit(p, "Desk", if n == "DispatchDesk" then 180 else 0)
	elseif n == "BarCounter" then
		p.Transparency = 1
		for i = -1, 1 do put(p.Parent :: Instance, p.CFrame * CFrame.new(i * s.X / 3, 0, 0), Vector3.new(s.X / 3, s.Y, s.Z), "Desk") end
	elseif n == "BarTable" then
		fit(p, "Spool")
	elseif n:match("^PalletStack") then
		fit(p, "Pallets")
	elseif n == "RubblePile" or n == "Debris" then
		fit(p, "Rubble", nil, s * Vector3.new(1.2, 1, 1.2))
	elseif n == "Boulder" then
		fit(p, "Boulder" .. rng:NextInteger(1, 3), nil, s * 1.12)
	elseif n == "CampLog" then
		fit(p, "Log")
	elseif n == "Hull" then
		fit(p, "Boat")
	elseif n == "WellBase" then
		fit(p, "WellCrib")
	elseif n == "Hatch" or n == "BlastLid" or n == "LadderHatch" then
		fit(p, "Hatch")
	elseif n:match("^DoorSandbags") then
		fit(p, "Sandbags")
	elseif n:match("^Rail[NEW]$") and p.Material == M.Fabric then
		local r = sideways(p)
		p.Transparency = 1
		put(p.Parent :: Instance, p.CFrame * CFrame.Angles(0, math.rad(r), 0), Vector3.new(math.max(s.X, s.Z), s.Y, 1.5), "Sandbags")
	elseif n == "Mailboxes" then
		fit(p, "Mailboxes", nil, nil, { CorrodedMetal = C(92, 104, 112), Metal = C(104, 118, 126) })
	elseif n == "BrickStove" then
		local door = (p.Parent :: Instance):FindFirstChild("Table") or (p.Parent :: Instance):FindFirstChild("TableTop") :: any
		local best = CFrame.identity
		if door then
			local l = p.CFrame:PointToObjectSpace(door.Position)
			best = if math.abs(l.X) > math.abs(l.Z) then CFrame.Angles(0, math.rad(if l.X > 0 then 90 else -90), 0) else CFrame.Angles(0, if l.Z > 0 then 0 else math.pi, 0)
		end
		local reach = if math.abs(best.LookVector.X) > 0.5 then s.X / 2 else s.Z / 2
		put(p.Parent :: Instance, p.CFrame * best * CFrame.new(0, -1.6, reach + 0.04), Vector3.one, "StoveFront", { CorrodedMetal = C(62, 58, 54) })
	elseif n == "ShelfBack" then
		fit(p, "Rack", if s.Z > s.X then 90 else 0)
	elseif n == "Body" and (p.Parent :: Instance).Name == "BunkerRadio_Quest" then
		-- шкала приёмника смотрит туда же, куда прежний циферблат
		local dial = (p.Parent :: Instance):FindFirstChild("Dial") :: any
		local l = if dial then p.CFrame:PointToObjectSpace(dial.Position) else Vector3.zAxis
		fit(p, "Radio", if math.abs(l.X) > math.abs(l.Z) then (if l.X > 0 then 90 else -90) else (if l.Z > 0 then 0 else 180), nil, { Wood = C(104, 66, 42), Metal = C(168, 152, 104), Fabric = C(120, 104, 78) })
		if dial then dial.Transparency = 1 end
	elseif n:match("^Turbine%-?%d") then
		fit(p, "Turbine", nil, nil, { CorrodedMetal = C(116, 124, 112) })
	elseif n == "Crossbar" then
		fit(p, "PoleTop", if s.Z > s.X then 90 else 0)
	elseif n == "BlastDoor" then
		fit(p, "BlastDoor", nil, nil, { CorrodedMetal = C(98, 108, 96) })
		local w = (p.Parent :: Instance):FindFirstChild("DoorWheel") :: any
		if w then w.Transparency = 1 end
	elseif n == "TraderFillLight" then
		put(p.Parent :: Instance, p.CFrame * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(4, 0.5, 1), "Tube")
		p.Size = Vector3.new(0.14, 0.12, 3.6)
	elseif n == "GroundMark" then
		mark(p)
	elseif n:match("^ChimneySeg") then
		p.Color = if p.Color.R > p.Color.G * 1.6 or p:GetAttribute("ZoneRed") then C(132, 74, 64) else C(166, 160, 148)
		p:SetAttribute("ZoneRed", p.Color.R > p.Color.G * 1.5)
		p.Material = M.Concrete
	elseif n == "Loudspeaker" then
		fit(p, "Horn")
	elseif n == "TowerRelay" then
		fit(p, "Relay", nil, nil, { Metal = C(112, 122, 108) })
	elseif n == "Plate" and p:FindFirstChildOfClass("SurfaceGui") then
		fit(p, "SignPlate", nil, Vector3.new(s.X, s.Y, 0.14), { CorrodedMetal = C(176, 142, 62) })
	elseif n == "PDACase" then
		fit(p, "PDA")
	elseif n == "Core" and (p.Parent :: Instance).Name:match("^Quest_") then
		fit(p, "Case", nil, nil, { Metal = C(104, 110, 92) })
	elseif n == "Folder" then
		fit(p, "Papers", nil, nil, { Fabric = C(138, 118, 84) })
	elseif n == "Body" and (p.Parent :: Instance).Name == "DrifterGuitar" then
		fit(p, "Guitar", nil, nil, { Wood = C(112, 70, 42), WoodPlanks = C(168, 124, 78) })
		for _, k in (p.Parent :: Instance):GetChildren() do
			if k:IsA("BasePart") then k.Transparency = 1 end
		end
	end
end
task.wait()

-- фермы вместо сплошных балок: четыре пояса и раскосы. Ось фермы задаёт самая длинная сторона.
local function strut(parent: Instance, a: Vector3, b: Vector3, t: number, color: Color3)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Size = Vector3.new(t, t, (b - a).Magnitude)
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
	p.Color = color
	p.Material = M.CorrodedMetal
	p.Parent = parent
	count += 1
end
local function lattice(p: BasePart, bays: number, t: number, wide: number?)
	local s = p.Size
	local cf = p.CFrame
	local L = s.Y
	if s.Z > s.Y and s.Z > s.X then
		cf *= CFrame.Angles(math.pi / 2, 0, 0)
		s = Vector3.new(s.X, s.Z, s.Y)
		L = s.Y
	elseif s.X > s.Y then
		cf *= CFrame.Angles(0, 0, math.pi / 2)
		s = Vector3.new(s.Y, s.X, s.Z)
		L = s.Y
	end
	p.Transparency = 1
	p.CastShadow = false
	local model = Instance.new("Model")
	model.Name = "ZoneSkin"
	local x, z = s.X / 2 - t / 2, s.Z / 2 - t / 2
	local function at(i: number, y: number): Vector3
		local k = ({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } })[(i - 1) % 4 + 1]
		local g = 1 + (wide or 0) * (0.5 - y / L)
		return cf:PointToWorldSpace(Vector3.new(k[1] * x * g, y, k[2] * z * g))
	end
	local c = p.Color:Lerp(C(96, 88, 80), 0.5)
	for i = 1, 4 do strut(model, at(i, -L / 2), at(i, L / 2), t, c) end
	for b = 0, bays - 1 do
		local y0, y1 = -L / 2 + L * b / bays, -L / 2 + L * (b + 1) / bays
		for i = 1, 4 do
			strut(model, at(i + (b % 2), y0), at(i + 1 - (b % 2), y1), t * 0.5, c)
			strut(model, at(i, y1), at(i + 1, y1), t * 0.5, c)
		end
	end
	model.Parent = p.Parent
end
for _, n in { "MilitaryRadarTower", "GraveyardCraneTower" } do
	local m = W:FindFirstChild(n, true)
	if m then
		lattice(m.Mast, if n == "MilitaryRadarTower" then 12 else 9, 0.5, if n == "MilitaryRadarTower" then 0.7 else 0)
		if m:FindFirstChild("Boom") then lattice(m.Boom, 14, 0.36) end
	end
end
local wheel = W:FindFirstChild("Residential_FerrisWheel", true)
if wheel then
	for _, p in wheel:GetChildren() do
		if p:IsA("BasePart") then
			if p.Name:match("^Rim") then lattice(p, 4, 0.22) elseif p.Name:match("^Leg") then lattice(p, 9, 0.32) elseif p.Name:match("^Spoke") then p.Size = Vector3.new(0.3, 56, 0.3) end
		end
	end
end
-- мост: ферма из уголков, вагоны: стойки обшивки и колёсные пары
local bridge = W:FindFirstChild("RailwayOverpassBridge", true)
if bridge then
	local model = Instance.new("Model")
	model.Name = "ZoneSkin"
	local rust = C(98, 78, 66)
	for _, p in bridge:GetChildren() do
		if p.Name == "TopBeam" then
			for i = 0, 7 do
				local x0, x1 = -28 + i * 7, -21 + i * 7
				local a = p.CFrame * CFrame.new(x0, if i % 2 == 0 then 0 else -10.2, 0)
				local b = p.CFrame * CFrame.new(x1, if i % 2 == 0 then -10.2 else 0, 0)
				strut(model, a.Position, b.Position, 0.45, rust)
			end
		elseif p.Name == "Strut" then
			for _, y in { -4.6, 4.6 } do
				local g = Instance.new("Part")
				g.Anchored, g.CanCollide, g.CanTouch, g.CanQuery = true, false, false, false
				g.Size, g.CFrame, g.Color, g.Material = Vector3.new(2.4, 1.5, 1.2), p.CFrame * CFrame.new(0, y, 0), rust, M.CorrodedMetal
				g.Parent = model
			end
		elseif p.Name == "BridgeDeck" then
			for i = -8, 8 do strut(model, (p.CFrame * CFrame.new(i * 4, -1.4, -7.8)).Position, (p.CFrame * CFrame.new(i * 4, -1.4, 7.8)).Position, 0.7, rust) end
		end
	end
	model.Parent = bridge
end
for _, car in W:GetDescendants() do
	local frame = car:IsA("Model") and (car:FindFirstChild("Underframe") or (car.Name:match("^TankerWagon") and car:FindFirstChild("Frame"))) :: any
	if frame then
		local f = frame.CFrame
		for _, x in { -0.38, -0.24, 0.24, 0.38 } do put(car, f * CFrame.new(x * frame.Size.X, -0.85, 0), Vector3.one * 1.05, "Wheelset", { CorrodedMetal = C(70, 62, 56) }) end
		local model = Instance.new("Model")
		model.Name = "ZoneSkin"
		for _, w in car:GetChildren() do
			if w:IsA("BasePart") and (w.Name:match("^Wall") or w.Name:match("^End")) then
				local long = math.max(w.Size.X, w.Size.Z)
				local n = math.max(2, math.round(long / 2.9))
				for i = 0, n do
					local o = -long / 2 + 0.2 + (long - 0.4) * i / n
					local c = w.CFrame * (if w.Size.X >= w.Size.Z then CFrame.new(o, 0, 0) else CFrame.new(0, 0, o))
					local rib = Instance.new("Part")
					rib.Anchored, rib.CanCollide, rib.CanTouch, rib.CanQuery = true, false, false, false
					rib.Size = if w.Size.X >= w.Size.Z then Vector3.new(0.3, w.Size.Y, w.Size.Z + 0.5) else Vector3.new(w.Size.X + 0.5, w.Size.Y, 0.3)
					rib.CFrame, rib.Color, rib.Material = c, w.Color:Lerp(C(80, 70, 60), 0.4), M.CorrodedMetal
					rib.Parent = model
				end
			elseif w.Name == "Tank" and w:IsA("BasePart") then
				for i = 0, 4 do
					local h = Instance.new("Part")
					h.Shape = Enum.PartType.Cylinder
					h.Anchored, h.CanCollide, h.CanTouch, h.CanQuery = true, false, false, false
					h.Size = Vector3.new(0.35, w.Size.Y + 0.3, w.Size.Z + 0.3)
					h.CFrame, h.Color, h.Material = w.CFrame * CFrame.new(-w.Size.X / 2 + 1 + i * (w.Size.X - 2) / 4, 0, 0), C(92, 84, 74), M.CorrodedMetal
					h.Parent = model
				end
				local dome = Instance.new("Part")
				dome.Shape = Enum.PartType.Cylinder
				dome.Anchored, dome.CanCollide, dome.CanTouch, dome.CanQuery = true, false, false, false
				dome.Size = Vector3.new(1.8, 2.6, 2.6)
				dome.CFrame, dome.Color, dome.Material = w.CFrame * CFrame.new(0, w.Size.Y / 2 + 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2), w.Color, M.CorrodedMetal
				dome.Parent = model
			end
		end
		model.Parent = car
	end
end
-- шаблоны аномалий для динамических
for _, p in game.ReplicatedStorage.Zone.WorldAssets.Anomalies:GetDescendants() do
	if p.Name == "ZoneSkin" then p:Destroy() end
end
for _, p in game.ReplicatedStorage.Zone.WorldAssets.Anomalies:GetDescendants() do
	if p.Name == "GroundMark" and p:IsA("BasePart") then mark(p) end
end
-- сторожевые вышки: столбы под крышей, бруствер, лестничные скобы
local walls = W:FindFirstChild("MilitaryCompoundWalls", true)
for _, b in walls:GetChildren() do
	if b.Name == "TowerBase" then
		local model = Instance.new("Model")
		model.Name = "ZoneSkin"
		local top = b.Size.Y / 2
		for i = 0, 3 do
			local r = b.CFrame * CFrame.Angles(0, i * math.pi / 2, 0)
			local a = r * CFrame.new(4.1, top, 4.1)
			strut(model, a.Position, a.Position + Vector3.new(0, 4.7, 0), 0.4, C(100, 90, 80))
			local wall = Instance.new("Part")
			wall.Anchored, wall.CanCollide, wall.CanTouch, wall.CanQuery = true, false, false, false
			wall.Size = Vector3.new(9.2, 1.7, 0.4)
			wall.CFrame = r * CFrame.new(0, top + 0.85, 4.4)
			wall.Color, wall.Material = C(118, 116, 108), M.Concrete
			wall.Parent = model
			count += 1
		end
		for i = 0, 15 do
			local r = b.CFrame * CFrame.new(-1, -top + 1 + i * 1.3, 4.75)
			strut(model, r.Position, (r * CFrame.new(1.6, 0, 0)).Position, 0.12, C(90, 78, 68))
		end
		model.Parent = walls
	end
end
-- трубы завода: выцветшая краска, кирпич спокойнее, стяжные обручи
local stacks = W:FindFirstChild("FactorySmokestacks", true)
if stacks then
	local hoops = Instance.new("Model")
	hoops.Name = "ZoneSkin"
	for _, p in stacks:GetChildren() do
		if p.Name:match("^WarningBand") then
			p.Color, p.Material = C(150, 112, 100), M.Concrete
		elseif p.Name:match("^Stack") then
			p.Color = C(128, 104, 92)
			for i = 0, math.floor(p.Size.X / 9) do
				local h = Instance.new("Part")
				h.Shape = Enum.PartType.Cylinder
				h.Anchored, h.CanCollide, h.CanTouch, h.CanQuery = true, false, false, false
				h.Size = Vector3.new(0.4, p.Size.Y + 0.35, p.Size.Z + 0.35)
				h.CFrame = p.CFrame * CFrame.new(-p.Size.X / 2 + 2 + i * 9, 0, 0)
				h.Color, h.Material = C(92, 80, 70), M.CorrodedMetal
				h.Parent = hoops
				count += 1
			end
		end
	end
	hoops.Parent = stacks
end
return count .. " kit parts"
