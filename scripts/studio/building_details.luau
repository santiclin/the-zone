-- ART:building_details
-- Детали зданий поверх старых стен: листы кровли, окна с рамами, карнизы, пилястры, трубы, доски.
-- Всё лежит в папках ZoneDetails без столкновений и лучей, поэтому проходы, ИИ и укрытия не меняются. Повторный запуск пересобирает детали.
local lib=game.ServerStorage.ZoneWorldAssets.PropMeshes
local M=Enum.Material
local CEN={Sheet=Vector3.new(0,-.003,0),Transformer=Vector3.new(0,3.125,.11),WoodCrate=Vector3.new(-.0009,1.2154,.0002),WoodCrateIron=Vector3.new(0,1.17,0)}
for _,p in (if workspace:FindFirstChild("ArtStaging") and workspace.ArtStaging:FindFirstChild("P_Details") then workspace.ArtStaging.P_Details:GetDescendants() else {}) do if p:IsA("MeshPart") then local old=lib:FindFirstChild(p.Name) if old then old:Destroy() end local c=p:Clone() c:ClearAllChildren() c.PivotOffset=CFrame.identity c.CFrame=CFrame.new(CEN[p.Name]) c.Anchored=true c.CanTouch=false c.CollisionFidelity=Enum.CollisionFidelity.Box c.Parent=lib end end
lib.Transformer.Material=M.CorrodedMetal lib.Transformer.Color=Color3.fromRGB(116,122,112) lib.WoodCrate.Material=M.WoodPlanks lib.WoodCrate.Color=Color3.fromRGB(122,102,80) lib.WoodCrateIron.Material=M.CorrodedMetal lib.WoodCrateIron.Color=Color3.fromRGB(110,92,80)
local W=workspace.ZoneWorld
for _,f in W:GetDescendants() do if f.Name=="ZoneDetails" then f:Destroy() end end
local count=0
local function bare(p,cf,color,mat,parent) p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CFrame=cf p.Color=color p.Material=mat p.Parent=parent count+=1 return p end
local function bit(parent,cf,x,y,z,color,mat,shadow) local p=Instance.new("Part") p.Size=Vector3.new(x,y,z) p.TopSurface=0 p.BottomSurface=0 p.CastShadow=shadow==true return bare(p,cf,color,mat,parent) end
local WOOD=Color3.fromRGB(112,96,78) local PAINT=Color3.fromRGB(138,142,130) local DARK=Color3.fromRGB(20,24,26) local STEEL=Color3.fromRGB(104,92,82) local CONC=Color3.fromRGB(128,126,118)
-- окно: рама, переплёт, тёмное стекло с дырами или доски. cf: центр, -Z наружу, d: толщина стены
local function window(parent,cf,w,h,d,rng,metal)
	local mat=if metal then M.CorrodedMetal else M.Wood local c=if metal then STEEL else PAINT local t=.22
	for s=-1,1,2 do bit(parent,cf*CFrame.new(s*(w/2),0,0),t,h+t,d+.24,c,mat) bit(parent,cf*CFrame.new(0,s*(h/2),0),w+t,t,d+.24+(if s<0 then .3 else 0),c,mat) end
	local nx=if metal then math.max(2,math.floor(w/1.8)) else 2 local ny=if metal then math.max(2,math.floor(h/1.8)) else 2
	for i=1,nx-1 do bit(parent,cf*CFrame.new(-w/2+w*i/nx,0,0),.11,h,.16,c,mat) end
	for i=1,ny-1 do bit(parent,cf*CFrame.new(0,-h/2+h*(if ny==2 then .66 else i/ny),0),w,.11,.16,c,mat) end
	return nx,ny
end
local function panes(parent,cf,w,h,nx,ny,rng,see)
	for i=1,nx do for j=1,ny do local y0=if ny==2 then (if j==1 then 0 else .66) else (j-1)/ny local y1=if ny==2 then (if j==1 then .66 else 1) else j/ny
		if rng:NextNumber()<.62 then local p=bit(parent,cf*CFrame.new(-w/2+w*(i-.5)/nx,-h/2+h*(y0+y1)/2,0),w/nx-.08,h*(y1-y0)-.08,.05,Color3.fromRGB(96,108,104),M.Glass) p.Transparency=if see then .55 else .25 p.Reflectance=.06 end end end
end
local function boards(parent,cf,w,h,d,rng) for i=1,rng:NextInteger(2,4) do bit(parent,cf*CFrame.new(rng:NextNumber(-.2,.2),-h/2+h*(i-.3)/4,-(d/2+.2))*CFrame.Angles(0,0,rng:NextNumber(-.16,.16)),w+rng:NextNumber(.4,1.1),rng:NextNumber(.5,.8),.13,WOOD:Lerp(DARK,rng:NextNumber(0,.3)),M.WoodPlanks,true) end end
-- кровля: листы внахлёст по скату
local function roof(parent,p,rng)
	local s=p.Size local up=p.CFrame.UpVector.Y local alongZ if math.abs(p.CFrame.LookVector.Y)>.05 or math.abs(p.CFrame.RightVector.Y)>.05 then alongZ=math.abs(p.CFrame.LookVector.Y)>=math.abs(p.CFrame.RightVector.Y) else alongZ=s.Z<=s.X end
	local span,len=if alongZ then s.X else s.Z,if alongZ then s.Z else s.X
	local n=math.max(1,math.round(span/3)) local w=span/n
	for i=1,n do local m=lib.Sheet:Clone() m.Name="Sheet" m.Size=Vector3.new(w+.22,.42,len+rng:NextNumber(.15,.7)) m.CastShadow=false
		local u=-span/2+w*(i-.5) local base=p.CFrame*CFrame.new(if alongZ then u else 0,s.Y/2+.12+(i%2)*.05,if alongZ then 0 else u)*(if alongZ then CFrame.identity else CFrame.Angles(0,math.pi/2,0))
		bare(m,base*CFrame.new(0,0,rng:NextNumber(-.15,.15))*CFrame.Angles(rng:NextNumber(-.006,.006),rng:NextNumber(-.012,.012),rng:NextNumber(-.012,.012)),Color3.fromRGB(150,132,118):Lerp(if rng:NextNumber()<.5 then Color3.fromRGB(112,72,52) else Color3.fromRGB(132,138,136),rng:NextNumber(0,.7)),M.CorrodedMetal,parent) end
end
local function group(m) local f=Instance.new("Model") f.Name="ZoneDetails" f.Parent=m return f end
local buildings={} for _,m in W:GetDescendants() do if m:IsA("Model") and m.Name~="ZoneDetails" then for _,p in m:GetChildren() do if p:IsA("BasePart") and (p.Name:find("Wall") or p.Name:find("^Roof") or p.Name=="Win") then buildings[m]=true break end end end end
local names={}
for m in buildings do
	local cf,sz=m:GetBoundingBox() local center=cf.Position local rng=Random.new(math.floor(center.X*3+center.Z*7)) local f=group(m)
	local under=center.Y<-20 local parts=m:GetChildren()
	for _,p in parts do if p:IsA("BasePart") then local s=p.Size local n=p.Name
		-- кричащий красный кирпич приглушить
		if p.Material==M.Brick then local h,sat,v=p.Color:ToHSV() p.Color=Color3.fromHSV(.05,math.min(sat,.26),math.clamp(v,.5,.68)) end
		if n:find("Roof") and p.Material==M.CorrodedMetal and s.Y<1.6 and s.X*s.Z>40 and not under then roof(f,p,rng)
		elseif n:find("Roof") and p.Material==M.Concrete and s.X*s.Z>300 and not under then
			for e=-1,1,2 do bit(f,p.CFrame*CFrame.new(e*(s.X/2-.3),s.Y/2+.5,0),.7,1,s.Z,CONC,M.Concrete,true) bit(f,p.CFrame*CFrame.new(0,s.Y/2+.5,e*(s.Z/2-.3)),s.X,1,.7,CONC,M.Concrete,true) end
			for _=1,3 do local x,z=rng:NextNumber(-.35,.35)*s.X,rng:NextNumber(-.32,.32)*s.Z bit(f,p.CFrame*CFrame.new(x,s.Y/2+1.1,z),2.2,2.2,2.2,CONC,M.Brick,true) bit(f,p.CFrame*CFrame.new(x,s.Y/2+2.35,z),2.8,.2,2.8,STEEL,M.CorrodedMetal,true) end
		elseif n=="Win" then local alongX=s.X>s.Z local c=if alongX then p.CFrame else p.CFrame*CFrame.Angles(0,math.pi/2,0) local w,d=math.max(s.X,s.Z),math.min(s.X,s.Z)
			window(f,c,w,s.Y,d+.25,rng,false) if rng:NextNumber()<.22 then boards(f,c,w,s.Y,d,rng) end p.Color=Color3.fromRGB(40,48,50) p.Transparency=.12 p.Reflectance=.08
		elseif n:find("Wall") and s.Y>9 and math.min(s.X,s.Z)<=2.6 and not under and (p.Material==M.Concrete or p.Material==M.Brick) and not m.Name:find("Compound") and not m.Name:find("Tunnel") and not n:find("Yard") and not m.Name:find("PanelBlock") and not n:find("Top") and not m.Name:find("Bunker") then
			local L,T=math.max(s.X,s.Z),math.min(s.X,s.Z) local c=if s.X>=s.Z then p.CFrame else p.CFrame*CFrame.Angles(0,math.pi/2,0)
			if c.LookVector:Dot((p.Position-center)*Vector3.new(1,0,1))<0 then c*=CFrame.Angles(0,math.pi,0) end
			local out=-(T/2) -- наружу -Z
			bit(f,c*CFrame.new(0,-s.Y/2+.75,out-.12),L,1.5,.26,CONC,M.Concrete) bit(f,c*CFrame.new(0,s.Y/2-.35,out-.16),L,.5,.34,CONC,M.Concrete,true)
			local bays=math.max(1,math.round(L/9.5)) local b=L/bays
			for i=0,bays do local x=math.clamp(-L/2+b*i,-L/2+.45,L/2-.45) bit(f,c*CFrame.new(x,0,out-.14),.9,s.Y,.3,if p.Material==M.Brick then p.Color else CONC,p.Material,true) end
			if L>13 then local tall=s.Y>20 local h=if tall then 8 else 4.4 local y=if tall then s.Y*.12 else .9
				for i=1,bays do if rng:NextNumber()<.86 then local wcf=c*CFrame.new(-L/2+b*(i-.5),y,0) local w=math.min(b-2.6,if tall then 6 else 4.6)
					bit(f,wcf,w,h,T+.06,DARK,M.Slate) local face=wcf*CFrame.new(0,0,out-.06) local nx,ny=window(f,face,w,h,.1,rng,tall or m.Name:find("Barracks")~=nil) panes(f,face,w,h,nx,ny,rng,false)
					if rng:NextNumber()<.2 then boards(f,face,w,h,.1,rng) end
					local back=wcf*CFrame.new(0,0,T/2+.07)*CFrame.Angles(0,math.pi,0) window(f,back,w,h,.1,rng,tall or m.Name:find("Barracks")~=nil) panes(f,back,w,h,nx,ny,rng,false)
				end end end
			local pipe=Instance.new("Part") pipe.Shape=Enum.PartType.Cylinder pipe.Size=Vector3.new(s.Y-.6,.42,.42) bare(pipe,c*CFrame.new(L/2-1.5,.3,out-.5)*CFrame.Angles(0,0,math.pi/2),STEEL,M.CorrodedMetal,f)
		end end end
	-- деревенские дома: проёмы между простенками, стропила под скатами
	for _,k in {"1","-1"} do local a,b,lo,hi=m:FindFirstChild("WallS_F"..k),m:FindFirstChild("WallS_B"..k),m:FindFirstChild("WallS_Bot"..k),m:FindFirstChild("WallS_Top"..k)
		if a and b and lo and hi then local mid=(a.Position+b.Position)/2 local gap=(a.Position-b.Position).Magnitude-(a.Size.Z+b.Size.Z)/2 local y0,y1=lo.Position.Y+lo.Size.Y/2,hi.Position.Y-hi.Size.Y/2 local h=y1-y0
			if gap>1 and h>1 then local c=CFrame.new(mid.X,(y0+y1)/2,mid.Z)*lo.CFrame.Rotation*CFrame.Angles(0,math.pi/2,0) local nx,ny=window(f,c,gap-.2,h-.2,1,rng,false) panes(f,c,gap-.2,h-.2,nx,ny,rng,true) end end end
	for _,n in {"RoofSlopeF","RoofSlopeB","RoofSlopeF_Broken"} do local r=m:FindFirstChild(n) if r and r:IsA("BasePart") then local s=r.Size local k=math.floor(s.X/2.6) for i=0,k do bit(f,r.CFrame*CFrame.new(-s.X/2+s.X*i/k,-s.Y/2-.2,0),.28,.42,s.Z+.5,WOOD,M.Wood) end end end
	-- обшивка углов
	local fl=m:FindFirstChild("WallF_L") local bt=m:FindFirstChild("WallB_Bot") if fl and bt and m:FindFirstChild("Foundation") then local fo=m.Foundation for sx=-1,1,2 do for szz=-1,1,2 do bit(f,CFrame.new(fo.Position.X,fl.Position.Y,fo.Position.Z)*fo.CFrame.Rotation*CFrame.new(sx*(fo.Size.X/2-.55),0,szz*(fo.Size.Z/2-.55)),.55,fl.Size.Y,.55,WOOD,M.Wood,true) end end end
	if #f:GetChildren()==0 then f:Destroy() else table.insert(names,m.Name.." "..#f:GetChildren()) end
	task.wait()
end
-- дощатые ящики и трансформаторы
local nC=0
for _,m in W:GetDescendants() do if m:IsA("Model") and m.Name:match("^Loot_") and m:FindFirstChild("Box") and m:FindFirstChild("StrapL") then local box=m.Box local low=box.Position.Y-box.Size.Y/2 for _,d in m:GetChildren() do if d:IsA("BasePart") and d.Name~="_GroundPivot" then d:Destroy() end end
	for _,n in {"WoodCrate","WoodCrateIron"} do local c=lib[n]:Clone() c.Name=if n=="WoodCrate" then "Skin" else "SkinIron" c.CanCollide=n=="WoodCrate" c.CFrame=CFrame.new(box.Position.X,low,box.Position.Z)*box.CFrame.Rotation*CFrame.new(CEN[n]) c.Parent=m end nC+=1 end end
for i=0,2 do local t=W:FindFirstChild("Transformer_"..i,true) if t and t:IsA("BasePart") and not t:FindFirstChild("Skin") then local s=lib.Transformer:Clone() s.Name="Skin" s.Size*=1.32 s.CanCollide=false s.CanQuery=false s.CFrame=t.CFrame*CFrame.new(0,-t.Size.Y/2+s.Size.Y/2,0) t.Transparency=1 s.Parent=t end end
return count.." details, crates "..nC.."\n"..table.concat(names,"\n")
