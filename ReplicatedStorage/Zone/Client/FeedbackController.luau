--!strict
local Clips=require(script.Parent.Clips)
local Mixer=require(script.Parent.Mixer)
local Arsenal=require(script.Parent.ArsenalSounds)
local Pain=require(script.Parent.Pain)
local Battle=require(script.Parent.BattleSounds)
local Gunfire=require(script.Parent.Gunfire)
local Blast=require(script.Parent.Blast)
local Fx=require(script.Parent.Fx)
local Brass=require(script.Parent.Brass)
local Meals=require(script.Parent.ItemSounds)
local Items=require(script.Parent.Parent.Shared.Items)
local function new()
	local output=Mixer.bus("sound")
	local function voice(id:string,volume:number):AudioPlayer
		local player=Instance.new("AudioPlayer")
		player.Asset="rbxassetid://"..id
		player.Volume=volume
		player.Parent=output
		local wire=Instance.new("Wire")
		wire.SourceInstance=player
		wire.TargetInstance=output
		wire.Parent=player
		return player
	end
	local click=voice("9119717523",.35)
	-- Оружие и ранения: куски одного файла. Голоса играют по кругу, чтобы звуки не обрывали друг друга.
	local function bank(count:number)
		local voices={}
		for i=1,count do voices[i]=voice(Clips.ARSENAL,.4) end
		local index=1
		return function(region:NumberRange,volume:number,speed:number?)
			local player=voices[index]
			index=index%#voices+1
			player:Stop()
			player.PlaybackRegion=region
			player.PlaybackSpeed=(speed or 1)*(.97+math.random()*.06)
			player.Volume=volume
			player.TimePosition=region.Min
			player:Play()
		end
	end
	local function pick(set:{NumberRange}):NumberRange return set[math.random(#set)] end
	-- Щелчки магазина и затвора: имена событий в ViewClips. Чего нет у ствола, берётся из общих.
	local clack=bank(4)
	local served:{[string]:AudioPlayer}={}
	for _,meal in Meals do if not served[meal.asset] then served[meal.asset]=voice(meal.asset,meal.volume) end end
	local function handle(name:string,weapon:string?)
		local meal=Meals[name]
		if meal then
			local player=served[meal.asset]
			local region=pick(meal.cuts)
			player:Stop()
			player.PlaybackRegion=region
			player.PlaybackSpeed=meal.speed*(.96+math.random()*.08)
			player.Volume=meal.volume
			player.TimePosition=region.Min
			player:Play()
			return
		end
		local own=weapon and Arsenal.hands[Items.base(weapon)]
		local region=(own and own[name]) or Arsenal.hands.common[name]
		if region then clack(region,.45) end
	end
	-- Свои выстрелы: отдельные голоса, чтобы чужая стрельба их не обрывала. Глушитель задаёт свой набор.
	local bang=bank(4)
	local function report(weapon:string,muffled:string?)
		local set=if muffled then Arsenal.soft[muffled] else Arsenal.shots[Items.base(weapon)]
		if set then bang(pick(set),if muffled then .45 else .6) end
	end
	-- Ранение: удар по телу, стон при заметном уроне. Урон, который капает, звучит с паузами.
	local body,throat=bank(3),bank(1)
	local quiet:{[string]:number}={}
	local nextGroan=0
	local function pain(amount:number,kind:string)
		local look=Pain.of(kind)
		local now=os.clock()
		if look.set and now>=(quiet[kind] or 0) then
			quiet[kind]=now+look.pause
			body(pick(Arsenal.hurt[look.set]),Pain.volume(amount))
		end
		if amount>=look.groan and now>=nextGroan then
			nextGroan=now+.9+math.random()*.7
			throat(pick(Arsenal.hurt.voice),.4+math.min(amount/80,.3))
		end
	end
	local function death()
		nextGroan=os.clock()+3
		throat(pick(Arsenal.hurt.death),.7)
		body(pick(Arsenal.hurt.fall),.5)
	end
	local audible=false
	local blast=bank(2)
	local chirp=voice("9119717523",.3)
	chirp.PlaybackSpeed=2.2
	local nextChirp=0
	local geiger=voice("17541330396",.17)
	geiger.Looping=true
	local tint=Instance.new("ColorCorrectionEffect")
	tint.Name="ZoneExposure"
	tint.Parent=game:GetService("Lighting")
	local Tween=game:GetService("TweenService")
	local flash=Instance.new("ColorCorrectionEffect")
	flash.Name="ZoneHit"
	flash.Enabled=false
	flash.Parent=game:GetService("Lighting")
	local fading:Tween?=nil
	local strength=0
	local struck=0
	local FADE=.45
	local function hit(amount:number)
		-- Continuous damage arrives in small ticks, a weak tick must not cut a strong flash short.
		local left=strength*math.max(0,1-(os.clock()-struck)/FADE)
		strength=math.max(left,math.clamp(amount/40,.12,.75))
		struck=os.clock()
		if fading then fading:Cancel() end
		flash.TintColor=Color3.new(1,1-strength,1-strength)
		flash.Enabled=true
		local fade=Tween:Create(flash,TweenInfo.new(FADE,Enum.EasingStyle.Linear),{TintColor=Color3.new(1,1,1)})
		fading=fade
		fade.Completed:Once(function(state) if state==Enum.PlaybackState.Completed then flash.Enabled=false end end)
		fade:Play()
	end
	local shots=Instance.new("Folder")
	shots.Name="ZoneShots"
	shots.Parent=workspace
	local gunfire=Gunfire.new(shots)
	local blasts=Blast.new(shots)
	local brass=Brass.new(shots)
	local function glow(size:Vector3,frame:CFrame,seconds:number):Part
		local p=Instance.new("Part")
		p.Anchored=true
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		p.CastShadow=false
		p.Material=Enum.Material.Neon
		p.Color=Color3.fromRGB(255,214,140)
		p.Transparency=.25
		p.Size=size
		p.CFrame=frame
		p.Parent=shots
		Tween:Create(p,TweenInfo.new(seconds),{Transparency=1}):Play()
		game:GetService("Debris"):AddItem(p,seconds)
		return p
	end
	local function shot(origin:Vector3,endpoints:{Vector3},weapon:string,fx:boolean)
		local cam=workspace.CurrentCamera
		if not cam or (origin-cam.CFrame.Position).Magnitude>600 then return end
		if audible then gunfire.shot(origin,endpoints,weapon) end
		local first=endpoints[1]
		if first and (first-origin).Magnitude>1 then
			if fx then brass.others(weapon,origin,first-origin,audible) end
			brass.deflect(origin,first,nil,fx,audible)
		end
		local muzzle=glow(Vector3.one*.5,CFrame.new(origin),.08)
		local light=Instance.new("PointLight")
		light.Color=muzzle.Color
		light.Range=14
		light.Brightness=4
		light.Parent=muzzle
		for _,point in endpoints do
			local path=point-origin
			local length=path.Magnitude
			-- A line that ends in the player's eyes would fill the screen.
			if (point-cam.CFrame.Position).Magnitude<3 then length-=3 end
			if length>1 then
				local tip=origin+path.Unit*length
				glow(Vector3.new(.07,.07,length),CFrame.lookAt(origin:Lerp(tip,.5),tip),.14)
			end
		end
	end
	-- Свой выстрел: гильза из окна и отскок пули от стены.
	local function spent(weapon:string,breech:()->CFrame?,look:CFrame,own:Model?,fx:boolean)
		local base=own and own.PrimaryPart
		if fx then brass.eject(weapon,breech,if base then base.AssemblyLinearVelocity else Vector3.zero,audible) end
		brass.deflect(look.Position,look.Position+look.LookVector*400,own,fx,audible)
	end
	-- Голубой след своего выстрела из гаусс-пушки.
	local function streak(muzzle:Vector3,look:CFrame,own:Instance?)
		local params=RaycastParams.new()
		params.FilterDescendantsInstances={own :: any,shots}
		local hit=workspace:Raycast(look.Position,look.LookVector*900,params)
		local tip=if hit then hit.Position else look.Position+look.LookVector*900
		local path=tip-muzzle
		if path.Magnitude<2 then return end
		local frame=CFrame.lookAt(muzzle:Lerp(tip,.5),tip)
		for i,width in {.05,.16} do
			local beam=glow(Vector3.new(width,width,path.Magnitude),frame,if i==1 then .5 else .25)
			beam.Color=if i==1 then Color3.fromRGB(214,238,255) else Color3.fromRGB(80,150,255)
			beam.Transparency=if i==1 then .1 else .7
		end
	end
	local function boom(position:Vector3,radius:number)
		local cam=workspace.CurrentCamera
		if not cam then return end
		local distance=(position-cam.CFrame.Position).Magnitude
		if distance>700 then return end
		if audible then
			local near=gunfire.boom(position)
			if near>.01 then blast(pick(Arsenal.boom),near) end
		end
		blasts.burst(position,radius)
	end
	local function slam(position:Vector3,radius:number)
		if audible then gunfire.thud(position) end
		blasts.burst(position,radius,true)
	end
	-- Кровь в месте попадания: брызги по ходу пули и тёмное облачко.
	local wounds=Instance.new("Part")
	wounds.Name="Wound"
	wounds.Anchored=true
	wounds.CanCollide=false
	wounds.CanTouch=false
	wounds.CanQuery=false
	wounds.Transparency=1
	wounds.Size=Vector3.one*.1
	wounds.Parent=shots
	local function spray(texture:string,size:NumberSequence,speed:NumberRange,life:NumberRange,spread:number,fall:number,fade:number):ParticleEmitter
		local e=Instance.new("ParticleEmitter")
		e.Texture=texture
		e.Color=ColorSequence.new(Color3.fromRGB(96,14,12),Color3.fromRGB(48,8,8))
		e.Size=size
		e.Transparency=NumberSequence.new(fade,1)
		e.Lifetime=life
		e.Speed=speed
		e.SpreadAngle=Vector2.new(spread,spread)
		e.Rotation=NumberRange.new(0,360)
		e.Acceleration=Vector3.new(0,-fall,0)
		e.EmissionDirection=Enum.NormalId.Front
		e.LightInfluence=1
		e.Enabled=false
		e.Parent=wounds
		return e
	end
	local drops=spray(Fx.SPARK,NumberSequence.new(.3,.12),NumberRange.new(6,17),NumberRange.new(.25,.5),28,42,.05)
	drops.Squash=NumberSequence.new(1.4)
	drops.Orientation=Enum.ParticleOrientation.VelocityParallel
	local mist=spray(Fx.PUFF,NumberSequence.new(.35,1.3),NumberRange.new(1,4),NumberRange.new(.3,.55),40,3,.45)
	local function wound(position:Vector3,direction:Vector3,headshot:boolean)
		local cam=workspace.CurrentCamera
		if not cam or (position-cam.CFrame.Position).Magnitude>220 then return end
		wounds.CFrame=CFrame.lookAlong(position,direction)
		drops:Emit(if headshot then 20 else 12)
		mist:Emit(if headshot then 5 else 3)
	end
	-- Обыск тайника, ящика и убитого звучит одинаково: молния рюкзака, следом шорох вещей. Взятая вещь шуршит коротко.
	local zip,rustle=voice(Clips.ZIPPER,.5),voice(Clips.RUSTLE,.5)
	local function part(player:AudioPlayer,from:number,to:number,speed:number,volume:number)
		player:Stop()
		player.PlaybackRegion=NumberRange.new(from,to)
		player.PlaybackSpeed=speed*(.95+math.random()*.1)
		player.Volume=volume
		player.TimePosition=from
		player:Play()
	end
	local searching,zipped=0,0
	local function loot(kind:string)
		searching+=1
		if kind=="open" then
			zipped=os.clock()
			part(zip,0,1.3,1,.6)
		elseif kind=="dig" then
			local mine=searching
			task.delay(math.max(0,.55-(os.clock()-zipped)),function() if searching==mine then part(rustle,0,2.3,1,.6) end end)
		elseif kind=="stop" then
			zip:Stop()
		else
			local from=math.random()*1.5
			part(rustle,from,from+.45,1.15,.7)
			clack(Arsenal.hands.common.click,.25)
		end
	end
	-- Радиоперехват: шипение и обрывок чужого разговора.
	local set=voice(Clips.BATTLE,.22)
	local function radio()
		if not audible or set.IsPlaying then return end
		local region=Battle.radio[math.random(#Battle.radio)]
		set.PlaybackRegion=region
		set.TimePosition=region.Min
		set:Play()
	end
	-- The detector chirps faster as the artifact gets closer.
	local function signal(level:number)
		if level<=0 or not audible or os.clock()<nextChirp then return end
		nextChirp=os.clock()+1.4-1.25*math.min(level,1)
		chirp.TimePosition=0
		chirp:Play()
	end
	local function update(hp:number,rad:number,enabled:boolean,audio:boolean)
		audible=audio
		local hurt=if enabled then math.clamp((40-hp)/40,0,1) else 0
		local dose=if enabled then math.clamp((rad-25)/75,0,1) else 0
		tint.Enabled=hurt+dose>0
		tint.Saturation=-hurt*.7
		tint.TintColor=Color3.new(1-dose*.25,1-hurt*.37,1-hurt*.4-dose*.3)
		local alarm=audio and rad>=30
		if alarm~=geiger.IsPlaying then
			if alarm then geiger:Play() else geiger:Stop() end
		end
	end
	return {update=update,hit=hit,wound=wound,shot=shot,spent=spent,streak=streak,report=report,boom=boom,slam=slam,shake=blasts.shake,radio=radio,signal=signal,click=function() click.TimePosition=0; click:Play() end,loot=loot,handle=handle,pain=pain,death=death}
end
return {new=new}
