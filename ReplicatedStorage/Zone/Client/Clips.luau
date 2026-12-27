--!strict
-- Звук из длинных файлов: каждый кусок играется по своим границам. Загрузок аудио в аккаунт мало,
-- поэтому реплики и эффекты собраны в несколько файлов (scripts/audio).
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

export type Voice = {
	play: (asset: string, region: NumberRange, volume: number, speed: number?, loop: boolean?) -> (),
	stop: () -> (),
	preload: (asset: string) -> (),
	volume: (number) -> (),
	busy: () -> boolean,
	ready: () -> boolean, -- файл загружен
	time: () -> number?, -- секунда файла, пока он звучит
}

local Clips = {
	ANOMALIES = "105324719231065",
	ARSENAL = "96755607376832", -- оружие и ранения, границы в ArsenalSounds
	BATTLE = "107451732332481",
	STEPS = "120048169155860", -- границы в StepSounds
	-- меню и вступление (scripts/audio/intro.py)
	INTRO_ROAD = "113337306891097",
	INTRO_HAUL = "82868910532259",
	INTRO_STORM = "80508912264690",
	INTRO_TRUCK = "72904570538300",
	WHOLE = NumberRange.new(0, 60000), -- весь файл
	-- имена файлов из VoiceLines. Файла здесь нет — реплика идёт текстом (часть рассказов отклонила модерация, см. ASSETS.md)
	FILES = {
		voice_trader_yakov_1 = "93511054493017",
		voice_trader_yakov_2 = "85680872715421",
		voice_trader_yakov_quest_3 = "106396030824600",
		voice_trader_yakov_quest_4 = "119154772509041",
		voice_trader_yakov_quest_5 = "76254812013663",
		voice_trader_yakov_quest_6 = "124382041621698",
		voice_trader_yakov_quest_7 = "134114799194977",
		voice_giver_wolf_quest_1 = "139726578177481",
		voice_giver_medic_new_1_1 = "129591290534906",
		voice_giver_tavern_new_2_1 = "135032660604416",
		voice_giver_mole_new_2_1 = "100773279107893",
		voice_trader_skadovsk_new_1_1 = "85801545260900",
		voice_passer_a_2 = "132800459894958",
		voice_passer_a_3 = "80905120882113",
		voice_passer_b_1 = "126095647000354",
		voice_passer_b_2 = "73235784428046",
		intro_road = "80387083509180",
		intro_haul = "88298417059783",
		voice_talk_1 = "81566409238808",
		voice_fight_1 = "130754540660108",
		voice_lost_1 = "123545606411456",
		voice_trader_lab_new_1_1 = "132635304353338",
		voice_giver_mole_1 = "88118682735894",
		voice_giver_mole_new_1_1 = "80008625755040",
		voice_giver_tavern_new_1_1 = "130478200861853",
		voice_giver_arena_1 = "105243146281280",
		voice_trader_skadovsk_1 = "100538964494479",
		voice_giver_tower_1 = "100540893976049",
		voice_trader_lab_1 = "80142046596889",
		voice_trader_garrison_1 = "73234650429810",
		voice_giver_tavern_1 = "73163182939677",
		voice_giver_tower_quest_1 = "103859534505129",
		voice_giver_tower_quest_3 = "79944366418058",
		voice_giver_tower_quest_4 = "104777968769512",
		voice_giver_tavern_quest_1 = "109781718411901",
		voice_giver_tavern_quest_2 = "106499622391240",
		voice_giver_tavern_quest_3 = "115390938475611",
		voice_giver_tavern_quest_5 = "134372044417541",
		voice_trader_lab_quest_1 = "111632160041509",
		voice_trader_lab_quest_2 = "123659700968218",
		voice_trader_lab_quest_3 = "130195553502203",
		voice_trader_lab_quest_4 = "121699160821145",
		voice_trader_lab_quest_5 = "126970256257443",
		voice_giver_arena_quest_1 = "126923361603702",
		voice_trader_garrison_quest_1 = "96988146746131",
		voice_trader_skadovsk_quest_1 = "132074444125588",
		voice_trader_yakov_quest_1 = "104734840076466",
		voice_trader_yakov_quest_2 = "80123886185769",
	} :: { [string]: string },
}

local function make(player: AudioPlayer): Voice
	local untilAt = 0
	local function load(asset: string)
		local id = "rbxassetid://" .. asset
		if player.Asset ~= id then
			player.Asset = id
		end
	end
	return {
		preload = load,
		play = function(asset, region, volume, speed, loop)
			local pace = speed or 1
			player:Stop()
			load(asset)
			player.PlaybackRegion = region
			player.LoopRegion = region
			player.Looping = loop == true
			player.PlaybackSpeed = pace
			player.Volume = volume
			player.TimePosition = region.Min
			player:Play()
			untilAt = if loop then math.huge else os.clock() + (region.Max - region.Min) / pace
		end,
		stop = function()
			player:Stop()
			untilAt = 0
		end,
		volume = function(value)
			player.Volume = value
		end,
		busy = function()
			return os.clock() < untilAt
		end,
		ready = function()
			return player.IsReady
		end,
		time = function()
			return if player.IsPlaying then player.TimePosition else nil
		end,
	}
end

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = from
	w.TargetInstance = to
	w.Parent = from
end

local function placed(part: Instance, curve: { [number]: number }): Voice
	local player = Instance.new("AudioPlayer")
	player.Name = "ZoneClip"
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation(curve)
	emitter.Parent = player
	wire(player, emitter)
	player.Parent = part
	emitter.Parent = part
	return make(player)
end

-- Голос из точки мира: слышен до range, тише с расстоянием.
function Clips.on(part: Instance, range: number): Voice
	return placed(part, { [0] = 1, [range * 0.12] = 0.85, [range * 0.4] = 0.3, [range] = 0 })
end

-- Голос из точки мира без затухания: громкость считает тот, кто играет.
function Clips.even(part: Instance): Voice
	return placed(part, { [0] = 1, [2000] = 1 })
end

-- Голос прямо в уши: собеседник в окне разговора.
function Clips.flat(): Voice
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "ZoneSpeech"
	output.Player = Players.LocalPlayer
	output.Parent = SoundService
	local player = Instance.new("AudioPlayer")
	player.Parent = output
	wire(player, output)
	return make(player)
end

return Clips
