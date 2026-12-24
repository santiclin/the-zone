-- ART:lab_walls
-- Подземная лаборатория: торцевые стены зала с колбами. Раньше там была пустота, видная из соседних комнат.
local lab = workspace.ZoneWorld.Regions.UndergroundLab.Architecture.DepthFacility_Complex
local wall = lab.BioChamber_WW
for _, child in lab:GetChildren() do
	if child.Name:match("^BioChamber_End") then child:Destroy() end
end
local function span(part, axis)
	return part.Position[axis] - part.Size[axis] / 2, part.Position[axis] + part.Size[axis] / 2
end
local n = 0
local function put(z, x0, x1, y0, y1)
	if x1 - x0 < 0.1 or y1 - y0 < 0.1 then return end
	local p = wall:Clone()
	for _, c in p:GetChildren() do c:Destroy() end
	n += 1
	p.Name = "BioChamber_End" .. n
	p.Size = Vector3.new(x1 - x0, y1 - y0, 1.2)
	p.CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, z)
	p.Parent = lab
end
local x0 = select(2, span(lab.BioChamber_WW, "X")) - 1.2
local x1 = span(lab.BioChamber_WE, "X") + 1.2
local floor = select(2, span(lab.BioChamber_Floor, "Y"))
local top = span(lab.BioChamber_Ceil, "Y")
local z0, z1 = span(lab.BioChamber_Floor, "Z")
for _, side in { { room = "ControlRoom", z = z0 + 0.6 }, { room = "Corridor", z = z1 - 0.6 } } do
	local left = span(lab[side.room .. "_WW"], "X")
	local right = select(2, span(lab[side.room .. "_WE"], "X"))
	put(side.z, x0, left + 1.2, floor, top)
	put(side.z, right - 1.2, x1, floor, top)
	put(side.z, left + 1.2, right - 1.2, span(lab[side.room .. "_Ceil"], "Y"), top)
end
return n .. " walls"
