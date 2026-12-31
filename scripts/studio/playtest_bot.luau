--!nocheck
-- Тестовый игрок для QA: ходит ногами, стреляет, лечится, обыскивает, торгует и берёт задания
-- теми же запросами, что настоящий клиент. Сервер помогает ему только маршрутом. Исключения, о которых
-- нужно писать в отчёте: Bot.prepare выдаёт снаряжение и открывает задание, Bot.warp переносит к месту.
--
-- Запуск: скопировать в ReplicatedStorage/Zone/Shared/TmpBot.luau (Rojo перенесёт в Studio), начать Play, затем
--   Server: require(game.ReplicatedStorage.Zone.Shared.TmpBot).serve()
--   Client: local B=require(game.ReplicatedStorage.Zone.Shared.TmpBot); B.start(); B.run(function() ... end)
-- После проверки удалить TmpBot.luau.

local RS=game:GetService("ReplicatedStorage")
local CS=game:GetService("CollectionService")
local Players=game:GetService("Players")

local Bot={}

-- ============================================================ сервер: маршрут по полной карте
-- Клиент видит только подгруженную часть, поэтому путь считает сервер. Аномалии и радиация дороже: игрок их обходит.
function Bot.serve()
	if RS:FindFirstChild("PlaytestPath") then return "уже есть" end
	local function volume(at:CFrame,size:Vector3,label:string)
		local p=Instance.new("Part")
		p.Anchored=true
		p.CanCollide=false
		p.CanQuery=false
		p.CanTouch=false
		p.Transparency=1
		p.Size=size
		p.CFrame=at
		local m=Instance.new("PathfindingModifier")
		m.Label=label
		m.Parent=p
		p.Parent=workspace
	end
	for _,a in CS:GetTagged("Zone_Anomaly") do
		if a:IsDescendantOf(workspace) then
			local at=if a:IsA("Model") then a:GetPivot() elseif a:IsA("Attachment") then a.WorldCFrame else a.CFrame
			local r=(a:GetAttribute("Radius") or 10)*2+3
			volume(CFrame.new(at.Position),Vector3.new(r,16,r),if a:GetAttribute("AnomalyType")=="Psi" then "Psi" else "Anomaly")
		end
	end
	for _,z in CS:GetTagged("Zone_RadiationZone") do
		if z:IsDescendantOf(workspace) and z:IsA("BasePart") then volume(z.CFrame,z.Size,"Rad") end
	end
	-- через низкие бортики лестницы бункера и заборы лагеря маршрутизатор прыгает, человек обходит
	for _,w in workspace.ZoneWorld:GetDescendants() do
		local board=w.Name=="Stop" and w.Parent and string.find(w.Parent.Name,"^BoardFence")~=nil
		if w:IsA("BasePart") and (board or w.Name=="StairWallN" or w.Name=="StairWallS") then volume(w.CFrame,w.Size+Vector3.new(0,12,.6),"Wall") end
	end
	local f=Instance.new("RemoteFunction")
	f.Name="PlaytestPath"
	local function find(from:Vector3,to:Vector3)
		local path,ok,err
		for try,radius in {2,1.5,1,1.5} do
			path=game:GetService("PathfindingService"):CreatePath({
				AgentRadius=radius,AgentHeight=5,AgentCanJump=true,WaypointSpacing=6,
				Costs={Anomaly=if try==4 then 30 else math.huge,Psi=10,Rad=3,Water=4,Wall=math.huge},
			})
			ok,err=pcall(path.ComputeAsync,path,from,to)
			if ok and path.Status==Enum.PathStatus.Success then break end
		end
		if not ok or path.Status~=Enum.PathStatus.Success then return nil,tostring(err or path.Status) end
		local out={}
		for i,w in path:GetWaypoints() do out[i]={w.Position,w.Action==Enum.PathWaypointAction.Jump} end
		return out
	end
	f.OnServerInvoke=function(_,from,to)
		local path,err=find(from,to)
		-- цель стоит на столе или внутри мебели: подходим с ближней стороны
		if not path then
			local side=(from-to)*Vector3.new(1,0,1)
			side=if side.Magnitude>.1 then side.Unit else Vector3.xAxis
			for _,turn in {0,90,-90,180} do
				path=find(from,to+CFrame.Angles(0,math.rad(turn),0):VectorToWorldSpace(side)*4.5)
				if path then break end
			end
		end
		return path,err
	end
	f.Parent=RS
	-- команды разработчика: вызвать выброс, открыть нужный этап
	local d=Instance.new("RemoteFunction")
	d.Name="PlaytestDev"
	d.OnServerInvoke=function(player,text)
		-- перенос к месту: чтобы не идти каждый раз по уже проверенной дороге
		if typeof(text)=="Vector3" then
			player:RequestStreamAroundAsync(text,5)
			player.Character:PivotTo(CFrame.new(text+Vector3.new(0,4,0)))
			return
		end
		return game:GetService("ServerStorage").ZoneDevHook:Invoke("chat",text)
	end
	d.Parent=RS
	return "готово"
end

-- ============================================================ клиент
local me=Players.LocalPlayer
local Remotes,Factions,Items
local rng=Random.new(7)
local shot=0
local trail:{Vector3}={}
local known:{[string]:string}={}
local state,inv,quests,talk
Bot.log={}
Bot.stat={shots=0,hits=0,kills={},deaths=0,damage={},used={},walked=0,looted=0,stuck=0}
Bot.busy=false
Bot.dead=false

local t0=os.clock()
local function say(text:string)
	table.insert(Bot.log,("[%4d] %s"):format(os.clock()-t0,text))
end
Bot.say=say

local function root() local c=me.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c=me.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function at(i)
	if i:IsA("Model") then return i:GetPivot().Position end
	if i:IsA("Attachment") then return i.WorldPosition end
	return i.Position
end
-- Повернуть голову. Подсказки игра показывает только в кадре.
local function look(where:Vector3)
	local cam=workspace.CurrentCamera
	local eye=cam.CFrame.Position
	if (where-eye).Magnitude>.5 then cam.CFrame=CFrame.lookAt(eye,where) end
end
Bot.look=look
local function call(name,...) return Remotes.func(name):InvokeServer(...) end
local function send(name,...) Remotes.event(name):FireServer(...) end

function Bot.count(id:string):number
	local n=0
	for _,it in inv.items do if it.id==id then n+=it.count end end
	return n
end
local function find(id:string)
	for _,it in inv.items do if it.id==id then return it end end
	return nil
end
Bot.find=find
local function active()
	local uid=inv.activeWeapon and inv.equipment[inv.activeWeapon]
	for _,it in inv.items do if it.uid==uid then return it,Items.get(it.id) end end
	return nil
end

function Bot.start()
	local Shared=RS.Zone.Shared
	Remotes,Factions,Items=require(Shared.Remotes),require(Shared.Factions),require(Shared.Items)
	local full=call("RequestFullSync").data
	state,inv,quests=full.state,full.inventory,full.quests
	Remotes.event("StateSync").OnClientEvent:Connect(function(s) state=s end)
	Remotes.event("InventorySync").OnClientEvent:Connect(function(s) inv=s end)
	Remotes.event("QuestSync").OnClientEvent:Connect(function(s) quests=s end)
	Remotes.event("TraderOpen").OnClientEvent:Connect(function(v) talk=v end)
	Remotes.event("DialogOpen").OnClientEvent:Connect(function(v) talk=v end)
	Remotes.event("InteractionClosed").OnClientEvent:Connect(function() talk=nil end)
	Remotes.event("Notify").OnClientEvent:Connect(function(n)
		if string.find(n.text,"заклинило") then Bot.jam=true end
		say("  · "..n.text)
	end)
	Remotes.event("DamageTaken").OnClientEvent:Connect(function(amount,kind)
		if kind~="Fire" and kind~="Psi" and kind~="Electric" and kind~="Gravity" then Bot.hitAt=os.clock() end -- от аномалии не прячутся
		Bot.stat.damage[kind]=(Bot.stat.damage[kind] or 0)+amount
		Bot.hurtAt=os.clock()
	end)
	Remotes.event("HitConfirm").OnClientEvent:Connect(function(id,hits)
		if id>=0 then Bot.stat.shots+=1 end
		for _,h in hits do
			Bot.stat.hits+=1
			if h.killed then
				local name=known[h.targetId] or "?"
				Bot.stat.kills[name]=(Bot.stat.kills[name] or 0)+1
				say("убит "..name)
			end
		end
	end)
	Remotes.event("Death").OnClientEvent:Connect(function(d)
		Bot.dead=true
		Bot.stat.deaths+=1
		Bot.stash=d.stashPosition
		local r=root()
		say(("СМЕРТЬ: %s от %s у %s"):format(d.cause,tostring(d.killer),r and tostring(r.Position) or "?"))
		task.delay(math.max(1,d.respawnAt-workspace:GetServerTimeNow()+1),function() send("Respawn") end)
	end)
	Remotes.event("Respawned").OnClientEvent:Connect(function()
		task.wait(1)
		table.clear(trail)
		Bot.dead=false
	end)
	-- сохранить бег, пока идём
	task.spawn(function()
		while true do
			local want=Bot.running and state.stamina>25 and not state.reloading
			if want~=state.sprinting then send("SetSprint",want) end
			task.wait(.5)
		end
	end)
	-- след: по нему отступаем
	task.spawn(function()
		while true do
			local r=root()
			if r and (#trail==0 or (trail[#trail]-r.Position).Magnitude>6) then
				table.insert(trail,r.Position)
				if #trail>40 then table.remove(trail,1) end
			end
			task.wait(.5)
		end
	end)
	-- пройденное ногами
	task.spawn(function()
		local last=root() and root().Position
		while true do
			task.wait(.5)
			local r=root()
			if r and last then
				local d=(r.Position-last).Magnitude
				if d<20 then Bot.stat.walked+=d end
			end
			last=r and r.Position
		end
	end)
end

-- ============================================================ лечение
local function use(id:string):boolean
	local it=find(id)
	if not it then return false end
	local res=call("UseItem",it.uid)
	if res.ok then
		Bot.stat.used[id]=(Bot.stat.used[id] or 0)+1
		local def=Items.get(id)
		task.wait((def.consumable and def.consumable.useTime or 2)+.3)
	end
	return res.ok
end
function Bot.care(calm:boolean)
	if Bot.dead then return end
	if state.bleeding>2.5 and state.health>25 and use("med_bandage") then return end
	if state.health<(if calm then 70 else 50) then
		if not (use("med_kit") or use("med_kit_army")) then use("med_bandage") end
	elseif state.bleeding>1.5 then
		if not use("med_bandage") then use("med_kit") end
	elseif state.radiation>(if calm then 200 else 400) then
		use("med_antirad")
	elseif calm and state.food<40 then
		if not use("food_canned") then use("food_bread") end
	elseif calm and state.water<40 then
		use("drink_water")
	end
end

-- ============================================================ бой
local function hostile(m):boolean
	if (m:GetAttribute("ZoneHealth") or 0)<=0 then return false end
	local f=m:GetAttribute("Faction")
	return f=="Mutants" or f=="Choir" or f=="Scavengers"
end
local function sees(part:BasePart,model):boolean
	local c=me.Character
	local head=c and c:FindFirstChild("Head")
	if not head then return false end
	local params=RaycastParams.new()
	local skip={c}
	params.FilterDescendantsInstances=skip
	for _=1,6 do
		local hit=workspace:Raycast(head.Position,part.Position-head.Position,params)
		if not hit or hit.Instance:IsDescendantOf(model) then return true end
		if hit.Instance.CanCollide or hit.Instance.Transparency<.95 then return false end
		table.insert(skip,hit.Instance)
		params.FilterDescendantsInstances=skip
	end
	return false
end
local function target(range:number)
	local r=root()
	if not r then return nil end
	local best,bestD=nil,range
	for _,m in CS:GetTagged("Zone_Npc") do
		local body=m:FindFirstChild("HumanoidRootPart")
		if body and hostile(m) and not m:GetAttribute("ZoneStealth") then
			local d=(body.Position-r.Position).Magnitude
			known[m:GetAttribute("NpcId")]=m:GetAttribute("Archetype")
			if d<bestD and sees(body,m) then best,bestD=m,d end
		end
	end
	return best,bestD
end

-- В лагере стрельба запрещена, и звери туда не бьют. Ринг арены стоит в лагере, но на нём стреляют: Bot.ring
local function sheltered(pos:Vector3):boolean
	if Bot.ring then return false end
	for _,z in CS:GetTagged("Zone_SafeZone") do
		if z:IsA("BasePart") and z:GetAttribute("DisableCombat") then
			local l=z.CFrame:PointToObjectSpace(pos)
			if math.abs(l.X)<z.Size.X/2+1 and math.abs(l.Y)<z.Size.Y/2+1 and math.abs(l.Z)<z.Size.Z/2+1 then return true end
		end
	end
	return false
end

-- Аномалии видно глазом: туда не отступают и тела там не обыскивают
local function deadly(pos:Vector3):boolean
	for _,a in CS:GetTagged("Zone_Anomaly") do
		if a:IsDescendantOf(workspace) and (at(a)-pos).Magnitude<(a:GetAttribute("Radius") or 10)+3 then return true end
	end
	return false
end
Bot.deadly=deadly

-- Лучшее оружие с патронами под дистанцию
local function arm(dist:number)
	local bestSlot,bestScore=nil,0
	for _,slot in {"Primary","Secondary"} do
		local uid=inv.equipment[slot]
		for _,it in inv.items do
			if it.uid==uid then
				local w=Items.get(it.id).weapon
				local ammo=it.loaded or 0
				for _,a in w.ammoTypes or {} do ammo+=Bot.count(a) end
				local score=if ammo>0 then w.damage*(w.pellets or 1)*w.rpm*(if (it.condition or 1)<.35 then .05 else 1) else 0
				if w.pellets and dist>45 then score*=.1 end
				if score>bestScore then bestSlot,bestScore=slot,score end
			end
		end
	end
	bestSlot=bestSlot or "Melee"
	if inv.activeWeapon~=bestSlot then
		send("SwitchWeapon",bestSlot)
		task.wait(.6)
	end
	return bestSlot
end

-- Уйти за угол от стрелков и подлечиться, как это делает человек. false — укрыться негде.
local function hide():boolean
	local r=root()
	local eyes={}
	for _,m in CS:GetTagged("Zone_Npc") do
		local b=m:FindFirstChild("HumanoidRootPart")
		if b and hostile(m) and m:GetAttribute("Faction")~="Mutants" and (b.Position-r.Position).Magnitude<170 then table.insert(eyes,b.Position+Vector3.new(0,1.5,0)) end
	end
	if #eyes==0 then return false end
	local skip={me.Character}
	for _,m in CS:GetTagged("Zone_Npc") do table.insert(skip,m) end
	local params=RaycastParams.new()
	params.FilterDescendantsInstances=skip
	params.RespectCanCollide=true
	local best,bestD=nil,math.huge
	for ring=1,5 do
		for i=0,15 do
			local a=i*math.pi/8
			local p=r.Position+Vector3.new(math.cos(a),0,math.sin(a))*ring*7
			local ground=workspace:Raycast(p+Vector3.new(0,6,0),Vector3.new(0,-14,0),params)
			if ground and not deadly(ground.Position) and not workspace:Raycast(r.Position,p-r.Position,params) then
				local open=false
				for _,e in eyes do
					local chest=ground.Position+Vector3.new(0,3.2,0)
					if not workspace:Raycast(e,chest-e,params) then open=true break end
				end
				if not open and ring*7<bestD then best,bestD=ground.Position,ring*7 end
			end
		end
		if best then break end
	end
	if not best then return false end
	local t=os.clock()
	while os.clock()-t<3 and not Bot.dead and root() and (root().Position-best)*Vector3.new(1,0,1)~=Vector3.zero and ((root().Position-best)*Vector3.new(1,0,1)).Magnitude>1.8 do
		hum():MoveTo(best)
		task.wait(.1)
	end
	local it,def=active()
	if it and def.weapon and def.weapon.kind=="Firearm" and (it.loaded or 0)<(def.weapon.magazine or 0) then
		send("Reload")
		task.wait((def.weapon.reloadTime or 2)+.25)
	end
	t=os.clock()
	while not Bot.dead and os.clock()-t<14 and (state.health<85 or state.bleeding>1) do
		if os.clock()-(Bot.hitAt or 0)<.4 and os.clock()-t>1 then break end -- нашли и здесь
		local before=state.health
		if state.bleeding>1 and use("med_bandage") then continue end
		if state.health<85 and not (use("med_kit") or use("med_kit_army")) and state.health<=before then break end
	end
	Bot.stat.hid=(Bot.stat.hid or 0)+1
	return true
end
function Bot.fight()
	local r=root()
	if not r or sheltered(r.Position) then return false end
	local gun=inv.equipment.Primary and 75 or 60 -- дальше человек патроны не тратит
	if inv.equipment.Primary and os.clock()-(Bot.hitAt or 0)<4 then gun=150 end -- но по нему уже попали
	local m,d=target(gun)
	if not m then return false end
	Bot.running=false
	say(("бой: %s, %d studs, здоровье %d"):format(m:GetAttribute("DisplayName"),d,state.health))
	task.wait(.35)
	local lastHide=0
	local began=os.clock()
	while m and not Bot.dead and os.clock()-began<150 do
		r=root()
		local h=hum()
		if not r or not h or sheltered(r.Position) then break end
		local body=m:FindFirstChild("HumanoidRootPart")
		if not body or not hostile(m) or not sees(body,m) then
			task.wait(.25)
			m,d=target(gun)
			if m then task.wait(.25) end
			continue
		end
		local to=body.Position-r.Position
		d=to.Magnitude
		local slot=arm(d)
		local it,def=active()
		if m:GetAttribute("Faction")~="Mutants" and state.health<62 and os.clock()-lastHide>2 then
			lastHide=os.clock()
			if hide() then lastHide=os.clock() continue end
		end
		local hurt=if m:GetAttribute("Faction")=="Mutants" then 40 else 49
		if state.health<hurt and (Bot.count("med_kit")+Bot.count("med_kit_army"))>0 and d>12 then
			h:MoveTo(r.Position-to.Unit*14)
			Bot.care(false)
			continue
		end
		-- стрелок отходит от зверя и покачивается под огнём
		local side=to.Unit:Cross(Vector3.yAxis)*(if math.floor(os.clock()/1.2)%2==0 then 1 else -1)
		if slot=="Melee" then
			h:MoveTo(body.Position)
			if d<7 then send("MeleeAttack",to.Unit) end
			task.wait(.4)
			continue
		end
		local beast=m:GetAttribute("Faction")=="Mutants"
		local step=side*5
		if d<(if beast then 22 else 8) then
			step=-to.Unit*12
			for i=#trail,1,-1 do
				local back=trail[i]-r.Position
				if back.Magnitude>15 then
					if back.Unit:Dot(to.Unit)<.2 then step=back.Unit*12 end
					break
				end
			end
		elseif not beast and d>(if def.weapon.pellets then 22 elseif slot=="Primary" then 70 else 38) then
			step=to.Unit*8+side*4
		end
		if sheltered(r.Position+step) or deadly(r.Position+step) then step=-step end
		if deadly(r.Position+step) then step=Vector3.zero end
		h:MoveTo(r.Position+step)
		if (it.loaded or 0)<=0 or Bot.jam then
			Bot.jam=false
			send("Reload")
			task.wait((def.weapon.reloadTime or 2)+.25)
			continue
		end
		look(body.Position)
		local head=me.Character:FindFirstChild("Head")
		local aim=(body.Position+Vector3.new(0,.4,0)-head.Position).Unit
		local err=math.rad(1.4)
		aim=(aim+Vector3.new(rng:NextNumber(-err,err),rng:NextNumber(-err,err),rng:NextNumber(-err,err))).Unit
		shot+=1
		send("FireWeapon",shot,head.Position,aim)
		task.wait(if def.weapon.automatic then math.max(60/def.weapon.rpm,.13) else math.max(60/def.weapon.rpm,.28))
	end
	local it,def=active()
	if not Bot.dead and it and def.weapon and def.weapon.kind=="Firearm" and (it.loaded or 0)<(def.weapon.magazine or 0) then
		send("Reload")
		task.wait((def.weapon.reloadTime or 2)+.3)
	end
	say(("бой окончен: здоровье %d, патронов 9x18 %d, 12 %d, 5.45 %d"):format(state.health,Bot.count("ammo_9x18"),Bot.count("ammo_12g"),Bot.count("ammo_545")))
	return true
end

-- ============================================================ ходьба
local function flat(a,b) return Vector3.new(a.X-b.X,0,a.Z-b.Z).Magnitude end

-- Дойти до точки. Возвращает true или причину: "dead", "nopath", "stuck".
function Bot.go(goal:Vector3,near:number?,peaceful:boolean?)
	near=near or 6
	local fails=0
	while true do
		if Bot.dead then return "dead" end
		local r=root()
		if flat(r.Position,goal)<=near and math.abs(r.Position.Y-goal.Y)<(Bot.level or 10) then
			Bot.running=false
			return true
		end
		local path,err=RS.PlaytestPath:InvokeServer(r.Position,goal)
		if not path then
			fails+=1
			say(("нет маршрута %s -> %s: %s"):format(tostring(r.Position),tostring(goal),tostring(err)))
			if fails>=3 then Bot.running=false return "nopath" end
			-- с крышки люка маршрут не строится: сойти туда, откуда он есть
			local aside=nil
			for i=0,7 do
				local p=r.Position+Vector3.new(math.cos(i*math.pi/4),0,math.sin(i*math.pi/4))*9
				if not workspace:Raycast(r.Position,p-r.Position) and RS.PlaytestPath:InvokeServer(p-Vector3.yAxis,goal) then aside=p break end
			end
			hum():MoveTo(aside or r.Position+Vector3.new(rng:NextNumber(-8,8),0,rng:NextNumber(-8,8)))
			task.wait(1)
			continue
		end
		local again=false
		for i=2,#path do
			local w,jump=path[i][1],path[i][2]
			local h=hum()
			if not h or Bot.dead then return "dead" end
			if jump then h.Jump=true end
			local began,last,moved=os.clock(),root().Position,os.clock()
			while true do
				r=root()
				if Bot.dead or not r then return "dead" end
				if flat(r.Position,goal)<=near and math.abs(r.Position.Y-goal.Y)<(Bot.level or 10) then
					Bot.running=false
					h:MoveTo(r.Position)
					return true
				end
				if flat(r.Position,w)<2.6 and math.abs(r.Position.Y-w.Y)<7 then break end
				if not peaceful and Bot.fight() then
					Bot.care(true)
					again=true
					break
				end
				if state.health<60 and os.clock()-(Bot.hitAt or 0)<1.5 and hide() then again=true break end
				if state.health<45 or state.bleeding>2 or state.radiation>400 then Bot.care(true) end
				h:MoveTo(w)
				local ahead=(path[math.min(i+2,#path)][1])
				look(Vector3.new(ahead.X,workspace.CurrentCamera.CFrame.Position.Y,ahead.Z))
				Bot.running=true
				task.wait(.1)
				if (r.Position-last).Magnitude>1.5 then last,moved=r.Position,os.clock() end
				if os.clock()-moved>1.6 then h.Jump=true end
				if os.clock()-moved>4 or os.clock()-began>20 then
					Bot.stat.stuck+=1
					fails+=1
					local params=RaycastParams.new()
					params.FilterDescendantsInstances={me.Character}
					local hit=workspace:Raycast(r.Position,(w-r.Position).Unit*5,params)
					say(("застрял %s, точка %s, мешает %s"):format(tostring(r.Position),tostring(w),hit and hit.Instance:GetFullName() or "?"))
					local aside=r.Position+Vector3.new(rng:NextNumber(-8,8),0,rng:NextNumber(-8,8))
					if not deadly(aside) then h:MoveTo(aside) end
					task.wait(1.2)
					again=true
					break
				end
			end
			if again then break end
		end
		-- маршрут кончился, а до цели ещё шаг: дойти напрямую, иначе он пересчитывается без конца
		if not again and hum() then
			fails+=1
			hum():MoveTo(goal)
			task.wait(.5)
		end
		if fails>=6 then return "stuck" end
	end
end

-- ============================================================ действия
local function promptNear(kind:string,where:Vector3,range:number)
	local best,bestD=nil,range
	for _,p in workspace:GetDescendants() do
		if p:IsA("ProximityPrompt") and p.Enabled and p:GetAttribute("ZonePrompt")==kind and p.Parent then
			local ok,pos=pcall(at,p.Parent)
			if ok then
				local d=(pos-where).Magnitude
				if d<bestD then best,bestD=p,d end
			end
		end
	end
	return best
end
function Bot.press(p):boolean
	local fired=false
	local c=p.Triggered:Connect(function() fired=true end)
	for _=1,3 do
		local function stare(sec:number)
			local t=os.clock()
			while os.clock()-t<sec and p.Parent do look(at(p.Parent)) task.wait() end
		end
		stare(.9)
		p:InputHoldBegin()
		stare(p.HoldDuration+.35)
		p:InputHoldEnd()
		stare(.3)
		if fired then break end
	end
	c:Disconnect()
	return fired
end
function Bot.use(kind:string,where:Vector3):boolean|string
	-- у окна Пидоровича ближе прилавка не подойти, поэтому точка у самого окна
	local ok=Bot.go(where,if where.Y>-8 and where.Y<-5 then 1.5 else 6)
	if ok~=true then return ok end
	task.wait(.4)
	local p=promptNear(kind,where,16)
	if not p then say("нет подсказки "..kind.." у "..tostring(where)) return "noprompt" end
	local got=Bot.press(p)
	if not got then
		say(("подсказка %s не сработала: до неё %.1f, предел %d"):format(kind,(at(p.Parent)-root().Position).Magnitude,p.MaxActivationDistance))
		return "noprompt"
	end
	return true
end

local function corpse(p:Instance):boolean
	local n:Instance?=p
	while n and n~=workspace do
		if CS:HasTag(n,"Zone_Stash") then return true end
		n=n.Parent
	end
	return false
end

-- После смерти вернуться за своим рюкзаком
function Bot.recover()
	local where=Bot.stash
	if not where then return end
	Bot.stash=nil
	-- с пустым рюкзаком сначала к торговцу, если он рядом
	if Bot.count("ammo_9x18")<24 and inv.money>=60 then
		for _,t in {{"trader_yakov","yakov"},{"giver_tavern","matvey"}} do
			local g=Bot.givers[t[2]]
			if (root().Position-g.pos).Magnitude<150 then
				if Bot.talk("Trade",g.pos) then Bot.shop(t[1]) end
				Bot.bye(g.away)
			end
		end
	end
	local r=Bot.go(where,5)
	say("за рюкзаком: "..tostring(r))
	if r==true then Bot.loot(12) end
end

-- Обыскать тела рядом (all: ещё и ящики карты)
Bot.noloot=setmetatable({},{__mode="k"})::any
function Bot.loot(range:number?,all:boolean?)
	range=range or 60
	local seen=Bot.noloot -- обысканное и недоступное второй раз не проверяем
	for _=1,8 do
		if Bot.dead then return end
		local r=root()
		local best,bestD=nil,range
		for _,p in workspace:GetDescendants() do
			if p:IsA("ProximityPrompt") and p.Enabled and not seen[p] and p:GetAttribute("ZonePrompt")=="Search" and p.Parent and (all or corpse(p)) then
				local ok,pos=pcall(at,p.Parent)
				if ok and math.abs(pos.Y-r.Position.Y)<14 then
					local d=(pos-r.Position).Magnitude
					if d<bestD and not deadly(pos) then best,bestD=p,d end
				end
			end
		end
		if not best then return end
		seen[best]=true
		if Bot.go(at(best.Parent),5)==true and best.Parent then
			if Bot.press(best) then Bot.stat.looted+=1 end
		end
		if state.weight>state.maxWeight-3 then return end
	end
end

function Bot.talk(kind:string,where:Vector3)
	talk=nil
	local ok=Bot.use(kind,where)
	if ok~=true then return nil,ok end
	local t=os.clock()
	while not talk and os.clock()-t<4 do task.wait(.1) end
	return talk
end
-- Окно закрывает сервер, когда игрок отходит: так интерфейс остаётся в порядке. Выйти на away.
function Bot.bye(away:Vector3?)
	talk=nil
	if away then Bot.go(away,2) end
	task.wait(.3)
end
function Bot.accept(id:string) local r=call("AcceptQuest",id) say("взять "..id..": "..tostring(r.ok).." "..tostring(r.message)) return r.ok end
function Bot.turnIn(id:string) local r=call("TurnInQuest",id) say("сдать "..id..": "..tostring(r.ok).." "..tostring(r.message)) return r.ok end
function Bot.buy(who:string,id:string,n:number)
	local r=call("Buy",who,id,n)
	-- на складе или в кошельке меньше: берём сколько есть
	while not r.ok and n>=2 do
		n//=2
		task.wait(.2)
		r=call("Buy",who,id,n)
	end
	task.wait(.3)
	say(("купить %s x%d: %s, осталось %d"):format(id,n,if r.ok then "да" else tostring(r.message),inv.money))
	task.wait(.2)
	return r.ok
end
function Bot.repair(who:string)
	for _,uid in inv.equipment do
		for _,it in inv.items do
			if it.uid==uid and (it.condition or 1)<.8 then
				local r=call("Repair",who,uid)
				say("починить "..it.id..": "..tostring(r.message or r.ok))
				task.wait(.2)
			end
		end
	end
end
-- Продать всё, что не нужно в дороге
function Bot.sellJunk(who:string,keep:{[string]:boolean})
	local before,n=inv.money,0
	local worn={}
	for _,uid in inv.equipment do worn[uid]=true end
	for _,it in table.clone(inv.items) do
		if not keep[it.id] and not worn[it.uid] then
			local r=call("Sell",who,it.uid,it.count)
			if r.ok then n+=1 end
			task.wait(.12)
		end
	end
	task.wait(.4)
	say(("продано позиций %d, денег %d -> %d"):format(n,before,inv.money))
end
function Bot.equip(id:string,slot:string?)
	local it=find(id)
	if not it then return false end
	local r=call("EquipItem",it.uid,slot)
	say("надеть "..id..": "..tostring(r.ok).." "..tostring(r.message))
	task.wait(.3)
	return r.ok
end
function Bot.alive()
	local died=Bot.dead
	while Bot.dead do task.wait(.5) end
	task.wait(.5)
	local t=os.clock()
	while died and state.health<90 and os.clock()-t<40 do task.wait(.5) end
end
-- Ходить по точкам, пока задание не готово; после смерти забрать рюкзак
function Bot.hunt(id:string,points:{Vector3},rounds:number?)
	for _=1,rounds or 3 do
		for _,p in points do
			if Bot.ready(id) then return true end
			local res=Bot.go(p,8)
			if res~=true then say("путь к "..tostring(p)..": "..tostring(res)) end
			Bot.alive()
			Bot.recover()
			Bot.alive()
			Bot.loot(50)
		end
	end
	return Bot.ready(id)
end
-- Взять артефакт с земли: ближайший к точке, не дальше range
function Bot.artifact(where:Vector3,range:number)
	local best,bestD=nil,range
	for _,p in workspace:GetDescendants() do
		if p:IsA("ProximityPrompt") and p:GetAttribute("ZonePrompt")=="PickUp" and p.Parent then
			local ok,pos=pcall(at,p.Parent)
			if ok and (pos-where).Magnitude<bestD then best,bestD=p,(pos-where).Magnitude end
		end
	end
	if not best then return "нет" end
	local pos=at(best.Parent)
	say(("артефакт в %s, в опасном месте: %s"):format(tostring(pos),tostring(deadly(pos))))
	-- подсказка достаёт на 8 studs: встаём снаружи, с той стороны, где артефакт ближе к краю
	local stand=pos
	for _,a in CS:GetTagged("Zone_Anomaly") do
		if a:IsDescendantOf(workspace) and (at(a)-pos).Magnitude<(a:GetAttribute("Radius") or 10)+3 then
			local out=(pos-at(a))*Vector3.new(1,0,1)
			out=if out.Magnitude>.5 then out.Unit else Vector3.xAxis
			stand=at(a)+out*((a:GetAttribute("Radius") or 10)+.4)
		end
	end
	local res=Bot.go(stand,1.5)
	if res~=true then return res end
	hum():MoveTo(stand)
	task.wait(.5)
	say(("стою в %.1f от артефакта"):format((root().Position-pos).Magnitude))
	local got=best.Parent~=nil and Bot.press(best)
	say("взял артефакт: "..tostring(got))
	return got
end
-- Дойти до собеседника, даже если по дороге убили
function Bot.visit(kind:string,where:Vector3)
	for _=1,5 do
		Bot.alive()
		local v=Bot.talk(kind,where)
		if v then return v end
		Bot.alive()
		Bot.recover()
	end
	return nil
end
-- Полный цикл задания: взять, выполнить, сдать. spec={id,giver={kind,pos,away},work=function,shop=function?}
-- Дальняя дорога уже проверена раньше: к месту переносимся
function Bot.hop(where:Vector3)
	Bot.alive()
	if (root().Position-where).Magnitude>150 then Bot.warp(where) end
end
function Bot.stage(spec):boolean
	local g=spec.giver
	local t=os.clock()
	say("=== "..spec.id)
	for _=1,4 do
		if Bot.done(spec.id) then break end
		if not Bot.taken(spec.id) then
			if spec.hop then Bot.hop(g.away) end
			if Bot.visit(g.kind,g.pos) then
				if spec.shop then spec.shop() end
				Bot.accept(spec.id)
				task.wait(.6)
			end
			Bot.bye(g.away)
		end
		if Bot.taken(spec.id) and not Bot.ready(spec.id) then
			spec.work()
			Bot.alive()
			Bot.recover()
			Bot.alive()
		end
		if Bot.ready(spec.id) then
			local h=spec.to or g -- сдаёт не всегда тому, кто дал
			if spec.hop then Bot.hop(h.away) end
			if Bot.visit(h.kind,h.pos) then
				Bot.turnIn(spec.id)
				task.wait(.6)
				if spec.after then spec.after() end
			end
			Bot.bye(g.away)
		end
	end
	say(("=== %s: %s за %d с, смертей всего %d, денег %d"):format(spec.id,if Bot.done(spec.id) then "ГОТОВО" else "НЕ ВЫШЛО",os.clock()-t,Bot.stat.deaths,inv.money))
	return Bot.done(spec.id)
end
function Bot.taken(id:string):boolean
	for _,q in quests.active do if q.id==id then return true end end
	return false
end
function Bot.ready(id:string):boolean
	for _,q in quests.active do if q.id==id then return q.ready end end
	return false
end
function Bot.done(id:string):boolean return table.find(quests.completed,id)~=nil end
function Bot.me() return state,inv,quests end

-- ============================================================ сюжет
local V=Vector3.new
Bot.givers={
	yakov={kind="Trade",pos=V(-51.4,-6.6,62.4),away=V(-18,15,38.6)},
	wolf={kind="Talk",pos=V(-2,14,13.6),away=V(2,15,22)},
	gena={kind="Talk",pos=V(-13,14,-90),away=V(-4,15,-60)},
	velts={kind="Trade",pos=V(-365,9,-71),away=V(-345,9,-60)},
	somov={kind="Trade",pos=V(-490,26,-590),away=V(-470,25,-570)},
	nika={kind="Talk",pos=V(-34,14,-55),away=V(-20,15,-40)},
	matvey={kind="Trade",pos=V(113,17,-667),away=V(135,17,-645)},
	voronin={kind="Talk",pos=V(211,17.6,-598.4),away=V(190,17.6,-592)},
	mole={kind="Talk",pos=V(-563,20,-367.6),away=V(-560,20,-360)},
	lukash={kind="Talk",pos=V(527,18,-541),away=V(512,18,-520)},
	kohan={kind="Trade",pos=V(379,21,-1366),away=V(372,20,-1372)},
	doctor={kind="Talk",pos=V(661.7,10,-1425.4),away=V(646,9,-1430)},
}
local keep={ammo_9x18=true,ammo_12g=true,ammo_545=true,med_kit=true,med_kit_army=true,med_bandage=true,food_bread=true,
	food_canned=true,drink_water=true,med_antirad=true,tool_bolt=true,grenade_burr=true,helmet_gasmask=true}
Bot.keep=keep
-- Довести запас до нужного числа, пока хватает денег
function Bot.stock(who:string,want:{[string]:number})
	for id,n in want do
		local lack=n-Bot.count(id)
		if lack>0 then Bot.buy(who,id,lack) task.wait(.3) end
	end
end
local function shop(who:string?)
	who=who or "trader_yakov"
	Bot.sellJunk(who,keep)
	Bot.repair(who)
	local guns={ammo_9x18=70}
	if inv.equipment.Primary then
		local it=nil
		for _,x in inv.items do if x.uid==inv.equipment.Primary then it=x end end
		local types=if it then (Items.get(it.id).weapon or {}).ammoTypes or {} else {}
		if table.find(types,"ammo_12g") then guns.ammo_12g=24 elseif table.find(types,"ammo_545") then guns.ammo_545=90 end
	end
	-- с деньгами в дальний поход берут больше
	local rich=inv.money>3000
	if rich then
		if guns.ammo_545 then guns.ammo_545=180 end
		if guns.ammo_12g then guns.ammo_12g=48 end
	end
	Bot.stock(who,guns)
	Bot.stock(who,{med_kit=if rich then 7 else 3,med_bandage=if rich then 8 else 4})
	Bot.stock(who,{med_antirad=if rich then 5 else 2,drink_water=2,food_canned=2})
end
Bot.shop=shop
local function interact(where:Vector3)
	return function() say("предмет: "..tostring(Bot.use("Interact",where))) end
end
Bot.interact=interact
local G=Bot.givers
Bot.story={
	{id="story_01_first_steps",giver=G.yakov,work=function()
		Bot.hunt("story_01_first_steps",{V(-100,14,-20),V(-140,18,-18),V(-44,15,-150),V(-44,15,-172)})
	end},
	{id="wolf_motor_pool",giver=G.wolf,work=function()
		local id="wolf_motor_pool"
		Bot.go(V(166,14,-108),6) -- отсюда поднимается Петруха
		task.wait(6)
		for _=1,4 do
			for _,p in {V(222,15,-52),V(245,15,-52),V(270,15.6,-77),V(290,15.6,-53),V(306,15.6,-48)} do
				if Bot.go(p,6)~=true then Bot.alive() Bot.recover() end
				Bot.care(true)
			end
			for _=1,2 do
				Bot.level=5 -- второй этаж: иначе цель «достигнута» под ним
				Bot.go(V(314.5,28,-55),3)
				Bot.level=nil
				say("пленный: "..tostring(Bot.use("Captive",V(316.2,26,-59.5))))
				task.wait(1.5)
			end
			if Bot.ready(id) then return end
			Bot.loot(40)
		end
	end},
	{id="wolf_flash_drive",giver=G.wolf,to=G.yakov,work=function() if Bot.visit(G.yakov.kind,G.yakov.pos) then Bot.bye(G.yakov.away) end end},
	{id="story_02_depot",giver=G.yakov,shop=shop,work=function()
		Bot.hunt("story_02_depot",{V(50,17,-285),V(66,17,-300),V(80,17,-320)},6)
	end,after=function() Bot.equip("shotgun_hound") shop() end},
	{id="story_03_first_artifact",giver=G.yakov,shop=shop,work=function()
		for _=1,3 do
			for _,p in {V(34,15,-155),V(140,10,-55),V(166,10,-63),V(-162,18,-45),V(-2,17,-337)} do
				if Bot.ready("story_03_first_artifact") then return end
				if Bot.go(p,30)==true then Bot.artifact(p,30) end
				Bot.alive()
				Bot.recover()
				Bot.alive()
			end
		end
	end,after=function() Bot.equip("armor_drifter") shop() end},
}
-- Отдохнуть у костра: точка возрождения переезжает к нему
local fires={crossroads=V(144,16,-606),npp=V(38,18,-1140),forest=V(-126,17,-750),swamp=V(-354,10,-72),camp=V(4,14,14)}
function Bot.rest(name:string)
	for _=1,4 do
		Bot.alive()
		local ok=Bot.use("Rest",fires[name])
		say("костёр "..name..": "..tostring(ok))
		if ok==true then
			task.wait(1)
			Bot.care(true)
			local g=Bot.givers.matvey
			if name=="crossroads" and Bot.visit(g.kind,g.pos) then
				Bot.shop("giver_tavern")
				Bot.bye(g.away)
			end
			return true
		end
		Bot.alive()
		Bot.recover()
	end
	return false
end
-- Пройти портал и убедиться, что перенесло
local function portal(where:Vector3):boolean
	for _=1,4 do
		Bot.alive()
		local from=root().Position
		local ok=Bot.use("Portal",where)
		if ok==true then
			local t=os.clock()
			while os.clock()-t<6 do
				local r=root()
				if r and (r.Position-from).Magnitude>40 then
					task.wait(1.5)
					say(("портал: %s -> %s"):format(tostring(from),tostring(root().Position)))
					return true
				end
				task.wait(.1)
			end
			say("портал не перенёс")
		else
			say("портал "..tostring(where)..": "..tostring(ok))
			Bot.alive()
			Bot.recover()
		end
	end
	return false
end
Bot.portal=portal
-- Предмет в опасном месте: дойти, подлечиться, взять; при гибели вернуться
local function fetch(id:string,where:Vector3)
	for _=1,4 do
		if Bot.ready(id) then return end
		Bot.alive()
		Bot.care(true)
		local ok=Bot.use("Interact",where)
		task.wait(.8)
		say(("предмет %s: %s, здоровье %d, радиация %d"):format(tostring(where),tostring(ok),state.health,state.radiation))
		Bot.alive()
		Bot.recover()
	end
end
local function fetch0(where:Vector3)
	Bot.alive()
	Bot.care(true)
	local ok=Bot.use("Interact",where)
	task.wait(.8)
	say(("предмет %s: %s, здоровье %d, радиация %d"):format(tostring(where),tostring(ok),state.health,state.radiation))
	Bot.alive()
end
table.insert(Bot.story,{id="story_04_the_storm",giver=G.yakov,shop=shop,work=function()
	Bot.go(V(34,15,-120),6)
	RS.PlaytestDev:InvokeServer("/emission")
	say("выброс объявлен, бегу в укрытие")
	task.wait(2)
	local t=os.clock()
	say("укрытие: "..tostring(Bot.go(V(38,15,-56),6)).." за "..math.floor(os.clock()-t).." с, под крышей: "..tostring(state.inShelter))
	while os.clock()-t<170 and not Bot.dead do
		local done=true
		for _,q in quests.active do if q.id=="story_04_the_storm" and q.objectives[1].current<1 then done=false end end
		if done then break end
		task.wait(1)
	end
	say(("выброс пережит, здоровье %d"):format(state.health))
	Bot.visit(G.yakov.kind,G.yakov.pos)
	task.wait(.6)
	Bot.bye(G.yakov.away)
end,after=function() Bot.equip("helmet_gasmask") shop() end})
table.insert(Bot.story,{id="story_05_signal",giver=G.gena,work=function() fetch("story_05_signal",V(-14,15,-86)) end,after=function() Bot.equip("rifle_kvr") end})
table.insert(Bot.story,{id="main_convoy",giver=G.gena,work=function()
	local id="main_convoy"
	for _=1,4 do
		if Bot.ready(id) then return end
		fetch0(V(388,17,-331))
		fetch0(V(464,18.5,-231))
		Bot.hunt(id,{V(455,18,-222),V(430,18,-236),V(480,20,-250)},3)
	end
end})
table.insert(Bot.story,{id="story_06_dispatch_log",giver=G.gena,work=function() fetch("story_06_dispatch_log",V(56,20,-310)) end})
table.insert(Bot.story,{id="story_07_forest_beacon",giver=G.gena,work=function()
	Bot.visit(G.yakov.kind,G.yakov.pos) shop() Bot.bye(G.yakov.away)
	Bot.rest("crossroads")
	Bot.rest("forest")
	fetch("story_07_forest_beacon",V(-208,15,-818))
end})
table.insert(Bot.story,{id="main_struck",giver=G.voronin,to=G.mole,work=function()
	local id="main_struck"
	for _=1,4 do
		if Bot.ready(id) then return end
		fetch0(V(-555,19,-389))
		if Bot.use("Portal",V(-582,20,-399))==true then
			task.wait(3)
			fetch0(V(-597,-73,-455))
			Bot.use("Portal",V(-582,-73,-388))
			task.wait(3)
		end
	end
end})
table.insert(Bot.story,{id="side_kolos_pioneer",giver=G.mole,to=G.velts,work=function()
	for _=1,4 do
		if Bot.ready("side_kolos_pioneer") then return end
		Bot.alive()
		if Bot.portal(V(-416,19,-344)) then
			fetch0(V(-408,-72,-354))
			Bot.portal(V(-440,-73,-314))
		end
	end
end})
table.insert(Bot.story,{id="main_lake",giver=G.velts,hop=true,work=function()
	local id="main_lake"
	for _=1,3 do
		if Bot.ready(id) then return end
		Bot.hop(V(-640,11,285))
		say("люк до насоса: "..tostring(Bot.use("Portal",V(-640,11.4,266))))
		fetch0(V(-645,14,267))
		if Bot.portal(V(-640,11.4,266)) then
			fetch0(V(-645,-71,294))
			Bot.equip("helmet_psi")
			task.wait(.5)
			local was=state.health
			Bot.go(V(-636,-73,232),4)
			say(("тоннель: здоровье %d -> %d"):format(was,state.health))
			Bot.alive()
			fetch0(V(-643,-73.5,188.5))
			Bot.portal(V(-634,-73,299))
		end
		Bot.alive()
		Bot.recover()
	end
end})
-- Дождаться и отбить налёт: стоять на месте, пока цель не закроется
function Bot.hold(id:string,where:Vector3,limit:number)
	local t=os.clock()
	while os.clock()-t<limit and not Bot.ready(id) and not Bot.dead do
		if not Bot.fight() then Bot.care(true) Bot.go(where,8) end
		task.wait(.3)
	end
	say(("оборона %s: %s за %d с, здоровье %d"):format(id,tostring(Bot.ready(id)),os.clock()-t,state.health))
	Bot.alive()
end
table.insert(Bot.story,{id="story_08_decoder",giver=G.velts,hop=true,work=function()
	local id="story_08_decoder"
	for _=1,4 do
		if Bot.ready(id) then return end
		Bot.hop(V(300,22,-1060))
		fetch0(V(281.8,57.2,-1023.1)) -- дом № 7, квартира радиомастера, комната за ковром
		fetch0(V(232,28,-1153))
		Bot.hold(id,V(240,22,-1148),90)
		Bot.recover()
	end
end})
table.insert(Bot.story,{id="main_witness",giver=G.lukash,hop=true,work=function()
	local id="main_witness"
	for _=1,4 do
		if Bot.ready(id) then return end
		Bot.hop(V(584,17,-690))
		Bot.go(V(616,16,-692),6)
		Bot.go(V(660,16,-692),6)
		say("расспросить: "..tostring(Bot.use("Captive",V(680.6,16,-687.6))))
		task.wait(1.5)
		say("развязать: "..tostring(Bot.use("Captive",V(680.6,16,-687.6))))
		task.wait(1.5)
		local t=os.clock()
		for _,p in {V(610,16,-692),V(590,16,-650),V(560,17,-633),V(530,17,-600),V(512,18,-545),V(508,18,-528)} do
			if Bot.ready(id) then break end
			Bot.go(p,6)
			Bot.care(true)
			task.wait(3)
			Bot.alive()
		end
		local s=os.clock()
		while os.clock()-s<20 and not Bot.ready(id) do task.wait(.5) end
		say(("довёл: %s за %d с"):format(tostring(Bot.ready(id)),os.clock()-t))
		Bot.recover()
	end
end})
table.insert(Bot.story,{id="main_doctor",giver=G.kohan,to=G.doctor,hop=true,work=function()
	local id="main_doctor"
	for _=1,4 do
		if Bot.ready(id) then return end
		Bot.hop(V(350,11,-1478))
		fetch0(V(363,9.8,-1466))
		Bot.portal(V(368,10.8,-1470))
		Bot.go(V(654.6,10,-1427.4),2.5)
		fetch0(V(657,12,-1425.4))
		Bot.hold(id,V(654,10,-1430),90)
		Bot.recover()
	end
end})
table.insert(Bot.story,{id="side_radar_burner",giver=G.doctor,to=G.velts,hop=true,work=function()
	local id="side_radar_burner"
	for _=1,4 do
		if Bot.ready(id) then return end
		Bot.hop(V(-580,26,-1236))
		if Bot.portal(V(-589,25,-1246)) then
			Bot.recover()
			fetch0(V(-475,-70.5,-1225))
			Bot.portal(V(-475,-73.3,-1080))
			Bot.recover()
		end
		fetch0(V(-474,27.7,-1300))
	end
end})
table.insert(Bot.story,{id="story_09_depth",giver=G.velts,work=function()
	local id="story_09_depth"
	Bot.rest("crossroads")
	for _=1,4 do
		local got=0
		for _,q in quests.active do if q.id==id then got=q.objectives[1].current end end
		if got<1 then fetch0(V(460,32,-659)) end
		if portal(V(472,20,-654)) then
			fetch0(V(440,-70,-768))
			if Bot.ready(id) then portal(V(440,-73,-634)) return end
		end
	end
end})
-- Задание в подземелье: войти порталом, взять предмет, обыскать рядом, выйти
local function under(id:string,way:Vector3,back:Vector3,thing:Vector3,via:Vector3?)
	return function()
		for _=1,4 do
			if Bot.ready(id) then return end
			Bot.alive()
			Bot.care(true)
			if via and Bot.go(via,6)~=true then Bot.alive() Bot.recover() continue end -- обход аномалий, который видит человек
			if portal(way) then
				Bot.recover() -- рюкзак мог остаться внизу
				Bot.care(true)
				fetch0(thing)
				if Bot.ready(id) then
					Bot.loot(40,true)
					portal(back)
					if via then Bot.go(via,6) end
					return
				end
			end
			Bot.alive()
			Bot.recover()
		end
	end
end
Bot.under=under
local tavern=function() Bot.shop("giver_tavern") end
local lab=function() Bot.shop("trader_lab") end
-- Побочные задания лагеря и цепочка «Четыре рубильника», в порядке прохождения
Bot.side={
	{id="side_bunker_radio",giver=G.gena,work=function() fetch("side_bunker_radio",V(-50,-6.6,62.4)) end},
	{id="side_scout_pda",giver=G.yakov,shop=shop,work=function() fetch("side_scout_pda",V(24,14,-172)) end},
	{id="side_scout_notes",giver=G.nika,work=function() fetch("side_scout_notes",V(35,17,-50)) end},
	{id="side_tusker_hunt",giver=G.nika,work=function() Bot.hunt("side_tusker_hunt",{V(-122,16,-142),V(-105,16,-130)},5) end},
	{id="side_kolos_docs",giver=G.matvey,shop=tavern,work=function() fetch("side_kolos_docs",V(-440,21,-274)) end},
	{id="side_behemoth_hunt",giver=G.matvey,shop=tavern,work=function() Bot.hunt("side_behemoth_hunt",{V(-150,21,-575),V(-165,21,-590)},4) end},
	{id="side_node_beta",giver=G.velts,shop=lab,work=under("side_node_beta",V(-428,9,-138),V(-380,-88,-74),V(-380,-86,-178))},
	{id="side_node_gamma",giver=G.velts,shop=lab,work=under("side_node_gamma",V(-195,16,-802),V(-140,-88,-754),V(-140,-85,-875))},
}
-- Подземелья по одному, начиная от входа: задание берётся командой, наверх переносит, внизу всё пешком.
-- {задание, вход, {что трогать по порядку}, выход, проход в глубину?}
Bot.labs={
	{"side_kolos_pioneer",V(-416,21,-345),{V(-408,-72,-354)},V(-440,-73,-314)},
	{"side_node_beta",V(-428,9,-138),{V(-380,-86,-178)},V(-380,-88,-74)},
	{"side_node_gamma",V(-195,16,-802),{V(-140,-85,-875)},V(-140,-88,-754)},
	{"side_x18_journal",V(648,16,-717),{V(641,-71,-744)},V(640,-73,-594)},
	{"story_09_depth",V(472,20,-654),{V(439,-71,-768)},V(440,-73,-634)},
	{"side_reactor_heart",V(0,20,-1439),{V(0,-92,-1450)},V(0,-93,-1372)},
}
function Bot.dive(spec):boolean
	local id,entry,things,out=spec[1],spec[2],spec[3],spec[4]
	local t,died=os.clock(),Bot.stat.deaths
	RS.PlaytestDev:InvokeServer("/quest "..id)
	RS.PlaytestDev:InvokeServer("/take "..id)
	Bot.warp(entry+V(0,4,3))
	if not portal(entry) then say("=== "..id.." НЕ ВОШЁЛ") return false end
	for _,thing in things do fetch0(thing) end
	local ready=Bot.ready(id)
	local up=portal(out)
	say(("=== %s: %s, выход %s, %d с, смертей %d"):format(id,if ready then "ВЫПОЛНЕНО" else "НЕ ВЫПОЛНЕНО",tostring(up),os.clock()-t,Bot.stat.deaths-died))
	return ready and up
end
local function finale(id:string,giver)
	return {id=id,giver=giver,work=function()
		Bot.rest("crossroads")
		Bot.go(V(20,30,-1290),8)
		for _=1,4 do
			if Bot.ready(id) then return end
			Bot.care(true)
			fetch0(V(-11,30,-1397))
			Bot.hold(id,V(-11,29,-1395),90) -- из затвора выходит Хор
			Bot.recover()
		end
	end}
end
-- После выбора стороны дорога у всех одна
Bot.last={
	{id="main_polissya",giver=G.doctor,hop=true,work=function()
		local id="main_polissya"
		for _=1,4 do
			if Bot.ready(id) then return end
			Bot.hop(V(340,23,-1196))
			Bot.go(V(340,22,-1218),4)
			Bot.go(V(310,22,-1223),4)
			Bot.go(V(305,22,-1223),2)
			Bot.go(V(305,33,-1239),3)
			Bot.go(V(334,33,-1240),3)
			fetch0(V(341,36,-1230.6))
			fetch0(V(332,33,-1232))
			Bot.hold(id,V(326,33,-1240),120)
			Bot.recover()
		end
	end},
	{id="side_reactor_heart",giver=G.doctor,hop=true,work=under("side_reactor_heart",V(0,20,-1439),V(0,-93,-1372),V(0,-92,-1450),V(0,30,-1380))},
}
Bot.branches={
	researchers={
		{id="story_10_researchers",giver=G.velts,work=function() fetch("story_10_researchers",V(-345,9,-135)) end},
		finale("story_11_tuned",G.velts),
	},
	garrison={
		{id="story_10_garrison",giver=G.somov,work=function() fetch("story_10_garrison",V(-442,26,-531)) end},
		finale("story_11_silence",G.somov),
	},
	drifters={
		{id="story_10_drifters",giver=G.yakov,shop=shop,work=function() fetch("story_10_drifters",V(352,22,-295)) end},
		finale("story_11_open_air",G.yakov),
	},
}
-- Начать с середины: закрыть всё до задания и выдать то, с чем до него доходят
function Bot.prepare(quest:string,kit:{[string]:number},money:number)
	local dev=RS.PlaytestDev
	dev:InvokeServer("/quest "..quest)
	for id,n in kit do dev:InvokeServer(("/give %s %d"):format(id,n)) end
	dev:InvokeServer("/money "..money)
	task.wait(1.5)
	for id in kit do
		local def=Items.get(id)
		if def and (def.weapon or def.armor or def.category=="Armor" or def.category=="Helmet") then Bot.equip(id) task.wait(.3) end
	end
end
function Bot.warp(where:Vector3) RS.PlaytestDev:InvokeServer(where) task.wait(2) say("перенос к "..tostring(where)) end
function Bot.branch(name:string)
	for _,spec in Bot.branches[name] do if not Bot.stage(spec) then say("ветка встала на "..spec.id) return end end
	say("ВЕТКА ПРОЙДЕНА: "..name.." -> "..tostring(quests.ending))
end
function Bot.play(from:number,to:number)
	for i=from,to do
		if not Bot.stage(Bot.story[i]) then say("сюжет встал на "..Bot.story[i].id) return end
	end
	say("отрезок пройден")
end

function Bot.status():string
	local r=root()
	local items={}
	for _,it in inv.items do table.insert(items,it.id..(if it.count>1 then "x"..it.count else "")..(if it.condition then ("(%d%%)"):format(it.condition*100) else "")) end
	local q={}
	for _,v in quests.active do
		local o={}
		for _,x in v.objectives do table.insert(o,x.current.."/"..x.required) end
		table.insert(q,v.id.." "..table.concat(o," "))
	end
	local function map(t) local o={} for k,v in t do table.insert(o,k.."="..math.floor(v)) end return table.concat(o," ") end
	return table.concat({
		("занят %s | %s | HP %d еда %d вода %d рад %d кровь %.1f | деньги %d | вес %.1f/%d"):format(tostring(Bot.busy),r and tostring(r.Position) or "-",state.health,state.food,state.water,state.radiation,state.bleeding,inv.money,inv.weight,inv.maxWeight),
		"рюкзак: "..table.concat(items,", "),
		"задания: "..table.concat(q,"; "),
		("выстрелов %d, попаданий %d, укрывался %d, смертей %d, прошёл %d, застревал %d, обыскал %d"):format(Bot.stat.shots,Bot.stat.hits,Bot.stat.hid or 0,Bot.stat.deaths,Bot.stat.walked,Bot.stat.stuck,Bot.stat.looted),
		"убиты: "..map(Bot.stat.kills).." | урон: "..map(Bot.stat.damage).." | потрачено: "..map(Bot.stat.used),
	},"\n")
end

-- Прервать текущую работу
function Bot.halt()
	if Bot.thread then task.cancel(Bot.thread) end
	Bot.thread=nil
	Bot.running=false
	Bot.busy=false
end
function Bot.run(job:()->())
	Bot.halt()
	Bot.busy=true
	Bot.thread=task.spawn(function()
		local ok,err=xpcall(job,debug.traceback)
		if not ok then say("ОШИБКА "..tostring(err)) end
		Bot.running=false
		Bot.busy=false
	end)
end

-- Ждать конца работы не дольше limit секунд, вернуть новые строки журнала и состояние
local read=0
function Bot.wait(limit:number):string
	local t=os.clock()
	while Bot.busy and os.clock()-t<limit do task.wait(.5) end
	local out={}
	for i=read+1,#Bot.log do table.insert(out,Bot.log[i]) end
	read=#Bot.log
	return table.concat(out,"\n").."\n"..Bot.status()
end

return Bot
