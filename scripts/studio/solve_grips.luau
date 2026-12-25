-- ART:solve_grips
-- Хваты pistol_vektor и knife_field.right теперь подбирает scripts/blender/solve_grips.py: там пальцы не режут сетку.
-- Подбор хвата в режиме правки: ставит руки на оружие и сжимает пальцы до касания сетки.
-- Печатает углы для ViewModels.luau и оставляет руки на стенде workspace.ArtStaging.Grip.
-- Исходные позы ладоней лежат в GRIPS ниже. Хваты: right, grip, mag, bolt. Оружие -> хват -> {x,y,z ладони; направление пальцев; направление ладони; большой палец {сгиб1, вбок, поворот}}
local VW=game.ReplicatedStorage.Zone.WorldAssets.ViewWeapons
local AS=game:GetService("AssetService")
local V=Vector3.new
local under={f=V(.75,-.35,-.55),n=V(.45,.88,0)}
local function L(x,y,z,o) local g={p=V(x,y,z),f=under.f,n=under.n,thumb={0,0}} for k,q in o or {} do g[k]=q end return g end
local function over(x,y,z) return {p=V(x,y,z),f=V(.93,-.12,-.3),n=V(.12,-1,0),thumb={0,0}} end
local function side(x,y,z) return {p=V(x,y,z),f=V(.38,.05,-.92),n=V(.92,0,.38),thumb={0,0}} end
local GRIPS={
 rifle_kvr={right={p=V(.075,-.40,.17),f=V(-.38,-.28,-.88),n=V(-.92,0,-.4),Index={30,48,25},thumb={0,0}},
  grip=L(-.06,-.26,-1.0),mag=side(-.09,-.66,-.56),bolt=over(-.02,.17,-.56)},
 smg_kestrel={right={p=V(.075,-.33,.50),f=V(-.38,-.28,-.88),n=V(-.92,0,-.4),Index={30,48,25},thumb={0,0}},
  grip=L(-.06,-.09,-.42),mag=side(-.07,-.55,-.18),bolt=over(-.02,.25,-.1)},
 dmr_lance={right={p=V(.075,-.36,.16),f=V(-.38,-.42,-.82),n=V(-.92,0,-.4),Index={30,48,25},thumb={0,0}},
  grip=L(-.06,-.30,-1.25),mag=side(-.09,-.55,-.7),bolt=L(-.02,-.27,-.45)},
 shotgun_hound={right={p=V(.07,-.06,.46),f=V(-.36,-.5,-.78),n=V(-.85,-.2,-.4),Index={30,48,25},thumb={0,0}},
  grip=L(-.06,-.15,-.62),mag={p=V(-.03,-.03,.1),f=V(.3,.05,-.95),n=V(.35,.93,.1),thumb={0,0}}},
 pistol_vektor={right={p=V(.075,-.26,.30),f=V(-.3,-.12,-.94),n=V(-.94,0,-.32),Index={28,45,25},thumb={0,0}},
  grip={p=V(-.13,-.33,.12),f=V(.5,-.15,-.85),n=V(.88,0,.45),Index={50,58,30},Middle={56,64,34},Ring={58,66,36},Pinky={58,66,36},thumb={0,0},elbow=V(-.7,-.9,1.1)},
  mag={p=V(-.06,-.52,.34),f=V(.4,.3,-.85),n=V(.85,.35,.4),thumb={0,0}},bolt=over(-.03,.22,.2)},
 knife_field={right={p=V(.06,-.06,.14),f=V(-.35,-.55,-.75),n=V(-.9,.2,-.3),thumb={0,0}}},
}
local ORDER={"rifle_kvr","smg_kestrel","dmr_lance","shotgun_hound","pistol_vektor","knife_field"}
local S=workspace:FindFirstChild("ArtStaging") or Instance.new("Folder")
S.Name="ArtStaging" S.Parent=workspace
local old=S:FindFirstChild("Grip") if old then old:Destroy() end
local room=Instance.new("Model") room.Name="Grip" room.Parent=S
shared.ZoneMeshes=shared.ZoneMeshes or {}
local function editable(part)
	local e=shared.ZoneMeshes[part.MeshId]
	if not e then e=AS:CreateEditableMeshAsync(Content.fromUri(part.MeshId)) shared.ZoneMeshes[part.MeshId]=e end
	return e
end
local function distance(parts,p) -- расстояние от точки (в осях оружия) до ближайшей поверхности
	local best=9
	for _,q in parts do
		local k=q.part.Size/q.part.MeshSize
		local l=q.cf:PointToObjectSpace(p)
		local _,c=q.mesh:FindClosestPointOnSurface(l/k)
		local d=(c*k-l).Magnitude if d<best then best=d end
	end
	return best
end
local MAX={95,105,70}
local lines={}
local row=0
for _,id in ORDER do
	local spec=GRIPS[id]
	local base=CFrame.new(0,600-row*3,20) row+=1
	local parts={}
	for _,p in VW[id]:GetChildren() do
		local c=p:Clone() c.CFrame=base*p.CFrame c.Parent=room
		if p.Name~="scope" then table.insert(parts,{part=p,cf=p.CFrame,mesh=editable(p)}) end
	end
	for _,name in {"right","grip","mag","bolt"} do
		local g=spec[name] if not g then continue end
		local side=if name=="right" then "R" else "L"
		local f=g.f.Unit local n=(g.n-f*g.n:Dot(f)).Unit
		-- оси ладони: пальцы -Z, ладонь -X у правой и +X у левой
		local x=if side=="R" then -n else n
		local palm=CFrame.fromMatrix(g.p,x,(-f):Cross(x),-f)
		local arm=VW.Arms["Arm"..side]:Clone() arm.Parent=room
		local rest={} for _,b in arm:GetDescendants() do if b:IsA("Bone") then rest[b.Name]=b.CFrame end end
		arm.CFrame=palm*arm:GetAttribute("Palm"):Inverse()
		local pose={}
		local function set(name,a,s,t) arm:FindFirstChild(name,true).CFrame=rest[name]*CFrame.fromEulerAnglesYXZ(0,0,math.rad(s or 0))*CFrame.Angles(0,math.rad(t or 0),0)*CFrame.Angles(-math.rad(a),0,0) end
		local function solve(finger,limit,s,t,r)
			local a={0,0,0} local stop=0
			local b={} for i=1,3 do b[i]=arm:FindFirstChild(finger..i,true) end
			set(finger.."1",0,s,t)
			local tip=if finger=="Thumb" then .125 else .085
			local function touch() -- самая дальняя фаланга, которая касается
				for i=3,1,-1 do
					local from=b[i].TransformedWorldCFrame.Position
					from=b[i].WorldCFrame.Position
					local to=if i<3 then b[i+1].WorldCFrame.Position else (b[3].WorldCFrame*CFrame.new(0,tip,0)).Position
					for _,k in {.35,.7,1} do if distance(parts,from:Lerp(to,k))<r then return i end end
				end
				return 0
			end
			for step=1,45 do
				local moved=false
				for i=stop+1,3 do local v=math.min(limit[i],a[i]+limit[i]/36) if v>a[i] then a[i]=v moved=true set(finger..i,a[i],if i==1 then s else 0,if i==1 then t else 0) end end
				if not moved then break end
				local hit=touch() if hit>stop then stop=hit end
				if stop>=3 then break end
			end
			return a
		end
		arm.CFrame=palm*arm:GetAttribute("Palm"):Inverse()
		local out={}
		for _,finger in {"Index","Middle","Ring","Pinky"} do
			local own=g[finger]
			local a
			if own then a=own for i=1,3 do set(finger..i,a[i],if i==1 then a[4] or 0 else 0) end else a=solve(finger,MAX,0,0,g.r or .036) end
			table.insert(out,("%d, %d, %d"):format(a[1],a[2],a[3]))
		end
		local th=g.thumb or {0,0}
		local a=if th[3] then {th[3],th[4],th[5]} else solve("Thumb",{40,55,60},th[1],th[2],.042)
		if th[3] then for i=1,3 do set("Thumb"..i,a[i],if i==1 then th[1] else 0,if i==1 then th[2] else 0) end end
		table.insert(out,("%d, %d, %d, %d, %d"):format(a[1],a[2],a[3],th[1],th[2]))
		-- предплечье к локтю
		local elbow=g.elbow or (if side=="R" then V(.55,-.9,1.6) else V(-.55,-1,.9))
		local w=arm.Hand.WorldCFrame
		local dir=((palm.Position+elbow)-w.Position).Unit
		local ab=arm.Hand.Arm
		local now=ab.WorldCFrame
		local turn=CFrame.lookAlong(Vector3.zero,dir)*CFrame.lookAlong(Vector3.zero,now.YVector):Inverse()
		ab.CFrame=w:ToObjectSpace(CFrame.new(w.Position)*(turn*now.Rotation))
		local function vec(q) return ("v(%.3f, %.3f, %.3f)"):format(q.X,q.Y,q.Z) end
		table.insert(lines,("%s.%s = { p = %s, f = %s, n = %s, c = { %s } }"):format(id,name,vec(g.p),vec(g.f),vec(g.n),table.concat(out,", ")))
		if name=="mag" or name=="bolt" then arm.Parent=nil end
		-- на стенд
		for _,b in arm:GetDescendants() do if b:IsA("Bone") then rest[b.Name]=b.CFrame end end
		arm.CFrame=base*palm*arm:GetAttribute("Palm"):Inverse()
	end
end
return table.concat(lines,"\n")
