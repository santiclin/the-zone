--!strict
--!native
-- Анимация людей и мутантов. Только картинка: скорость и состояние приходят с сервера, клиент сам считает позы тем,
-- кто рядом. Шаг и бег смешиваются в одном цикле, длина шага подгоняется под скорость, ноги идут по ходу движения,
-- корпус смотрит туда, куда повёрнут персонаж. Позы: Motion (снятые движения), тело: Body, звери: BeastGait.
local Collection = game:GetService("CollectionService")
local Run = game:GetService("RunService")
local Motion = require(script.Parent.Motion)
local Body = require(script.Parent.Body)
local HandPose = require(script.Parent.HandPose)
local BeastGait = require(script.Parent.BeastGait)
local Ragdoll = require(script.Parent.Ragdoll)
local SeatPose = require(script.Parent.SeatPose)
local WoundPose = require(script.Parent.WoundPose)
local DeskPose = require(script.Parent.DeskPose)
local Steps = require(script.Parent.StepController)

-- creep и dash: шаг и бег со вскинутым оружием, left и right: бег боком, lower: от прицела до опущенного ствола
type Set = { idle: string, walk: string, run: string, creep: string?, dash: string?, left: string?, right: string?, lower: string? }
-- Удар: играется от from до stop, в момент hit рука достаёт до цели. Скорость подбирается под замах сервера.
-- start и finish — какой кусок снятого клипа лежит в MotionData.
type Blow = { clip: string, start: number, finish: number, from: number, hit: number, stop: number }
type Flinch = { at: number, direction: Vector3, headshot: boolean, twist: number }
-- оружие у корпуса: положение меняется от «наготове» к «прицел», кисти следуют за ним
-- ready и aim заданы от правого плеча. В покое оружие ходит вместе с корпусом, при стрельбе смотрит туда же, куда персонаж.
type Hold = {
	mount: Motor6D,
	shoulder: Vector3, -- правое плечо в осях корпуса
	ready: CFrame,
	aim: CFrame,
	single: boolean, -- пистолет: в покое в одной руке
	right: CFrame, -- места ладоней на оружии
	left: CFrame,
	trigger: Vector3?,
	palm: boolean, -- левая ладонь под цевьём
	fired: number,
}
type Actor = {
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	set: Set,
	rig: Body.Rig?,
	beast: BeastGait.Beast?,
	desk: DeskPose.Desk?, -- сидит в кресле за столом
	pose: Motion.Pose,
	hold: Hold?,
	hands: Body.Hands?,
	options: Body.Options,
	blow: Blow?,
	struck: number, -- os.clock() последнего замаха
	windup: number,
	watch: RBXScriptConnection?,
	flinch: Flinch?,
	-- движение
	velocity: Vector3, -- сглаженная скорость в осях корня
	push: Vector3, -- сглаженное ускорение
	phase: number,
	clock: number,
	going: number, -- 0 стоит, 1 идёт
	goingRate: number,
	heading: number, -- направление движения относительно взгляда
	hips: number, -- поворот таза при ходьбе боком
	hipsRate: number,
	side: number, -- 1: бежит боком, ноги из клипа бега боком
	sideRate: number,
	backward: boolean,
	yaw: number, -- видимый поворот тела: догоняет настоящий
	yawRate: number,
	floor: number, -- видимая высота пола в мире
	alert: number, -- 0 оружие опущено, 1 у плеча
	alertRate: number,
	alertUntil: number,
	resting: number,
	restingRate: number,
	down: number, -- 1: лежит раненый (WoundPose)
	downRate: number,
	seat: SeatPose.Seat?, -- куда сел: бревно или земля
	style: number, -- соседи у костра сидят по-разному
	stowed: boolean, -- пистолет убран под куртку
	look: Vector3, -- куда повёрнута голова: влево-вправо, вверх-вниз, насколько
	probe: number, -- когда снова проверить землю под стопами
	sole: { number }, -- самое низкое положение стопы
	raised: { number }, -- насколько высоко поднималась стопа с прошлого касания
	lift: { number },
	liftGoal: { number },
	slopeGoal: { CFrame },
	act: Act?, -- последнее занятие
	busy: number, -- 0 стоит без дела, 1 занят
	busyRate: number,
	debt: number, -- время, накопленное за пропущенные кадры
}

local RANGE = 260
local LOOK_RANGE = 15 -- ближе этого люди провожают игрока взглядом

local SETS: { [string]: Set } = {
	Armed = { idle = "mxIdle", walk = "mxWalk", run = "mxRun", creep = "mxCreep", dash = "mxCombatRun", left = "mxRunLeft", right = "mxRunRight", lower = "mxLower" },
	Sidearm = { idle = "idle", walk = "mxWalk", run = "mxCalmRun", creep = "mxCreep", dash = "mxCombatRun", left = "mxRunLeft", right = "mxRunRight", lower = "mxLower" },
	Calm = { idle = "idle", walk = "mxWalk", run = "mxCalmRun" },
	Shamble = { idle = "shambleIdle", walk = "shambleWalk", run = "shambleRun" },
	Hunter = { idle = "hunterIdle", walk = "hunterWalk", run = "hunterRun" },
}
local DESK_RANGE = 45 -- дальше хозяина за столом не видно: он в бункере

local CLAW: Blow = { clip = "blowClaw", start = 0, finish = 1.4, from = 0.3, hit = 0.6, stop = 1.2 }
local BLOWS: { [string]: Blow } = {
	mut_bloater = { clip = "blowBloater", start = 0.45, finish = 1.95, from = 0.75, hit = 1.38, stop = 1.9 },
	mut_crawler = CLAW,
	mut_shade = CLAW,
	mut_behemoth = { clip = "blowBehemoth", start = 0.5, finish = 2.8, from = 1.0, hit = 1.98, stop = 2.5 },
	mut_puppeteer = { clip = "blowPuppeteer", start = 0.5, finish = 1.95, from = 1.2, hit = 1.5, stop = 1.9 },
}

-- Куда смотрят локти, в осях корпуса.
local ELBOW_RIGHT = Vector3.new(1.6, -2.4, 0.5)
local ELBOW_HANGING = Vector3.new(0.9, -0.4, 3) -- рука опущена: локоть назад
local ELBOW_LEFT = Vector3.new(-1, -3, -0.4)
-- Стрелковая стойка: левое плечо вперёд, голова смотрит на цель и чуть наклонена к прикладу.
local BLADE = CFrame.Angles(math.rad(-6), math.rad(-28), 0)
local CHEEK = CFrame.Angles(math.rad(-4), 0, math.rad(-7))

-- Занятия персонажей карты (атрибут ZoneAct): куда идут кисти в осях корпуса, как наклонён корпус и голова.
type Act = { left: CFrame?, right: CFrame?, bend: number, head: number, drift: Vector3, pace: number }
local ACTS: { [string]: Act } = {
	-- руки над столом или над больным
	Work = { left = CFrame.new(-0.42, -1.45, -1.35), right = CFrame.new(0.42, -1.45, -1.4), bend = 0.3, head = -0.5, drift = Vector3.new(0.14, 0.07, 0.12), pace = 2.1 },
	-- левая держит блокнот, правая пишет
	Write = { left = CFrame.new(-0.3, -0.95, -1.05), right = CFrame.new(0.12, -0.85, -1.1), bend = 0.08, head = -0.45, drift = Vector3.new(0.07, 0.02, 0.03), pace = 7 },
	-- греет руки
	Warm = { left = CFrame.new(-0.35, -1.1, -1.45), right = CFrame.new(0.35, -1.1, -1.45), bend = 0.14, head = -0.3, drift = Vector3.new(0.05, 0.04, 0.05), pace = 1.6 },
	-- гарнитура у уха
	Radio = { right = CFrame.new(0.72, 0.55, -0.3), bend = 0.02, head = -0.1, drift = Vector3.new(0.01, 0.02, 0.01), pace = 1 },
	-- рука у подбородка
	Think = { right = CFrame.new(0.12, 0.12, -0.78), left = CFrame.new(0.35, -0.95, -0.72), bend = 0.03, head = -0.12, drift = Vector3.new(0.015, 0.02, 0.01), pace = 0.9 },
	-- кисти связаны за спиной
	Bound = { left = CFrame.new(-0.12, -1.55, 0.75), right = CFrame.new(0.12, -1.55, 0.8), bend = 0.1, head = -0.35, drift = Vector3.new(0.03, 0.02, 0.02), pace = 1.3 },
}

-- Всё ли тело вооружённого человека уже пришло на клиент. Без кисти или плеча рука осталась бы висеть мимо оружия.
local NEEDED: { [string]: { string } } = {
	UpperTorso = { "RightShoulderRigAttachment" },
	Head = {},
	LeftUpperArm = { "LeftShoulderRigAttachment", "LeftElbowRigAttachment" },
	LeftLowerArm = { "LeftWristRigAttachment" },
	LeftHand = { "LeftGripAttachment" },
	RightUpperArm = { "RightShoulderRigAttachment", "RightElbowRigAttachment" },
	RightLowerArm = { "RightWristRigAttachment" },
	RightHand = { "RightGripAttachment" },
}
local function complete(model: Model): boolean
	if model:GetAttribute("ZoneWeapon") == nil then
		return true
	end
	for part, names in NEEDED do
		local limb = model:FindFirstChild(part)
		if not limb then
			return false
		end
		for _, name in names do
			if not limb:FindFirstChild(name, true) then
				return false
			end
		end
	end
	local weapon = model:FindFirstChild("Weapon")
	local handle = weapon and weapon:FindFirstChild("Handle")
	local mount = handle and handle:FindFirstChild("WeaponMount")
	return handle ~= nil
		and handle:FindFirstChild("Right") ~= nil
		and handle:FindFirstChild("Left") ~= nil
		and mount ~= nil
		and mount:IsA("Motor6D")
		and mount.Part0 ~= nil
end

-- Насколько руки короче тех, под которые подобраны положения оружия.
local ARM = 1.8
local function shortfall(model: Model): number
	local function at(part: string, name: string): Vector3?
		local limb = model:FindFirstChild(part)
		local spot = limb and limb:FindFirstChild(name, true)
		return if spot and spot:IsA("Attachment") then spot.WorldPosition else nil
	end
	local shoulder = at("LeftUpperArm", "LeftShoulderRigAttachment")
	local elbow = at("LeftUpperArm", "LeftElbowRigAttachment")
	local wrist = at("LeftLowerArm", "LeftWristRigAttachment")
	local grip = at("LeftHand", "LeftGripAttachment")
	if not (shoulder and elbow and wrist and grip) then
		return 0
	end
	return math.clamp(ARM - (elbow - shoulder).Magnitude - (wrist - elbow).Magnitude - (grip - wrist).Magnitude, 0, 0.3)
end

-- Пределы плеча и кисти рассчитаны на падающее тело и не дают дотянуться до оружия.
-- Снимаются у живого только на клиенте, Ragdoll возвращает их.
local function loosen(model: Model, free: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BallSocketConstraint") then
			d.LimitsEnabled = not free
		end
	end
end

local function hold(model: Model): Hold?
	local weapon = model:FindFirstChild("Weapon")
	local handle = weapon and weapon:FindFirstChild("Handle")
	local mount = handle and handle:FindFirstChild("WeaponMount")
	local right = handle and handle:FindFirstChild("Right")
	local left = handle and handle:FindFirstChild("Left")
	if not (handle and mount and mount:IsA("Motor6D") and right and right:IsA("Attachment") and left and left:IsA("Attachment")) then
		return nil
	end
	local trigger = handle:FindFirstChild("Trigger")
	local ready, aim = handle:GetAttribute("Ready"), handle:GetAttribute("Aim")
	local torso = mount.Part0
	local shoulder = torso and torso:FindFirstChild("RightShoulderRigAttachment", true)
	if typeof(ready) ~= "CFrame" or typeof(aim) ~= "CFrame" or not (torso and shoulder and shoulder:IsA("Attachment")) then
		return nil
	end
	local place = torso.CFrame:PointToObjectSpace(shoulder.WorldPosition)
	-- сервер хранит положения от центра корпуса, здесь они нужны от плеча
	local from = place - Vector3.new(0, 0, shortfall(model))
	return {
		mount = mount,
		shoulder = place,
		ready = ready - from,
		aim = aim - from,
		single = handle:GetAttribute("Single") == true,
		right = right.CFrame,
		left = left.CFrame,
		trigger = if trigger and trigger:IsA("Attachment") then trigger.Position else nil,
		palm = handle:GetAttribute("Palm") == true,
		fired = 0,
	}
end

-- Пальцы на оружии, без него свободны.
local function grasp(model: Model, rig: Body.Rig, held: Hold?)
	if held and held.trigger then
		HandPose.hold(model, rig.grips, { right = held.right, trigger = held.trigger, palm = held.palm })
	else
		HandPose.free(model)
	end
end

-- Рывок от пули: резкий толчок и плавный возврат. 0..1
local FLINCH = 0.55
local function jolt(elapsed: number): number
	if elapsed >= FLINCH then
		return 0
	elseif elapsed < 0.05 then
		return elapsed / 0.05
	end
	local k = 1 - (elapsed - 0.05) / (FLINCH - 0.05)
	return k * k * (3 - 2 * k)
end

-- Бросок зверя: −1 отвёл голову назад, +1 достал до цели.
local function lunge(elapsed: number, windup: number): number
	local back = math.max(windup, 0.12)
	if elapsed < back * 0.6 then
		return -math.sin(elapsed / (back * 0.6) * math.pi / 2)
	elseif elapsed < back then
		return -1 + 2 * (elapsed - back * 0.6) / (back * 0.4)
	elseif elapsed < back + 0.4 then
		return 1 - (elapsed - back) / 0.4
	end
	return 0
end

local function wrap(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

local FLAT = Vector3.new(1, 0, 1)
local JOG = 7.5 -- быстрее этого бегут: ствол опущен, шаги тяжёлые

local STEP_POSE, SIDE_POSE = Motion.pose(), Motion.pose() -- черновики шага, общие для всех
local function blend(pose: Motion.Pose, other: Motion.Pose, weight: number)
	pose.hip = pose.hip:Lerp(other.hip, weight)
	for i = 1, 11 do
		pose.rot[i] = pose.rot[i]:Lerp(other.rot[i], weight)
	end
	for i = 1, 2 do
		pose.ankle[i] = pose.ankle[i]:Lerp(other.ankle[i], weight)
		pose.knee[i] = pose.knee[i]:Lerp(other.knee[i], weight)
	end
end

local function start()
	local actors: { [Model]: Actor } = {}

	-- ============================================================ человек

	local ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Exclude
	ground.RespectCanCollide = true

	-- Неровность земли под стопами. Только вблизи: два луча на персонажа десять раз в секунду.
	local function feel(actor: Actor, now: number, floor: number)
		if now < actor.probe then
			return
		end
		actor.probe = now + 0.09
		local rig = actor.rig :: Body.Rig
		for i = 1, 2 do
			local a = actor.pose.ankle[i] * rig.leg
			local spot = actor.root.CFrame * Vector3.new(a.X, 0, a.Z - 0.12)
			local hit = workspace:Raycast(Vector3.new(spot.X, floor + 1.6, spot.Z), Vector3.new(0, -3, 0), ground)
			if hit and hit.Normal.Y > 0.6 then
				actor.liftGoal[i] = math.clamp(hit.Position.Y - floor, -0.8, 0.9)
				local normal = actor.root.CFrame:VectorToObjectSpace(hit.Normal)
				local axis = Vector3.yAxis:Cross(normal)
				actor.slopeGoal[i] = if axis.Magnitude > 0.02 then CFrame.fromAxisAngle(axis.Unit, math.asin(math.min(axis.Magnitude, 0.6))) else CFrame.identity
			else
				actor.liftGoal[i], actor.slopeGoal[i] = 0, CFrame.identity
			end
		end
	end

	local function person(actor: Actor, dt: number, now: number, distance: number, eye: Vector3)
		local rig = actor.rig :: Body.Rig
		local root, set, pose, o = actor.root, actor.set, actor.pose, actor.options
		actor.clock += dt
		local state = actor.model:GetAttribute("ZoneState")

		-- скорость и ускорение без дрожания сети
		local velocity = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity) * FLAT
		if root.Anchored then
			velocity = Vector3.zero
		end
		local before = actor.velocity
		actor.velocity = before:Lerp(velocity, 1 - math.exp(-9 * dt))
		actor.push = actor.push:Lerp((actor.velocity - before) / dt, 1 - math.exp(-6 * dt))
		local speed = actor.velocity.Magnitude

		-- видимый поворот плавно догоняет настоящий, но не отстаёт больше чем на полоборота корпуса
		local yaw = select(2, root.CFrame:ToOrientation())
		local wanted = actor.yaw + wrap(yaw - actor.yaw)
		actor.yaw, actor.yawRate = Motion.damp(actor.yaw, actor.yawRate, wanted, 0.16, dt)
		local lag = math.clamp(actor.yaw - wanted, -1.1, 1.1)
		actor.yaw = wanted + lag

		-- пол: на ступенях и при посадке тело не прыгает
		local floor = root.Position.Y - root.Size.Y / 2 - rig.humanoid.HipHeight
		if math.abs(actor.floor - floor) > 2.5 then
			actor.floor = floor
		end
		actor.floor += (floor - actor.floor) * (1 - math.exp(-11 * dt))

		-- оружие вскидывают быстро, опускают нехотя
		local fighting = state == "Attack" or state == "Cover" or (state == "Chase" and speed < JOG)
		if fighting then
			actor.alertUntil = now + 1.4
		end
		local raise = if actor.hold and (fighting or (now < actor.alertUntil and speed < JOG)) then 1 else 0
		actor.alert, actor.alertRate = Motion.damp(actor.alert, actor.alertRate, raise, if raise == 1 then 0.2 else 0.45, dt)
		local alert = math.clamp(actor.alert, 0, 1)
		actor.resting, actor.restingRate = Motion.damp(actor.resting, actor.restingRate, if state == "Rest" then 1 else 0, 0.55, dt)
		local resting = math.clamp(actor.resting, 0, 1)
		actor.down, actor.downRate = Motion.damp(actor.down, actor.downRate, if state == "Down" then 1 else 0, if state == "Down" then 0.3 else 0.5, dt)
		local down = math.clamp(actor.down, 0, 1)
		local low = math.max(resting, down)
		if actor.hold and not actor.hold.mount.Parent then -- оружие отобрали
			actor.hold = nil
			actor.set = SETS.Calm
			set = actor.set
		end

		-- шаг
		local leg = rig.leg
		local walk, run = Motion.clip(set.walk), Motion.clip(set.run)
		local walkSpeed = walk.speed * leg
		local creep = if set.creep then Motion.clip(set.creep) else nil
		if creep then
			walkSpeed += (creep.speed * leg - walkSpeed) * alert
		end
		local dash = if set.dash then Motion.clip(set.dash) else nil
		local runSpeed, runLength = run.speed, run.length
		if dash then
			runSpeed += (dash.speed - runSpeed) * alert
			runLength += (dash.length - runLength) * alert
		end
		-- боком ноги целиком из своего клипа, поэтому и длина шага считается по нему
		local side = math.clamp(actor.side, 0, 1)
		local walkLength = walk.length + (runLength - walk.length) * side
		walkSpeed += (runSpeed * leg - walkSpeed) * side
		local share, rate, stride = Motion.gait(speed, walkSpeed, runSpeed * leg, walkLength, runLength)
		-- боком и спиной шагают чаще и короче
		local short = 1 - 0.35 * math.min(math.abs(actor.hips), 1) - (if actor.backward then 0.12 else 0)
		rate /= short
		stride *= short
		-- поворот на месте: переступает, а не вертится как флюгер
		local pivoting = math.clamp((math.abs(actor.yawRate) - 0.5) / 2, 0, 1) * (1 - math.clamp(speed / 3, 0, 1))
		local go = math.max(Motion.smooth(speed, 0.35, 2.2), pivoting * 0.75) * (1 - low)
		actor.going, actor.goingRate = Motion.damp(actor.going, actor.goingRate, go, 0.18, dt)
		local going = math.clamp(actor.going, 0, 1)
		actor.phase = (actor.phase + dt * rate) % 1
		if speed > 0.6 then
			actor.heading = math.atan2(-actor.velocity.X, -actor.velocity.Z)
		end
		local turn, backward = Motion.hips(actor.heading, actor.backward)
		actor.backward = backward
		if speed < 0.6 then
			turn = 0
		end
		-- вбок с оружием: таз смотрит вперёд, ноги шагают в сторону
		local aside = if set.left then Motion.smooth(math.abs(math.sin(actor.heading)), 0.72, 0.95) * Motion.smooth(speed, 1.5, 3) else 0
		actor.side, actor.sideRate = Motion.damp(actor.side, actor.sideRate, aside, 0.18, dt)
		turn *= 1 - side
		-- на бегу вперёд таз не выворачивается
		actor.hips, actor.hipsRate = Motion.damp(actor.hips, actor.hipsRate, turn, 0.2, dt)

		local idleClip = Motion.clip(set.idle)
		Motion.mix(pose, idleClip, actor.clock / idleClip.length, 1)
		if set.lower and alert > 0 then
			-- вскидывает и опускает одним движением: клип прокручивается вслед за оружием
			Motion.mix(pose, Motion.clip(set.lower), 1 - alert, Motion.smooth(alert, 0, 0.35))
		end
		if going > 0.001 then
			-- сначала собрать шаг целиком, потом подмешать к стойке: иначе стопы скользят
			local step = STEP_POSE
			Motion.mix(step, walk, actor.phase, 1)
			if creep and alert > 0 then
				Motion.mix(step, creep, actor.phase, alert)
			end
			if share > 0 then
				Motion.mix(step, run, actor.phase, share * (1 - (if dash then alert else 0)))
				if dash and alert > 0 then
					Motion.mix(step, dash, actor.phase, share * alert)
				end
			end
			-- ширина шага — от таза, длина — вдоль движения: опорная стопа не едет по земле
			local spin = CFrame.Angles(0, actor.hips, 0)
			local along = if speed > 0.3 then actor.velocity / speed else Vector3.zero
			for i = 1, 2 do
				step.ankle[i] = Motion.tread(step.ankle[i], walk.way, along, stride, spin)
			end
			local sideways = if actor.heading > 0 then set.left else set.right
			if side > 0.01 and sideways then
				local clip, other = Motion.clip(sideways), SIDE_POSE
				Motion.mix(other, clip, actor.phase, 1)
				for i = 1, 2 do
					other.ankle[i] = Motion.tread(other.ankle[i], clip.way, along, stride, CFrame.identity)
				end
				blend(step, other, side)
			end
			for i = 1, 2 do
				local at = step.ankle[i]
				-- стопа поднялась и снова пошла вниз до конца: шаг слышен
				local peak = actor.raised[i]
				if at.Y > peak then
					actor.raised[i] = at.Y
				elseif peak - at.Y > 0.05 and at.Y <= actor.sole[i] + 0.012 then
					actor.raised[i] = at.Y
					if going > 0.4 and speed > 1 then
						Steps.other(root, floor, distance, speed > JOG)
					end
				end
				actor.sole[i] = math.min(actor.sole[i] + 0.0004, at.Y)
			end
			blend(pose, step, going)
		end
		if resting > 0.001 then
			local seat = actor.seat
			if not seat then
				seat = SeatPose.find(root, floor)
				actor.seat = seat
			end
			SeatPose.apply(pose, rig, seat :: SeatPose.Seat, actor.style, actor.clock, resting)
		elseif actor.seat then
			actor.seat = nil
		end
		if down > 0.001 then
			WoundPose.apply(pose, rig, actor.clock, down)
		end
		-- дыхание и перенос веса: стоящие рядом не повторяют друг друга
		local calm = (1 - going) * (1 - low)
		local breath = math.sin(actor.clock * 1.7)
		pose.hip += Vector3.new(math.sin(actor.clock * 0.43) * 0.025, breath * 0.004 - 0.006, 0) * calm * (1 - alert * 0.7)
		pose.rot[2] *= CFrame.Angles(breath * 0.012 + math.noise(actor.clock * 0.2, 5) * 0.03 * calm, math.noise(actor.clock * 0.16, 1) * 0.12 * calm * (1 - alert), 0)

		-- удар мутанта
		local blow = actor.blow
		if blow then
			local pace = if actor.windup > 0 then (blow.hit - blow.from) / actor.windup else 1.4
			local t = blow.from + (now - actor.struck) * pace
			if t < blow.stop then
				local w = Motion.smooth(t, blow.from, blow.from + 0.12 * pace) * (1 - Motion.smooth(t, blow.stop - 0.3 * pace, blow.stop))
				local clip = Motion.clip(blow.clip)
				local feet = { pose.ankle[1], pose.ankle[2] }
				Motion.mix(pose, clip, (t - blow.start) / (blow.finish - blow.start), w)
				if going > 0.5 then -- бьёт на ходу: ноги продолжают шаг
					pose.ankle[1], pose.ankle[2] = feet[1], feet[2]
				end
			end
		end

		-- наклон: при разгоне вперёд, при торможении назад, в повороте внутрь
		local lean = math.clamp(-actor.push.Z * 0.0055, -0.13, 0.15)
		local tilt = math.clamp(actor.push.X * 0.004, -0.1, 0.1)
		local bank = math.clamp(actor.yawRate * speed * 0.009, -0.16, 0.16)
		o.base = CFrame.Angles(0, lag, 0) * CFrame.Angles(-lean, 0, bank - tilt)
		o.floor = actor.floor - root.Position.Y
		-- корень на склоне не наклоняется, поэтому высоты пола достаточно

		local near = distance < 75 and low < 0.5
		if near then
			feel(actor, now, floor)
		end
		for i = 1, 2 do
			local goal = if near then actor.liftGoal[i] else 0
			actor.lift[i] += (goal - actor.lift[i]) * (1 - math.exp(-10 * dt))
			o.lift[i] = actor.lift[i]
			o.slope[i] = o.slope[i]:Lerp(if near then actor.slopeGoal[i] else CFrame.identity, 1 - math.exp(-8 * dt))
		end

		o.turn = actor.hips * going
		o.chest, o.chestWeight = BLADE, if actor.hold and not actor.hold.single then alert else 0

		-- голова: в бою смотрит на цель, в покое провожает игрока
		local look = actor.look
		local aimed = Vector3.zero
		if distance < LOOK_RANGE and alert < 0.5 and not blow then
			local at = root.CFrame:PointToObjectSpace(eye) - Vector3.new(0, 1.5, 0)
			local sideways = math.atan2(-at.X, -at.Z)
			if math.abs(sideways) < 1.45 then
				aimed = Vector3.new(math.clamp(sideways, -1.05, 1.05), math.clamp(math.atan2(at.Y, (at * FLAT).Magnitude), -0.5, 0.5), 1)
			end
		end
		look = look:Lerp(if aimed.Z > 0 then aimed else Vector3.new(look.X, look.Y, 0), 1 - math.exp(-4 * dt))
		actor.look = look
		if look.Z > 0.01 then
			pose.rot[2] *= CFrame.Angles(0, look.X * 0.22 * look.Z, 0)
		end
		if alert > look.Z then
			o.head, o.headWeight = CHEEK, alert
		else
			o.head, o.headWeight = CFrame.Angles(0, look.X, 0) * CFrame.Angles(look.Y, 0, 0), look.Z * 0.85
		end

		-- рывок от пули
		o.pushBody, o.pushHead = 0, 0
		local flinch = actor.flinch
		if flinch then
			local w = jolt(now - flinch.at)
			if w <= 0 and now - flinch.at > FLINCH then
				actor.flinch = nil
			else
				local away = root.CFrame:VectorToObjectSpace(flinch.direction)
				o.push = CFrame.fromAxisAngle(Vector3.yAxis:Cross(away), 1) * CFrame.Angles(0, flinch.twist, 0)
				o.pushBody = w * (if flinch.headshot then 0.25 else 0.45)
				o.pushHead = w * (if flinch.headshot then 0.85 else 0.35)
				pose.hip += away * 0.09 * w - Vector3.new(0, 0.05 * w, 0)
			end
		end

		-- занятие персонажа карты: наклон корпуса и взгляд на руки
		local doing = actor.model:GetAttribute("ZoneAct")
		local act = if type(doing) == "string" and not actor.hold then ACTS[doing] else nil
		if act then
			actor.act = act
		end
		actor.busy, actor.busyRate = Motion.damp(actor.busy, actor.busyRate, if act then 1 else 0, 0.4, dt)
		local busy = math.clamp(actor.busy, 0, 1) * (1 - going)
		local duty = actor.act
		if duty and busy > 0.01 then
			pose.rot[1] = CFrame.Angles(-duty.bend * 0.4 * busy, 0, 0) * pose.rot[1]
			pose.rot[2] = CFrame.Angles(-duty.bend * 0.6 * busy, 0, 0) * pose.rot[2]
			local glance = math.noise(actor.clock * 0.35, 9) * 0.5
			o.head = (o.head or CFrame.identity):Lerp(CFrame.Angles(0, glance, 0) * CFrame.Angles(duty.head, 0, 0), busy)
			o.headWeight = math.max(o.headWeight, busy * 0.9)
		end

		local pelvis, chest = Body.trunk(rig, pose, o)

		local held, hands = actor.hold, actor.hands
		if held and hands then
			local at = held.ready:Lerp(held.aim, alert)
			local since = now - held.fired
			if since < 0.3 then
				-- отдача: приклад толкает в плечо, ствол подбрасывает
				local w = if since < 0.03 then since / 0.03 else (1 - (since - 0.03) / 0.27) ^ 2
				at *= CFrame.new(0, 0.02 * w, 0.2 * w) * CFrame.Angles(0.11 * w, 0, 0)
			end
			-- на ходу оружие качается в такт шагам, стоя — вместе с дыханием
			local swing = going * (0.6 + 0.8 * share) * (1 - alert * 0.7)
			local beat = actor.phase * 2 * math.pi
			at *= CFrame.new(math.sin(beat) * 0.05 * swing, -math.abs(math.cos(beat)) * 0.05 * swing + breath * 0.008, 0)
				* CFrame.Angles(math.cos(beat * 2) * 0.03 * swing + breath * 0.006, math.sin(beat) * 0.06 * swing, 0)
			local facing = chest.Rotation:Lerp(o.base.Rotation, alert)
			local handle = CFrame.new(chest * held.shoulder) * facing * at
			if resting > 0 then
				-- у костра автомат лежит на коленях
				if not held.single then
					handle = handle:Lerp(SeatPose.lap(rig, chest), resting)
				end
			end
			if down > 0 then
				handle = handle:Lerp(WoundPose.gun(o.floor), down)
			end
			-- а пистолет убран, руки свободны
			local stowed = held.single and resting > 0.4
			if stowed ~= actor.stowed then
				actor.stowed = stowed
				grasp(actor.model, rig, if stowed then nil else held)
				local weapon = held.mount.Parent and held.mount.Parent.Parent
				local parts: { Instance } = if weapon then weapon:GetDescendants() else {}
				for _, part in parts do
					if part:IsA("BasePart") then
						part.LocalTransparencyModifier = if stowed then 1 else 0
					end
				end
			end
			held.mount.C0 = chest:ToObjectSpace(handle)
			hands.target[1], hands.target[2] = handle * held.left, handle * held.right
			if resting > 0.001 and not held.single then
				local left, right = SeatPose.rest(rig, handle, held.left.Position, held.right.Position)
				hands.target[1] = (hands.target[1] :: CFrame):Lerp(left, resting)
				hands.target[2] = (hands.target[2] :: CFrame):Lerp(right, resting)
			end
			hands.weight[1] = if held.single then alert else 1
			hands.weight[2] = 1
			hands.pole[1] = chest * ELBOW_LEFT
			hands.pole[2] = chest * (if held.single then ELBOW_HANGING:Lerp(ELBOW_RIGHT, alert) else ELBOW_RIGHT)
		elseif hands then
			hands.weight[1], hands.weight[2] = 0, 0
			if duty and busy > 0.01 then
				for i = 1, 2 do
					local goal = if i == 1 then duty.left else duty.right
					if goal then
						-- кисти движутся вразнобой и с остановками
						local beat = actor.clock * duty.pace + i * 2.1
						local rest = math.clamp(math.noise(actor.clock * 0.4, i * 7) * 2 + 0.7, 0.1, 1)
						local drift = duty.drift * Vector3.new(math.sin(beat), math.sin(beat * 1.7 + 1), math.cos(beat * 0.8)) * rest
						hands.target[i] = chest * CFrame.new(drift) * goal
						hands.weight[i] = busy
					end
				end
				hands.pole[1] = chest * Vector3.new(-1.7, -2.2, 0.8)
				hands.pole[2] = chest * Vector3.new(1.7, -2.2, 0.8)
			end
		end
		if hands and resting > 0.001 then
			if not (held and not held.single) and duty ~= ACTS.Bound then
				local left, right = SeatPose.hands(rig, actor.style, actor.clock)
				for i, goal in { left, right } do
					local from = hands.target[i]
					hands.target[i] = if from and held then from:Lerp(goal, resting) else goal
					hands.weight[i] += (1 - hands.weight[i]) * resting
				end
			end
			-- локти наружу и вниз, к бёдрам
			local wide = if held and not held.single then 1.5 else 2.2
			hands.pole[1] = hands.pole[1]:Lerp(chest * Vector3.new(-wide, -1.8, 0.4), resting)
			hands.pole[2] = hands.pole[2]:Lerp(chest * Vector3.new(wide, -1.8, 0.4), resting)
		end
		if hands and down > 0.001 then
			local left, right = WoundPose.hands(rig, chest, o.floor, actor.clock, 1 - Motion.smooth(distance, 16, 26))
			for i, goal in { left, right } do
				local from = hands.target[i]
				hands.target[i] = if from then from:Lerp(goal, down) else goal
				hands.weight[i] += (1 - hands.weight[i]) * down
			end
			hands.pole[1] = hands.pole[1]:Lerp(chest * Vector3.new(-2, -1, 1.6), down)
			hands.pole[2] = hands.pole[2]:Lerp(chest * Vector3.new(2, -1.9, 0), down)
		end
		Body.arms(rig, pose, chest, hands)
		return pelvis
	end

	-- ============================================================ учёт

	local waiting: { [Instance]: boolean } = {}
	local function body(instance: Model): (BasePart?, Humanoid?)
		local root = instance:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then root else nil, instance:FindFirstChildOfClass("Humanoid")
	end

	-- Тело убитого тоже остаётся на карте, но метку с него снимают.
	local function known(instance: Instance): boolean
		return instance.Parent ~= nil and (instance:HasTag("Zone_Npc") or instance:HasTag("Zone_Actor"))
	end

	local function add(instance: Instance)
		if not instance:IsA("Model") or actors[instance] or waiting[instance] then
			return
		end
		waiting[instance] = true
		task.spawn(function()
			-- Тело далёкого персонажа приходит, только когда игрок подойдёт: ждать его сколько понадобится.
			local root, humanoid = body(instance)
			local gait = instance:GetAttribute("Gait")
			local function ready(): boolean
				return if gait == "Beast" then true else complete(instance) and instance:FindFirstChild("LeftFoot") ~= nil and instance:FindFirstChild("RightFoot") ~= nil
			end
			while not (root and humanoid) and known(instance) do
				task.wait(0.4)
				root, humanoid = body(instance)
			end
			local rig: Body.Rig?, beast: BeastGait.Beast? = nil, nil
			if root and humanoid then
				task.wait(0.15) -- остальные детали того же тела
				local deadline = os.clock() + 20
				while known(instance) and os.clock() < deadline do
					if ready() then
						if gait == "Beast" then
							beast = BeastGait.build(instance, root)
						else
							rig = Body.build(instance, root, humanoid)
						end
						if rig or beast then
							break
						end
					end
					task.wait(0.2)
				end
			end
			waiting[instance] = nil
			if not (root and humanoid and known(instance) and root.Parent == instance) or actors[instance] then
				return
			end
			if not (rig or beast) then
				return
			end
			local archetype = instance:GetAttribute("Archetype")
			local windup = instance:GetAttribute("ZoneWindup")
			local held = if rig then hold(instance) else nil
			local set = SETS[if type(gait) == "string" then gait else "Calm"] or SETS.Calm
			if held and set == SETS.Calm then
				set = SETS.Armed
			end
			if held and held.single and set == SETS.Armed then
				set = SETS.Sidearm
			elseif not held and set == SETS.Armed then
				set = SETS.Calm
			end
			if rig then
				loosen(instance, true)
			end
			if rig then
				grasp(instance, rig, held)
			end
			local actor: Actor = {
				model = instance,
				root = root,
				humanoid = humanoid,
				set = set,
				rig = rig,
				beast = beast,
				desk = if rig and gait == "Sit" then DeskPose.new(instance, rig, #instance.Name) else nil,
				pose = Motion.pose(),
				hold = held,
				hands = if rig then { target = {}, pole = { Vector3.zero, Vector3.zero }, weight = { 0, 0 } } else nil,
				act = nil,
				busy = 0,
				busyRate = 0,
				options = {
					floor = 0,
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
					hands = nil,
				},
				blow = if type(archetype) == "string" then BLOWS[archetype] else nil,
				struck = -100,
				windup = if type(windup) == "number" then windup else 0,
				watch = nil,
				flinch = nil,
				velocity = Vector3.zero,
				push = Vector3.zero,
				phase = math.random(),
				clock = math.random() * 40,
				going = 0,
				goingRate = 0,
				heading = 0,
				hips = 0,
				hipsRate = 0,
				side = 0,
				sideRate = 0,
				backward = false,
				yaw = select(2, root.CFrame:ToOrientation()),
				yawRate = 0,
				floor = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight,
				alert = 0,
				alertRate = 0,
				alertUntil = 0,
				resting = if instance:GetAttribute("ZoneState") == "Rest" then 1 else 0,
				restingRate = 0,
				down = if instance:GetAttribute("ZoneState") == "Down" then 1 else 0,
				downRate = 0,
				seat = nil,
				style = #instance.Name % 3,
				stowed = false,
				look = Vector3.zero,
				probe = 0,
				raised = { 0, 0 },
				sole = { 1, 1 },
				lift = { 0, 0 },
				liftGoal = { 0, 0 },
				slopeGoal = { CFrame.identity, CFrame.identity },
				debt = math.random() * 0.05,
			}
			actor.watch = instance:GetAttributeChangedSignal("ZoneStrike"):Connect(function()
				actor.struck = os.clock()
			end)
			actors[instance] = actor
		end)
	end
	local parting: { [Instance]: Vector3 } = {} -- скорость, с которой персонаж двигался, когда его убрали
	local function remove(instance: Instance)
		local actor = actors[instance :: Model]
		if actor then
			local velocity = if actor.rig then actor.root.CFrame:VectorToWorldSpace(actor.velocity) else actor.root.AssemblyLinearVelocity
			parting[instance] = velocity
			task.delay(1, function()
				parting[instance] = nil
			end)
			if actor.watch then
				actor.watch:Disconnect()
			end
			if actor.rig then
				loosen(actor.model, false)
			end
			actors[instance :: Model] = nil
		end
	end
	for _, tag in { "Zone_Npc", "Zone_Actor" } do
		Collection:GetInstanceAddedSignal(tag):Connect(add)
		Collection:GetInstanceRemovedSignal(tag):Connect(remove)
		for _, instance in Collection:GetTagged(tag) do
			add(instance)
		end
	end

	-- Убитый: сначала остаётся в последней позе, потом падает.
	Ragdoll.start()
	local function dead(instance: Instance)
		if not instance:IsA("Model") then
			return
		end
		remove(instance)
		local velocity = parting[instance]
		if velocity then
			Ragdoll.fall(instance, velocity, true)
			return
		end
		task.spawn(function() -- тело пришло вместе с местностью
			while instance.Parent and not (body(instance)) do
				task.wait(0.5)
			end
			task.wait(0.5)
			if instance.Parent then
				Ragdoll.fall(instance, Vector3.zero, false)
			end
		end)
	end
	Collection:GetInstanceAddedSignal("Zone_Corpse"):Connect(dead)
	for _, instance in Collection:GetTagged("Zone_Corpse") do
		dead(instance)
	end

	-- Позы пишутся перед расчётом физики: в этот же кадр тело уже стоит как надо.
	local listed = 0
	Run.PreSimulation:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye, ahead = camera.CFrame.Position, camera.CFrame.LookVector
		local now = os.clock()
		if now - listed > 2 then
			listed = now
			local skip: { Instance } = {}
			local folder = workspace:FindFirstChild("ZoneNpcs")
			local me = game:GetService("Players").LocalPlayer
			if folder then
				table.insert(skip, folder)
			end
			if me and me.Character then
				table.insert(skip, me.Character)
			end
			-- персонажи карты стоят не в ZoneNpcs: без этого стопа ловит собственную ногу и поднимается на неё
			for model in actors do
				table.insert(skip, model)
			end
			ground.FilterDescendantsInstances = skip
		end
		for model, actor in actors do
			if not model.Parent then
				remove(model)
				continue
			elseif actor.root.Parent ~= model then
				-- тело выгрузилось вместе с местностью: подключиться заново, когда вернётся
				remove(model)
				add(model)
				continue
			end
			local offset = actor.root.Position - eye
			local distance = offset.Magnitude
			if distance > RANGE or (actor.desk and distance > DESK_RANGE) then
				continue
			end
			-- далёкие и те, кто за спиной, считаются реже
			actor.debt += dt
			local hidden = distance > 14 and offset:Dot(ahead) < distance * 0.25
			local pause = if hidden then 0.12 elseif distance > 170 then 0.06 elseif distance > 95 then 0.03 else 0
			if actor.debt < pause then
				continue
			end
			local step = math.min(actor.debt, 0.15)
			actor.debt = 0
			local beast = actor.beast
			if beast then
				local v = actor.root.AssemblyLinearVelocity * FLAT
				local flinch, w, away = actor.flinch, 0, Vector3.zero
				if flinch then
					w = jolt(now - flinch.at)
					away = actor.root.CFrame:VectorToObjectSpace(flinch.direction)
					if now - flinch.at > FLINCH then
						actor.flinch = nil
					end
				end
				BeastGait.step(beast, step, v.Magnitude, lunge(now - actor.struck, actor.windup), w, away)
			elseif actor.desk then
				DeskPose.step(actor.desk, step, distance, eye)
			elseif actor.rig then
				person(actor, step, now, distance, eye)
			end
		end
	end)

	-- Пуля попала: дёрнуть тело туда, куда она летела. Попадание сбоку ещё и разворачивает корпус.
	local function hit(model: Model, position: Vector3, direction: Vector3, headshot: boolean)
		local actor = actors[model]
		local flat = direction * FLAT
		if not actor or flat.Magnitude < 0.05 then
			return
		end
		flat = flat.Unit
		local arm = position - actor.root.Position
		local twist = math.clamp(arm.Z * flat.X - arm.X * flat.Z, -0.8, 0.8)
		actor.flinch = { at = os.clock(), direction = flat, headshot = headshot, twist = twist }
	end
	-- Выстрел из точки origin: отдача у того, чей ствол там.
	local function shot(origin: Vector3)
		local best: Hold?, near = nil, 5
		for _, actor in actors do
			local held = actor.hold
			if held then
				local distance = (actor.root.Position - origin).Magnitude
				if distance < near then
					best, near = held, distance
				end
			end
		end
		if best then
			best.fired = os.clock()
		end
	end

	return { hit = hit, shot = shot }
end

return { start = start }
