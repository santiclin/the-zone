--!strict
-- «Восьмой»: Стрелок соглашается и ложится в пустую капсулу, а вечером Доктор разговаривает у костра с псом.
-- Снимается в настоящем зале капсул и у настоящего дома: сервер на время сцены подгружает оба места (FinaleService.lend).
-- Время кадров идёт по звуку scripts/audio/wishes.py, границы и слова в EndingLines.
local Light=require(script.Parent.LightController)
local Rain=require(script.Parent.RainController)
local Fx=require(script.Parent.Fx)
local Motion=require(script.Parent.Motion)
local SeatPose=require(script.Parent.SeatPose)
local Puppet=require(script.Parent.Puppet)
local BeastGait=require(script.Parent.BeastGait)
local WishScene=require(script.Parent.WishScene)
local Run=game:GetService("RunService")
local V=Vector3.new
local CF=CFrame.new
local A=CFrame.Angles
local rgb=Color3.fromRGB
local rad=math.rad
local noise=math.noise
local smooth=Motion.smooth
local M=Enum.Material

local HALL=CF(-200,-134.2,-1450) -- пол зала, посередине восьмая капсула
local TEAL=rgb(120,214,196)
local HOME=23.4 -- с этой секунды двор Доктора
local LOG=V(646.8,0,-1418) -- бревно у костра
local FIRE=V(642.6,0,-1420)
local SPOT=V(643.9,0,-1415.6) -- где лежит пёс

local CapsuleScene={}
function CapsuleScene.new(assets:Instance):WishScene.Scene
	local kits=assets:FindFirstChild("Endings") :: any
	local heroKit=(assets:FindFirstChild("Meadow") :: any).Hero
	local root=Instance.new("Folder")
	root.Name="ZoneCapsuleScene"
	root.Parent=workspace
	local started=os.clock()
	local clock=-3
	local dead=false
	local below,above=WishScene.hider(HALL.Position),WishScene.hider(FIRE)
	local function at(x:number,y:number,z:number):Vector3 return HALL*V(x,y,z) end
	local function breathe(t:number):Vector3 return V(noise(t*.2,1),noise(t*.23,5),noise(t*.17,9))*.12 end
	local function part(cf:CFrame,size:Vector3,material:Enum.Material,color:Color3,clear:number):Part
		local p=Instance.new("Part")
		p.CFrame,p.Size,p.Material,p.Color,p.Transparency=cf,size,material,color,clear
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
		p.Parent=root
		return p
	end

	-- ============================================================ зал капсул
	local hero=Puppet.new(heroKit,root) :: Puppet.Puppet
	local gear=hero.model:FindFirstChild("Headgear")
	for _,name in {"mask_canvas","hood_canvas"} do
		local d=gear and gear:FindFirstChild(name)
		if d then d:Destroy() end
	end
	local HEAD=hero.model:FindFirstChild("Head") :: BasePart
	local COME,IN=6.4,13
	local function ground(z:number):number return if z>9.6 then 0 elseif z>9 then .5*(9.6-z)/.6 elseif z>7.6 then .5 elseif z>7 then .5+.5*(7.6-z)/.6 else 1 end
	hero.step=function()
		local t=clock
		if t<IN then
			local pace=Puppet.pace(hero)
			local left=if t<COME-1.2 then (COME-.6-t)*pace else pace*.6*(math.clamp(COME-t,0,1.2)/1.2)^2
			local z=6.2+left
			hero.at=HALL*CF(0,ground(z),z)
			Puppet.stand(hero,t)
			Puppet.walk(hero,t,1-smooth(t,COME-1,COME+.1))
			hero.look,hero.lookWeight=A(rad(10)*smooth(t,COME-.6,COME+.6)-rad(22)*smooth(t,10.6,12),0,0),.9
			return
		end
		-- висит в тёплой воде, глаза закрыты
		Puppet.stand(hero,t*.6)
		hero.at=HALL*CF(0,2.55,0)*A(0,math.pi-.15+.06*math.sin(t*.4),0)
		hero.lift=.5+.14*math.sin(t*.8)
		local leg=hero.rig.leg
		for i=1,2 do
			local m=if i==1 then -1 else 1
			hero.pose.ankle[i]=V(m*.32,.1+.05*math.sin(t*.7+i),.35+i*.12)/leg
			hero.pose.rot[9+i]=A(rad(-34),0,0)
		end
		hero.look,hero.lookWeight=A(rad(-16)+rad(3)*math.sin(t*.5),.1*math.sin(t*.3),0),.95
	end
	hero.arms=function()
		local t=clock
		if t<IN then
			Puppet.hand(hero,2,V(.35,.35,-1.75),V(.05,.95,-.3),V(-1,.1,0),smooth(t,7,8.1))
			return
		end
		for i=1,2 do Puppet.hand(hero,i,V(1.45,-.5+.1*math.sin(t*.8+i),-.55),V(.5,-.75,-.45),V(-.2,.3,-1),1) end
	end
	local water=part(HALL*CF(0,7.7,0)*A(0,0,math.pi/2),V(7.6,5.3,5.3),M.Glass,rgb(96,190,172),1)
	water.Shape=Enum.PartType.Cylinder
	local base=part(HALL*CF(0,4,0)*A(0,0,math.pi/2),V(.2,4.4,4.4),M.Neon,TEAL,1)
	base.Shape=Enum.PartType.Cylinder
	local lamp=Instance.new("PointLight")
	lamp.Color,lamp.Range,lamp.Brightness,lamp.Shadows=TEAL,24,0,false
	local crown=part(HALL*CF(1.7,10.4,1.9),V(.2,.2,.2),M.SmoothPlastic,TEAL,1)
	lamp.Parent=crown
	-- светит на него спереди: сначала у стекла, потом внутри
	local fill=Instance.new("PointLight")
	fill.Color,fill.Range,fill.Brightness,fill.Shadows=rgb(150,226,212),13,0,false
	local fillAt=part(HALL*CF(-2.2,6,3.4),V(.2,.2,.2),M.SmoothPlastic,TEAL,1)
	fill.Parent=fillAt
	local source=part(HALL*CF(0,4.3,0),V(3.4,.2,3.4),M.SmoothPlastic,TEAL,1)
	local bubbles=Instance.new("ParticleEmitter")
	bubbles.Texture=Fx.GLOW
	bubbles.Rate=0
	bubbles.Lifetime=NumberRange.new(2.4,3.6)
	bubbles.Speed=NumberRange.new(1.4,2.2)
	bubbles.SpreadAngle=Vector2.new(4,4)
	bubbles.Size=NumberSequence.new(.05,.13)
	bubbles.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.15,.35),NumberSequenceKeypoint.new(.9,.5),NumberSequenceKeypoint.new(1,1)})
	bubbles.Color=ColorSequence.new(rgb(206,255,244))
	bubbles.LightEmission=.6
	bubbles.Parent=source
	-- свет семи капсул отзывается на восьмую
	local glows:{{light:PointLight,power:number,order:number}}={}
	local found=false
	local function hall()
		if found then return end
		local world=workspace:FindFirstChild("ZoneWorld") :: any
		local region=world and world:FindFirstChild("Regions") and world.Regions:FindFirstChild("ChoirCapsules")
		local hooks=region and region:FindFirstChild("GameplayHooks")
		if not hooks or not region:FindFirstChild("Architecture") or not region.Architecture:FindFirstChild("Vat") then return end
		for i=1,7 do
			local c=hooks:FindFirstChild("Capsule"..i)
			local l=c and c:FindFirstChildWhichIsA("PointLight",true)
			if not l then table.clear(glows); return end
			table.insert(glows,{light=l,power=l.Brightness,order=i})
		end
		found=true
	end

	-- ============================================================ двор Доктора: люди ставятся, когда место загрузилось
	local doctor:Puppet.Puppet?=nil
	local dog:Model?=nil
	local beast:BeastGait.Beast?=nil
	local real:Model?=nil
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances={workspace.Terrain}
	local function soil(p:Vector3):number?
		local hit=workspace:Raycast(V(p.X,60,p.Z),V(0,-120,0),params)
		return if hit then hit.Position.Y else nil
	end
	local function yard()
		if doctor then return end
		local world=workspace:FindFirstChild("ZoneWorld") :: any
		local zaton=world and world:FindFirstChild("Regions") and world.Regions:FindFirstChild("Zaton")
		local house=zaton and zaton:FindFirstChild("Architecture") and zaton.Architecture:FindFirstChild("DoctorHouse")
		local floor=soil(LOG)
		if not house or not house:FindFirstChild("HutWhole") or not floor or not soil(SPOT) then return end
		local man=zaton:FindFirstChild("QuestGiver_giver_doctor",true)
		if man and man:IsA("Model") then real=man end
		local d=Puppet.new(kits.Doctor,root) :: Puppet.Puppet
		doctor=d
		local spot=V(LOG.X,floor,LOG.Z)
		d.at=CFrame.lookAt(spot,V(FIRE.X,floor,FIRE.Z))*CF(0,0,-.55)
		local seat:SeatPose.Seat={log=true,at=V(0,1.15,.75)}
		d.step=function()
			local t=clock
			Puppet.stand(d,t)
			SeatPose.apply(d.pose,d.rig,seat,1,t,1)
			-- к псу, на огонь, потом туда, где станция
			local down=smooth(t,27.6,28.6)*(1-smooth(t,37,38.4))
			local out=smooth(t,38.6,40)
			d.look,d.lookWeight=A(0,rad(-34)*down+rad(12)*out,0)*A(rad(-20)*down+rad(8)*out,0,0),math.max(down,out)*.85
		end
		d.arms=function()
			local l,r=SeatPose.hands(d.rig,1,clock)
			-- левая чешет пса за ухом
			local pat=smooth(clock,29.4,30.6)*(1-smooth(clock,37.4,38.4))
			d.hands.target[1],d.hands.weight[1],d.hands.pole[1]=l,1,d.chest*V(-2.2,-1.6,.5)
			d.hands.target[2],d.hands.weight[2],d.hands.pole[2]=r,1,d.chest*V(2.2,-1.6,.5)
			Puppet.hand(d,2,V(1.5,-1.35+.08*math.sin(clock*4),-1.2+.12*math.sin(clock*2.6)),V(.35,-.75,-.55),V(-1,.1,-.2),pat)
		end
		local hound=kits.Dog:Clone()
		hound.Parent=root
		dog=hound
		local body=hound:FindFirstChild("HumanoidRootPart") :: BasePart
		body.Anchored=true
		body.Transparency=1
		hound.PrimaryPart=body
		beast=BeastGait.build(hound,body)
	end
	local function lie(t:number)
		local b,hound=beast,dog
		local floor=soil(SPOT)
		if not b or not hound or not floor then return end
		local face=CFrame.lookAt(V(SPOT.X,floor,SPOT.Z),V(FIRE.X-3,floor,FIRE.Z+3))
		local up=smooth(t,39.4,40.6) -- поднял голову на звук
		b.root.CFrame=face*CF(0,CapsuleScene.Dog.low,0)
		BeastGait.step(b,1/60,0,0,0,V())
		for _,leg in b.legs do
			local turns=if leg.front then CapsuleScene.Dog.front else CapsuleScene.Dog.back
			for i,s in leg.segments do s.bone.Transform=CFrame.fromAxisAngle(s.axis,turns[i] or 0) end
		end
		local neck=b.neck
		if neck then
			local rest=CapsuleScene.Dog.neck
			neck.bone.Transform=CFrame.fromAxisAngle(neck.up,.5*up+.06*noise(t*.4,2))*CFrame.fromAxisAngle(neck.side,rest*(1-up)+.12*up+.03*math.sin(t*1.6))
		end
	end

	-- зарево над станцией за озером
	local glow=part(CF(150,60,-1430),V(1,1,1),M.SmoothPlastic,TEAL,1)
	local board=Instance.new("BillboardGui")
	board.Size=UDim2.fromScale(420,240)
	board.LightInfluence=0
	board.Brightness=1.4
	board.MaxDistance=5000
	board.Enabled=false
	local aura=Instance.new("ImageLabel")
	aura.Size=UDim2.fromScale(1,1)
	aura.BackgroundTransparency=1
	aura.Image=Fx.GLOW
	aura.ImageColor3=rgb(128,206,196)
	aura.ImageTransparency=1
	aura.Parent=board
	board.Parent=glow

	local dusk=Light.hour(19.4)
	dusk.exposure,dusk.saturation,dusk.density=.78,-.08,.3
	dusk.shift=rgb(40,26,14)
	local home=false
	local function outside(on:boolean)
		if on==home then return end
		home=on
		board.Enabled=on
		if on then
			Light.stage(function() return dusk,Light.clear(),19.3,0 end)
			Rain.hold("Clear")
		else
			Light.stage(nil)
			Rain.hold(nil)
		end
	end

	local loop=Run.PreSimulation:Connect(function()
		if clock<HOME then Puppet.draw(hero) end
		if doctor and clock>HOME-1 then Puppet.draw(doctor); lie(clock) end
	end)
	-- пока идёт первая половина, вторая догружается
	task.spawn(function()
		while not dead do
			yard()
			if doctor then break end
			task.wait(.4)
		end
	end)

	local function view(t:number):(CFrame,number)
		clock=t
		hall()
		outside(t>=HOME)
		if t<HOME then
			below.step()
			local join=smooth(t,IN,IN+4)
			water.Transparency=1-.42*smooth(t,IN-.1,IN)
			base.Transparency=1-.8*join
			fillAt.CFrame=if t<IN then hero.at*CF(1.6,5.4,-3.2) else HALL*CF(-2.4,6,4.2)
			fill.Brightness=if t<IN then 1.3 else 1.5*join
			lamp.Brightness=2.6*join*(1+.12*math.sin(t*2.2))
			bubbles.Rate=if t>=IN then 26 else 0
			for _,g in glows do
				local wave=math.exp(-((t-15.4-g.order*.55)*1.5)^2)
				g.light.Brightness=g.power*(1+1.6*wave+.5*smooth(t,19.6,22))
			end
			if t<6.8 then
				local k=smooth(t,-.5,6.8)
				return CFrame.lookAt(at(5.5-2.5*k,9.5-2.5*k,27.5-3*k)+breathe(t),at(0,5.4+.6*k,0)),56
			elseif t<IN then
				local k=smooth(t,6.8,IN)
				return CFrame.lookAt(at(4.6-.7*k,5.1+.2*k,8.9-.5*k)+breathe(t)*.6,HEAD.Position+V(-.7,-.2,-.6)),44
			end
			local k=smooth(t,IN,HOME)
			local turn=-.5+1*k
			local far=8.4+15*k*k*k
			return CFrame.lookAt(at(math.sin(turn)*far*.9,6.4+6*k*k,math.cos(turn)*far),at(0,6.6+.6*k,0)),46
		end
		above.step()
		local man=real
		if man then
			for _,d in man:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier=1 end end
		end
		local floor=soil(LOG) or 9
		aura.ImageTransparency=1-.62*smooth(t,40,47)*(1+.08*math.sin(t*1.3))
		if t<32.4 then
			local k=smooth(t,HOME-.4,32.4)
			return CFrame.lookAt(V(634.2+1.6*k,floor+5.2-.4*k,-1410-1.2*k)+breathe(t),V(645.4,floor+2,-1418.6)),46
		elseif t<38.6 then
			local k=smooth(t,32.4,38.6)
			return CFrame.lookAt(V(643.6+.3*k,floor+3.7-.2*k,-1426+.7*k)+breathe(t)*.5,V(645.3,floor+2.1,-1416.8)),42
		elseif t<45 then
			local k=smooth(t,38.6,45)
			return CFrame.lookAt(V(650.8-.4*k,floor+4.6+.4*k,-1412.6)+breathe(t),V(636,floor+3+.6*k,-1421)),52
		end
		local k=smooth(t,45,54)
		return CFrame.lookAt(V(632-14*k,floor+6+11*k,-1424)+breathe(t),V(560,floor+7+14*k,-1428)),56
	end
	view(-1)
	return {
		ready=function() return (found and doctor~=nil) or os.clock()-started>14 end,
		view=view,
		veil=function() return 0,Color3.new() end,
		destroy=function()
			dead=true
			loop:Disconnect()
			outside(false)
			for _,g in glows do g.light.Brightness=g.power end
			below.stop()
			above.stop()
			local man=real
			if man then
				for _,d in man:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier=0 end end
			end
			root:Destroy()
		end,
	}
end
-- Поза лежащего пса: высота корня над землёй, повороты лап по суставам, наклон шеи.
CapsuleScene.Dog={low=.35,front={1.35,-.5,.3},back={1.1,-1.3,.9},neck=.55}
return CapsuleScene
