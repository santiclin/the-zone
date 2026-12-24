-- ART:replace_props
-- Реквизит карты: старые кубики заменяются сетками. Теги, атрибуты, _GroundPivot и имена объектов остаются.
-- Шаблоны сеток хранятся в ServerStorage.ZoneWorldAssets.PropMeshes.
local SA=game.ServerStorage.ZoneWorldAssets
local out={}
local lib=SA:FindFirstChild("PropMeshes") or Instance.new("Folder") lib.Name="PropMeshes" lib.Parent=SA
local function template(name,source,length,fid,tint)
	local src=workspace:FindFirstChild(source) if not src then return end
	local old=lib:FindFirstChild(name) if old then old:Destroy() end
	local p=src:FindFirstChildWhichIsA("MeshPart",true):Clone() p.Name=name
	for _,c in p:GetChildren() do if c:IsA("SurfaceAppearance") then if tint then c.Color=tint end else c:Destroy() end end
	p.PivotOffset=CFrame.identity p.CFrame=CFrame.identity p.Anchored=true p.CanTouch=false
	local s=p.Size local long=if s.Z>=s.X then s.Z else s.X p.Size=s*(length/long)
	p.CollisionFidelity=fid p:SetAttribute("Turn",if s.Z>=s.X then 0 else 90) p.Parent=lib
	table.insert(out,name.." "..tostring(p.Size))
end
local CF=Enum.CollisionFidelity
template("Car","G_Car",13.2,CF.PreciseConvexDecomposition)
template("Truck","G_Truck",24,CF.PreciseConvexDecomposition)
template("APC","G_BTR",24.5,CF.PreciseConvexDecomposition,Color3.fromRGB(116,102,90))
template("Helicopter","G_Heli",46,CF.PreciseConvexDecomposition)
template("Barrel","G_Barrel",2.15,CF.Hull,Color3.fromRGB(140,120,104))
template("ArmyCrate","G_Crate",3.7,CF.Box,Color3.fromRGB(140,130,112))
template("Backpack","G_Backpack",1.7,CF.Hull,Color3.fromRGB(165,146,124))
-- поставить сетку: низ на высоте y, поворот yaw, наклон
local function put(name,model,at,yaw,extra)
	local p=lib[name]:Clone() p.Name="Skin"
	p.CFrame=CFrame.new(at)*CFrame.Angles(0,yaw+math.rad(p:GetAttribute("Turn")),0)*(extra or CFrame.identity) p.Parent=model return p
end
local W=workspace.ZoneWorld
local function strip(m,keep) for _,d in m:GetChildren() do if d:IsA("BasePart") and not keep[d.Name] then d:Destroy() end end end
local n=0
local function frame(m) local cf,sz=m:GetBoundingBox() local _,yaw=cf:ToOrientation() return cf,sz,yaw,cf.Y-sz.Y/2 end
local list={} for _,m in W:GetDescendants() do if m:IsA("Model") then table.insert(list,m) end end
for _,m in list do if m.Parent and not m:FindFirstChild("Skin") then
	local cf,sz,yaw,low=frame(m) local name=m.Name local rng=Random.new(math.floor(cf.X*7+cf.Z*13))
	local kind=nil
	if name:match("^Barrel_%d") then kind="Barrel" elseif name:match("^BTR_Liq") then kind="APC"
	elseif name:match("^Wreck_Ural") or (name:match("^ScrapVehicle") and sz.Z>20) then kind="Truck"
	elseif name:match("^Wreck_") or name:match("^ScrapVehicle") then kind="Car" end
	if kind then
		strip(m,{_GroundPivot=true})
		local t=lib[kind] local tilt=if kind=="Barrel" then CFrame.Angles(0,rng:NextNumber()*6,0) else CFrame.Angles(math.rad(rng:NextNumber(-1.5,1.5)),0,math.rad(rng:NextNumber(-3,3)))
		put(kind,m,Vector3.new(cf.X,low+t.Size.Y/2-(if kind=="Barrel" then .06 else .35),cf.Z),yaw+(if kind=="Barrel" then 0 else 0),tilt) n+=1
	elseif name:match("^Loot_") then
		if m:FindFirstChild("LatchL") or m:FindFirstChild("Lid") then
			strip(m,{_GroundPivot=true}) put("ArmyCrate",m,Vector3.new(cf.X,low+lib.ArmyCrate.Size.Y/2-.04,cf.Z),yaw) n+=1
		elseif m:FindFirstChild("Pack") then
			strip(m,{_GroundPivot=true}) put("Backpack",m,Vector3.new(cf.X,low+lib.Backpack.Size.Y/2-.08,cf.Z),yaw,CFrame.Angles(math.rad(-9),0,math.rad(5))) n+=1
		end
	elseif name=="Wild_CrashedMi24" then
		local smoke=m:FindFirstChild("SmokeCore") strip(m,{SmokeCore=true}) if smoke then smoke.Transparency=1 smoke.CanCollide=false end
		put("Helicopter",m,Vector3.new(cf.X,low+lib.Helicopter.Size.Y/2-3.2,cf.Z),yaw,CFrame.Angles(math.rad(-7),0,math.rad(15))) n+=1
	elseif name=="WreckedMi8_Helicopter" then
		local pad=m.Helipad strip(m,{Helipad=true}) put("Helicopter",m,Vector3.new(pad.Position.X,pad.Position.Y+pad.Size.Y/2+lib.Helicopter.Size.Y/2-.5,pad.Position.Z),yaw+.5,CFrame.Angles(0,0,math.rad(4))) n+=1
	end
end end
return n.."\n"..table.concat(out,"\n")
