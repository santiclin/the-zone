-- ART:campfires
-- Костры: камни, обгоревшие поленья и зола из Blender, пламя из частиц вместо стандартного Fire.
-- После запуска выполнить own_textures.luau: он включает пламени раскадровку 8×8.
local SA=game.ServerStorage.ZoneWorldAssets
local lib=SA.PropMeshes
local C={FireAsh=Vector3.new(0,.0538,0),FireLogs=Vector3.new(-.0558,.5173,-.0765),FireStones=Vector3.new(-.0809,.0809,-.0571)}
local LOOK={FireStones={Color3.fromRGB(116,112,104),Enum.Material.Rock},FireLogs={Color3.fromRGB(58,46,38),Enum.Material.Wood},FireAsh={Color3.fromRGB(74,70,66),Enum.Material.Ground}}
local set=lib:FindFirstChild("Campfire") if set then set:Destroy() end
set=Instance.new("Model") set.Name="Campfire"
for _,p in workspace.ArtStaging.P_Fire:GetDescendants() do if p:IsA("MeshPart") then local c=p:Clone() c:ClearAllChildren() c.PivotOffset=CFrame.identity c.CFrame=CFrame.new(C[p.Name]) c.Color=LOOK[p.Name][1] c.Material=LOOK[p.Name][2] c.Anchored=true c.CanTouch=false c.CanCollide=p.Name=="FireStones" c.CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition c.Parent=set end end
set.Parent=lib
local NS,NK=NumberSequence.new,NumberSequenceKeypoint.new
local function emitter(parent,name,t) local e=Instance.new("ParticleEmitter") e.Name=name for k,v in t do e[k]=v end e.Parent=parent end
local n=0
for _,m in game:GetService("CollectionService"):GetTagged("Zone_Campfire") do if m:IsDescendantOf(workspace) and m:FindFirstChild("Embers") then
	local em=m.Embers local cf=m:GetBoundingBox() local pit=m:FindFirstChild("AshPit") local low=(if pit then pit.Position.Y-.17 else em.Position.Y-.3)
	for _,d in m:GetChildren() do if d:IsA("BasePart") and d~=em and d.Name~="_GroundPivot" then d:Destroy() end end
	for _,p in set:GetChildren() do local c=p:Clone() c.CFrame=CFrame.new(em.Position.X,low,em.Position.Z)*CFrame.Angles(0,n*1.3,0)*p.CFrame c.Parent=m end
	for _,k in {"Fire","Smoke"} do for _,d in em:GetChildren() do if d.ClassName==k then d:Destroy() end end end
	for _,d in em:GetChildren() do if d:IsA("ParticleEmitter") then d:Destroy() end end
	em.Size=Vector3.new(1.1,.16,1.1) em.CFrame=CFrame.new(em.Position.X,low+.28,em.Position.Z) em.Color=Color3.fromRGB(226,84,24) em.Material=Enum.Material.Neon em.Shape=Enum.PartType.Ball em.Size=Vector3.new(.5,.5,.5)
	emitter(em,"Flame",{Texture="rbxassetid://108791908556756",Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,214,140)),ColorSequenceKeypoint.new(.4,Color3.fromRGB(255,138,44)),ColorSequenceKeypoint.new(1,Color3.fromRGB(120,30,10))}),Size=NS({NK(0,.9),NK(.35,1.25),NK(1,.2)}),Transparency=NS({NK(0,1),NK(.12,.45),NK(.7,.65),NK(1,1)}),Lifetime=NumberRange.new(.45,.95),Rate=26,Speed=NumberRange.new(1.6,3.2),SpreadAngle=Vector2.new(9,9),Rotation=NumberRange.new(-25,25),RotSpeed=NumberRange.new(-40,40),LightEmission=.85,LightInfluence=0,EmissionDirection=Enum.NormalId.Top})
	emitter(em,"Sparks",{Texture="rbxassetid://91020856530711",Color=ColorSequence.new(Color3.fromRGB(255,170,80)),Size=NS(.07,.02),Lifetime=NumberRange.new(1,2.4),Rate=4,Speed=NumberRange.new(2,5),SpreadAngle=Vector2.new(24,24),Acceleration=Vector3.new(.4,.8,0),Drag=.8,LightEmission=1,LightInfluence=0,EmissionDirection=Enum.NormalId.Top})
	emitter(em,"SmokeRise",{Texture="rbxassetid://92007036909249",Color=ColorSequence.new(Color3.fromRGB(92,90,86)),Size=NS({NK(0,.7),NK(1,4.5)}),Transparency=NS({NK(0,1),NK(.15,.86),NK(1,1)}),Lifetime=NumberRange.new(3.5,6),Rate=5,Speed=NumberRange.new(2.2,3.4),SpreadAngle=Vector2.new(8,8),Acceleration=Vector3.new(.35,.1,.1),Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-15,15),LightInfluence=1,EmissionDirection=Enum.NormalId.Top})
	n+=1
end end
return n
