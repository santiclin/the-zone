--!strict
-- Анимация людей и мутантов. Только картинка: скорость и состояние приходят с сервера,
-- клиент сам проигрывает нужные движения тем, кто рядом.
local Collection = game:GetService("CollectionService")
local Run = game:GetService("RunService")

type Clip = { id: number, pace: number? } -- pace: скорость (studs/с), под которую снят шаг
type Set = { idle: Clip, walk: Clip, run: Clip, act: Clip? } -- act: удар, у него pace задаёт темп
type Actor = {
	model: Model,
	root: BasePart,
	set: Set,
	tracks: { [string]: AnimationTrack },
	animator: Animator,
	current: string,
	acting: boolean,
	phase: number,
	bones: { Leg }?,
	hold: Hold?,
}
-- оружие у корпуса: положение меняется от «наготове» к «прицел», кисти следуют за ним
type Hold = { mount: Motor6D, ready: CFrame, aim: CFrame, blend: number, arms: { IKControl } }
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
		act = { id = 522635514, pace = 0.55 },
	},
	-- быстрые хищники
	Hunter = {
		idle = { id = 1083195517 },
		walk = { id = 1083178339, pace = 10 },
		run = { id = 1083216690, pace = 22 },
		act = { id = 522635514, pace = 0.85 },
	},
}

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

local function hold(humanoid: Humanoid, model: Model): Hold?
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
	local arms: { IKControl } = {}
	for side, target in { Right = right, Left = left } :: { [string]: Attachment } do
		local ik = reach(humanoid, model, side, target)
		if ik then
			table.insert(arms, ik)
		end
	end
	-- Пределы плеча и кисти рассчитаны на падающее тело и не дают дотянуться до оружия.
	-- Снимаются только у клиента: падение считает сервер, у него пределы на месте.
	for _, d in model:GetDescendants() do
		if d:IsA("BallSocketConstraint") and (d.Name:find("Shoulder") or d.Name:find("Wrist")) then
			d.LimitsEnabled = false
		end
	end
	return { mount = mount, ready = ready, aim = aim, blend = 0, arms = arms }
end

local function start()
	local actors: { [Model]: Actor } = {}

	local function add(instance: Instance)
		if not instance:IsA("Model") or actors[instance] then
			return
		end
		task.spawn(function()
			local root = instance:WaitForChild("HumanoidRootPart", 10)
			local humanoid = instance:FindFirstChildOfClass("Humanoid")
			if not (root and root:IsA("BasePart") and humanoid and instance.Parent) then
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
			actors[instance] = {
				model = instance,
				root = root,
				set = set or SETS.Calm,
				tracks = {},
				animator = animator,
				current = "",
				acting = false,
				phase = math.random() * 6,
				bones = bones,
				hold = hold(humanoid, instance),
			}
		end)
	end
	local function remove(instance: Instance)
		local actor = actors[instance :: Model]
		if actor then
			for _, track in actor.tracks do
				track:Stop(0.25)
			end
			if actor.hold then
				for _, ik in actor.hold.arms do
					ik:Destroy()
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

	local function track(actor: Actor, key: string, clip: Clip): AnimationTrack?
		local found = actor.tracks[key]
		if found or clip.id == 0 then
			return found
		end
		local made = actor.animator:LoadAnimation(animation(clip.id))
		made.Looped = true
		made.Priority = if key == "act" then Enum.AnimationPriority.Action else Enum.AnimationPriority.Movement
		actor.tracks[key] = made
		return made
	end

	local function pose(actor: Actor, speed: number)
		local key = if speed < 1 then "idle" elseif speed < 13 then "walk" else "run"
		local clip: Clip = (actor.set :: any)[key]
		local now = track(actor, key, clip)
		if key ~= actor.current then
			local before = actor.tracks[actor.current]
			if before then
				before:Stop(0.25)
			end
			if now then
				now:Play(0.25)
			end
			actor.current = key
		end
		if now and clip.pace then
			now:AdjustSpeed(math.clamp(speed / clip.pace, 0.5, 1.8))
		end
		local act = actor.set.act
		local acting = act ~= nil and actor.model:GetAttribute("ZoneState") == "Attack"
		if act and acting ~= actor.acting then
			actor.acting = acting
			local overlay = track(actor, "act", act)
			if overlay then
				if acting then
					overlay:Play(0.2, 1, act.pace or 1)
				else
					overlay:Stop(0.3)
				end
			end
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
				actors[model] = nil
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
				local bite = if model:GetAttribute("ZoneState") == "Attack" then 1 else 0
				for _, leg in bones do
					local a = if leg.role == "Leg"
						then math.sin(actor.phase + leg.side) * leg.joint * swing
						elseif leg.role == "Bite" then math.sin(os.clock() * 11 + leg.side) * leg.joint * bite + math.sin(actor.phase) * 0.05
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
				if math.abs(held.blend - wanted) > 0.002 then
					held.blend += (wanted - held.blend) * (1 - math.exp(-9 * dt))
					held.mount.C0 = held.ready:Lerp(held.aim, held.blend)
				end
			end
		end
	end)
end

return { start = start }
