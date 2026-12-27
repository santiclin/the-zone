-- ART:npp_kit
-- Набор сеток станции (scripts/blender/npp.py) и её материалы (scripts/blender/materials.py npp). Сам ничего не строит:
-- текст ставится между world_kit.luau и npp.luau. Библиотека собирается один раз и лежит в ServerStorage.ZoneWorldAssets.Npp.
local NPP_MODELS, NPP_SHEETS = { 110521581903995, 103733443317194 }, 84182046942434
local NPP_GRIME = "rbxassetid://70765994147642" -- мягкие потёки
-- центр и размер сетки в осях модели, фасад смотрит в +Z
local NCEN: { [string]: { Vector3 } } = {
	Sarc4__Concrete = { V3(-21.000, 61.291, 3.804), V3(182.800, 124.618, 96.737) },
	Sarc4__CorrodedMetal = { V3(-21.000, 63.687, -2.359), V3(183.600, 127.373, 88.882) },
	Sarc4__NppShield = { V3(-20.307, 57.000, -3.315), V3(174.614, 114.000, 86.631) },
	Sarc4__Grime = { V3(-21.000, 61.000, -2.930), V3(182.280, 122.000, 86.140) },
	Sarc4__Slate = { V3(-21.000, 61.110, -3.000), V3(182.000, 122.220, 88.000) },
	Sarc4__NppSiding = { V3(-24.550, 61.000, -5.650), V3(174.900, 122.000, 80.700) },
	Sarc4__Metal = { V3(-21.085, 60.250, -5.912), V3(178.170, 109.500, 81.263) },
	Sarc4__Glass = { V3(-21.000, 60.250, 24.520), V3(177.500, 109.100, 20.100) },
	Sarc4__Rubber = { V3(-69.000, 60.000, 14.100), V3(38.000, 32.500, 0.300) },
	Stack2__CorrodedMetal = { V3(0.000, 56.565, -0.000), V3(23.613, 113.324, 23.613) },
	Stack2__Metal = { V3(0.000, 52.000, -0.000), V3(13.000, 104.000, 13.000) },
	Stack2__Plaster = { V3(0.000, 76.000, -0.000), V3(11.000, 72.000, 11.000) },
	Stack2__Slate = { V3(0.000, 111.450, -0.000), V3(9.482, 0.100, 9.482) },
	HallA__Concrete = { V3(0.000, 36.200, 6.700), V3(60.800, 72.400, 105.800) },
	HallA__NppSiding = { V3(0.000, 35.000, 6.350), V3(60.000, 70.000, 102.700) },
	HallA__Grime = { V3(0.000, 35.000, 6.000), V3(60.280, 70.000, 102.280) },
	HallA__Slate = { V3(0.000, 35.160, 5.825), V3(60.000, 70.120, 103.650) },
	HallA__CorrodedMetal = { V3(0.000, 39.550, 18.400), V3(61.600, 78.900, 78.800) },
	HallA__Metal = { V3(-0.010, 42.500, 5.985), V3(60.320, 71.000, 103.470) },
	HallA__Glass = { V3(0.000, 34.600, 5.985), V3(60.000, 54.800, 103.170) },
	HallA__NppDark = { V3(0.000, 40.500, 45.100), V3(60.000, 22.200, 0.400) },
	HallB__Concrete = { V3(0.000, 36.200, 6.700), V3(60.800, 72.400, 105.800) },
	HallB__NppSiding = { V3(0.000, 35.000, 6.350), V3(60.000, 70.000, 102.700) },
	HallB__Grime = { V3(0.000, 35.000, 6.000), V3(60.280, 70.000, 102.280) },
	HallB__Slate = { V3(0.000, 35.160, 5.825), V3(60.000, 70.120, 103.650) },
	HallB__CorrodedMetal = { V3(0.000, 39.550, 18.400), V3(61.600, 78.900, 78.800) },
	HallB__Metal = { V3(-0.010, 42.500, 5.985), V3(60.320, 71.000, 103.470) },
	HallB__Glass = { V3(0.000, 34.600, 5.985), V3(60.000, 54.800, 103.170) },
	HallB__NppDark = { V3(0.000, 40.500, 45.100), V3(60.000, 22.200, 0.400) },
	HallBack__Concrete = { V3(0.000, 24.000, -45.500), V3(60.000, 48.000, 1.400) },
	HallBack__NppSiding = { V3(0.000, 24.000, -14.000), V3(60.000, 48.000, 62.000) },
	HallBack__Grime = { V3(0.000, 24.000, -45.140), V3(60.000, 48.000, 0.000) },
	HallBack__Slate = { V3(0.000, 38.000, -14.500), V3(60.000, 32.000, 63.000) },
	HallBack__Glass = { V3(0.000, 40.250, -26.800), V3(60.000, 35.500, 37.600) },
	HallBack__Metal = { V3(0.000, 40.000, -26.700), V3(60.300, 36.000, 38.100) },
	HallBack__CorrodedMetal = { V3(0.000, 58.400, -14.000), V3(60.200, 0.800, 14.000) },
	HallEnd__NppSiding = { V3(1.500, 35.500, -0.000), V3(3.000, 71.000, 90.000) },
	HallEnd__Grime = { V3(1.500, 35.500, 6.070), V3(3.280, 71.000, 102.140) },
	HallEnd__Concrete = { V3(1.800, 35.000, 36.750), V3(3.600, 70.000, 40.500) },
	HallEnd__CorrodedMetal = { V3(3.353, 36.500, 4.028), V3(2.606, 73.000, 54.056) },
	HallEnd__Slate = { V3(2.600, 11.000, -14.000), V3(0.300, 22.000, 0.300) },
	Unit3b__NppSiding = { V3(0.000, 46.000, 0.350), V3(64.000, 92.000, 60.700) },
	Unit3b__Grime = { V3(0.000, 56.000, -0.000), V3(64.280, 112.000, 60.280) },
	Unit3b__Slate = { V3(0.000, 92.110, 0.235), V3(64.000, 40.220, 60.470) },
	Unit3b__Concrete = { V3(0.000, 56.900, 0.475), V3(65.000, 113.800, 61.350) },
	Unit3b__CorrodedMetal = { V3(0.000, 104.100, -0.000), V3(65.600, 19.700, 61.600) },
	Unit3b__NppShield = { V3(3.000, 102.000, -2.000), V3(46.000, 20.000, 44.000) },
	Unit3b__Glass = { V3(0.000, 79.000, 30.520), V3(59.500, 13.600, 0.100) },
	Unit3b__Metal = { V3(-0.085, 88.000, 7.653), V3(60.170, 32.000, 46.135) },
	DarkBlock__NppDark = { V3(0.000, 54.200, 0.350), V3(49.200, 108.400, 59.100) },
	DarkBlock__Grime = { V3(16.000, 53.000, 0.500), V3(80.280, 106.000, 59.280) },
	DarkBlock__Slate = { V3(16.150, 53.110, 0.700), V3(80.300, 106.220, 59.400) },
	DarkBlock__CorrodedMetal = { V3(15.772, 54.500, 0.500), V3(82.056, 109.000, 60.600) },
	DarkBlock__Plaster = { V3(0.000, 79.350, -0.000), V3(48.500, 29.300, 58.500) },
	DarkBlock__Glass = { V3(11.000, 73.400, 25.020), V3(61.500, 29.800, 9.100) },
	DarkBlock__Metal = { V3(10.915, 73.400, 25.120), V3(62.170, 30.200, 9.200) },
	DarkBlock__Concrete = { V3(18.050, 57.500, 4.400), V3(76.700, 115.000, 57.200) },
	DarkBlock__NppSiding = { V3(13.050, 39.250, 2.850), V3(65.900, 78.500, 53.700) },
	DarkBlock__NppShield = { V3(-0.728, 106.936, 9.292), V3(14.235, 2.932, 29.862) },
	Office__NppSiding = { V3(0.000, 31.000, -0.000), V3(60.000, 62.000, 27.400) },
	Office__Grime = { V3(0.000, 35.500, -0.000), V3(60.280, 71.000, 26.280) },
	Office__Slate = { V3(0.000, 31.110, 0.065), V3(60.500, 62.220, 27.070) },
	Office__Concrete = { V3(0.000, 35.550, 1.675), V3(61.400, 70.900, 31.650) },
	Office__CorrodedMetal = { V3(0.000, 68.916, -0.000), V3(61.600, 14.078, 27.600) },
	Office__Glass = { V3(0.000, 31.000, -0.000), V3(60.700, 52.000, 27.140) },
	Office__Metal = { V3(0.000, 40.545, -0.000), V3(61.040, 71.491, 27.440) },
	Works__NppSiding = { V3(0.000, 14.000, 0.350), V3(90.000, 28.000, 34.700) },
	Works__Grime = { V3(0.000, 14.000, -0.000), V3(90.280, 28.000, 34.280) },
	Works__Slate = { V3(0.000, 21.850, 0.425), V3(90.000, 43.700, 34.850) },
	Works__Concrete = { V3(0.000, 14.800, 0.475), V3(91.000, 29.600, 35.350) },
	Works__CorrodedMetal = { V3(0.000, 21.800, -0.000), V3(91.600, 43.600, 35.600) },
	Works__Metal = { V3(-1.585, 18.500, 3.360), V3(83.170, 25.000, 28.720) },
	Works__Glass = { V3(-14.650, 14.250, 17.520), V3(43.600, 16.100, 0.100) },
	Tank__NppTank = { V3(0.000, 11.550, -0.000), V3(32.000, 23.100, 32.000) },
	Tank__Slate = { V3(0.000, 22.300, -0.000), V3(32.000, 1.400, 32.000) },
	Tank__CorrodedMetal = { V3(2.148, 12.557, 0.303), V3(37.196, 25.113, 33.506) },
	Tank__Metal = { V3(0.564, 22.900, 0.000), V3(25.871, 0.400, 26.428) },
	Tank__Grime = { V3(0.000, 10.800, -0.000), V3(32.240, 21.600, 32.240) },
	Silo2__Metal = { V3(0.000, 12.000, 0.000), V3(12.334, 24.000, 12.334) },
	Silo2__Slate = { V3(0.000, 25.000, -0.000), V3(12.600, 2.000, 12.600) },
	Silo2__CorrodedMetal = { V3(0.000, 13.700, -0.000), V3(13.000, 27.400, 13.000) },
	Rack__Concrete = { V3(-0.750, 7.900, -0.000), V3(25.500, 16.000, 11.600) },
	Rack__Rubber = { V3(-1.800, 14.960, -0.000), V3(20.160, 0.040, 3.000) },
	Rack__NppTank = { V3(0.000, 16.000, -0.000), V3(24.000, 2.898, 10.698) },
	Rack__CorrodedMetal = { V3(0.000, 16.000, -0.000), V3(12.600, 3.477, 11.277) },
	RackBroken__Concrete = { V3(-0.750, 7.900, -0.000), V3(25.500, 16.000, 11.600) },
	RackBroken__Rubber = { V3(-1.800, 14.960, -0.000), V3(20.160, 0.040, 3.000) },
	RackBroken__NppTank = { V3(0.000, 16.000, 3.900), V3(24.000, 2.898, 2.898) },
	RackBroken__CorrodedMetal = { V3(-0.947, 9.167, -0.925), V3(22.105, 17.143, 13.128) },
	RackBend__Concrete = { V3(0.000, 7.200, -0.000), V3(11.600, 14.400, 11.600) },
	RackBend__NppTank = { V3(-0.210, 16.000, -0.210), V3(11.581, 3.361, 11.581) },
	RackDown__NppTank = { V3(4.340, 8.840, -0.000), V3(8.681, 17.681, 11.161) },
	RackDown__Concrete = { V3(5.500, 0.400, -0.000), V3(8.000, 1.400, 12.800) },
	RackDown__CorrodedMetal = { V3(5.500, 7.300, -0.000), V3(7.057, 6.600, 11.857) },
	RailTrack__Pebble = { V3(0.000, 0.050, -0.000), V3(16.200, 0.900, 10.000) },
	RailTrack__Wood = { V3(-0.017, 0.620, 0.001), V3(15.156, 0.400, 7.745) },
	RailTrack__CorrodedMetal = { V3(0.000, 1.180, -0.000), V3(16.100, 0.440, 5.300) },
	RailTrack__Metal = { V3(0.000, 1.420, -0.000), V3(16.100, 0.160, 5.140) },
	RoofCrane__CorrodedMetal = { V3(12.506, 19.022, -0.000), V3(53.255, 38.198, 5.289) },
	RoofCrane__Metal = { V3(2.600, 29.600, 2.800), V3(3.000, 3.600, 3.000) },
	RoofCrane__Glass = { V3(2.600, 30.000, 4.350), V3(2.400, 2.000, 0.100) },
	RoofCrane__Concrete = { V3(-12.000, 27.600, -0.000), V3(4.000, 4.000, 3.000) },
	GuyMast__CorrodedMetal = { V3(0.000, 58.034, -0.000), V3(82.505, 116.192, 82.505) },
	GuyMast__Concrete = { V3(0.000, 0.500, -0.000), V3(85.320, 1.600, 85.320) },
	GuyMast__Metal = { V3(0.000, 89.000, -0.000), V3(8.200, 51.800, 8.200) },
	FloodPole__CorrodedMetal = { V3(0.000, 20.601, -0.000), V3(8.000, 41.299, 5.148) },
	FloodPole__Concrete = { V3(0.000, 0.400, -0.000), V3(6.000, 1.000, 6.000) },
	FloodPole__Metal = { V3(0.000, 41.600, 1.600), V3(7.500, 1.849, 1.689) },
	FloodPole__Glass = { V3(0.000, 41.300, 2.200), V3(7.200, 1.144, 0.559) },
	Shed__NppShield = { V3(0.000, 7.200, -0.000), V3(12.000, 14.400, 14.000) },
	Shed__CorrodedMetal = { V3(0.000, 7.600, -0.000), V3(13.600, 15.200, 15.600) },
	Shed__Slate = { V3(0.000, 4.400, 7.450), V3(0.200, 8.800, 0.200) },
	Shed__Grime = { V3(0.000, 5.500, 0.070), V3(12.280, 11.000, 14.140) },
	LowWall__Concrete = { V3(0.000, 2.841, -0.000), V3(20.000, 6.119, 1.500) },
	LowWall__Grime = { V3(0.000, 2.700, -0.000), V3(20.000, 5.400, 1.200) },
	Curb__Concrete = { V3(-0.001, 0.200, -0.004), V3(15.869, 1.000, 0.798) },
}
-- столкновения: центр, размер, поворот
local NSOLID: { [string]: { { number } } } = {
	Sarc4 = {
		{ -46, 14, 28, 64, 28, 24 },
		{ 30, 14, 28, 32, 28, 24 },
		{ -14, 48, 10, 116, 24, 20 },
		{ 8, 80, -24, 76, 50, 44 },
		{ -69, 42, -16, 38, 84, 60 },
		{ -40, 54, -16, 20, 108, 60 },
		{ -40.5, 113, -7.5, 23, 18, 45 },
		{ 55.5, 46, -15, 23, 92, 62 },
		{ 55, 98, -17, 14, 12, 26 },
		{ 58, 17, 25, 24, 34, 18 },
		{ -95, 15, -5, 34, 30, 70 },
	},
	Stack2 = {
		{ 0, 56, 0, 14, 112, 14 },
	},
	HallA = {
		{ 0, 35, 31, 60, 70, 28 },
		{ 0, 7.5, 51, 60, 15, 12 },
		{ 0, 24, -14, 60, 48, 62 },
	},
	HallB = {
		{ 0, 35, 31, 60, 70, 28 },
		{ 0, 7.5, 51, 60, 15, 12 },
		{ 0, 24, -14, 60, 48, 62 },
	},
	HallBack = {
		{ 0, 24, -14, 60, 48, 62 },
	},
	HallEnd = {
		{ 1.5, 35.5, 31, 3, 71, 28 },
		{ 1, 26, -14, 2, 52, 62 },
		{ 0.8, 8, 51, 1.6, 16, 12 },
	},
	Unit3b = {
		{ 0, 46, 0, 64, 92, 60 },
		{ 3, 102, -2, 46, 20, 44 },
	},
	DarkBlock = {
		{ 0, 53, 0, 48, 106, 58 },
		{ 35, 33, -2, 22, 66, 44 },
		{ 37, 10, 25, 26, 20, 10 },
		{ 51, 17, -2, 10, 34, 44 },
	},
	Office = {
		{ 0, 31, 0, 60, 62, 26 },
	},
	Works = {
		{ 0, 14, 0, 90, 28, 34 },
	},
	Tank = {
		{ 0, 11, 0, 31, 22, 12.8 },
		{ 0, 11, 0, 31, 22, 12.8, 0.79 },
		{ 0, 11, 0, 31, 22, 12.8, 1.57 },
		{ 0, 11, 0, 31, 22, 12.8, 2.36 },
	},
	Silo2 = {
		{ 0, 12, 0, 11, 24, 9 },
		{ 0, 12, 0, 9, 24, 11 },
	},
	Rack = {
		{ -12, 6.6, -3.4, 1.5, 13.2, 1.5 },
		{ -12, 6.6, 3.4, 1.5, 13.2, 1.5 },
		{ 0, 15, 0, 24, 2.6, 10 },
	},
	RackBroken = {
		{ -12, 6.6, -3.4, 1.5, 13.2, 1.5 },
		{ -12, 6.6, 3.4, 1.5, 13.2, 1.5 },
		{ 0, 15, 0, 24, 2.6, 10 },
	},
	RackBend = {
		{ 0, 7, 0, 9, 14, 9 },
		{ 0, 15, 0, 11.6, 3.4, 11.6 },
	},
	RackDown = {
		{ 4, 8, 3.9, 3, 16, 3 },
		{ 7, 8, -3.9, 3, 16, 3 },
	},
	GuyMast = {
		{ 0, 58, 0, 4, 116, 4 },
	},
	FloodPole = {
		{ 0, 20, 0, 3, 40, 3 },
	},
	Shed = {
		{ 0, 6, 0, 12, 12, 14 },
	},
	LowWall = {
		{ 0, 2.8, 0, 20, 6, 1.2 },
	},
}
-- свой материал: основа, вариант, studs на повтор
local OWN = {
	NppSiding = { M.Concrete, "ZoneNppSiding", 28 },
	NppShield = { M.Metal, "ZoneNppShield", 30 },
	NppDark = { M.Concrete, "ZoneNppDark", 26 },
	NppTank = { M.Metal, "ZoneNppTank", 24 },
}
local NTINT: { [string]: Color3 } = {
	NppSiding = C(158, 158, 150), NppShield = C(122, 124, 122), NppDark = C(48, 49, 51), NppTank = C(128, 112, 98),
	Concrete = C(118, 117, 110), Metal = C(132, 134, 130), CorrodedMetal = C(92, 72, 60), Plaster = C(134, 62, 52), Slate = C(38, 38, 38),
	Glass = C(26, 32, 34), Rubber = C(44, 44, 42), Wood = C(82, 72, 60), Pebble = C(108, 100, 88),
}
do
	local MS = game:GetService("MaterialService")
	local tank = MS:FindFirstChild("ZoneNppTank")
	if tank == nil or tank:GetAttribute("From") ~= NPP_SHEETS then
		for _, d in game:GetService("InsertService"):LoadAsset(NPP_SHEETS):GetDescendants() do
			local sa = d:IsA("MeshPart") and d:FindFirstChildOfClass("SurfaceAppearance")
			local own = d.Name:match("^Z_(%a+)") and OWN[d.Name:match("^Z_(%a+)") :: string]
			if sa and own then
				local old = MS:FindFirstChild(own[2])
				if old then old:Destroy() end
				local v = Instance.new("MaterialVariant")
				v:SetAttribute("From", NPP_SHEETS)
				v.Name, v.BaseMaterial, v.StudsPerTile = own[2], own[1], own[3]
				v.ColorMap, v.NormalMap, v.RoughnessMap, v.MetalnessMap = sa.ColorMap, sa.NormalMap, sa.RoughnessMap, sa.MetalnessMap
				v.MaterialPattern = Enum.MaterialPattern.Regular
				v.Parent = MS
			end
		end
	end
	for _, own in OWN do
		local v = MS:FindFirstChild(own[2]) :: MaterialVariant
		assert(v, "нет материала " .. own[2])
		v.StudsPerTile = own[3]
	end
	local version = table.concat(NPP_MODELS, " ") .. NPP_GRIME
	local ready = ASSETS:FindFirstChild("Npp")
	if ready and ready:GetAttribute("From") ~= version then
		ready:Destroy()
		ready = nil
	end
	if not ready then
		local f = Instance.new("Folder")
		f.Name = "Npp"
		f:SetAttribute("From", version)
		for _, id in NPP_MODELS do
			for _, p in game:GetService("InsertService"):LoadAsset(id):GetDescendants() do
				local at = p:IsA("MeshPart") and NCEN[p.Name]
				if at then
					local c = p:Clone()
					for _, k in c:GetChildren() do if not k:IsA("SurfaceAppearance") then k:Destroy() end end
					assert((c.Size - at[2]).Magnitude < 0.3, p.Name .. " размер " .. tostring(c.Size))
					c.PivotOffset = CFrame.identity
					c.CFrame = CF(at[1]) * CFrame.Angles(0, math.pi, 0) -- импорт GLB разворачивает сетку на 180°
					c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, false, false, false
					c.CollisionFidelity = Enum.CollisionFidelity.Box
					c.RenderFidelity = Enum.RenderFidelity.Precise
					if c.Name:find("__Grime") then
						c.CastShadow = false
						local sa = c:FindFirstChildOfClass("SurfaceAppearance") :: any
						if not sa then -- одна картинка без карт приходит обычной текстурой
							sa = Instance.new("SurfaceAppearance")
							sa.Parent = c
						end
						c.TextureID, sa.ColorMap = "", NPP_GRIME
						sa.AlphaMode = Enum.AlphaMode.Transparency
					end
					c.Parent = f
				end
			end
		end
		for name in NCEN do assert(f:FindFirstChild(name), "не загрузилось: " .. name) end
		f.Parent = ASSETS
	end
end
-- предмет станции; o: tint, far, name, scale, ghost (без столкновений)
local function station(parent: Instance, item: string, cf: CFrame, o: any?): Model
	local opt = o or {}
	local k = opt.scale or 1
	local m = Instance.new("Model")
	m.Name = opt.name or item
	for _, src in ASSETS.Npp:GetChildren() do
		local n, mat = src.Name:match("^(%w+)__(%w+)$")
		if n == item then
			local c = src:Clone() :: MeshPart
			c.Name = mat :: string
			c.Size = (src :: MeshPart).Size * k
			c.CFrame = cf * CF((src :: MeshPart).Position * k) * CFrame.Angles(0, math.pi, 0)
			if mat ~= "Grime" then
				local own = OWN[mat :: string]
				c.Material = if own then own[1] else (M :: any)[mat]
				if own then c.MaterialVariant = own[2] end
				c.Color = (opt.tint and opt.tint[mat]) or NTINT[mat :: string]
				if mat == "Glass" then c.Reflectance = 0.05 end
				if c.Size.Magnitude < 7 then c.CastShadow = false end
			end
			c.Parent = m
		end
	end
	assert(#m:GetChildren() > 0, "нет в наборе станции: " .. item)
	for _, b in if opt.ghost then {} else NSOLID[item] or {} do
		local p = part(m, cf * CF(b[1] * k, b[2] * k, b[3] * k) * CFrame.Angles(0, b[7] or 0, 0), V3(b[4], b[5], b[6]) * k, M.Concrete, C(120, 120, 114), true)
		p.Name, p.Transparency, p.CastShadow = "Solid", 1, false
	end
	m.WorldPivot = cf
	if opt.far then m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end
	m.Parent = parent
	return m
end
