--!strict
-- Последняя сцена: обычный мир за Зоной. Меченый выходит на холм, садится, ложится в траву и засыпает.
-- Собирается у игрока из заготовок WorldAssets.Meadow (scripts/studio/meadow_set.luau) далеко от карты и убирается после сцены.
-- Время кадров считается по звуку meadow.ogg (scripts/audio/finale.py): музыка входит на девятой секунде.
local Light=require(script.Parent.LightController)
local Rain=require(script.Parent.RainController)
local Fx=require(script.Parent.Fx)
local Body=require(script.Parent.Body)
local Motion=require(script.Parent.Motion)
local SeatPose=require(script.Parent.SeatPose)
local Lighting=game:GetService("Lighting")
local Run=game:GetService("RunService")
local V=Vector3.new
local CF=CFrame.new
local A=CFrame.Angles
local rgb=Color3.fromRGB
local noise=math.noise
local smooth=Motion.smooth

local ORIGIN=CF(0,900,-6200)
local MID=V(0,28.5176,-350.5445) -- середина сетки земли относительно начала луга
local HOUR=9.6
local REST=V(0,0,-7) -- где он ложится
local PATH=33 -- сколько проходит до этого места
local STOP=13.2 -- секунда, когда остановился
local SIT,DOWN=20.2,24.6 -- начал садиться, начал ложиться
local LEAVE=26.6 -- взлетела стрекоза

export type Scene={ready:()->boolean,view:(t:number)->(CFrame,number),light:(on:boolean)->(),destroy:()->()}

local DAY:Light.Look={sun=3.1,exposure=.06,density=.27,haze=.9,glare=.12,offset=.1,rays=.09,bloom=.45,saturation=.06,contrast=.1,
	ambient=rgb(92,102,104),sky=rgb(150,168,176),shift=rgb(60,46,22),air=rgb(196,218,236),decay=rgb(150,182,214),cloud=rgb(255,255,255),tint=rgb(255,252,244)}

-- Высота земли, та же формула, что в scripts/blender/meadow.py.
local function land(x:number,z:number):number
	local h=1.5*math.sin(x*.021+.6)*math.cos(z*.017)+.35*math.sin(x*.07+z*.05)
	h-=17*smooth(-z,22,165)
	h+=74*smooth(-z,270,760)*(.62+.38*math.sin(x*.0062+1.1))+9*smooth(z,50,170)
	return h+26*smooth(math.abs(x),150,520)*(.7+.3*math.sin(z*.011+x*.004))
end

local Meadow={}
-- later: свет луга включит сама сцена (light), до того он только собирается вдали.
function Meadow.new(assets:Instance,later:boolean?):Scene
	local kit=assets:FindFirstChild("Meadow") :: any
	local root=Instance.new("Folder")
	root.Name="ZoneMeadowScene"
	root.Parent=workspace
	local rng=Random.new(7)
	local dead,built=false,false
	local started=os.clock()
	local clock=-3 -- секунда сцены, по ней же идёт поза

	local ground=kit.Ground:Clone()
	ground.CFrame=ORIGIN*CF(MID)*A(0,math.pi,0)
	ground.Parent=root
	local pond=Instance.new("Part")
	pond.Name="Pond"
	pond.Shape=Enum.PartType.Cylinder
	pond.Size=V(.4,232,232)
	pond.CFrame=ORIGIN*CF(14,-15.9,-214)*A(0,0,math.pi/2)
	pond.Material,pond.Color,pond.Reflectance=Enum.Material.SmoothPlastic,rgb(96,146,184),.35
	pond.Anchored,pond.CanCollide,pond.CanQuery,pond.CanTouch,pond.CastShadow=true,false,false,false,false
	pond.Parent=root

	-- ============================================================ растения: порциями, чтобы кадр не вставал
	local swayParts:{BasePart}={}
	local swayBase:{CFrame}={}
	local swayTo:{CFrame}={}
	task.spawn(function()
		local done=0
		local function put(from:any,x:number,z:number,size:number,sink:number,shade:boolean,wind:boolean)
			local t=from:Clone()
			t:ScaleTo(size)
			t:PivotTo(ORIGIN*CF(x,land(x,z)-sink,z)*A(0,rng:NextNumber(0,6.28),0))
			for _,d in t:GetDescendants() do
				if d:IsA("BasePart") then
					d.CastShadow=shade
					if wind then
						table.insert(swayParts,d)
						table.insert(swayBase,d.CFrame)
					end
				end
			end
			t.Parent=root
			done+=1
			if done%70==0 then task.wait() end
		end
		local grass,trees=kit.Grass,kit.Trees
		-- где лежит Меченый и где он прошёл, трава низкая
		local function low(x:number,z:number):number
			local path=if z>REST.Z-1 and z<34 then math.abs(x) else 99
			local bed=(V(x,0,z)-V(0,0,-8.5)).Magnitude
			return math.clamp(math.min(path/2.4,(bed-1.2)/4.2),.3,1)
		end
		for i=1,1500 do
			if dead then return end
			local a,r=rng:NextNumber(0,6.28),1.4+46*math.sqrt(rng:NextNumber())
			local x,z=math.cos(a)*r,-6+math.sin(a)*r
			local k=low(x,z)
			local flower=i%5==0 and k>.45
			local from=if flower then grass[if i%2==0 then "Flower1" else "Flower2"] else grass[if i%3==0 then "Tuft2" else "Tuft1"]
			put(from,x,z,(if flower then rng:NextNumber(.34,.5) else rng:NextNumber(.38,.66))*(.35+.65*k),.12,false,r<24)
		end
		for i=1,620 do
			if dead then return end
			local x,z=rng:NextNumber(-120,120),-52-rng:NextNumber()^1.4*110
			put(grass[if i%6==0 then "Flower2" elseif i%2==0 then "Tuft1" else "Tuft2"],x,z,rng:NextNumber(.8,1.5),.3,false,false)
		end
		-- одинокая берёза у места, пара кустов, дальше лес по склонам и за прудом
		put(trees.Birch1,-17,-27,1.15,.5,true,false)
		put(trees.Birch3,-24,-34,1,.5,true,false)
		put(trees.Bush1,-13.5,-24,.8,.3,true,false)
		put(trees.Bush2,30,-20,.9,.3,true,false)
		put(trees.Oak1,52,-40,.8,.8,true,false)
		local wood={"Birch1","Birch2","Birch3","Oak1","Oak2","Pine1","Pine2","Pine3","Oak2","Pine1"}
		for i=1,330 do
			if dead then return end
			local x,z:number
			if i%3==0 then
				local side=if i%2==0 then 1 else -1
				x=side*(112+rng:NextNumber()^1.3*200)
				z=rng:NextNumber(-300,60)
			else
				x,z=rng:NextNumber(-420,420),-318-rng:NextNumber()^1.4*330
			end
			put(trees[wood[rng:NextInteger(1,#wood)]],x,z,rng:NextNumber(.9,1.5),.9,false,false)
		end
		for i=1,60 do
			if dead then return end
			local a=rng:NextNumber(0,6.28)
			local r=108+rng:NextNumber(0,14)
			put(trees[if i%2==0 then "Bush1" else "Bush2"],14+math.cos(a)*r,-214+math.sin(a)*r,rng:NextNumber(.8,1.5),.3,false,false)
		end
		built=true
	end)
	local swayAt=0
	local function sway(t:number)
		if t-swayAt<1/40 and t>=swayAt then return end
		swayAt=t
		for i,base in swayBase do
			local p=base.Position
			local gust=.5+.5*noise(p.X*.03-t*.35,p.Z*.03,2)
			swayTo[i]=base*CF(0,-1,0)*A((.02+.09*gust)*math.sin(t*2.1+p.X*.5+p.Z*.3),0,.07*gust*math.sin(t*1.7+p.Z*.6))*CF(0,1,0)
		end
		if #swayTo==#swayParts and #swayTo>0 then workspace:BulkMoveTo(swayParts,swayTo,Enum.BulkMoveMode.FireCFrameChanged) end
	end

	-- ============================================================ пыльца, бабочки, стрижи
	local air=Instance.new("Part")
	air.Size=V(46,9,46)
	air.Transparency=1
	air.Anchored,air.CanCollide,air.CanQuery,air.CanTouch,air.CastShadow=true,false,false,false,false
	air.CFrame=ORIGIN*CF(0,5,-8)
	air.Parent=root
	local pollen=Instance.new("ParticleEmitter")
	pollen.Texture=Fx.GLOW
	pollen.Rate=26
	pollen.Lifetime=NumberRange.new(6,11)
	pollen.Speed=NumberRange.new(.2,.7)
	pollen.SpreadAngle=Vector2.new(180,180)
	pollen.Acceleration=V(.12,.02,.05)
	pollen.Size=NumberSequence.new(.07)
	pollen.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,.25),NumberSequenceKeypoint.new(.8,.3),NumberSequenceKeypoint.new(1,1)})
	pollen.Color=ColorSequence.new(rgb(255,250,222))
	pollen.LightEmission=.4
	pollen.Parent=air
	pollen:Emit(70)
	type Wing={parts:{WedgePart},phase:number,beat:number,at:(number)->CFrame,span:number}
	local wings:{Wing}={}
	local function winged(color:Color3,span:number,long:number,beat:number,at:(number)->CFrame)
		local parts={}
		for i=1,2 do
			local w=Instance.new("WedgePart")
			w.Size=V(math.max(.05,span*.03),long,span)
			w.Color,w.Material=color,Enum.Material.SmoothPlastic
			w.Anchored,w.CanCollide,w.CanQuery,w.CanTouch,w.CastShadow=true,false,false,false,false
			w.Parent=root
			parts[i]=w
		end
		table.insert(wings,{parts=parts,phase=rng:NextNumber(0,6.28),beat=beat,at=at,span=span})
	end
	for i,color in {rgb(250,246,236),rgb(244,186,60),rgb(120,160,236),rgb(250,246,236)} do
		local cx,cz=({-3.4,3.8,2.2,-1.6})[i],({-10.5,-6,-12,-4.4})[i]
		winged(color,.13,.15,17,function(t:number):CFrame
			local p=V(cx+noise(t*.33,i)*4.4,1.7+noise(t*.45,i+9)*1.6,cz+noise(t*.31,i+20)*4.4)
			local q=V(cx+noise(t*.33+.05,i)*4.4,1.7,cz+noise(t*.31+.05,i+20)*4.4)
			local way=(q-p)*V(1,0,1)
			return ORIGIN*CFrame.lookAt(p+V(0,land(p.X,p.Z)+math.abs(math.sin(t*5+i))*.12,0),p+V(0,land(p.X,p.Z),0)+(if way.Magnitude>.001 then way.Unit else V(0,0,-1)))
		end)
	end
	for i=1,7 do
		winged(rgb(34,36,44),2.1,.7,9,function(t:number):CFrame
			local a=t*(.2+i*.013)+i*.9
			local r=46+i*7
			local p=V(math.cos(a)*r,34+i*3.4+math.sin(t*.4+i)*4,-90+math.sin(a)*r)
			return ORIGIN*CFrame.lookAt(p,p+V(-math.sin(a),.08*math.cos(t*.4+i),math.cos(a)))*A(0,0,.35)
		end)
	end
	-- Стрекоза сидит на стебле у его плеча и взлетает, когда он ложится. По два узких крыла с каждой стороны, тело из члеников.
	local stem=V(3.1,0,-9.2)
	local function dragon(t:number):CFrame
		local sit=ORIGIN*V(stem.X,land(stem.X,stem.Z)+1.85,stem.Z)
		local q=math.max(0,t-LEAVE)
		local rise=smooth(q,0,1.2)
		-- сперва зависает, потом уходит вверх рывками
		local dart=smooth(q,2.6,3.6)*1.2+smooth(q,4.6,5.4)*2.2+smooth(q,7,16)*9
		local p=V(noise(t*.9,3)*.5*rise-.9*rise-dart*.5,.55*rise+dart*.8+noise(t*1.3,7)*.35*rise,noise(t*.8,5)*.6*rise-dart*.9)
		return CFrame.lookAt(sit+p,sit+p+V(-.6,.15+.25*rise,-1))*A(0,noise(t*.5,11)*.5*rise,0)
	end
	local SCALE=.46
	type Bit={part:Part,at:CFrame,wing:number,phase:number}
	local bits:{Bit}={}
	local function bit(size:Vector3,at:CFrame,color:Color3,shape:Enum.MeshType?,wing:number?,phase:number?)
		local p=Instance.new("Part")
		p.Size=V(.05,.05,.05):Max(size*SCALE)
		p.Material,p.Color,p.Reflectance=Enum.Material.SmoothPlastic,color,.12
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType=shape or Enum.MeshType.Sphere
		mesh.Scale=size*SCALE/p.Size
		mesh.Parent=p
		if wing then p.Transparency,p.Reflectance=.5,.25 end
		p.Parent=root
		table.insert(bits,{part=p,at=CFrame.new(at.Position*SCALE)*at.Rotation,wing=wing or 0,phase=phase or 0})
	end
	bit(V(.17,.19,.34),CF(0,0,-.1),rgb(36,92,104)) -- грудь
	bit(V(.13,.13,.12),CF(0,.01,-.31),rgb(30,60,58))
	for i=1,7 do -- брюшко: тонкие членики, голубые с тёмными перехватами
		local w=if i==7 then .085 else .1-.006*i
		bit(V(w,w,.115),CF(0,-.004*i,.02+i*.098),if i%2==0 then rgb(24,60,78) else rgb(52,138,170))
	end
	for side=-1,1,2 do
		bit(V(.12,.13,.13),CF(side*.065,.03,-.32),rgb(74,128,96)) -- глаза
		for pair=0,1 do
			bit(V(.74,.012,if pair==0 then .14 else .18),CF(side*.04,.09,-.19+pair*.13)*A(0,side*math.rad(if pair==0 then -9 else 10),0),
				rgb(222,236,238),nil,side,pair*1.6)
		end
		for leg=0,2 do bit(V(.014,.13,.014),CF(side*.05,-.12,-.2+leg*.07)*A(0,0,side*.5),rgb(24,34,34),Enum.MeshType.Brick) end
	end
	do -- травинка, на которой она сидит
		local foot=ORIGIN*V(stem.X+.14,land(stem.X,stem.Z)-.1,stem.Z+.1)
		local top=dragon(0)*V(0,-.18*SCALE,-.1*SCALE)
		local from=foot
		for i=1,6 do -- к верху тоньше, под стрекозой чуть клонится
			local k=i/6
			local to=foot:Lerp(top,k)+(ORIGIN.RightVector*.16+ORIGIN.LookVector*.08)*math.sin(math.pi*k)
			local stalk=Instance.new("Part")
			stalk.Size=V(.034-.018*k,.034-.018*k,(to-from).Magnitude+.02)
			stalk.CFrame=CFrame.lookAt((to+from)/2,to)
			stalk.Material,stalk.Color=Enum.Material.SmoothPlastic,rgb(96,132,52):Lerp(rgb(150,156,84),k)
			stalk.Anchored,stalk.CanCollide,stalk.CanQuery,stalk.CanTouch,stalk.CastShadow=true,false,false,false,false
			stalk.Parent=root
			from=to
		end
	end
	local function fly(t:number)
		local d=dragon(t)
		local wake=smooth(t,LEAVE-.5,LEAVE) -- сидит, распластав крылья, перед взлётом они начинают дрожать
		for _,b in bits do
			if b.wing==0 then
				b.part.CFrame=d*b.at
			else
				local swing=math.rad(6)+math.sin(t*88+b.phase)*.62*wake
				b.part.CFrame=d*b.at*A(0,0,b.wing*swing)*CF(b.wing*.37*SCALE,0,0)
			end
		end
		for _,w in wings do
			local at=w.at(t)
			local up=math.sin(t*w.beat+w.phase)*.85+.25
			if w.span>1 then up*=math.clamp(noise(t*.7,w.phase)*4+.6,.12,1) end -- стрижи то машут, то парят
			for i,part in w.parts do
				local side=if i==1 then -1 else 1
				-- клин лежит плашмя: широкий край у тела, острый наружу и назад
				part.CFrame=at*A(0,0,side*up)*CFrame.fromMatrix(V(side*w.span/2,0,0),V(0,side,0),V(0,0,-1),V(-side,0,0))
			end
		end
	end

	-- ============================================================ Меченый
	local hero=kit.Hero:Clone()
	local torso=hero:FindFirstChild("HumanoidRootPart") :: BasePart
	local human=hero:FindFirstChildOfClass("Humanoid") :: Humanoid
	human.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
	human.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
	human.EvaluateStateMachine=false
	torso.Anchored=true
	local gear=hero:FindFirstChild("Headgear")
	local mask=gear and gear:FindFirstChild("mask_canvas")
	local hood=gear and gear:FindFirstChild("hood_canvas") :: BasePart?
	if mask then mask:Destroy() end
	local rig=Body.build(hero,torso,human)
	local floor=-(torso.Size.Y/2+human.HipHeight)
	hero.Parent=root
	local face=V(0,0,0) -- где голова, для камеры
	local walk,idle=Motion.clip("mxWalk"),Motion.clip("idle")
	local function place(t:number):number
		local pace=(rig and rig.leg or 2)*walk.speed*.98
		-- шаг ровный, последние полторы секунды замедляется
		local left=if t<STOP-1.5 then (STOP-.75-t)*pace else pace*.75*(math.clamp(STOP-t,0,1.5)/1.5)^2
		local z=math.min(REST.Z+left,REST.Z+PATH+20)
		torso.CFrame=ORIGIN*CF(0,land(0,z)-floor,z)
		return z
	end
	local pose=Motion.pose()
	local options:Body.Options={floor=floor,base=CFrame.identity,chestWeight=0,head=nil,headWeight=0,push=CFrame.identity,pushBody=0,pushHead=0,
		turn=0,lift={0,0},slope={CFrame.identity,CFrame.identity}}
	local hands:Body.Hands={target={},pole={V(-2,0,0),V(2,0,0)},weight={0,0}}
	local SEAT:SeatPose.Seat={log=false,at=V(0,0,.55)}
	local function lie(r:Body.Rig,w:number,t:number)
		local leg=r.leg
		local sole=(r.ankle[1]+r.ankle[2])/2
		local breath=math.sin(t*(if t>44 then 1.15 else 1.5))
		pose.hip=pose.hip:Lerp(V(0,.52-sole,.5)/leg,w)
		pose.ankle[1]=pose.ankle[1]:Lerp(V(-.42,.05,.5-r.reach*.985)/leg,w)
		pose.ankle[2]=pose.ankle[2]:Lerp(V(.5,0,.5-r.reach*.66)/leg,w)
		pose.knee[1]=pose.knee[1]:Lerp(V(-.3,1,-.1).Unit,w)
		pose.knee[2]=pose.knee[2]:Lerp(V(.22,1,-.1).Unit,w)
		pose.rot[10]=pose.rot[10]:Lerp(A(math.rad(58),0,0)*A(0,.35,0),w)
		pose.rot[11]=pose.rot[11]:Lerp(A(0,-.15,0),w)
		pose.rot[1]=pose.rot[1]:Lerp(A(math.rad(86),0,0),w)
		pose.rot[2]=pose.rot[2]:Lerp(A(math.rad(2+.9*breath),0,0),w)
		-- под конец голова тихо склоняется набок
		pose.rot[3]=pose.rot[3]:Lerp(A(math.rad(-9),0,0)*A(0,math.rad(26)*smooth(t,45,48.5),0),w)
	end
	local function act(t:number)
		if not rig then return end
		local r=rig::Body.Rig
		place(t)
		local go=1-smooth(t,STOP-1.1,STOP+.1)
		Motion.mix(pose,idle,t/idle.length,1)
		Motion.mix(pose,walk,t/walk.length,go)
		for i=1,2 do options.lift[i]=0 end
		-- поднимает лицо к солнцу, потом оглядывает долину
		local lookUp=smooth(t,14.2,15.8)*(1-smooth(t,18,19.6))
		local turnTo=math.rad(24)*smooth(t,16.4,17.4)-math.rad(40)*smooth(t,17.8,19)+math.rad(16)*smooth(t,19.6,20.6)
		options.head=A(0,turnTo,0)*A(math.rad(24)*lookUp,0,0)
		options.headWeight=smooth(t,13.6,14.6)*(1-smooth(t,20.4,21.6))*.9
		local sit=smooth(t,SIT,SIT+2.3)
		local down=smooth(t,DOWN,DOWN+3)
		if sit>0 then SeatPose.apply(pose,r,SEAT,1,t,sit) end
		if down>0 then lie(r,down,t) end
		local _,chest=Body.trunk(r,pose,options)
		if sit>0 then
			-- сперва руки на коленях, потом опора позади, лёжа левая на груди, правая в траве
			local calmL,calmR=SeatPose.hands(r,0,0)
			local prop=smooth(t,DOWN-.7,DOWN+.3)
			local rest=smooth(t,DOWN+1.6,DOWN+3.6)
			local bedL=Body.palm(r,1,chest*V(-.1,-.62,-.98),V(1,-.12,0),V(.1,0,-1))
			local bedR=Body.palm(r,2,V(1.75,floor+.4,1.1),V(.35,.02,-1),V(1,.35,0))
			for i,goal in {calmL,calmR} do
				local side=if i==1 then -1 else 1
				local back=Body.palm(r,i,V(side*1.15,floor+.36,1.55),V(side*.3,-.15,1),V(-side,0,.2))
				hands.target[i]=goal:Lerp(back,prop):Lerp(if i==1 then bedL else bedR,rest)
				hands.weight[i]=smooth(t,SIT+.5,SIT+2.2)
				hands.pole[i]=(chest*V(side*2.2,-1.6,.5)):Lerp(V(side*2.4,floor+.8,1.6),math.max(prop,rest))
			end
		else
			hands.weight[1],hands.weight[2]=0,0
		end
		Body.arms(r,pose,chest,hands)
	end
	local loop=Run.PreSimulation:Connect(function() act(clock) end)

	-- ============================================================ небо и свет
	local theirs:Sky?=nil
	local mine=kit.MeadowSky:Clone()
	local weather=Light.clear()
	local shining=false
	local function light(on:boolean)
		if on==shining then return end
		shining=on
		if on then
			theirs=Lighting:FindFirstChildOfClass("Sky")
			if theirs then theirs.Parent=nil end
			mine.Parent=Lighting
			Light.stage(function() return DAY,weather,HOUR,0 end)
			Rain.hold("Clear")
		else
			Light.stage(nil)
			Rain.hold(nil)
			mine.Parent=nil
			if theirs then theirs.Parent=Lighting end
		end
	end
	if not later then light(true) end

	-- ============================================================ кадры
	local function at(x:number,up:number,z:number):Vector3 return ORIGIN*V(x,land(x,z)+up,z) end
	local function ease(t:number,a:number,b:number):number return smooth(t,a,b) end
	local function view(t:number):(CFrame,number)
		clock=t
		sway(t)
		fly(t)
		local head=hero:FindFirstChild("Head") :: BasePart
		face=head.Position
		local drift=V(noise(t*.2,1),noise(t*.23,5),noise(t*.17,9))*.1
		if hood then hood.Transparency=if t<11.2 then 0 else 1 end -- к солнцу он уже без капюшона
		if t<11.2 then
			-- со спины: он идёт к краю холма, впереди открывается долина
			local z=torso.CFrame.Position.Z-ORIGIN.Position.Z
			local k=ease(t,0,11.2)
			local from=at(2.6-1.1*k,2.7+4.1*k,z+11.5-1*k)+drift
			return CFrame.lookAt(from,at(-.5,3.6-1.6*k,z-16)),46
		elseif t<19.7 then
			-- лицо: остановился, поднял голову к солнцу
			local k=ease(t,11.2,19.7)
			local from=at(-3.4+.8*k,3.9,-14.2+.6*k)+drift*.7
			return CFrame.lookAt(from,face+V(.5-.3*k,-.35,0)),38
		elseif t<29.4 then
			-- сбоку, сквозь траву: садится и ложится
			local k=ease(t,19.7,29.4)
			local from=at(9.4-1.6*k,3.1-1.2*k,-11.5+.8*k)+drift*.6
			return CFrame.lookAt(from,at(0,2.5-1.7*k,-7.2+.4*k)),40
		elseif t<48.4 then
			-- сверху: лицо, потом камера медленно поднимается
			local k=ease(t,29.4,48.4)
			local lift=4.4+13*k*k
			local middle=face:Lerp(torso.Position,.25+.35*k)*V(1,0,1)+V(0,at(0,.7,-7).Y,0)
			local from=middle+V(.4*(1-k),lift,.5)
			local turn=.5*k-.15
			return CFrame.lookAt(from,middle,V(math.sin(turn),0,math.cos(turn))),44
		end
		-- луг целиком, взгляд уходит в небо
		local k=ease(t,48.4,60)
		local from=at(5,7+9*k,17+9*k)+drift
		return CFrame.lookAt(from,from+V(-.16,-.2+.62*ease(t,51.5,60),-1)),52
	end
	view(0)

	return {
		ready=function() return built or os.clock()-started>12 end,
		view=view,
		light=light,
		destroy=function()
			dead=true
			loop:Disconnect()
			light(false)
			mine:Destroy()
			root:Destroy()
		end,
	}
end
return Meadow
