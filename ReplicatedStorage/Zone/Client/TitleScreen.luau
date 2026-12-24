--!strict
-- Title menu drawn as a radio dial: the needle tunes to the chosen line, the wave answers.
local W=require(script.Parent.Widgets)
local Tween=game:GetService("TweenService")
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local U=UDim2.new
export type Entry={text:string,fn:()->(),off:boolean?}
local BARS=56
local function new(parent:Frame,click:()->())
	local view=W.frame(parent,"Title",U(),U(1,0,1,0),Color3.new())
	view.BackgroundTransparency=1
	view.Visible=false
	local shade=W.frame(view,"Shade",U(0,-100,0,-100),U(.72,100,1,200),Color3.new()) -- covers the top bar too
	local gradient=Instance.new("UIGradient")
	gradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(.5,.45),NumberSequenceKeypoint.new(1,1)})
	gradient.Parent=shade
	local name=W.label(view,"THE ZONE",U(),U(),56,W.paper)
	name.TextWrapped=false
	local sub=W.label(view,"ТИХИЙ СИГНАЛ",U(),U(),17,W.brass)
	local dial=W.frame(view,"Dial",U(),U(),W.ink)
	dial.BackgroundTransparency=1
	local list=W.frame(view,"Lines",U(),U(),W.ink)
	list.BackgroundTransparency=1
	list.SelectionGroup=true
	local needle=W.frame(view,"Needle",U(),U(0,46,0,3),W.brass)
	needle.AnchorPoint=Vector2.new(0,.5)
	local wave=W.frame(view,"Wave",U(1,-24,1,-70),U(.3,0,0,44),W.ink)
	wave.AnchorPoint=Vector2.new(1,.5)
	wave.BackgroundTransparency=1
	local bars:{Frame}={}
	for i=1,BARS do
		local bar=W.frame(wave,"Bar",U((i-1)/BARS,0,.5,0),U(0,2,0,2),W.sage)
		bar.AnchorPoint=Vector2.new(0,.5)
		bar.BackgroundTransparency=.35
		bars[i]=bar
	end
	local status=W.label(view,"",U(),U(),14,W.sage)
	local noise=0
	local picked=1
	local centers:{number}={}
	local function tune(i:number,instant:boolean?)
		if not centers[i] then return end
		if picked~=i then noise=1 end
		picked=i
		local goal=U(0,needle.Position.X.Offset,0,centers[i])
		if instant then needle.Position=goal
		else Tween:Create(needle,TweenInfo.new(.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=goal}):Play() end
	end
	local function draw(entries:{Entry},message:string)
		local size=view.AbsoluteSize
		if size.X<1 or size.Y<1 then return end
		local small=size.Y<480 or size.X<520
		local left=if small then 18 else math.floor(size.X*.06)
		local head=if small then 14 else math.floor(size.Y*.13)
		local big=if small then 34 else 60
		name.TextSize=big
		name.Position=U(0,left,0,head)
		name.Size=U(1,-left,0,big+4)
		sub.Position=U(0,left+3,0,head+big+4)
		sub.Size=U(1,-left,0,22)
		local y0=head+big+(if small then 34 else 66)
		local bottom=if small then 34 else 78
		local step=math.clamp(math.floor((size.Y-y0-bottom)/math.max(1,#entries)),34,if small then 46 else 52)
		dial:ClearAllChildren()
		list:ClearAllChildren()
		table.clear(centers)
		dial.Position=U(0,left,0,y0)
		dial.Size=U(0,40,0,step*#entries)
		list.Position=U(0,left+58,0,y0)
		list.Size=U(0,math.min(420,size.X-left-70),0,step*#entries)
		needle.Position=U(0,left,0,needle.Position.Y.Offset)
		for k=0,#entries*5 do
			local long=k%5==0
			local mark=W.frame(dial,"Tick",U(0,0,0,math.floor(k*step/5)),U(0,if long then 26 else 13,0,1),W.sage)
			mark.BackgroundTransparency=if long then .3 else .6
		end
		local first:TextButton?=nil
		for i,entry in entries do
			centers[i]=y0+(i-.5)*step
			local b=Instance.new("TextButton")
			b.Name=entry.text
			b.Text=entry.text
			b.Font=Enum.Font.BuilderSansBold
			b.TextSize=if small then 20 else 25
			b.TextXAlignment=Enum.TextXAlignment.Left
			b.TextColor3=if entry.off then W.sage elseif i==picked then W.brass else W.paper
			b.TextTransparency=if entry.off then .5 else 0
			b.BackgroundTransparency=1
			b.AutoButtonColor=false
			b.Position=U(0,0,0,(i-1)*step)
			b.Size=U(1,0,0,step)
			b.Parent=list
			local function over()
				tune(i)
				for _,other in list:GetChildren() do
					if other:IsA("TextButton") and other.TextTransparency==0 then other.TextColor3=if other==b then W.brass else W.paper end
				end
			end
			if not entry.off then
				b.MouseEnter:Connect(over)
				b.SelectionGained:Connect(over)
				b.Activated:Connect(function() click(); entry.fn() end)
				first=first or b
			end
		end
		tune(math.clamp(picked,1,#entries),true)
		status.Position=U(0,left,1,-(if small then 26 else 46))
		status.Size=U(1,-left-8,0,22)
		status.Text=message
		wave.Visible=not small
		if UIS.PreferredInput==Enum.PreferredInput.Gamepad and first then W.gui.SelectedObject=first end
	end
	Run.Heartbeat:Connect(function(dt:number)
		if not view.Visible or not parent.Visible or not wave.Visible then return end
		noise=math.max(0,noise-dt*1.8)
		local t=os.clock()
		for i,bar in bars do
			local calm=math.abs(math.sin(i*.42+t*1.7)*math.sin(i*.13-t*.6))*(.35+.12*picked)
			local hiss=math.abs(math.noise(i*.9,t*14))*1.6
			bar.Size=U(0,2,0,2+38*math.clamp(calm*(1-noise)+hiss*noise,0,1))
		end
	end)
	return {view=view,draw=draw}
end
return {new=new}
