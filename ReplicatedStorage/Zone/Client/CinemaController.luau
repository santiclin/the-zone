--!strict
-- Camera flights behind the title menu and the opening scene of a new game.
local W=require(script.Parent.Widgets)
local U=UDim2.new
local V=Vector3.new
type Shot={from:Vector3,to:Vector3,look:Vector3,lookTo:Vector3,fov:number,seconds:number}
type Beat={shot:number?,text:string,seconds:number}
local shots:{Shot}={
	{from=V(-2,46,78),to=V(-2,40,46),look=V(-4,18,-60),lookTo=V(-2,18,-90),fov=52,seconds=26},
	{from=V(62,40,-250),to=V(38,36,-262),look=V(-20,26,-340),lookTo=V(-34,26,-340),fov=56,seconds=26},
	{from=V(-9,18.5,27),to=V(-5,17,23),look=V(6,14,12),lookTo=V(5,14,12),fov=50,seconds=22},
}
local beats:{Beat}={
	{text="Северный периметр. Из тетради путевого обходчика.",seconds=4.5},
	{shot=2,text="Эту землю закрыли на три месяца. Потом про неё перестали спрашивать.",seconds=8},
	{shot=2,text="Станции замолчали одна за другой. В эфире остался один тихий сигнал, и люди пошли на звук.",seconds=9},
	{shot=1,text="Кто повернул назад, осел у костров. Их зовут бродягами.",seconds=8},
	{shot=3,text="Вы перешли насыпь ночью. В кармане листок с одним именем: Пидорович.",seconds=8},
	{text="До лагеря вы не дошли двести шагов. Старый обходчик нашёл вас у путей.",seconds=6},
	{text="«Живой? Ну, значит, повезло. Вставай, разговор есть».",seconds=5},
}
local function new(root:Frame)
	local layer=W.frame(root,"Cinema",U(),U(1,0,1,0),W.ink)
	layer.BackgroundTransparency=1
	layer.Visible=false
	local black=W.frame(layer,"Fade",U(0,-100,0,-100),U(1,200,1,200),Color3.new()) -- covers the top bar too
	local top=W.frame(layer,"BarTop",U(0,-100,0,-100),U(1,200,.06,100),Color3.new())
	local bottom=W.frame(layer,"BarBottom",U(0,-100,.88,0),U(1,200,.12,100),Color3.new())
	local caption=W.label(layer,"",U(.5,0,.86,0),U(.86,0,0,96),22,W.paper)
	caption.AnchorPoint=Vector2.new(.5,1)
	caption.TextXAlignment=Enum.TextXAlignment.Center
	caption.TextYAlignment=Enum.TextYAlignment.Bottom
	caption.TextStrokeTransparency=.55
	local width=Instance.new("UISizeConstraint")
	width.MaxSize=Vector2.new(760,96)
	width.Parent=caption
	local grade=Instance.new("ColorCorrectionEffect")
	grade.Name="ZoneCinema"
	grade.Enabled=false
	grade.Parent=game:GetService("Lighting")
	local mode=""
	local clock=0
	local index=1
	local dark=1
	local finish:(()->())?=nil
	local function complete()
		local done=finish
		finish=nil
		if done then done() end
	end
	local skip=W.button(layer,"Пропустить",U(1,-16,1,-12),U(0,124,0,44),complete)
	skip.AnchorPoint=Vector2.new(1,1)
	local function begin(kind:string)
		mode=kind
		clock=0
		index=1
		dark=1
		caption.Text=""
		caption.TextTransparency=1
		layer.Visible=true
		local intro=kind=="intro"
		top.Visible,bottom.Visible,skip.Visible=intro,intro,intro
		grade.Saturation=if intro then -.45 else -.2
		grade.Contrast=if intro then .14 else .06
		grade.Enabled=true
	end
	local function title()
		if mode=="title" then return end
		finish=nil
		begin("title")
	end
	local function intro(done:()->())
		begin("intro")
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
		finish=nil
		mode="out"
		dark=1
		caption.Text=""
		grade.Enabled=false
		top.Visible,bottom.Visible,skip.Visible=false,false,false
	end
	local function fly(cam:Camera,shot:Shot,t:number)
		local a=math.clamp(t/shot.seconds,0,1)
		cam.CameraType=Enum.CameraType.Scriptable
		cam.CFrame=CFrame.lookAt(shot.from:Lerp(shot.to,a),shot.look:Lerp(shot.lookTo,a))
		cam.Focus=cam.CFrame
	end
	-- Returns the field of view while a scene is on, nil when the player owns the camera.
	local function update(dt:number,cam:Camera):number?
		if mode=="" then return nil end
		clock+=dt
		if mode=="out" then
			dark=math.max(0,dark-dt/1.6)
			black.BackgroundTransparency=1-dark
			if dark==0 then mode=""; layer.Visible=false end
			return nil
		end
		local shot:Shot?=nil
		local length=0
		local intoShot=clock
		if mode=="title" then
			shot=shots[index]
			length=shots[index].seconds
		else
			local beat=beats[index]
			length=beat.seconds
			if beat.shot then
				shot=shots[beat.shot]
				local before=beats[index-1]
				if before and before.shot==beat.shot then intoShot+=before.seconds end
			end
			if caption.Text~=beat.text then caption.Text=beat.text end
			caption.TextTransparency=1-math.clamp(math.min((clock-.5)/.8,(length-clock)/.7),0,1)
			caption.TextStrokeTransparency=.55+.45*caption.TextTransparency
		end
		if shot then fly(cam,shot,intoShot) end
		-- Fade only where the picture changes.
		local entering,leaving=true,true
		if mode=="intro" then
			local before,after=beats[index-1],beats[index+1]
			entering=before==nil or before.shot~=beats[index].shot
			leaving=after==nil or after.shot~=beats[index].shot
		end
		local open=1
		if entering then open=math.min(open,clock/1.2) end
		if leaving then open=math.min(open,(length-clock)/1.2) end
		dark=if shot then 1-math.clamp(open,0,1) else 1
		black.BackgroundTransparency=1-dark
		if clock>=length then
			clock=0
			if mode=="title" then index=index%#shots+1
			elseif index<#beats then index+=1
			else complete() end
		end
		return if shot then shot.fov else 60
	end
	return {title=title,intro=intro,stop=stop,update=update,
		skip=function() if mode=="intro" and clock+index>1.6 then complete() end end,
		mode=function():string return mode end}
end
return {new=new,beats=beats,shots=shots}
