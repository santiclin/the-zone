-- ART:vegetation_prefabs
-- Заготовки растений из импортированных моделей (scripts/blender/vegetation.py). C: центр сетки относительно корня ствола.
local C={
["Birch1_Leaf"]=Vector3.new(0.7954,16.8428,-1.1961),["Birch1_Wood"]=Vector3.new(0.6369,12.6299,-0.8180),["Birch2_Leaf"]=Vector3.new(3.6426,14.3654,1.1944),["Birch2_Wood"]=Vector3.new(3.3428,10.6544,1.5313),["Birch3_Leaf"]=Vector3.new(1.8828,18.7863,-1.1745),["Birch3_Wood"]=Vector3.new(1.9472,13.7060,-1.5352),
["Bush1_Leaf"]=Vector3.new(-0.4084,2.3436,-0.2549),["Bush1_Wood"]=Vector3.new(-0.3842,1.4761,0.1639),["Bush2_Leaf"]=Vector3.new(0.0735,1.7508,0.5471),["Bush2_Wood"]=Vector3.new(0.4499,0.9461,0.4193),["Tuft1_Leaf"]=Vector3.new(-0.2418,1.0893,-0.3516),["Tuft2_Leaf"]=Vector3.new(0.1133,1.4208,-0.2261),
["Dead1_Wood"]=Vector3.new(-3.0000,8.9903,-0.6524),["Dead2_Wood"]=Vector3.new(-1.3522,7.5456,-1.8490),["Dead3_Wood"]=Vector3.new(-1.7906,10.9091,-0.0466),
["Pine1_Leaf"]=Vector3.new(-0.9484,21.0441,-0.2019),["Pine1_Wood"]=Vector3.new(-0.5709,14.5126,-0.5185),["Pine2_Leaf"]=Vector3.new(-0.7809,16.4884,-0.2945),["Pine2_Wood"]=Vector3.new(-0.5273,11.8079,-0.6586),["Pine3_Leaf"]=Vector3.new(-2.4122,26.5432,-2.2521),["Pine3_Wood"]=Vector3.new(-2.3985,16.4553,-2.4669)}
local SS=game.ServerStorage.ZoneWorldAssets
local f=SS:FindFirstChild("Vegetation") if f then f:Destroy() end
f=Instance.new("Folder") f.Name="Vegetation" f.Parent=SS
local COLLIDE={Pine=1.7,Birch=1.2,Dead=1.3}
local made={}
for _,g in {"V_Pine","V_Birch","V_Dead","V_Brush"} do
	for _,d in workspace.ArtStaging[g]:GetDescendants() do
		if d:IsA("MeshPart") and C[d.Name] then
			local tree,kind=d.Name:match("^(%w+)_(%a+)$")
			local m=made[tree]
			if not m then
				m=Instance.new("Model") m.Name=tree
				local p=Instance.new("Part") p.Name="_GroundPivot" p.Size=Vector3.new(.5,.2,.5) p.Transparency=1 p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CFrame=CFrame.identity p.Parent=m
				m.PrimaryPart=p
				local w=COLLIDE[tree:match("%a+")]
				if w then local t=Instance.new("Part") t.Name="Trunk" t.Shape=Enum.PartType.Cylinder t.Size=Vector3.new(18,w,w) t.CFrame=CFrame.new(0,7.5,0)*CFrame.Angles(0,0,math.pi/2) t.Transparency=1 t.Anchored=true t.CanTouch=false t.CastShadow=false t.Material=Enum.Material.Wood t.Parent=m end
				m.Parent=f made[tree]=m
			end
			local c=d:Clone()
			c.Name=kind c.Anchored=true c.CanCollide=false c.CanTouch=false c.CanQuery=false c.Material=Enum.Material.Wood
			c.CollisionFidelity=Enum.CollisionFidelity.Box c.RenderFidelity=Enum.RenderFidelity.Automatic
			c.CFrame=CFrame.new(C[d.Name])
			if kind=="Leaf" then
				local tex=d.TextureID local sa=Instance.new("SurfaceAppearance") sa.ColorMap=tex sa.AlphaMode=Enum.AlphaMode.Transparency sa.Parent=c c.TextureID="" c.DoubleSided=true c.Material=Enum.Material.Plastic
			end
			c.Parent=m
		end
	end
end
-- ряд для осмотра
local x=-90 for _,n in {"Pine1","Pine2","Pine3","Birch1","Birch2","Birch3","Dead1","Dead2","Dead3","Bush1","Bush2","Tuft1","Tuft2"} do local c=f[n]:Clone() c:PivotTo(CFrame.new(-42+x*.42,300,75)) c.Parent=workspace.ArtStaging x+=(n:find("Bush") or n:find("Tuft")) and 16 or 26 end
for _,n in {"V_Pine","V_Birch","V_Dead","V_Brush","StageTreePack","StageMatPack"} do local q=workspace.ArtStaging:FindFirstChild(n) if q then q:Destroy() end end
local fl=workspace.ArtStaging.Floor fl.Size=Vector3.new(400,1,400)
return #f:GetChildren()
