--!strict
-- Русские голоса: реплики собеседника в окне разговора и крики бойцов в поле.
-- Что происходит, клиент узнаёт из атрибута ZoneState и события NpcHit; на сервер ничего не уходит.
local Collection = game:GetService("CollectionService")
local Clips = require(script.Parent.Clips)
local Lines = require(script.Parent.VoiceLines)
local Passers = require(script.Parent.PasserLines)

local RANGE = 110 -- дальше голос не слышен
local rng = Random.new()

type Mouth = {
	voice: string, -- "a" или "b", у зомбированных "z"
	pitch: number,
	sound: Clips.Voice?,
	head: Instance?,
	state: string,
	quietUntil: number,
	painAt: number, -- раньше этого от боли снова не вскрикнет
	watch: RBXScriptConnection,
}

local function new(options: { [string]: boolean })
	local speech = Clips.flat()
	local air = Clips.flat() -- реплики финала
	local airUntil = 0
	local mouths: { [Instance]: Mouth } = {}
	local crowdUntil = 0 -- чтобы отряд не кричал хором

	-- kind: ключ VoiceLines.barks; urgent перебивает прежнюю фразу и общую паузу
	local function bark(model: Instance, kind: string, chance: number, urgent: boolean)
		local mouth = mouths[model]
		local camera = workspace.CurrentCamera
		local head = model:FindFirstChild("Head")
		if not (options.sound and mouth and camera and head and head:IsA("BasePart")) then
			return
		end
		local now = os.clock()
		if rng:NextNumber() > chance or (head.Position - camera.CFrame.Position).Magnitude > RANGE then
			return
		end
		if not urgent and (now < mouth.quietUntil or now < crowdUntil) then
			return
		end
		-- начатую фразу договаривает до конца, обрывает её только смерть
		if kind ~= "death" and mouth.sound and mouth.sound.busy() then
			return
		end
		-- тело могло выгрузиться и вернуться с новой головой
		if not mouth.sound or mouth.head ~= head then
			mouth.sound = Clips.on(head, RANGE)
			mouth.head = head
		end
		local set = Lines.barks[kind][mouth.voice]
		local clip = set[rng:NextInteger(1, #set)]
		local sound = mouth.sound :: Clips.Voice
		sound.play(Clips.FILES[clip.file], NumberRange.new(clip.from, clip.to), 1.3, mouth.pitch)
		mouth.quietUntil = now + rng:NextNumber(5, 10)
		crowdUntil = now + (if kind == "calm" then 14 else 1.6)
	end

	local function changed(model: Instance)
		local mouth = mouths[model]
		if not mouth then
			return
		end
		local before, state = mouth.state, tostring(model:GetAttribute("ZoneState"))
		mouth.state = state
		local fighting = before == "Chase" or before == "Attack" or before == "Cover"
		if (state == "Chase" or state == "Attack") and not fighting then
			bark(model, "alert", 0.9, false)
		elseif state == "Cover" or (state == "Attack" and before == "Chase") then
			bark(model, "fight", 0.45, false)
		elseif fighting and (state == "Patrol" or state == "Idle" or state == "Alert") then
			bark(model, "lost", 0.6, false)
		end
	end

	local function add(model: Instance)
		-- говорят только люди: у зверей нет имени фракции людей
		if mouths[model] or not model:IsA("Model") or model:GetAttribute("MutantType") ~= nil then
			return
		end
		local seed = 0
		for _, code in { string.byte(tostring(model:GetAttribute("NpcId")) .. model.Name, 1, -1) } do
			seed = (seed * 31 + code) % 9973
		end
		mouths[model] = {
			voice = if model:GetAttribute("Gait") == "Shamble" then "z" elseif seed % 2 == 0 then "a" else "b",
			pitch = 0.92 + (seed % 17) / 100,
			state = tostring(model:GetAttribute("ZoneState")),
			quietUntil = 0,
			painAt = 0,
			watch = model:GetAttributeChangedSignal("ZoneState"):Connect(function()
				changed(model)
			end),
		}
	end
	local function remove(model: Instance)
		local mouth = mouths[model]
		if mouth then
			mouth.watch:Disconnect()
			mouths[model] = nil
		end
	end
	for _, model in Collection:GetTagged("Zone_Npc") do
		add(model)
	end
	Collection:GetInstanceAddedSignal("Zone_Npc"):Connect(add)
	Collection:GetInstanceRemovedSignal("Zone_Npc"):Connect(function(model)
		-- предсмертный крик приходит событием сразу после снятия метки
		task.delay(1, remove, model)
	end)

	-- мирная болтовня, когда игрок рядом и никто не стреляет
	task.spawn(function()
		while true do
			task.wait(rng:NextNumber(9, 20))
			local camera = workspace.CurrentCamera
			local near: { Instance } = {}
			for model, mouth in mouths do
				local at = if model:IsA("Model") then model:GetPivot().Position else nil
				if
					camera
					and at
					and (at - camera.CFrame.Position).Magnitude < 28
					and (model:GetAttribute("Faction") == "Drifters" or mouth.voice == "z")
					and (mouth.state == "Patrol" or mouth.state == "Idle" or mouth.state == "Rest")
				then
					table.insert(near, model)
				end
			end
			if #near > 0 and not speech.busy() then
				bark(near[rng:NextInteger(1, #near)], "calm", 1, false)
			end
		end
	end)

	local turn = 0 -- номер реплики: отложенное продолжение прежней молчит
	local extras: { [Instance]: Clips.Voice } = setmetatable({}, { __mode = "k" }) :: any -- гости карты без ИИ

	-- Сказать запись из головы человека. Возвращает её длину, без записи ноль.
	local function aloud(who: Instance, clip: Lines.Clip?): number
		local head = who:FindFirstChild("Head")
		local mouth = mouths[who]
		local file = clip and Clips.FILES[clip.file]
		if not (options.sound and clip and file and head and head:IsA("BasePart")) then
			return 0
		end
		local sound: Clips.Voice
		if mouth then
			if not mouth.sound or mouth.head ~= head then
				mouth.sound = Clips.on(head, RANGE)
				mouth.head = head
			end
			sound = mouth.sound :: Clips.Voice
			mouth.quietUntil = os.clock() + 12
		else
			sound = extras[who] or Clips.on(head, RANGE)
			extras[who] = sound
		end
		crowdUntil = os.clock() + 14
		sound.play(file, NumberRange.new(clip.from, clip.to), 1.3, if mouth then mouth.pitch else 1)
		return clip.to - clip.from
	end

	return {
		-- Реплика собеседника. Озвучены все строки Dialogs и Traders; незнакомый текст молчит.
		-- after — вторая реплика следом за первой.
		say = function(who: string, text: string, after: string?)
			local clip = Lines.talk[who] and Lines.talk[who][text]
			turn += 1
			local file = clip and Clips.FILES[clip.file]
			if clip and file and options.sound then
				speech.play(file, NumberRange.new(clip.from, clip.to), 1)
				local next = if after then Lines.talk[who][after] else nil
				local mine = turn
				local nextFile = next and Clips.FILES[next.file]
				if next and nextFile then
					task.delay(clip.to - clip.from + 0.5, function()
						if mine == turn and options.sound then
							speech.play(nextFile, NumberRange.new(next.from, next.to), 1)
						end
					end)
				end
			else
				speech.stop()
			end
		end,
		hush = function()
			turn += 1
			speech.stop()
		end,
		-- Реплика финала по полному тексту строки. Реплики идут по очереди и друг друга не перебивают.
		-- Возвращает, через сколько секунд она договорит; без записи ноль.
		radio = function(text: string): number
			local clip = Lines.talk.radio[text]
			local file = clip and Clips.FILES[clip.file]
			local wait = math.max(0, airUntil - os.clock())
			if not (options.sound and clip and file) or wait > 14 then
				return 0
			end
			local length = clip.to - clip.from
			airUntil = os.clock() + wait + length + 0.4
			task.delay(wait, function()
				if options.sound then
					air.play(file, NumberRange.new(clip.from, clip.to), 1)
				end
			end)
			return wait + length
		end,
		-- Фраза прохожего из его головы. Возвращает длину записи, без записи ноль.
		phrase = function(who: Instance, text: string): number
			local mouth = mouths[who]
			local seed = string.byte(who.Name, -1) or 0
			local letter = if mouth then mouth.voice elseif seed % 2 == 0 then "a" else "b"
			-- у пленных свои голоса
			return aloud(who, Passers[letter] and Passers[letter][text] or Passers.guest[text] or Passers.witness[text])
		end,
		-- Слова чужого разговора. Записаны не все, остальные идут текстом.
		overheard = function(who: Instance, text: string)
			local letter = if Passers.talk_a[text] then "a" else "b"
			local clip = Passers["talk_" .. letter][text]
			local mouth = mouths[who]
			if clip and mouth and mouth.voice ~= "z" then
				mouth.voice = letter -- и дальше говорит этим же голосом
			end
			aloud(who, clip)
		end,
		hit = function(model: Instance, killed: boolean)
			local mouth = mouths[model]
			if mouth and not killed then
				-- между вскриками пауза: очередь в упор не должна звучать как заевшая запись
				if os.clock() < mouth.painAt then
					return
				end
				mouth.painAt = os.clock() + rng:NextNumber(2.5, 4)
			end
			bark(model, if killed then "death" else "hurt", if killed then 1 else 0.75, true)
		end,
	}
end

return { new = new }
