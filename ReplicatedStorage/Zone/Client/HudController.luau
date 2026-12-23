--!strict
local W=require(script.Parent.Widgets)
local U=UDim2.new
local function new(root:Frame)
	local hud=W.frame(root,"HUD",U(),U(1,0,1,0),W.ink)
	hud.BackgroundTransparency=1
	local block=W.frame(hud,"Vitals",U(0,14,1,-127),U(0,216,0,113),W.ink)
	block.BackgroundTransparency=.11
	local rows:{[string]:{bar:Frame,num:TextLabel}}={}
	for i,title in {"Здоровье","Силы","Еда","Вода","Радиация"} do
		local y=7+(i-1)*20
		W.label(block,title,U(0,10,0,y),U(0,74,0,18),13,W.paper)
		local line=W.frame(block,"Track",U(0,85,0,y+7),U(0,82,0,5),W.key)
		local bar=W.frame(line,"Level",U(),U(),if i==5 then W.brass else W.sage)
		local num=W.label(block,"",U(0,175,0,y),U(0,31,0,18),13,W.paper)
		num.TextXAlignment=Enum.TextXAlignment.Right
		rows[title]={bar=bar,num=num}
	end
	local text=W.label(hud,"",U(.5,-135,.5,20),U(0,270,0,29),15,W.paper)
	text.TextXAlignment=Enum.TextXAlignment.Center
	text.BackgroundColor3=W.ink
	local dot=W.frame(hud,"Focus",U(.5,-2,.5,-2),U(0,4,0,4),W.paper)
	-- Bars around the crosshair that point at the source of damage.
	type Mark={pivot:Frame,bar:Frame,life:number,source:Vector3?}
	local marks:{Mark}={}
	for i=1,4 do
		local pivot=W.frame(hud,"Hit",U(),U(0,190,0,190),W.ink)
		pivot.BackgroundTransparency=1
		pivot.AnchorPoint=Vector2.new(.5,.5)
		pivot.Visible=false
		pivot.Rotation=(i-1)*90
		local bar=W.frame(pivot,"Bar",U(.5,-32,0,0),U(0,64,0,7),Color3.fromRGB(214,66,48))
		marks[i]={pivot=pivot,bar=bar,life=0,source=nil}
	end
	local function hurt(source:Vector3?)
		if not source then
			for i,mark in marks do
				mark.life=1
				mark.source=nil
				mark.pivot.Rotation=(i-1)*90
			end
			return
		end
		local pick=marks[1]
		for _,mark in marks do
			if mark.life>0 and mark.source and (mark.source-source).Magnitude<4 then pick=mark; break end
			if mark.life<pick.life then pick=mark end
		end
		pick.life=1
		pick.source=source
	end
	local function track(camera:Camera,dt:number)
		for _,mark in marks do
			mark.life=math.max(0,mark.life-dt/1.2)
			mark.pivot.Visible=mark.life>0
			if mark.life>0 then
				mark.bar.BackgroundTransparency=1-.9*mark.life
				if mark.source then
					local offset=camera.CFrame:PointToObjectSpace(mark.source)
					mark.pivot.Rotation=math.deg(math.atan2(offset.X,-offset.Z))
				end
			end
		end
	end
	local function align()
		local cam=workspace.CurrentCamera
		if not cam then return end
		local center=cam.ViewportSize*.5-game:GetService("GuiService"):GetGuiInset()-root.AbsolutePosition
		dot.Position=U(0,center.X-2,0,center.Y-2)
		text.Position=U(0,center.X-135,0,center.Y+21)
		for _,mark in marks do mark.pivot.Position=U(0,center.X,0,center.Y) end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(align)
	task.defer(align)
	local info=W.label(hud,"",U(0,14,0,4),U(1,-28,0,32),14,W.paper)
	info.TextStrokeTransparency=.3
	local function update(stats:{[string]:number},prompt:string,status:string,ads:boolean)
		for name,row in rows do
			local n=stats[name]
			local value=if n then tostring(math.round(n)) else "—"
			if row.num.Text~=value then
				row.num.Text=value
				row.bar.Size=U(math.clamp((n or 0)/100,0,1),0,1,0)
				row.num.TextColor3=if n and (if name=="Радиация" then n>30 else n<25) then W.brass else W.paper
			end
		end
		text.Visible=prompt~=""
		text.BackgroundTransparency=.12
		text.Text=prompt
		info.Text=status
		dot.Visible=not ads
	end
	return {root=hud,update=update,hurt=hurt,track=track}
end
return {new=new}
