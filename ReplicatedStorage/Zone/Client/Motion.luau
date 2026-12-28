--!strict
--!native
-- Позы из снятых движений (MotionData). Поза хранится в долях длины ноги, поэтому подходит телу любого роста.
local Data = require(script.Parent.MotionData)
local Mixamo = require(script.Parent.MixamoData)

-- rot: 1 таз, 2 поясница, 3 шея, 4–6 левая рука (плечо, локоть, кисть), 7–9 правая, 10–11 стопы
-- Таз, стопы и колени — в осях корня, остальное — повороты суставов.
export type Pose = { hip: Vector3, rot: { CFrame }, ankle: { Vector3 }, knee: { Vector3 } }
export type Clip = {
	n: number,
	length: number, -- секунд
	speed: number, -- длин ноги в секунду, на которых шаг не скользит
	loop: boolean,
	way: Vector3, -- куда идёт человек в осях корня
	frames: { Pose },
}

local Motion = {}
local SIZE = 59

local function decode(raw: Data.Raw, loop: boolean, way: Vector3): Clip
	local at = 0
	local function num(): number
		at += 3
		return (tonumber(raw.data:sub(at - 2, at), 16) :: number) / 4095 * 4 - 2
	end
	local function vec(): Vector3
		local x, y, z = num(), num(), num()
		return Vector3.new(x, y, z)
	end
	local function rot(): CFrame
		local x, y, z, w = num(), num(), num(), num()
		return CFrame.new(0, 0, 0, x, y, z, w)
	end
	local frames: { Pose } = {}
	for k = 1, raw.n do
		local hip = vec()
		local r: { CFrame } = {}
		for i = 1, 9 do
			r[i] = rot()
		end
		local a1, f1, k1 = vec(), rot(), vec()
		local a2, f2, k2 = vec(), rot(), vec()
		r[10], r[11] = f1, f2
		frames[k] = { hip = hip, rot = r, ankle = { a1, a2 }, knee = { k1, k2 } }
	end
	assert(at == raw.n * SIZE * 3, "MotionData")
	return { n = raw.n, length = raw.length, speed = raw.speed, loop = loop, way = way, frames = frames }
end

local clips: { [string]: Clip } = {}
function Motion.clip(name: string): Clip
	local found = clips[name]
	if not found then
		local new = Mixamo[name]
		if new then
			found = decode({ n = new.n, length = new.length, speed = new.speed, data = new.data }, name ~= "mxLower", new.way)
		else
			found = decode(Data[name], name:sub(1, 4) ~= "blow", -Vector3.zAxis)
		end
		clips[name] = found
	end
	return found
end

function Motion.pose(): Pose
	return { hip = Vector3.zero, rot = table.create(11, CFrame.identity), ankle = { Vector3.zero, Vector3.zero }, knee = { Vector3.zAxis, Vector3.zAxis } }
end

-- Подмешать клип в позу: weight 1 заменяет её целиком. phase 0..1
function Motion.mix(pose: Pose, clip: Clip, phase: number, weight: number)
	if weight <= 0.001 then
		return
	end
	local n = clip.n
	local a: Pose, b: Pose, t: number
	if clip.loop then
		local x = (phase % 1) * n
		local i = math.floor(x)
		t = x - i
		a, b = clip.frames[i % n + 1], clip.frames[(i + 1) % n + 1]
	else
		local x = math.clamp(phase, 0, 1) * (n - 1)
		local i = math.min(math.floor(x), n - 2)
		t = x - i
		a, b = clip.frames[i + 1], clip.frames[i + 2]
	end
	local ar, br, r = a.rot, b.rot, pose.rot
	if weight >= 0.999 then
		pose.hip = a.hip:Lerp(b.hip, t)
		for i = 1, 11 do
			r[i] = ar[i]:Lerp(br[i], t)
		end
		for i = 1, 2 do
			pose.ankle[i] = a.ankle[i]:Lerp(b.ankle[i], t)
			pose.knee[i] = a.knee[i]:Lerp(b.knee[i], t)
		end
		return
	end
	pose.hip = pose.hip:Lerp(a.hip:Lerp(b.hip, t), weight)
	for i = 1, 11 do
		r[i] = r[i]:Lerp(ar[i]:Lerp(br[i], t), weight)
	end
	for i = 1, 2 do
		pose.ankle[i] = pose.ankle[i]:Lerp(a.ankle[i]:Lerp(b.ankle[i], t), weight)
		pose.knee[i] = pose.knee[i]:Lerp(a.knee[i]:Lerp(b.knee[i], t), weight)
	end
end

-- Где стоит стопа шага: ширина от таза (spin), длина вдоль настоящего движения along, поэтому опорная стопа не едет.
function Motion.tread(at: Vector3, way: Vector3, along: Vector3, stride: number, spin: CFrame): Vector3
	local flat = Vector3.new(at.X, 0, at.Z)
	local ahead = flat:Dot(way)
	return spin * (flat - way * ahead) + along * (ahead * stride) + Vector3.new(0, at.Y * (0.55 + 0.45 * math.min(stride, 1.2)), 0)
end

-- Плавно довести значение до цели примерно за time секунд, без рывка в начале и в конце.
function Motion.damp(value: number, velocity: number, target: number, time: number, dt: number): (number, number)
	local w = 2 / math.max(time, 1e-3)
	local x = w * dt
	local decay = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
	local change = value - target
	local temp = (velocity + w * change) * dt
	return target + (change + temp) * decay, (velocity - w * temp) * decay
end

function Motion.smooth(x: number, from: number, to: number): number
	local t = math.clamp((x - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Как часто и как широко шагать, чтобы стопы не скользили. walk и run — естественные скорости шага и бега.
-- Возвращает долю бега, частоту цикла и множитель длины шага.
function Motion.gait(speed: number, walk: number, run: number, walkLength: number, runLength: number): (number, number, number)
	local share = Motion.smooth(speed, walk * 1.7, math.max(walk * 1.8, run * 0.9))
	local natural = walk + (run - walk) * share
	local ratio = math.max(speed, 0.01) / natural
	local rate = math.clamp(ratio ^ 0.5, 0.62, 1.55)
	local stride = math.clamp(ratio / rate, 0, 1.6)
	return share, rate / (walkLength + (runLength - walkLength) * share), stride
end

-- Куда развернуть таз при ходьбе боком или спиной: ноги идут по ходу, грудь смотрит вперёд.
-- angle — направление движения от взгляда. Возвращает поворот таза и 1/-1: шаг вперёд или назад.
function Motion.hips(angle: number, backward: boolean): (number, boolean)
	local a = math.abs(angle)
	local back = if backward then a > 1.4 else a > 1.85 -- запас, чтобы на границе ноги не метались
	local turn = if back then angle - math.sign(angle) * math.pi else angle
	return math.clamp(turn, -0.95, 0.95), back
end

return Motion
