--!strict
-- Music by situation: two decks cross-fade, and in calm moments there is a short silence between tracks.
-- danger: враг рядом и ищет или гонится; battle: рядом стреляют. Из боя музыка уходит медленно.
export type Mood="title"|"intro"|"calm"|"night"|"under"|"danger"|"battle"|"storm"|"bunker"|"none"
type Track={id:string,volume:number,spare:Track?,from:number?} -- from: с какой секунды начать, тихое вступление в бою не нужно
type Deck={player:AudioPlayer,level:number,target:number,rate:number,volume:number,spare:Track?,since:number}
-- Sources and licences: ASSETS.md. Volumes even out the measured loudness of the tracks.
local lists:{[string]:{Track}}={
	title={{id="1839442125",volume=.44}},
	intro={{id="80867441655554",volume=.4}},
	calm={{id="9042042428",volume=.9},{id="1838828659",volume=.31},{id="1843820494",volume=.33},{id="9038128309",volume=.46},{id="72531263160443",volume=.4}},
	night={{id="9114228148",volume=1.6},{id="1843732610",volume=.145},{id="1843958781",volume=.31},{id="9114625745",volume=.52}},
	under={{id="9112795583",volume=.8},{id="1836968810",volume=.35},{id="9118069484",volume=1.2},{id="9116553316",volume=.75}},
	danger={{id="1843867314",volume=1},{id="1843866957",volume=.6},{id="1843821319",volume=.9},{id="1843867172",volume=.68}},
	battle={{id="1837850904",volume=.62},{id="77719566372748",volume=.78},{id="9042642782",volume=.52,from=15},{id="9040214335",volume=1,from=18},{id="9048541013",volume=.9,from=20}},
	storm={{id="102730546164558",volume=3}},
	-- Firelake; the project theme steps in if the track does not load.
	bunker={{id="71146000372242",volume=.24,spare={id="134062884011451",volume=.42}}},
}
-- Pause before the first track of a mood and between tracks, seconds.
local loadLimit=10 -- seconds a track may take to load before its spare plays
local waits:{[string]:{number}}={calm={4,12,30},night={4,12,30},under={2,6,20}}
local quick:{[string]:number}={danger=.8,storm=.8,battle=1.1} -- как быстро входит тревожная музыка
local function new()
	local output=Instance.new("AudioDeviceOutput")
	output.Name="ZoneMusic"
	output.Player=game:GetService("Players").LocalPlayer
	output.Parent=game:GetService("SoundService")
	local rng=Random.new()
	local mood:Mood="none"
	local active=1
	local startAt=math.huge
	local last=""
	-- Следующий боевой трек загружен заранее: ждать его под огнём поздно.
	local coming:Track=lists.battle[rng:NextInteger(1,#lists.battle)]
	local warm=Instance.new("AudioPlayer")
	warm.Name="NextBattle"
	warm.Asset="rbxassetid://"..coming.id
	warm.Parent=output
	local decks:{Deck}={}
	for i=1,2 do
		local player=Instance.new("AudioPlayer")
		player.Name="Deck"..i
		player.Volume=0
		player.Parent=output
		local wire=Instance.new("Wire")
		wire.SourceInstance=player
		wire.TargetInstance=output
		wire.Parent=player
		decks[i]={player=player,level=0,target=0,rate=1,volume=0,since=0}
		player.Ended:Connect(function()
			if i~=active or decks[i].target==0 then return end
			local wait=waits[mood]
			decks[i].level=0
			startAt=os.clock()+(if wait then rng:NextNumber(wait[2],wait[3]) else 0)
		end)
	end
	local function start()
		startAt=math.huge
		local list=lists[mood]
		if not list then return end
		local track=list[rng:NextInteger(1,#list)]
		if mood=="battle" then
			track=coming
			coming=list[(table.find(list,track) or 0)%#list+1]
			warm.Asset="rbxassetid://"..coming.id
		elseif #list>1 and track.id==last then track=list[table.find(list,track) :: number%#list+1] end
		last=track.id
		decks[active].target=0
		active=3-active
		local deck=decks[active]
		deck.player:Stop()
		deck.player.Asset="rbxassetid://"..track.id
		deck.player.TimePosition=track.from or 0
		deck.player.Looping=mood=="bunker"
		deck.volume=track.volume
		deck.spare=track.spare
		deck.since=os.clock()
		deck.level=0
		deck.target=1
		deck.rate=quick[mood] or .35
		deck.player:Play()
	end
	local function set(nextMood:Mood)
		if nextMood==mood then return end
		local was=mood
		mood=nextMood
		for _,deck in decks do
			deck.target=0
			deck.rate=quick[mood] or .3
			if was=="battle" then deck.rate=.22 end
		end
		local wait=waits[mood]
		startAt=if lists[mood] then os.clock()+(if wait then wait[1] else 0) else math.huge
	end
	local function update(dt:number,enabled:boolean,loudness:number)
		if enabled and os.clock()>=startAt then start() end
		for _,deck in decks do
			local spare=deck.spare
			if spare and deck.target==1 then
				if deck.player.IsReady then
					deck.spare=nil
				elseif os.clock()-deck.since>loadLimit then
					deck.spare=nil
					deck.level=0
					deck.volume=spare.volume
					deck.player.Asset="rbxassetid://"..spare.id
					deck.player:Play()
				end
			end
			local target=if enabled then deck.target else 0
			local step=deck.rate*dt
			deck.level+=math.clamp(target-deck.level,-step,step)
			local volume=deck.volume*deck.level*deck.level*loudness
			if deck.player.Volume~=volume then deck.player.Volume=volume end
			if deck.target==0 and deck.level==0 and deck.player.IsPlaying then deck.player:Stop() end
		end
	end
	return {set=set,update=update,mood=function():Mood return mood end}
end
return {new=new,lists=lists}
