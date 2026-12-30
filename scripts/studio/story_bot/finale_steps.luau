--!nocheck
-- Шаги бота для боя за станцию. Выполнять на клиенте после TmpBot (см. начало TmpBot.luau).

local B=require(game.ReplicatedStorage.Zone.Shared.TmpBot) local V=Vector3.new
local RS=game.ReplicatedStorage local lp=game.Players.LocalPlayer local CS=game:GetService("CollectionService")
local function pos() return lp.Character:GetPivot().Position end
B.save=function(slot) for _=1,8 do local r=B.call("SaveGame",slot) if r.ok then B.say("сохранение "..slot) return end task.wait(4) end B.say("сохранить не вышло "..slot) end
local P={V(72,34,-1304),V(-545,57,-1463),V(0,33,-1552),V(176,65,-1668),V(-349,33,-1512),V(-60,84,-1512),V(229,34,-1306),V(-130,81,-1657),V(-560,33,-1586),V(206,84,-1512),V(-140,34,-1290),V(-463,49,-1716),V(100,33,-1726),V(82,83,-1466),V(-236,33,-1700),V(40,65,-1692),V(-192,34,-1402),V(-490,57,-1518),V(130,34,-1697),V(-62,65,-1650),V(-430,33,-1690),V(200,33,-1552),V(-310,49,-1690),V(-60,34,-1382),V(-124,49,-1706),V(108,65,-1662),V(160,34,-1384),V(-40,81,-1664),V(-310,33,-1590),V(-566,57,-1518),V(-390,33,-1660),V(-214,33,-1564),V(30,33,-1586),V(-238,49,-1745),V(60,34,-1340),V(-90,33,-1752)}
local R={V(18,34,-1336),V(40,84,-1512),V(-85,81,-1645),V(190,65,-1657),V(-236,33,-1600),V(-482,57,-1460),V(-20,33,-1572)}
local need={8,18,30,42,54,66,80}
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
B.finaleState=function() local _,_,q=B.me() for _,x in q.active do if x.id=="main_refusal" then return x.objectives[1].current,x.objectives[2].current,x.objectives[3].current end end return nil end
local function step(i) local at=P[i] if B.go(at-V(0,3,0),2.4)~=true then return false end
 local t=os.clock() while os.clock()-t<4 do lp.Character.Humanoid:MoveTo(at) if (pos()-P[i%36+1]).Magnitude<14 then task.wait(1.5) return true end task.wait(.05) end return false end
local shot=9000
B.shotAt=function(where) local s,inv=B.me()
 local uid=inv.equipment.Primary if inv.activeWeapon~="Primary" then B.send("SwitchWeapon","Primary") task.wait(.7) end
 local it for _,x in inv.items do if x.uid==uid then it=x end end if not it then return end
 if (it.loaded or 0)<=0 or B.jam then B.jam=false B.send("Reload") task.wait(3.2) return end
 B.look(where) local h=lp.Character.Head.Position shot+=1 B.send("FireWeapon",shot,h,(where-h).Unit) task.wait(.15) end
B.finale=function()
 local lastPhase=0
 while true do
  B.alive() local n,p2,c=B.finaleState() if n==nil then B.say("финал закрыт") return end
  if n<80 then
   local ph=1 while n>=need[ph] do ph+=1 end
   if ph~=lastPhase then B.say(("участок %d, счёт %d, смертей %d"):format(ph,n,B.stat.deaths)) lastPhase=ph end
   if not B.fight() then B.care(true) B.stash=nil
    if (pos()-R[ph]).Magnitude>60 then
     local r=route(R[ph],"r"..ph)
     if r==nil then B.say("нет дороги к участку "..ph.." от "..tostring(pos())) B.go(R[ph],10) task.wait(3)
     elseif #r==0 then B.go(R[ph]-V(0,3,0),8)
     else B.say("порталы к участку "..ph..": "..table.concat(r,",")) for _,i in r do if B.dead then break end if not step(i) then B.say("портал "..i.." не взят у "..tostring(pos())) break end end end
    else B.loot(35) if not B.dead then lp.Character.Humanoid:MoveTo(R[ph]+V(math.random(-10,10),0,math.random(-10,10))) end end end
  elseif p2<1 then
   if pos().Y>45 or (pos()-V(18,34,-1272)).Magnitude>200 then local r=route(V(18,31,-1285),"f") B.say("к светлому порталу: "..(r and table.concat(r,",") or "нет дороги")) end
   B.go(V(18,31,-1272),2.4) if not B.dead then lp.Character.Humanoid:MoveTo(V(18,34,-1272)) end task.wait(2)
  else
   for i=1,7 do for _=1,60 do local _,_,k=B.finaleState() if k==nil or B.dead then break end
     local m=nil for _,x in CS:GetTagged("Zone_FinalePoint") do if x:GetAttribute("Role")=="Capsule" and x:GetAttribute("Order")==i then m=x end end
     if not m or m:GetAttribute("Broken") then break end
     if (pos()-V(-200,-131,-1445)).Magnitude>12 then B.go(V(-200,-134,-1445),6) end
     B.shotAt(m:GetPivot().Position+V(0,3,0)) end end
   local _,_,k=B.finaleState() B.say("капсул разбито "..tostring(k)) task.wait(2)
  end
  task.wait(.2)
 end end
B.run(function() B.finale() end)
return B.wait(840)