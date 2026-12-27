--!strict
-- Главное меню: название и строки прямо поверх ночной дороги. Место названия общее с экраном загрузки и первым
-- кадром (ReplicatedFirst/ZoneLoading), поэтому при входе оно стоит на месте, а меняется только картинка за ним.
local W=require(script.Parent.Widgets)
local Art=require(script.Parent.Art)
local Tween=game:GetService("TweenService")
local UIS=game:GetService("UserInputService")
local U=UDim2.new
local O=UDim2.fromOffset
local rgb=Color3.fromRGB
export type Entry={text:string,fn:()->(),off:boolean?}

-- Прямоугольник названия на экране: x, y, ширина, высота. Те же числа стоят в Curtain.client.luau.
local function place(size:Vector2):(number,number,number,number)
	local h=math.clamp(math.min(size.Y*.27,size.X*.8/2.56),70,420)
	return math.floor(math.max(12,size.X*.045)),math.floor(size.Y*.07),math.floor(h*2.56),math.floor(h)
end
local function shade(parent:Instance)
	local f=W.frame(parent,"Shade",O(-100,-100),U(.62,100,1,200),Color3.new()) -- covers the top bar too
	local g=Instance.new("UIGradient")
	g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.18),NumberSequenceKeypoint.new(.45,.5),NumberSequenceKeypoint.new(1,1)})
	g.Parent=f
end

local function new(parent:Frame,click:()->())
	local view=W.box(parent,"Title",U(),U(1,0,1,0))
	view.Visible=false
	shade(view)
	local body=W.box(view,"Body",U(),U(1,0,1,0))
	local picked=1
	local fresh=true
	view:GetPropertyChangedSignal("Visible"):Connect(function() if view.Visible then fresh=true end end)
	local function draw(entries:{Entry},message:string)
		local size=view.AbsoluteSize
		if size.X<1 or size.Y<1 then return end
		local entering=fresh and view.Visible
		if entering then fresh=false end
		body:ClearAllChildren()
		local x,y,w,h=place(size)
		W.image(body,"Logo",Art.logo,O(x,y),O(w,h))
		local k=math.clamp(size.Y/720,.62,1.9)
		local left=x+w*.04
		local from=math.max(y+h+26*k,size.Y*.44)
		local row=math.min(52*k,(size.Y*.9-from)/math.max(1,#entries))
		local px=math.floor(math.min(31*k,row*.64))
		local wide=math.min(430*k,size.X-left-12)
		local list=W.box(body,"Lines",O(left,from),O(wide,row*#entries))
		list.SelectionGroup=true
		picked=math.clamp(picked,1,math.max(1,#entries))
		if entries[picked] and entries[picked].off then picked=1 end
		local first:TextButton?=nil
		local paint:{(boolean)->()}={}
		local function over(i:number)
			if picked==i then return end
			picked=i
			for _,fn in paint do fn(true) end
		end
		for i,entry in entries do
			local b=Instance.new("TextButton")
			b.Name=entry.text
			b.Text=""
			b.AutoButtonColor=false
			b.BorderSizePixel=0
			b.BackgroundColor3=rgb(226,150,62)
			b.BackgroundTransparency=1
			b.Position=O(0,(i-1)*row)
			b.Size=U(1,0,0,row-4)
			b.Active=not entry.off
			b.Selectable=not entry.off
			b.Parent=list
			local fade=Instance.new("UIGradient")
			fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.85,1),NumberSequenceKeypoint.new(1,1)})
			fade.Parent=b
			local lamp=W.frame(b,"Lamp",O(0,0),U(0,math.ceil(3*k),1,0),W.brass)
			local caption=W.label(b,entry.text,O(14*k,0),U(1,-14*k,1,0),px,W.paper,W.head)
			caption.TextWrapped=false
			caption.TextStrokeColor3=rgb(6,7,9)
			table.insert(paint,function(smooth:boolean)
				local on=i==picked and not entry.off
				local goal={
					TextColor3=if entry.off then W.dim elseif on then rgb(255,206,122) else rgb(206,202,186),
					TextTransparency=0,TextStrokeTransparency=.65,Position=O((if on then 22 else 14)*k,0),
				}
				local rest={BackgroundTransparency=if on then .72 else 1}
				lamp.Visible=on
				if smooth then
					Tween:Create(caption,TweenInfo.new(.14),goal):Play()
					Tween:Create(b,TweenInfo.new(.14),rest):Play()
				else
					local target=caption :: any
					for key,value in goal do target[key]=value end
					b.BackgroundTransparency=rest.BackgroundTransparency
				end
			end)
			if entering then
				-- строки проступают одна за другой, пока открывается сцена
				lamp.Visible=false
				caption.TextTransparency=1
				caption.TextStrokeTransparency=1
				caption.TextColor3=rgb(206,202,186)
				caption.Position=O(-6*k,0)
				task.delay(.7+i*.12,function() if b.Parent then paint[i](true) end end)
			else
				paint[i](false)
			end
			if not entry.off then
				b.MouseEnter:Connect(function() over(i) end)
				b.SelectionGained:Connect(function() over(i) end)
				b.Activated:Connect(function() click(); entry.fn() end)
				first=first or b
			end
		end
		local status=W.label(body,message,O(left+14*k,size.Y-40*k),O(math.min(size.X*.6,size.X-left-20),24*k),math.floor(15*k),rgb(158,156,140))
		status.Name="Status"
		status.TextTruncate=Enum.TextTruncate.AtEnd
		if UIS.PreferredInput==Enum.PreferredInput.Gamepad and first then W.gui.SelectedObject=first end
	end
	return {view=view,draw=draw}
end
return {new=new,place=place,shade=shade}
