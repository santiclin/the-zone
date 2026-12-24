-- ART:fences
-- Заборы и тоннели: вместо окон плиты, столбы, козырёк и колючая проволока. Без столкновений.
local W=workspace.ZoneWorld local M=Enum.Material local count=0
local CONC=Color3.fromRGB(128,126,118) local STEEL=Color3.fromRGB(92,80,72)
local function bit(f,cf,x,y,z,c,mat,sh) local p=Instance.new("Part") p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=sh==true p.Size=Vector3.new(x,y,z) p.CFrame=cf p.Color=c p.Material=mat p.Parent=f count+=1 return p end
for _,n in {"MilitaryCompoundWalls","Crossroads_Compound","Wild_ThermalTunnel","Railway_ArcTunnel"} do local m=W:FindFirstChild(n,true)
	local old=m:FindFirstChild("ZoneDetails") if old then old:Destroy() end
	local f=Instance.new("Model") f.Name="ZoneDetails" f.Parent=m
	local center=m:GetBoundingBox().Position local fence=n:find("Compound")~=nil
	for _,p in m:GetChildren() do if p:IsA("BasePart") and p.Size.Y>9 and (p.Name:find("Wall") or p.Name:find("^GateS_[LR]")) then
		local s=p.Size local L,T=math.max(s.X,s.Z),math.min(s.X,s.Z) local c=if s.X>=s.Z then p.CFrame else p.CFrame*CFrame.Angles(0,math.pi/2,0)
		if c.LookVector:Dot((p.Position-center)*Vector3.new(1,0,1))<0 then c*=CFrame.Angles(0,math.pi,0) end
		local k=math.max(1,math.round(L/10)) local b=L/k local rng=Random.new(math.floor(p.Position.X+p.Position.Z*3))
		bit(f,c*CFrame.new(0,-s.Y/2+.6,0),L,1.2,T+.5,CONC,M.Concrete)
		for i=0,k do local x=math.clamp(-L/2+b*i,-L/2+.5,L/2-.5) bit(f,c*CFrame.new(x,0,0),1,s.Y+(if fence then .5 else 0),T+.6,CONC,M.Concrete,true) end
		if fence then
			bit(f,c*CFrame.new(0,s.Y/2+.12,0),L,.3,T+.5,CONC,M.Concrete,true)
			for i=0,k do bit(f,c*CFrame.new(-L/2+b*i,s.Y/2+1.1,-.35)*CFrame.Angles(.45,0,0),.14,2.1,.14,STEEL,M.CorrodedMetal,true) end
			for w=1,3 do for i=0,k-1 do local y=s.Y/2+.45+w*.48 local z=-.02-w*.24 bit(f,c*CFrame.new(-L/2+b*(i+.5),y-rng:NextNumber(0,.12),z)*CFrame.Angles(0,0,rng:NextNumber(-.012,.012)),b,.05,.05,STEEL,M.CorrodedMetal) end end
			-- рамка плиты
			for i=0,k-1 do for sgn=-1,1,2 do bit(f,c*CFrame.new(-L/2+b*(i+.5),.3,sgn*(T/2+.05)),b-2.6,s.Y-4.4,.12,CONC:Lerp(p.Color,.5),M.Concrete) end end
		end
	end end task.wait()
end
return count.." fence parts"
