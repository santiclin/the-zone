--!nocheck
-- Шаги бота от «Сердца реактора» до пульта. Выполнять на клиенте после TmpBot (см. начало TmpBot.luau).

local B=require(game.ReplicatedStorage.Zone.Shared.TmpBot) local V=Vector3.new
local G=B.givers
local function Y() return game.Players.LocalPlayer.Character:GetPivot().Position.Y end
B.out=function() for _=1,3 do if Y()>-20 then return true end if Y()<-110 then B.portal(V(180,-130,-1362.6)) else B.portal(V(0,-90,-1361.6)) end end return Y()>-20 end
B.last[2].work=function() for _=1,4 do
 if B.ready("side_reactor_heart") then B.out() return end
 B.alive() B.care(true)
 if B.go(V(0,30,-1380),6)==true and B.portal(V(0,20,-1439)) then B.care(true) B.fetch0(V(0,-92,-1450)) end
 B.alive() B.recover() end end
B.last[3]={id="side_control_room",giver=G.doctor,hop=true,work=function()
 local G2=B.givers.kohan if B.visit(G2.kind,G2.pos) then B.shop("trader_skadovsk") end B.bye(G2.away)
 for _=1,5 do
  if B.ready("side_control_room") then B.save("manual2") return end
  B.alive() B.recover() B.care(true)
  if Y()>-20 and B.go(V(0,30,-1380),6)==true then B.portal(V(0,20,-1439)) end
  if Y()<-20 and Y()>-110 then B.recover() B.portal(V(93,-90,-1452)) end
  if Y()<-110 then B.recover() B.care(true) B.save("manual2") B.fetch0(V(180,-130,-1453)) end
 end end}
B.run(function() B.out() B.play(B.last,2,2) B.save("manual3") B.play(B.last,3,3) end)
return B.wait(860)