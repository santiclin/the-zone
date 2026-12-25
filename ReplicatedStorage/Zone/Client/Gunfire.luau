--!strict
-- Чужая стрельба из точки мира: рядом слышен сам выстрел, издалека глухой раскат, мимо уха свистит пуля.
-- Звук запаздывает с расстоянием, поэтому дальнюю вспышку видно раньше.
local Clips = require(script.Parent.Clips)
local Battle = require(script.Parent.BattleSounds)

local Gunfire = {}
Gunfire.RANGE = 600 -- дальше сервер о выстрелах не сообщает
local SOUND_SPEED = 1200 -- studs в секунду
local WHIZ = 7 -- studs от уха до линии полёта

type Look = { far: string, pitch: number }
local LOOKS: { [string]: Look } = {
	pistol_vektor = { far = "pistol", pitch = 1.25 },
	smg_kestrel = { far = "pistol", pitch = 1.12 },
	rifle_kvr = { far = "rifle", pitch = 1 },
	dmr_lance = { far = "rifle", pitch = 0.85 },
	shotgun_hound = { far = "shotgun", pitch = 0.72 },
}
Gunfire.looks = LOOKS

-- Громкость ближнего и дальнего звука и задержка на расстоянии distance.
function Gunfire.levels(distance: number): (number, number, number)
	if distance >= Gunfire.RANGE then
		return 0, 0, 0
	end
	local near = 0.55 / (1 + distance / 50) * math.clamp((280 - distance) / 120, 0, 1)
	local far = 0.6 * math.clamp((distance - 45) / 130, 0, 1) * (1 - distance / Gunfire.RANGE)
	return near, far, if distance < 40 then 0 else distance / SOUND_SPEED
end

-- Точка на пути пули, ближайшая к уху, если пуля прошла рядом. Попадание в самого слушателя свистом не звучит.
function Gunfire.passing(origin: Vector3, tip: Vector3, ear: Vector3): Vector3?
	local path = tip - origin
	if path.Magnitude < 1 or (ear - origin).Magnitude < 25 then
		return nil
	end
	local along = math.clamp((ear - origin):Dot(path) / path:Dot(path), 0, 1)
	local point = origin + path * along
	local gap = (ear - point).Magnitude
	return if gap > 1.2 and gap < WHIZ then point else nil
end

type Spot = { part: Part, near: Clips.Voice, far: Clips.Voice }

function Gunfire.new(parent: Instance)
	local function point(): Part
		local part = Instance.new("Part")
		part.Name = "Gunfire"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Transparency = 1
		part.Size = Vector3.one * 0.1
		part.Parent = parent
		return part
	end
	-- громкость задаёт levels, поэтому сам источник с расстоянием не затихает
	local spots: { Spot } = {}
	for i = 1, 6 do
		local part = point()
		spots[i] = { part = part, near = Clips.even(part), far = Clips.even(part) }
		spots[i].near.preload(Clips.GUNSHOT)
		spots[i].far.preload(Clips.BATTLE)
	end
	local flights: { { part: Part, voice: Clips.Voice } } = {}
	for i = 1, 3 do
		local part = point()
		flights[i] = { part = part, voice = Clips.even(part) }
		flights[i].voice.preload(Clips.BATTLE)
	end
	local nextSpot, nextFlight = 1, 1
	local lastShot, lastWhiz = 0, 0

	local function region(name: string): NumberRange
		local set = Battle[name]
		return set[math.random(#set)]
	end

	local function shot(origin: Vector3, endpoints: { Vector3 }, weapon: string)
		local camera = workspace.CurrentCamera
		if not camera or os.clock() - lastShot < 0.04 then
			return
		end
		local ear = camera.CFrame.Position
		local near, far, delay = Gunfire.levels((origin - ear).Magnitude)
		if near + far <= 0 then
			return
		end
		lastShot = os.clock()
		local look = LOOKS[weapon] or LOOKS.rifle_kvr
		local spot = spots[nextSpot]
		nextSpot = nextSpot % #spots + 1
		task.delay(delay, function()
			spot.part.Position = origin
			if near > 0.01 then
				spot.near.play(Clips.GUNSHOT, Clips.WHOLE, near, look.pitch * (0.97 + math.random() * 0.06))
			end
			if far > 0.01 then
				spot.far.play(Clips.BATTLE, region(look.far), far, 0.95 + math.random() * 0.1)
			end
		end)
		if os.clock() - lastWhiz < 0.09 then
			return
		end
		for _, tip in endpoints do
			local passed = Gunfire.passing(origin, tip, ear)
			if passed then
				lastWhiz = os.clock()
				local flight = flights[nextFlight]
				nextFlight = nextFlight % #flights + 1
				flight.part.Position = passed
				flight.voice.play(Clips.BATTLE, region("whiz"), 0.5, 0.92 + math.random() * 0.16)
				break
			end
		end
	end

	-- Дальний взрыв. Возвращает громкость, с которой играть ближний.
	local function boom(position: Vector3): number
		local camera = workspace.CurrentCamera
		if not camera then
			return 0
		end
		local distance = (position - camera.CFrame.Position).Magnitude
		local _, far, delay = Gunfire.levels(distance)
		if far > 0.01 then
			local spot = spots[nextSpot]
			nextSpot = nextSpot % #spots + 1
			task.delay(delay, function()
				spot.part.Position = position
				spot.far.play(Clips.BATTLE, region("boom"), math.min(far * 1.6, 1))
			end)
		end
		return 0.8 / (1 + distance / 70) * math.clamp((300 - distance) / 120, 0, 1)
	end

	-- Удар по земле: начало того же раската, ниже и короче.
	local function thud(position: Vector3)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local distance = (position - camera.CFrame.Position).Magnitude
		if distance > 200 then
			return
		end
		local spot = spots[nextSpot]
		nextSpot = nextSpot % #spots + 1
		spot.part.Position = position
		local whole = region("boom")
		spot.far.play(Clips.BATTLE, NumberRange.new(whole.Min, whole.Min + 0.9), 1 / (1 + distance / 35), 0.62)
	end

	return { shot = shot, boom = boom, thud = thud }
end

return Gunfire
