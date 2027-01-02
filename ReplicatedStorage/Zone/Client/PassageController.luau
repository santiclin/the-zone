--!strict
-- Переход через люк, лодку, ворота или дверь: экран гаснет, идёт сцена, а мир в это время догружается.
-- Сервер переносит игрока сам (PassageService); здесь решается только, когда снова открыть глаза.
local W=require(script.Parent.Widgets)
local Clips=require(script.Parent.Clips)
local Ladder=require(script.Parent.LadderScene)
local Boat=require(script.Parent.BoatScene)
local Gate=require(script.Parent.GateScene)
local Steps=require(script.Parent.StepSounds)
local T=require(script.Parent.Parent.Shared.Types)
local Players=game:GetService("Players")
local U=UDim2.new
local V=Vector3.new

local CLOSE=.4 -- за сколько гаснет экран
local OPEN=.9 -- за сколько открывается на новом месте
local FADE=.45 -- край сцены
local LOAD=4 -- сколько ждать сцену
local LOST=14 -- дольше загрузку места не ждём
local WALK=3.2 -- дорога с проводником: столько экран остаётся чёрным
local STUD=.28 -- метров в одном stud

-- length: сколько длится сцена. loop: сцена может идти дальше, пока место не загрузилось.
export type Scene={length:number,loop:number?,cuts:{number}?,ready:()->boolean,view:(t:number,dt:number)->(CFrame,number),hold:(()->())?,destroy:()->()}

local function new(root:Frame,options:{[string]:boolean})
	local layer=W.frame(root,"Passage",U(),U(1,0,1,0),W.ink)
	layer.BackgroundTransparency=1
	layer.Visible=false
	local black=W.frame(layer,"Fade",U(0,-100,0,-100),U(1,200,1,200),Color3.new())
	local top=W.frame(layer,"BarTop",U(0,-100,0,-100),U(1,200,.05,100),Color3.new())
	local bottom=W.frame(layer,"BarBottom",U(0,-100,1,100),U(1,200,.09,100),Color3.new())
	bottom.AnchorPoint=Vector2.new(0,1)
	local title=W.label(layer,"",U(.5,0,1,-46),U(.8,0,0,26),20,W.paper,W.head)
	title.Name="Place"
	title.AnchorPoint=Vector2.new(.5,.5)
	title.TextXAlignment=Enum.TextXAlignment.Center
	local note=W.label(layer,"",U(.5,0,1,-20),U(.8,0,0,20),14,W.brass,Enum.Font.RobotoCondensed)
	note.Name="Note"
	note.AnchorPoint=Vector2.new(.5,.5)
	note.TextXAlignment=Enum.TextXAlignment.Center

	local part="" -- "close", "load", "scene", "wait", "open"
	local clock,total=0,0
	local info:T.PassageView?=nil
	local scene:Scene?=nil
	local finish:(()->())?=nil
	local hurry=false -- сцену пропустили
	local nextStep=0
	local ears=Clips.flat()
	local solid=RaycastParams.new()
	solid.RespectCanCollide=true

	local function complete()
		local done=finish
		finish=nil
		if done then done() end
	end
	local function skippable():boolean return info~=nil and (info.kind=="Boat" or info.kind=="Gate") end
	local function skip()
		if part=="scene" and skippable() and clock>.6 then hurry=true end
	end
	local button=W.button(layer,"Пропустить",U(1,-16,1,-8),U(0,124,0,38),skip)
	button.AnchorPoint=Vector2.new(1,1)

	-- Игрок уже там, и земля под ним загрузилась.
	local function arrived():boolean
		local v=info
		local char=Players.LocalPlayer.Character
		local body=char and char:FindFirstChild("HumanoidRootPart")
		if not v or not body or not body:IsA("BasePart") then return false end
		if (body.Position-v.to.Position).Magnitude>30 then return false end
		solid.FilterDescendantsInstances={char::Model}
		return workspace:Raycast(v.to.Position+V(0,1,0),V(0,-16,0),solid)~=nil
	end
	local function shade(value:number) black.BackgroundTransparency=1-math.clamp(value,0,1) end
	local function drop()
		if scene then scene.destroy(); scene=nil end
		workspace:SetAttribute("ZoneScene",nil)
	end
	local function look(cam:Camera,at:CFrame)
		cam.CameraType=Enum.CameraType.Scriptable
		cam.CFrame=at
		cam.Focus=at
	end
	-- Камеру назад игроку: way — куда смотреть, без него туда, куда смотрит его тело.
	local function release(way:Vector3?)
		local cam=workspace.CurrentCamera
		local char=Players.LocalPlayer.Character
		local body=char and char:FindFirstChild("HumanoidRootPart")
		if not cam then return end
		if body and body:IsA("BasePart") then
			local eye=body.Position+V(0,1.5,0)
			cam.CFrame=CFrame.lookAt(eye,eye+(way or body.CFrame.LookVector))
		end
		cam.CameraType=Enum.CameraType.Custom
	end
	local function play(view:T.PassageView,done:()->())
		drop()
		info=view
		finish=done
		part="close"
		clock,total=0,0
		nextStep=0
		hurry=false
		shade(0)
		title.Text=string.upper(view.name)
		note.Text=""
		title.TextTransparency,note.TextTransparency=1,1
		top.Visible,bottom.Visible=false,false
		button.Visible=false
		layer.Visible=true
		if options.sound then
			if view.kind=="Ladder" then ears.play(Clips.HATCH,NumberRange.new(0,2.1),.7)
			elseif view.kind=="Door" then ears.play(Clips.DOOR,NumberRange.new(0,3.6),.55) end
		end
	end
	-- Страницу закрыли извне: смерть, меню.
	local function stop()
		if part=="" or part=="open" then return end
		drop()
		release()
		finish=nil
		part=""
		info=nil
		layer.Visible=false
	end
	local function begin()
		local v=info::T.PassageView
		local zone=game:GetService("ReplicatedStorage"):FindFirstChild("Zone")
		local kit=zone and zone:FindFirstChild("WorldAssets")
		if kit then
			local ok,made=pcall(function():Scene?
				if v.kind=="Ladder" then return Ladder.new(kit,v,options)::any
				elseif v.kind=="Boat" then return Boat.new(kit,v,options)::any
				elseif v.kind=="Gate" then return Gate.new(kit,v,options)::any end
				return nil
			end)
			if made and ok then workspace:SetAttribute("ZoneScene",true) end -- картинку сцены пси-поле не красит
			if ok then scene=made else warn("[Zone] сцена перехода: "..tostring(made)) end
		end
	end
	local function text(v:T.PassageView,open:number)
		local scale=math.clamp(layer.AbsoluteSize.Y/720,.75,1.8)
		title.TextSize=math.round(21*scale)
		note.TextSize=math.round(15*scale)
		title.Position=U(.5,0,1,-math.round(48*scale))
		note.Position=U(.5,0,1,-math.round(22*scale))
		title.TextTransparency=1-open
		note.TextTransparency=1-open
		local hours=v.hours
		if v.kind=="Walk" and hours then
			note.Text=("В ПУТИ  %d Ч"):format(math.clamp(math.ceil(hours*clock/WALK),1,hours))
		elseif part=="wait" and clock>.8 then
			note.Text="ЗАГРУЗКА"..string.rep(".",math.floor(clock*2)%4)
		elseif v.kind=="Ladder" then
			local all=v.depth*STUD
			local done=all*math.clamp(total/5,0,1)
			note.Text=if v.down then ("СПУСК  −%d М"):format(math.floor(done+.5)) else ("ПОДЪЁМ  −%d М"):format(math.floor(all-done+.5))
		else note.Text="" end
	end
	-- Угол обзора, пока камера у сцены; nil, когда она у игрока.
	local function update(dt:number,cam:Camera):number?
		local v=info
		if part=="" or not v then return nil end
		clock+=dt
		if part=="close" then
			shade(clock/CLOSE)
			if clock>=CLOSE then
				begin()
				part=if scene then "load" else "wait"
				clock=0
			end
			return nil
		end
		if part=="open" then
			shade(1-clock/OPEN)
			local k=1-math.clamp((clock-OPEN)/.8,0,1)
			title.TextTransparency=1-k*(if v.kind=="Boat" then 0 else 1)
			note.TextTransparency=1
			if clock>=OPEN+.8 then
				part=""
				info=nil
				layer.Visible=false
			end
			return nil
		end
		if part=="load" and scene then
			shade(1)
			look(cam,(scene.view(0,0)))
			if scene.ready() then part="scene"; clock=0 elseif clock>LOAD then drop(); part="wait"; clock=0 end
			return 60
		end
		total+=dt
		if part=="scene" and scene then
			local film=scene
			top.Visible,bottom.Visible=true,true
			button.Visible=skippable()
			local last=film.length
			if film.loop and clock>last-FADE and not arrived() and clock<film.loop then last=clock+FADE*1.05 end -- место ещё грузится: сцена идёт дальше
			if hurry then last=math.min(last,clock) end
			local dark=math.max(1-clock/FADE,(clock-last+FADE)/FADE)
			local cuts:{number}=film.cuts or {}
			for _,cut in cuts do dark=math.max(dark,1-math.abs(clock-cut)/.22) end
			if hurry then dark=1 end
			shade(dark)
			text(v,math.clamp((clock-.5)/.6,0,1))
			local at,fov=film.view(clock,dt)
			look(cam,at)
			if clock>=last then
				drop()
				part="wait"
				clock=0
				button.Visible=false
			end
			return fov
		end
		-- черный экран: ждём, пока место загрузится
		shade(1)
		if v.kind=="Walk" and options.sound and clock>=nextStep and clock<WALK-.3 then
			nextStep=clock+.56
			ears.play(Clips.STEPS,Steps.Ground[math.random(#Steps.Ground)],.5)
		end
		text(v,1)
		look(cam,CFrame.lookAt(v.to.Position+V(0,1.5,0),v.to.Position+V(0,1.5,0)+v.to.LookVector))
		if (arrived() and clock>(if v.kind=="Walk" then WALK elseif v.kind=="Door" then .7 else .15)) or clock>LOST then
			top.Visible,bottom.Visible=false,false
			release(v.to.LookVector)
			part="open"
			clock=0
			complete()
		end
		return 60
	end
	return {
		play=play,stop=stop,skip=skip,update=update,
		active=function():boolean return part~="" and part~="open" end,
		cursor=skippable,
	}
end
return {new=new}
