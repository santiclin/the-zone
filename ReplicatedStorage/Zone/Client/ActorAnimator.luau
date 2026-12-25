--!strict
-- Анимация людей и мутантов. Только картинка: скорость и состояние приходят с сервера,
-- клиент сам проигрывает нужные движения тем, кто рядом.
local Collection = game:GetService("CollectionService")
local Run = game:GetService("RunService")

type Clip = { id: number, pace: number? } -- pace: скорость (studs/с), под которую снят шаг
type Set = { idle: Clip, walk: Clip, run: Clip }
-- Удар: клип играется от from до stop, в момент hit рука достаёт до цели. Скорость подбирается под замах сервера.
type Blow = { id: number, from: number, hit: number, stop: number }
type Actor = {
	model: Model,
	root: BasePart,
	set: Set,
	tracks: { [string]: AnimationTrack },
	animator: Animator,
	current: string,
	blow: Blow?,
	struck: number, -- os.clock() последнего замаха
	windup: number,
	watch: RBXScriptConnection?,
	spine: { bone: Bone, axis: Vector3 }?, -- корпус зверя для броска
	phase: number,
	bones: { Leg }?,
	hold: Hold?,
	joints: { Joint }, -- корпус и голова человека: их дёргает попадание
	flinch: Flinch?,
}
type Joint = { constraint: AnimationConstraint?, motor: Motor6D?, body: number, head: number } -- наклон в радианах
type Flinch = { at: number, direction: Vector3, headshot: boolean, twist: number }
-- оружие у корпуса: положение меняется от «наготове» к «прицел», кисти следуют за ним
-- ready и aim заданы от правого плеча. В покое оружие ходит вместе с корпусом, при стрельбе смотрит туда же, куда персонаж.
type Hold = {
	mount: Motor6D,
	torso: BasePart,
	shoulder: Attachment,
	ready: CFrame,
	aim: CFrame,
	single: boolean, -- пистолет: в покое в одной руке
	blend: number,
	laid: number,
	fired: number,
	moving: boolean,
	right: IKControl?,
	left: IKControl?,
	stance: { IKControl }, -- разворот корпуса и головы в стрелковой стойке
	elbow: Attachment, -- куда смотрит правый локоть
	made: { Instance },
}
-- role: "Leg" качается при ходьбе, "Bite" при атаке, "Tail" всегда
type Leg = { bone: Bone, axis: Vector3, side: number, joint: number, role: string }

local RANGE = 260
local STEP = 0.1

local SETS: { [string]: Set } = {
	-- оружие в руках
	Armed = {
		idle = { id = 118112333608412 },
		walk = { id = 114530401147918, pace = 8 },
		run = { id = 507767714, pace = 17 },
	},
	-- пистолет в опущенной руке: спокойная стойка, руки вдоль тела
	Sidearm = {
		idle = { id = 507766388 },
		walk = { id = 507777826, pace = 9 },
		run = { id = 507767714, pace = 17 },
	},
	-- мирные люди: торговцы, врач, бармен
	Calm = {
		idle = { id = 507766388 },
		walk = { id = 507777826, pace = 9 },
		run = { id = 507767714, pace = 17 },
	},
	-- сидит на месте: стандартная посадка R15
	Sit = {
		idle = { id = 2506281703 },
		walk = { id = 2506281703 },
		run = { id = 2506281703 },
	},
	-- медленные человекоподобные мутанты
	Shamble = {
		idle = { id = 616158929 },
		walk = { id = 616168032, pace = 7 },
		run = { id = 616163682, pace = 14 },
	},
	-- быстрые хищники
	Hunter = {
		idle = { id = 1083195517 },
		walk = { id = 1083178339, pace = 10 },
		run = { id = 1083216690, pace = 22 },
	},
}

local BLOWS: { [string]: Blow } = {
	mut_bloater = { id = 94904757804811, from = 0.75, hit = 1.38, stop = 1.9 },
	mut_crawler = { id = 118203758907665, from = 0.3, hit = 0.6, stop = 1.2 },
	mut_shade = { id = 118203758907665, from = 0.3, hit = 0.6, stop = 1.2 },
	mut_behemoth = { id = 93614818801151, from = 1.0, hit = 1.98, stop = 2.5 },
	mut_puppeteer = { id = 91430592950317, from = 1.2, hit = 1.5, stop = 1.9 },
}
-- посадка на землю у костра
local REST: Clip = { id = 100924597298211 }

local animations: { [number]: Animation } = {}
local function animation(id: number): Animation
	local found = animations[id]
	if found then
		return found
	end
	local made = Instance.new("Animation")
	made.AnimationId = "rbxassetid://" .. id
	animations[id] = made
	return made
end

local function legs(model: Model): { Leg }?
	local list: { Leg } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			local side = d:GetAttribute("GaitPhase")
			local axis = d:GetAttribute("GaitAxis")
			if type(side) == "number" and typeof(axis) == "Vector3" then
				table.insert(list, {
					bone = d,
					axis = axis,
					side = side,
					joint = tonumber(d:GetAttribute("GaitSwing")) or 0.5,
					role = tostring(d:GetAttribute("GaitRole") or "Leg"),
				})
			end
		end
	end
	return if #list > 0 then list else nil
end

local function reach(humanoid: Humanoid, model: Model, side: string, target: Attachment): IKControl?
	local hand = model:FindFirstChild(side .. "Hand")
	local arm = model:FindFirstChild(side .. "UpperArm")
	local grip = hand and hand:FindFirstChild(side .. "GripAttachment", true)
	if not (hand and arm and grip) then
		return nil
	end
	local ik = Instance.new("IKControl")
	ik.Name = side .. "HandHold"
	ik.Type = Enum.IKControlType.Transform
	ik.ChainRoot = arm
	ik.EndEffector = grip
	ik.Target = target
	ik.SmoothTime = 0.05
	ik.Priority = 5
	ik.Parent = humanoid
	return ik
end

-- Куда смотрят локти, в осях корпуса.
local ELBOW_RIGHT = Vector3.new(1.6, -2.4, 0.5)
local ELBOW_HANGING = Vector3.new(0.9, -0.4, 3) -- рука опущена: локоть назад
local ELBOW_LEFT = Vector3.new(-1, -3, -0.4)
-- Стрелковая стойка: левое плечо вперёд, голова смотрит на цель и чуть наклонена к прикладу.
local BLADE = CFrame.Angles(0, math.rad(-28), 0)
local CHEEK = CFrame.Angles(math.rad(-4), 0, math.rad(-7))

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

local function hold(humanoid: Humanoid, model: Model, root: BasePart): Hold?
	local weapon = model:FindFirstChild("Weapon")
	local handle = weapon and weapon:FindFirstChild("Handle")
	local mount = handle and handle:FindFirstChild("WeaponMount")
	local right = handle and handle:FindFirstChild("Right")
	local left = handle and handle:FindFirstChild("Left")
	if not (handle and mount and mount:IsA("Motor6D") and right and right:IsA("Attachment") and left and left:IsA("Attachment")) then
		return nil
	end
	local ready, aim = handle:GetAttribute("Ready"), handle:GetAttribute("Aim")
	if typeof(ready) ~= "CFrame" or typeof(aim) ~= "CFrame" then
		return nil
	end
	local torso = mount.Part0
	local shoulder = torso and torso:FindFirstChild("RightShoulderRigAttachment", true)
	if not (torso and shoulder and shoulder:IsA("Attachment")) then
		return nil
	end
	local single = handle:GetAttribute("Single") == true
	local made: { Instance } = {}
	local function spot(name: string, parent: BasePart, at: CFrame): Attachment
		local attachment = Instance.new("Attachment")
		attachment.Name = name
		attachment.CFrame = at
		attachment.Parent = parent
		table.insert(made, attachment)
		return attachment
	end
	local elbow = spot("RightElbowAim", torso, CFrame.new(if single then ELBOW_HANGING else ELBOW_RIGHT))
	local rightArm, leftArm = reach(humanoid, model, "Right", right), reach(humanoid, model, "Left", left)
	if rightArm then
		rightArm.Pole = elbow
		table.insert(made, rightArm)
	end
	if leftArm then
		leftArm.Pole = spot("LeftElbowAim", torso, CFrame.new(ELBOW_LEFT))
		leftArm.Weight = if single then 0 else 1
		table.insert(made, leftArm)
	end
	local stance: { IKControl } = {}
	local function turn(part: string, name: string, at: CFrame, priority: number)
		local body = model:FindFirstChild(part)
		if not body then
			return
		end
		local ik = Instance.new("IKControl")
		ik.Name = name
		ik.Type = Enum.IKControlType.Rotation
		ik.ChainRoot = body
		ik.EndEffector = body
		ik.Target = spot(name, root, at)
		ik.SmoothTime = 0.05
		ik.Priority = priority
		ik.Weight = 0
		ik.Enabled = false
		ik.Parent = humanoid
		table.insert(stance, ik)
		table.insert(made, ik)
	end
	if not single then
		turn("UpperTorso", "StanceBody", BLADE, 1)
		turn("Head", "StanceHead", CHEEK, 2)
	end
	-- Пределы плеча и кисти рассчитаны на падающее тело и не дают дотянуться до оружия.
	-- Снимаются только у клиента: падение считает сервер, у него пределы на месте.
	for _, d in model:GetDescendants() do
		if d:IsA("BallSocketConstraint") and (d.Name:find("Shoulder") or d.Name:find("Wrist")) then
			d.LimitsEnabled = false
		end
	end
	-- сервер хранит положения от центра корпуса, здесь они нужны от плеча
	local from = torso.CFrame:PointToObjectSpace(shoulder.WorldPosition) - Vector3.new(0, 0, shortfall(model))
	return {
		mount = mount,
		torso = torso,
		shoulder = shoulder,
		ready = ready - from,
		aim = aim - from,
		single = single,
		blend = 0,
		laid = 0,
		fired = 0,
		moving = true, -- первый кадр ставит оружие с поправкой на длину рук
		right = rightArm,
		left = leftArm,
		stance = stance,
		elbow = elbow,
		made = made,
	}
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

local function spots(model: Model): { Joint }
	local list: { Joint } = {}
	local function add(part: string, name: string, body: number, head: number)
		local holder = model:FindFirstChild(part)
		local joint = holder and holder:FindFirstChild(name)
		if joint and joint:IsA("AnimationConstraint") then
			table.insert(list, { constraint = joint, body = body, head = head })
		elseif joint and joint:IsA("Motor6D") then
			table.insert(list, { motor = joint, body = body, head = head })
		end
	end
	add("LowerTorso", "Root", 0.1, 0.05)
	add("UpperTorso", "Waist", 0.5, 0.3)
	add("Head", "Neck", 0.3, 0.85)
	return list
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

local function start()
	local actors: { [Model]: Actor } = {}

	local strike: (actor: Actor) -> ()
	local function track(actor: Actor, key: string, clip: Clip): AnimationTrack?
		local found = actor.tracks[key]
		if found or clip.id == 0 then
			return found
		end
		local made = actor.animator:LoadAnimation(animation(clip.id))
		made.Looped = key ~= "blow"
		made.Priority = if key == "blow" then Enum.AnimationPriority.Action else Enum.AnimationPriority.Movement
		actor.tracks[key] = made
		return made
	end

	function strike(actor: Actor)
		actor.struck = os.clock()
		local blow = actor.blow
		local camera = workspace.CurrentCamera
		if not (blow and camera) or (actor.root.Position - camera.CFrame.Position).Magnitude > RANGE then
			return
		end
		local swing = track(actor, "blow", { id = blow.id })
		if not swing or swing.Length == 0 then
			return -- клип ещё грузится
		end
		local speed = if actor.windup > 0 then (blow.hit - blow.from) / actor.windup else 1.4
		local mine = actor.struck
		swing:Play(0.08, 1, speed)
		swing.TimePosition = blow.from
		task.delay((blow.stop - blow.from) / speed, function()
			if actor.struck == mine then
				swing:Stop(0.25)
			end
		end)
	end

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
			while not (root and humanoid) and known(instance) do
				task.wait(0.4)
				root, humanoid = body(instance)
			end
			if root and humanoid then
				task.wait(0.15) -- остальные детали того же тела
				local deadline = os.clock() + 20
				while not complete(instance) and known(instance) and os.clock() < deadline do
					task.wait(0.2)
				end
			end
			waiting[instance] = nil
			if not (root and humanoid and known(instance) and root.Parent == instance) or actors[instance] then
				return
			end
			local name = instance:GetAttribute("Gait")
			local set = SETS[if type(name) == "string" then name else "Calm"]
			local existing = humanoid:FindFirstChildOfClass("Animator")
			local bones = legs(instance)
			if not bones and not set then
				return
			end
			local animator = existing or Instance.new("Animator")
			animator.Parent = humanoid
			local archetype = instance:GetAttribute("Archetype")
			local spine = if bones then instance:FindFirstChild("RigRoot", true) else nil
			local windup = instance:GetAttribute("ZoneWindup")
			local held = hold(humanoid, instance, root)
			if held and held.single and set == SETS.Armed then
				set = SETS.Sidearm
			end
			local actor: Actor = {
				model = instance,
				root = root,
				set = set or SETS.Calm,
				tracks = {},
				animator = animator,
				current = "",
				blow = if type(archetype) == "string" then BLOWS[archetype] else nil,
				struck = 0,
				windup = if type(windup) == "number" then windup else 0,
				watch = nil,
				spine = if bones and spine and spine:IsA("Bone") then { bone = spine, axis = bones[1].axis } else nil,
				phase = math.random() * 6,
				bones = bones,
				hold = held,
				joints = if bones then {} else spots(instance),
				flinch = nil,
			}
			actor.watch = instance:GetAttributeChangedSignal("ZoneStrike"):Connect(function()
				strike(actor)
			end)
			actors[instance] = actor
			if actor.blow then
				track(actor, "blow", { id = actor.blow.id }) -- загрузить заранее, иначе первый удар не виден
			end
		end)
	end
	local function remove(instance: Instance)
		local actor = actors[instance :: Model]
		if actor then
			if actor.watch then
				actor.watch:Disconnect()
			end
			for _, track in actor.tracks do
				track:Stop(0.25)
			end
			if actor.hold then
				for _, piece in actor.hold.made do
					piece:Destroy()
				end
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

	local function pose(actor: Actor, speed: number)
		local key = if speed < 1 then "idle" elseif speed < 13 then "walk" else "run"
		if actor.model:GetAttribute("ZoneState") == "Rest" then
			key = "rest"
		end
		local clip: Clip = if key == "rest" then REST else (actor.set :: any)[key]
		local fade = if key == "rest" or actor.current == "rest" then 0.6 else 0.25
		local now = track(actor, key, clip)
		if key ~= actor.current then
			local before = actor.tracks[actor.current]
			if before then
				before:Stop(fade)
			end
			if now then
				now:Play(fade)
			end
			actor.current = key
		end
		if now and clip.pace then
			now:AdjustSpeed(math.clamp(speed / clip.pace, 0.5, 1.8))
		end
	end

	local clock = 0
	Run.Heartbeat:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		clock += dt
		local tick = clock >= STEP
		if tick then
			clock = 0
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
			local distance = (actor.root.Position - eye).Magnitude
			if distance > RANGE then
				continue
			end
			local v = actor.root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local bones = actor.bones
			if bones then
				-- четвероногие: шаг считается по пройденному пути
				actor.phase += dt * (if speed < 1 then 1.4 else 3 + speed * 0.75)
				local swing = math.clamp(speed / 12, 0, 1)
				local pull = lunge(os.clock() - actor.struck, actor.windup)
				local head = if pull < 0 then -0.35 * pull else -0.45 * pull
				local spine = actor.spine
				if spine then
					local reach = if pull < 0 then 0.35 * pull else 0.9 * pull
					spine.bone.Transform = CFrame.new(spine.axis:Cross(Vector3.yAxis) * reach)
						* CFrame.fromAxisAngle(spine.axis, -0.12 * pull)
					local flinch = actor.flinch
					local w = if flinch then jolt(os.clock() - flinch.at) else 0
					if flinch and w > 0 then
						-- зверя сносит вбок, он проседает и мотает головой
						local rest = spine.bone.WorldCFrame
						local push = rest:VectorToObjectSpace(flinch.direction * 0.75 - Vector3.yAxis * 0.25)
						local roll = rest:VectorToObjectSpace(Vector3.yAxis:Cross(flinch.direction))
						spine.bone.Transform = CFrame.new(push * w) * CFrame.fromAxisAngle(roll, 0.5 * w) * spine.bone.Transform
						head += w * (0.7 + 0.25 * math.sin(flinch.at * 40))
						swing = math.max(swing, w * 0.8)
						actor.phase += dt * 14 * w
					end
				end
				for _, leg in bones do
					local a = if leg.role == "Leg"
						then math.sin(actor.phase + leg.side) * leg.joint * swing
						elseif leg.role == "Bite" then head + math.sin(actor.phase) * 0.05
						else math.sin(actor.phase * 0.7 + leg.side) * leg.joint
					leg.bone.Transform = CFrame.fromAxisAngle(leg.axis, a)
				end
			elseif tick then
				pose(actor, speed)
			end
			local held = actor.hold
			if held then
				local state = model:GetAttribute("ZoneState")
				local wanted = if state == "Attack" or state == "Cover" or (state == "Chase" and speed < 13) then 1 else 0
				local resting = state == "Rest"
				local laid = math.clamp(held.laid + (if resting then dt else -dt) * 2, 0, 1)
				local since = os.clock() - held.fired
				if math.abs(held.blend - wanted) > 0.002 or held.blend > 0.002 or laid > 0 or held.laid > 0 or since < 0.4 or speed > 1 or held.moving then
					held.moving = speed > 1
					held.blend += (wanted - held.blend) * (1 - math.exp(-9 * dt))
					local at = held.ready:Lerp(held.aim, held.blend)
					if since < 0.3 then
						-- отдача: приклад толкает в плечо, ствол подбрасывает
						local w = if since < 0.03 then since / 0.03 else (1 - (since - 0.03) / 0.27) ^ 2
						at *= CFrame.new(0, 0.02 * w, 0.2 * w) * CFrame.Angles(0.11 * w, 0, 0)
					end
					if speed > 1 then
						-- на ходу оружие качается в такт шагам
						local swing = math.clamp(speed / 16, 0, 1) * (1 - held.blend * 0.75)
						local beat = os.clock() * (6 + speed * 0.35)
						at *= CFrame.new(math.sin(beat) * 0.05 * swing, -math.abs(math.cos(beat)) * 0.06 * swing, 0)
							* CFrame.Angles(math.cos(beat * 2) * 0.03 * swing, math.sin(beat) * 0.06 * swing, 0)
					end
					local facing = held.torso.CFrame.Rotation:Lerp(actor.root.CFrame.Rotation, held.blend)
					at = held.torso.CFrame:ToObjectSpace(CFrame.new(held.shoulder.WorldPosition) * facing * at)
					if laid > 0 then
						-- у костра оружие лежит на земле справа, руки свободны
						local humanoid = model:FindFirstChildOfClass("Humanoid")
						local floor = -(actor.root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 1.6))
						local ground = actor.root.CFrame * CFrame.new(1.7, floor + 0.12, -0.3) * CFrame.Angles(0, 0.2, math.pi / 2)
						at = at:Lerp(held.torso.CFrame:ToObjectSpace(ground), laid)
					end
					held.mount.C0 = at
					if held.right then
						held.right.Weight = 1 - laid
					end
					if held.left then
						held.left.Weight = (1 - laid) * (if held.single then held.blend else 1)
					end
					if held.single then
						held.elbow.Position = ELBOW_HANGING:Lerp(ELBOW_RIGHT, held.blend)
					end
					for _, ik in held.stance do
						ik.Enabled = held.blend > 0.01
						ik.Weight = held.blend
					end
					held.laid = laid
				end
			end
		end
	end)

	-- Animator записывает позу до PreSimulation, поэтому рывок добавляется здесь, поверх любой анимации.
	Run.PreSimulation:Connect(function()
		local now = os.clock()
		for _, actor in actors do
			local flinch = actor.flinch
			if not flinch then
				continue
			end
			local w = jolt(now - flinch.at)
			if w <= 0 and now - flinch.at > FLINCH then
				actor.flinch = nil
				continue
			end
			local axis = Vector3.yAxis:Cross(flinch.direction)
			for _, spot in actor.joints do
				local constraint, motor = spot.constraint, spot.motor
				local anchor = constraint and constraint.Attachment0
				local base = motor and motor.Part0
				local frame = if anchor then anchor.WorldCFrame elseif base and motor then base.CFrame * motor.C0 else nil
				if frame then
					local lean = CFrame.fromAxisAngle(frame:VectorToObjectSpace(axis), (if flinch.headshot then spot.head else spot.body) * w)
					local turn = CFrame.fromAxisAngle(frame:VectorToObjectSpace(Vector3.yAxis), flinch.twist * spot.body * w)
					if constraint then
						constraint.Transform = lean * turn * constraint.Transform
					elseif motor then
						motor.Transform = lean * turn * motor.Transform
					end
				end
			end
		end
	end)

	-- Пуля попала: дёрнуть тело туда, куда она летела. Попадание сбоку ещё и разворачивает корпус.
	local function hit(model: Model, position: Vector3, direction: Vector3, headshot: boolean)
		local actor = actors[model]
		local flat = direction * Vector3.new(1, 0, 1)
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
