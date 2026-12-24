-- ART:plant_vegetation
-- Замена прежних деревьев на карте и подлесок вокруг них. Повторный запуск безопасен.
-- Ствол-коллайдер, опорная точка, поворот и масштаб каждого дерева сохраняются.
local lib=game.ServerStorage.ZoneWorldAssets.Vegetation
local KIND={Prop_PineTree={"Pine1","Pine2","Pine3"},Prop_AutumnTree={"Birch1","Birch2","Birch3"},Prop_DeadTree={"Dead1","Dead2","Dead3"}}
local WIDTH={Prop_PineTree=1.5,Prop_AutumnTree=1.05,Prop_DeadTree=1.1}
local rng=Random.new(4107)
local regions=workspace.ZoneWorld
local trees={}
for _,m in regions:GetDescendants() do if m:IsA("Model") and KIND[m.Name] then table.insert(trees,m) end end
table.sort(trees,function(a,b) local p,q=a:GetPivot().Position,b:GetPivot().Position return if p.X==q.X then p.Z<q.Z else p.X<q.X end)
local swapped=0
for i,m in trees do
	local pivot,scale=m:GetPivot(),m:GetScale()
	for _,d in m:GetChildren() do if d.Name~="Trunk" and d.Name~="_GroundPivot" then d:Destroy() end end
	local trunk=m:FindFirstChild("Trunk")
	if trunk then trunk.Transparency=1 trunk.CastShadow=false trunk.CanCollide=true local w=WIDTH[m.Name]*scale trunk.Size=Vector3.new(trunk.Size.X,w,w) end
	local list=KIND[m.Name]
	local v=lib[list[rng:NextInteger(1,#list)]]:Clone()
	v:ScaleTo(scale*rng:NextNumber(.88,1.1))
	v:PivotTo(pivot*CFrame.Angles(0,rng:NextNumber()*6.28,0))
	for _,k in {"Wood","Leaf"} do local p=v:FindFirstChild(k) if p then p.Parent=m end end
	v:Destroy() swapped+=1
	if i%60==0 then task.wait() end
end
-- подлесок
local under=regions:FindFirstChild("Undergrowth") if under then under:Destroy() end
under=Instance.new("Folder") under.Name="Undergrowth" under.Parent=regions
local params=RaycastParams.new() params.FilterType=Enum.RaycastFilterType.Exclude params.FilterDescendantsInstances={workspace.ArtStaging}
local OK={[Enum.Material.Grass]=true,[Enum.Material.LeafyGrass]=true,[Enum.Material.Ground]=true,[Enum.Material.Mud]=true}
local count={Bush=0,Tuft=0}
local function put(name,at,scale)
	local hit=workspace:Raycast(Vector3.new(at.X,at.Y+14,at.Z),Vector3.new(0,-40,0),params)
	if not hit or hit.Instance~=workspace.Terrain or not OK[hit.Material] or hit.Normal.Y<.86 then return end
	local c=lib[name]:Clone() c:ScaleTo(scale)
	c:PivotTo(CFrame.new(hit.Position)*CFrame.Angles(0,rng:NextNumber()*6.28,0))
	for _,p in c:GetChildren() do if p.Name=="_GroundPivot" then p:Destroy() elseif p:IsA("BasePart") and name:find("Tuft") then p.CastShadow=false end end
	c.Parent=under count[name:match("%a+")]+=1
end
for i,m in trees do
	local p=m:GetPivot().Position
	if rng:NextNumber()<.75 then local a=rng:NextNumber()*6.28 local r=rng:NextNumber(3,13) put(rng:NextNumber()<.5 and "Bush1" or "Bush2",p+Vector3.new(math.cos(a)*r,0,math.sin(a)*r),rng:NextNumber(.75,1.35)) end
	for _=1,3 do local a=rng:NextNumber()*6.28 local r=rng:NextNumber(2,20) put(rng:NextNumber()<.5 and "Tuft1" or "Tuft2",p+Vector3.new(math.cos(a)*r,0,math.sin(a)*r),rng:NextNumber(.7,1.3)) end
	if i%40==0 then task.wait() end
end
return swapped,count.Bush,count.Tuft
