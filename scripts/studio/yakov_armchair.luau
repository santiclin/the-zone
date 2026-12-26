-- УСТАРЕЛ 26.12.2026: бункер перенесён в холм (bunker_hill.luau). Не запускать: координаты прежние.
-- ART:yakov_armchair
-- Яков сидит в кресле за прилавком. Прилавок опущен до высоты стола, чтобы сидящего было видно.
-- Запускать после stationary_npcs. Можно повторно.
local bunker = workspace.ZoneWorld:FindFirstChild("TraderBunker_Yakov", true) :: Model
local store = game.ServerStorage.ZoneWorldAssets.PropMeshes
local SEAT = 1.42 -- верх подушки над полом
local DROP = 0.95

-- один раз: сетка кресла со стенда
if not store:FindFirstChild("Armchair") then
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and m.Name:find("armchair") then
			local mesh = (m :: any):FindFirstChildWhichIsA("MeshPart", true):Clone()
			for _, d in mesh:GetChildren() do
				if not d:IsA("SurfaceAppearance") then d:Destroy() end
			end
			mesh.Name, mesh.Anchored, mesh.PivotOffset, mesh.CFrame = "Armchair", true, CFrame.identity, CFrame.new()
			mesh.Parent = store
			m:Destroy()
			break
		end
	end
end

-- прилавок
local top = bunker:FindFirstChild("CounterTop") :: BasePart
local base = bunker:FindFirstChild("CounterBase") :: BasePart
if not top:GetAttribute("Lowered") then
	local reach = top.Size / 2 + Vector3.new(0.3, 0, 0.3)
	local moved = 0
	for _, d in bunker:GetDescendants() do
		if d:IsA("BasePart") and d ~= top and d ~= base and not d:FindFirstAncestor("Trader_Yakov") then
			local l = d.Position - top.Position
			if math.abs(l.X) < reach.X and math.abs(l.Z) < reach.Z and l.Y > 0 and l.Y < 3 then
				d.CFrame -= Vector3.new(0, DROP, 0)
				moved += 1
			end
		end
	end
	top.CFrame -= Vector3.new(0, DROP, 0)
	base.Size -= Vector3.new(0, DROP, 0)
	base.CFrame -= Vector3.new(0, DROP / 2, 0)
	top:SetAttribute("Lowered", true)
	print("на прилавке сдвинуто", moved)
end

-- кресло
local npc = bunker:FindFirstChild("Trader_Yakov", true) :: Model
local floorPart = bunker:FindFirstChild("Floor") :: BasePart
local floor = floorPart.Position.Y + floorPart.Size.Y / 2
local old = bunker:FindFirstChild("ZoneArmchair")
if old then old:Destroy() end
local chair = store.Armchair:Clone()
chair.Name = "ZoneArmchair"
chair.CanCollide, chair.CanTouch, chair.CanQuery = false, false, false
local seat = Vector3.new(-55.75, floor, 38)
chair.CFrame = CFrame.new(seat + Vector3.new(0, chair.Size.Y / 2, 0)) * CFrame.Angles(0, -math.pi / 2, 0)
chair.Parent = bunker

-- посадка: корень над подушкой, лицом к покупателю (+X)
local root = npc:FindFirstChild("HumanoidRootPart") :: BasePart
local at = seat + Vector3.new(-0.1, SEAT + 1.55, 0)
local goal = CFrame.lookAt(at, at + Vector3.xAxis)
npc:PivotTo(goal * root.CFrame:ToObjectSpace(npc:GetPivot()))
npc:SetAttribute("FloorY", floor)
npc:SetAttribute("Gait", "Sit")

-- лампа ближе к хозяину: свет падает на лицо
local lamp = bunker:FindFirstChild("DeskLamp") :: BasePart
local shift = Vector3.new(-52.5, lamp.Position.Y, 40.3) - lamp.Position
if shift.Magnitude > 0.1 then
	local from = lamp.Position
	for _, d in bunker:GetDescendants() do
		if d:IsA("BasePart") and (d.Position - from).Magnitude < 0.5 then d.CFrame += shift end
	end
end

-- объём, внутри которого клиент включает тему бункера (CONTRACTS §4)
local area = bunker:FindFirstChild("MusicArea") or Instance.new("Part")
area.Name = "MusicArea"
area.Anchored, area.Transparency, area.CastShadow = true, 1, false
area.CanCollide, area.CanTouch, area.CanQuery = false, false, false
area.Size = Vector3.new(27, 11, 23)
area.CFrame = CFrame.new(-48, 8.5, 38)
area:SetAttribute("Mood", "bunker")
area:AddTag("Zone_MusicArea")
area.Parent = bunker
return "yakov seated"
