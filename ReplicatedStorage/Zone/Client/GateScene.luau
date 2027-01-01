--!strict
-- Вход в Саркофаг: Меченый идёт к затвору, створки со скрежетом расходятся, за ними синее зарево Монолита;
-- внутри затвор закрывается за спиной. Коридоры настоящие, створки и туннель за ними живут только у игрока.
local Puppet=require(script.Parent.Puppet)
local Motion=require(script.Parent.Motion)
local Clips=require(script.Parent.Clips)
local Steps=require(script.Parent.StepSounds)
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

local GATE=CF(0,16,-1441.4) -- низ проёма снаружи, створки уходят в −Z
local WIDE,HIGH=14,11.6
local INSIDE=CF(0,-94.2,-1360) -- низ затвора внутри, коридор уходит в −Z
local CUTS={4.6,7.6,12.2}
local LENGTH=16
local CREAK=1.5 -- затвор пошёл
local SWUNG=5.6 -- за сколько он открывается
local SLAM=8.7 -- захлопнулся за спиной

local GateScene={}
function GateScene.new(assets:Instance,_info:any,options:{[string]:boolean})
	local world=workspace:FindFirstChild("ZoneWorld")::any
	local corridor=world.Regions.CentralZone.Architecture.Corridor
	local root=Instance.new("Folder")
	root.Name="ZoneGateScene"
	local rng=Random.new(9)
	local function part(cf:CFrame,size:Vector3,material:Enum.Material,color:Color3,shape:Enum.PartType?):Part
		local p=Instance.new("Part")
		p.Shape=shape or Enum.PartType.Block
		p.CFrame,p.Size,p.Material,p.Color=cf,size,material,color
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
		p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		p.Parent=root
		return p
	end
	local hidden:{BasePart}={}
	local function hide(d:Instance?)
		if d and d:IsA("BasePart") then table.insert(hidden,d) end
	end
	local gate=corridor:FindFirstChild("Gate")
	assert(gate,"затвор не загрузился")
	hide(gate:FindFirstChild("CorrodedMetal"))
	hide(gate:FindFirstChild("Metal"))
	hide(gate:FindFirstChild("Slate")) -- чёрный задник в проёме
	-- Бетон коридора — одна модель вместе с глухой стеной за затвором. Прячем его целиком и ставим свой, с проёмом.
	local hall=corridor:FindFirstChild("Hall")
	hide(hall and hall:FindFirstChild("Concrete"))

	-- ============================================================ створки
	local PAINT,WORN,DARK=rgb(116,54,40),rgb(150,146,134),rgb(58,50,46)
	type Bit={part:BasePart,at:CFrame}
	local leaves:{{Bit}}={{},{}}
	for i=1,2 do
		local s=if i==1 then 1 else -1 -- створка растёт от петли к середине
		local w=WIDE/2
		local function add(x:number,y:number,z:number,sx:number,sy:number,sz:number,material:Enum.Material,color:Color3,turn:CFrame?,shape:Enum.PartType?)
			local p=part(CF(),V(sx,sy,sz),material,color,shape)
			table.insert(leaves[i],{part=p::BasePart,at=CF(s*x,y,z)*(turn or CFrame.identity)})
		end
		-- полотно с рваной дырой у середины
		add(w/2-.55,HIGH/2,0,w-1.1,HIGH-.1,.34,M.CorrodedMetal,PAINT)
		add(w-.55,2.1,0,1.1,4.2,.34,M.CorrodedMetal,PAINT:Lerp(DARK,.15))
		add(w-.55,HIGH-1.9,0,1.1,3.7,.34,M.CorrodedMetal,PAINT:Lerp(DARK,.1))
		for k=1,5 do -- края дыры отогнуты
			add(w-1+rng:NextNumber(-.1,.15),4.2+k*.62,.2+.05*k%2,.7,.5,.12,M.CorrodedMetal,DARK:Lerp(PAINT,.4),A(rng:NextNumber(-.4,.4),s*rng:NextNumber(-.9,-.3),rng:NextNumber(-.6,.6)))
		end
		-- рама и пояса: облезшая светлая краска
		for _,y in {.35,HIGH*.36,HIGH*.68,HIGH-.35} do add(w/2-.1,y,.26,w-.3,.5,.3,M.Metal,WORN:Lerp(DARK,rng:NextNumber(0,.25))) end
		for _,x in {.35,w*.5,w-1.35} do add(x,HIGH/2,.3,.46,HIGH-.5,.26,M.Metal,WORN:Lerp(DARK,rng:NextNumber(0,.3))) end
		add(w*.5,HIGH*.52,.22,.3,HIGH*.42,.2,M.CorrodedMetal,DARK,A(0,0,s*rad(38)))
		-- заклёпки по поясам
		for _,y in {.35,HIGH*.36,HIGH*.68,HIGH-.35} do
			for x=.9,w-1.6,.95 do add(x,y,.43,.16,.16,.12,M.Metal,DARK,nil,Enum.PartType.Ball) end
		end
		-- петли, штурвал и засов
		for _,y in {1.6,HIGH/2,HIGH-1.6} do add(.05,y,.1,.62,1.1,.62,M.CorrodedMetal,DARK,A(0,0,rad(90)),Enum.PartType.Cylinder) end
		add(w-2.6,HIGH*.52,.62,.5,.36,.36,M.Metal,DARK,A(0,rad(90),0),Enum.PartType.Cylinder)
		for k=0,7 do
			local a=k/8*2*math.pi
			add(w-2.6+math.cos(a)*.86,HIGH*.52+math.sin(a)*.86,.8,.16,.72,.16,M.CorrodedMetal,rgb(150,112,48),A(0,0,s*a))
		end
		for k=0,1 do add(w-2.6,HIGH*.52,.8,.12,1.7,.12,M.CorrodedMetal,rgb(150,112,48),A(0,0,k*rad(90))) end
	end
	local function swing(t:number)
		-- идёт рывками: петли ржавые
		local k=math.clamp((t-CREAK)/SWUNG,0,1)
		k=k+.022*math.sin(k*math.pi*7)*(1-k)
		local angle=rad(84)*k*k*(3-2*k)
		for i,list in leaves do
			local s=if i==1 then 1 else -1
			local hinge=GATE*CF(-s*WIDE/2,0,-.2)*A(0,s*angle,0)
			for _,bit in list do bit.part.CFrame=hinge*bit.at end
		end
	end

	-- ============================================================ коридор перед затвором
	local concrete=rgb(84,82,78)
	local old=rgb(118,117,110)
	local far0,near0=-1441.9,-1414.4
	local span=near0-far0
	local centre=CF(0,0,(far0+near0)/2)
	part(centre*CF(0,15.5,0),V(21.4,1,span),M.Concrete,old:Lerp(DARK,.35))
	part(centre*CF(0,32.6,0),V(21.4,1,span),M.Concrete,old:Lerp(DARK,.2))
	for s=-1,1,2 do
		part(centre*CF(s*10.7,24,0),V(1,17,span),M.Concrete,old)
		part(centre*CF(s*7.5,16.35,0),V(5.4,.7,span),M.Concrete,old:Lerp(DARK,.12)) -- бровка вдоль путей
		part(CF(s*8.7,24,far0+.5),V(3.4,17,1),M.Concrete,old:Lerp(DARK,.08)) -- простенок у рамы затвора
		for z=far0+7,near0-1,8.2 do part(CF(s*9.85,24,z),V(1,17,1.7),M.Concrete,old:Lerp(DARK,.1)) end
		part(CF(s*9.6,21.5,-1402.4),V(1,13,24),M.Concrete,old) -- борт пандуса
	end
	part(CF(0,30.2,far0+.5),V(14.4,4.4,1),M.Concrete,old:Lerp(DARK,.08))
	part(CF(0,40,near0),V(26,16,1.2),M.Concrete,old)
	part(CF(0,21.3,-1404.4)*A(-math.atan(11.58/27),0,0),V(18.4,1,30),M.Concrete,old:Lerp(DARK,.3)) -- сам пандус

	part(CF(0,28.42,-1439.72),V(16,.66,.2),M.Metal,rgb(18,18,18)) -- чёрное поле под жёлтой разметкой

	-- За затвором грунт. На время сцены вынимаем его, но только у этого игрока, и потом кладём обратно.
	local land=workspace.Terrain
	local dig=Region3.new(V(-12,12,-1484),V(12,32,-1440))
	local soil,fill=land:ReadVoxels(dig,4)
	local air,none={},{}
	for x=1,#soil do
		air[x],none[x]={},{}
		for y=1,#soil[x] do
			air[x][y]=table.create(#soil[x][y],M.Air)
			none[x][y]=table.create(#soil[x][y],0)
		end
	end
	land:WriteVoxels(dig,4,air::any,none::any)

	-- ============================================================ туннель за затвором
	local deep=34
	local mid=GATE*CF(0,HIGH/2,-deep/2-1.6)
	part(mid*CF(0,-HIGH/2-.5,0),V(WIDE+3,1,deep),M.Concrete,rgb(70,68,64))
	part(mid*CF(0,HIGH/2+.6,0),V(WIDE+3,1,deep),M.Concrete,rgb(66,64,62))
	for s=-1,1,2 do
		part(mid*CF(s*(WIDE/2+.9),0,0),V(1,HIGH+2,deep),M.Concrete,concrete)
		for z=-deep/2+3,deep/2-2,6 do part(mid*CF(s*(WIDE/2+.2),0,z),V(.9,HIGH+1,1),M.Concrete,rgb(92,88,82)) end
		part(mid*CF(s*(WIDE/2-.1),2.6,0)*A(0,rad(90),0),V(deep,.5,.5),M.CorrodedMetal,rgb(104,64,44),Enum.PartType.Cylinder)
	end
	for z=-deep/2+3,deep/2-2,6 do part(mid*CF(0,HIGH/2-.1,z),V(WIDE+1,.8,1),M.CorrodedMetal,rgb(108,52,38)) end
	part(mid*CF(0,0,-deep/2),V(WIDE+3,HIGH+3,1),M.Concrete,rgb(30,32,36))
	for i=1,26 do -- бой бетона под ногами, но не на пути
		local x=rng:NextNumber(1.8,WIDE/2-.4)*(if i%2==0 then 1 else -1)
		local size=rng:NextNumber(.3,1.3)
		part(mid*CF(x,-HIGH/2+size*.2,rng:NextNumber(-deep/2+2,deep/2-1))*A(rng:NextNumber(0,6),rng:NextNumber(0,6),rng:NextNumber(0,6)),V(size,size*.6,size*.8),M.Concrete,concrete:Lerp(DARK,rng:NextNumber(0,.4)))
	end
	-- зарево: свет камня бьёт из глубины
	local far=part(mid*CF(0,-1,-deep/2+3),V(.4,.4,.4),M.SmoothPlastic,rgb(120,220,255))
	far.Transparency=1
	local glow=Instance.new("SpotLight")
	glow.Color,glow.Range,glow.Angle,glow.Brightness,glow.Face,glow.Shadows=rgb(96,196,255),60,80,0,Enum.NormalId.Back,true
	glow.Parent=far
	local halo=Instance.new("PointLight")
	halo.Color,halo.Range,halo.Brightness=rgb(96,196,255),30,0
	halo.Parent=far
	local mist=part(mid*CF(0,-HIGH/2+1.2,deep/2-7),V(WIDE-2,2,9),M.SmoothPlastic,rgb(120,220,255))
	mist.Transparency=1
	local function smoke(parent:Instance,color:Color3,size:number,life:number,speed:number,clear:number):ParticleEmitter
		local e=Instance.new("ParticleEmitter")
		e.Texture=Fx.PUFF
		e.Color=ColorSequence.new(color)
		e.LightInfluence=1
		e.Lifetime=NumberRange.new(life*.6,life)
		e.Speed=NumberRange.new(speed*.4,speed)
		e.SpreadAngle=Vector2.new(60,60)
		e.Rotation=NumberRange.new(0,360)
		e.RotSpeed=NumberRange.new(-12,12)
		e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,size*.5),NumberSequenceKeypoint.new(1,size)})
		e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,clear),NumberSequenceKeypoint.new(1,1)})
		e.Enabled=false
		e.Parent=parent
		return e
	end
	local fog=smoke(mist,rgb(190,206,212),5.5,5,.7,.86)
	fog.Rate=7
	fog.Enabled=true
	local lintel=part(GATE*CF(0,HIGH+.2,0),V(WIDE,.2,1.6),M.SmoothPlastic,DARK)
	lintel.Transparency=1
	local grit=smoke(lintel,rgb(150,140,124),2.4,2.6,1.6,.55)
	grit.EmissionDirection,grit.Acceleration=Enum.NormalId.Bottom,V(0,-3,0)
	local ceiling=part(INSIDE*CF(0,11.6,-1.5),V(13,.2,3),M.SmoothPlastic,DARK)
	ceiling.Transparency=1
	local fall=smoke(ceiling,rgb(160,146,126),3,2.4,3,.45)
	fall.EmissionDirection,fall.Acceleration=Enum.NormalId.Bottom,V(0,-6,0)

	root.Parent=workspace
	-- ============================================================ Меченый
	local hero=Puppet.new((assets:FindFirstChild("Meadow")::any).Hero,root)::Puppet.Puppet
	local gear=hero.model:FindFirstChild("Headgear")
	local mask=gear and gear:FindFirstChild("mask_canvas")
	if mask then mask:Destroy() end
	local clock=0
	local pace=Puppet.pace(hero)
	local ground=RaycastParams.new()
	ground.RespectCanCollide=true
	ground.FilterDescendantsInstances={root}
	local function floorAt(p:Vector3,base:number):number
		if p.Z<GATE.Position.Z-1 and base>0 then return base end
		local hit=workspace:Raycast(V(p.X,base+7,p.Z),V(0,-10,0),ground)
		return if hit then hit.Position.Y else base
	end
	-- Отрезки пути: с какой секунды, откуда, до какой секунды идёт.
	local function path(t:number):(Vector3,number,number,number) -- точка, доля шага, фаза, пол
		if t<CUTS[2] then
			-- у затвора замедляется, пока створки не разойдутся
			local wait=2.9
			local slow=smooth(t,1.6,2.3)*(1-smooth(t,wait,wait+.7))
			local gone=t-(math.clamp(t-1.95,0,wait-1.6))
			local z=GATE.Position.Z+17.4-gone*pace*.86
			return V(.35,0,z),1-slow,t*.86,GATE.Position.Y
		end
		local q=t-CUTS[2]
		local stop=smooth(t,SLAM-.1,SLAM+.35)*(1-smooth(t,SLAM+1.5,SLAM+2.2))
		local held=math.clamp(t-SLAM-.12,0,1.72)
		return V(-.4,0,INSIDE.Position.Z-2.2-(q-held)*pace*.86),1-stop,(q-held)*.86,INSIDE.Position.Y
	end
	hero.step=function()
		local t=clock
		local p,go,phase,base=path(t)
		hero.at=CF(p.X,floorAt(p,base),p.Z)
		Puppet.stand(hero,t)
		Puppet.walk(hero,phase,go)
		-- на скрежет поднимает голову, на удар за спиной оборачивается
		local up=smooth(t,1.7,2.4)*(1-smooth(t,3.4,4.4))
		local back=smooth(t,SLAM,SLAM+.45)*(1-smooth(t,SLAM+1.35,SLAM+2))
		hero.look=A(0,rad(-62)*back,0)*A(rad(16)*up,0,0)
		hero.lookWeight=math.max(up,back)*.9
		hero.pose.rot[2]*=A(0,rad(-26)*back,0)
	end
	hero.arms=function()
		-- прикрывает глаза от зарева
		local k=smooth(clock,4.9,5.5)*(1-smooth(clock,6.9,7.6))
		Puppet.hand(hero,1,V(.12,1.5,-1.15),V(-.8,.55,-.1),V(0,-.2,1),k,V(2,.2,-.4))
	end
	local loop=Run.PreSimulation:Connect(function()
		swing(clock)
		Puppet.draw(hero)
	end)

	-- ============================================================ лампы внутри гаснут от удара
	local lamps:{{light:Light,power:number}}={}
	local found=false
	local function wire()
		if found then return end
		local art=world.Regions:FindFirstChild("SilentReactorInterior")
		if not art then return end
		for _,d in art:GetDescendants() do
			if d:IsA("Light") and d.Parent and d.Parent:IsA("BasePart") and (d.Parent.Position-INSIDE.Position).Magnitude<34 then
				table.insert(lamps,{light=d,power=d.Brightness})
			end
		end
		found=#lamps>0
	end

	-- ============================================================ звук
	local groan,boom=Clips.flat(),Clips.flat()
	local feet={Clips.flat(),Clips.flat()}
	groan.preload(Clips.GROAN)
	boom.preload(Clips.SLAM)
	local groaned,slammed,dusted=false,false,false
	local stepped=-1
	local cycle=Motion.clip("mxWalk").length
	local function sounds(t:number)
		if t>=CREAK and not groaned then
			groaned=true
			if options.sound then groan.play(Clips.GROAN,NumberRange.new(.2,7.2),.75,.92) end
		end
		if t>=CREAK+.4 and not dusted then dusted=true; grit:Emit(26) end
		if t>=SLAM and not slammed then
			slammed=true
			fall:Emit(34)
			if options.sound then boom.play(Clips.SLAM,NumberRange.new(0,4.4),1,.72) end
		end
		local _,go,phase=path(t)
		local beat=math.floor(phase/cycle*2+.15)+(if t<CUTS[2] then 0 else 1000)
		if beat~=stepped then
			stepped=beat
			if t>.25 and go>.45 and options.sound then
				local list=if t<CUTS[2] then Steps.Gravel else Steps.Stone
				feet[beat%2+1].play(Clips.STEPS,list[rng:NextInteger(1,#list)],.6*rng:NextNumber(.8,1.1),rng:NextNumber(.95,1.05))
			end
		end
	end

	-- ============================================================ кадры
	local function view(t:number,_dt:number):(CFrame,number)
		clock=t
		wire()
		sounds(t)
		for _,d in hidden do d.LocalTransparencyModifier=1 end
		local me=Players.LocalPlayer.Character
		if me then for _,d in me:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier=1 end end end
		local open=smooth(t,CREAK+.3,CREAK+SWUNG)
		glow.Brightness=(if t<CUTS[1] then 9 else 1.9)*open -- в кадре из туннеля свет бьёт из-за спины камеры: ярче он выбеливает Меченого
		halo.Brightness=(if t<CUTS[1] then 2.2 else .7)*open
		-- свет мигает и гаснет от удара, потом разгорается
		local q=t-SLAM
		if q>0 then
			local level=if q<.12 then 1.6 elseif q<.5 then .1 elseif q<.62 then .8 elseif q<.95 then .15 elseif q<1.05 then .9 else math.min(1,.35+(q-1.05)*.9)
			for _,l in lamps do l.light.Brightness=l.power*level end
		end
		local hand=V(noise(t*.35,1),noise(t*.31,5),noise(t*.27,9))*.12
		local p=hero.at.Position
		if t<CUTS[1] then
			-- со спины: затвор во весь кадр
			local k=smooth(t,0,CUTS[1])
			local eye=V(3.6-1.1*k,GATE.Position.Y+3.6+.6*k,GATE.Position.Z+25.5-6.5*k)
			local shake=if t>CREAK then V(noise(t*9,2),noise(t*11,7),0)*.05*(1-k) else V(0,0,0)
			return CFrame.lookAt(eye+hand+shake,GATE*V(-.3,5.2-.4*k,0)),52-5*k
		elseif t<CUTS[2] then
			-- из темноты: силуэт в проёме
			local k=(t-CUTS[1])/(CUTS[2]-CUTS[1])
			local eye=GATE*V(-3.4+.7*k,1.9,-17+1.2*k)
			return CFrame.lookAt(eye+hand,V(p.X*.6,GATE.Position.Y+3.9,p.Z)),46
		elseif t<CUTS[3] then
			-- внутри, лицом: за спиной грохнул затвор
			local hit=math.max(0,1-math.max(0,q)/.55)*(if q>0 then 1 else 0)
			local jolt=V(noise(t*31,3),noise(t*37,6),0)*.9*hit*hit
			local k=smooth(t,CUTS[2],CUTS[3])
			local eye=INSIDE*V(2.7-.6*k,4.1,-19.5-2*k)
			return CFrame.lookAt(eye+hand+jolt*.35,p+V(0,3.9,0)+jolt*.5),44-4*k
		end
		-- со спины: в проломе светит Монолит
		local k=smooth(t,CUTS[3],LENGTH)
		return CFrame.lookAt(V(p.X-2.3+.8*k,INSIDE.Position.Y+5.3,p.Z+7.4-1.2*k)+hand,V(.2,INSIDE.Position.Y+6.2+1.6*k,-1444)),50-4*k
	end
	view(0,0)
	return {
		length=LENGTH,cuts=CUTS,
		-- внутренний коридор догружается, пока игрок смотрит на затвор
		ready=function():boolean return true end,
		view=view,
		destroy=function()
			loop:Disconnect()
			for _,v in {groan,boom,feet[1],feet[2]} do v.stop() end
			for _,d in hidden do d.LocalTransparencyModifier=0 end
			for _,l in lamps do l.light.Brightness=l.power end
			land:WriteVoxels(dig,4,soil,fill)
			root:Destroy()
		end,
	}
end
return GateScene
