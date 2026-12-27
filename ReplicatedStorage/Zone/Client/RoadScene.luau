--!strict
-- Дорога смерти: ночная сцена меню и вступления. Собирается у игрока из заготовок WorldAssets.Road
-- (scripts/studio/death_road.luau) далеко от карты и убирается, когда меню закрыто. Сервер о ней не знает.
local Light=require(script.Parent.LightController)
local Rain=require(script.Parent.RainController)
local Fx=require(script.Parent.Fx)
local Content=game:GetService("ContentProvider")
local V=Vector3.new
local CF=CFrame.new
local rgb=Color3.fromRGB
local noise=math.noise

local CONE="rbxassetid://113386170281363" -- луч фары, мягкий поперёк (art/fx/cone.png)
local ORIGIN=CF(0,900,5200)
local TILE=160
local FIRST,LAST=2,-7 -- номера отрезков дороги вдоль Z
local LANE,GROUND=5.4,.38
local SPEED=45 -- вступление, stud/с
local PASS=8.3 -- секунда звука, когда грузовик проходит мимо первой камеры
local STRIKE=27 -- секунда удара молнии (IntroLines.strike)
local SLOW=34 -- проезд в меню
local STAND=-200 -- где стоит камера меню
local NIGHT=.4 -- час на часах, пока идёт сцена

export type Scene={
	ready:()->boolean,
	title:(dt:number,quiet:boolean)->(CFrame,number,string?),
	road:(t:number)->(CFrame,number),
	flash:(power:number)->(),
	level:()->number,
	destroy:()->(),
}
type Piece={part:BasePart,rel:CFrame,hub:CFrame?,wiper:number?,hand:CFrame?}

local CALM:Light.Look={sun=1.2,exposure=1.2,density=.4,haze=2.2,glare=0,offset=.04,rays=0,bloom=.6,saturation=-.22,contrast=.12,
	ambient=rgb(46,54,68),sky=rgb(84,99,124),shift=Color3.new(),air=rgb(40,48,61),decay=rgb(18,22,30),cloud=rgb(78,88,106),tint=rgb(214,226,238)}
local LIT:Light.Look={sun=4.2,exposure=1.5,density=.36,haze=2.2,glare=0,offset=.02,rays=0,bloom=.9,saturation=-.42,contrast=.24,
	ambient=rgb(84,94,116),sky=rgb(150,166,196),shift=Color3.new(),air=rgb(112,124,148),decay=rgb(60,68,86),cloud=rgb(178,190,216),tint=rgb(220,230,244)}

-- Высота земли у дороги, та же формула, что в scripts/blender/road.py, без мелких волн.
local function land(x:number):number
	local a=math.abs(x)
	return .2-.25*math.clamp((a-13)/4,0,1)-2.6*math.exp(-((a-23.5)/3.6)^2)+math.clamp((a-27)/40,0,1)*2.2+math.max(0,a-70)*.07
end

local Road={}
function Road.new(assets:Instance):Scene
	local kit=assets:FindFirstChild("Road") :: any
	local root=Instance.new("Folder")
	root.Name="ZoneRoadScene"
	root.Parent=workspace
	local rng=Random.new(1986)
	local dead=false
	local built=false
	local started=os.clock()

	-- ============================================================ грузовик
	local truck=kit.Truck:Clone()
	local pieces:{Piece}={}
	local parts:{BasePart}={}
	local frames:{CFrame}={}
	for _,d in truck:GetDescendants() do
		if d:IsA("BasePart") then
			local hub=d:GetAttribute("Hub")
			local place=d.CFrame
			local piece:Piece={part=d,rel=place}
			if typeof(hub)=="CFrame" then
				piece.rel=hub:ToObjectSpace(place)
				piece.hub=hub
				if d.Name:find("^Wiper") then piece.wiper=if d.Name=="Wiper1" then 1 else .92 end
			elseif d.Name=="LeftHand" and (d.Parent::Instance).Name=="Marked" then
				piece.hand=place
			end
			table.insert(pieces,piece)
			table.insert(parts,d)
		end
	end
	local rig=Instance.new("Part") -- невидимая основа для фар, брызг и лучей
	rig.Name="Rig"
	rig.Size=V(1,1,1)
	rig.Transparency=1
	rig.Anchored,rig.CanCollide,rig.CanQuery,rig.CanTouch,rig.CastShadow=true,false,false,false,false
	rig.Parent=truck
	local function point(at:CFrame):Attachment
		local a=Instance.new("Attachment")
		a.CFrame=at
		a.Parent=rig
		return a
	end
	local glows:{ImageLabel}={}
	for _,x in {-2.72,2.72} do
		local lamp=point(CF(x,3.4,-3.75)*CFrame.Angles(math.rad(-3.5),0,0))
		local spot=Instance.new("SpotLight")
		spot.Color=rgb(255,206,142)
		spot.Angle=64
		spot.Range=60
		spot.Brightness=1.9
		spot.Shadows=true
		spot.Parent=lamp
		local cone=Instance.new("Beam")
		cone.Attachment0=lamp
		cone.Attachment1=point(CF(x*1.5,1.8,-46))
		cone.Width0,cone.Width1=1,13
		cone.Texture=CONE
		cone.TextureMode=Enum.TextureMode.Stretch
		cone.FaceCamera=true
		cone.LightEmission,cone.LightInfluence=.8,0
		cone.Color=ColorSequence.new(rgb(255,196,122))
		cone.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.8),NumberSequenceKeypoint.new(.35,.94),NumberSequenceKeypoint.new(1,1)})
		cone.Parent=rig
		local board=Instance.new("BillboardGui")
		board.Size=UDim2.fromScale(9,9)
		board.StudsOffset=V(0,0,1.2)
		board.LightInfluence=0
		board.Brightness=1.1
		board.MaxDistance=2000
		board.Adornee=lamp
		local glow=Instance.new("ImageLabel")
		glow.Size=UDim2.fromScale(1,1)
		glow.BackgroundTransparency=1
		glow.Image=Fx.GLOW
		glow.ImageColor3=rgb(255,204,140)
		glow.Parent=board
		board.Parent=rig
		table.insert(glows,glow)
	end
	local tail=Instance.new("PointLight")
	tail.Color=rgb(255,40,20)
	tail.Range,tail.Brightness,tail.Shadows=10,.7,true
	tail.Parent=point(CF(0,2.6,20.8))
	local dash=Instance.new("PointLight") -- зелёная подсветка приборов на маске водителя
	dash.Color=rgb(176,206,142)
	dash.Range,dash.Brightness,dash.Shadows=5,.7,true
	dash.Parent=point(CF(-1.43,6.1,2.75))
	local cold=Instance.new("PointLight") -- отсвет неба в кузове, горит только в своём кадре
	cold.Color=rgb(176,200,236)
	cold.Range,cold.Brightness,cold.Shadows=13,.6,true
	cold.Enabled=false
	cold.Parent=point(CF(-1.5,10.5,17.5))
	for _,x in {-3.1,3.1} do
		for _,z in {0,12.9} do
			local spray=Instance.new("ParticleEmitter")
			spray.Texture=Fx.PUFF
			spray.Color=ColorSequence.new(rgb(170,180,190))
			spray.LightInfluence=.9
			spray.Rate=34
			spray.Lifetime=NumberRange.new(.35,.8)
			spray.Speed=NumberRange.new(4,11)
			spray.SpreadAngle=Vector2.new(22,22)
			spray.Acceleration=V(0,-9,0)
			spray.Drag=1.5
			spray.Rotation=NumberRange.new(0,360)
			spray.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.6),NumberSequenceKeypoint.new(1,3.6)})
			spray.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.72),NumberSequenceKeypoint.new(1,1)})
			spray.EmissionDirection=Enum.NormalId.Back
			spray.Parent=point(CF(x,.5,z+1.4)*CFrame.Angles(math.rad(28),0,0))
		end
	end
	truck.Parent=root

	local function drive(z:number,clock:number,twitch:number)
		local base=ORIGIN*CF(LANE,GROUND,z)
		local bump=noise(clock*3.1,1)*.16+noise(clock*8.5,5)*.05
		local body=base*CF(0,bump,0)*CFrame.Angles(noise(clock*2.4,9)*.018,noise(clock*.7,3)*.008,noise(clock*2.9,14)*.028)
		local spin=CFrame.Angles(z/1.787,0,0) -- едет в -Z
		for i,p in pieces do
			local hub=p.hub
			if p.wiper then
				local swing=.5-.5*math.cos(clock*math.pi/.9*p.wiper)
				frames[i]=body*(hub::CFrame)*CFrame.Angles(0,0,math.rad(58-104*swing))*p.rel
			elseif hub then
				frames[i]=base*CF(0,noise(clock*7,hub.X*9,hub.Z)*.05,0)*hub*spin*p.rel
			elseif p.hand then
				frames[i]=body*p.hand*CFrame.Angles(math.rad(-48*twitch),0,math.rad(14*twitch))
			else
				frames[i]=body*p.rel
			end
		end
		workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
		rig.CFrame=body
		-- блик фары виден только спереди
		local cam=workspace.CurrentCamera
		if cam then
			local facing=(cam.CFrame.Position-body.Position).Unit:Dot(body.LookVector)
			local k=math.clamp(facing,0,1)^2.5
			for _,g in glows do g.ImageTransparency=1-.6*k end
		end
	end
	local function park() truck:PivotTo(ORIGIN*CF(0,-400,0)); rig.CFrame=ORIGIN*CF(0,-400,0) end

	-- ============================================================ брызги на асфальте перед камерой
	local wet=Instance.new("Part")
	wet.Name="Splashes"
	wet.Size=V(26,.2,46)
	wet.Transparency=1
	wet.Anchored,wet.CanCollide,wet.CanQuery,wet.CanTouch,wet.CastShadow=true,false,false,false,false
	wet.Parent=root
	local drops=Instance.new("ParticleEmitter")
	drops.Texture=Fx.GLOW
	drops.EmissionDirection=Enum.NormalId.Top
	drops.Rate=420
	drops.Lifetime=NumberRange.new(.1,.2)
	drops.Speed=NumberRange.new(1,3)
	drops.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(1,.42)})
	drops.Squash=NumberSequence.new(-.6)
	drops.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,1)})
	drops.Color=ColorSequence.new(rgb(190,204,218))
	drops.LightInfluence=.8
	drops.Parent=wet
	local function follow(cam:CFrame)
		local to=ORIGIN:PointToObjectSpace(cam.Position+cam.LookVector*V(1,0,1)*20)
		wet.CFrame=ORIGIN*CF(0,.4,to.Z)
	end

	-- ============================================================ молния
	local power,since=0,0
	local bolts:{{gone:number,folder:Folder}}={}
	local function flash(p:number) power,since=p,os.clock() end
	-- Двойной разряд, потом медленное угасание.
	local function level():number
		local t=os.clock()-since
		if power<=0 or t>1.2 then return 0 end
		local k=if t<.06 then 1 elseif t<.12 then .25 elseif t<.2 then .9 else .9*math.exp(-(t-.2)*6)
		return k*power
	end
	local function bolt(from:Vector3,to:Vector3,width:number,life:number)
		local folder=Instance.new("Folder")
		folder.Name="Bolt"
		local host=Instance.new("Part")
		host.Transparency=1
		host.Size=V(1,1,1)
		host.Anchored,host.CanCollide,host.CanQuery,host.CanTouch=true,false,false,false
		host.CFrame=CF(from)
		host.Parent=folder
		local function line(a:Vector3,b:Vector3,w:number,steps:number,wild:number,branches:number)
			local last:Attachment?=nil
			local gap=(b-a).Magnitude
			for i=0,steps do
				local at=a:Lerp(b,i/steps)
				if i>0 and i<steps then at+=V(rng:NextNumber(-1,1),rng:NextNumber(-.4,.4),rng:NextNumber(-1,1))*gap*wild end
				local node=Instance.new("Attachment")
				node.Parent=host
				node.WorldPosition=at
				if last then
					for layer=1,2 do
						local beam=Instance.new("Beam")
						beam.Attachment0,beam.Attachment1=last,node
						beam.FaceCamera=true
						beam.LightEmission,beam.LightInfluence=1,0
						beam.Brightness=if layer==1 then 6 else 2
						local size=w*(1-.5*i/steps)*(if layer==1 then 1 else 7)
						beam.Width0,beam.Width1=size,size
						beam.Texture=if layer==1 then "" else CONE
						beam.TextureMode=Enum.TextureMode.Stretch
						beam.Color=ColorSequence.new(if layer==1 then rgb(236,242,255) else rgb(140,170,255))
						beam.Transparency=NumberSequence.new(if layer==1 then 0 else .72)
						beam.Parent=host
					end
				end
				if branches>0 and i>1 and i<steps-1 and rng:NextNumber()<branches/steps then
					local way=(b-a).Unit*gap*rng:NextNumber(.12,.3)+V(rng:NextNumber(-1,1),0,rng:NextNumber(-1,1))*gap*.2
					line(at,at+way,w*.45,5,.09,0)
				end
				last=node
			end
		end
		line(from,to,width,16,.035,5)
		folder.Parent=root
		table.insert(bolts,{gone=os.clock()+life,folder=folder})
	end
	local function sweep()
		for i=#bolts,1,-1 do
			if os.clock()>bolts[i].gone then bolts[i].folder:Destroy(); table.remove(bolts,i) end
		end
	end

	-- ============================================================ дорога, лес, столбы: по отрезку за кадр
	task.spawn(function()
		local wood={"Pine1","Pine2","Pine3","Pine1","Pine2","Dead1","Dead2","Dead3","Birch1","Birch2"}
		local low={"Weed1","Weed2","Tuft1","Tuft2","Weed1","Tuft1","Bush1","Bush2"}
		local function plant(parent:Instance,name:string,x:number,z:number,size:number,sink:number,shade:boolean)
			local t=kit.Trees[name]:Clone()
			t:ScaleTo(size)
			t:PivotTo(ORIGIN*CF(x,land(x)-sink,z)*CFrame.Angles(0,rng:NextNumber(0,6.28),0))
			if not shade then for _,d in t:GetDescendants() do if d:IsA("BasePart") then d.CastShadow=false end end end
			t.Parent=parent
		end
		local last:{Attachment}={}
		for tile=FIRST,LAST,-1 do
			if dead then return end
			local group=Instance.new("Folder")
			local middle=tile*TILE
			local ground=kit.Segment:Clone()
			ground:PivotTo(ORIGIN*CF(0,0,middle))
			ground.Parent=group
			for i=1,46 do
				local side=if i%2==0 then 1 else -1
				local a=30+rng:NextNumber()^1.5*100
				plant(group,wood[rng:NextInteger(1,#wood)],side*a,middle+rng:NextNumber(-80,80),rng:NextNumber(.8,1.35),.9,a<48)
			end
			for i=1,44 do
				local side=if i%2==0 then 1 else -1
				local name=low[rng:NextInteger(1,#low)]
				local a=if name:find("Bush") then rng:NextNumber(27,40) else 15.5+rng:NextNumber()^1.4*18
				plant(group,name,side*a,middle+rng:NextNumber(-80,80),rng:NextNumber(.7,1.2),.25,false)
			end
			for i=1,2 do
				local z=middle+80-i*80+20
				local pole=kit.Posts.Pole:Clone()
				pole:PivotTo(ORIGIN*CF(-19.5,land(19.5)-.6,z)*CFrame.Angles(math.rad(rng:NextNumber(-3,3)),0,math.rad(rng:NextNumber(-4,4))))
				pole.Parent=group
				local host=pole:FindFirstChildWhichIsA("BasePart",true) :: BasePart
				for w,x in {-1.7,1.7} do
					local node=Instance.new("Attachment")
					node.Parent=host
					node.WorldCFrame=pole:GetPivot()*CF(x,20.6,0)*CFrame.Angles(0,0,math.rad(-90))
					local before=last[w]
					if before then
						local wire=Instance.new("Beam")
						wire.Attachment0,wire.Attachment1=before,node
						wire.CurveSize0,wire.CurveSize1=5,-5 -- провис
						wire.Width0,wire.Width1=.09,.09
						wire.FaceCamera=true
						wire.Segments=12
						wire.Color=ColorSequence.new(rgb(12,13,15))
						wire.LightInfluence=0
						wire.Parent=host
					end
					last[w]=node
				end
			end
			group.Parent=root
			task.wait()
		end
		local sign=kit.Posts.Sign:Clone()
		sign:PivotTo(ORIGIN*CF(-16.4,land(16.4),STAND+38)*CFrame.Angles(0,math.rad(-14),math.rad(5)))
		sign.Parent=root
		pcall(function() Content:PreloadAsync({truck}) end)
		built=true
	end)

	-- ============================================================ свет и дождь
	local passing=false
	Light.stage(function()
		local k=math.clamp(level(),0,1.4)
		return Light.mix(CALM,LIT,math.min(k,1)),Light.storm(),NIGHT,math.max(0,k-1)*2
	end)
	Rain.hold("HeavyStorm")
	park()

	-- ============================================================ меню
	local clock=0
	local nextRun,runFrom=7,0
	local nextFlash=2.5
	local rolls=0
	local function title(dt:number,quiet:boolean):(CFrame,number,string?)
		clock+=dt
		local cue:string?=nil
		if clock>=nextFlash then
			nextFlash=clock+rng:NextNumber(6,15)
			rolls+=1
			local far=rng:NextNumber()
			flash(1-.55*far)
			if far<.6 then
				local x,z=rng:NextNumber(-330,60),STAND+rng:NextNumber(380,620)
				bolt((ORIGIN*CF(x+rng:NextNumber(-60,60),300,z)).Position,(ORIGIN*CF(x,8,z)).Position,1.5,.32)
			end
			cue=if far<.3 then "near" elseif far<.65 then "roll" else "far"
		end
		if not passing and clock>=nextRun and not quiet then passing=true; runFrom=clock end
		if passing then
			local z=340-(clock-runFrom)*SLOW
			drive(z,clock,0)
			local before=z+dt*SLOW
			local start=STAND+7*SLOW
			if before>start and z<=start then cue="truck" end
			if z<STAND-420 then passing=false; nextRun=clock+rng:NextNumber(18,32); park() end
		end
		sweep()
		local sway=V(noise(clock*.21,1)*.35,noise(clock*.27,4)*.16,0)
		local at=ORIGIN*V(14.2,2.9,STAND)+sway
		local look=ORIGIN*V(4+noise(clock*.13,8)*1.2,7.2+noise(clock*.17,2)*.5,STAND+60)
		local cam=CFrame.lookAt(at,look)*CFrame.Angles(0,0,noise(clock*.19,6)*.012)
		follow(cam)
		return cam,50,cue
	end

	-- ============================================================ вступление: кадры по времени звука
	local fired:{[number]:boolean}={}
	local FLASHES={{.55,.7},{8.15,.75},{12.9,.45},{18.2,1},{23.2,.9}}
	local function road(t:number):(CFrame,number)
		for i,f in FLASHES do
			if t>=f[1] and not fired[i] then
				fired[i]=true
				if t-f[1]<.4 then
					flash(f[2])
					if i==2 then bolt((ORIGIN*CF(-60,300,250)).Position,(ORIGIN*CF(-90,6,260)).Position,1.4,.3) end
				end
			end
		end
		local z=-SPEED*(t-PASS)
		local twitch=if t>19.7 and t<20.6 then math.abs(math.sin((t-19.7)*math.pi/.45))*(1-(t-19.7)/1.1) else 0
		drive(z,t,twitch)
		local here=ORIGIN*CF(LANE,GROUND,z)
		if t>=26.62 and not fired[9] then
			fired[9]=true
			flash(.42) -- небо остаётся тёмным, чтобы разряд было видно
			for i,x in {-16,9} do bolt(here*V(x,150,14),here*V(0,9.2,6),if i==1 then .55 else .3,1) end
			local burst=Instance.new("PointLight")
			burst.Color=rgb(190,210,255)
			burst.Range,burst.Brightness=60,7
			burst.Parent=point(CF(0,14,0))
		end
		sweep()
		cold.Enabled=t>=16.55 and t<21.1
		local shake=V(noise(t*5,1),noise(t*6,7),noise(t*4,3))
		local cam:CFrame
		local fov:number
		if t<9.5 then
			-- обочина: грузовик выходит из дождя и проносится мимо
			local at=ORIGIN*V(-6.2,1.7,-4)+shake*.05*math.clamp(1-math.abs(t-PASS)/1.5,.2,1)*3
			local target=here*V(0,4.5,2)
			local calm=ORIGIN*V(2.5,4.5,60)
			cam=CFrame.lookAt(at,calm:Lerp(target,math.clamp((t-5.5)/1.8,0,1)))
			fov=44+10*math.clamp((t-6.8)/1.5,0,1)
		elseif t<16.55 then
			-- вдоль борта: кабина, колёса, вода из-под шин
			local k=(t-9.5)/7.05
			k=k*k*(3-2*k)
			local at=V(-13.5,2.4,-13):Lerp(V(-11.5,3.3,17),k)
			local look=V(-1,4.6,-1):Lerp(V(-1.5,4.2,8),k)
			cam=here*CFrame.lookAt(at+shake*.12,look)
			fov=48
		elseif t<21.1 then
			-- кузов: тела под дождём, рука Меченого
			local k=(t-16.55)/4.55
			k=k*k*(3-2*k)
			local at=V(2.6,12.6,24.5):Lerp(V(-.7,8.1,19.9),k)
			local look=V(.4,5.6,12):Lerp(V(-.1,5,16.4),k)
			cam=here*CFrame.lookAt(at+shake*.09,look)
			fov=50-6*k
		elseif t<23.95 then
			-- водитель за дворниками
			local k=(t-21.1)/2.85
			cam=here*CFrame.lookAt(V(.5,7.95,-3.6):Lerp(V(-.75,7.65,-1.9),k)+shake*.05,V(-1.35,7.25,5))
			fov=42
		else
			-- навстречу фарам
			local spot=-SPEED*(STRIKE-PASS)-21
			local at=ORIGIN*V(1.4,1.25,spot)+shake*.03
			cam=CFrame.lookAt(at,ORIGIN*V(LANE-.6,GROUND+6.2,math.max(z,spot+10)))
			fov=34+12*math.clamp((t-24)/3,0,1)
		end
		follow(cam)
		return cam,fov
	end

	return {
		ready=function() return built or os.clock()-started>9 end,
		title=title,road=road,flash=flash,level=level,
		destroy=function()
			dead=true
			Light.stage(nil)
			Rain.hold(nil)
			root:Destroy()
		end,
	}
end
return Road
