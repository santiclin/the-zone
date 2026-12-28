--!strict
-- Пять желаний Монолита. Сцена снимается прямо в зале Саркофага: камень, стены и свет настоящие, люди и всё,
-- что падает, живут только у игрока и убираются после сцены. Условия концовок считает сервер (Core/Wish).
-- Время кадров идёт по звуку scripts/audio/wishes.py, границы и слова в EndingLines.
local Light=require(script.Parent.LightController)
local Rain=require(script.Parent.RainController)
local Fx=require(script.Parent.Fx)
local Motion=require(script.Parent.Motion)
local Puppet=require(script.Parent.Puppet)
local Meadow=require(script.Parent.MeadowScene)
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local V=Vector3.new
local CF=CFrame.new
local A=CFrame.Angles
local rgb=Color3.fromRGB
local rad=math.rad
local noise=math.noise
local smooth=Motion.smooth
local M=Enum.Material

local STAGE=CF(0,-94.2,-1444) -- где он стоит; Монолит впереди, на −18
local FAR=CF(0,900,-6200) -- видения собираются вдали от карты
local SEEN=110 -- кого прячем вокруг

export type Scene={ready:()->boolean,view:(t:number)->(CFrame,number),veil:(t:number)->(number,Color3),destroy:()->()}

-- Игрок и люди Зоны в кадр не попадают: их тела на время сцены не видны.
local function hider(center:Vector3):{step:()->(),stop:()->()}
	local hidden:{[BasePart]:boolean}={}
	local nextAt=0
	local function hide(model:Instance)
		for _,d in model:GetDescendants() do
			if d:IsA("BasePart") then d.LocalTransparencyModifier=1; hidden[d]=true end
		end
	end
	return {
		step=function()
			for part in hidden do part.LocalTransparencyModifier=1 end
			if os.clock()<nextAt then return end
			nextAt=os.clock()+.25
			local me=Players.LocalPlayer.Character
			if me then hide(me) end
			local folder=workspace:FindFirstChild("ZoneNpcs")
			for _,m in if folder then folder:GetChildren() else {} do
				if m:IsA("Model") and (m:GetPivot().Position-center).Magnitude<SEEN then hide(m) end
			end
		end,
		stop=function()
			for part in hidden do part.LocalTransparencyModifier=0 end
		end,
	}
end

local WishScene={hider=hider}

function WishScene.new(assets:Instance,kind:string):Scene
	local kits=assets:FindFirstChild("Endings") :: any
	local heroKit=(assets:FindFirstChild("Meadow") :: any).Hero
	local root=Instance.new("Folder")
	root.Name="ZoneWishScene"
	root.Parent=workspace
	local rng=Random.new(11)
	local started=os.clock()
	local clock=-3
	local away=hider(STAGE.Position)
	local actors:{Puppet.Puppet}={}
	local ends:{()->()}={}

	local function at(x:number,y:number,z:number):Vector3 return STAGE*V(x,y,z) end
	local function part(cf:CFrame,size:Vector3,material:Enum.Material,color:Color3,parent:Instance?):Part
		local p=Instance.new("Part")
		p.CFrame,p.Size,p.Material,p.Color=cf,size,material,color
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
		p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		p.Parent=parent or root
		return p
	end
	local function actor(kit:Model,place:CFrame):Puppet.Puppet
		local p=Puppet.new(kit,root) :: Puppet.Puppet
		p.at=place
		table.insert(actors,p)
		return p
	end
	local function fade(p:Puppet.Puppet,value:number)
		for _,d in p.model:GetDescendants() do
			if d:IsA("BasePart") and d~=p.root then d.LocalTransparencyModifier=value end
		end
	end

	-- ============================================================ настоящий камень и лампы зала
	local stone:{{part:BasePart,color:Color3}}={}
	local lamps:{{light:Light,power:number}}={}
	local bulbs:{{part:BasePart,color:Color3}}={}
	local stoneLight:{{light:Light,power:number}}={}
	local found=false
	local function hall()
		if found then return end
		local world=workspace:FindFirstChild("ZoneWorld") :: any
		local region=world and world:FindFirstChild("Regions") and world.Regions:FindFirstChild("SilentReactorInterior")
		local art=region and region:FindFirstChild("Architecture")
		local mono=art and art:FindFirstChild("Monolith")
		if not mono or not mono:FindFirstChild("Neon_m") then return end
		found=true
		for _,d in mono:GetDescendants() do
			if d:IsA("BasePart") and (d.Material==M.Neon or d.Material==M.Glass) then table.insert(stone,{part=d,color=d.Color}) end
		end
		local middle=at(0,14,-13)
		for _,d in art:GetDescendants() do
			if d:IsA("Light") then
				local holder=d.Parent
				local own=holder and holder:IsA("BasePart") and (holder.Position-middle).Magnitude<4
				table.insert(if own then stoneLight else lamps,{light=d,power=d.Brightness})
			elseif d:IsA("BasePart") and d.Material==M.Neon and not d:IsDescendantOf(mono) and d.Transparency<.99 then
				table.insert(bulbs,{part=d,color=d.Color})
			end
		end
	end
	-- glow: сила камня, rest: сила остального света зала
	local function shine(glow:number,rest:number)
		for _,s in stone do
			-- ярче можно лишь пока цвет остаётся голубым: дальше работает только свет вокруг
			local k=math.min(glow,.86/math.max(s.color.R,s.color.G,s.color.B))
			s.part.Color=Color3.new(s.color.R*k,s.color.G*k,s.color.B*k)
		end
		for _,l in stoneLight do l.light.Brightness=l.power*glow end
		for _,l in lamps do l.light.Brightness=l.power*rest end
		for _,b in bulbs do b.part.Color=b.color:Lerp(Color3.new(),1-math.min(1,rest)) end
	end
	table.insert(ends,function() shine(1,1) end)

	-- ============================================================ Меченый: подходит, поднимает лицо, кладёт ладонь
	local hero=actor(heroKit,STAGE)
	local gear=hero.model:FindFirstChild("Headgear")
	local mask=gear and gear:FindFirstChild("mask_canvas")
	if mask then mask:Destroy() end
	local HEAD=hero.model:FindFirstChild("Head") :: BasePart
	local COME=5.2
	local function arrive(t:number)
		local pace=Puppet.pace(hero)
		local left=if t<COME-1.2 then (COME-.6-t)*pace else pace*.6*(math.clamp(COME-t,0,1.2)/1.2)^2
		hero.at=STAGE*CF(0,0,math.min(left,18))
		Puppet.stand(hero,t)
		Puppet.walk(hero,t,1-smooth(t,COME-1,COME+.1))
		hero.look=A(rad(20)*smooth(t,COME,COME+1.2),0,0)
		hero.lookWeight=smooth(t,COME-.4,COME+.8)*.9
	end
	local function touch(t:number,from:number,to:number)
		local w=smooth(t,from,from+1.1)*(1-smooth(t,to,to+.9))
		Puppet.hand(hero,2,V(.35,.35,-1.75),V(.05,.85,-.5),V(-1,.1,0),w)
	end
	hero.step=function() arrive(clock) end
	hero.arms=function() touch(clock,6.2,10.6) end

	local function shake(t:number,power:number):Vector3
		return V(noise(t*9,1),noise(t*11,4),noise(t*8,8))*power
	end
	local function breathe(t:number):Vector3 return V(noise(t*.2,1),noise(t*.23,5),noise(t*.17,9))*.12 end
	local function opening(t:number):(CFrame,number)
		if t<5.6 then
			-- со спины и снизу: камень над ним до самой кровли
			local k=smooth(t,-.5,5.6)
			local from=at(3.4-1.2*k,1.6+1.2*k,15.5-4.6*k)+breathe(t)
			return CFrame.lookAt(from,at(-.6,7.5+1.5*k,-12)),54
		end
		local k=smooth(t,5.6,10.8)
		local from=at(-2.5+.5*k,4.2-.1*k,-4.9+.5*k)+breathe(t)*.6
		return CFrame.lookAt(from,HEAD.Position+V(.35,-.35,0)),36
	end

	-- Свои люди Хора на коленях вокруг места.
	local function kneeler(x:number,z:number,bow:number):Puppet.Puppet
		local spot=at(x,0,z)
		local p=actor(kits.Choir,CFrame.lookAt(spot,at(0,0,z*.2-3)))
		local phase=rng:NextNumber(0,6)
		p.step=function()
			Puppet.stand(p,clock+phase)
			Puppet.kneel(p,1,bow+5*math.sin(clock*.9+phase))
		end
		p.arms=function()
			for i=1,2 do Puppet.hand(p,i,V(.42,-1.05,-1.05),V(-.25,-.4,-1),V(-1,.4,0),1) end
		end
		return p
	end

	local tick:((t:number)->())?=nil
	local shoot:(t:number)->(CFrame,number)=opening
	local veil:(t:number)->(number,Color3)=function() return 0,Color3.new() end
	local waits:(()->boolean)?=nil

	if kind=="wealth" then
		-- ======================================================== золото, которое оказалось железом
		type Bit={parts:{BasePart},base:{CFrame},at:Vector3,start:number,rest:number,turn:CFrame,lay:CFrame,way:Vector3,done:boolean,gold:Color3,iron:Color3}
		local TALL,PULL=44,58
		local bits:{Bit}={}
		local function add(parts:{BasePart},base:{CFrame},x:number,z:number,start:number,rest:number,lay:CFrame)
			local iron=if rng:NextNumber()<.5 then rgb(96,78,62) else rgb(92,94,96)
			table.insert(bits,{parts=parts,base=base,at=V(x,0,z),start=start,rest=rest,
				turn=A(rng:NextNumber(-9,9),rng:NextNumber(-5,5),rng:NextNumber(-9,9)),lay=lay*A(0,rng:NextNumber(0,6.28),0),
				way=V(rng:NextNumber(-.6,.6),0,rng:NextNumber(-.6,.6)),done=false,
				gold=rgb(255,196,72):Lerp(rgb(236,150,34),rng:NextNumber()),iron=iron})
			for _,p in parts do p.Transparency=1 end
		end
		local function metal(size:Vector3):Part
			local p=part(CF(FAR.Position),size,M.SmoothPlastic,rgb(255,196,72))
			p.Reflectance=.12
			p.CastShadow=false
			return p
		end
		local function nut(w:number):({BasePart},{CFrame})
			local h=w*.46
			local parts:{BasePart},base:{CFrame}={},{}
			for i=0,2 do table.insert(parts,metal(V(w,h,w*.577))); table.insert(base,A(0,i*math.pi/3,0)) end
			local hole=metal(V(h*1.04,w*.52,w*.52))
			hole.Shape=Enum.PartType.Cylinder
			hole:SetAttribute("Hole",true)
			hole.Color,hole.Reflectance=rgb(16,14,12),0
			table.insert(parts,hole); table.insert(base,A(0,0,math.pi/2))
			return parts,base
		end
		local function bolt(w:number):({BasePart},{CFrame})
			local h=w*.4
			local parts:{BasePart},base:{CFrame}={},{}
			for i=0,2 do table.insert(parts,metal(V(w,h,w*.577))); table.insert(base,CF(0,w*1.05,0)*A(0,i*math.pi/3,0)) end
			local shaft=metal(V(w*2.1,w*.52,w*.52))
			shaft.Shape=Enum.PartType.Cylinder
			table.insert(parts,shaft); table.insert(base,A(0,0,math.pi/2))
			return parts,base
		end
		-- крупные рядом, где их видно вблизи, дальше простые куски
		for i=1,150 do
			local close=i<=84
			local r=if close then 1.1+4.6*math.sqrt(rng:NextNumber()) else 4+13*math.sqrt(rng:NextNumber())
			local a=rng:NextNumber(0,6.28)
			local x,z=math.cos(a)*r,math.sin(a)*r+(if close then .8 else 0)
			local w=rng:NextNumber(.3,.52)
			local start=10.9+18*(rng:NextNumber()^.8)
			local lying=rng:NextNumber()<.45
			local parts:{BasePart},base:{CFrame}
			if lying then parts,base=bolt(w*.72) else parts,base=nut(w) end
			add(parts,base,x,z,start,if lying then w*.36 else w*.23,if lying then A(math.pi/2,0,0) else CF())
		end
		for _=1,170 do
			local r,a=3+17*math.sqrt(rng:NextNumber()),rng:NextNumber(0,6.28)
			local w=rng:NextNumber(.26,.5)
			local p=metal(V(w*.45,w,w))
			p.Shape=Enum.PartType.Cylinder
			add({p},{A(0,0,math.pi/2)},math.cos(a)*r,math.sin(a)*r,11+19*rng:NextNumber(),w*.23,CF())
		end
		-- сам ливень: эти куски летят по кругу, до пола их не провожают
		local rain:{{part:Part,phase:number}}={}
		local FALL=math.sqrt(2*TALL/PULL)
		for i=1,260 do
			local w=rng:NextNumber(.22,.38)
			local p=metal(V(w*.45,w,w))
			p.Shape=Enum.PartType.Cylinder
			p.Color=rgb(255,190,60)
			table.insert(rain,{part=p,phase=i/260*FALL})
		end
		local sun=part(STAGE*CF(0,10,1),V(1,1,1),M.SmoothPlastic,rgb(255,196,90))
		sun.Transparency=1
		local warm=Instance.new("PointLight")
		warm.Color,warm.Range,warm.Brightness,warm.Shadows=rgb(255,176,70),26,0,false
		warm.Parent=sun
		local held,heldBase=nut(.27)
		for i=1,3 do held[i].Color,held[i].Reflectance=rgb(104,98,92),0 end
		-- балки: двутавр из трёх полос
		local HIT=32
		local beams:{{parts:{BasePart},base:{CFrame},from:CFrame,to:CFrame,start:number}}={}
		for i,q in {{-4,1.5,18,24,.2},{3,-1,-34,26,.05},{.4,.6,74,20,.35},{-1.5,-3.5,-62,22,.45},{5,3,8,18,.6}} do
			local long,wide,tall=q[4],1.5,1.9
			local parts:{BasePart},base:{CFrame}={},{}
			for k,s in {V(wide,.22,long),V(.24,tall,long),V(wide,.22,long)} do
				local p=part(CF(FAR.Position),s,M.CorrodedMetal,rgb(108,82,66))
				p.Transparency=1
				table.insert(parts,p); table.insert(base,CF(0,(2-k)*tall/2,0))
			end
			local pitch=if i%2==0 then 7 else -5
			table.insert(beams,{parts=parts,base=base,start=HIT-1.15+q[5]*.8,
				from=CF(q[1],46,q[2])*A(0,rad(q[3]),0)*A(rad(pitch*4),0,rad(10*i-25)),
				to=CF(q[1],1.25+i*.72,q[2])*A(0,rad(q[3]),0)*A(rad(pitch),0,rad(6*i-16))})
		end
		local dust=part(STAGE*CF(0,2,0),V(16,3,16),M.SmoothPlastic,rgb(0,0,0))
		dust.Transparency=1
		local puff=Instance.new("ParticleEmitter")
		puff.Texture=Fx.PUFF
		puff.Enabled=false
		puff.Lifetime=NumberRange.new(3,6)
		puff.Speed=NumberRange.new(2,9)
		puff.Drag=1.4
		puff.SpreadAngle=Vector2.new(80,80)
		puff.Rotation=NumberRange.new(0,360)
		puff.RotSpeed=NumberRange.new(-14,14)
		puff.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,3),NumberSequenceKeypoint.new(1,11)})
		puff.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.62),NumberSequenceKeypoint.new(.5,.86),NumberSequenceKeypoint.new(1,1)})
		puff.Color=ColorSequence.new(rgb(58,54,50))
		puff.LightInfluence=1
		puff.Parent=dust
		local burst=false
		local truth=-1
		local function lay(parts:{BasePart},base:{CFrame},cf:CFrame,list:{BasePart},to:{CFrame})
			for i,p in parts do table.insert(list,p); table.insert(to,cf*base[i]) end
		end
		tick=function(t:number)
			local list:{BasePart},to:{CFrame}={},{}
			for _,b in bits do
				if b.done then continue end
				local fall=math.sqrt(2*TALL/PULL)
				local q=t-b.start
				if q<0 then continue end
				for _,p in b.parts do p.Transparency=0 end
				if q<fall then
					lay(b.parts,b.base,STAGE*CF(b.at+V(0,TALL-.5*PULL*q*q+b.rest,0))*CFrame.identity:Lerp(b.turn,1)*A(q*7+b.start,q*5,q*6),list,to)
				else
					-- один короткий отскок и ложится
					local u=math.clamp((q-fall)/.42,0,1)
					local spin=A((1-u)*5,(1-u)*4,(1-u)*6)
					lay(b.parts,b.base,STAGE*CF(b.at+b.way*u+V(0,b.rest+1.1*4*u*(1-u)*.8,0))*b.lay*spin,list,to)
					b.done=u>=1
				end
			end
			for _,b in beams do
				local q=t-b.start
				if q<0 then continue end
				local k=math.min(1,q/1.05)
				for _,p in b.parts do p.Transparency=0 end
				lay(b.parts,b.base,STAGE*b.from:Lerp(b.to,k*k),list,to)
			end
			local pour=smooth(t,10.8,12.4)*(1-smooth(t,22.4,24))
			warm.Brightness=2.2*pour
			for i,r in rain do
				local on=pour>i/#rain*.98
				r.part.Transparency=if on then 0 else 1
				if on then
					local q=t+r.phase
					local turn,k=math.floor(q/FALL),q%FALL
					local far=1.8+10*((i*.618+turn*.37)%1)
					local a=i*2.4+turn*1.7
					table.insert(list,r.part)
					table.insert(to,STAGE*CF(math.cos(a)*far,TALL-.5*PULL*k*k,math.sin(a)*far)*A(q*6+i,q*4,i))
				end
			end
			-- одну гайку он поймал
			local have=t>25.7 and t<29.9
			for _,p in held do p.Transparency=if have then 0 else 1 end
			if have then lay(held,heldBase,hero.root.CFrame*hero.chest*CF(.2,.1,-1.2)*A(.5,.6,.2),list,to) end
			if #list>0 then workspace:BulkMoveTo(list,to,Enum.BulkMoveMode.FireCFrameChanged) end
			local now=smooth(t,23.2,25.4)
			if math.abs(now-truth)>.02 then
				truth=now
				for _,b in bits do
					for _,p in b.parts do
						if not p:GetAttribute("Hole") then p.Color=b.gold:Lerp(b.iron,now) end
						p.Reflectance=if p:GetAttribute("Hole") then 0 else .12*(1-now)
					end
				end
			end
			if t>HIT-.1 and not burst then burst=true; puff:Emit(60) end
			shine(1+.5*smooth(t,10.6,12)*(1-smooth(t,23,25)),1)
		end
		hero.step=function()
			local t=clock
			arrive(t)
			if t<10.8 then return end
			if t<26.4 then
				hero.look,hero.lookWeight=A(rad(34)-rad(50)*smooth(t,22,24),.3*noise(t*.5,3),0),.95
			else
				-- смотрит в ладонь, потом на звук сверху
				hero.look,hero.lookWeight=A(rad(-30)+rad(66)*smooth(t,29.4,30),0,0),.95
			end
			local down=smooth(t,30.8,31.7)
			if down>0 then Puppet.kneel(hero,down,34) end
			Puppet.prone(hero,smooth(t,31.9,32.2))
		end
		hero.arms=function()
			local t=clock
			touch(t,6.2,10.6)
			local open=smooth(t,11.4,13)*(1-smooth(t,24.6,26))
			for i=1,2 do Puppet.hand(hero,i,V(1.5,.95,-1.05),V(.3,.45,-.7),V(1,.3,.2),open) end
			Puppet.hand(hero,2,V(.2,-.05,-1.15),V(-.3,.1,-1),V(1,.2,0),smooth(t,25.8,26.6)*(1-smooth(t,29.6,30.2)))
			local cover=smooth(t,30.3,30.8)*(1-smooth(t,31.9,32.1))
			for i=1,2 do Puppet.hand(hero,i,V(.45,1.75,-.75),V(-.6,.7,.1),V(0,0,1),cover) end
			-- из-под балок видна одна рука
			Puppet.hand(hero,1,V(1.1,2.5,-.25),V(.2,1,0),V(1,0,0),smooth(t,32.1,32.3),V(2.4,1,.2))
		end
		shoot=function(t:number)
			if t<10.8 then return opening(t) end
			if t<17.4 then
				local k=smooth(t,10.8,17.4)
				return CFrame.lookAt(at(7.4-1.4*k,1.7+.7*k,5.4-1.2*k)+breathe(t),at(-.6,4.4+1.6*k,-3)),52
			elseif t<22.4 then
				local k=smooth(t,17.4,22.4)
				return CFrame.lookAt(at(.6,27-7*k,1.5),at(0,0,-.2),V(math.sin(.5*k),0,-math.cos(.5*k))),46
			elseif t<26.4 then
				local k=smooth(t,22.4,26.4)
				return CFrame.lookAt(at(1.9-.5*k,.75,4.3-.7*k)+breathe(t)*.3,at(-.2,.15,.6)),40
			elseif t<30.4 then
				local k=smooth(t,26.4,30.4)
				return CFrame.lookAt(at(-1.7,2.7+.2*k,-4.3+.3*k)+breathe(t)*.5,at(.15,4.1,0)),42
			elseif t<HIT+.05 then
				return CFrame.lookAt(at(-6.2,.9,6.4)+shake(t,.25*smooth(t,30.4,31.5)),at(.6,5.6,-1)),62
			end
			local k=smooth(t,HIT,39)
			return CFrame.lookAt(at(-3.4+.8*k,11.5-2.6*k,9.4-2*k)+shake(t,.7*(1-smooth(t,HIT,HIT+1.2))),at(-.2,1.2,-.4)),46
		end
		veil=function(t:number) return smooth(t,HIT-.02,HIT+.03)*(1-smooth(t,HIT+.35,HIT+1.1)),Color3.new() end

	elseif kind=="power" then
		-- ======================================================== душа уходит в камень, комбинезон остаётся
		local soul=actor(heroKit,STAGE)
		local extra=soul.model:FindFirstChild("Headgear")
		if extra then extra:Destroy() end
		Puppet.paint(soul,M.Neon,rgb(52,98,128),0,.5)
		-- внутри капюшона темнота, а не шея
		local void=part(CF(FAR.Position),V(.8,.8,.8),M.SmoothPlastic,Color3.new())
		void.Shape=Enum.PartType.Ball
		void.CastShadow=false
		local core=Instance.new("PointLight")
		core.Color,core.Range,core.Brightness,core.Shadows=rgb(176,226,255),16,0,false
		core.Parent=soul.root
		local mote=Instance.new("ParticleEmitter")
		mote.Texture=Fx.GLOW
		mote.Rate=0
		mote.Lifetime=NumberRange.new(1.4,2.8)
		mote.Speed=NumberRange.new(.4,1.6)
		mote.SpreadAngle=Vector2.new(180,180)
		mote.Acceleration=V(0,1.4,-2.6)
		mote.Size=NumberSequence.new(.22,.02)
		mote.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,.2),NumberSequenceKeypoint.new(1,1)})
		mote.Color=ColorSequence.new(rgb(190,232,255))
		mote.LightEmission=1
		mote.Parent=soul.root
		local LEAVE=12.4
		local gone=22
		soul.step=function()
			local t=clock
			local pace=Puppet.pace(soul)*.72
			local far=math.max(0,t-LEAVE-.8)*pace*smooth(t,LEAVE+.6,LEAVE+2)
			soul.at=STAGE*CF(0,0,-math.min(far,17))
			soul.lift=.25*smooth(t,LEAVE,LEAVE+2)+.12*math.sin(t*1.7)*smooth(t,LEAVE+1,LEAVE+3)
			Puppet.stand(soul,t)
			Puppet.walk(soul,t*.72,smooth(t,LEAVE+.6,LEAVE+1.6))
			soul.look,soul.lookWeight=A(rad(16),0,0),.8
		end
		fade(soul,1)
		for _,q in {{-7,3.5,24},{-9,-1.5,30},{-4.2,7.5,20},{6.8,4,28},{9.2,-1,22},{3.6,8.2,33}} do
			local p=kneeler(q[1],q[2],q[3])
			fade(p,1)
			p.model:SetAttribute("Late",true)
		end
		local late=false
		local empty=false
		tick=function(t:number)
			local seen=smooth(t,LEAVE-.5,LEAVE+1)*(1-smooth(t,gone-1.4,gone))
			fade(soul,1-seen)
			core.Brightness=3*seen
			mote.Rate=70*seen
			if t>LEAVE+1.4 and not empty then
				-- головы и рук внутри больше нет
				empty=true
				for _,name in {"Head","LeftHand","RightHand"} do
					local d=hero.model:FindFirstChild(name)
					if d and d:IsA("BasePart") then d.Transparency=1 end
				end
			end
			if t>29.6 and not late then
				late=true
				for _,p in actors do if p.model:GetAttribute("Late") then fade(p,0) end end
			end
			if empty then void.CFrame=HEAD.CFrame*CF(0,-.6,.12) end
			local swallow=math.exp(-math.abs(t-gone)*1.6)
			shine(1+1.1*swallow+.25*smooth(t,30,33),1)
		end
		local drop=26.4
		hero.step=function()
			local t=clock
			arrive(t)
			if t>LEAVE then
				-- пустой комбинезон ещё стоит, потом складывается
				hero.look,hero.lookWeight=A(rad(-14)*smooth(t,LEAVE,LEAVE+1.5),0,0),.9
			end
			Puppet.kneel(hero,smooth(t,drop,drop+.55),20)
			Puppet.prone(hero,smooth(t,drop+.4,drop+1.15))
		end
		hero.arms=function()
			local t=clock
			touch(t,6.2,10.6)
			local open=smooth(t,11,12.4)*(1-smooth(t,LEAVE+1,LEAVE+2.6))
			for i=1,2 do Puppet.hand(hero,i,V(2.3,.5,-.35),V(1,.15,-.2),V(0,1,-.2),open) end
		end
		shoot=function(t:number)
			if t<10.8 then return opening(t) end
			if t<18.6 then
				local k=smooth(t,10.8,18.6)
				return CFrame.lookAt(at(7.8-1.2*k,2.9+.4*k,2.6-3.4*k)+breathe(t),at(-.4,3.4,-1.2-4*k)),48
			elseif t<24.2 then
				local k=smooth(t,18.6,24.2)
				return CFrame.lookAt(at(-8.5,9.5-1.5*k,-9.5+1.5*k)+breathe(t),at(.6,3,-5.5)),54
			elseif t<29.6 then
				local k=smooth(t,24.2,drop)
				local fall=smooth(t,drop,drop+1.1)
				return CFrame.lookAt(at(-1.3-2.4*fall,4.35+.7*fall,-3.7+.5*k+4*fall)+breathe(t)*.5,at(.1,4.35-3.7*fall,-.2-1.4*fall)),38+6*fall
			end
			local k=smooth(t,29.6,38)
			return CFrame.lookAt(at(2.4-1.4*k,6.5+5.5*k,13+3*k)+breathe(t),at(0,2.6+2*k,-5)),50
		end

	elseif kind=="clean" then
		-- ======================================================== луг в глазах слепого
		local field=Meadow.new(assets,true)
		table.insert(ends,field.destroy)
		waits=field.ready
		local eyes:{Part}={}
		for i=1,2 do
			local e=part(CF(FAR.Position),V(.17,.15,.1),M.SmoothPlastic,rgb(206,212,214))
			e.Shape=Enum.PartType.Ball
			e.Size=V(.1,.1,.1)
			e.CastShadow=false
			eyes[i]=e
		end
		local BLIND,BACK,GO=11,25,32.6
		local bright=false
		local function inside(t:number):boolean return t>=BLIND and t<BACK end
		tick=function(t:number)
			local on=inside(t)
			if on~=bright then bright=on; field.light(on) end
			shine(1+.6*smooth(t,8.6,11)*(1-smooth(t,12,13)),1)
			local blind=t>BLIND
			for i,e in eyes do
				e.CFrame=if blind and not on then HEAD.CFrame*CF((if i==1 then -1 else 1)*.068,.143,-.217) else CF(FAR.Position)
			end
		end
		for _,q in {{-8.5,5,16},{8,7.5,22}} do kneeler(q[1],q[2],q[3]) end
		local pace=Puppet.pace(hero)*.55
		hero.step=function()
			local t=clock
			if t<BACK then arrive(t); return end
			Puppet.stand(hero,t)
			local go=smooth(t,GO,GO+1)
			hero.at=STAGE*A(0,math.pi*smooth(t,31.6,31.7)+.12*math.sin(t*.8)*go,0)*CF(0,0,-math.max(0,t-GO-.4)*pace)
			Puppet.walk(hero,t*.55,go)
			hero.look,hero.lookWeight=A(rad(17),.35*math.sin(t*.6),0),.95
		end
		hero.arms=function()
			local t=clock
			touch(t,6.2,10.4)
			local grope=smooth(t,30.6,32.8)
			for i=1,2 do
				local wave=.35*math.sin(t*1.3+i*2)
				Puppet.hand(hero,i,V(.55+.25*wave,.35+.3*wave,-1.85),V(.05,.35,-1),V(-1,.2,0),grope)
			end
		end
		shoot=function(t:number)
			if t<BLIND then return opening(math.min(t,10.8)) end
			if inside(t) then return field.view(t-BLIND+2) end
			if t<31.6 then
				local k=smooth(t,BACK,31.6)
				return CFrame.lookAt(at(-1.35+.3*k,4.5,-3.3+.7*k)+breathe(t)*.5,HEAD.Position+V(.1,-.1,0)),32
			end
			local k=smooth(t,31.6,42)
			return CFrame.lookAt(at(4.6-1.2*k,2.2+.9*k,13.5+3.2*k)+breathe(t),hero.at.Position+V(0,3.6,0)),44
		end
		veil=function(t:number)
			return smooth(t,9.6,10.9)*(1-smooth(t,11.6,13.6)),rgb(250,252,255)
		end

	elseif kind=="mankind" then
		-- ======================================================== видения: город гаснет, люди исчезают, качели
		local city=FAR
		local plain=FAR*CF(900,0,0)
		local windows:{{part:Part,off:number,color:Color3}}={}
		part(city*CF(0,-1,-80),V(700,2,500),M.Asphalt,rgb(26,28,32))
		for row=0,2 do
			for i=1,9 do
				local w,h,d=rng:NextNumber(17,28),rng:NextNumber(24,46)+row*13,14
				local x,z=(i-5)*31+rng:NextNumber(-4,4)+(row%2)*13,-52-row*46
				part(city*CF(x,h/2,z),V(w,h,d),M.Concrete,rgb(38,41,48))
				local cols,rows=math.floor(w/3.4),math.floor(h/(5.4+row*1.6))
				for c=1,cols do for f=1,rows do
					if rng:NextNumber()<.52 then
						local color=if rng:NextNumber()<.75 then rgb(150,104,52) else rgb(92,108,132)
						local p=part(city*CF(x+(c-(cols+1)/2)*3.2,f*(h-3)/rows,z+d/2+.06),V(1.7,2.1,.1),M.Neon,color)
						p.CastShadow=false
						-- свет уходит волной от камеры к дальним домам
						table.insert(windows,{part=p,color=color,off=11.9+row*.85+math.abs(x)*.006+rng:NextNumber(0,.7)})
					end
				end end
			end
		end
		for i=-4,4 do -- фонари вдоль улицы
			part(city*CF(i*26,4.5,-30),V(.3,9,.3),M.Metal,rgb(40,42,44))
			local p=part(city*CF(i*26,9.1,-29.4),V(.5,.24,1.4),M.Neon,rgb(170,118,60))
			local l=Instance.new("PointLight")
			l.Color,l.Range,l.Brightness,l.Parent=rgb(255,190,110),26,1.8,p
			table.insert(windows,{part=p,color=p.Color,off=14.4+math.abs(i)*.12})
		end
		-- площадь с людьми, та же площадка с качелями
		part(plain*CF(0,-1,-60),V(500,2,420),M.Concrete,rgb(112,114,112))
		for i=1,7 do
			local x=(i-4)*34
			part(plain*CF(x,17,-120),V(28,34,14),M.Concrete,rgb(120,122,120))
			for f=0,7 do part(plain*CF(x,3.4+f*4,-112.95),V(26,2,.2),M.SmoothPlastic,rgb(30,34,38)) end
			for c=0,6 do part(plain*CF(x-12+c*4,17,-112.9),V(1.5,34,.5),M.Concrete,rgb(112,114,112)) end
		end
		local crowd:{{p:Puppet.Puppet,off:number}}={}
		local looks=kits.Crowd:GetChildren()
		for i=1,15 do
			local x,z=((i-1)%5-2)*4.6+rng:NextNumber(-1,1),-math.floor((i-1)/5)*6-6+rng:NextNumber(-1.5,1.5)
			local p=actor(looks[(i*7+math.floor((i-1)/5)*2)%#looks+1],plain*CF(x,0,z)*A(0,math.pi+rng:NextNumber(-.7,.7),0))
			local phase=rng:NextNumber(0,9)
			p.step=function() Puppet.stand(p,clock+phase) end
			table.insert(crowd,{p=p,off=17.2+rng:NextNumber(0,2)})
		end
		local swingAt=plain*CF(60,0,-20)
		for _,s in {-1,1} do
			for _,d in {-1,1} do part(swingAt*CF(s*3.2,3.6,d*1.2)*A(rad(-d*18),0,0),V(.28,7.8,.28),M.Metal,rgb(150,60,48)) end
		end
		part(swingAt*CF(0,7.1,0),V(6.9,.28,.28),M.Metal,rgb(150,60,48))
		local seat=part(swingAt,V(1.9,.16,.8),M.WoodPlanks,rgb(120,96,70))
		local ropes={part(swingAt,V(.07,5.2,.07),M.Metal,rgb(70,70,70)),part(swingAt,V(.07,5.2,.07),M.Metal,rgb(70,70,70))}
		local ball=part(swingAt*CF(2.4,.55,-2.4),V(1.1,1.1,1.1),M.SmoothPlastic,rgb(168,52,44))
		ball.Shape=Enum.PartType.Ball
		local night,grey=Light.hour(0),Light.hour(9)
		night.exposure=.35
		grey.saturation,grey.sun=-.4,1.1
		local scene=""
		tick=function(t:number)
			local now=if t<10.8 then "" elseif t<16 then "city" elseif t<24.6 then "plain" else ""
			if now~=scene then
				scene=now
				if now=="" then Light.stage(nil); Rain.hold(nil)
				else
					Light.stage(function() if now=="city" then return night,Light.clear(),0,0 end; return grey,Light.grey(),9,0 end)
					Rain.hold("Clear")
				end
			end
			for _,w in windows do
				local on=t<w.off or (t<w.off+.35 and noise(t*30,w.off)>.1)
				w.part.Material=if on then M.Neon else M.SmoothPlastic
				w.part.Color=if on then w.color else rgb(14,16,20)
				local l=w.part:FindFirstChildOfClass("PointLight")
				if l then l.Enabled=on end
			end
			for _,c in crowd do fade(c.p,smooth(t,c.off,c.off+.5)) end
			local swing=rad(24)*math.exp(-math.max(0,t-20.4)*.16)*math.sin((t-20.4)*2.3)
			local hang=swingAt*CF(0,7.1,0)*A(swing,0,0)
			seat.CFrame=hang*CF(0,-5.2,0)
			for i,r in ropes do r.CFrame=hang*CF(if i==1 then -.85 else .85,-2.6,0) end
			-- свет в зале гаснет, последним камень
			local rest=1-smooth(t,25.4,31.5)
			shine((1+.3*smooth(t,8,10.6))*(1-smooth(t,32,33.9)),rest*(if t>25 and noise(t*14,2)>.42 then .5 else 1))
		end
		table.insert(ends,function() Light.stage(nil); Rain.hold(nil) end)
		hero.step=function()
			local t=clock
			arrive(t)
			local turn=smooth(t,26.6,28)
			hero.at*=A(0,rad(158)*turn-rad(70)*smooth(t,30.4,31.6),0)
			if t>24.6 then
				Puppet.walk(hero,t,.5*smooth(t,26.6,26.9)*(1-smooth(t,27.7,28))+.5*smooth(t,30.4,30.7)*(1-smooth(t,31.4,31.7)))
				hero.look,hero.lookWeight=A(rad(4),.7*math.sin((t-25)*1.5),0),.85
			end
		end
		shoot=function(t:number)
			if t<10.8 then return opening(t) end
			if t<16 then
				local k=smooth(t,10.4,16.4)
				return CFrame.lookAt((city*CF(-9+7*k,21+3*k,34-5*k)).Position,(city*CF(0,20,-60)).Position),58
			elseif t<20.4 then
				local k=smooth(t,15.8,20.6)
				return CFrame.lookAt((plain*CF(3-2*k,4.6,8.5-2.2*k)).Position,(plain*CF(0,3.4,-12)).Position),50
			elseif t<24.6 then
				local k=smooth(t,20.2,24.8)
				return CFrame.lookAt((swingAt*CF(9.6-1.4*k,3.2,8.8-1.2*k)).Position,(swingAt*CF(0,3.2,0)).Position),46
			end
			local k=smooth(t,24.6,35)
			return CFrame.lookAt(at(-4.8-1.6*k,2.8+1.4*k,10.5+4.5*k)+breathe(t),at(0,4.4+1.6*k,-4)),48
		end

	else
		-- ======================================================== серебро
		local silver=actor(heroKit,STAGE)
		local cloth=silver.model:FindFirstChild("Headgear")
		local veilCloth=cloth and cloth:FindFirstChild("mask_canvas")
		if veilCloth then veilCloth:Destroy() end
		Puppet.paint(silver,M.SmoothPlastic,rgb(104,110,118),.34,0)
		local shell:{BasePart}={}
		for _,d in silver.model:GetDescendants() do
			if d:IsA("MeshPart") then d.LocalTransparencyModifier=1; table.insert(shell,d) end
		end
		local ring=part(STAGE,V(1,1,1),M.Neon,rgb(214,232,246))
		ring.Transparency=1
		local cold=Instance.new("PointLight")
		cold.Color,cold.Range,cold.Brightness,cold.Shadows=rgb(206,228,246),9,0,false
		cold.Parent=ring
		local spark=Instance.new("ParticleEmitter")
		spark.Texture=Fx.GLOW
		spark.Rate=0
		spark.Lifetime=NumberRange.new(.4,1.1)
		spark.Speed=NumberRange.new(.2,1)
		spark.SpreadAngle=Vector2.new(180,180)
		spark.Size=NumberSequence.new(.12,0)
		spark.Color=ColorSequence.new(rgb(224,238,250))
		spark.LightEmission=1
		spark.Parent=ring
		-- пыль садится годами
		local dust=part(STAGE*CF(0,10,0),V(18,1,18),M.SmoothPlastic,Color3.new())
		dust.Transparency=1
		local mote=Instance.new("ParticleEmitter")
		mote.Texture=Fx.GLOW
		mote.Rate=0
		mote.Lifetime=NumberRange.new(5,8)
		mote.Speed=NumberRange.new(.6,1.4)
		mote.EmissionDirection=Enum.NormalId.Bottom
		mote.SpreadAngle=Vector2.new(30,30)
		mote.Size=NumberSequence.new(.09)
		mote.Transparency=NumberSequence.new(.45)
		mote.Color=ColorSequence.new(rgb(188,190,186))
		mote.Parent=dust
		local START,DONE=12.2,23.2
		local function level(t:number):number return -.2+6.2*((t-START)/(DONE-START)) end -- докуда дошло серебро, над полом
		local function pose(p:Puppet.Puppet)
			local t=math.min(clock,DONE-1.2) -- застыл
			arrive(t)
			p.at=hero.at
			if p~=hero then
				Puppet.stand(p,t)
			end
			local fear=smooth(t,14,15)
			p.look=A(rad(20)-rad(46)*fear*(1-smooth(t,18.6,20.2))+rad(6)*smooth(t,18.6,20.2),0,0)
			p.lookWeight=.95
		end
		local function arms(p:Puppet.Puppet)
			local t=math.min(clock,DONE-1.2)
			if p==hero then touch(t,6.2,10.6) end
			-- отдёргивает руки к лицу и не успевает
			local w=smooth(t,14.4,16.6)
			Puppet.hand(p,1,V(.95,.02,-1.2),V(.1,.9,-.35),V(1,.2,0),w)
			Puppet.hand(p,2,V(1.15,.2,-1.15),V(.15,.95,-.2),V(1,.2,0),w)
		end
		hero.step=function() pose(hero) end
		hero.arms=function() arms(hero) end
		silver.step=function() pose(silver) end
		silver.arms=function() arms(silver) end
		local guests:{Puppet.Puppet}={}
		for _,q in {{-6.4,4,26},{7.8,.8,20},{-4,8.6,30},{9.4,6,24}} do
			local p=kneeler(q[1],q[2],q[3])
			fade(p,1)
			table.insert(guests,p)
		end
		tick=function(t:number)
			local h=level(t)
			local floor=STAGE.Position.Y
			for _,d in shell do
				local y=d.Position.Y-floor
				d.LocalTransparencyModifier=1-smooth(h,y-.35,y+.35)
			end
			if t>DONE+.4 then fade(hero,1) end
			local on=smooth(t,START,START+.5)*(1-smooth(t,DONE-.6,DONE))
			ring.CFrame=hero.at*CF(0,math.clamp(h,0,6),0)
			cold.Brightness=2.4*on
			spark.Rate=90*on
			-- годы: свет мигает днями, люди приходят и уходят
			local years=t>=25 and t<34.6
			mote.Rate=if t>=25 then 60 else 0
			local day=if years then .55+.75*(.5+.5*math.sin((t-25)*(2+1.1*(t-25)))) else 1
			shine(1+.35*on-(if t>=34.6 then .45 else 0),if t>=34.6 then .7 else day)
			for i,p in guests do
				fade(p,if years and noise((t-25)*.9,i*7.3)>.02 and t<32.5 then 0 else 1)
			end
		end
		shoot=function(t:number)
			if t<10.8 then return opening(t) end
			if t<19.4 then
				local k=smooth(t,11.6,19)
				return CFrame.lookAt(at(-3.4+.5*k,1.1+3.3*k,-4.6+.4*k)+breathe(t)*.5,at(.1,.9+3.5*k,0)),50
			elseif t<25 then
				local k=smooth(t,19.4,25)
				return CFrame.lookAt(at(-1.5,4.7,-3.7+.5*k)+breathe(t)*.4,HEAD.Position+V(.1,-.15,0)),34
			elseif t<34.6 then
				local k=smooth(t,25,34.6)
				return CFrame.lookAt(at(5.6-1.5*k,3.2+.6*k,13+2*k),at(0,4.8,-4)),50
			end
			local k=smooth(t,34.6,42)
			return CFrame.lookAt(at(1.9-.5*k,4.6,-3.5+.7*k),HEAD.Position+V(-.05,-.1,0)),32
		end
	end

	local loop=Run.PreSimulation:Connect(function()
		for _,p in actors do Puppet.draw(p) end
	end)
	local function view(t:number):(CFrame,number)
		clock=t
		hall()
		away.step()
		if tick then tick(t) end
		return shoot(t)
	end
	view(-1)
	return {
		ready=function() return (found and (waits==nil or waits())) or os.clock()-started>12 end,
		view=view,
		veil=veil,
		destroy=function()
			loop:Disconnect()
			for _,f in ends do f() end
			away.stop()
			root:Destroy()
		end,
	}
end
return WishScene
