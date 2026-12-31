--!strict
-- Стелющийся туман вокруг камеры. Погоду задаёт сервер (WorldState.WeatherState), клубы рисует клиент.
-- Туман лежит на земле клочьями: гуще над водой, болотом и мокрой землёй, утром и вечером, почти не держится на асфальте.
-- Клочья привязаны к местности, а не к игроку: сквозь них можно пройти. В домах и под землёй их нет.
local Run=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local Fx=require(script.Parent.Fx)
local Rain=require(script.Parent.RainController)

local STRENGTH:{[string]:number}={Fog=1,LightRain=.5,HeavyStorm=.25,Overcast=.5,Gloom=.6,ClearDusk=.35,
	BlowoutWarning=.3,BlowoutActive=.15,BlowoutAftermath=.6}
local WET:{[Enum.Material]:number}={[Enum.Material.Water]=1,[Enum.Material.Mud]=.95,[Enum.Material.LeafyGrass]=.75,[Enum.Material.Grass]=.75,
	[Enum.Material.Ground]=.65,[Enum.Material.Sand]=.5,[Enum.Material.Rock]=.4,[Enum.Material.Asphalt]=.3,[Enum.Material.Concrete]=.3}
local CELL=24 -- шаг сетки клочьев, studs
local REACH=5 -- клеток в каждую сторону от игрока
local COUNT=46
local RATE=.5 -- клубов в секунду у самого густого клочка

type Cell={at:Vector3?,wet:number}
type Puff={at:Attachment,smoke:ParticleEmitter,cell:string}

-- Когда туман гуще: на рассвете, потом вечером и ночью.
local function hourly(hour:number):number
	if hour>=4 and hour<9 then return 1 end
	if hour>=9 and hour<16.5 then return .6 end
	return .8
end

local Mist={}

function Mist.start(zone:Instance)
	local assets=zone:WaitForChild("WorldAssets",30)
	local state=assets and assets:WaitForChild("WorldState",30)
	if not state then return end
	local root=Instance.new("Part")
	root.Name="ZoneMist"
	root.Size=Vector3.one
	root.Anchored=true
	root.CanCollide=false
	root.CanTouch=false
	root.CanQuery=false
	root.CastShadow=false
	root.Transparency=1
	local puffs:{Puff}={}
	for i=1,COUNT do
		local at=Instance.new("Attachment")
		at.Parent=root
		local smoke=Instance.new("ParticleEmitter")
		smoke.Texture=Fx.PUFF
		smoke.Orientation=Enum.ParticleOrientation.FacingCameraWorldUp
		smoke.Lifetime=NumberRange.new(9,15)
		smoke.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,9,2),NumberSequenceKeypoint.new(1,17,3)})
		smoke.Squash=NumberSequence.new(-.55)
		smoke.Speed=NumberRange.new(.4,1.1)
		smoke.SpreadAngle=Vector2.new(180,4)
		smoke.EmissionDirection=Enum.NormalId.Front
		smoke.Rotation=NumberRange.new(-12,12)
		smoke.RotSpeed=NumberRange.new(-1.5,1.5)
		smoke.Color=ColorSequence.new(Color3.fromRGB(212,219,220))
		smoke.LightInfluence=1
		smoke.LightEmission=0
		smoke.Rate=0
		smoke.Enabled=false
		smoke.Parent=at
		puffs[i]={at=at,smoke=smoke,cell=""}
	end
	root.Parent=workspace
	local ground=RaycastParams.new()
	ground.FilterType=Enum.RaycastFilterType.Include
	ground.FilterDescendantsInstances={workspace.Terrain}
	ground.IgnoreWater=false
	local sky=RaycastParams.new()
	sky.RespectCanCollide=true
	sky.IgnoreWater=true
	local cells:{[string]:Cell}={}
	local count=0
	local function look(i:number,j:number,key:string):Cell
		local found=cells[key]
		if found then return found end
		if count>4000 then table.clear(cells); count=0 end
		local x,z=(i+.5+math.noise(i*.7,j*.7)*.7)*CELL,(j+.5+math.noise(j*.9,i*.9)*.7)*CELL
		local cell:Cell={at=nil,wet=0}
		local hit=workspace:Raycast(Vector3.new(x,140,z),Vector3.new(0,-190,0),ground)
		-- под крышей и мостом клочьев нет
		if hit and hit.Position.Y>-25 and not workspace:Raycast(hit.Position+Vector3.new(0,1,0),Vector3.new(0,40,0),sky) then
			cell.at=hit.Position
			cell.wet=WET[hit.Material] or .5
		end
		cells[key]=cell
		count+=1
		return cell
	end
	local level=0
	local shown=-1
	local nextLook=0
	Run.PreRender:Connect(function(dt)
		local camera=workspace.CurrentCamera
		if not camera then return end
		local eye=camera.CFrame.Position
		local name=state:GetAttribute("WeatherState")
		local want=(STRENGTH[if type(name)=="string" then name else ""] or .5)*hourly(Lighting.ClockTime)
		if Rain.staged() or eye.Y<-25 then want=0 end
		level+=(want-level)*(1-math.exp(-dt*.25))
		local now=os.clock()
		if now<nextLook then return end
		nextLook=now+.4
		if want==0 then
			for _,p in puffs do p.smoke.Enabled=false; p.cell="" end
			return
		end
		if math.abs(level-shown)>.04 then
			shown=level
			local clear=1-.3*level^.8 -- в самый густой туман клуб непрозрачен на треть
			local fade=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,clear),NumberSequenceKeypoint.new(.7,clear),NumberSequenceKeypoint.new(1,1)})
			for _,p in puffs do p.smoke.Transparency=fade end
		end
		-- самые густые клочья вокруг: шум медленно плывёт, и туман то собирается, то редеет
		local ci,cj=math.floor(eye.X/CELL),math.floor(eye.Z/CELL)
		local near:{{key:string,at:Vector3,power:number}}={}
		for i=ci-REACH,ci+REACH do
			for j=cj-REACH,cj+REACH do
				local key=i..":"..j
				local cell=look(i,j,key)
				if cell.at then
					local power=cell.wet*(.75+math.noise(i*.23,j*.23,now*.006)*1.1)
					-- низины собирают туман, на буграх его сдувает
					power+=math.clamp((eye.Y-5-cell.at.Y)/30,-.35,.35)
					if power>.25 then table.insert(near,{key=key,at=cell.at,power=power}) end
				end
			end
		end
		table.sort(near,function(a,b) return a.power>b.power end)
		local wanted:{[string]:number}={}
		for k=1,math.min(#near,COUNT) do wanted[near[k].key]=k end
		local free:{Puff}={}
		for _,p in puffs do
			local k=wanted[p.cell]
			if k then
				p.smoke.Rate=RATE*math.clamp(near[k].power,.3,1)
				wanted[p.cell]=nil
			else table.insert(free,p) end
		end
		for _,k in wanted do
			local p=table.remove(free)
			if not p then break end
			local spot=near[k]
			p.cell=spot.key
			p.at.WorldPosition=spot.at+Vector3.new(0,3.6,0)
			p.smoke.Rate=RATE*math.clamp(spot.power,.3,1)
			p.smoke.Enabled=true
		end
		for _,p in free do p.smoke.Enabled=false; p.cell="" end
	end)
end

return Mist
