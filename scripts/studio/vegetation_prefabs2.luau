-- ART:vegetation_prefabs2
-- Обновить сетки растений в заготовках: корни считаются по scripts/blender/centers.py.
local C={
["Pine1_Leaf"]=Vector3.new(-1.1797,21.0596,-0.0613),["Pine1_Wood"]=Vector3.new(-1.4760,14.4200,-0.2032),["Pine2_Leaf"]=Vector3.new(-1.4387,16.8966,-0.8748),["Pine2_Wood"]=Vector3.new(-1.4683,11.9599,-0.7459),["Pine3_Leaf"]=Vector3.new(-1.5393,25.6951,-2.3512),["Pine3_Wood"]=Vector3.new(-1.7113,16.5712,-2.0722),
["Birch1_Leaf"]=Vector3.new(1.5003,16.4806,-0.1953),["Birch1_Wood"]=Vector3.new(0.7343,12.5471,0.4230),["Birch2_Leaf"]=Vector3.new(3.0496,14.2470,2.0674),["Birch2_Wood"]=Vector3.new(2.5229,10.5374,1.6280),["Birch3_Leaf"]=Vector3.new(2.4796,19.6027,-0.5857),["Birch3_Wood"]=Vector3.new(2.1059,14.5308,-0.9012),
["Bush1_Leaf"]=Vector3.new(-0.4084,2.3436,-0.2549),["Bush1_Wood"]=Vector3.new(-0.3842,1.4761,0.1639),["Bush2_Leaf"]=Vector3.new(0.0735,1.7508,0.5471),["Bush2_Wood"]=Vector3.new(0.4499,0.9461,0.4193),["Tuft1_Leaf"]=Vector3.new(-0.2418,1.0893,-0.3516),["Tuft2_Leaf"]=Vector3.new(0.1133,1.4208,-0.2261)}
local f=game.ServerStorage.ZoneWorldAssets.Vegetation
local n=0
for _,g in {"V_Pine","V_Birch","V_Brush"} do
	local src=workspace.ArtStaging[g]
	for _,d in src:GetDescendants() do
		if d:IsA("MeshPart") and C[d.Name] then
			local tree,kind=d.Name:match("^(%w+)_(%a+)$")
			local m=f[tree] local old=m:FindFirstChild(kind) if old then old:Destroy() end
			local c=d:Clone()
			c.Name=kind c.Anchored=true c.CanCollide=false c.CanTouch=false c.CanQuery=false c.CollisionFidelity=Enum.CollisionFidelity.Box c.RenderFidelity=Enum.RenderFidelity.Automatic
			c.CFrame=CFrame.new(C[d.Name]) c.Material=Enum.Material.Wood
			if kind=="Leaf" then local sa=Instance.new("SurfaceAppearance") sa.ColorMap=d.TextureID sa.AlphaMode=Enum.AlphaMode.Transparency sa.Parent=c c.TextureID="" c.DoubleSided=true c.Material=Enum.Material.Plastic end
			c.Parent=m n+=1
		end
	end
	src:Destroy()
end
for _,c in workspace.ArtStaging:GetChildren() do if c.Name:match("^%a+%d$") then c:Destroy() end end
-- что стоит на карте
local o={n}
local cnt={}
for _,m in workspace:GetDescendants() do if m:IsA("Model") and (m.Name=="Prop_PineTree" or m.Name=="Prop_AutumnTree" or m.Name=="Prop_DeadTree") then cnt[m.Name]=(cnt[m.Name] or 0)+1 if cnt[m.Name]==1 then local a={} for k,v in m:GetAttributes() do table.insert(a,k.."="..tostring(v)) end table.insert(o,m:GetFullName().." tags "..table.concat(m:GetTags(),",").." attr "..table.concat(a,",").." scale "..m:GetScale().." pivotY "..m:GetPivot().Y) for _,d in m:GetChildren() do table.insert(o,"  "..d.ClassName.." "..d.Name.." "..(d:IsA("BasePart") and tostring(d.Size).." col "..tostring(d.CanCollide) or "")) end end end end
return table.concat(o,"\n")
