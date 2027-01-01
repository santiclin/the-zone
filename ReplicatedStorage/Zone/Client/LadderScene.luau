--!strict
-- Лестница в люке: колодец, скобы, свет сверху. Меченый перебирает руками и ногами, камера у него в глазах.
-- Колодец собирается у игрока далеко под картой и убирается после сцены. Пока место грузится, спуск идёт дальше.
local Puppet=require(script.Parent.Puppet)
local Body=require(script.Parent.Body)
local HandPose=require(script.Parent.HandPose)
local Motion=require(script.Parent.Motion)
local Clips=require(script.Parent.Clips)
local Steps=require(script.Parent.StepSounds)
local Fx=require(script.Parent.Fx)
local Lighting=game:GetService("Lighting")
local Run=game:GetService("RunService")
local V=Vector3.new
local CF=CFrame.new
local A=CFrame.Angles
local rgb=Color3.fromRGB
local rad=math.rad
local smooth=Motion.smooth
local M=Enum.Material

local ORIGIN=CF(0,-400,-700) -- под картой здесь пусто
local R=2.75 -- до стены колодца
local SIDES=10
local RUNG=1 -- между перекладинами
local LADDER=-2 -- где лестница, от оси колодца
local BODY=-.72 -- где ось тела
local BEAT=1.24 -- полный перехват: две перекладины
local HOLD=.62 -- какую долю перехвата кисть или стопа держится на месте
local HANDS,FEET=2.35,-4 -- середина хвата над тазом; стопы на столько перекладин ниже рук
local LENGTH,LAST=5,17 -- сколько идёт сцена и дольше чего не тянется

local LadderScene={}
function LadderScene.new(assets:Instance,info:{down:boolean},options:{[string]:boolean})
	local root=Instance.new("Folder")
	root.Name="ZoneLadderScene"
	local rng=Random.new(5)
	local way=if info.down then -1 else 1
	local speed=2*RUNG/BEAT

	local function part(cf:CFrame,size:Vector3,material:Enum.Material,color:Color3,shape:Enum.PartType?):Part
		local p=Instance.new("Part")
		p.Shape=shape or Enum.PartType.Block
		p.CFrame,p.Size,p.Material,p.Color=ORIGIN*cf,size,material,color
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
		p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		p.Parent=root
		return p
	end
	local function rod(cf:CFrame,long:number,thick:number,color:Color3):Part -- вдоль оси X
		return part(cf,V(long,thick,thick),M.CorrodedMetal,color,Enum.PartType.Cylinder)
	end

	-- ============================================================ колодец
	local travel=speed*LENGTH
	local top=if info.down then 6.6 else travel+1.7 -- крышка люка над тазом в начале
	local low=if info.down then -speed*LAST-26 else -30
	local rings=math.ceil((top-low)/4)
	local side=2*R*math.tan(math.pi/SIDES)
	for i=0,SIDES-1 do -- тёмный шов между кольцами
		part(A(0,i/SIDES*2*math.pi,0)*CF(0,(top+low)/2,-R-.36),V(side+.3,top-low,.3),M.Concrete,rgb(26,27,27))
	end
	for k=0,rings-1 do
		local y=top-2-k*4
		local tone=rng:NextNumber(.82,1.05)
		for i=0,SIDES-1 do
			local worn=tone*rng:NextNumber(.93,1.04)
			part(A(0,i/SIDES*2*math.pi,0)*CF(rng:NextNumber(-.01,.01),y,-R-.15),V(side+.06,3.93,.3),M.Concrete,Color3.new(.24*worn,.285*worn,.3*worn))
		end
	end
	local rust=rgb(74,64,58)
	for s=-1,1,2 do part(CF(s*.78,(top+low)/2-.6,LADDER),V(.1,top-low,.2),M.CorrodedMetal,rust) end
	for n=math.ceil(low)+1,math.floor(top)-1 do
		rod(CF(0,n*RUNG,LADDER),1.56,.12,if rng:NextNumber()<.25 then rgb(84,62,50) else rgb(104,100,94))
	end
	for y=low+3,top-1,5 do
		for s=-1,1,2 do part(CF(s*.78,y,(LADDER-R)/2),V(.12,.16,R+LADDER+.2),M.CorrodedMetal,rust) end
	end
	-- трубы, кабель и хомуты
	local pipes:{{turn:number,thick:number,color:Color3}}={{turn=70,thick=.34,color=rgb(92,96,88)},{turn=84,thick=.2,color=rgb(120,72,46)},{turn=-74,thick=.12,color=rgb(30,30,32)},{turn=-80,thick=.12,color=rgb(44,40,34)},{turn=168,thick=.5,color=rgb(82,86,80)}}
	for _,pipe in pipes do
		local turn=A(0,rad(pipe.turn),0)
		local thick=pipe.thick
		part(turn*CF(0,(top+low)/2,-R+thick/2+.06)*A(0,0,rad(90)),V(top-low,thick,thick),if thick<.15 then M.Plastic else M.CorrodedMetal,pipe.color,Enum.PartType.Cylinder)
		for y=low+2,top-1,6 do part(turn*CF(0,y+thick*3,-R+thick/2+.02),V(thick+.22,.16,thick+.12),M.CorrodedMetal,rust) end
	end
	-- лампы в клетках: через одну не горят
	local index=0
	for y=top-9,low+4,-11 do
		index+=1
		local at=A(0,rad(if index%2==0 then 128 else -128),0)*CF(0,y,-R+.14)
		part(at,V(.42,.62,.24),M.Metal,rgb(66,68,64))
		local lit=index%3~=2
		local bulb=part(at*CF(0,0,.18),V(.24,.4,.2),if lit then M.Neon else M.Glass,if lit then rgb(255,196,120) else rgb(70,68,60))
		for s=-1,1,2 do part(at*CF(s*.13,0,.32),V(.03,.5,.03),M.CorrodedMetal,rgb(50,48,44)) end
		if lit then
			local light=Instance.new("PointLight")
			light.Color,light.Brightness,light.Range,light.Shadows=rgb(255,176,104),1.5,13,false
			light.Parent=bulb
		end
	end
	-- люк: круг неба и столб света
	local hour=Lighting.ClockTime
	local day=math.clamp(math.min(hour-5,20.5-hour)/2,0,1)
	local sky=rgb(38,48,62):Lerp(rgb(206,216,220),day)
	local disc=part(CF(0,top+.05,0)*A(0,0,rad(90)),V(.1,R*1.62,R*1.62),M.Neon,sky,Enum.PartType.Cylinder)
	for i=0,SIDES-1 do part(A(0,(i+.5)/SIDES*2*math.pi,0)*CF(0,top-.1,-R*.94),V(side*1.1,.34,.72),M.CorrodedMetal,rgb(80,58,44)) end
	local lid=Instance.new("Attachment")
	lid.Parent=disc
	lid.WorldCFrame=ORIGIN*CF(0,top-.3,0)
	local beam=Instance.new("SpotLight")
	beam.Color,beam.Brightness,beam.Range,beam.Angle,beam.Shadows=sky:Lerp(Color3.new(1,1,1),.3),1.3+2.6*day,34,78,true
	beam.Face=Enum.NormalId.Bottom
	local cap=part(CF(0,top-.3,0),V(.2,.2,.2),M.SmoothPlastic,sky)
	cap.Transparency=1
	beam.Parent=cap
	-- свет фонаря на груди, чтобы руки было видно
	local lantern=part(CF(),V(.2,.2,.2),M.SmoothPlastic,sky)
	lantern.Transparency=1
	local torch=Instance.new("SpotLight")
	torch.Color,torch.Brightness,torch.Range,torch.Angle,torch.Face=rgb(206,222,238),1.15,34,70,Enum.NormalId.Front
	torch.Shadows=false
	torch.Parent=lantern
	local soft=Instance.new("PointLight")
	soft.Color,soft.Brightness,soft.Range=rgb(160,176,196),.16,14
	soft.Parent=lantern
	local dust=Instance.new("ParticleEmitter")
	dust.Texture=Fx.GLOW
	dust.Rate=16
	dust.Lifetime=NumberRange.new(2,4)
	dust.Speed=NumberRange.new(.05,.35)
	dust.SpreadAngle=Vector2.new(180,180)
	dust.Size=NumberSequence.new(.035)
	dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.3,.45),NumberSequenceKeypoint.new(1,1)})
	dust.Color=ColorSequence.new(rgb(216,208,190))
	dust.LightInfluence=.6
	local cloud=part(CF(),V(3.4,5,3.4),M.SmoothPlastic,sky)
	cloud.Transparency=1
	dust.Parent=cloud
	root.Parent=workspace

	-- ============================================================ Меченый
	local hero=Puppet.new((assets:FindFirstChild("Meadow")::any).Hero,root)::Puppet.Puppet
	local gear=hero.model:FindFirstChild("Headgear")
	if gear then gear:Destroy() end
	local skull=hero.model:FindFirstChild("Head")
	if skull and skull:IsA("BasePart") then skull.Transparency=1 end
	for _,name in {"LeftHand","RightHand"} do -- перчаток нет, а фонарь рядом: кожу приглушаем
		local palm=hero.model:FindFirstChild(name)
		local skin=palm and palm:FindFirstChildOfClass("SurfaceAppearance")
		if skin then skin.Color=Color3.new(.5,.46,.44) end
	end
	local fists=false
	local clock,drawn=0,0
	-- Где таз: чуть дёргается в такт перехватам.
	local start=-way*HOLD*RUNG-HANDS
	local function hips(t:number):number return start+way*(speed*t+.07*math.sin(t/BEAT*4*math.pi)) end
	-- Где держится кисть или стопа: высота перекладины и насколько отведена от лестницы.
	local function grip(t:number,phase:number,index:number):(number,number)
		local u=t/BEAT+phase
		local c=math.floor(u)
		local f=u-c
		local go=smooth(f,HOLD,1)
		return (way*2*(c+go)+index)*RUNG,math.sin(math.pi*math.clamp((f-HOLD)/(1-HOLD),0,1))
	end
	hero.at=ORIGIN
	hero.step=function()
		local t=clock
		drawn=t
		local pose,leg,rig=hero.pose,hero.rig.leg,hero.rig
		local hip=hips(t)
		local floor=hip-2.75
		hero.at=ORIGIN*CF(0,floor,BODY)
		Puppet.stand(hero,t)
		local sole=(rig.ankle[1]+rig.ankle[2])/2
		pose.hip=V(.05*math.sin(t/BEAT*2*math.pi),2.75-sole,.16)/leg
		local twist=.09*math.sin(t/BEAT*2*math.pi)
		pose.rot[1]=A(rad(-4),twist,0)
		pose.rot[2]=A(rad(-7),-twist*1.6,twist*.5)
		for i=1,2 do
			local s=if i==1 then -1 else 1
			local y,off=grip(t,if i==2 then .06 else .56,FEET+(if i==2 then 0 else -way))
			pose.ankle[i]=V(s*.34,y+.06-floor,LADDER-BODY+.44+.3*off)/leg
			pose.knee[i]=V(s*.85,.35,-1).Unit
			pose.rot[9+i]=A(rad(9+14*off),-s*.12,0)
		end
	end
	hero.arms=function()
		local t=clock
		local base=hips(t)-2.75
		for i=1,2 do
			local s=if i==1 then -1 else 1
			local y,off=grip(t,if i==1 then 0 else .5,if i==1 then 0 else -way)
			local at=V(s*.46,y-base+hero.floor-.13,LADDER-BODY+.34+.34*off)
			hero.hands.target[i]=Body.palm(hero.rig,i,at,V(0,.42-.3*off,-.9),V(-s,.12,0))
			hero.hands.weight[i]=1
			hero.hands.pole[i]=V(s*2.1,at.Y-2.6,.9)
		end
		if not fists then fists=true; HandPose.fist(hero.model,.92) end
	end
	local loop=Run.PreSimulation:Connect(function() Puppet.draw(hero) end)

	-- ============================================================ звук и камера
	local taps={Clips.flat(),Clips.flat()}
	local told=-1
	local function sounds(t:number)
		local beat=math.floor((t/BEAT+.06)*2)
		if beat==told then return end
		told=beat
		if t<.2 or not options.sound then return end
		local list=Steps.Ladder
		taps[beat%2+1].play(Clips.STEPS,list[rng:NextInteger(1,#list)],.62*rng:NextNumber(.8,1.1),rng:NextNumber(.94,1.06))
	end
	local function view(t:number,_dt:number):(CFrame,number)
		clock=t
		sounds(t)
		local now=drawn
		local up=if info.down
			then -64*(1-smooth(t,1,2))-4*smooth(t,1,2)+52*smooth(t,2.7,3.4)*(1-smooth(t,3.9,4.6))-30*smooth(t,4.4,5.4)*(1-smooth(t,6.4,7.4))
			else 56*(1-smooth(t,1.1,2.1))+4*smooth(t,1.1,2.1)+44*smooth(t,3,4.2)
		local aside=9*math.noise(now*.42,3)+6*smooth(t,1.4,2.2)*math.sin(now*1.3)
		local eye=ORIGIN*CF(.05*math.sin(now/BEAT*2*math.pi),hips(now)+2.02,BODY-.12)
		-- наклоняясь, голова уходит вперёд или назад
		local lean=math.clamp(-up/64,-1,1)
		local at=eye*CF(0,.1*math.max(lean,0),-.62*math.max(lean,0)+.1*math.max(-lean,0))*A(0,rad(aside),0)*A(rad(up+1.4*math.sin(now/BEAT*4*math.pi)),0,rad(1.2*math.sin(now/BEAT*2*math.pi)))
		lantern.CFrame=at*CF(.3,.9,3.4)*A(rad(-9),0,0) -- за плечом: близкие руки не должны выгорать
		cloud.CFrame=CF((at*CF(0,0,-1)).Position)
		return at,72
	end
	view(0,0)
	return {
		length=LENGTH,loop=if info.down then LAST else nil,
		ready=function():boolean return true end,
		view=view,
		destroy=function()
			loop:Disconnect()
			for _,v in taps do v.stop() end
			root:Destroy()
		end,
	}
end
return LadderScene
