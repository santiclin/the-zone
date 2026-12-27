-- ART:install_characters
-- Новые персонажи: люди (риг R15 с шарнирами) и четвероногие (кости). Прежние имена, корни и теги остаются.
local T={}
local assets=game.ServerStorage.ZoneWorldAssets
local function put(folder,name,m)
	local old=folder:FindFirstChild(name) if old then for k,v in old:GetAttributes() do if m:GetAttribute(k)==nil then m:SetAttribute(k,v) end end old:Destroy() end
	m.Name=name m.Parent=folder
end
local function info(m) return m.Name.." ext "..tostring(m:GetExtentsSize()).." root "..tostring(m.HumanoidRootPart.Size) end
-- человек: height в studs, gait из ActorAnimator
function T.person(source,folderName,name,height,gait,tint)
	local m=workspace[source]:Clone() m:ScaleTo(1) m:ScaleTo(height/m:GetExtentsSize().Y)
	local h=m:FindFirstChildOfClass("Humanoid") h.AutomaticScalingEnabled=false h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None h.DisplayName=""
	for _,d in m:GetDescendants() do if d:IsA("ValueBase") or d:IsA("WrapTarget") or d:IsA("HumanoidRigDescription") or d:IsA("LuaSourceContainer") or d:IsA("Folder") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored=false elseif d:IsA("SurfaceAppearance") and tint then d.Color=tint end end
	m:SetAttribute("Gait",gait) m.PrimaryPart=m.HumanoidRootPart
	put(assets[folderName],name,m)
	return info(m).." hip "..h.HipHeight
end
-- четвероногий: length вдоль тела вместе с хвостом
function T.beast(source,name,length,tint)
	local old=assets.MutantModels[name]
	local mesh=workspace[source]:FindFirstChildWhichIsA("MeshPart",true):Clone() mesh.PivotOffset=CFrame.identity
	local bones={} for _,b in mesh:GetDescendants() do if b:IsA("Bone") then table.insert(bones,b) elseif b:IsA("SurfaceAppearance") and tint then b.Color=tint end end
	local tmp=Instance.new("Model") mesh.Parent=tmp tmp.PrimaryPart=mesh tmp.Parent=workspace
	local function P(b) return b.WorldPosition end
	local low,high=math.huge,-math.huge for _,b in bones do low=math.min(low,P(b).Y) high=math.max(high,P(b).Y) end
	local legs={} -- кончики лап: конечные кости у земли
	for _,f in bones do if not f:FindFirstChildWhichIsA("Bone") and P(f).Y<low+(high-low)*.14 then
		local chain={f} local b=f
		while b.Parent:IsA("Bone") and P(b.Parent).Y<low+(high-low)*.86 and #chain<5 do b=b.Parent table.insert(chain,b) local n=0 for _,c in b.Parent:GetChildren() do if c:IsA("Bone") then n+=1 end end if n>1 then break end end
		table.insert(legs,chain) end end
	local root=mesh:FindFirstChildWhichIsA("Bone",true)
	local mid=Vector3.zero for _,l in legs do mid+=P(l[#l]) end mid/=math.max(1,#legs)
	-- голова: самая далёкая от крестца кость выше ног
	local head,dist=nil,0 for _,b in bones do local d=(P(b)-P(root))*Vector3.new(1,0,1) if d.Magnitude>dist and P(b).Y>low+(high-low)*.45 then head,dist=b,d.Magnitude end end
	local f=((P(head)-P(root))*Vector3.new(1,0,1)).Unit
	local a,z,y0=math.huge,-math.huge,math.huge
	local em=game:GetService("AssetService"):CreateEditableMeshAsync(mesh.MeshContent) local ks=mesh.Size/mesh.MeshSize
	for _,v in em:GetVertices() do local w=mesh.CFrame:PointToWorldSpace(em:GetPosition(v)*ks) a=math.min(a,w:Dot(f)) z=math.max(z,w:Dot(f)) y0=math.min(y0,w.Y) end em:Destroy()
	local k=length/(z-a)
	mesh.CFrame=CFrame.lookAt(Vector3.zero,f):Inverse()*CFrame.new(-mid.X,-y0,-mid.Z)*mesh.CFrame
	local cf=mesh.CFrame tmp:ScaleTo(k) mesh.CFrame=CFrame.new(cf.Position*k)*cf.Rotation
	local m=Instance.new("Model") local r=old.HumanoidRootPart:Clone() r:ClearAllChildren() r.Transparency=1 r.CFrame=CFrame.new(0,r.Size.Y/2,0) r.Anchored=false r.Parent=m
	old:FindFirstChildOfClass("Humanoid"):Clone().Parent=m
	mesh.Name="Body" mesh.Anchored=false mesh.CanCollide=false mesh.Massless=true mesh.Parent=m tmp:Destroy()
	local w=Instance.new("WeldConstraint") w.Part0=r w.Part1=mesh w.Parent=mesh
	local function mark(b,role,phase,swing,axis) b:SetAttribute("GaitRole",role) b:SetAttribute("GaitPhase",phase) b:SetAttribute("GaitSwing",swing) b:SetAttribute("GaitAxis",b.WorldCFrame:VectorToObjectSpace(axis)) end
	local neck=head for _=1,2 do if neck.Parent:IsA("Bone") then neck=neck.Parent end end mark(neck,"Bite",0,.3,Vector3.xAxis)
	local tails=0
	for _,b in bones do if not b:FindFirstChildWhichIsA("Bone") and b~=head and P(b).Z>P(root).Z+.05 and P(b).Y>low*k+r.Size.Y*.35 then local t=b local n=0 while t.Parent:IsA("Bone") and t~=root and n<4 and P(t).Z>P(root).Z+.05 do n+=1 tails+=1 mark(t,"Tail",-n*.5,.14,Vector3.yAxis) t=t.Parent end end end
	for _,l in legs do -- рысь: ноги накрест
		local top=l[#l] local p=P(top) local front=p.Z<0 local ph=if front==(p.X>0) then 0 else math.pi
		mark(top,"Leg",ph,.55,Vector3.xAxis)
		if l[#l-1] then mark(l[#l-1],"Leg",ph+(if front then -1.3 else 1.3),.42,Vector3.xAxis) end
		if l[#l-2] then mark(l[#l-2],"Leg",ph+1.9,.3,Vector3.xAxis) end
	end
	m:SetAttribute("Gait","Beast") m.PrimaryPart=r put(assets.MutantModels,name,m)
	return info(m).." legs "..#legs.." chain "..(legs[1] and #legs[1] or 0).." tail "..tails.." scale "..k
end
-- посмотреть на стенде
function T.view(folderName,name,x,z)
	local old=workspace:FindFirstChild("View_"..name) if old then old:Destroy() end
	local c=assets[folderName][name]:Clone() c.Name="View_"..name local r=c.HumanoidRootPart r.Anchored=true local h=c:FindFirstChildOfClass("Humanoid")
	c:PivotTo(CFrame.new(x,300+r.Size.Y/2+h.HipHeight,z)*CFrame.Angles(0,math.pi,0)) c.Parent=workspace
end
-- Что из чего ставилось (исходники: сгенерированные риги в Workspace, после установки удалены):
-- T.person("Sidor B", "NPCModels", "Trader_Yakov", 5.4, "Calm")
-- T.person("A Scientist", "NPCModels", "Researcher_Scientist", 5.4, "Calm")
-- T.person("A Nika", "NPCModels", "Drifter_Medic", 5.2, "Calm")
-- T.person("Drifter Skipper", "NPCModels", "Drifter_Skipper", 5.4, "Calm")
-- T.person("Camp Wolf", "NPCModels", "Drifter_Wolf", 5.45, "Calm")
-- T.person("Camp Runner", "NPCModels", "Drifter_Runner", 5.3, "Calm")
-- T.person("A Crawler", "MutantModels", "Crawler", 5.1, "Hunter")
-- T.beast("G_Tusker_autosetup", "Tusker", 5.4), T.beast("G_Gnawer_autosetup", "Gnawer", 3.2, Color3.fromRGB(176, 150, 130))
return T
