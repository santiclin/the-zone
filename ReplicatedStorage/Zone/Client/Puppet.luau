--!strict
-- Актёр сцены: модель из заготовок, которую ставит и двигает сама сцена. Координаты рук — в осях корня,
-- floor — высота пола в них же. Позу каждый кадр собирает step, рисуется она в PreSimulation.
local Body=require(script.Parent.Body)
local Motion=require(script.Parent.Motion)
local V=Vector3.new
local CF=CFrame.new
local A=CFrame.Angles
local rad=math.rad
local Players=game:GetService("Players")
local SEEN=110 -- кого прячем вокруг

export type Puppet={
	model:Model, root:BasePart, rig:Body.Rig, floor:number,
	at:CFrame, -- точка на полу и куда смотрит
	lift:number, -- насколько висит над полом
	pose:Motion.Pose, chest:CFrame,
	look:CFrame?, lookWeight:number, -- куда повёрнута голова
	hands:Body.Hands, options:Body.Options,
	step:(()->())?, arms:(()->())?, -- arms зовётся, когда грудь уже на месте
}

local Puppet={}
-- Игрок и люди Зоны в кадр не попадают: их тела на время сцены не видны.
function Puppet.hider(center:Vector3):{step:()->(),stop:()->()}
	local hidden:{[BasePart]:boolean}={}
	local nextAt=0
	local function hide(model:Instance)
		for _,d in model:GetDescendants() do
			if d:IsA("BasePart") then d.LocalTransparencyModifier=1; hidden[d]=true end
		end
	end
	return {
		step=function()
			for part in hidden do part.LocalTransparencyModifier=1 end
			if os.clock()<nextAt then return end
			nextAt=os.clock()+.25
			local me=Players.LocalPlayer.Character
			if me then hide(me) end
			local folder=workspace:FindFirstChild("ZoneNpcs")
			for _,m in if folder then folder:GetChildren() else {} do
				if m:IsA("Model") and (m:GetPivot().Position-center).Magnitude<SEEN then hide(m) end
			end
		end,
		stop=function()
			for part in hidden do part.LocalTransparencyModifier=0 end
		end,
	}
end

function Puppet.new(from:Model,parent:Instance):Puppet?
	local model=from:Clone()
	local root=model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local human=model:FindFirstChildOfClass("Humanoid")
	if not root or not human then return nil end
	human.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
	human.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
	human.EvaluateStateMachine=false
	root.Anchored=true
	root.Transparency=1
	for _,d in model:GetDescendants() do -- сквозь настоящего игрока проходит, а не толкает его
		if d:IsA("BasePart") then d.CanCollide,d.CanTouch,d.CanQuery=false,false,false end
	end
	local rig=Body.build(model,root,human)
	if not rig then return nil end
	model.Parent=parent
	local floor=-(root.Size.Y/2+human.HipHeight)
	return {
		model=model,root=root,rig=rig,floor=floor,at=CF(),lift=0,
		pose=Motion.pose(),chest=CF(),look=nil,lookWeight=0,
		hands={target={},pole={V(-2,0,0),V(2,0,0)},weight={0,0}},
		options={floor=floor,base=CFrame.identity,chestWeight=0,head=nil,headWeight=0,push=CFrame.identity,pushBody=0,pushHead=0,
			turn=0,lift={0,0},slope={CFrame.identity,CFrame.identity}},
		step=nil,arms=nil,
	}
end

function Puppet.draw(p:Puppet)
	p.look,p.lookWeight,p.lift=nil,0,0
	p.hands.weight[1],p.hands.weight[2]=0,0
	if p.step then p.step() end
	p.options.head,p.options.headWeight=p.look,p.lookWeight
	p.root.CFrame=p.at*CF(0,p.lift-p.floor,0)
	local _,chest=Body.trunk(p.rig,p.pose,p.options)
	p.chest=chest
	if p.arms then p.arms() end
	Body.arms(p.rig,p.pose,chest,p.hands)
end

-- Кисть i (1 левая, 2 правая) в точку, заданную от груди. Точка и направления зеркалятся для левой.
function Puppet.hand(p:Puppet,i:number,at:Vector3,fingers:Vector3,thumb:Vector3,weight:number,pole:Vector3?)
	if weight<=.001 then return end
	local m=V(if i==1 then -1 else 1,1,1)
	local goal=Body.palm(p.rig,i,p.chest*(at*m),fingers*m,thumb*m)
	local before=p.hands.target[i]
	local had=p.hands.weight[i]
	p.hands.target[i]=if before and had>.001 then before:Lerp(goal,weight) else goal
	p.hands.weight[i]=had+(1-had)*weight
	local elbow=p.chest*((pole or V(2.2,-1.6,.6))*m)
	p.hands.pole[i]=if had>.001 then p.hands.pole[i]:Lerp(elbow,weight) else elbow
end

function Puppet.stand(p:Puppet,t:number)
	local clip=Motion.clip("idle")
	Motion.mix(p.pose,clip,t/clip.length,1)
end
-- Скорость шага без скольжения стоп.
function Puppet.pace(p:Puppet):number return p.rig.leg*Motion.clip("mxWalk").speed*.98 end
function Puppet.walk(p:Puppet,t:number,weight:number)
	local clip=Motion.clip("mxWalk")
	Motion.mix(p.pose,clip,t/clip.length,weight)
end

local function mirror(p:Puppet,w:number,ankle:Vector3,knee:Vector3,foot:CFrame)
	local pose,leg=p.pose,p.rig.leg
	for i=1,2 do
		local m=V(if i==1 then -1 else 1,1,1)
		pose.ankle[i]=pose.ankle[i]:Lerp(ankle*m/leg,w)
		pose.knee[i]=pose.knee[i]:Lerp((knee*m).Unit,w)
		pose.rot[9+i]=pose.rot[9+i]:Lerp(foot,w)
	end
end
-- На коленях. bow: насколько склонён вперёд, в градусах.
function Puppet.kneel(p:Puppet,w:number,bow:number)
	if w<=0 then return end
	local pose,leg=p.pose,p.rig.leg
	local sole=(p.rig.ankle[1]+p.rig.ankle[2])/2
	local thigh=p.rig.legs[1].long
	pose.hip=pose.hip:Lerp(V(0,thigh+.32-sole,.1)/leg,w)
	mirror(p,w,V(.36,.12,p.rig.legs[1].short*.96),V(.1,-.75,-1),A(rad(-62),0,0))
	pose.rot[1]=pose.rot[1]:Lerp(A(rad(-bow*.35),0,0),w)
	pose.rot[2]=pose.rot[2]:Lerp(A(rad(-bow*.65),0,0),w)
	pose.rot[3]=pose.rot[3]:Lerp(A(rad(-bow*.3),0,0),w)
end
-- Лежит лицом вниз.
function Puppet.prone(p:Puppet,w:number)
	if w<=0 then return end
	local pose,leg=p.pose,p.rig.leg
	local sole=(p.rig.ankle[1]+p.rig.ankle[2])/2
	pose.hip=pose.hip:Lerp(V(0,.46-sole,0)/leg,w)
	mirror(p,w,V(.5,.1,p.rig.reach*.95),V(.35,-1,-.2),A(rad(-74),0,0))
	pose.rot[1]=pose.rot[1]:Lerp(A(rad(-86),0,0),w)
	pose.rot[2]=pose.rot[2]:Lerp(A(rad(-2),0,0),w)
	pose.rot[3]=pose.rot[3]:Lerp(A(rad(6),0,0)*A(0,.5,0),w)
end

function Puppet.paint(p:Puppet,material:Enum.Material,color:Color3,shine:number,transparency:number)
	for _,d in p.model:GetDescendants() do
		if d:IsA("MeshPart") then
			for _,s in d:GetChildren() do if s:IsA("SurfaceAppearance") then s:Destroy() end end
			d.TextureID=""
			d.Material,d.Color,d.Reflectance,d.Transparency=material,color,shine,transparency
		end
	end
end
return Puppet
