-- Разбитый Ми-24 (ассет 71408713951046, сборка: scripts/sculta/mi24.py, scripts/blender/mi24.py).
-- Делает шаблон ServerStorage.ZoneWorldAssets.PropMeshes.Helicopter и ставит его на место всех вертолётов карты.
-- Можно запускать повторно. Если шаблона ещё нет, сначала вставить ассет в Workspace под именем G_Mi24.
-- Ось модели: нос смотрит в -Z, точка отсчёта на земле под несущим винтом.
local CF, V3 = CFrame.new, Vector3.new
local R = workspace.ZoneWorld.Regions
local lib = game.ServerStorage.ZoneWorldAssets.PropMeshes
local NAME = "Helicopter"

-- ============================================================ 1. шаблон
local PRECISE, HULL = Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.CollisionFidelity.Hull
local SOLID = { -- чем модель держит игрока и пули; остальное только видно
	Hull = PRECISE, HullRear = PRECISE, Canopy = PRECISE, Engine = PRECISE, Wing = PRECISE, Blades = PRECISE, Tail = PRECISE,
	Nose = HULL, DebrisPod = HULL, DebrisWheel = HULL,
}
local NO_SHADOW = { Glass = true, Inside = true, Cabin = true, Motor = true, DebrisCowl = true, DebrisPanelA = true, DebrisPanelB = true }
local source = workspace:FindFirstChild("G_Mi24")
if source then
	local model = Instance.new("Model")
	model.Name = NAME
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			local p = d:Clone()
			p.Anchored, p.CanTouch = true, false
			local fidelity = SOLID[p.Name]
			p.CollisionFidelity = fidelity or Enum.CollisionFidelity.Box
			p.CanCollide, p.CanQuery = fidelity ~= nil, fidelity ~= nil
			p.CastShadow = not NO_SHADOW[p.Name]
			p.Parent = model
		end
	end
	local hull = model:FindFirstChild("Hull") :: MeshPart
	model.PrimaryPart = hull
	-- центр корпуса в координатах сборки: (0.294, 3.237, 16.194), нос в нуле; винт на 19.5
	hull.PivotOffset = CFrame.Angles(0, math.pi, 0) * CF(0, -3.237, 19.5 - 16.194)
	model:PivotTo(CFrame.identity)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("AssetId", 71408713951046)
	local old = lib:FindFirstChild(NAME)
	if old then old:Destroy() end
	model.Parent = lib
	source:Destroy()
end
local template = lib:FindFirstChild(NAME) :: Model
assert(template and template:IsA("Model"), "нет шаблона: вставьте ассет 71408713951046 как Workspace.G_Mi24")

-- ============================================================ 2. расстановка
-- Плоскость земли под корпусом: камни, траву и прочие детали луч не видит.
local function lie(x: number, z: number, yaw: number, sink: number): CFrame
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local flat = CF(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local function y(dx: number, dz: number): number
		local at = (flat * CF(dx, 0, dz)).Position
		local hit = workspace:Raycast(V3(at.X, 120, at.Z), V3(0, -240, 0), params)
		return if hit then hit.Position.Y else 0
	end
	-- корпус лежит брюхом от носа до ниш колёс, хвост на весу
	local nose, mid, back = (y(-2, -17) + y(2, -17)) / 2, (y(-2, -4) + y(2, -4)) / 2, (y(-2, 9) + y(2, 9)) / 2
	local slope = math.atan2(nose - back, 26)
	local left, right = y(-7, -4), y(7, -4)
	local roll = math.clamp(math.atan2(right - left, 14), -0.14, 0.14)
	return CF(x, (nose + mid + back) / 3 - sink, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(slope, 0, 0) * CFrame.Angles(0, 0, roll)
end
-- drop: какие обломки здесь лишние
local function put(parent: Instance, name: string, at: CFrame, drop: { string }, ghost: boolean?): Model
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local m = template:Clone()
	m.Name = name
	for _, n in drop do
		local p = m:FindFirstChild(n)
		if p then p:Destroy() end
	end
	if ghost then
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then p.CanCollide, p.CanQuery = false, false end
		end
	end
	m:PivotTo(at)
	m.Parent = parent
	return m
end
local rad = math.rad

-- военная база: на вертолётной площадке, груз и самописец по бортам напротив двери
local base = R.MilitaryBase.Architecture.WreckedMi8_Helicopter
local pad = base.Helipad
put(base, "Skin", CF(pad.Position.X, pad.Position.Y + pad.Size.Y / 2 - 0.1, pad.Position.Z) * CFrame.Angles(0, rad(-135), 0) * CF(0, 0, 4.5), { "DebrisPod", "DebrisBlade" })
-- дикая территория: в низине между соснами, дым идёт из двигателя
local wild = R.IndustrialCorridor.Architecture.Wild_CrashedMi24
local w = put(wild, "Skin", lie(-168, -549, rad(-76), 0.5), {})
wild.SmokeCore.CFrame = CF((w:GetPivot() * CF(0, 7.6, 1)).Position)
-- «Янтарь»: вдоль кромки озера, между сухими деревьями; хвост не упирается в склон
put(R.Yantar.Architecture, "CrashedHeli", lie(-680, 228, rad(183), 0.6), { "DebrisCowl" })
-- ЧАЭС: во дворе и на верхней крыше саркофага
local yard = R.CentralZone.Architecture.Station.Yard
put(yard, "Helicopter", lie(-106, -1352, rad(86), 0.3), {})
put(yard, "RoofHelicopter", CF(-40, 149.3, -1434) * CFrame.Angles(0, rad(182), 0), { "DebrisBlade" }, true)
game:GetService("ChangeHistoryService"):SetWaypoint("crashed_mi24")
return "готово"
