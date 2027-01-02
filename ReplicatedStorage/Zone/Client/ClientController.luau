--!strict
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local Starter=game:GetService("StarterGui")
local player=Players.LocalPlayer
local Items=require(script.Parent.Parent.Shared.Items)
local Rounds=require(script.Parent.Rounds)
local Recoil=require(script.Parent.Recoil)
local Data=require(script.Parent.MockData)
local Weapon=require(script.Parent.WeaponController)
local ItemHands=require(script.Parent.ItemHands)
local Feedback=require(script.Parent.FeedbackController)
local Scope=require(script.Parent.ScopeController)
local Shells=require(script.Parent.ShellController)
local Interact=require(script.Parent.InteractionController)
local Hud=require(script.Parent.HudController)
local Panel=require(script.Parent.PanelController)
local Cinema=require(script.Parent.CinemaController)
local Passage=require(script.Parent.PassageController)
local Music=require(script.Parent.MusicController)
local Actors=require(script.Parent.ActorAnimator)
local Grass=require(script.Parent.GrassController)
local Light=require(script.Parent.LightController)
local Rain=require(script.Parent.RainController)
local Mist=require(script.Parent.MistController)
local Anomalies=require(script.Parent.AnomalyController)
local Monolith=require(script.Parent.MonolithController)
local Voice=require(script.Parent.VoiceController)
local Phrases=require(script.Parent.PhraseController)
local Nades=require(script.Parent.GrenadeAlert)
local Beast=require(script.Parent.BeastController)
local Lamp=require(script.Parent.LampController)
local Steps=require(script.Parent.StepController)
local Fans=require(script.Parent.FanController)
local Wrecks=require(script.Parent.WreckController)
local Poltergeist=require(script.Parent.PoltergeistController)
local NightVision=require(script.Parent.NightVision)
local Finale=require(script.Parent.FinaleController)
local Fx=require(script.Parent.Fx)
local Keys=require(script.Parent.Keys)
local Mixer=require(script.Parent.Mixer)
local Prefs=require(script.Parent.Parent.Shared.Prefs)
local Collection=game:GetService("CollectionService")
local function start(screen:ScreenGui)
	screen.ResetOnSpawn=false
	screen.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
	screen.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
	screen.ClipToDeviceSafeArea=false -- затемнение должно закрывать и вырез экрана
	screen.DisplayOrder=30
	screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling -- иначе CanvasGroup мини-карты не обрезает карту
	local root=Instance.new("Frame")
	root.Size=UDim2.fromScale(1,1)
	root.Name="Terminal"
	root.BackgroundTransparency=1
	root.Parent=screen
	local zone=script.Parent.Parent
	local actors=Actors.start()
	task.spawn(function()
		local assets=zone:WaitForChild("WorldAssets",30)
		if assets then Grass.start(assets) end
	end)
	task.spawn(Light.start,zone)
	task.spawn(Rain.start,zone)
	task.spawn(Mist.start,zone)
	-- Preview is opt-in. A slow server must never open the demo inventory.
	local s=Data.new(Run:IsStudio() and script:GetAttribute("Preview")==true)
	Mixer.start()
	-- Личные настройки: применяются сразу, на сервер уходят после паузы, одним пакетом.
	local function tune()
		UIS.MouseDeltaSensitivity=s.sens
		Mixer.set("sound",if s.options.sound then s.soundVolume^1.5 else 0)
	end
	local storing=0
	s.store=function()
		tune()
		storing+=1
		local mine=storing
		task.delay(.7,function()
			if mine~=storing or not s.online then return end
			s.send("SavePrefs",{sound=s.options.sound,music=s.options.music,bob=s.options.bob,fx=s.options.fx,stealth=s.options.stealth,fov=s.fov,sens=s.sens,
				musicVolume=s.musicVolume,soundVolume=s.soundVolume,keys=Keys.map})
		end)
	end
	local hud=Hud.new(root,s)
	local phrases=Phrases.new(root)
	local nades=Nades.new(hud.root)
	local cinema=Cinema.new(root,s.options)
	local passage=Passage.new(root,s.options)
	local music=Music.new()
	local feedback=Feedback.new()
	local scope=Scope.new()
	Shells.start()
	local meal=ItemHands.new(function(name:string) if s.options.sound then feedback.handle(name) end end)
	local serving:{id:string,time:number}?=nil -- чем руки заняты сейчас
	local gun=Weapon.new(function(name:string,id:string?) if s.options.sound then feedback.handle(name,id) end end)
	Anomalies.start(s.options)
	Monolith.start()
	local voice=Voice.new(s.options)
	local beasts=Beast.new(s.options)
	local interaction=Interact.new(function(kind:string) if s.options.sound then feedback.loot(kind) end end)
	local lamp=Lamp.new()
	local goggles=NightVision.new()
	local steps=Steps.start()
	Fans.start(s.options)
	Wrecks.start()
	Poltergeist.start(s.options)
	local finale=Finale.start(root,s.options)
	Fx.touch(screen.Parent::Instance)
	local humanoid:Humanoid?=nil
	local menu=true
	local entered=false
	local crouch=false
	local held:{[string]:boolean}={}
	local sprint=false
	local jumpUntil=0
	-- Руки заняты телом: клавиша действия его отпускает, остальные подсказки молчат.
	local function dragging():boolean return player:GetAttribute("ZoneDragging")==true end
	player:GetAttributeChangedSignal("ZoneDragging"):Connect(function()
		game:GetService("ProximityPromptService").Enabled=not menu and not dragging()
	end)
	local function reset()
		jumpUntil=0
		table.clear(held)
		interaction.release()
		if sprint then s.send("SetSprint",false) end
		sprint=false
	end
	local function click() if s.options.sound then feedback.click() end end
	-- Единственный источник свободного курсора. Modal на кнопках страниц срабатывал и после
	-- закрытия меню (Roblox смотрит на Visible самой кнопки, а не родителя), и мышь переставала
	-- вращать камеру в игре.
	local unlock=Instance.new("TextButton")
	unlock.Name="CursorUnlock"
	unlock.Text=""
	unlock.BackgroundTransparency=1
	unlock.Size=UDim2.fromOffset(0,0)
	unlock.Selectable=false
	unlock.Modal=true
	unlock.Visible=true
	unlock.Parent=screen
	local open:(string)->()=function(_:string) end
	-- Раскрытая мини-карта: курсор свободен, оружие молчит, ходить можно.
	local pointing=false
	local function point(on:boolean)
		if on and (menu or not s.online) then return end
		pointing=on
		hud.point(on)
		if on then reset() end
		if menu then return end
		unlock.Visible=on
		UIS.MouseIconEnabled=on
	end
	-- Pages opened from the title keep its camera flight behind them.
	local nested:{[string]:boolean}={Settings=true,Save=true,Controls=true,NewGame=true}
	local panels=Panel.new(root,s,click,voice,function(page:string)
		if page=="Loading" then task.defer(cinema.prepare)
		elseif page=="Main" then cinema.title()
		elseif page=="Intro" then
			cinema.intro(function()
				s.send("IntroDone")
				open("")
			end)
		elseif page=="Epilogue" then
			cinema.epilogue(s.ending or "refusal",function()
				s.send("EndingDone")
				open("Ending")
			end)
		elseif not nested[page] then cinema.stop() end
		if page~="Passage" then passage.stop() end
		if page=="Talk" or page=="Trade" then phrases.hide() end -- чужой разговор не закрывает ответы
		menu=page~=""
		if menu then point(false) end
		unlock.Visible=menu
		if not menu then entered=true end
		reset()
		hud.root.Visible=not menu
		player.CameraMode=if menu then Enum.CameraMode.Classic else Enum.CameraMode.LockFirstPerson
		UIS.MouseIconEnabled=menu and (page~="Passage" or passage.cursor())
		if menu then UIS.MouseBehavior=Enum.MouseBehavior.Default end
		game:GetService("ProximityPromptService").Enabled=not menu and not dragging()
		-- Окно чата, даже погасшее, забирает клики левого верхнего угла: кнопки меню под ним не нажимаются.
		Starter:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,not menu)
	end)
	open=panels.show
	hud.events(function() if not menu then click(); point(not pointing) end end,function(id:string) click(); panels.journal(id,false) end)
	panels.show(if s.preview then "Main" else "Loading")
	Starter:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)
	Starter:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false)
	Starter:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
	-- Roblox does not hide a character that spawned while the title or the opening scene held the
	-- camera, so in first person the own body is hidden here.
	local body:{BasePart}={}
	local hidden=false
	local function hideBody(hide:boolean)
		if not hide and not hidden then return end
		hidden=hide
		local value=if hide then 1 else 0
		for _,part in body do
			if part.LocalTransparencyModifier~=value then part.LocalTransparencyModifier=value end
		end
	end
	local function track(model:Model)
		table.clear(body)
		local function add(child:Instance) if child:IsA("BasePart") then table.insert(body,child) end end
		for _,child in model:GetDescendants() do add(child) end
		model.DescendantAdded:Connect(function(child) if player.Character==model then add(child) end end)
	end
	local function character(model:Model)
		track(model)
		local h=model:WaitForChild("Humanoid",12)
		if not h or not h:IsA("Humanoid") or player.Character~=model then return end
		humanoid=h
		crouch=false
		interaction.ignore(model)
		if panels.current()=="Death" and not s.online then panels.show(if entered then "" else "Main") end
		h.Died:Once(function()
			if humanoid==h then panels.show("Death") end
		end)
	end
	player.CharacterAdded:Connect(character)
	player.CharacterRemoving:Connect(function() humanoid=nil; reset() end)
	if player.Character then task.spawn(character,player.Character) end
	local function reload(duration:number)
		gun.reload(duration,s.magazine~=nil and (s.loaded or 0)==0)
	end
	local effects={
		hurt=function(amount:number,kind:string,source:Vector3?)
			hud.hurt(source)
			if s.options.fx and not menu then feedback.hit(amount) end
			if s.options.sound then feedback.pain(amount,kind) end
		end,
		shot=function(origin:Vector3,endpoints:{Vector3},weapon:string)
			actors.shot(origin)
			feedback.shot(origin,endpoints,weapon,s.options.fx)
		end,
		loot=function(kind:string) if s.options.sound then feedback.loot(kind) end end,
		death=function() if s.options.sound then feedback.death() end end,
		prefs=function(raw:any)
			local p=Prefs.sanitize(raw)
			s.options.sound,s.options.music,s.options.bob,s.options.fx=p.sound,p.music,p.bob,p.fx
			s.options.stealth=p.stealth
			s.fov,s.sens,s.musicVolume,s.soundVolume=p.fov,p.sens,p.musicVolume,p.soundVolume
			Keys.apply(p.keys)
			tune()
		end,
		radio=feedback.radio,
		say=voice.radio,
		boom=feedback.boom,
		slam=feedback.slam,
		grenade=function(model:Model?)
			nades.shout(model)
			local cam=workspace.CurrentCamera
			if model and cam and s.options.sound and (model:GetPivot().Position-cam.CFrame.Position).Magnitude<90 then
				feedback.handle("dry")
				task.delay(.22,feedback.handle,"click")
			end
		end,
		sleep=function(duration:number,hours:number) panels.show(""); hud.sleep(duration,hours) end,
		finale=finale,
		passage=function(view:any)
			local page=panels.current()
			if page=="Death" or page=="Main" or page=="Loading" or cinema.mode()~="" then s.send("PassageDone"); return end
			passage.play(view,function()
				s.send("PassageDone")
				panels.show("")
			end)
			panels.show("Passage")
		end,
		phrase=function(who:Instance?,text:string) -- тела на клиенте может уже не быть
			if who then phrases.show(Phrases.name(who),text,math.max(voice.phrase(who,text),Phrases.seconds(text))) end
		end,
		overheard=function(who:Instance?,text:string,seconds:number)
			if who and panels.current()=="" and phrases.overhear(Phrases.name(who),text,seconds) then voice.overheard(who,text) end
		end,
		wound=function(model:Model?,position:Vector3,direction:Vector3,headshot:boolean,killed:boolean)
			if model then
				actors.hit(model,position,direction,headshot)
				voice.hit(model,killed)
				beasts.hit(model,killed)
			end
			if s.options.fx then feedback.wound(position,direction,headshot) end
		end,
		push=function(impulse:Vector3)
			local h=humanoid
			local body=h and h.RootPart
			if not h or not body or h.Health<=0 then return end
			-- On the ground the humanoid cancels outside velocity, so it has to be airborne first.
			h:ChangeState(Enum.HumanoidStateType.Freefall)
			body:ApplyImpulse(impulse)
		end,
	}
	if not s.preview then
		task.spawn(function()
			local folder=zone:FindFirstChild("Remotes")
			local shared=zone:FindFirstChild("Shared")
			while not (folder and folder:GetAttribute("Ready") and shared and shared:FindFirstChild("Remotes")
				and shared:FindFirstChild("Types") and shared:FindFirstChild("Config") and shared:FindFirstChild("Items")) do
				task.wait(1)
				folder=zone:FindFirstChild("Remotes")
				shared=zone:FindFirstChild("Shared")
			end
			require(script.Parent.NetworkController).connect(s,panels.draw,panels.show,panels.current,reload,effects)
		end)
	end
	local shot=0
	local lastShot=0
	local nextMeleeAt=0
	local kickback=Recoil.new()
	local aim=0
	local calmUntil=0 -- нажата перезарядка, сервер ещё не ответил
	local ads=false
	-- Часть врага под прицелом. Сервер её проверяет (AIService.aimed). Допуск невелик, но без него
	-- в бегущую крысу почти не попасть.
	local living=RaycastParams.new()
	living.FilterType=Enum.RaycastFilterType.Include
	local function aimed(cam:Camera):BasePart?
		local from,look=cam.CFrame.Position,cam.CFrame.LookVector
		local wall=workspace:Raycast(from,look*600,interaction.params)
		living.FilterDescendantsInstances=Collection:GetTagged("Zone_Npc")
		local result=workspace:Raycast(from,look*600,living) or workspace:Spherecast(from,.4,look*600,living)
		if not result or not result.Instance:IsA("BasePart") then return nil end
		local part=result.Instance
		if wall and wall.Distance<result.Distance-.6 and not wall.Instance:IsDescendantOf(result.Instance.Parent) then return nil end
		local model=part:FindFirstAncestorOfClass("Model")
		while model and not model:HasTag("Zone_Npc") do model=model:FindFirstAncestorOfClass("Model") end
		local head=model and model:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local to=head.Position-from
			if (to-look*to:Dot(look)).Magnitude<=.5 then return head end
		end
		return part
	end
	local function say(info:string)
		s.message=info
		task.delay(3,function() if s.message==info then s.message="" end end)
	end
	-- Почему оружие сейчас не выстрелит. Сервер откажет и сам, но показывать выстрел нельзя.
	local rounds=Rounds.new()
	local function blocked():string?
		if s.melee or not s.magazine then return nil end
		if (s.gunCondition or 1)<=0 then return "Оружие сломано: нужен ремонт" end
		local char=player.Character
		if char and char:GetAttribute("ZoneJammed")==true then return "Оружие заклинило: перезарядите" end
		if rounds.left(tostring(s.equipped)..s.weapon,s.loaded or 0,os.clock())>0 then
			-- снаряд гранатомёта не взводится ближе восьми studs, сервер такой выстрел не примет
			local cam=workspace.CurrentCamera
			local def=Items.get(s.weapon)
			if cam and def and def.weapon and def.weapon.launch then
				local params=RaycastParams.new()
				params.FilterDescendantsInstances={char,cam}
				params.RespectCanCollide=true
				if workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*8,params) then return "Слишком близко: посечёт самого" end
			end
			return nil
		end
		return if s.reserve>0 then "Магазин пуст: перезарядите" else "Патроны кончились"
	end
	local dry=false -- осечка уже прозвучала, пока спуск зажат
	local function fire(heavy:boolean?)
		local cam=workspace.CurrentCamera
		local now=os.clock()
		if not cam or not s.equipped or gun.busy() or now<calmUntil then return end
		if s.melee then
			if now<nextMeleeAt then return end
			local baseCd=60/math.max(s.rpm,1)
			nextMeleeAt=now+(if heavy then baseCd*2 else baseCd)
			lastShot=now
			shot+=1
			gun.fire(s.options.fx,heavy)
			s.send("MeleeAttack",cam.CFrame.LookVector,heavy==true)
			return
		end
		if s.glMode and s.glAmmo then
			if now-lastShot<1 then return end
			if (s.gunCondition or 1)<=0 then
				if not dry then dry=true; if s.options.sound then feedback.handle("dry",s.weapon) end; say("Оружие сломано: нужен ремонт") end
				return
			end
			if s.glLoaded<=0 then
				if not dry then dry=true; if s.options.sound then feedback.handle("dry",s.weapon) end; say(if s.glReserve>0 then "Подствольник пуст: перезарядите" else "Нет гранат для подствольника") end
				return
			end
			local char=player.Character
			local params=RaycastParams.new()
			params.FilterDescendantsInstances={char,cam}
			params.RespectCanCollide=true
			if workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*8,params) then
				if not dry then dry=true; say("Слишком близко: посечёт самого") end
				return
			end
			lastShot=now
			s.glLoaded=0
			shot+=1
			gun.fire(s.options.fx)
			kickback.kick("launcher_rg6",aim,crouch,s.recoil)
			if s.options.sound then feedback.report("launcher_rg6",nil) end
			s.send("FireWeapon",shot,cam.CFrame.Position,cam.CFrame.LookVector,nil,ads,true)
			return
		end
		if now-lastShot<60/math.max(s.rpm,1) then return end
		local why=blocked()
		if why then
			if not dry then
				dry=true
				if s.options.sound then feedback.handle("dry",s.weapon) end
				say(why)
			end
			return
		end
		lastShot=now
		rounds.spend(lastShot)
		shot+=1
		local muffled=gun.fire(s.options.fx)
		kickback.kick(s.weapon,aim,crouch,s.recoil)
		if s.options.sound then feedback.report(s.weapon,muffled) end
		local muzzle=gun.streak()
		if muzzle and s.options.fx then feedback.streak(muzzle,cam.CFrame,player.Character) end
		feedback.spent(s.weapon,gun.breech,cam.CFrame,player.Character,s.options.fx)
		s.send("FireWeapon",shot,cam.CFrame.Position,cam.CFrame.LookVector,aimed(cam),ads)
	end
	-- Лекарства с клавиши: первое, что есть в рюкзаке из списка.
	local function quick(ids:{string},none:string)
		for _,id in ids do
			for k,it in s.bag do
				if it.id~=id then continue end
				task.spawn(function()
					local answer=Data.request(s,"quick",k)
					if answer~="Готово" then say(answer) end
				end)
				return
			end
		end
		say(none)
	end
	-- Прыжок из приседа: сначала встать.
	local function rise()
		if menu or Gui.MenuIsOpen or not s.online or not s.crouched or jumpUntil>0 then return end
		jumpUntil=os.clock()+.8
		s.send("SetCrouch",false)
	end
	-- Бинокль: пока он у глаз, оружие убрано. Колесо или правая кнопка меняют кратность, левая опускает.
	local glass=false
	local power=4
	local glassTurn=0 -- 0..1: бинокль поднят к глазам
	local glassNote,glassNoteAt="",0
	local function owns(id:string):boolean
		for _,it in s.bag do if it.id==id then return true end end
		return false
	end
	local function raise(on:boolean)
		if glass==on then return end
		glass=on
		if s.options.sound then feedback.handle("click") end
		if serving==nil then gun.stow(on) end
		if not on then tune() end
	end
	UIS.InputChanged:Connect(function(input:InputObject)
		if not glass or input.UserInputType~=Enum.UserInputType.MouseWheel then return end
		power=math.clamp(power+(if input.Position.Z>0 then 1 else -1),4,8)
	end)
	local meleeAt=0 -- второе быстрое нажатие на клавишу ножа убирает оружие
	local throwing=0
	-- Если в рюкзаке есть патроны другого вида, короткое нажатие перезаряжает прежними, а удержание меняет вид.
	local HOLD=.35
	local waiting:{}?=nil
	local function load(kind:string?)
		waiting=nil
		if kind or (s.reserve>0 and (s.loaded or 0)<(s.magazine or 0)) then calmUntil=os.clock()+.35 end
		s.send("Reload",false,kind)
	end
	local function press(name:string)
		if UIS:GetFocusedTextBox() or Gui.MenuIsOpen or panels.capturing() then return end
		if name=="Skip" then cinema.skip(); passage.skip(); return end
		if name=="QuickSave" or name=="QuickLoad" then
			local page=panels.current()
			local saving=name=="QuickSave"
			-- сохраниться можно только в игре, загрузиться и с экрана смерти
			if not s.online or cinema.mode()~="" or not (page=="" or (page=="Death" and not saving)) then return end
			click()
			task.spawn(function()
				local answer=Data.request(s,if saving then "save" else "loadgame",6)
				if not saving and answer=="Загружено" and panels.current()=="Death" then panels.show("") end
				say(answer)
			end)
			return
		end
		if name=="Pause" or name=="Bag" or name=="PDA" then
			if panels.current()=="Main" or panels.current()=="Intro" or panels.current()=="Epilogue" or panels.current()=="Passage" or panels.current()=="Death" or panels.current()=="Loading" then return end
			if menu then panels.close() else panels.show(name) end
			click()
			return
		end
		if menu then
			if name=="Crouch" and UIS.PreferredInput==Enum.PreferredInput.Gamepad then panels.close()
			elseif name=="Use" and panels.current()=="Loot" then click(); panels.takeAll() end
			return
		end
		if name=="Point" then click(); point(not pointing); return end
		if pointing and (name=="Fire" or name=="Aim") then return end -- щелчок достаётся карте
		held[name]=true
		if glass and name=="Aim" then power=if power>=8 then 4 else power+2; return end
		if glass and (name=="Fire" or name=="Reload" or name=="Primary" or name=="Secondary" or name=="Melee" or name=="Bolt" or name=="Grenade") then
			raise(false)
			if name=="Fire" then return end
		end
		if name=="Fire" and s.using then s.send("StopUse"); return end -- бросить лечение, вещь цела
		if name=="Crouch" then
			if s.preview then crouch=not crouch else s.send("SetCrouch",not s.crouched) end
		elseif name=="Lamp" then
			local char=player.Character
			local on=not (char and char:GetAttribute("ZoneLamp")==true)
			if s.options.sound then feedback.handle("click") end
			s.send("SetLamp",on)
		elseif name=="Glass" then
			if glass then raise(false)
			elseif not owns("tool_binoculars") then say("Бинокля нет")
			elseif not s.using then raise(true) end
		elseif name=="Nvg" then
			local char=player.Character
			local on=not (char and char:GetAttribute("ZoneNvg")==true)
			if on and not owns("tool_nvg") then say("Прибора ночного видения нет"); return end
			if s.options.sound then feedback.handle("click") end
			s.send("SetNvg",on)
		elseif name=="Fire" then dry=false; fire(false)
		elseif name=="Aim" and s.melee and s.equipped then fire(true)
		elseif name=="Underbarrel" and s.equipped and not s.melee then
			if s.glAmmo then
				s.glMode=not s.glMode
				if s.options.sound then feedback.handle("click") end
				say(if s.glMode then "Режим: подствольный гранатомёт" else "Режим: основной ствол")
			else
				say("Подствольный гранатомёт не установлен")
			end
		elseif name=="Reload" and s.equipped and not gun.busy() then
			if s.preview then reload(1.65)
			elseif s.glMode and s.glAmmo then
				if s.glLoaded<1 and s.glReserve>0 then calmUntil=os.clock()+.35 end
				s.send("Reload",true)
			elseif s.other then
				local mine={}
				local gunId=s.weapon
				waiting=mine
				task.delay(HOLD,function()
					local other=s.other
					if waiting~=mine or not held.Reload or menu or s.weapon~=gunId or not other then return end
					load(other.id)
					say("Заряжаю: "..other.name)
				end)
			else
				load()
			end
		elseif name=="Use" and workspace.CurrentCamera then
			if dragging() then
				click()
				task.spawn(Data.request,s,"letgo",0)
				return
			end
			local obj=interaction.target(workspace.CurrentCamera)
			if interaction.begin(obj) then return end
			if obj and interaction.label(obj)~="" then
				click()
				if s.preview and (obj:HasTag("Zone_Trader") or obj:HasTag("Zone_QuestGiver")) then
					s.npc=tostring(obj:GetAttribute("DisplayName") or obj.Name)
					panels.show("Talk")
				else
					local info=tostring(obj:GetAttribute("DisplayName") or obj.Name)
					s.message=info
					task.delay(3,function() if s.message==info then s.message="" end end)
				end
			end
		elseif name=="Bolt" or name=="Grenade" then
			local item=if name=="Bolt" then s.bolt else s.grenade
			if item and workspace.CurrentCamera then
				if gun.busy() then return end
				-- предмет уходит на сервер в тот момент, когда рука его выпускает
				throwing+=1
				local mine=throwing
				task.delay(gun.toss(name),function()
					if mine~=throwing then return end
					local cam=workspace.CurrentCamera
					if cam and humanoid and humanoid.Health>0 then s.send("ThrowItem",item,cam.CFrame.LookVector) end
				end)
			elseif s.online then
				local none=if name=="Bolt" then "Болтов нет" else "Гранат нет"
				s.message=none
				task.delay(2,function() if s.message==none then s.message="" end end)
			end
		elseif name=="Bandage" then quick({"med_bandage"},"Бинтов нет")
		elseif name=="Medkit" then quick({"med_kit","med_kit_army"},"Аптечек нет")
		elseif name=="Energy" then quick({"drink_energy"},"Энергетиков нет")
		elseif name=="Melee" then
			s.glMode=false
			local again=os.clock()-meleeAt<.5
			meleeAt=if again then 0 else os.clock()
			s.send("SwitchWeapon",if again then nil else name)
		elseif name=="Primary" or name=="Secondary" then s.glMode=false; s.send("SwitchWeapon",name)
		elseif name=="Jump" and Keys.map.Jump~="Space" then rise()
		end
	end
	local context=Instance.new("InputContext")
	context.Name="ZoneInput"
	context.Enabled=true
	context.Parent=screen
	local K=Enum.KeyCode
	-- Кнопки геймпада; клавиши клавиатуры берутся из раскладки игрока.
	local pads:{[string]:Enum.KeyCode}={Bag=K.ButtonY,PDA=K.DPadUp,Pause=K.ButtonSelect,Use=K.DPadDown,Run=K.ButtonL3,Crouch=K.ButtonB,Left=K.ButtonL1,Right=K.ButtonR1,
		Aim=K.ButtonL2,Fire=K.ButtonR2,Reload=K.ButtonX,Primary=K.DPadLeft,Secondary=K.DPadRight,Melee=K.ButtonR3,Skip=K.ButtonA}
	local names={"Skip"}
	for _,a in Prefs.ACTIONS do table.insert(names,a.id) end
	local W=require(script.Parent.Widgets)
	local pad=W.frame(hud.root,"Touch",UDim2.new(),UDim2.fromScale(1,1),W.ink)
	pad.BackgroundTransparency=1
	local function adapt()
		pad.Visible=UIS.PreferredInput==Enum.PreferredInput.Touch
	end
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(adapt)
	adapt()
	-- Центр кнопки от правого нижнего угла и размер. Группа стоит вокруг кнопки прыжка Roblox.
	type Pad={text:string,glyph:string?,x:number,y:number,size:number,at:string?,turn:number?}
	local touch:{[string]:Pad}={
		Fire={text="Огонь",x=-150,y=-62,size=66},Aim={text="Цель",x=-60,y=-134,size=50},Reload={text="",glyph="bullet",x=-120,y=-124,size=44},
		Use={text="Взять",x=-216,y=-48,size=52},Crouch={text="",glyph="crouch",x=-204,y=-108,size=44},Run={text="",glyph="run",x=-258,y=-98,size=44},
		Grenade={text="",glyph="grenade",x=-60,y=-192,size=42},Bolt={text="",glyph="bolt",x=-110,y=-180,size=42},
		Pause={text="II",x=-24,y=24,size=40,at="top"},PDA={text="",glyph="map",x=-70,y=24,size=40,at="top"},Bag={text="",glyph="stash",x=-116,y=24,size=40,at="top"},
		Lamp={text="Свет",x=-160,y=-180,size=42},
		Melee={text="3",x=-178,y=24,size=36,at="top"},Secondary={text="2",x=-218,y=24,size=36,at="top"},Primary={text="1",x=-258,y=24,size=36,at="top"},
		Left={text="",glyph="arrow",x=30,y=-172,size=40,at="left",turn=-90},Right={text="",glyph="arrow",x=78,y=-172,size=40,at="left",turn=90},
	}
	for _,name in names do
		local action=Instance.new("InputAction")
		action.Name=name
		action.Type=Enum.InputActionType.Bool
		local board=Instance.new("InputBinding")
		board.KeyCode=if name=="Skip" then K.Space else Keys.code(name)
		board.Parent=action
		if name~="Skip" then table.insert(Keys.changed,function() board.KeyCode=Keys.code(name) end) end
		if pads[name] then
			local binding=Instance.new("InputBinding")
			binding.KeyCode=pads[name]
			binding.Parent=action
		end
		local spec=touch[name]
		if spec then
			local button=W.button(pad,spec.text,UDim2.new(),UDim2.fromOffset(48,48),function() end,false,spec.glyph)
			button.Name=name
			button.AnchorPoint=Vector2.new(.5,.5)
			local mark=button:FindFirstChild("Glyph")
			if mark and mark:IsA("ImageLabel") and spec.turn then mark.Rotation=spec.turn end
			local function arrange()
				local size=root.AbsoluteSize
				-- На планшете кнопка прыжка крупнее и стоит выше.
				local tablet=math.min(size.X,size.Y+58)>500
				local k=if tablet then 1.6 else 1
				local x,y=spec.x*k,spec.y*k
				if spec.at=="top" then
					if spec.x<-150 and size.X<620 then x=(spec.x+154)*k; y=68*k end
					button.Position=UDim2.new(1,x,0,y)
				elseif spec.at=="left" then button.Position=UDim2.new(0,x,1,y)
				else button.Position=UDim2.new(1,if tablet then x-14 else x,1,if tablet then y-62 else y) end
				button.Size=UDim2.fromOffset(spec.size*k,spec.size*k)
			end
			arrange()
			root:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
			button.ImageTransparency=.15
			local binding=Instance.new("InputBinding")
			binding.UIButton=button
			binding.Parent=action
		end
		action.Pressed:Connect(function() press(name) end)
		action.Released:Connect(function()
			held[name]=false
			if name=="Use" then interaction.release() end
			if name=="Reload" and waiting then load() end
		end)
		action.Parent=context
	end
	UIS.JumpRequest:Connect(function() if Keys.map.Jump=="Space" then rise() end end)
	-- Чит-код набирают где угодно: в бою, в разговоре, в рюкзаке.
	local typed,typedAt="",0
	UIS.InputBegan:Connect(function(input:InputObject)
		if input.UserInputType~=Enum.UserInputType.Keyboard or panels.capturing() then return end
		local letter=input.KeyCode.Name
		if os.clock()-typedAt>1.5 then typed="" end
		typedAt=os.clock()
		typed=if #letter==1 then (typed..letter):sub(-3) else ""
		if typed:sub(-2)=="GO" then throwing+=1 end -- G из кода гранату не бросает
		if typed=="GOD" then typed=""; s.send("Cheat","GOD") end
	end)
	UIS.WindowFocusReleased:Connect(reset)
	Gui.MenuOpened:Connect(reset)
	local phase,lean,low,travel=0,0,0,0
	local stride,haste=0,0 -- скорость по земле и доля бега, сглаженные
	local lastPitch:number?=nil -- куда смотрели после прошлого кадра, градусы
	local source:Camera?=nil
	local base=CFrame.identity
	local applied=CFrame.identity
	local priority=Enum.RenderPriority.Camera.Value
	Run:BindToRenderStep("ZoneBefore",priority-1,function()
		-- Снять наклон/покачивание прошлого кадра, только если камеру с тех пор никто не менял.
		-- Новый CameraModule может обновиться раньше этого шага; безусловный возврат base
		-- затирал поворот от мыши, и камера замирала.
		if source and source==workspace.CurrentCamera and source.CFrame==applied then source.CFrame=base end
		source=nil
		-- Персонаж, созданный под меню или заставкой, камеру сам не получает: она оставалась
		-- у прежнего, уже удалённого, и казалось, что игрок не может ходить.
		local view=workspace.CurrentCamera
		if view and humanoid and humanoid.Parent and view.CameraSubject~=humanoid then view.CameraSubject=humanoid end
		if menu then
			player:Move(Vector3.zero,false)
			if humanoid then humanoid.Jump=false end
		elseif Keys.keyboard() then
			-- Стандартное управление Roblox знает только WASD и пробел: свои клавиши ставим поверх него.
			if Keys.walkCustom() then
				local function axis(plus:string,minus:string):number return (if held[plus] then 1 else 0)-(if held[minus] then 1 else 0) end
				player:Move(Vector3.new(axis("StepRight","StepLeft"),0,axis("Back","Forward")),true)
			end
			if humanoid and Keys.map.Jump~="Space" then humanoid.Jump=held.Jump==true end
		end
	end)
	local function mood():Music.Mood
		local scene=cinema.mode()
		local page=panels.current()
		if scene=="intro" then return if cinema.part()=="road" then "intro" else "none" end
		if scene=="title" or page=="Loading" then return "title" end
		if page=="Death" or page=="Ending" or page=="Epilogue" then return "none" end
		if s.eventPhase=="Warning" or s.eventPhase=="Active" then return "storm" end
		local cam=workspace.CurrentCamera
		if cam and cam.CFrame.Position.Y<-30 then return "under" end
		if cam then
			for _,area in Collection:GetTagged("Zone_MusicArea") do
				if area:IsA("BasePart") then
					local p=area.CFrame:PointToObjectSpace(cam.CFrame.Position)
					local half=area.Size/2
					if math.abs(p.X)<half.X and math.abs(p.Y)<half.Y and math.abs(p.Z)<half.Z and area:GetAttribute("Mood")=="bunker" then return "bunker" end
				end
			end
		end
		local hour=game:GetService("Lighting").ClockTime
		return if hour<6 or hour>=20 then "night" else "calm"
	end
	local clock=0
	local lastHealth=-1
	local lastDose=-1
	local lastSound=false
	local lastFx=false
	Run:BindToRenderStep("ZoneView",priority+1,function(dt)
		local cam=workspace.CurrentCamera
		local h=humanoid
		if not cam then return end
		local scene=cinema.update(dt,cam) or passage.update(dt,cam)
		local shown=not menu and not cinema.waking() -- пока герой открывает глаза, приборов не видно
		if hud.root.Visible~=shown then hud.root.Visible=shown end
		music.update(dt,s.options.sound and s.options.music,s.musicVolume^1.5*(if panels.current()=="Talk" then .5 else 1))
		local active=not menu and h~=nil and h.Health>0
		local reduced=Gui.ReducedMotionEnabled or not s.options.bob
		local moving=active and h~=nil and h.MoveDirection.Magnitude>.05
		ads=active and not s.melee and held.Aim==true and s.equipped~=nil and not gun.busy()
		if s.online then
			local stance=if h and h.Parent then h.Parent:GetAttribute("ZoneStance") else nil
			crouch=if stance==nil then s.crouched else stance=="Crouch"
			if jumpUntil>0 then
				if not active or os.clock()>jumpUntil then
					jumpUntil=0
				elseif not crouch and h and h.JumpHeight>0 and h.FloorMaterial~=Enum.Material.Air then
					jumpUntil=0
					h.Jump=true
				end
			end
		end
		local running=moving and held.Run==true and (not crouch or s.online) and not ads and (s.stats["Силы"] or 100)>0
		if glass and (not active or running or s.using) then raise(false) end
		if running~=sprint then sprint=running; s.send("SetSprint",sprint) end
		if h and s.preview then
			local speed=if crouch then 6 elseif running then 20 else 12
			if h.WalkSpeed~=speed then h.WalkSpeed=speed end
		end
		local blend=1-math.exp(-14*dt)
		local pace=if s.online then s.liveSprint else sprint
		aim+=((if ads then 1 else 0)-aim)*blend
		low+=((if crouch then 1 else 0)-low)*blend
		lean+=((if held.Left then -1 elseif held.Right then 1 else 0)-lean)*blend
		travel+=((if moving and h and h.FloorMaterial~=Enum.Material.Air and not reduced then 1 else 0)-travel)*blend
		-- шаг привязан к настоящей скорости: чем быстрее, тем он длиннее и чаще
		local mover=if h then h.RootPart else nil
		local ground=if mover then (mover.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude else 0
		stride+=(math.min(ground,26)-stride)*blend
		phase+=dt*math.pi*stride/(2.5+.225*stride)
		steps.update(h,phase,moving,if pace then "Run" elseif crouch then "Crouch" else "Walk",s.options.sound==true)
		-- голова переносится на опорную ногу и чуть проседает на каждом шаге; нижняя точка совпадает со звуком
		haste+=((if pace then 1 else 0)-haste)*(1-math.exp(-5*dt))
		local swing=travel*(1-.85*aim)*(1-.35*low)
		local sway=math.sin(phase)*swing*(.06+.035*haste)
		local bob=(math.sin(phase*2)-.22*math.cos(phase*4))*swing*(.055+.05*haste)
		local tilt=CFrame.Angles(
			math.rad(math.sin(phase*2+.6)*swing*(.22+.3*haste)),
			math.rad(math.cos(phase)*swing*(.18+.22*haste)),
			math.rad(-math.sin(phase-.35)*swing*(.42+.45*haste)))
		local desired=if scene then scene elseif active then s.fov-aim*gun.zoom()+(if pace and not reduced then 6 else 0) else 70
		glassTurn+=((if glass then 1 else 0)-glassTurn)*blend
		if glass then
			desired=2*math.deg(math.atan(math.tan(math.rad(s.fov/2))/power))
			UIS.MouseDeltaSensitivity=s.sens*math.max(.12,cam.FieldOfView/s.fov)
		end
		if scene then cam.FieldOfView=scene else cam.FieldOfView+=(desired-cam.FieldOfView)*blend end
		if active and cam.CameraType==Enum.CameraType.Custom then
			source=cam
			local up,turn=cam.CFrame:ToOrientation()
			up=math.deg(up)
			local kick,aside,roll,jolt=kickback.step(dt,(lastPitch or up)-up)
			if kick~=0 or aside~=0 then
				up=math.min(up+kick,math.max(up,79))
				cam.CFrame=CFrame.new(cam.CFrame.Position)*CFrame.fromOrientation(math.rad(up),turn+math.rad(aside),0)
			end
			lastPitch=up
			base=cam.CFrame
			local delta=base.RightVector*(lean*.74+sway)+Vector3.yAxis*(bob-low*1.16)
			if delta.Magnitude>.08 then
				local result=workspace:Raycast(base.Position,delta.Unit*(delta.Magnitude+.23),interaction.params)
				if result then delta=delta.Unit*math.max(0,result.Distance-.23) end
			end
			cam.CFrame=(base+delta)*CFrame.Angles(0,0,if reduced then 0 else -.15*lean)
			if not reduced then cam.CFrame*=tilt*feedback.shake()*CFrame.Angles(math.rad(jolt),0,math.rad(roll)) end
			applied=cam.CFrame
		end
		-- Под открытым меню камера остаётся в голове: без этого видны маски и шлемы аватара.
		local head=if player.Character then player.Character:FindFirstChild("Head") else nil
		hideBody(active or (cam.CameraType==Enum.CameraType.Custom and head~=nil and head:IsA("BasePart")
			and (cam.CFrame.Position-head.Position).Magnitude<2))
		if active and held.Fire and s.automatic and not (s.glMode and s.glAmmo) then fire(false) end
		hud.track(cam,dt)
		nades.update(cam,active)
		hud.spread(kickback.bloom()+travel*5*(if crouch then .4 elseif pace then 1.6 else 1))
		lamp.set(player.Character~=nil and player.Character:GetAttribute("ZoneLamp")==true and (active or menu and entered))
		lamp.update(cam,dt)
		goggles.update(cam,dt,player.Character~=nil and player.Character:GetAttribute("ZoneNvg")==true and not scene,
			player.Character~=nil and player.Character:GetAttribute("ZoneLamp")==true,active)
		hud.hold(interaction.hold())
		if s.using and os.clock()>=s.useEnds then s.using=nil end
		if s.using~=serving then
			serving=s.using
			if serving then meal.start(serving.id,serving.time) else meal.stop() end
			gun.stow(serving~=nil or glass)
		end
		meal.update(cam,dt,active)
		gun.update(cam,dt,{
			active=active and s.equipped~=nil and not cinema.waking(),aim=aim,phase=phase,travel=travel,sprint=pace and moving,
			crouch=crouch,reduced=reduced,ammo=if s.magazine then s.loaded or 0 else 1,
		},s.weapon,s.fitted)
		if glass and os.clock()>=glassNoteAt then
			glassNoteAt=os.clock()+.15
			local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*2000,interaction.params)
			glassNote=(if hit then string.format("%d м",math.round(hit.Distance)) else "--- м").."   ×"..power
		end
		if glass or glassTurn>.9 then scope.update(if active then glassTurn else 0,"binoculars",glassNote)
		else scope.update(if active and gun.scoped() then aim else 0,gun.reticle()) end
		clock+=dt
		if clock<.1 then return end
		if h and not s.online then s.stats["Здоровье"]=100*h.Health/math.max(1,h.MaxHealth) end
		if s.preview then
			s.stats["Силы"]=math.clamp(s.stats["Силы"]+clock*(if sprint then -12 else 7),0,100)
		end
		clock=0
		local hp=s.stats["Здоровье"] or 100
		local dose=s.stats["Радиация"] or 0
		local sound=active and s.options.sound
		local fx=active and s.options.fx
		if hp~=lastHealth or dose~=lastDose or sound~=lastSound or fx~=lastFx then
			feedback.update(hp,dose,fx,sound)
			lastHealth,lastDose,lastSound,lastFx=hp,dose,sound,fx
		end
		panels.tick()
		music.set(mood())
		if not active then return end
		local found=tonumber(player:GetAttribute("ZoneArtifactSignal")) or 0
		hud.signal(found)
		hud.stealth(tonumber(player:GetAttribute("ZoneNoise")) or 0,tonumber(player:GetAttribute("ZoneSight")) or 0,
			player:GetAttribute("ZoneSpotted")==true,s.options.stealth)
		feedback.signal(found)
		local alarm=""
		local assets=zone:FindFirstChild("WorldAssets")
		local world=assets and assets:FindFirstChild("WorldState")
		if world and (world:GetAttribute("IsBlowoutLethal") or world:GetAttribute("BlowoutPhase")=="Warning") then
			alarm="ВЫБРОС: ИЩИТЕ УКРЫТИЕ"
		end
		local left=math.ceil(s.emissionEnds-workspace:GetServerTimeNow())
		if left>0 and (s.eventPhase=="Warning" or s.eventPhase=="Active") then
			alarm=(if s.eventPhase=="Warning" then "ВЫБРОС ЧЕРЕЗ " else "ВЫБРОС. ОСТАЛОСЬ ")..left.." С"
		end
		local pose=if crouch then "crouch" elseif pace and moving then "run" else "stand"
		hud.update(s.stats,if dragging() then "[Use]  Отпустить тело" else interaction.label(interaction.target(cam)),s.message,aim>.5 or glass,pose,alarm)
	end)
end
return {start=start}
