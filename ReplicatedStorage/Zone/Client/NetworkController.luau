--!strict
local Shared=script.Parent.Parent.Shared
local T=require(Shared.Types)
local Net=require(Shared.Remotes)
local Items=require(Shared.Items)
local Config=require(Shared.Config)
local Difficulty=require(Shared.Difficulty)
local Upgrades=require(Shared.Upgrades)
local Factions=require(Shared.Factions)
local Reward=require(Shared.Reward)
local Data=require(script.Parent.MockData)
local Facts=require(script.Parent.ItemFacts)
export type Effects={say:(string)->number,overheard:(Instance?,string,number)->(),hurt:(number,string,Vector3?)->(),death:()->(),shot:(Vector3,{Vector3},string)->(),radio:()->(),push:(Vector3)->(),boom:(Vector3,number)->(),slam:(Vector3,number)->(),grenade:(Model?)->(),sleep:(number,number)->(),wound:(Model?,Vector3,Vector3,boolean,boolean)->(),phrase:(Instance?,string)->(),prefs:(any)->(),finale:(string)->(),passage:(T.PassageView)->(),loot:(string)->()}
local function connect(s:Data.State,refresh:()->(),show:(string)->(),current:()->string,reload:(number)->(),effects:Effects)
	local busy=false
	local function state(v:T.StateSnapshot)
		s.stats["Здоровье"]=100*v.health/math.max(1,v.maxHealth)
		s.stats["Силы"]=100*v.stamina/math.max(1,v.maxStamina)
		s.stats["Еда"]=100*v.food/Config.Survival.MaxFood
		s.stats["Вода"]=100*v.water/Config.Survival.MaxWater
		s.stats["Радиация"]=100*v.radiation/math.max(1,v.maxRadiation)
		s.dose=v.radiation
		s.maxDose=v.maxRadiation
		s.bleeding=v.bleeding
		s.weight,s.maxWeight,s.hardWeight=v.weight,v.maxWeight,v.hardWeight
		s.liveSprint=v.sprinting
		s.crouched=v.crouching
		if v.dead and current()~="Death" then show("Death") end
	end
	local repairs:{[string]:number}={}
	local prices:{[string]:number}={}
	local bench:{[string]:{T.UpgradeOffer}}={}
	local function inventory(v:T.InventorySnapshot)
		s.bag={}
		s.capacity=v.gridSlots
		s.cash=v.money
		s.equipped=nil
		s.ammo=""
		s.loaded,s.magazine,s.reserve,s.gunCondition=nil,nil,0,nil
		s.feed,s.other=nil,nil
		s.glLoaded,s.glReserve,s.glName,s.glAmmo=0,0,"",nil
		s.artifactSlots=v.artifactSlots
		s.bolt,s.bolts,s.grenade,s.grenades=nil,0,nil,0
		for _,entry in v.items do
			local def=Items.get(entry.id)
			if not def then continue end
			local worn:string?=nil
			for slot,uid in v.equipment do if uid==entry.uid then worn=slot end end
			s.bag[entry.slot]={count=entry.count,repair=repairs[entry.uid],upgrades=bench[entry.uid],id=entry.id,uid=entry.uid,price=def.basePrice,sell=prices[entry.uid],kind=def.category,
				name=def.name..(if entry.count>1 then " ×"..entry.count else ""),note=def.description,title=def.name,
				condition=entry.condition,weight=def.weight*entry.count,rarity=def.rarity,facts=Facts.facts(def,entry.upgrades),
				slot=Items.equipSlotKind(def),worn=worn,usable=def.consumable~=nil or Items.equipSlotKind(def)~=nil}
			local throwable=def.throwable
			if throwable and throwable.kind=="Bolt" then
				s.bolt=entry.id
				s.bolts+=entry.count
			elseif throwable then
				s.grenade=s.grenade or entry.id
				if s.grenade==entry.id then s.grenades+=entry.count end
			end
			if worn and worn==v.activeWeapon and def.weapon then
				s.equipped=entry.slot
				s.weapon=entry.id
				s.fitted=entry.mods or {}
				s.recoil=Upgrades.recoil(entry.upgrades)*(def.weapon.recoil or 1)
				for _,id in s.fitted do
					local mod=Items.get(id)
					if mod and mod.mod then
						if mod.mod.recoil then s.recoil*=mod.mod.recoil end
						if mod.mod.underbarrel then
							s.glName=mod.name
							s.glAmmo=mod.mod.underbarrel.ammo
							s.glLoaded=entry.glLoaded or 0
							for _,other in v.items do
								if other.id==mod.mod.underbarrel.ammo then s.glReserve+=other.count end
							end
						end
					end
				end
				if s.glAmmo==nil then s.glMode=false end
				s.rpm=def.weapon.rpm
				s.melee=def.weapon.kind=="Melee"
				s.automatic=def.weapon.automatic
				s.ammo=def.name
				s.gunCondition=entry.condition
				if def.weapon.tough and entry.condition then s.gunCondition=math.max(entry.condition,.01) end -- стреляет и разбитым
				local size=def.weapon.magazine
				if size then
					for _,id in s.fitted do
						local mod=Items.get(id)
						if mod and mod.mod and mod.mod.magazine then size+=mod.mod.magazine end
					end
					s.loaded,s.magazine=entry.loaded or 0,size
					local kinds:{Data.Round}={}
					local takes:{string}=def.weapon.ammoTypes or {}
					for _,id in takes do
						local have,round=0,Items.get(id)
						for _,other in v.items do if other.id==id then have+=other.count end end
						s.reserve+=have
						if round and round.ammo then table.insert(kinds,{id=id,name=round.name,tag=round.ammo.tag or "обычн.",count=have}) end
					end
					if #kinds>1 then
						-- пустой магазин наберёт прежний вид, а если он кончился, первый, что есть
						local feed=kinds[1]
						for _,kind in kinds do if kind.id==entry.loadedAmmo then feed=kind end end
						if s.loaded==0 and feed.count==0 then
							for _,kind in kinds do if kind.count>0 then feed=kind; break end end
						end
						s.feed=feed
						for _,kind in kinds do if kind~=feed and kind.count>0 then s.other=kind; break end end
					end
				end
			end
		end
		-- What can be put on or taken off each gun, so the panel needs no item database.
		for _,entry in v.items do
			local def=Items.get(entry.id)
			local it=s.bag[entry.slot]
			if not def or not it or not def.weapon or def.weapon.kind~="Firearm" then continue end
			local mods:{Data.ModAction}={}
			local fitted:{[string]:string}=entry.mods or {}
			for slot,id in fitted do
				local mod=Items.get(id)
				table.insert(mods,{label="Снять: "..(if mod then mod.name else id),slot=slot})
			end
			for _,other in v.items do
				local mod=Items.get(other.id)
				if mod and mod.mod and not fitted[mod.mod.slot] and Items.fits(entry.id,other.id) then
					table.insert(mods,{label="Поставить: "..mod.name,from=other.slot})
				end
			end
			table.sort(mods,function(a,b) return a.label<b.label end)
			it.mods=mods
			-- магазин: сколько в нём и чем из рюкзака его можно набить
			it.loaded=entry.loaded or 0
			local size=def.weapon.magazine or 0
			for _,id in fitted do
				local mod=Items.get(id)
				if mod and mod.mod and mod.mod.magazine then size+=mod.mod.magazine end
			end
			local feeds:{Data.Feed}={}
			local takes:{string}=def.weapon.ammoTypes or {}
			for _,ammo in takes do
				local have=0
				for _,other in v.items do if other.id==ammo then have+=other.count end end
				local round=Items.get(ammo)
				local swap=(entry.loaded or 0)>0 and entry.loadedAmmo~=ammo
				local need=if swap then size else size-(entry.loaded or 0)
				if round and have>0 and need>0 then
					table.insert(feeds,{label="Зарядить: "..round.name.." ×"..math.min(have,need),ammo=ammo})
				end
			end
			it.feeds=feeds
		end
		if current()=="Bag" or current()=="Trade" or current()=="Loot" then refresh() end
	end
	-- торговец в кресле отвечает жестом (DeskPose)
	local function gesture(traderId:string,act:string)
		for _,model in game:GetService("CollectionService"):GetTagged("Zone_Trader") do
			if model:GetAttribute("TraderId")==traderId and model:GetAttribute("Gait")=="Sit" then model:SetAttribute("DeskAct",act) end
		end
	end
	local player=game:GetService("Players").LocalPlayer
	local quiet=0 -- загрузка сохранения с концовкой не показывает её заново
	local function ending(id:string?)
		if not id or id=="" or id==s.ending then return end
		s.ending=id
		if os.clock()<quiet then return end
		if s.online and current()~="Death" and current()~="Main" and current()~="Loading" and current()~="Epilogue" then show("Ending") end
	end
	player:GetAttributeChangedSignal("ZoneEnding"):Connect(function()
		ending(player:GetAttribute("ZoneEnding"))
	end)
	local questTitles:{[string]:string}={}
	-- Первая несделанная цель строкой: «Убить грызунов 1/3».
	local function goal(q:T.QuestView):string
		for _,step in q.objectives do
			if not step.done then return step.text..(if step.required>1 then " "..step.current.."/"..step.required else "") end
		end
		return ""
	end
	local function quests(v:T.QuestSnapshot)
		-- во время последней сцены журнал ещё прежний: её текст не стираем
		if v.ending then s.endingText=v.endingText elseif current()~="Epilogue" then s.ending=nil; s.endingText=nil end
		ending(v.ending or player:GetAttribute("ZoneEnding"))
		s.signal=v.signal
		s.quests={}
		s.leads=v.leads or {}
		s.sideQuests={}
		s.finished=#v.completed
		for _,q in v.active do
			questTitles[q.id]=q.title
			if not q.story then table.insert(s.sideQuests,{id=q.id,title=q.title}) end
			table.insert(s.quests,{id=q.id,title=q.title,text=q.description,story=q.story,ready=q.ready,giver=q.giverName,reward=Reward.text(q.rewards),steps=q.objectives,back=q.back})
		end
		table.sort(s.quests,function(a,b) return if a.story~=b.story then a.story else a.title<b.title end)
		if current()=="PDA" then refresh() end
	end
	local function reputation(v:T.ReputationSnapshot)
		s.factions={}
		for id,r in v do
			local def=Factions.get(id)
			local own=id=="Karma" -- не группировка, а то, что о вас говорят все
			table.insert(s.factions,{id=id,mood=r.name,name=if own then "Общая репутация" elseif def then def.name else id,note=if own then "Растёт, когда вы помогаете людям. Падает, если убиваете тех, кто на вас не нападал." elseif def then def.description else "",value=r.value,attitude=r.attitude :: string,color=if def then def.color else Color3.new(1,1,1)})
		end
		table.sort(s.factions,function(a,b) return if (a.id=="Karma")~=(b.id=="Karma") then a.id=="Karma" else a.value>b.value end)
		if current()=="PDA" then refresh() end
	end
	local function war(v:T.WarSnapshot)
		s.points={}
		s.sides=v.sides
		for _,p in v.points do
			local owner,taker=Factions.get(p.owner),if p.taker then Factions.get(p.taker) else nil
			table.insert(s.points,{name=p.name,at=Vector3.new(p.x,0,p.z),owner=p.owner,color=if owner then owner.color else Color3.new(1,1,1),taker=if taker then taker.name else nil})
		end
		if current()=="PDA" then refresh() end
	end
	local function ladder(v:T.LadderSnapshot)
		s.ladder=v
		if current()=="PDA" then refresh() end
	end
	local function zone(v:T.ZoneSnapshot)
		s.events,s.news=v.events,v.news
		if current()=="PDA" then refresh() end
	end
	local function stashes(list:T.StashSnapshot)
		s.stashes=list
		if current()=="PDA" then refresh() end
	end
	local steps:{[string]:string}={}
	local function offers(list:{T.QuestView},turns:{string},active:{T.QuestView})
		s.offers={}
		s.tasks={}
		for _,id in turns do table.insert(s.offers,{id=id,title=questTitles[id] or id,turn=true,reward=""}) end
		for _,q in list do
			questTitles[q.id]=q.title
			steps[q.id]=goal(q)
			table.insert(s.offers,{id=q.id,title=q.title,turn=false,reward=Reward.text(q.rewards),brief=q.brief})
		end
		for _,q in active do
			if q.brief then table.insert(s.tasks,{title=q.title,where=q.brief.where,step=goal(q)}) end
		end
	end
	local function trader(v:T.TraderView)
		if current()=="Ending" or current()=="Epilogue" or current()=="Death" then return end
		s.npc=v.name
		s.trader=v.traderId
		s.speaker=v.traderId
		s.attitude=v.attitude
		s.greeting=v.greeting
		s.choices=v.choices
		s.shop={}
		prices=v.sellPrices
		repairs=v.repairPrices
		bench=v.upgrades
		for _,it in s.bag do
			it.sell=prices[it.uid or ""]
			it.repair=repairs[it.uid or ""]
			it.upgrades=bench[it.uid or ""]
		end
		for _,offer in v.stock do
			local def=Items.get(offer.id)
			if def and offer.count>0 then
				table.insert(s.shop,{id=offer.id,name=def.name,price=offer.price,kind=def.category,note=def.description,title=def.name,
					count=offer.count,weight=def.weight,rarity=def.rarity,facts=Facts.facts(def)} :: Data.Item)
			end
		end
		offers(v.questOffers,v.questTurnIns,v.questActive or {})
		if current()=="Trade" or current()=="Talk" then refresh() else
			gesture(v.traderId,"shrug")
			show("Talk")
		end
	end
	local function loot(v:T.LootView)
		s.lootName=v.title
		s.lootEnds=v.endsAt
		s.lootNote=v.note==true
		s.lootDrag=v.drag==true
		s.lootCells=v.cells or 0
		s.loot={}
		for _,it in v.items do
			local def=Items.get(it.id)
			if def then
				table.insert(s.loot,{key=it.key,id=it.id,name=def.name,title=def.name,price=def.basePrice,kind=def.category,note=def.description,
					count=it.count,condition=it.condition,loaded=it.loaded,weight=def.weight*it.count,rarity=def.rarity,facts=Facts.facts(def,it.upgrades)} :: Data.Item)
			end
		end
	end
	local function dialog(v:T.DialogView)
		if current()=="Ending" or current()=="Epilogue" or current()=="Death" then return end
		s.npc=v.name
		s.trader=""
		s.speaker=v.giverId
		s.attitude=""
		s.greeting=v.greeting
		s.choices=v.choices
		offers(v.questOffers,v.questTurnIns,v.questActive or {})
		if current()=="Talk" then refresh() else show("Talk") end
	end
	local function invoke(name:string,...:any):T.ActionResult
		local remote=Net.func(name)
		local args=table.pack(...)
		local response:T.ActionResult?=nil
		local finished=false
		local worker=task.spawn(function()
			local ok,result=pcall(remote.InvokeServer,remote,table.unpack(args,1,args.n))
			if ok and type(result)=="table" then response=result :: T.ActionResult end
			finished=true
		end)
		local deadline=os.clock()+10
		while not finished and os.clock()<deadline do task.wait(.05) end
		if not finished then task.cancel(worker) end
		return response or {ok=false,message="Нет ответа. Проверьте состояние перед повтором."}
	end
	local F=Net.Functions
	local QUICK=6 -- номер ячейки быстрого сохранения в меню
	local function perform(action:string,i:number,j:number?):T.ActionResult
		local it=s.bag[i]
		if action=="save" then return invoke(F.SaveGame,if i==QUICK then "quick" else "manual"..i)
		elseif action=="loadgame" then
			quiet=os.clock()+15
			local response=invoke(F.LoadGame,if i==0 then "auto" elseif i==QUICK then "quick" elseif i==QUICK+1 then "finale" else "manual"..i)
			quiet=os.clock()+3
			return response
		elseif action=="belt" and it and it.uid and j then return invoke(F.EquipItem,it.uid,"Artifact"..j)
		elseif action=="quick" and it and it.uid then return invoke(F.UseItem,it.uid)
		elseif action=="newgame" or action=="difficulty" then
			local tier=Difficulty.TIERS[i]
			return invoke(if action=="newgame" then F.NewGame else F.SetDifficulty,if tier then tier.id else nil)
		elseif action=="abandon" and s.sideQuests[i] then
			return invoke(F.AbandonQuest,s.sideQuests[i].id)
		elseif action=="repair" and it and it.uid and it.repair then
			return invoke(F.Repair,s.trader,it.uid)
		elseif action=="upgrade" and it and it.uid and it.upgrades and j and it.upgrades[j] then
			return invoke(F.Upgrade,s.trader,it.uid,it.upgrades[j].id)
		elseif action=="drop" and it and it.uid then
			return invoke(F.DropItem,it.uid,1)
		elseif action=="dropall" and it and it.uid then
			return invoke(F.DropItem,it.uid) -- без числа сервер берёт всю стопку
		elseif action=="take" or action=="takeall" or action=="put" or action=="rounds" or action=="note" then
			local found=s.loot[i]
			local response:T.ActionResult
			if action=="takeall" then response=invoke(F.LootTakeAll)
			elseif action=="note" then response=invoke(F.LootRead)
			elseif action=="rounds" and found and found.id then response=invoke(F.LootUnload,found.key,found.id)
			elseif action=="take" and found and found.id then response=invoke(F.LootTake,found.key,found.id,j)
			elseif action=="put" and it and it.uid then response=invoke(F.LootPut,it.uid,j)
			else return {ok=false,message="Обновите список"} end
			if response.ok and response.data then loot(response.data :: T.LootView) end
			if response.ok and action~="note" then effects.loot("take") end
			return response
		elseif action=="drag" or action=="letgo" then return invoke(F.DragBody,action=="drag")
		elseif action=="unload" and it and it.uid then
			return invoke(F.UnloadWeapon,it.uid)
		elseif action=="load" and it and it.uid and it.feeds and j and it.feeds[j] then
			return invoke(F.LoadWeapon,it.uid,it.feeds[j].ammo)
		elseif (action=="attach" or action=="detach") and it and it.uid and it.mods and j then
			local change=it.mods[j]
			local part=if change and change.from then s.bag[change.from] else nil
			if part and part.uid then return invoke(F.AttachMod,it.uid,part.uid)
			elseif change and change.slot then return invoke(F.DetachMod,it.uid,change.slot) end
		elseif action=="split" and it and it.uid and j and j>0 and j<(it.count or 1) then
			return invoke(F.SplitStack,it.uid,j)
		elseif action=="say" and s.choices[i] then
			local response=invoke(F.DialogChoose,s.speaker,s.choices[i].index)
			if response.ok and response.data then
				s.greeting=response.data.text
				s.choices=response.data.choices
				return {ok=true,message=""}
			end
			return response
		elseif action=="quest" and s.offers[i] then
			local q=s.offers[i]
			local response=invoke(if q.turn then F.TurnInQuest else F.AcceptQuest,q.id)
			if response.ok then
				local said:T.QuestOutcome=response.data or {}
				s.outcome={turn=q.turn,title=q.title,step=steps[q.id] or "",text=said.text,reward=said.reward,after=said.after}
				if not q.turn then s.track=q.id end -- за новым заданием карта следит сама
			end
			return response
		elseif action=="buy" and s.shop[i] then
			local bought=invoke(F.Buy,s.trader,s.shop[i].id,j or 1)
			gesture(s.trader,if bought.ok then "rub" else "tap") -- не хватило денег: стучит пальцем по столу
			return bought
		elseif (action=="sell" or action=="move" or action=="use") and it and it.uid then
			if action=="move" then return invoke(F.MoveItem,it.uid,j)
			elseif action=="sell" then return invoke(F.Sell,s.trader,it.uid,j or 1)
			elseif it.worn then return invoke(F.UnequipItem,it.worn)
			elseif it.slot then return invoke(F.EquipItem,it.uid)
			else return invoke(F.UseItem,it.uid) end
		end
		return {ok=false,message="Обновите список"}
	end
	local E=Net.ServerEvents
	local function notify(text:string,seconds:number)
		s.message=text
		s.hold=seconds
		if current()~="" then refresh() end
		task.delay(seconds,function()
			if s.message~=text then return end
			s.message=""
			if current()~="" then refresh() end
		end)
	end
	local function world(v:T.WorldEventSnapshot)
		if v.kind=="Emission" then
			s.eventPhase,s.emissionEnds=v.phase,v.endsAt
		end
		if current()=="PDA" then refresh() end
	end
	Net.event(E.WorldEvent).OnClientEvent:Connect(function(v:T.WorldEventSnapshot)
		world(v)
		if v.message then notify(v.message,5) end
	end)
	Net.event(E.HitConfirm).OnClientEvent:Connect(function(_id:number,hits:{T.HitInfo})
		if #hits>0 then notify("Попадание",.55) end
	end)
	Net.event(E.DamageTaken).OnClientEvent:Connect(function(amount:number,kind:T.DamageType,source:Vector3?)
		if amount>0 then effects.hurt(amount,kind,source) end
	end)
	Net.event(E.ShotFired).OnClientEvent:Connect(function(_shooter:Instance?,origin:Vector3,endpoints:{Vector3},weapon:string)
		effects.shot(origin,endpoints,weapon)
	end)
	Net.event(E.Explosion).OnClientEvent:Connect(effects.boom)
	Net.event(E.Sleep).OnClientEvent:Connect(effects.sleep)
	Net.event(E.Slam).OnClientEvent:Connect(effects.slam)
	Net.event(E.GrenadeOut).OnClientEvent:Connect(effects.grenade)
	Net.event(E.NpcHit).OnClientEvent:Connect(effects.wound)
	Net.event(E.AnomalyImpulse).OnClientEvent:Connect(effects.push)
	Net.event(E.ItemUsed).OnClientEvent:Connect(function(id:string,duration:number)
		s.useTime=duration
		s.useEnds=os.clock()+duration
		s.using=if duration>0 then {id=id,time=duration} else nil
		if current()=="Bag" then show("") end
		local def=Items.get(id)
		if def then notify(if duration>0 then def.name else def.name..": прервано",math.max(duration,1.5)) end
	end)
	Net.event(E.StateSync).OnClientEvent:Connect(state)
	Net.event(E.InventorySync).OnClientEvent:Connect(inventory)
	Net.event(E.QuestSync).OnClientEvent:Connect(quests)
	Net.event(E.ReputationSync).OnClientEvent:Connect(reputation)
	Net.event(E.WarSync).OnClientEvent:Connect(war)
	Net.event(E.LadderSync).OnClientEvent:Connect(ladder)
	Net.event(E.ZoneSync).OnClientEvent:Connect(zone)
	Net.event(E.StashSync).OnClientEvent:Connect(stashes)
	Net.event(E.Overheard).OnClientEvent:Connect(effects.overheard)
	Net.event(E.TraderOpen).OnClientEvent:Connect(trader)
	Net.event(E.DialogOpen).OnClientEvent:Connect(dialog)
	Net.event(E.Phrase).OnClientEvent:Connect(effects.phrase)
	Net.event(E.LootOpen).OnClientEvent:Connect(function(v:T.LootView)
		if current()~="" then return end -- пока шёл ответ, открыли другое окно
		loot(v)
		show("Loot")
	end)
	Net.event(E.InteractionClosed).OnClientEvent:Connect(function()
		if current()=="Talk" or current()=="Trade" or current()=="Loot" then show("") end
	end)
	Net.event(E.FinaleStep).OnClientEvent:Connect(effects.finale)
	Net.event(E.Passage).OnClientEvent:Connect(effects.passage)
	Net.event(E.EndingScene).OnClientEvent:Connect(function(v:{id:string,title:string,text:string})
		s.ending,s.endingText=v.id,v.text
		show("Epilogue")
	end)
	Net.event(E.Death).OnClientEvent:Connect(function(info:T.DeathInfo)
		s.respawnAt=info.respawnAt
		s.stash=info.stashPosition
		s.useEnds=0
		s.using=nil
		effects.death() -- здесь, а не у экрана: его могут открыть раньше Humanoid.Died или StateSync
		show("Death")
	end)
	Net.event(E.Respawned).OnClientEvent:Connect(function()
		s.respawnAt=0
		s.stash=nil
		if current()=="Death" then show("") end
	end)
	Net.event(E.ReloadState).OnClientEvent:Connect(function(active:boolean,duration:number) reload(if active then duration else 0) end)
	Net.event(E.Notify).OnClientEvent:Connect(function(n:T.Notification)
		if n.kind=="Quest" and n.text:find("Концовка «",1,true)==1 then
			s.endingText=n.text:gsub("^Концовка «.-»%.%s*","")
			ending(player:GetAttribute("ZoneEnding"))
			if current()=="Ending" then refresh() end
			return
		end
		if n.kind=="Radio" then effects.radio() end
		-- строка висит, пока её не договорят
		notify(n.text,math.max(n.duration or 4,effects.say(n.text)+1))
	end)
	local attempt=0
	while not s.online do
		attempt+=1
		local result=invoke(F.RequestFullSync)
		if result.ok then
			local full:T.FullSync=result.data :: T.FullSync
			if full.contractVersion~=Config.ContractVersion then s.message="Версия клиента устарела"; refresh(); return end
			world(full.worldEvent)
			state(full.state)
			inventory(full.inventory)
			effects.prefs(full.prefs)
			quests(full.quests)
			reputation(full.reputation)
			war(full.war)
			ladder(full.ladder)
			zone(full.zone)
			stashes(full.stashes)
			s.online=true
			s.message=""
			s.send=function(name:string,...:any)
				local allowed:{[string]:string}=Net.ClientEvents
				if allowed[name] then Net.event(allowed[name]):FireServer(...) end
			end
			s.invoke=function(action:string,i:number,j:number?):string
				if busy then return "Ожидание ответа…" end
				busy=true
				local response=perform(action,i,j)
				busy=false
				return response.message or (if response.ok then "Готово" else response.err or "Отказано")
			end
			refresh()
			return
		end
		s.message="Нет ответа сервера. Повторное подключение…"
		refresh()
		task.wait(math.min(attempt*2,15))
	end
end
return {connect=connect}
