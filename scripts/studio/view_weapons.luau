-- ART:view_weapons
-- Сборка сеток оружия и рук в ReplicatedStorage.Zone.WorldAssets.ViewWeapons.
-- Имя детали: группа движения (body, bolt, mag, barrel). CFrame детали: место относительно начала координат оружия.
local WA=game.ReplicatedStorage.Zone.WorldAssets
local out=WA:FindFirstChild("ViewWeapons") if out then out:Destroy() end
out=Instance.new("Folder") out.Name="ViewWeapons" out.Parent=WA
local S=workspace.ArtStaging
local function clean(p) p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.CollisionFidelity=Enum.CollisionFidelity.Box p.RenderFidelity=Enum.RenderFidelity.Precise for _,c in p:GetChildren() do if not c:IsA("SurfaceAppearance") then c:Destroy() end end end
-- id = {модель, масштаб, сдвиг, наклон, соответствие имён группам, оттенок}
local G={
	rifle_kvr={S:FindFirstChild("T_Rifle",true),1.243,Vector3.new(0,-.477,-.525),0,{magazine="mag",bolt="bolt"},Color3.fromRGB(215,210,200)},
	pistol_vektor={workspace.G_Pistol,.475,Vector3.new(0,-.215,.024),0,{slide="bolt",magazine="mag"},Color3.fromRGB(190,190,186)},
	smg_kestrel={workspace.G_SMG,.8,Vector3.new(0,-.314,-.1),0,{magazine="mag",charging="bolt"},Color3.fromRGB(190,190,186)},
	dmr_lance={workspace.G_DMR,1.85,Vector3.new(0,-.36,-.85),-7.4,{magazine="mag",bolt="bolt"},Color3.fromRGB(190,184,174)},
	knife_field={workspace.G_Knife,.46,Vector3.new(0,-.045,-.2),-39,{},Color3.fromRGB(190,186,180)},
}
local o={}
for id,g in G do
	local src,k,off,deg,names,tint=table.unpack(g)
	local pv=src:GetPivot()
	local f=Instance.new("Folder") f.Name=id
	for _,p in src:GetDescendants() do if p:IsA("MeshPart") then
		local rel=pv:ToObjectSpace(p.CFrame)
		local c=p:Clone() local grp="body" for n,v in names do if p.Name:lower():find(n,1,true) then grp=v end end
		c.Name=grp clean(c) c.Size=p.Size*k
		c.CFrame=CFrame.new(off)*CFrame.Angles(math.rad(deg),0,0)*(CFrame.new(rel.Position*k)*rel.Rotation)
		for _,sa in c:GetChildren() do sa.Color=tint end
		c.Parent=f
	end end
	f.Parent=out table.insert(o,id.." "..#f:GetChildren())
end
-- двустволка и руки: материалы Studio; сетки из GLB приходят развёрнутыми на 180°
local C={Barrel_Steel=Vector3.new(0,.0305,-.82),Barrel_Wood=Vector3.new(0,-.051,-.565),Body_Rubber=Vector3.new(0,-.232,1.225),Body_Steel=Vector3.new(0,-.0543,.0775),Body_Wood=Vector3.new(0,-.1831,.73),Mag_Shells=Vector3.new(0,.05,-.07),
HandL=Vector3.new(-.0769,-.0152,-.018),HandR=Vector3.new(.0154,.018,.0494),SleeveL=Vector3.new(-.5555,-.4604,.4925),SleeveR=Vector3.new(.33,-.3512,.7724)}
local LOOK={Steel={Color3.fromRGB(92,94,96),"Metal"},Wood={Color3.fromRGB(112,72,48),"Wood"},Rubber={Color3.fromRGB(40,38,36),"Leather"},Shells={Color3.fromRGB(128,44,36),"Plastic"}}
local f=Instance.new("Folder") f.Name="shotgun_hound"
for _,p in S.P_Shotgun:GetDescendants() do if p:IsA("MeshPart") then local grp,look=p.Name:match("(%a+)_(%a+)") local c=p:Clone() c.Name=grp:lower() clean(c) c.CFrame=CFrame.new(C[p.Name])*CFrame.Angles(0,math.pi,0) c.Color=LOOK[look][1] c.Material=Enum.Material[LOOK[look][2]] c.Parent=f end end
f.Parent=out
-- мелкая фактура перчаток и рукавов: руки рядом с камерой, обычный масштаб даёт «чешую»
local MS=game:GetService("MaterialService")
for name,v in {ZoneGlove={"ZoneLeather",1.1},ZoneSleeve={"ZoneFabric",1.1}} do local old=MS:FindFirstChild(name) if old then old:Destroy() end local base=MS:FindFirstChild(v[1]) if base then local c=base:Clone() c.Name=name c.StudsPerTile=v[2] c.Parent=MS end end
local h=Instance.new("Folder") h.Name="Hands"
for _,p in S.P_Hands:GetDescendants() do if p:IsA("MeshPart") then local c=p:Clone() clean(c) c.CFrame=CFrame.new(C[p.Name])*CFrame.Angles(0,math.pi,0) c.MaterialVariant=if p.Name:find("Hand") then "ZoneGlove" else "ZoneSleeve" if p.Name:find("Hand") then c.Color=Color3.fromRGB(66,56,46) c.Material=Enum.Material.Leather else c.Color=Color3.fromRGB(104,102,74) c.Material=Enum.Material.Fabric end c.Parent=h end end
h.Parent=out
-- трава для клиента
local gr=WA:FindFirstChild("Grass") if gr then gr:Destroy() end
gr=Instance.new("Folder") gr.Name="Grass" for _,n in {"Tuft1","Tuft2"} do local c=game.ServerStorage.ZoneWorldAssets.Vegetation[n].Leaf:Clone() c.Name=n c.Parent=gr end gr.Parent=WA
-- стенд: боковой вид с сеткой
local old=S:FindFirstChild("Bench") if old then old:Destroy() end
local b=Instance.new("Model") b.Name="Bench" local i=0
for _,id in {"rifle_kvr","pistol_vektor","smg_kestrel","dmr_lance","knife_field","shotgun_hound"} do local base=CFrame.new(-44+(i%3)*4.6,308-math.floor(i/3)*2.4,-6)*CFrame.Angles(0,math.pi/2,0) for _,p in out[id]:GetChildren() do local c=p:Clone() c.CFrame=base*p.CFrame c.Parent=b end local d=Instance.new("Part") d.Shape=Enum.PartType.Ball d.Size=Vector3.one*.06 d.Color=Color3.new(1,0,0) d.Material=Enum.Material.Neon d.Anchored=true d.CFrame=base*CFrame.new(.4,0,0) d.Parent=b i+=1 end
b.Parent=S
return table.concat(o,"\n")
