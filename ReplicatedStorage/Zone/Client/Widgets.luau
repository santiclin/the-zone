--!strict
local Tween=game:GetService("TweenService")
local Gui=game:GetService("GuiService")
local U=UDim2.new
local rgb=Color3.fromRGB
local ink=rgb(19,24,21)
local sheet=rgb(32,39,33)
local key=rgb(49,58,47)
local paper=rgb(231,228,203)
local brass=rgb(224,181,105)
local sage=rgb(175,193,144)
local function frame(parent:Instance,name:string,pos:UDim2,size:UDim2,color:Color3):Frame
	local f=Instance.new("Frame")
	f.Name=name
	f.BorderSizePixel=0
	f.Position=pos
	f.Size=size
	f.BackgroundColor3=color
	f.Parent=parent
	return f
end
local function label(parent:Instance,str:string,pos:UDim2,size:UDim2,px:number,color:Color3):TextLabel
	local l=Instance.new("TextLabel")
	l.BackgroundTransparency=1
	l.Name="Readout"
	l.Font=if px>=19 then Enum.Font.BuilderSansBold else Enum.Font.BuilderSansMedium
	l.TextSize=px
	l.TextColor3=color
	l.TextXAlignment=Enum.TextXAlignment.Left
	l.TextWrapped=true
	l.Position=pos
	l.Size=size
	l.Text=str
	l.Parent=parent
	return l
end
local function button(parent:Instance,str:string,pos:UDim2,size:UDim2,fn:()->(),primary:boolean?):TextButton
	local b=Instance.new("TextButton")
	b.Name=str
	b.Text=str
	b.Font=Enum.Font.BuilderSansBold
	b.TextSize=15
	b.TextWrapped=true
	b.Size=size
	b.Position=pos
	b.AutoButtonColor=false
	b.BorderSizePixel=0
	local base=if primary then brass else key
	b.TextColor3=if primary then ink else paper
	b.BackgroundColor3=base
	b.Parent=parent
	local function paint(c:Color3)
		Tween:Create(b,TweenInfo.new(.11),{BackgroundColor3=c}):Play()
	end
	b.MouseEnter:Connect(function() paint(base:Lerp(paper,.16)) end)
	b.MouseLeave:Connect(function() paint(base) end)
	b.MouseButton1Down:Connect(function() paint(base:Lerp(ink,.3)) end)
	b.MouseButton1Up:Connect(function() paint(base) end)
	b.Activated:Connect(fn)
	return b
end
local function grit(panel:Frame)
	local rng=Random.new(174)
	for i=1,52 do
		local line=frame(panel,"Wear",U(rng:NextNumber(),0,rng:NextNumber(),0),U(0,rng:NextInteger(2,39),0,1),if i%3==0 then paper else ink)
		line.BackgroundTransparency=if i%3==0 then .93 else .78
	end
end
return {frame=frame,label=label,button=button,grit=grit,ink=ink,sheet=sheet,key=key,paper=paper,brass=brass,sage=sage,gui=Gui}
