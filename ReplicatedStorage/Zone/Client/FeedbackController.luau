--!strict
local Clips=require(script.Parent.Clips)
local Handling=require(script.Parent.HandlingSounds)
local Shots=require(script.Parent.ShotSounds)
local function new()
	local output=Instance.new("AudioDeviceOutput")
	output.Name="ZoneOutput"
	output.Player=game:GetService("Players").LocalPlayer
	output.Parent=game:GetService("SoundService")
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
	-- Щелчки магазина и затвора: куски одного файла, имена событий в ViewClips.
	local handles={voice(Clips.HANDLING,.4),voice(Clips.HANDLING,.4),voice(Clips.HANDLING,.4)}
	local handleIndex=1
	local function handle(name:string)
		local region=Handling[name]
		if not region then return end
		local player=handles[handleIndex]
		handleIndex=handleIndex%#handles+1
		player:Stop()
		player.PlaybackRegion=region
		player.PlaybackSpeed=.96+math.random()*.08
		player.TimePosition=region.Min
		player:Play()
	end
	-- Creator Store: Murklit, Rifle Gunshot. Keep the pool bounded during bursts.
	local reports={voice("128799811976358",.2),voice("128799811976358",.2)}
	local voiceIndex=1
	-- Свои выстрелы: отдельные голоса, чтобы чужая стрельба их не обрывала.
	local own={voice("128799811976358",.3),voice("128799811976358",.3)}
	local ownIndex=1
	-- Глушитель: свой хлопок и лязг затвора у каждого ствола, три варианта по кругу.
	local soft={voice(Clips.SHOTS,.45),voice(Clips.SHOTS,.45),voice(Clips.SHOTS,.45)}
	local softIndex=1
	local function report(pitch:number,muffled:string?)
		local set=muffled and Shots[muffled]
		if set then
			local sound=soft[softIndex]
			local region=set[(softIndex-1)%#set+1]
			softIndex=softIndex%#soft+1
			sound:Stop()
			sound.PlaybackRegion=region
			sound.PlaybackSpeed=.97+math.random()*.06
			sound.TimePosition=region.Min
			sound:Play()
			return
		end
		local sound=own[ownIndex]
		ownIndex=3-ownIndex
		sound.PlaybackSpeed=pitch
		sound.TimePosition=0
		sound:Play()
	end
	local audible=false
	local lastReport=0
	local blast=voice("128799811976358",.6)
	blast.PlaybackSpeed=.45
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
	local function shot(origin:Vector3,endpoints:{Vector3})
		local cam=workspace.CurrentCamera
		if not cam or (origin-cam.CFrame.Position).Magnitude>600 then return end
		if audible and os.clock()-lastReport>.07 then
			lastReport=os.clock()
			local sound=reports[voiceIndex]
			voiceIndex=3-voiceIndex
			sound.Volume=.32/(1+(origin-cam.CFrame.Position).Magnitude/55)
			sound.TimePosition=0
			sound:Play()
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
	local function boom(position:Vector3,radius:number)
		local cam=workspace.CurrentCamera
		if not cam then return end
		local distance=(position-cam.CFrame.Position).Magnitude
		if distance>700 then return end
		if audible then
			blast.Volume=.8/(1+distance/70)
			blast.TimePosition=0
			blast:Play()
		end
		local core=glow(Vector3.one*2,CFrame.new(position),.35)
		core.Shape=Enum.PartType.Ball
		Tween:Create(core,TweenInfo.new(.3,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.one*radius*.7}):Play()
		local light=Instance.new("PointLight")
		light.Color=core.Color
		light.Range=math.min(60,radius*2)
		light.Brightness=8
		light.Parent=core
		Tween:Create(light,TweenInfo.new(.35),{Brightness=0}):Play()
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
	local drops=spray("rbxasset://textures/particles/sparkles_main.dds",NumberSequence.new(.13,.05),NumberRange.new(6,17),NumberRange.new(.25,.5),28,42,.05)
	drops.Squash=NumberSequence.new(1.4)
	drops.Orientation=Enum.ParticleOrientation.VelocityParallel
	local mist=spray("rbxasset://textures/particles/smoke_main.dds",NumberSequence.new(.35,1.3),NumberRange.new(1,4),NumberRange.new(.3,.55),40,3,.45)
	local function wound(position:Vector3,direction:Vector3,headshot:boolean)
		local cam=workspace.CurrentCamera
		if not cam or (position-cam.CFrame.Position).Magnitude>220 then return end
		wounds.CFrame=CFrame.lookAlong(position,direction)
		drops:Emit(if headshot then 20 else 12)
		mist:Emit(if headshot then 5 else 3)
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
	return {update=update,hit=hit,wound=wound,shot=shot,report=report,boom=boom,signal=signal,click=function() click.TimePosition=0; click:Play() end,handle=handle}
end
return {new=new}
