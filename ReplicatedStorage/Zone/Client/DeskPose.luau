--!strict
--!native
-- Хозяин за столом: сидит в кресле и коротает время. Барабанит пальцами, чешет бороду, листает бумаги, печатает,
-- потирает руки, откидывается назад, провожает взглядом покупателя. Занятия сменяются сами, поза перетекает плавно.
-- Размеры стола и кресла — атрибуты модели (CONTRACTS §4). Всё в осях корня: он смотрит в -Z, +X — его правая рука.
local Body = require(script.Parent.Body)
local Motion = require(script.Parent.Motion)

type Finger = { bones: { Bone }, axes: { Vector3 } }
type Hand = { at: Vector3, fingers: Vector3, thumb: Vector3, pole: Vector3 }
type Look = { yaw: number, pitch: number, roll: number, follow: number } -- follow: насколько смотрит на игрока
type Goal = { lean: number, twist: number, tilt: number, look: Look, hands: { Hand }, curl: { { number } }, live: number }
export type Desk = {
	model: Model,
	rig: Body.Rig,
	pose: Motion.Pose,
	options: Body.Options,
	digits: { { Finger } }, -- рука -> большой, указательный, средний, безымянный, мизинец
	seat: number, -- высота сиденья над полом
	top: number, -- высота столешницы над полом
	edge: number, -- от корня до ближней кромки стола
	clock: number,
	act: string,
	since: number, -- сколько длится занятие
	lasts: number,
	bag: { string }, -- что ещё не делал: одно и то же подряд не повторяется
	now: Goal,
	goal: Goal,
	eyes: Vector3, -- куда сейчас повёрнут к игроку: влево-вправо, вверх-вниз, насколько
	rng: Random,
}

local DeskPose = {}

local DIGITS = { "Thumb", "Index", "Middle", "Ring", "Pinky" }
local NEAR = 14 -- ближе этого он замечает покупателя
local ACTS: { [string]: { min: number, max: number } } = {
	rest = { min = 4, max = 7 },
	drum = { min = 5, max = 9 },
	scratch = { min = 3.5, max = 5 },
	read = { min = 6, max = 10 },
	typing = { min = 5, max = 8 },
	rub = { min = 3, max = 4.5 },
	back = { min = 6, max = 9 },
	tap = { min = 3, max = 4.5 },
	shrug = { min = 2.8, max = 3.6 },
}

-- Кости пальцев: ось, вокруг которой каждая сгибается к ладони.
local function digits(model: Model, side: string): { Finger }
	local out: { Finger } = {}
	local hand = model:FindFirstChild(side .. "Hand")
	if not (hand and hand:IsA("BasePart")) then
		return out
	end
	local palm = Vector3.new(if side == "Left" then 1 else -1, 0, 0) -- в исходной позе ладони смотрят к телу
	for k, name in DIGITS do
		local bones: { Bone }, axes: { Vector3 } = {}, {}
		local before: Vector3? = nil
		for i = 1, 3 do
			local bone = hand:FindFirstChild(side .. "Hand" .. name .. i, true)
			if bone and bone:IsA("Bone") then
				local at = hand.CFrame:ToObjectSpace(bone.WorldCFrame)
				local next_ = hand:FindFirstChild(side .. "Hand" .. name .. (i + 1), true)
				local along = if next_ and next_:IsA("Bone") then hand.CFrame:PointToObjectSpace(next_.WorldPosition) - at.Position else before
				if along and along.Magnitude > 1e-3 then
					before = along
					local axis = along:Cross(palm)
					if axis.Magnitude > 1e-3 then
						table.insert(bones, bone)
						table.insert(axes, at:VectorToObjectSpace(axis.Unit))
					end
				end
			end
		end
		out[k] = { bones = bones, axes = axes }
	end
	return out
end

local function hand(): Hand
	return { at = Vector3.zero, fingers = -Vector3.zAxis, thumb = Vector3.xAxis, pole = Vector3.zero }
end
local function goal(): Goal
	return {
		lean = 0,
		twist = 0,
		tilt = 0,
		look = { yaw = 0, pitch = 0, roll = 0, follow = 1 },
		hands = { hand(), hand() },
		curl = { table.create(5, 0.3), table.create(5, 0.3) },
		live = 1,
	}
end

local function number_(model: Model, name: string, default: number): number
	local value = model:GetAttribute(name)
	return if type(value) == "number" then value else default
end

-- ============================================================ занятия

-- Кисть на столе ладонью вниз. x — вбок, z — вглубь стола от кромки.
local function onDesk(d: Desk, out: Hand, i: number, x: number, z: number, lift: number, turn: number)
	local side = if i == 1 then -1 else 1
	out.at = Vector3.new(x, d.top + 0.17 + lift, -d.edge - z)
	out.fingers = Vector3.new(-side * turn, -0.16, -1)
	out.thumb = Vector3.new(-side, 0.12, -side * -turn * side)
	out.pole = Vector3.new(side * 1.9, d.top - 0.6, -0.1)
end

local function bend(list: { number }, thumb: number, rest: number)
	list[1] = thumb
	for k = 2, 5 do
		list[k] = rest
	end
end

-- Удар пальцем: быстро вниз, помедленнее вверх. phase 0..1 внутри одного удара.
local function strike(phase: number): number
	return if phase < 0 or phase > 1 then 0 elseif phase < 0.35 then math.sin(phase / 0.35 * math.pi / 2) else math.cos((phase - 0.35) / 0.65 * math.pi / 2)
end

local PLAY: { [string]: (d: Desk, g: Goal, t: number) -> () } = {}

-- Предплечья на столе, кисти рядом.
function PLAY.rest(d, g, t)
	g.lean, g.twist = 0.2, math.noise(t * 0.2, 3) * 0.12
	onDesk(d, g.hands[1], 1, -0.42, 0.18, 0, 0.75)
	onDesk(d, g.hands[2], 2, 0.3, 0.3, 0.06, 0.85)
	bend(g.curl[1], 0.2, 0.34)
	bend(g.curl[2], 0.25, 0.42)
end

-- Перебирает пальцами правой руки по столу: от мизинца к указательному, с паузами.
function PLAY.drum(d, g, t)
	PLAY.rest(d, g, t)
	g.lean, g.look.yaw, g.look.pitch, g.look.follow = 0.24, -0.25, -0.16, 0.7
	onDesk(d, g.hands[2], 2, 0.72, 0.32, 0.03, 0.35)
	local roll = 0.62
	local turn = math.floor(t / roll)
	local quiet = turn % 5 == 4 -- после четырёх переборов пауза
	bend(g.curl[2], 0.2, 0.3)
	if not quiet and t > 0.6 then
		local at = t % roll
		for k = 2, 5 do
			local w = strike((at - (5 - k) * 0.095) / 0.24)
			g.curl[2][k] = 0.12 + 0.34 * w
		end
	end
	g.live = 3.4 -- пальцы быстрее остального тела
end

-- Чешет бороду, другая рука на столе.
function PLAY.scratch(d, g, t)
	PLAY.rest(d, g, t)
	g.lean, g.look.yaw, g.look.pitch, g.look.roll, g.look.follow = 0.12, 0.2, -0.05, 0.1, 0.35
	local h = g.hands[2]
	local rub = math.sin(t * 13) * 0.045 * math.clamp(t - 0.7, 0, 1)
	h.at = Vector3.new(0.40, d.seat + 2.42 + rub, -0.92)
	h.fingers, h.thumb = Vector3.new(-0.55, 0.72, 0.42), Vector3.new(-0.55, 0.1, 0.8)
	h.pole = Vector3.new(1.5, d.seat + 0.6, -1.3)
	bend(g.curl[2], 0.3, 0.42 + math.sin(t * 13) * 0.16)
	g.live = 2
end

-- Склонился над папкой: палец ведёт по строчкам.
function PLAY.read(d, g, t)
	PLAY.rest(d, g, t)
	g.lean, g.twist, g.look.yaw, g.look.pitch, g.look.follow = 0.36, 0.08, 0.05, -0.62, 0.12
	local line = t % 2.3
	local sweep = if line < 1.8 then line / 1.8 else 1 - (line - 1.8) / 0.5
	onDesk(d, g.hands[1], 1, -0.62 + sweep * 0.5, 0.62, 0.02, 0.1)
	onDesk(d, g.hands[2], 2, 0.8, 0.12, 0, 0.7)
	bend(g.curl[1], 0.5, 0.95)
	g.curl[1][2] = 0.08
	g.look.yaw = 0.18 - sweep * 0.3
end

-- Одной рукой стучит по клавишам ноутбука, смотрит в экран.
function PLAY.typing(d, g, t)
	PLAY.rest(d, g, t)
	g.lean, g.twist, g.look.yaw, g.look.pitch, g.look.follow = 0.28, -0.22, -0.62, -0.42, 0.1
	local drift = math.noise(t * 1.6, 11)
	onDesk(d, g.hands[2], 2, 1.18 + drift * 0.18, 0.5, 0.12, 0.05)
	bend(g.curl[2], 0.25, 0.3)
	if math.noise(t * 0.9, 4) > -0.25 then
		local beat = t * 5.2
		local finger = 2 + math.floor(math.noise(math.floor(beat) * 0.77, 6) * 2 + 2) % 4
		g.curl[2][finger] = 0.3 + 0.42 * strike(beat % 1)
	end
	g.live = 3
end

-- Потирает руки: пахнет выгодной сделкой.
function PLAY.rub(d, g, t)
	g.lean, g.twist, g.look.pitch, g.look.follow = 0.22, 0, -0.04, 1
	local slide = math.sin(t * 7.5) * 0.11
	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		local h = g.hands[i]
		h.at = Vector3.new(side * 0.13, d.top + 0.55, -d.edge + 0.12 + slide * side)
		h.fingers, h.thumb = Vector3.new(-side * 0.34, 0.22, -1), Vector3.new(-side * 0.1, 1, 0.2)
		h.pole = Vector3.new(side * 1.9, d.top - 0.4, 0)
		bend(g.curl[i], 0.1, 0.16)
	end
	g.live = 2.4
end

-- Откинулся в кресле, руки на животе, большие пальцы крутятся.
function PLAY.back(d, g, t)
	g.lean, g.twist = -0.16, math.noise(t * 0.25, 8) * 0.2
	g.look.yaw, g.look.pitch, g.look.follow = math.noise(t * 0.32, 1) * 1.1, 0.1 + math.noise(t * 0.28, 5) * 0.3, 0.45
	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		local h = g.hands[i]
		h.at = Vector3.new(side * 0.42, d.seat + 1.02 + i * 0.05, -0.88)
		h.fingers, h.thumb = Vector3.new(-side, -0.1, -0.28), Vector3.new(0, 1, -0.35)
		h.pole = Vector3.new(side * 1.7, d.seat + 0.4, 0.5)
		bend(g.curl[i], 0.2 + 0.3 * math.sin(t * 4 + i * math.pi), 0.42)
	end
	g.live = 1.6
end

-- Постукивает пальцем по столу: «деньги вперёд».
function PLAY.tap(d, g, t)
	PLAY.rest(d, g, t)
	g.lean, g.look.pitch, g.look.follow = 0.32, -0.02, 1
	local down = strike((t % 0.85) / 0.4)
	onDesk(d, g.hands[2], 2, 0.42, 0.45, 0.25 - down * 0.12, 0.12)
	bend(g.curl[2], 0.6, 1.15)
	g.curl[2][2] = 0.14
	g.live = 2.6
end

-- Разводит рукой: «ну, что тебе?»
function PLAY.shrug(d, g, t)
	PLAY.rest(d, g, t)
	g.lean, g.twist, g.look.roll, g.look.follow = 0.1, 0.1, 0.09, 1
	local open = math.sin(math.clamp(t / 0.9, 0, 1) * math.pi / 2)
	local h = g.hands[1]
	h.at = Vector3.new(-1.12 - 0.12 * open, d.top + 0.72 + math.sin(t * 2.6) * 0.06, -d.edge + 0.15)
	h.fingers, h.thumb = Vector3.new(-0.42, 0.22, -0.9), Vector3.new(-0.75, 0.55, 0.45)
	h.pole = Vector3.new(-1.9, d.top - 0.5, 0.5)
	bend(g.curl[1], 0.1, 0.32 + math.sin(t * 2.6) * 0.1)
	g.live = 1.5
end

-- ============================================================ расчёт

function DeskPose.new(model: Model, rig: Body.Rig, seed: number): Desk
	local d: Desk = {
		model = model,
		rig = rig,
		pose = Motion.pose(),
		options = {
			floor = number_(model, "FloorY", rig.root.Position.Y - 3) - rig.root.Position.Y,
			base = CFrame.identity,
			chest = nil,
			chestWeight = 0,
			head = nil,
			headWeight = 0,
			push = CFrame.identity,
			pushBody = 0,
			pushHead = 0,
			turn = 0,
			lift = { 0, 0 },
			slope = { CFrame.identity, CFrame.identity },
			hands = { target = {}, pole = { Vector3.zero, Vector3.zero }, weight = { 1, 1 } },
		},
		digits = { digits(model, "Left"), digits(model, "Right") },
		seat = number_(model, "SeatHeight", 1.42),
		top = number_(model, "DeskHeight", 2.75),
		edge = number_(model, "DeskEdge", 1.3),
		clock = 0,
		act = "rest",
		since = 0,
		lasts = 3,
		bag = {},
		now = goal(),
		goal = goal(),
		eyes = Vector3.zero,
		rng = Random.new(seed),
	}
	PLAY.rest(d, d.now, 0)
	return d
end

local function pick(d: Desk): string
	if #d.bag == 0 then
		for name in ACTS do
			if name ~= "rest" and name ~= d.act then
				table.insert(d.bag, name)
			end
		end
		table.sort(d.bag) -- порядок обхода таблицы не определён, перемешивание ниже
		d.rng:Shuffle(d.bag)
	end
	return table.remove(d.bag) :: string
end

function DeskPose.play(d: Desk, act: string)
	if ACTS[act] then
		d.act, d.since = act, 0
		d.lasts = d.rng:NextNumber(ACTS[act].min, ACTS[act].max)
	end
end

local function blend(a: number, b: number, w: number): number
	return a + (b - a) * w
end

function DeskPose.step(d: Desk, dt: number, distance: number, eye: Vector3)
	local rig, pose, o, now, g = d.rig, d.pose, d.options, d.now, d.goal
	d.clock += dt
	d.since += dt
	-- окно разговора просит жест: пришёл покупатель, продал, купил
	local asked = d.model:GetAttribute("DeskAct")
	if type(asked) == "string" then
		d.model:SetAttribute("DeskAct", nil)
		DeskPose.play(d, asked)
	end
	if d.since > d.lasts then
		-- между делами передышка
		DeskPose.play(d, if d.act == "rest" then pick(d) else "rest")
	end
	g.lean, g.twist, g.tilt, g.live = 0, 0, 0, 1
	g.look.yaw, g.look.pitch, g.look.roll, g.look.follow = 0, 0, 0, 1
	PLAY[d.act](d, g, d.since)

	-- поза догоняет цель: корпус медленно, кисти быстрее, пальцы ещё быстрее
	local slow, mid, quick = 1 - math.exp(-3.2 * dt), 1 - math.exp(-5.5 * g.live ^ 0.6 * dt), 1 - math.exp(-11 * g.live * dt)
	now.lean, now.twist, now.tilt = blend(now.lean, g.lean, slow), blend(now.twist, g.twist, slow), blend(now.tilt, g.tilt, slow)
	local look, want = now.look, g.look
	look.yaw, look.pitch, look.roll = blend(look.yaw, want.yaw, slow), blend(look.pitch, want.pitch, slow), blend(look.roll, want.roll, slow)
	look.follow = blend(look.follow, want.follow, slow)
	for i = 1, 2 do
		local a, b = now.hands[i], g.hands[i]
		a.at, a.pole = a.at:Lerp(b.at, mid), a.pole:Lerp(b.pole, mid)
		a.fingers, a.thumb = a.fingers:Lerp(b.fingers.Unit, mid), a.thumb:Lerp(b.thumb.Unit, mid)
		for k = 1, 5 do
			now.curl[i][k] = blend(now.curl[i][k], g.curl[i][k], quick)
		end
	end

	-- корпус и ноги
	local leg, floor = rig.leg, o.floor
	local breath = math.sin(d.clock * 1.5)
	local sole = (rig.ankle[1] + rig.ankle[2]) / 2
	local lean = now.lean + breath * 0.012 + math.noise(d.clock * 0.13, 2) * 0.05
	pose.hip = Vector3.new(math.noise(d.clock * 0.07, 9) * 0.05, d.seat + 0.42 - sole, 0.12) / leg
	pose.rot[1] = CFrame.Angles(-lean * 0.35 + 0.06, now.twist * 0.2, 0)
	pose.rot[2] = CFrame.Angles(-lean * 0.75, now.twist, now.tilt)
	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		-- время от времени покачивает носком
		local jig = math.clamp(math.noise(d.clock * 0.11, 20) * 4 - 0.6, 0, 1) * (i - 1) * math.max(0, math.sin(d.clock * 9)) * 0.05
		pose.ankle[i] = Vector3.new(side * 0.42, jig, -1.0 - (i - 1) * 0.12) / leg
		pose.knee[i] = Vector3.new(side * 0.2, 0.6, -1).Unit
		pose.rot[9 + i] = CFrame.Angles(jig * 2, -side * 0.2, 0)
	end

	-- голова: занятие ведёт взгляд, покупатель его перетягивает
	local aim = Vector3.new(look.yaw, look.pitch, 0)
	local seen = d.eyes
	local at = rig.root.CFrame:PointToObjectSpace(eye) - Vector3.new(0, d.seat + 2.75 + floor, 0)
	local side = math.atan2(-at.X, -at.Z)
	local wish = if distance < NEAR and math.abs(side) < 1.5
		then Vector3.new(math.clamp(side, -1.1, 1.1), math.clamp(math.atan2(at.Y, Vector2.new(at.X, at.Z).Magnitude), -0.5, 0.5), 1)
		else Vector3.new(seen.X, seen.Y, 0)
	seen = seen:Lerp(wish, 1 - math.exp(-3.5 * dt))
	d.eyes = seen
	local follow = seen.Z * look.follow
	aim = aim:Lerp(Vector3.new(seen.X, seen.Y, 0), follow)
	local idle = math.noise(d.clock * 0.4, 15) * 0.08
	pose.rot[3] = CFrame.identity
	o.head = CFrame.Angles(0, aim.X + idle, 0) * CFrame.Angles(aim.Y + breath * 0.008, 0, look.roll)
	o.headWeight = 0.92

	local _, chest = Body.trunk(rig, pose, o)

	-- кисти стоят в мире, а не висят на корпусе: стол не двигается. К высоте добавляется пол.
	local hands = o.hands :: Body.Hands
	for i = 1, 2 do
		local h = now.hands[i]
		local up = Vector3.new(0, floor, 0)
		hands.target[i] = Body.palm(rig, i, h.at + up, h.fingers, h.thumb)
		hands.pole[i] = h.pole + up
	end
	Body.arms(rig, pose, chest, hands)
	for i = 1, 2 do
		for k, finger in d.digits[i] do
			local curl = now.curl[i][k]
			for j, bone in finger.bones do
				-- у большого пальца первая кость почти не гнётся
				local share = if k == 1 then (if j == 1 then 0.4 else 0.9) else (if j == 1 then 1 elseif j == 2 then 0.95 else 0.6)
				bone.Transform = CFrame.fromAxisAngle(finger.axes[j], curl * share)
			end
		end
	end
end

DeskPose.ACTS = ACTS
return DeskPose
