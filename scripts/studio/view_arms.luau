-- ART:view_arms
-- Руки от первого лица: ViewWeapons.Arms (ArmR, ArmL) из моделей scripts/blender/hands.py.
-- Точка Palm: середина ладони. Оси: пальцы -Z, большой палец +Y, ладонь правой руки -X, левой +X.
local WA=game.ReplicatedStorage.Zone.WorldAssets
local VW=WA:FindFirstChild("ViewWeapons")
local old=VW:FindFirstChild("Arms") if old then old:Destroy() end
local out=Instance.new("Folder") out.Name="Arms"
local o={}
for side,id in {R=118756128884959,L=86131209721326} do
	local m=game:GetService("InsertService"):LoadAsset(id)
	local p=m:FindFirstChildWhichIsA("MeshPart",true)
	p.Parent=out p.Name="Arm"..side
	for _,c in p:GetChildren() do if not c:IsA("Bone") and not c:IsA("SurfaceAppearance") then c:Destroy() end end
	p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Massless=true
	p.CollisionFidelity=Enum.CollisionFidelity.Box p.RenderFidelity=Enum.RenderFidelity.Precise p.DoubleSided=true
	p.CFrame=CFrame.new()
	local hand=p:FindFirstChild("Hand") local mid=hand:FindFirstChild("Middle1")
	local sign=if side=="R" then 1 else -1 -- сетка пришла развёрнутой на 180°: ладонь правой смотрит в +X
	local at=hand.WorldPosition:Lerp(mid.WorldPosition,.72)+Vector3.new(sign*.085,-.01,0)
	p:SetAttribute("Palm",CFrame.new(at)*CFrame.Angles(0,math.pi,0))
	m:Destroy()
	for _,n in {"Hand","Arm","Index1","Index2","Thumb1","Thumb2"} do local b=p:FindFirstChild(n,true) local c=b.WorldCFrame o[#o+1]=("%s %s X(%.2f %.2f %.2f) Y(%.2f %.2f %.2f) Z(%.2f %.2f %.2f)"):format(side,n,c.XVector.X,c.XVector.Y,c.XVector.Z,c.YVector.X,c.YVector.Y,c.YVector.Z,c.ZVector.X,c.ZVector.Y,c.ZVector.Z) end
end
out.Parent=VW
-- прежние перчатки без пальцев больше не нужны
local hands=VW:FindFirstChild("Hands") if hands then hands:Destroy() end
return table.concat(o,"\n")
