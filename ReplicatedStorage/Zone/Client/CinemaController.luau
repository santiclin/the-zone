--!strict
-- Фон главного меню, вступление новой игры и последняя сцена (HomeScene): дорога смерти, грузовик, удар молнии, потом чёрный экран с голосом Пидоровича.
-- Картинка идёт по времени звука, поэтому молния и субтитры не расходятся с записью (scripts/audio/intro.py).
local W=require(script.Parent.Widgets)
local Road=require(script.Parent.RoadScene)
local Clips=require(script.Parent.Clips)
local Lines=require(script.Parent.IntroLines)
local Home=require(script.Parent.HomeScene)
local Wish=require(script.Parent.WishScene)
local Capsule=require(script.Parent.CapsuleScene)
local Last=require(script.Parent.EndingLines)
local U=UDim2.new
local V=Vector3.new
local STORM=NumberRange.new(0,24)
local THUNDER:{[string]:{at:number,wait:number,volume:number}}={ -- границы в scripts/audio/intro.py
	near={at=24.5,wait=.12,volume=1},
	roll={at=38.5,wait=1.1,volume=.85},
	far={at=45.5,wait=2.2,volume=.75},
}
local HAUL_FLASH={.25,11.1,21.9} -- отсветы грозы сквозь закрытые веки
local LOAD=6 -- сколько ждать звук, прежде чем начать без него
local DIM=1.4 -- за сколько гаснет экран после последней капсулы
local HUSH=3.6 -- сколько стоит чёрный экран перед лугом
-- Веки при пробуждении: время и насколько открыты.
local LIDS={{0,0},{.5,0},{1,.3},{1.45,.04},{2.4,.62},{3.2,1}}
local WAKE=3.2

local function eyes(t:number):number
	for i=2,#LIDS do
		local a,b=LIDS[i-1],LIDS[i]
		if t<b[1] then
			local k=(t-a[1])/(b[1]-a[1])
			return a[2]+(b[2]-a[2])*k*k*(3-2*k)
		end
	end
	return 1
end

local function new(root:Frame,options:{[string]:boolean})
	local layer=W.frame(root,"Cinema",U(),U(1,0,1,0),W.ink)
	layer.BackgroundTransparency=1
	layer.Visible=false
	local black=W.frame(layer,"Fade",U(0,-100,0,-100),U(1,200,1,200),Color3.new()) -- covers the top bar too
	local top=W.frame(layer,"BarTop",U(0,-100,0,-100),U(1,200,.03,100),Color3.new())
	local bottom=W.frame(layer,"BarBottom",U(0,-100,1,100),U(1,200,.12,100),Color3.new())
	bottom.AnchorPoint=Vector2.new(0,1)
	local caption=W.label(layer,"",U(.5,0,.965,0),U(.86,0,0,110),24,W.paper,Enum.Font.RobotoCondensed)
	caption.Name="Subtitle"
	caption.AnchorPoint=Vector2.new(.5,1)
	caption.TextXAlignment=Enum.TextXAlignment.Center
	caption.TextYAlignment=Enum.TextYAlignment.Bottom
	local width=Instance.new("UISizeConstraint")
	width.MaxSize=Vector2.new(920,110)
	width.Parent=caption
	local who=W.label(layer,"ПИДОРОВИЧ",U(.5,0,.5,-70),U(0,300,0,24),15,W.brass,W.head)
	who.AnchorPoint=Vector2.new(.5,1)
	who.TextXAlignment=Enum.TextXAlignment.Center
	local big=W.label(layer,"THE ZONE",U(.5,0,.47,0),U(.9,0,0,90),62,W.paper,W.head)
	big.Name="LastTitle"
	big.AnchorPoint=Vector2.new(.5,.5)
	big.TextXAlignment=Enum.TextXAlignment.Center
	big.Visible=false
	local grade=Instance.new("ColorCorrectionEffect")
	grade.Name="ZoneCinema"
	grade.Enabled=false
	grade.Parent=game:GetService("Lighting")
	local blur=Instance.new("BlurEffect")
	blur.Name="ZoneWake"
	blur.Size=0
	blur.Enabled=false
	blur.Parent=game:GetService("Lighting")

	local storm,thunder,truck,tale,rescue=Clips.flat(),Clips.flat(),Clips.flat(),Clips.flat(),Clips.flat()
	local mode=""
	local part="" -- вступление: "wait", "road", "haul"; последняя сцена: "dim", "black", "meadow"
	local clock=0
	local dark=1
	local waking=false
	local scene:Road.Scene?=nil
	local field:any=nil -- HomeScene, WishScene или CapsuleScene
	local last:Last.Scene=Last.refusal
	local fate="refusal"
	local finish:(()->())?=nil
	local rolls:{{at:number,kind:string}}={}
	local loud=false -- звучит ли сейчас ливень меню
	local lastSize=0
	local lead,heardTale=0,false

	local function stage():Road.Scene?
		if scene then return scene end
		local assets=game:GetService("ReplicatedStorage"):FindFirstChild("Zone")
		local kit=assets and assets:FindFirstChild("WorldAssets")
		if kit and kit:FindFirstChild("Road") then scene=Road.new(kit) end
		return scene
	end
	local function clear()
		if scene then scene.destroy(); scene=nil end
		if field then field.destroy(); field=nil end
	end
	local function hush()
		for _,v in {storm,thunder,truck,tale,rescue} do v.stop() end
		loud=false
		table.clear(rolls)
	end
	local function complete()
		local done=finish
		finish=nil
		if done then done() end
	end
	local skip=W.button(layer,"Пропустить",U(1,-16,1,-8),U(0,124,0,38),complete)
	skip.AnchorPoint=Vector2.new(1,1)
	local function bars(on:boolean)
		top.Visible,bottom.Visible=on,on
		top.Size,bottom.Size=U(1,200,.03,100),U(1,200,.12,100) -- сверху ещё полоса Roblox
	end
	local function begin(kind:string)
		mode=kind
		clock=0
		dark=1
		waking=false
		black.BackgroundColor3=Color3.new()
		black.BackgroundTransparency=0
		blur.Enabled=false
		caption.Text=""
		who.Visible=false
		layer.Visible=true
		local intro=kind=="intro"
		bars(intro)
		skip.Visible=intro
		grade.Saturation=if intro then -.18 else -.1
		grade.Contrast=if intro then .1 else .05
		grade.Enabled=true
		stage()
	end
	-- Готовит сцену и звук, пока игрок смотрит на экран загрузки.
	local function prepare()
		stage()
		storm.preload(Clips.INTRO_STORM)
		thunder.preload(Clips.INTRO_STORM)
		truck.preload(Clips.INTRO_TRUCK)
	end
	local function title()
		if mode=="title" then return end
		finish=nil
		hush()
		begin("title")
		tale.preload(Clips.INTRO_ROAD)
		rescue.preload(Clips.INTRO_HAUL)
	end
	local function intro(done:()->())
		hush()
		begin("intro")
		part="wait"
		tale.preload(Clips.INTRO_ROAD)
		rescue.preload(Clips.INTRO_HAUL)
		finish=done
	end
	-- Последняя сцена: экран гаснет там, где игрок решил, под чёрным собирается место из EndingLines.
	local function epilogue(id:string,done:()->())
		hush()
		fate=if Last[id] then id else "refusal"
		last=Last[fate]
		mode="epilogue"
		part="dim"
		clock=0
		dark=0
		waking=false
		black.BackgroundColor3=Color3.new()
		black.BackgroundTransparency=1
		blur.Enabled=false
		grade.Enabled=false
		caption.Text=""
		who.Visible=false
		big.TextTransparency=1
		big.Visible=true
		layer.Visible=true
		bars(false)
		skip.Visible=false
		tale.preload((Clips::any)[last.sound])
		finish=done
	end
	-- Hands the camera back to the player, looking where the character looks.
	local function stop()
		if mode=="" or mode=="out" then return end
		local cam=workspace.CurrentCamera
		local char=game:GetService("Players").LocalPlayer.Character
		local body=char and char:FindFirstChild("HumanoidRootPart")
		if cam then
			if body and body:IsA("BasePart") then
				local eye=body.Position+V(0,1.5,0)
				cam.CFrame=CFrame.lookAt(eye,eye+body.CFrame.LookVector)
			end
			cam.CameraType=Enum.CameraType.Custom
		end
		waking=mode=="intro"
		hush()
		clear()
		finish=nil
		mode="out"
		part=""
		clock=0
		dark=1
		black.BackgroundColor3=Color3.new()
		black.BackgroundTransparency=if waking then 1 else 0
		caption.Text=""
		who.Visible=false
		big.Visible=false
		skip.Visible=false
		grade.Enabled=false
		bars(waking)
		if waking then
			top.Size,bottom.Size=U(1,200,.5,100),U(1,200,.5,100)
			blur.Size=26
			blur.Enabled=true
		end
	end
	local function look(cam:Camera,at:CFrame)
		cam.CameraType=Enum.CameraType.Scriptable
		cam.CFrame=at
		cam.Focus=at
	end
	local function speak(list:{Last.Line},t:number,middle:boolean)
		local line:Last.Line?=nil
		for _,l in list do
			if t>=l.from-.15 and t<l.to+.55 then line=l end
		end
		local view=layer.AbsoluteSize
		local size=math.round(math.clamp(view.Y/720,.75,1.8)*(if middle then 29 else 25))
		if size~=lastSize then
			lastSize=size
			caption.TextSize=size
			who.TextSize=math.round(size*.62)
		end
		caption.Position=if middle then U(.5,0,.5,55) else U(.5,0,.965,0)
		if not line then
			caption.Text=""
			who.Visible=false
			return
		end
		if caption.Text~=line.text then caption.Text=line.text end
		local open=math.clamp(math.min((t-line.from+.15)/.25,(line.to+.55-t)/.4),0,1)
		caption.TextTransparency=1-open
		caption.TextStrokeTransparency=1-.6*open
		-- в чёрном кадре вступления говорит один Пидорович, в последних сценах имя есть у всех, кроме Меченого
		who.Visible=middle or line.who~=nil
		who.Text=string.upper(if middle then "Пидорович" else line.who or "")
		who.TextTransparency=1-open
		who.Position=if middle then U(.5,0,.5,55-caption.TextBounds.Y-8) else U(.5,0,.965,-caption.TextBounds.Y-8)
	end
	-- Часы сцены идут ровно и подтягиваются к звуку; без звука идут сами.
	local function tick(dt:number,voice:Clips.Voice,length:number)
		clock+=dt
		local heard=voice.time()
		if heard and heard>0 and heard<length then
			local gap=heard-clock
			clock+=if math.abs(gap)>.5 then gap else gap*math.min(1,dt*3)
		end
	end
	local function play(voice:Clips.Voice,asset:string,length:number)
		if options.sound then voice.play(asset,NumberRange.new(0,length),1) end
	end

	-- Returns the field of view while a scene is on, nil when the player owns the camera.
	local function update(dt:number,cam:Camera):number?
		if mode=="" then return nil end
		if mode=="out" then
			clock+=dt
			if waking then
				local open=eyes(clock)
				top.Size,bottom.Size=U(1,200,.5*(1-open),100*(1-open)),U(1,200,.5*(1-open),100*(1-open))
				blur.Size=26*(1-math.clamp(clock/WAKE,0,1))
				if clock>=WAKE then
					waking=false
					blur.Enabled=false
					mode=""
					layer.Visible=false
				end
				return nil
			end
			dark=math.max(0,dark-dt/1.6)
			black.BackgroundTransparency=1-dark
			if dark==0 then mode=""; layer.Visible=false end
			return nil
		end
		if mode=="epilogue" then
			if part=="dim" then
				clock+=dt
				black.BackgroundTransparency=1-math.clamp(clock/DIM,0,1)
				if clock>=DIM then part="black"; clock=0 end
				return nil
			end
			if part=="black" then
				clock+=dt
				black.BackgroundTransparency=0
				skip.Visible=clock>1.5
				if not field then
					local zone=game:GetService("ReplicatedStorage"):FindFirstChild("Zone")
					local kit=zone and zone:FindFirstChild("WorldAssets")
					if kit and kit:FindFirstChild("Meadow") then
						if fate=="refusal" then field=Home.new(kit,options)
						elseif kit:FindFirstChild("Endings") then
							field=if fate=="joined" then Capsule.new(kit) else Wish.new(kit,fate)
						end
					end
				end
				if field then look(cam,(field.view(if field.lead then -100 else -1))) end
				local heard=not options.sound or tale.ready()
				if clock>HUSH and (field==nil or field.ready()) and (heard or clock>HUSH+LOAD) then
					part="meadow"
					-- у сцены бывает начало до звука: часы идут с минуса, звук вступает на нуле
					lead=if field and field.lead then field.lead() else 0
					clock=-lead
					heardTale=false
					bars(true)
				end
				return 46
			end
			tick(dt,tale,last.finish+1.4)
			if clock>=0 and not heardTale then
				heardTale=true
				play(tale,(Clips::any)[last.sound],last.finish+1.4)
			end
			speak(last.lines,clock,false)
			-- из темноты в свет, между кадрами мягкая склейка, в конце снова темнота
			local shade=1-math.clamp((clock+lead-(if lead>0 then .2 else .8))/(if lead>0 then 1.4 else 3.2),0,1)
			for _,cut in (if field and field.cuts then field.cuts else last.cuts)::{number} do shade=math.max(shade,1-math.clamp(math.abs(clock-cut)/.32,0,1)) end
			shade=math.max(shade,math.clamp((clock-last.dark)/3,0,1))
			local tone=Color3.new()
			if field and field.veil then
				local over,color=field.veil(clock)
				if over>shade then shade,tone=over,color end
			end
			black.BackgroundColor3=tone
			black.BackgroundTransparency=1-shade
			local k=math.clamp((clock-last.title)/1.6,0,1)*(1-math.clamp((clock-last.finish+1.2)/1.1,0,1))
			big.TextTransparency=1-k
			if clock>=last.finish then complete() end
			if not field then return 46 end
			local at,fov=field.view(clock)
			look(cam,at)
			return fov
		end
		local now=if mode=="title" or part=="wait" then stage() else scene
		if mode=="title" then
			if options.sound~=loud then
				loud=options.sound
				if loud then storm.play(Clips.INTRO_STORM,STORM,0,1,true) else storm.stop(); thunder.stop(); truck.stop() end
			end
			if not now or not now.ready() then
				look(cam,CFrame.new(0,1300,5200))
				return 50
			end
			clock+=dt
			dark=math.max(0,dark-dt/1.4)
			black.BackgroundTransparency=1-dark
			storm.volume(.55*(1-dark))
			local at,fov,cue=now.title(dt,false)
			if cue=="truck" then
				if loud then truck.play(Clips.INTRO_TRUCK,NumberRange.new(0,14),.8) end
			elseif cue and THUNDER[cue] then
				table.insert(rolls,{at=clock+THUNDER[cue].wait,kind=cue})
			end
			for i=#rolls,1,-1 do
				if clock>=rolls[i].at then
					local roll=THUNDER[rolls[i].kind]
					table.remove(rolls,i)
					if loud then thunder.play(Clips.INTRO_STORM,NumberRange.new(roll.at,roll.at+6.5),roll.volume) end
				end
			end
			look(cam,at)
			return fov
		end
		if part=="wait" then
			clock+=dt
			look(cam,CFrame.new(0,1300,5200))
			local heard=not options.sound or tale.ready()
			if (now==nil or now.ready()) and (heard or clock>LOAD) then
				part="road"
				clock=0
				play(tale,Clips.INTRO_ROAD,Lines.roadEnd)
			end
			return 50
		end
		if part=="road" then
			tick(dt,tale,Lines.roadEnd)
			speak(Lines.road::any,clock,false)
			if clock<Lines.strike+.16 and now then
				local at,fov=now.road(clock)
				look(cam,at)
				local white=clock>=Lines.strike
				black.BackgroundColor3=if white then Color3.fromRGB(236,242,255) else Color3.new()
				black.BackgroundTransparency=if white then 0 else math.clamp((clock-1.9)/1.6,0,1)
				return fov
			end
			black.BackgroundColor3=Color3.new()
			black.BackgroundTransparency=0
			bars(false)
			clear()
			if clock>=Lines.roadEnd-.05 then
				part="haul"
				clock=0
				tale.stop()
				play(rescue,Clips.INTRO_HAUL,Lines.haulEnd)
			end
			return 50
		end
		tick(dt,rescue,Lines.haulEnd)
		speak(Lines.haul::any,clock,true)
		local glow=0
		for _,at in HAUL_FLASH do
			local t=clock-at
			if t>=0 and t<1 then glow=math.max(glow,if t<.07 then 1 elseif t<.14 then .3 else math.exp(-(t-.14)*5)) end
		end
		black.BackgroundColor3=Color3.new(.10*glow,.11*glow,.135*glow)
		if clock>=Lines.haulEnd-.05 then complete() end
		return 50
	end
	return {prepare=prepare,title=title,intro=intro,epilogue=epilogue,stop=stop,update=update,
		skip=function() if mode=="epilogue" and part~="dim" and (part~="black" or clock>1.5) then complete() end; if mode=="intro" and (part~="wait" or clock>1) then complete() end end,
		part=function():string return part end,
		waking=function():boolean return waking end,
		mode=function():string return mode end}
end
return {new=new}
