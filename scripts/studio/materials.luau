-- ART:materials
-- Материалы мира: карты берутся из импортированных плоскостей Z_<Material> (scripts/blender/materials.py).
local MS=game:GetService("MaterialService")
local TILE={Concrete=14,Plaster=12,Brick=10,WoodPlanks=9,Wood=7,CorrodedMetal=12,Metal=9,DiamondPlate=8,Fabric=4,Leather=4,Plastic=8,Rock=16,Slate=14,Grass=13,LeafyGrass=11,Mud=16,Ground=14,Asphalt=16,Sand=16}
local o={}
for _,g in {"M_build","M_detail","M_ground","M_soil"} do
	for _,d in workspace.ArtStaging[g]:GetDescendants() do
		local sa=d:IsA("MeshPart") and d:FindFirstChildOfClass("SurfaceAppearance")
		local name=d.Name:match("^Z_(%a+)")
		if sa and name then
			local old=MS:FindFirstChild("Zone"..name) if old then old:Destroy() end
			local v=Instance.new("MaterialVariant")
			v.Name="Zone"..name v.BaseMaterial=Enum.Material[name]
			v.ColorMap=sa.ColorMap v.NormalMap=sa.NormalMap v.RoughnessMap=sa.RoughnessMap v.MetalnessMap=sa.MetalnessMap
			v.StudsPerTile=TILE[name] or 10
			v.MaterialPattern=if name=="Brick" or name=="WoodPlanks" or name=="DiamondPlate" or name=="Fabric" or name=="Wood" or name=="Concrete" then Enum.MaterialPattern.Regular else Enum.MaterialPattern.Organic
			v.Parent=MS
			MS:SetBaseMaterialOverride(Enum.Material[name],v.Name)
			table.insert(o,name.." "..v.ColorMap.." "..v.NormalMap.." "..v.RoughnessMap.." "..v.MetalnessMap)
		end
	end
end
return #o.."\n"..table.concat(o,"\n")
