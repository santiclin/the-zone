--!strict
local W=require(script.Parent.Widgets)
local U=UDim2.new
local Data=require(script.Parent.MockData)
local function new(root:Frame,s:Data.State)
	local hud=W.frame(root,"HUD",U(),U(1,0,1,0),W.ink)
	hud.BackgroundTransparency=1
	local block=W.frame(hud,"Vitals",U(0,14,1,-174),U(0,216,0,160),W.ink)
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
	local weight=W.label(block,"",U(0,10,0,108),U(1,-16,0,21),13,W.paper)
	local injury=W.label(block,"",U(0,10,0,130),U(1,-16,0,22),13,W.brass)
	local detector=W.frame(hud,"Detector",U(0,14,1,-206),U(0,216,0,27),W.ink)
	detector.BackgroundTransparency=.11
	detector.Visible=false
	W.label(detector,"Сверчок",U(0,10,0,4),U(0,74,0,18),13,W.paper)
	local scale=W.frame(detector,"Track",U(0,85,0,11),U(0,121,0,5),W.key)
	local level=W.frame(scale,"Level",U(),U(),W.brass)
	local function signal(value:number)
		detector.Visible=value>0
		if value>0 then level.Size=U(math.clamp(value,0,1),0,1,0) end
	end
	local progress=W.frame(hud,"UseProgress",U(.5,-90,.5,55),U(0,180,0,5),W.ink)
	local fill=W.frame(progress,"Fill",U(),U(),W.sage)
	progress.Visible=false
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
			local value=if name=="Радиация" and s.online then tostring(math.round(s.dose)) elseif n then tostring(math.round(n)) else "—"
			if row.num.Text~=value then
				row.num.Text=value
				row.bar.Size=U(math.clamp((n or 0)/100,0,1),0,1,0)
			end
			row.num.TextColor3=if n and (if name=="Радиация" then s.dose>150 else n<25) then W.brass else W.paper
		end
		local over=s.maxWeight>0 and s.weight>s.maxWeight
		weight.Text=if s.online then string.format("Вес  %.1f / %.0f  •  предел %.0f кг",s.weight,s.maxWeight,s.hardWeight) else ""
		weight.TextColor3=if over then W.brass else W.paper
		injury.Text=if s.bleeding>0 then string.format("Кровотечение  %.1f/10",s.bleeding) elseif over then "Перегруз  •  бег недоступен" else "Доза  "..math.round(s.dose).." / "..math.round(s.maxDose)
		local left=s.useEnds-os.clock()
		progress.Visible=left>0 and s.useTime>0
		if progress.Visible then fill.Size=U(math.clamp(1-left/s.useTime,0,1),0,1,0) end
		text.Visible=prompt~=""
		text.BackgroundTransparency=.12
		text.Text=prompt
		info.Size=U(1,if game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Touch then (if root.AbsoluteSize.X>=620 then -310 else -192) else -28,0,46)
		info.Text=status
		dot.Visible=not ads
	end
	return {root=hud,update=update,signal=signal,hurt=hurt,track=track}
end
return {new=new}
