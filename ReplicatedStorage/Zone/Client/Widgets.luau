--!strict
-- Детали интерфейса: мятый металл, утопленные окна, ячейки, значки.
local Tween=game:GetService("TweenService")
local Gui=game:GetService("GuiService")
local Art=require(script.Parent.Art)
local U=UDim2.new
local rgb=Color3.fromRGB
local ink=rgb(17,20,17)
local sheet=rgb(38,42,34)
local key=rgb(58,63,50)
local paper=rgb(222,214,186)
local dim=rgb(148,146,124)
local brass=rgb(232,178,88)
local sage=rgb(150,176,110)
local red=rgb(206,74,52)
local HEAD=Enum.Font.Oswald
local BODY=Enum.Font.RobotoCondensed
local MONO=Enum.Font.RobotoMono
local rarity:{[string]:Color3}={Common=paper,Uncommon=rgb(150,196,116),Rare=rgb(112,170,214),Epic=rgb(190,140,214),Legendary=rgb(238,160,64)}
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
local function box(parent:Instance,name:string,pos:UDim2,size:UDim2):Frame
	local f=frame(parent,name,pos,size,ink)
	f.BackgroundTransparency=1
	return f
end
local function label(parent:Instance,str:string,pos:UDim2,size:UDim2,px:number,color:Color3,font:Enum.Font?):TextLabel
	local l=Instance.new("TextLabel")
	l.BackgroundTransparency=1
	l.Name="Readout"
	l.Font=font or (if px>=19 then HEAD else BODY)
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
local function image(parent:Instance,name:string,id:string,pos:UDim2,size:UDim2,edge:number?,source:Vector2?):ImageLabel
	local i=Instance.new("ImageLabel")
	i.Name=name
	i.BackgroundTransparency=1
	i.Image=id
	i.Position=pos
	i.Size=size
	if edge and source then
		i.ScaleType=Enum.ScaleType.Slice
		i.SliceCenter=Rect.new(edge*2,edge*2,source.X-edge*2,source.Y-edge*2)
		i.SliceScale=.5
	end
	i.Parent=parent
	return i
end
local function plate(parent:Instance,pos:UDim2,size:UDim2):ImageLabel
	-- Исходник 1920×1120 Roblox хранит как 1024×597, поэтому нарезка в этих пикселях.
	local i=image(parent,"Plate",Art.plate,pos,size)
	i.ScaleType=Enum.ScaleType.Slice
	i.SliceCenter=Rect.new(28,28,996,569)
	i.SliceScale=.9375
	return i
end
local function recess(parent:Instance,pos:UDim2,size:UDim2):ImageLabel
	return image(parent,"Recess",Art.recess,pos,size,16,Vector2.new(640,440))
end
local function strip(parent:Instance,pos:UDim2,size:UDim2):ImageLabel
	return image(parent,"Strip",Art.strip,pos,size,12,Vector2.new(960,76))
end
local function glyph(parent:Instance,name:string,pos:UDim2,px:number,color:Color3):ImageLabel
	local i=image(parent,"Glyph","",pos,UDim2.fromOffset(px,px))
	Art.glyph(i,name)
	i.ImageColor3=color
	return i
end
local function icon(parent:Instance,item:string?,pos:UDim2,size:UDim2):ImageLabel
	local i=image(parent,"Icon","",pos,size)
	Art.icon(i,item)
	i.ScaleType=Enum.ScaleType.Fit
	return i
end
-- Карта местности из листов; размер и место задаёт вызывающий.
local function ground(parent:Instance,tint:Color3):ImageLabel
	local base=image(parent,"Sheet",Art.map,UDim2.new(),UDim2.new())
	base.ImageColor3=tint
	for i,id in Art.sheets do
		local part=image(base,"Part"..i,id,UDim2.fromScale((i-1)%2/2,math.floor((i-1)/2)/3),UDim2.fromScale(.5,1/3))
		part.ImageColor3=tint
	end
	return base
end
local function bar(parent:Instance,pos:UDim2,size:UDim2,color:Color3):(number)->()
	local track=frame(parent,"Track",pos,size,rgb(8,10,8))
	local fill=frame(track,"Level",U(),U(1,0,1,0),color)
	local shine=Instance.new("UIGradient")
	shine.Rotation=90
	shine.Color=ColorSequence.new(rgb(255,255,255),rgb(140,140,140))
	shine.Parent=fill
	return function(value:number) fill.Size=U(math.clamp(value,0,1),0,1,0) end
end
local function stroke(parent:Instance,color:Color3,px:number):UIStroke
	local s=Instance.new("UIStroke")
	s.Color=color
	s.Thickness=px
	s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	s.Parent=parent
	return s
end
local function react(b:ImageButton,base:Color3)
	local function paint(c:Color3) Tween:Create(b,TweenInfo.new(.1),{ImageColor3=c}):Play() end
	local lit=base:Lerp(rgb(255,236,190),.45)
	b.MouseEnter:Connect(function() paint(lit) end)
	b.MouseLeave:Connect(function() paint(base) end)
	b.SelectionGained:Connect(function() paint(lit) end)
	b.SelectionLost:Connect(function() paint(base) end)
	b.MouseButton1Down:Connect(function() paint(base:Lerp(ink,.4)) end)
	b.MouseButton1Up:Connect(function() paint(base) end)
end
local function button(parent:Instance,str:string,pos:UDim2,size:UDim2,fn:()->(),primary:boolean?,symbol:string?):ImageButton
	local b=Instance.new("ImageButton")
	b.Name=str
	b.BackgroundTransparency=1
	b.AutoButtonColor=false
	b.Image=Art.button
	b.ScaleType=Enum.ScaleType.Slice
	b.SliceCenter=Rect.new(20,20,300,60)
	b.SliceScale=.5
	b.Position=pos
	b.Size=size
	local base=if primary then rgb(236,176,92) else rgb(196,200,178)
	b.ImageColor3=base
	b.Parent=parent
	local left=6
	if symbol then
		local g=glyph(b,symbol,U(0,9,.5,-9),18,paper)
		if str=="" or size.X.Offset>0 and size.X.Offset<60 then g.AnchorPoint=Vector2.new(.5,.5); g.Position=U(.5,0,.5,0); g.Size=UDim2.fromOffset(24,24) else left=32 end
	end
	if not symbol or left>6 then
		local l=label(b,str,U(0,left,0,0),U(1,-left-6,1,0),15,if primary then rgb(255,238,204) else paper,BODY)
		l.Name="Caption"
		l.TextXAlignment=if left>6 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
		l.TextStrokeTransparency=.55
	end
	react(b,base)
	b.Activated:Connect(fn)
	return b
end
-- Ячейка предмета. count, condition и worn рисуются поверх иконки.
export type Cell={id:string?,count:number?,condition:number?,worn:boolean?,rarity:string?,price:number?}
local function slot(parent:Instance,name:string,pos:UDim2,px:number,item:Cell?,picked:boolean?,empty:string?):ImageButton
	local b=Instance.new("ImageButton")
	b.Name=name
	b.BackgroundTransparency=1
	b.AutoButtonColor=false
	b.Image=Art.slot
	b.Position=pos
	b.Size=UDim2.fromOffset(px,px)
	b.Parent=parent
	local base=if picked then rgb(255,214,140) else rgb(214,214,200)
	b.ImageColor3=base
	react(b,base)
	if picked then stroke(b,brass,1.5) end
	if not item then
		if empty then glyph(b,empty,U(.5,-px*.22,.5,-px*.22),px*.44,key).ImageTransparency=.35 end
		return b
	end
	icon(b,item.id,U(.07,0,.05,0),U(.86,0,.86,0))
	if item.count and item.count>1 then
		local l=label(b,tostring(item.count),U(0,4,1,-17),U(1,-8,0,14),13,paper,BODY)
		l.TextXAlignment=Enum.TextXAlignment.Right
		l.TextStrokeTransparency=.2
	end
	local condition=item.condition
	if condition then
		bar(b,U(.1,0,1,-7),U(.8,0,0,3),if condition>.6 then sage elseif condition>.3 then brass else red)(condition)
	end
	if item.price then
		local l=label(b,item.price.." ₽",U(0,3,0,2),U(1,-6,0,13),12,brass,BODY)
		l.TextXAlignment=Enum.TextXAlignment.Right
		l.TextStrokeTransparency=.2
	end
	if item.worn then glyph(b,"shield",U(0,4,0,4),13,sage) end
	local mark=Art.mark(item.id)
	if mark then label(b,mark,U(0,5,0,3),U(1,-8,0,14),13,brass,HEAD).TextStrokeTransparency=.2 end
	return b
end
local function scroll(parent:Instance,name:string,pos:UDim2,size:UDim2):ScrollingFrame
	local f=Instance.new("ScrollingFrame")
	f.Name=name
	f.Position=pos
	f.Size=size
	f.CanvasSize=U()
	f.BorderSizePixel=0
	f.BackgroundTransparency=1
	f.ScrollBarThickness=5
	f.ScrollBarImageColor3=dim
	f.ElasticBehavior=Enum.ElasticBehavior.Never
	f.Parent=parent
	return f
end
-- Высота текста заранее, чтобы раскладка не ждала движок.
local function tall(str:string,px:number,width:number):number
	local lines=0
	for piece in (str.."\n"):gmatch("(.-)\n") do
		lines+=math.max(1,math.ceil((utf8.len(piece) or #piece)*px*.46/math.max(40,width)))
	end
	return math.ceil(lines*px*1.22)+2
end
return {frame=frame,box=box,label=label,image=image,plate=plate,recess=recess,strip=strip,glyph=glyph,icon=icon,ground=ground,bar=bar,stroke=stroke,
	button=button,slot=slot,scroll=scroll,tall=tall,ink=ink,sheet=sheet,key=key,paper=paper,dim=dim,brass=brass,sage=sage,red=red,
	head=HEAD,body=BODY,mono=MONO,rarity=rarity,gui=Gui}
