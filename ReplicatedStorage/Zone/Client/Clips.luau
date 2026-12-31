--!strict
-- Звук из длинных файлов: каждый кусок играется по своим границам. Загрузок аудио в аккаунт мало,
-- поэтому реплики и эффекты собраны в несколько файлов (scripts/audio).
local Mixer = require(script.Parent.Mixer)

export type Voice = {
	play: (asset: string, region: NumberRange, volume: number, speed: number?, loop: boolean?) -> (),
	stop: () -> (),
	preload: (asset: string) -> (),
	volume: (number) -> (),
	busy: () -> boolean,
	left: () -> number, -- сколько секунд ещё звучать
	ready: () -> boolean, -- файл загружен
	time: () -> number?, -- секунда файла, пока он звучит
}

local Clips = {
	ANOMALIES = "105324719231065",
	ARSENAL = "96755607376832", -- оружие и ранения, границы в ArsenalSounds
	BATTLE = "107451732332481",
	STEPS = "120048169155860", -- границы в StepSounds
	-- обыск: библиотека Roblox, ProSoundEffects (ASSETS.md)
	ZIPPER = "9113260699",
	RUSTLE = "9120258592",
	-- переходы (PassageController): библиотека Roblox, ProSoundEffects
	HATCH = "9116524904", -- крышка люка
	DOOR = "9114883040", -- железная дверь
	GROAN = "9116829377", -- скрежет затвора
	SLAM = "9116673915", -- затвор закрылся
	HULL = "9118729626", -- вода о борт
	SLOSH = "9120572325", -- гребок
	-- меню и вступление (scripts/audio/intro.py)
	INTRO_ROAD = "102053337827001",
	INTRO_HAUL = "88298417059783",
	INTRO_STORM = "80508912264690",
	INTRO_TRUCK = "72904570538300",
	-- финал (scripts/audio/finale.py), границы в FinaleController и EndingLines
	FINALE = "111201092906308",
	MEADOW = "108796997939306",
	-- остальные концовки (scripts/audio/wishes.py), границы в EndingLines
	WISH_POWER = "88482032296345",
	WISH_WEALTH = "78524060512297",
	WISH_CLEAN = "71800077179400",
	WISH_MANKIND = "140384060936649",
	WISH_IMMORTALITY = "115588380082840",
	WISH_JOINED = "90816719897984",
	WHOLE = NumberRange.new(0, 60000), -- весь файл
	-- имена файлов из VoiceLines. Файла здесь нет — реплика идёт текстом (что отклонила модерация, записано в ASSETS.md)
	FILES = {
		voice_bandit_1 = "71755390045914",
		voice_bandit_3 = "121438727718486",
		voice_bar_guard = "119502330894236",
		voice_choir_voice_1 = "109490901247934",
		voice_choir_voice_2 = "121888134964142",
		voice_choir_voice_3 = "115347315046834",
		voice_fight_1 = "130754540660108",
		voice_giver_arena_1 = "110949200046375",
		voice_giver_arena_quest_1 = "119886071403687",
		voice_giver_doctor_1 = "123414554807574",
		voice_giver_doctor_quest_1_b = "84410618084998",
		voice_giver_doctor_quest_1_c = "84080541719292",
		voice_giver_doctor_quest_1_d = "103832200374489",
		voice_giver_doctor_quest_1_e = "125998174391300",
		voice_giver_doctor_quest_2 = "82674505043561",
		voice_giver_doctor_quest_3 = "131552987918192",
		voice_giver_lukash_1 = "125030174809351",
		voice_giver_lukash_quest_1 = "133180924743050",
		voice_giver_medic_1 = "97407386312193",
		voice_giver_medic_quest_1 = "134017208990336",
		voice_giver_medic_quest_2_a = "119058009762049",
		voice_giver_medic_quest_2_b = "110224111256726",
		voice_giver_medic_quest_2_c = "109856315107752",
		voice_giver_mole_1 = "128093713818187",
		voice_giver_mole_new_1_1 = "120015961153872",
		voice_giver_mole_new_2_1 = "118026913608869",
		voice_giver_mole_new_2_2 = "121874847096910",
		voice_giver_mole_quest_1 = "92786475878173",
		voice_giver_tavern_1 = "84610115701053",
		voice_giver_tavern_quest_1 = "89152398941218",
		voice_giver_tavern_quest_2 = "95388134348818",
		voice_giver_tavern_quest_4 = "97786039469675",
		voice_giver_tavern_quest_5 = "139321771434650",
		voice_giver_tower_1 = "100540893976049",
		voice_giver_tower_new_1_1 = "105006319318992",
		voice_giver_tower_quest_1 = "103859534505129",
		voice_giver_tower_quest_2_a = "86742219068597",
		voice_giver_tower_quest_2_b = "115674911929901",
		voice_giver_tower_quest_3 = "79944366418058",
		voice_giver_tower_quest_4 = "104777968769512",
		voice_giver_voronin_1 = "82624082992505",
		voice_giver_voronin_quest_1 = "101842274560059",
		voice_giver_wolf_1_a = "110994542669934",
		voice_giver_wolf_1_b = "107680970240461",
		voice_giver_wolf_1_d = "78649679031853",
		voice_giver_wolf_quest_1 = "139726578177481",
		voice_giver_wolf_quest_2_a = "113877550313380",
		voice_giver_wolf_quest_2_b = "107452052210861",
		voice_lost_1 = "123545606411456",
		voice_passer_a_1 = "126121902743106",
		voice_passer_b_1 = "116276001681756",
		voice_passer_guest_1 = "72903790799299",
		voice_passer_talk_a_1_a = "73713457567755",
		voice_passer_talk_a_1_b = "87058553108590",
		voice_passer_talk_a_1_d = "128306211492544",
		voice_passer_talk_a_1_e = "87879762658388",
		voice_passer_talk_a_2 = "109996682332974",
		voice_passer_talk_a_3 = "133826157262819",
		voice_passer_talk_a_4 = "72180453771650",
		voice_passer_talk_b_1 = "95340708938017",
		voice_passer_talk_b_2 = "133688739563334",
		voice_passer_witness_1 = "140127383429422",
		voice_radio_capsule_1 = "90478530767335",
		voice_radio_choir_1 = "140258337877365",
		voice_radio_doctor_1 = "85749520425333",
		voice_radio_drifter_1 = "109515090730762",
		voice_trader_garrison_1 = "97667957964357",
		voice_trader_garrison_new_1_1 = "78864946932488",
		voice_trader_garrison_new_2_1 = "122918988989604",
		voice_trader_garrison_quest_1 = "114340180824511",
		voice_trader_garrison_quest_2 = "128520245985992",
		voice_trader_lab_1 = "119535940608152",
		voice_trader_lab_new_1_1 = "82189426281644",
		voice_trader_lab_new_1_2 = "84488955535487",
		voice_trader_lab_new_1_3 = "129350876842889",
		voice_trader_lab_quest_1 = "123170729438630",
		voice_trader_lab_quest_3 = "124624542669842",
		voice_trader_lab_quest_4 = "114552586851852",
		voice_trader_lab_quest_5 = "131411330706179",
		voice_trader_lab_quest_6 = "73069666595267",
		voice_trader_lab_quest_7 = "71153319763438",
		voice_trader_skadovsk_1 = "102963703140130",
		voice_trader_skadovsk_new_1_1 = "83330069388398",
		voice_trader_skadovsk_new_2_1 = "117584135090242",
		voice_trader_skadovsk_quest_1 = "122443887082463",
		voice_trader_skadovsk_quest_2 = "113185262088501",
		voice_trader_yakov_1 = "93511054493017",
		voice_trader_yakov_2 = "85680872715421",
		voice_trader_yakov_new_1_1 = "133136028122961",
		voice_trader_yakov_new_2_1 = "118375939901407",
		voice_trader_yakov_quest_1 = "104734840076466",
		voice_trader_yakov_quest_2 = "80123886185769",
		voice_trader_yakov_quest_3 = "106396030824600",
		voice_trader_yakov_quest_4 = "119154772509041",
		voice_trader_yakov_quest_5 = "76254812013663",
		voice_trader_yakov_quest_6 = "124382041621698",
		voice_trader_yakov_quest_7 = "134114799194977",
	} :: { [string]: string },
}

local LATE = 8 -- дольше этого загрузки файла не ждём

local function make(player: AudioPlayer): Voice
	local untilAt = 0
	local turn = 0 -- номер запуска: ожидание загрузки прежнего больше ничего не решает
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
			turn += 1
			local length = (region.Max - region.Min) / pace
			untilAt = if loop then math.huge else os.clock() + length
			-- незагруженный файл зазвучит позже: без поправки следующая фраза обрывала бы эту на середине
			if not loop and not player.IsReady then
				local mine, limit = turn, os.clock() + LATE
				untilAt = limit + length
				task.spawn(function()
					while turn == mine and not player.IsReady and os.clock() < limit do
						task.wait()
					end
					if turn == mine then
						untilAt = os.clock() + (if player.IsReady then length else 0)
					end
				end)
			end
		end,
		stop = function()
			turn += 1
			player:Stop()
			untilAt = 0
		end,
		volume = function(value)
			player.Volume = value
		end,
		busy = function()
			return os.clock() < untilAt
		end,
		left = function()
			return math.max(0, untilAt - os.clock())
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
	local output = Mixer.bus("sound")
	local player = Instance.new("AudioPlayer")
	player.Parent = output
	wire(player, output)
	return make(player)
end

return Clips
