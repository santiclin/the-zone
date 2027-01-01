--!strict
-- Переправа на лодке Доктора: Меченый гребёт через озеро Затона. Озеро и берега настоящие, лодка и гребец
-- живут только у игрока; лодки, что стоят у причалов, на время сцены не видны.
local Puppet=require(script.Parent.Puppet)
local SeatPose=require(script.Parent.SeatPose)
local HandPose=require(script.Parent.HandPose)
local Body=require(script.Parent.Body)
local Motion=require(script.Parent.Motion)
local Clips=require(script.Parent.Clips)
local Fx=require(script.Parent.Fx)
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local V=Vector3.new
local CF=CFrame.new
local A=CFrame.Angles
local rgb=Color3.fromRGB
local rad=math.rad
local noise=math.noise
local smooth=Motion.smooth
local M=Enum.Material

local WATER=8 -- уровень озера
local RIDE=8.66 -- на какой высоте идёт лодка
local BEAT=2.5 -- один гребок
local BENCH=.68 -- скамья над настилом
local FLOOR=-.38 -- настил в осях лодки (scripts/studio/boat_floor.luau)
local LOCK=V(2.55,1.04,1.25) -- уключина
local INNER,OUTER=2.35,5.6 -- весло от уключины до рук и до конца лопасти
local CUTS={4.9,8.2,11}
local LENGTH=16.2
local REST=14.1 -- перестал грести, лодка скользит сама

local BoatScene={}
function BoatScene.new(assets:Instance,info:{from:Vector3,to:CFrame},options:{[string]:boolean})
	local world=workspace:FindFirstChild("ZoneWorld")::any
	local house=world.Regions.Zaton.Architecture.DoctorHouse
	local moored:{Model}={}
	for _,b in house:GetChildren() do if b:IsA("Model") and b.Name=="Boat" then table.insert(moored,b) end end
	table.sort(moored,function(a,b) return (a:GetPivot().Position-info.from).Magnitude<(b:GetPivot().Position-info.from).Magnitude end)
	assert(moored[1],"лодка не загрузилась")
	local root=Instance.new("Folder")
	root.Name="ZoneBoatScene"

	-- Откуда и куда. Дальняя лодка могла не загрузиться: тогда плывём к месту прибытия.
	local a=moored[1]:GetPivot().Position*V(1,0,1)
	local b=(if moored[2] then moored[2]:GetPivot().Position else info.to.Position)*V(1,0,1)
	local way=(b-a).Unit
	local side=way:Cross(V(0,1,0)).Unit -- вправо по ходу
	local all=(b-a).Magnitude

	-- ============================================================ лодка с тем, что в ней лежит
	local boat=moored[1]:Clone()
	local bits:{{part:BasePart,at:CFrame}}={}
	local hidden:{BasePart}={}
	local home=moored[1]:GetPivot()
	local function take(part:BasePart,from:CFrame,mine:boolean)
		local copy=part:Clone()
		for _,d in copy:GetDescendants() do if d:IsA("JointInstance") or d:IsA("WeldConstraint") then d:Destroy() end end
		copy.Anchored,copy.CanCollide,copy.CanQuery,copy.CanTouch=true,false,false,false
		copy.LocalTransparencyModifier=0
		copy.Parent=root
		if mine then table.insert(bits,{part=copy,at=from:ToObjectSpace(part.CFrame)}) end
	end
	for _,d in boat:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency<.95 then take(d,boat:GetPivot(),true) end
	end
	boat:Destroy()
	-- то, что лежит в лодке, плывёт с ней; верёвка с причала только прячется
	local hooks=world.Regions.Zaton:FindFirstChild("GameplayHooks")
	for i,m in moored do
		for _,d in m:GetDescendants() do if d:IsA("BasePart") then table.insert(hidden,d) end end
		for _,place in {house,hooks} do
			for _,d in place:GetDescendants() do
				if not d:IsA("BasePart") or d:IsDescendantOf(m) then continue end
				local at=m:GetPivot():PointToObjectSpace(d.Position)
				if math.abs(at.X)>2.9 or math.abs(at.Z)>7 or at.Y<-1.2 or at.Y>2 then continue end
				table.insert(hidden,d)
				if i==1 and place==house and d.Transparency<.95 and math.max(d.Size.X,d.Size.Y,d.Size.Z)<2.5 then take(d,home,true) end
			end
		end
	end

	-- ============================================================ вёсла
	type Oar={shaft:BasePart,blade:BasePart,grip:BasePart,drops:ParticleEmitter,foam:ParticleEmitter,tip:Vector3,hand:Vector3}
	local oars:{Oar}={}
	local function plank(size:Vector3,color:Color3,shape:Enum.PartType?):Part
		local p=Instance.new("Part")
		p.Shape=shape or Enum.PartType.Block
		p.Size,p.Material,p.Color=size,M.Wood,color
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
		p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		p.Parent=root
		return p
	end
	local wood=rgb(120,96,70)
	for i=1,2 do
		local shaft=plank(V(INNER+OUTER-1.7,.17,.17),wood,Enum.PartType.Cylinder)
		local blade=plank(V(1.9,.09,.56),rgb(134,110,82))
		local grip=plank(V(.62,.2,.2),rgb(84,64,46),Enum.PartType.Cylinder)
		local lock=plank(V(.16,.42,.16),rgb(70,66,60))
		lock.Material=M.CorrodedMetal
		table.insert(bits,{part=lock::BasePart,at=CF(LOCK*V(if i==1 then -1 else 1,1,1)-V(0,.12,0))})
		local wet=Instance.new("Attachment")
		wet.Position=V(.5,0,0)
		wet.Parent=blade
		local drops=Instance.new("ParticleEmitter")
		drops.Texture=Fx.GLOW
		drops.Color=ColorSequence.new(rgb(196,208,204))
		drops.LightInfluence=1
		drops.Lifetime=NumberRange.new(.35,.8)
		drops.Speed=NumberRange.new(2,6.5)
		drops.SpreadAngle=Vector2.new(38,38)
		drops.Acceleration=V(0,-26,0)
		drops.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(1,.03)})
		drops.Transparency=NumberSequence.new(.45,.85)
		drops.EmissionDirection=Enum.NormalId.Top
		drops.Enabled=false
		drops.Parent=wet
		-- круги на воде расходятся там, где прошла лопасть
		local pool=plank(V(.2,.05,.2),wood)
		pool.Transparency=1
		pool.Name="Ring"..i
		local foam=Instance.new("ParticleEmitter")
		foam.Texture=Fx.PUFF
		foam.Color=ColorSequence.new(rgb(206,216,210))
		foam.LightInfluence=1
		foam.Orientation=Enum.ParticleOrientation.VelocityPerpendicular
		foam.Lifetime=NumberRange.new(1.8,3)
		foam.Speed=NumberRange.new(.02,.03)
		foam.SpreadAngle=Vector2.new(0,0)
		foam.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.6),NumberSequenceKeypoint.new(1,2.8)})
		foam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(.3,.75),NumberSequenceKeypoint.new(1,1)})
		foam.Rotation=NumberRange.new(0,360)
		foam.Enabled=false
		foam.Parent=pool
		oars[i]={shaft=shaft,blade=blade,grip=grip,drops=drops,foam=foam,tip=V(0,0,0),hand=V(0,0,0)}
	end
	local prow=plank(V(2.4,.05,1),wood)
	prow.Transparency=1
	local wake=oars[1].foam:Clone()
	wake.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.8),NumberSequenceKeypoint.new(1,4.2)})
	wake.Lifetime=NumberRange.new(2.4,4)
	wake.Rate=5
	wake.Enabled=true
	wake.Parent=prow

	root.Parent=workspace
	local hero=Puppet.new((assets:FindFirstChild("Meadow")::any).Hero,root)::Puppet.Puppet
	local gear=hero.model:FindFirstChild("Headgear")
	local mask=gear and gear:FindFirstChild("mask_canvas")
	if mask then mask:Destroy() end

	-- ============================================================ ход лодки
	local clock=0
	-- Сколько пройдено к секунде t. Между кадрами середина озера пропущена.
	local function gone(t:number):number
		local surge=.32*math.sin((t/BEAT-.12)*2*math.pi)
		if t<CUTS[1] then return 3+t*4.3+surge
		elseif t<CUTS[3] then return all*.46+(t-CUTS[1])*5+surge end
		local left=LENGTH-t
		local glide=smooth(t,REST-.6,LENGTH)
		return all-6.5-left*4.6*(1-.5*glide)+surge*(1-glide)
	end
	local function hull(t:number):CFrame
		local at=a+way*gone(t)
		local bob=.07*math.sin(t*1.7)+.05*noise(t*.7,3)
		local pitch=rad(1.1*math.sin((t/BEAT+.1)*2*math.pi)+.6*noise(t*.6,8))
		local roll=rad(1.5*math.sin(t*1.15)+1.2*noise(t*.8,21))
		local eye=V(at.X,RIDE+bob,at.Z)
		return CFrame.lookAt(eye,eye+way)*A(pitch,rad(1.4*noise(t*.3,14)),roll)
	end
	-- Где руки в гребке: u 0..1. Сперва тянет на себя, лопасть в воде, потом проносит её над водой.
	local function stroke(t:number):(number,number,number)
		local u=(t/BEAT)%1
		local z,down:number
		if u<.46 then
			z=1-smooth(u,0,.46)
			down=smooth(u,-.05,.05)*(1-smooth(u,.4,.5))
		else
			z=smooth(u,.52,.95)
			down=smooth(u,.95,1.05)
		end
		return z,down,u
	end
	local quiet=function(t:number):number return smooth(t,REST-.4,REST+.5) end
	hero.step=function()
		local t=clock
		local reach,_=stroke(t)
		local calm=quiet(t)
		reach+=(.45-reach)*calm
		hero.at=hull(t)*CF(0,FLOOR,-.1)*A(0,math.pi,0)
		Puppet.stand(hero,t)
		SeatPose.apply(hero.pose,hero.rig,{log=true,at=V(0,BENCH-.32,.1)},0,t,1)
		local lean=-.2+.62*reach
		hero.pose.rot[1]=A(-lean*.62,0,0)
		hero.pose.rot[2]=A(-lean*.42-.08,0,0)
		hero.pose.rot[3]=A(lean*.55+.04,.5*noise(t*.24,4)+.55*smooth(t,CUTS[3]+.8,CUTS[3]+1.8),0) -- у берега оглядывается через плечо
	end
	local fists=false
	hero.arms=function()
		for i,oar in oars do
			local s=if i==1 then 1 else -1 -- гребец сидит спиной к носу: левый борт у него справа
			local at=hero.root.CFrame:PointToObjectSpace(oar.hand)
			local out=hero.root.CFrame:VectorToObjectSpace((oar.tip-oar.hand).Unit)
			local j=if i==1 then 2 else 1
			hero.hands.target[j]=Body.palm(hero.rig,j,at+V(0,.13,.24),V(-out.X*.2,-.3,-1),V(-s,.05,0))
			hero.hands.weight[j]=1
			hero.hands.pole[j]=V(s*2.3,at.Y-1.5,1.2)
		end
		if not fists then fists=true; HandPose.fist(hero.model,.85) end
	end
	local told=0
	local function place(t:number)
		local at=hull(t)
		for _,bit in bits do bit.part.CFrame=at*bit.at end
		local reach,down,u=stroke(t)
		local calm=quiet(t)
		reach+=(.45-reach)*calm
		down*=1-calm
		for i,oar in oars do
			local s=if i==1 then -1 else 1
			local lock=LOCK*V(s,1,1)
			-- весло качается вокруг уключины: руки к корме, лопасть к носу
			local swing=rad(-22+44*(1-reach))
			local dip=rad(23*down+4*(1-down))
			local dir=V(s*math.cos(swing)*math.cos(dip),-math.sin(dip),math.sin(swing)*math.cos(dip))
			local hand=lock-dir*INNER
			local tip=lock+dir*OUTER
			local axis=CFrame.lookAt(lock,lock+dir)*A(0,rad(90),0) -- ось X вдоль весла, к лопасти
			local feather=A(rad(if down>.5 then 82 else 82-60*(1-down)),0,0)
			oar.shaft.CFrame=at*(CF(lock+dir*(OUTER-INNER-1.7)/2)*axis.Rotation)
			oar.grip.CFrame=at*(CF(hand+dir*.05)*axis.Rotation)
			oar.blade.CFrame=at*(CF(tip-dir*.95)*axis.Rotation*feather)
			oar.hand,oar.tip=at*hand,at*tip
			local pool=oar.foam.Parent::BasePart
			pool.CFrame=CF(V(oar.tip.X,WATER+.06,oar.tip.Z))
		end
		prow.CFrame=CF((at*V(0,0,-4.6))*V(1,0,1)+V(0,WATER+.05,0))
		wake.Enabled=t>.3 and calm<.8
		local beat=math.floor(t/BEAT)
		if beat~=told and t>.1 and t<REST then
			told=beat
			for _,oar in oars do oar.drops:Emit(12); oar.foam:Emit(3) end
		elseif u>.46 and u<.62 and calm<.1 then
			for _,oar in oars do oar.drops:Emit(1); if math.random()<.12 then oar.foam:Emit(1) end end
		end
	end
	local loop=Run.PreSimulation:Connect(function()
		place(clock)
		Puppet.draw(hero)
	end)

	-- ============================================================ звук
	local lap,pull=Clips.flat(),Clips.flat()
	local pulled=-1
	local function sounds(t:number)
		if not options.sound then return end
		if not lap.busy() then lap.play(Clips.HULL,NumberRange.new(.2,14),.55,1,true) end
		local beat=math.floor(t/BEAT)
		if beat~=pulled and t<REST then
			pulled=beat
			local from=2+(beat*5.3)%32
			pull.play(Clips.SLOSH,NumberRange.new(from,from+1.5),.6,.92)
		end
	end

	-- ============================================================ кадры
	local ground=RaycastParams.new()
	ground.IgnoreWater=true
	local function over(p:Vector3,least:number):Vector3 -- не ниже least над землёй и водой
		ground.FilterDescendantsInstances={root}
		local hit=workspace:Raycast(V(p.X,p.Y+14,p.Z),V(0,-40,0),ground)
		return V(p.X,math.max(p.Y,WATER+.7,if hit then hit.Position.Y+least else -1e3),p.Z)
	end
	-- Точка на берегу, откуда лодку не загораживает столб или стена.
	local sight=RaycastParams.new()
	local through:{Instance}={root,Players.LocalPlayer.Character::any}
	for _,d in hidden do table.insert(through,d) end
	sight.FilterDescendantsInstances=through
	sight.FilterType=Enum.RaycastFilterType.Exclude
	local shore=over(a-way*5.5-side*5.6+V(0,WATER+4.4,0),2.2)
	local best=math.huge
	for _,spot in {V(5.5,-5.6),V(5.5,5.6),V(7.5,-3),V(7.5,3),V(3,-7.5),V(3,7.5)} do
		local eye=over(a-way*spot.X+side*spot.Y+V(0,WATER+4.4,0),2.2)
		local blocked=0
		for _,d in {-3,0,4,9,14} do
			for _,off in {-1.6,1.6} do
				local goal=a+way*d+side*off+V(0,WATER+2,0)
				local hit=workspace:Raycast(eye,goal-eye,sight)
				if hit and hit.Instance~=workspace.Terrain and hit.Instance.Transparency<.95 then blocked+=1 end
			end
		end
		if blocked<best then best,shore=blocked,eye end
	end
	local beside=a+way*(all*.46+(CUTS[2]-CUTS[1])*5+9)+side*14+V(0,WATER+2.3,0)
	local function view(t:number,_dt:number):(CFrame,number)
		clock=t
		sounds(t)
		for _,d in hidden do d.LocalTransparencyModifier=1 end
		local me=Players.LocalPlayer.Character
		if me then for _,d in me:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier=1 end end end
		local at=hull(t)
		local hand=V(noise(t*.3,1),noise(t*.27,5),0)*.12
		local calm=CFrame.lookAt(at.Position,at.Position+way) -- лодка без качки: камера не должна болтаться вместе с ней
		if t<CUTS[1] then
			-- с берега: отчаливает, лицом к нам
			local k=smooth(t,0,CUTS[1])
			return CFrame.lookAt(shore+V(0,.5*k,0)+hand,(calm*V(0,1.1,0)):Lerp(calm*V(0,1.4,-4),k)),44-6*k
		elseif t<CUTS[2] then
			-- рядом, у кормы: лицо, руки, вёсла
			local k=(t-CUTS[1])/(CUTS[2]-CUTS[1])
			return CFrame.lookAt(calm*V(4.6-1.2*k,2.7,7.6-.6*k)+hand*.6,calm*V(-.2,1.55,-.2)),48
		elseif t<CUTS[3] then
			-- у самой воды: лодка проходит мимо
			return CFrame.lookAt(beside+hand*.5,calm*V(0,1,.6)),44
		end
		-- над кормой: впереди берег
		local k=smooth(t,CUTS[3],LENGTH)
		return CFrame.lookAt(calm*V(-2.6+1.4*k,5.1-.7*k,12.4-1.6*k)+hand,calm*V(.6,1.9-.3*k,-10)),52
	end
	view(0,0)
	return {
		length=LENGTH,cuts=CUTS,
		ready=function():boolean return true end,
		view=view,
		destroy=function()
			loop:Disconnect()
			lap.stop()
			pull.stop()
			for _,d in hidden do d.LocalTransparencyModifier=0 end
			root:Destroy()
		end,
	}
end
return BoatScene
