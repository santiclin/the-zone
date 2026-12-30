--!nocheck
-- Тестовый игрок для прохождения сюжета, версия 30.12.2026. Короче и новее, чем ../playtest_bot.luau:
-- там есть ранние задания, здесь общие приёмы, ветка open_air и крыши финала (Bot.finale2).
-- Запуск: положить в ReplicatedStorage/Zone/Shared/TmpBot.luau, StudioSuffix поставить пробный, начать Play.
--   Server: require(game.ReplicatedStorage.Zone.Shared.TmpBot).serve()
-- После проверки TmpBot.luau убрать, StudioSuffix вернуть на "_Studio".

local RS=game:GetService("ReplicatedStorage")
local CS=game:GetService("CollectionService")
local Players=game:GetService("Players")
local V=Vector3.new
local Bot={}
local FLAT=V(1,0,1)
local function at(i)
if i:IsA("Model") then return i:GetPivot().Position end
if i:IsA("Attachment") then return i.WorldPosition end
return i.Position
end
function Bot.serve()
if RS:FindFirstChild("PlaytestPath") then return "уже есть" end
local function volume(cf,size,label)
local p=Instance.new("Part")
p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.Transparency=1 p.Size=size p.CFrame=cf
local m=Instance.new("PathfindingModifier") m.Label=label m.Parent=p p.Parent=workspace
return m
end
for _,a in CS:GetTagged("Zone_Anomaly") do
if a:IsDescendantOf(workspace) then
local c=at(a)
local r=(a:GetAttribute("Radius") or 10)*2+3
local label=if a:GetAttribute("AnomalyType")=="Psi" and c.Y<-20 then "Psi" else "Anomaly"
local m=volume(CFrame.new(c),V(r,16,r),label)
local function mark() m.Label=if a:GetAttribute("Quiet") then "Asleep" else label end
mark() a:GetAttributeChangedSignal("Quiet"):Connect(mark)
end
end
for _,z in CS:GetTagged("Zone_RadiationZone") do
if z:IsDescendantOf(workspace) and z:IsA("BasePart") then volume(z.CFrame,z.Size,"Rad") end
end
for _,w in workspace.ZoneWorld:GetDescendants() do
local board=w.Name=="Stop" and w.Parent and string.find(w.Parent.Name,"^BoardFence")~=nil
if w:IsA("BasePart") and (board or w.Name=="StairWallN" or w.Name=="StairWallS") then volume(w.CFrame,w.Size+V(0,12,.6),"Wall") end
end
local function find(from,to)
local path,ok,err
for try,radius in {2,1.5,1,1.5} do
path=game:GetService("PathfindingService"):CreatePath({AgentRadius=radius,AgentHeight=5,AgentCanJump=true,WaypointSpacing=6,
Costs={Anomaly=if try==4 then 30 else math.huge,Psi=10,Rad=3,Water=4,Wall=math.huge}})
ok,err=pcall(path.ComputeAsync,path,from,to)
if ok and path.Status==Enum.PathStatus.Success then break end
end
if not ok or path.Status~=Enum.PathStatus.Success then return nil,tostring(err or path.Status) end
local out={}
for i,w in path:GetWaypoints() do
local p=w.Position
for _,a in CS:GetTagged("Zone_Anomaly") do
if p.Y>-20 and a:IsDescendantOf(workspace) and not a:GetAttribute("Quiet") then
local c=at(a) local d=(p-c)*FLAT local r=(a:GetAttribute("Radius") or 10)+5
if d.Magnitude<r and math.abs(p.Y-c.Y)<25 and ((to-c)*FLAT).Magnitude>r then
local q=c+(if d.Magnitude>1 then d.Unit else Vector3.xAxis)*r
local h=workspace:Raycast(V(q.X,p.Y+12,q.Z),V(0,-40,0))
p=h and h.Position or V(q.X,p.Y,q.Z)
end
end
end
out[i]={p,w.Action==Enum.PathWaypointAction.Jump}
end
return out
end
local f=Instance.new("RemoteFunction") f.Name="PlaytestPath"
f.OnServerInvoke=function(_,from,to)
local path,err=find(from,to)
if not path then
local side=(from-to)*FLAT
side=if side.Magnitude>.1 then side.Unit else Vector3.xAxis
for _,turn in {0,90,-90,180} do
path=find(from,to+CFrame.Angles(0,math.rad(turn),0):VectorToWorldSpace(side)*4.5)
if path then break end
end
end
return path,err
end
f.Parent=RS
local d=Instance.new("RemoteFunction") d.Name="PlaytestDev"
d.OnServerInvoke=function(player,text)
if typeof(text)=="Vector3" then
player:RequestStreamAroundAsync(text,5)
player.Character:PivotTo(CFrame.new(text+V(0,4,0)))
return
end
if text=="close" then require(RS.Zone.Shared.Remotes).event("InteractionClosed"):FireClient(player) return end
return game:GetService("ServerStorage").ZoneDevHook:Invoke("chat",text)
end
d.Parent=RS
return "готово"
end
local me=Players.LocalPlayer
local Remotes,Items
local rng=Random.new(7)
local shot=0
local trail,known={},{}
local state,inv,quests,talk
Bot.log={} Bot.scenes={}
Bot.stat={shots=0,hits=0,kills={},deaths=0,damage={},used={},walked=0,looted=0,stuck=0,hid=0}
Bot.busy=false Bot.dead=false
local t0=os.clock()
local function say(text) table.insert(Bot.log,("[%4d] %s"):format(os.clock()-t0,text)) end
Bot.say=say
local function root() local c=me.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c=me.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function pos() return root().Position end
local function short(v) return ("(%d, %d, %d)"):format(v.X,v.Y,v.Z) end
local function look(where)
local cam=workspace.CurrentCamera local eye=cam.CFrame.Position
if (where-eye).Magnitude>.5 then cam.CFrame=CFrame.lookAt(eye,where) end
end
local function call(name,...) return Remotes.func(name):InvokeServer(...) end
local function send(name,...) Remotes.event(name):FireServer(...) end
Bot.call=call Bot.send=send
function Bot.count(id) local n=0 for _,it in inv.items do if it.id==id then n+=it.count end end return n end
local function find(id) for _,it in inv.items do if it.id==id then return it end end return nil end
local function active()
local uid=inv.activeWeapon and inv.equipment[inv.activeWeapon]
for _,it in inv.items do if it.uid==uid then return it,Items.get(it.id) end end
return nil
end
function Bot.start()
Remotes,Items=require(RS.Zone.Shared.Remotes),require(RS.Zone.Shared.Items)
local full=call("RequestFullSync").data
state,inv,quests=full.state,full.inventory,full.quests
local function on(name,f) Remotes.event(name).OnClientEvent:Connect(f) end
on("StateSync",function(s) state=s end)
on("InventorySync",function(s) inv=s end)
on("QuestSync",function(s) quests=s end)
on("TraderOpen",function(v) talk=v end)
on("DialogOpen",function(v) talk=v end)
on("InteractionClosed",function() talk=nil end)
on("EndingScene",function(e) table.insert(Bot.scenes,e.id) say("СЦЕНА "..e.id) end)
on("Notify",function(n)
if string.find(n.text,"заклинило") then Bot.jam=true end
if string.find(n.text,"Приближается выброс") then Bot.storm=os.clock() end
if string.find(n.text,"пережили выброс") then Bot.calm=true end
if not string.find(n.text,"Радиоперехват") and not string.find(n.text,"заклинило") and not string.find(n.text,"Нет подходящих") then say("  · "..n.text) end
end)
on("DamageTaken",function(amount,kind)
if kind=="Bullet" or kind=="Claw" or kind=="Melee" then Bot.hitAt=os.clock() end
Bot.stat.damage[kind]=(Bot.stat.damage[kind] or 0)+amount
end)
on("HitConfirm",function(id,hits)
if id>=0 then Bot.stat.shots+=1 end
for _,h in hits do
Bot.stat.hits+=1
if h.killed then local name=known[h.targetId] or "?" Bot.stat.kills[name]=(Bot.stat.kills[name] or 0)+1 end
end
end)
on("Death",function(d)
Bot.dead=true Bot.stat.deaths+=1 Bot.stash=d.stashPosition
local r=root()
say(("СМЕРТЬ: %s от %s у %s, рюкзак %s"):format(d.cause,tostring(d.killer),r and short(r.Position) or "?",d.stashPosition and short(d.stashPosition) or "нет"))
task.delay(math.max(1,d.respawnAt-workspace:GetServerTimeNow()+1),function() send("Respawn") end)
end)
on("Respawned",function() task.wait(1) table.clear(trail) Bot.dead=false say("очнулся "..(root() and short(pos()) or "?")) end)
task.spawn(function() while true do
local want=Bot.running and state.stamina>25 and not state.reloading
if want~=state.sprinting then send("SetSprint",want) end
task.wait(.5)
end end)
task.spawn(function() local last while true do
local r=root()
if r then
if #trail==0 or (trail[#trail]-r.Position).Magnitude>6 then table.insert(trail,r.Position) if #trail>40 then table.remove(trail,1) end end
if last and (r.Position-last).Magnitude<20 then Bot.stat.walked+=(r.Position-last).Magnitude end
last=r.Position
end
task.wait(.5)
end end)
end
local function use(id)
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
function Bot.care(calm)
if Bot.dead then return end
if state.water<25 and (use("drink_water") or use("drink_energy")) then return end
if state.food<25 and (use("food_canned") or use("food_bread")) then return end
if state.bleeding>2.5 and state.health>25 and use("med_bandage") then return end
if state.health<(if calm then 70 else 50) then
if not (use("med_kit") or use("med_kit_army")) then use("med_bandage") end
elseif state.bleeding>1.5 then if not use("med_bandage") then use("med_kit") end
elseif state.radiation>(if calm then 200 else 400) then use("med_antirad")
elseif calm and state.food<40 then if not use("food_canned") then use("food_bread") end
elseif calm and state.water<40 then use("drink_water")
end
end
local function hostile(m)
if (m:GetAttribute("ZoneHealth") or 0)<=0 then return false end
local f=m:GetAttribute("Faction")
return f=="Mutants" or f=="Choir" or f=="Scavengers" or f==Bot.foe
end
local function sees(part,model)
local head=me.Character and me.Character:FindFirstChild("Head")
if not head then return false end
local params=RaycastParams.new() local skip={me.Character}
params.FilterDescendantsInstances=skip
for _=1,6 do
local hit=workspace:Raycast(head.Position,part.Position-head.Position,params)
if not hit or hit.Instance:IsDescendantOf(model) then return true end
if hit.Instance.CanCollide or hit.Instance.Transparency<.95 then return false end
table.insert(skip,hit.Instance) params.FilterDescendantsInstances=skip
end
return false
end
local function target(range)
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
local function sheltered(p)
if Bot.ring then return false end
for _,z in CS:GetTagged("Zone_SafeZone") do
if z:IsA("BasePart") and z:GetAttribute("DisableCombat") then
local l=z.CFrame:PointToObjectSpace(p)
if math.abs(l.X)<z.Size.X/2+1 and math.abs(l.Y)<z.Size.Y/2+1 and math.abs(l.Z)<z.Size.Z/2+1 then return true end
end
end
return false
end
local function deadly(p)
for _,a in CS:GetTagged("Zone_Anomaly") do
if a:IsDescendantOf(workspace) and not a:GetAttribute("Quiet") and (at(a)-p).Magnitude<(a:GetAttribute("Radius") or 10)+3 then return true end
end
return false
end
local function arm(dist)
local bestSlot,bestScore=nil,0
for _,slot in {"Primary","Secondary"} do
local uid=inv.equipment[slot]
for _,it in inv.items do if it.uid==uid then
local w=Items.get(it.id).weapon
local ammo=it.loaded or 0
for _,a in w.ammoTypes or {} do ammo+=Bot.count(a) end
if (it.condition or 1)<=0 then ammo=0 end
local score=if ammo>0 then w.damage*(w.pellets or 1)*w.rpm*(if (it.condition or 1)<.35 then .05 else 1) else 0
if w.pellets and dist>45 then score*=.1 end
if score>bestScore then bestSlot,bestScore=slot,score end
end end
end
bestSlot=bestSlot or "Melee"
if inv.activeWeapon~=bestSlot then send("SwitchWeapon",bestSlot) task.wait(.6) end
return bestSlot
end
local function reload()
local it,def=active()
if it and def.weapon and def.weapon.kind=="Firearm" and (it.loaded or 0)<(def.weapon.magazine or 0) then send("Reload") task.wait((def.weapon.reloadTime or 2)+.25) end
end
local function hide()
local r=root() local eyes={}
local skip={me.Character}
for _,m in CS:GetTagged("Zone_Npc") do
table.insert(skip,m)
local b=m:FindFirstChild("HumanoidRootPart")
if b and hostile(m) and m:GetAttribute("Faction")~="Mutants" and (b.Position-r.Position).Magnitude<170 then table.insert(eyes,b.Position+V(0,1.5,0)) end
end
if #eyes==0 then return false end
local params=RaycastParams.new() params.FilterDescendantsInstances=skip params.RespectCanCollide=true
local best
for ring=1,5 do
for i=0,15 do
local a=i*math.pi/8
local p=r.Position+V(math.cos(a),0,math.sin(a))*ring*7
local g=workspace:Raycast(p+V(0,6,0),V(0,-14,0),params)
if g and not deadly(g.Position) and not workspace:Raycast(r.Position,p-r.Position,params) then
local open=false
for _,e in eyes do if not workspace:Raycast(e,g.Position+V(0,3.2,0)-e,params) then open=true break end end
if not open then best=g.Position break end
end
end
if best then break end
end
if not best then return false end
local t=os.clock()
while os.clock()-t<3 and not Bot.dead and root() and ((pos()-best)*FLAT).Magnitude>1.8 do hum():MoveTo(best) task.wait(.1) end
reload()
t=os.clock()
while not Bot.dead and os.clock()-t<14 and (state.health<85 or state.bleeding>1) do
if os.clock()-(Bot.hitAt or 0)<.4 and os.clock()-t>1 then break end
local before=state.health
if state.bleeding>1 and use("med_bandage") then continue end
if state.health<85 and not (use("med_kit") or use("med_kit_army")) and state.health<=before then break end
end
Bot.stat.hid+=1
return true
end
function Bot.fight()
local r=root()
if not r or sheltered(r.Position) then return false end
local gun=if inv.equipment.Primary then (if os.clock()-(Bot.hitAt or 0)<4 then 150 else 75) else 60
local m,d=target(gun)
if not m then return false end
Bot.running=false
local head0=("бой: %s %d studs, HP %d"):format(tostring(m:GetAttribute("DisplayName")),d,state.health)
task.wait(.35)
local lastHide,began=0,os.clock()
while m and not Bot.dead and os.clock()-began<150 do
r=root() local h=hum()
if not r or not h or sheltered(r.Position) then break end
local body=m:FindFirstChild("HumanoidRootPart")
if not body or not hostile(m) or not sees(body,m) then
task.wait(.25) m,d=target(gun)
if m then task.wait(.25) end
continue
end
local to=body.Position-r.Position
d=to.Magnitude
local slot=arm(d)
local it,def=active()
local beast=m:GetAttribute("Faction")=="Mutants"
if not beast and state.health<62 and os.clock()-lastHide>2 then
lastHide=os.clock()
if hide() then lastHide=os.clock() continue end
end
if state.health<(if beast then 40 else 49) and Bot.count("med_kit")+Bot.count("med_kit_army")>0 and d>12 then
h:MoveTo(r.Position-to.Unit*14) Bot.care(false) continue
end
if slot=="Melee" then
h:MoveTo(body.Position)
if d<7 then send("MeleeAttack",to.Unit) end
task.wait(.4) continue
end
local side=to.Unit:Cross(Vector3.yAxis)*(if math.floor(os.clock()/1.2)%2==0 then 1 else -1)
local step=side*5
if d<(if beast then 22 else 8) then
step=-to.Unit*12
for i=#trail,1,-1 do
local back=trail[i]-r.Position
if back.Magnitude>15 then if back.Unit:Dot(to.Unit)<.2 then step=back.Unit*12 end break end
end
elseif not beast and d>(if def.weapon.pellets then 22 elseif slot=="Primary" then 70 else 38) then step=to.Unit*8+side*4 end
if sheltered(r.Position+step) or deadly(r.Position+step) then step=-step end
if deadly(r.Position+step) then step=Vector3.zero end
h:MoveTo(r.Position+step)
if (it.loaded or 0)<=0 or Bot.jam then Bot.jam=false send("Reload") task.wait((def.weapon.reloadTime or 2)+.25) continue end
look(body.Position)
local head=me.Character:FindFirstChild("Head")
if not head then break end
local e=math.rad(1.4)
local aim=((body.Position+V(0,.4,0)-head.Position).Unit+V(rng:NextNumber(-e,e),rng:NextNumber(-e,e),rng:NextNumber(-e,e))).Unit
shot+=1
send("FireWeapon",shot,head.Position,aim)
task.wait(if def.weapon.automatic then math.max(60/def.weapon.rpm,.13) else math.max(60/def.weapon.rpm,.28))
end
if not Bot.dead then reload() end
say(("%s -> %d за %d с"):format(head0,state.health,os.clock()-began))
if not Bot.looting and not Bot.dead and not Bot.storm and state.health>35 and not target(90) then Bot.looting=true pcall(Bot.loot,45) Bot.looting=false end
return true
end
local function flat(a,b) return ((a-b)*FLAT).Magnitude end
local function shelter()
if not Bot.storm or Bot.hiding or pos().Y<-20 then return end
Bot.hiding=true
local best,bestD=nil,math.huge
for _,z in CS:GetTagged("Zone_BlowoutShelter") do local d=(at(z)-pos()).Magnitude if d<bestD then best,bestD=at(z),d end end
say(("укрытие: %s, до него %d"):format(best and short(best) or "не видно",bestD))
if best then local r=Bot.go(best,3) task.wait(2) say("в укрытии: "..tostring(r).." "..tostring(state.inShelter)) end
local t=os.clock()
while state.inShelter and not Bot.dead and os.clock()-Bot.storm<200 and not Bot.calm do Bot.care(true) task.wait(1) end
say(("переждал %d с, HP %d"):format(os.clock()-t,state.health))
Bot.storm=nil Bot.hiding=false Bot.calm=nil
end
function Bot.go(goal,near,peaceful)
near=near or 6
local fails=0
local function there(r) return flat(r.Position,goal)<=near and math.abs(r.Position.Y-goal.Y)<10 end
while true do
if Bot.dead or not root() then return "dead" end
local r=root()
if there(r) then Bot.running=false return true end
local path,err=RS.PlaytestPath:InvokeServer(r.Position,goal)
if not path then
fails+=1
if fails>=3 then say(("нет маршрута %s -> %s: %s"):format(short(r.Position),short(goal),tostring(err))) Bot.running=false return "nopath" end
if Bot.dead or not hum() then return "dead" end
hum():MoveTo(r.Position+V(rng:NextNumber(-8,8),0,rng:NextNumber(-8,8)))
task.wait(1) continue
end
local again=false
for i=2,#path do
local w,jump=path[i][1],path[i][2]
local h=hum()
if not h or Bot.dead or not root() then return "dead" end
if jump then h.Jump=true end
local began,last,moved=os.clock(),pos(),os.clock()
while true do
r=root()
if Bot.dead or not r then return "dead" end
if there(r) then Bot.running=false h:MoveTo(r.Position) return true end
if flat(r.Position,w)<2.6 and math.abs(r.Position.Y-w.Y)<7 then break end
if not peaceful and Bot.fight() then Bot.care(true) again=true break end
if state.health<60 and os.clock()-(Bot.hitAt or 0)<1.5 and hide() then again=true break end
if state.health<45 or state.bleeding>2 or state.radiation>400 then Bot.care(true) end
if Bot.storm and not Bot.hiding and r.Position.Y>-20 then shelter() again=true break end
h:MoveTo(w)
local ahead=path[math.min(i+2,#path)][1]
look(V(ahead.X,workspace.CurrentCamera.CFrame.Position.Y,ahead.Z))
Bot.running=true
task.wait(.1)
if (r.Position-last).Magnitude>1.5 then last,moved=r.Position,os.clock() end
if os.clock()-moved>1.6 then h.Jump=true end
if os.clock()-moved>4 or os.clock()-began>20 then
Bot.stat.stuck+=1 fails+=1
local params=RaycastParams.new() params.FilterDescendantsInstances={me.Character}
local hit=workspace:Raycast(r.Position,(w-r.Position).Unit*5,params)
say(("застрял %s, точка %s, мешает %s"):format(short(r.Position),short(w),hit and hit.Instance:GetFullName():gsub("Workspace.ZoneWorld.Regions.","") or "?"))
local aside=r.Position+V(rng:NextNumber(-8,8),0,rng:NextNumber(-8,8))
if not deadly(aside) then h:MoveTo(aside) end
task.wait(1.2) again=true break
end
end
if again then break end
end
if not again and hum() then fails+=1 hum():MoveTo(goal) task.wait(.5) end
if fails>=6 then return "stuck" end
end
end
local function promptNear(kind,where,range)
local best,bestD=nil,range
for _,p in workspace:GetDescendants() do
if p:IsA("ProximityPrompt") and p.Enabled and p:GetAttribute("ZonePrompt")==kind and p.Parent then
local ok,q=pcall(at,p.Parent)
if ok and (q-where).Magnitude<bestD then best,bestD=p,(q-where).Magnitude end
end
end
return best
end
function Bot.press(p)
local fired=false
local c=p.Triggered:Connect(function() fired=true end)
for _=1,3 do
local function stare(sec) local t=os.clock() while os.clock()-t<sec and p.Parent do look(at(p.Parent)) task.wait() end end
stare(.9) p:InputHoldBegin() stare(p.HoldDuration+.35) p:InputHoldEnd() stare(.3)
if fired then break end
end
c:Disconnect()
return fired
end
function Bot.use(kind,where)
local ok=Bot.go(where,if where.Y>-8 and where.Y<-5 then 1.5 else 6)
if ok~=true then return ok end
task.wait(.4)
local p=promptNear(kind,where,16)
if not p then say("нет подсказки "..kind.." у "..short(where)) return "noprompt" end
if not Bot.press(p) then
say(("подсказка %s не сработала: до неё %.1f, предел %d"):format(kind,p.Parent and (at(p.Parent)-pos()).Magnitude or -1,p.MaxActivationDistance))
return "noprompt"
end
return true
end
local function corpse(p) local n=p while n and n~=workspace do if CS:HasTag(n,"Zone_Stash") then return true end n=n.Parent end return false end
function Bot.recover()
local where=Bot.stash
if not where or not root() or (where.Y<-20)~=(pos().Y<-20) then return end
Bot.stash=nil
if deadly(where) then say("рюкзак в аномалии "..short(where)) end
local r=Bot.go(where,4)
say("за рюкзаком: "..tostring(r))
if r==true then local n=Bot.stat.looted Bot.loot(14) if Bot.stat.looted==n then say("рюкзак не взят у "..short(where)) end end
end
Bot.noloot=setmetatable({},{__mode="k"})
function Bot.loot(range)
local seen=Bot.noloot
for _=1,8 do
if Bot.dead or not root() then return end
local best,bestD=nil,range or 60
for _,p in workspace:GetDescendants() do
if p:IsA("ProximityPrompt") and p.Enabled and not seen[p] and p:GetAttribute("ZonePrompt")=="Search" and p.Parent and corpse(p) then
local ok,q=pcall(at,p.Parent)
if ok and math.abs(q.Y-pos().Y)<14 and (q-pos()).Magnitude<bestD and not deadly(q) then best,bestD=p,(q-pos()).Magnitude end
end
end
if not best then return end
local mine=string.find(best.ObjectText,"рюкзак")~=nil
if not mine then seen[best]=true end
if Bot.go(at(best.Parent),4)==true and best.Parent then
local got=Bot.press(best)
if got then Bot.stat.looted+=1 end
if mine then say("рюкзак: нажато "..tostring(got)) seen[best]=true end
elseif mine then seen[best]=true end
if state.weight>state.maxWeight-3 then return end
end
end
function Bot.talk(kind,where)
talk=nil
local ok=Bot.use(kind,where)
if ok~=true then return nil,ok end
local t=os.clock()
while not talk and os.clock()-t<4 do task.wait(.1) end
return talk
end
function Bot.bye(away)
talk=nil send("CloseInteraction")
RS.PlaytestDev:InvokeServer("close")
local PS=game:GetService("ProximityPromptService")
local t=os.clock()
while not PS.Enabled and os.clock()-t<3 do task.wait(.1) end
if not PS.Enabled then say("окно не закрылось") end
if away then Bot.go(away,2) end
task.wait(.3)
end
function Bot.buy(who,id,n)
local r=call("Buy",who,id,n)
while not r.ok and n>=2 do n//=2 task.wait(.2) r=call("Buy",who,id,n) end
task.wait(.3)
say(("купить %s x%d: %s, осталось %d"):format(id,n,if r.ok then "да" else tostring(r.message),inv.money))
end
local keep={} for _,id in {"ammo_9x18","ammo_12g","ammo_545","med_kit","med_kit_army","med_bandage","food_bread","food_canned","drink_water","med_antirad","tool_bolt","grenade_burr"} do keep[id]=true end
function Bot.shop(who)
local worn={} for _,uid in inv.equipment do worn[uid]=true end
for _,it in table.clone(inv.items) do if not keep[it.id] and not worn[it.uid] then call("Sell",who,it.uid,it.count) task.wait(.12) end end
for _,slot in {"Armor","Primary"} do for _,it in inv.items do if it.uid==inv.equipment[slot] and (it.condition or 1)<.6 then
local r=call("Repair",who,it.uid) say("починить "..it.id..": "..tostring(r.message or r.ok)) task.wait(.2) end end end
local rich=inv.money>3000
for _,w in {{"ammo_545",if rich then 180 else 90},{"med_kit",if rich then 7 else 3},{"med_bandage",if rich then 8 else 4},{"med_antirad",if rich then 5 else 2},{"drink_water",2},{"food_canned",2}} do
local lack=w[2]-Bot.count(w[1]) if lack>0 then Bot.buy(who,w[1],lack) end end
end
function Bot.alive()
local died=Bot.dead
while Bot.dead do task.wait(.5) end
task.wait(.5)
local t=os.clock()
while died and state.health<90 and os.clock()-t<40 and not target(150) do task.wait(.5) end
end
function Bot.visit(kind,where)
for _=1,5 do Bot.alive() local v=Bot.talk(kind,where) if v then return v end Bot.alive() Bot.recover() end
return nil
end
function Bot.hop(where)
Bot.alive()
if (pos()-where).Magnitude<150 then return end
for _=1,4 do
local r=Bot.go(where,8)
if r==true then return end
say("дорога к "..short(where)..": "..tostring(r))
Bot.alive() Bot.recover() Bot.alive()
end
end
function Bot.taken(id) for _,q in quests.active do if q.id==id then return true end end return false end
function Bot.ready(id) for _,q in quests.active do if q.id==id then return q.ready end end return false end
function Bot.done(id) return table.find(quests.completed,id)~=nil end
function Bot.stage(spec)
local g=spec.giver
local t,died=os.clock(),Bot.stat.deaths
say("=== "..spec.id)
for _=1,4 do
if Bot.done(spec.id) then break end
if not Bot.taken(spec.id) then
Bot.hop(g.away)
if Bot.visit(g.kind,g.pos) then local r=call("AcceptQuest",spec.id) say("взять: "..tostring(r.ok).." "..tostring(r.message)) task.wait(.6) end
Bot.bye(g.away)
end
if Bot.taken(spec.id) and not Bot.ready(spec.id) then spec.work() Bot.alive() Bot.recover() Bot.alive() end
if Bot.ready(spec.id) then
Bot.hop(g.away)
if Bot.visit(g.kind,g.pos) then local r=call("TurnInQuest",spec.id) say("сдать: "..tostring(r.ok).." "..tostring(r.message)) task.wait(.6) end
Bot.bye(g.away)
end
end
say(("=== %s: %s за %d с, смертей %d, денег %d"):format(spec.id,if Bot.done(spec.id) then "ГОТОВО" else "НЕ ВЫШЛО",os.clock()-t,Bot.stat.deaths-died,inv.money))
return Bot.done(spec.id)
end
function Bot.me() return state,inv,quests end
local G={wolf={kind="Talk",pos=V(-2,14,13.6),away=V(2,15,22)},matvey={kind="Trade",pos=V(129,15,-663),away=V(129,15,-650)},kohan={kind="Trade",pos=V(379,21,-1366),away=V(372,20,-1372)}}
Bot.givers=G
local fires={crossroads=V(144,16,-606),npp=V(38,18,-1140)}
function Bot.rest(name)
for _=1,4 do
Bot.alive()
local ok=Bot.use("Rest",fires[name])
say("костёр "..name..": "..tostring(ok))
if ok==true then
task.wait(1) Bot.care(true)
if name=="crossroads" and Bot.visit(G.matvey.kind,G.matvey.pos) then Bot.shop("giver_tavern") Bot.bye(G.matvey.away) end
return true
end
Bot.alive() Bot.recover()
end
return false
end
function Bot.portal(where)
for _=1,4 do
Bot.alive()
local from=pos()
if Bot.use("Portal",where)==true then
local t=os.clock()
while os.clock()-t<6 do local r=root() if r and (r.Position-from).Magnitude>40 then task.wait(1.5) Bot.recover() return not Bot.dead end task.wait(.1) end
end
Bot.alive() Bot.recover()
end
return false
end
function Bot.fetch(where)
Bot.alive() Bot.care(true)
local ok=Bot.use("Interact",where)
task.wait(.8)
say(("предмет %s: %s, HP %d, рад %d"):format(short(where),tostring(ok),state.health,state.radiation))
Bot.alive()
end
Bot.open_air={
{id="story_10_drifters",giver=G.wolf,work=function() for _=1,4 do if Bot.ready("story_10_drifters") then return end Bot.fetch(V(352,22,-295)) Bot.recover() end end},
{id="story_11_open_air",giver=G.wolf,work=function()
local id="story_11_open_air"
Bot.rest("crossroads")
for _=1,6 do
if Bot.ready(id) then return end
if Bot.rest("npp") then
Bot.go(V(10,29,-1290),8) Bot.care(true) Bot.fetch(V(-11,30,-1397))
local t=os.clock()
while os.clock()-t<110 and not Bot.ready(id) and not Bot.dead do if not Bot.fight() then Bot.care(true) Bot.go(V(-11,29,-1395),8) end task.wait(.3) end
say("оборона: "..tostring(Bot.ready(id)).." HP "..state.health)
Bot.alive()
end
Bot.recover()
end
end}}
function Bot.save(slot) for _=1,8 do local r=call("SaveGame",slot) if r.ok then say("сохранение "..slot) return end task.wait(4) end say("сохранить не вышло "..slot) end
function Bot.warp(where) RS.PlaytestDev:InvokeServer(where) task.wait(2) say("ПЕРЕНОС к "..short(where)) end
function Bot.dev(text) return RS.PlaytestDev:InvokeServer(text) end
local R={V(18,34,-1336),V(40,84,-1512),V(-85,81,-1645),V(190,65,-1657),V(-236,33,-1600),V(-482,57,-1460),V(-20,33,-1572)}
local need={8,18,30,42,54,66,80}
function Bot.finaleState() for _,x in quests.active do if x.id=="main_refusal" then return x.objectives[1].current,x.objectives[2].current,x.objectives[3].current end end return nil end
local function capsule(i) for _,x in CS:GetTagged("Zone_FinalePoint") do if x:GetAttribute("Role")=="Capsule" and x:GetAttribute("Order")==i then return x end end return nil end
function Bot.finale(upto)
local last,died=0,Bot.stat.deaths
while true do
Bot.alive()
local n,p2=Bot.finaleState()
if n==nil then say("финал закрыт") return end
if upto and n>=upto then say("счёт "..n) return end
Bot.stash=nil
if n<80 then
local ph=1 while n>=need[ph] do ph+=1 end
if ph~=last then say(("участок %d, счёт %d, смертей на прошлом %d"):format(ph,n,Bot.stat.deaths-died)) last,died=ph,Bot.stat.deaths end
if not Bot.fight() then
Bot.care(true)
if (pos()-R[ph]).Magnitude<60 then Bot.loot(35) if not Bot.dead and hum() then hum():MoveTo(R[ph]+V(rng:NextNumber(-10,10),0,rng:NextNumber(-10,10))) end
elseif Bot.go(R[ph]-V(0,3,0),8)~=true then task.wait(2) end
end
elseif p2<1 then Bot.go(V(18,31,-1272),2.4) if not Bot.dead and hum() then hum():MoveTo(V(18,34,-1272)) end task.wait(2)
else
for i=1,7 do local m=capsule(i)
if m and not m:GetAttribute("Broken") then
local c=at(m) Bot.go(c+(V(-200,-134,-1454)-c).Unit*7,2)
if inv.activeWeapon~="Melee" then send("SwitchWeapon","Melee") task.wait(.8) end
for _=1,30 do if m:GetAttribute("Broken") or Bot.dead or not Bot.finaleState() then break end local to=c+V(0,3,0) look(to) hum():MoveTo(c) send("MeleeAttack",(to-me.Character.Head.Position).Unit) task.wait(.7) end
end end
end
task.wait(.2)
end
end
do
local P={V(72,34,-1304),V(-545,57,-1463),V(0,33,-1552),V(176,65,-1668),V(-349,33,-1512),V(-60,84,-1512),V(229,34,-1306),V(-130,81,-1657),V(-560,33,-1586),V(206,84,-1512),V(-140,34,-1290),V(-463,49,-1716),V(100,33,-1726),V(82,83,-1466),V(-236,33,-1700),V(40,65,-1692),V(-192,34,-1402),V(-490,57,-1518),V(130,34,-1697),V(-62,65,-1650),V(-430,33,-1690),V(200,33,-1552),V(-310,49,-1690),V(-60,34,-1382),V(-124,49,-1706),V(108,65,-1662),V(160,34,-1384),V(-40,81,-1664),V(-310,33,-1590),V(-566,57,-1518),V(-390,33,-1660),V(-214,33,-1564),V(30,33,-1586),V(-238,49,-1745),V(60,34,-1340),V(-90,33,-1752)}
local seenPath={}
local function near(a,b) return math.abs(a.Y-b.Y)<7 and (a-b).Magnitude<(if a.Y>40 then 110 else 200) end
local function walk(a,b,k) if seenPath[k]==nil then seenPath[k]=near(a,b) and RS.PlaytestPath:InvokeServer(a-V(0,3,0),b-V(0,3,0))~=nil end return seenPath[k] end
local function route(goal,gk)
local from=pos() if near(from,goal) and RS.PlaytestPath:InvokeServer(from,goal-V(0,3,0)) then return {} end
local q,prev,order={},{},{}
for i in P do order[i]=i end table.sort(order,function(a,b) return (P[a]-from).Magnitude<(P[b]-from).Magnitude end)
for _,i in order do if #q<6 and math.abs(P[i].Y-from.Y)<9 and RS.PlaytestPath:InvokeServer(from,P[i]-V(0,3,0)) then table.insert(q,i) prev[i]=0 end end
local n=1
while n<=#q do local i=q[n] n+=1 local e=i%36+1
if near(P[e],goal) and walk(P[e],goal,"e"..e..gk) then local out={i} while prev[out[1]]~=0 do table.insert(out,1,prev[out[1]]) end return out end
for j in P do if prev[j]==nil and j~=e and walk(P[e],P[j],"e"..e.."p"..j) then prev[j]=i table.insert(q,j) end end end
return nil end
local function step(i) local to=P[i] if Bot.go(to-V(0,3,0),2.4)~=true then return false end
local t=os.clock() while os.clock()-t<4 and root() and hum() do hum():MoveTo(to) if (pos()-P[i%36+1]).Magnitude<14 then task.wait(1.5) return true end task.wait(.05) end return false end
function Bot.finale2(stop)
local lastPhase,died,began=0,Bot.stat.deaths,os.clock()
local function close(ph,n) if lastPhase>0 then say(("ИТОГ участка %d: смертей %d, %d с"):format(lastPhase,Bot.stat.deaths-died,os.clock()-began)) end died,began,lastPhase=Bot.stat.deaths,os.clock(),ph if ph>0 then say(("участок %d, счёт %d"):format(ph,n)) end end
while true do
Bot.alive() local n=Bot.finaleState() if n==nil then say("финал закрыт") return end
if n>=(stop or 80) then close(0,n) if not stop then Bot.finale() end return end
local ph=1 while n>=need[ph] do ph+=1 end
if ph~=lastPhase then close(ph,n) end
if not Bot.fight() then Bot.care(true) Bot.stash=nil
if root() and (pos()-R[ph]).Magnitude>60 then
local r=route(R[ph],"r"..ph)
if r==nil then say("нет дороги к участку "..ph.." от "..short(pos())) Bot.go(R[ph],10) task.wait(3)
elseif #r==0 then Bot.go(R[ph]-V(0,3,0),8)
else for _,i in r do if Bot.dead then break end if not step(i) then say("портал "..i.." не взят") break end end end
else Bot.loot(35) if not Bot.dead and hum() then hum():MoveTo(R[ph]+V(rng:NextNumber(-10,10),0,rng:NextNumber(-10,10))) end end end
task.wait(.2)
end end
end
function Bot.status()
local r=root() local items,q={},{}
for _,it in inv.items do table.insert(items,it.id..(if it.count>1 then "x"..it.count else "")..(if it.condition then ("(%d%%)"):format(it.condition*100) else "")) end
for _,v in quests.active do local o={} for _,x in v.objectives do table.insert(o,x.current.."/"..x.required) end table.insert(q,v.id.." "..table.concat(o," ")) end
local function map(t) local o={} for k,v in t do table.insert(o,k.."="..math.floor(v)) end return table.concat(o," ") end
return table.concat({
("занят %s | %s | HP %d еда %d вода %d рад %d кровь %.1f | деньги %d"):format(tostring(Bot.busy),r and short(r.Position) or "-",state.health,state.food,state.water,state.radiation,state.bleeding,inv.money),
"рюкзак: "..table.concat(items,", "),"задания: "..table.concat(q,"; "),
("выстрелов %d, попаданий %d, смертей %d, прошёл %d, застревал %d, обыскал %d"):format(Bot.stat.shots,Bot.stat.hits,Bot.stat.deaths,Bot.stat.walked,Bot.stat.stuck,Bot.stat.looted),
"убиты: "..map(Bot.stat.kills).." | урон: "..map(Bot.stat.damage)},"\n")
end
function Bot.halt() if Bot.thread then pcall(task.cancel,Bot.thread) end Bot.thread=nil Bot.running=false Bot.busy=false end
function Bot.run(job)
Bot.halt() Bot.busy=true
Bot.thread=task.spawn(function()
local ok,err=xpcall(job,debug.traceback)
if not ok then say("ОШИБКА "..tostring(err)) end
Bot.running=false Bot.busy=false
end)
end
local read=0
function Bot.wait(limit)
local t=os.clock()
while Bot.busy and os.clock()-t<limit do task.wait(.5) end
local out={}
for i=read+1,#Bot.log do table.insert(out,Bot.log[i]) end
read=#Bot.log
return table.concat(out,"\n").."\n"..Bot.status()
end
return Bot
