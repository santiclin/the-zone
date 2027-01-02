--!strict
-- Оружие в руках от первого лица: сборка по ViewModels, руки, движения из ViewClips, отдача, вспышка.
local RunService = game:GetService("RunService")
local Models = require(script.Parent.ViewModels)
local Items = require(script.Parent.Parent.Shared.Items)
local Hands = require(script.Parent.ViewHands)
local Clips = require(script.Parent.ViewClips)
local Fx = require(script.Parent.Fx)
local Scope = require(script.Parent.ScopeController)

type Mods = { [string]: string }
type Look = { color: Color3, material: Enum.Material, transparency: number? }
type Built = { part: BasePart, group: string, offset: CFrame }
type Lens = { plate: BasePart, mark: ImageLabel, offset: CFrame }
type Rig = {
	spec: Models.Spec,
	parts: { BasePart },
	built: { Built },
	frames: { CFrame },
	muzzle: Vector3,
	muzzleGroup: string,
	sight: number,
	quiet: boolean,
	scope: BasePart?,
	scopeParts: { BasePart },
	scoped: boolean,
	scopeZoom: number?,
	reticle: string?,
	eye: number?,
	magGrip: Models.Grip?,
	lens: Lens?,
}

local LENS = Vector2.new(0.192, 0.166)
local RETICLE = "116544283826256"
local PIXELS = 1600 -- точек на stud у стекла прицела

local LOOKS: { [string]: Look } = {
	steel = { color = Color3.fromRGB(66, 70, 68), material = Enum.Material.Metal },
	dark = { color = Color3.fromRGB(32, 34, 33), material = Enum.Material.SmoothPlastic },
	blade = { color = Color3.fromRGB(142, 146, 144), material = Enum.Material.Metal },
	wood = { color = Color3.fromRGB(74, 50, 34), material = Enum.Material.Wood },
	brass = { color = Color3.fromRGB(150, 120, 66), material = Enum.Material.Metal },
	shell = { color = Color3.fromRGB(112, 32, 26), material = Enum.Material.Plastic },
	cloth = { color = Color3.fromRGB(72, 70, 54), material = Enum.Material.Fabric },
	glass = { color = Color3.fromRGB(130, 170, 160), material = Enum.Material.Glass, transparency = 0.82 },
	mark = { color = Color3.fromRGB(255, 70, 50), material = Enum.Material.Neon },
}
-- Что происходит с игроком в этом кадре.
export type View = {
	active: boolean,
	aim: number, -- 0..1
	phase: number, -- фаза шага
	travel: number, -- 0..1, насколько игрок идёт
	sprint: boolean,
	crouch: boolean,
	reduced: boolean, -- без покачиваний
	ammo: number, -- патронов в магазине
}

-- локти относительно камеры
local ELBOW_R = Vector3.new(0.95, -1.25, 0.75)
local ELBOW_L = Vector3.new(-0.75, -1.45, 0.2)
local OPEN = { 8, 10, 6, 6, 8, 5, 8, 10, 6, 12, 14, 8, 0, 4, 6, 0, 0 }
local CLOSED = { 52, 62, 34, 58, 66, 38, 62, 70, 40, 64, 70, 40, 14, 22, 26, 0, 0 }
local PUMP = { { t = 0.2, at = "pumpBack" }, { t = 0.42, at = "pumpFront" } }
local WARM = ColorSequence.new(Color3.fromRGB(255, 226, 168), Color3.fromRGB(255, 138, 52))
local COLD = ColorSequence.new(Color3.fromRGB(214, 240, 255), Color3.fromRGB(70, 140, 255))
local ALONG = CFrame.Angles(0, math.pi / 2, 0) -- цилиндр Roblox лежит вдоль X

-- Готовые сетки оружия и рук. CFrame каждой детали записан относительно начала координат оружия.
local function meshes(name: string): { BasePart }
	local zone = script.Parent and script.Parent.Parent
	local assets = zone and zone:FindFirstChild("WorldAssets")
	local weapons = assets and assets:FindFirstChild("ViewWeapons")
	local folder = weapons and (weapons:FindFirstChild(name) or weapons:FindFirstChild(Items.base(name)))
	local list: { BasePart } = {}
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(list, child)
			end
		end
	end
	return list
end

-- Марка коллиматора: картинка на невидимой пластине у стекла, края обрезает сама пластина.
local function reticle(parent: Instance, offset: CFrame): Lens
	local plate = Instance.new("Part")
	plate.Name = "Reticle"
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanTouch = false
	plate.CanQuery = false
	plate.CastShadow = false
	plate.Transparency = 1
	plate.Size = Vector3.new(LENS.X, LENS.Y, 0.002)
	plate.Parent = parent
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS
	gui.LightInfluence = 0
	gui.Brightness = 3
	gui.ClipsDescendants = true
	gui.Parent = plate
	local mark = Instance.new("ImageLabel")
	mark.BackgroundTransparency = 1
	mark.AnchorPoint = Vector2.one / 2
	mark.Image = "rbxassetid://" .. RETICLE
	mark.ImageColor3 = Color3.fromRGB(255, 52, 34)
	mark.Parent = gui
	return { plate = plate, mark = mark, offset = offset }
end

local function build(id: string, mods: Mods, parent: Instance): Rig?
	local spec = Models.find(id)
	if not spec then
		return nil
	end
	local rig: Rig = {
		spec = spec,
		parts = {},
		built = {},
		frames = {},
		muzzle = spec.muzzle,
		muzzleGroup = if spec.hinge then "barrel" else "body",
		sight = spec.sight,
		quiet = spec.quiet == true,
		scopeParts = {},
		scoped = false,
	}
	local function add(look: string, size: Vector3, offset: CFrame, group: string, cylinder: boolean?): BasePart
		local style = LOOKS[look]
		local part = Instance.new("Part")
		part.Name = group
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Color = style.color
		part.Material = style.material
		part.Transparency = style.transparency or 0
		if cylinder then
			part.Shape = Enum.PartType.Cylinder
		end
		part.Size = size
		part.Parent = parent
		table.insert(rig.parts, part)
		table.insert(rig.built, { part = part :: BasePart, group = group, offset = offset })
		return part
	end
	local function place(piece: Models.Piece, origin: Vector3): BasePart
		local offset = CFrame.new(origin + piece.p) * CFrame.Angles(math.rad(piece.tilt or 0), 0, 0)
		return add(piece.m, piece.s, if piece.tube then offset * ALONG else offset, piece.g, piece.tube)
	end
	local function mesh(source: BasePart, offset: CFrame, group: string): BasePart
		local part = source:Clone()
		part.Name = group
		part.Parent = parent
		table.insert(rig.parts, part)
		table.insert(rig.built, { part = part, group = group, offset = offset })
		return part
	end
	local drum = mods.Magazine ~= nil and Models.fittings[mods.Magazine] ~= nil and spec.mag ~= nil
	local ready = meshes(id)
	for _, piece in ready do
		if piece.Name == "stock" then
			continue -- приклад у плеча, за камерой: виден только у персонажей
		end
		local optic = piece.Name == "scope"
		if not ((drum or spec.rounds) and piece.Name == "mag") and not (optic and mods.Sight) then
			local part = mesh(piece, piece.CFrame, if optic then "body" else piece.Name)
			if optic then
				rig.scope = part
			end
		end
	end
	if spec.rounds then
		for _, piece in spec.rounds do
			place(piece, Vector3.zero)
		end
	end
	for _, piece in spec.parts do
		if #ready == 0 and piece.g ~= "stock" and not (drum and piece.g == "mag") then
			place(piece, Vector3.zero)
		end
	end
	local shapes: { [string]: BasePart } = {}
	for _, shape in meshes("Fittings") do
		shapes[shape.Name] = shape
	end
	for _, modId in mods do
		local fitting = Models.fittings[modId]
		if not fitting then
			continue
		end
		local origin = if fitting.slot == "Muzzle"
			then spec.muzzle
			elseif fitting.slot == "Sight" then spec.rail
			elseif fitting.slot == "Underbarrel" then spec.underbarrel
			else spec.mag
		if not origin then
			continue
		end
		local own = fitting.on and fitting.on[Items.base(id)]
		local shape = shapes[if own then own.mesh else fitting.mesh]
		if shape then
			local p = mesh(shape, CFrame.new(origin) * shape.CFrame, fitting.group)
			if fitting.scoped then
				table.insert(rig.scopeParts, p)
			end
		else
			for _, piece in fitting.parts do
				local p = place(piece, origin)
				if fitting.scoped then
					table.insert(rig.scopeParts, p)
				end
			end
		end
		if fitting.scoped then
			rig.scoped = true
			rig.scopeZoom = fitting.zoom
			rig.reticle = fitting.reticle
		end
		local glass = fitting.lens and shapes[fitting.lens]
		if glass then
			local offset = CFrame.new(origin) * glass.CFrame
			mesh(glass, offset, fitting.group)
			rig.lens = reticle(parent, CFrame.new(offset.Position)) -- сетка из GLB развёрнута, пластина нет
		end
		local length = if own then own.length else fitting.length
		if length then
			rig.muzzle -= Vector3.zAxis * length
		end
		rig.eye = fitting.eye or rig.eye
		local hold = fitting.hold
		if hold then
			rig.magGrip = { p = origin + hold.p, f = hold.f, n = hold.n, c = hold.c }
		end
		if fitting.aim then
			rig.sight = origin.Y + fitting.aim
		end
		rig.quiet = rig.quiet or fitting.quiet == true
	end
	rig.frames = table.create(#rig.parts, CFrame.identity)
	return rig
end

-- Движок собирает материал детали, когда она впервые попадает в кадр, и до этого ствол белый.
-- Поэтому копии всех стволов всегда стоят в кадре: мелкие и почти прозрачные.
local function warm()
	local zone = script.Parent and script.Parent.Parent
	local assets = zone and zone:WaitForChild("WorldAssets", 30)
	local weapons = assets and assets:WaitForChild("ViewWeapons", 30)
	local camera = workspace.CurrentCamera
	if not (weapons and camera) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "ZoneWarmWeapons"
	local parts: { BasePart } = {}
	for _, source in weapons:GetDescendants() do
		if source:IsA("MeshPart") and source:FindFirstChildOfClass("SurfaceAppearance") then
			local part = source:Clone()
			part.Size = part.Size * (0.12 / math.max(part.Size.X, part.Size.Y, part.Size.Z))
			part.Transparency = 0.98
			part.CastShadow = false
			part.Parent = folder
			table.insert(parts, part)
		end
	end
	folder.Parent = camera
	-- марка прицела должна быть готова к первому прицеливанию
	local mark = Instance.new("ImageLabel")
	mark.Image = "rbxassetid://" .. RETICLE
	task.spawn(function()
		game:GetService("ContentProvider"):PreloadAsync({ mark })
		mark:Destroy()
	end)
	local frames: { CFrame } = table.create(#parts)
	RunService.RenderStepped:Connect(function()
		local at = camera.CFrame
		for i = 1, #parts do
			frames[i] = at * CFrame.new((i - #parts / 2) * 0.14, -0.9, -2)
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

local function new(cue: ((string, string?) -> ())?)
	local sound: (string, string?) -> () = cue or function(_: string, _: string?) end
	task.spawn(warm)
	local model = Instance.new("Model")
	model.Name = "ZoneViewModel"
	local flash = Instance.new("Part")
	flash.Name = "Flash"
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanTouch = false
	flash.CanQuery = false
	flash.CastShadow = false
	flash.Size = Vector3.one * 0.05
	flash.Transparency = 1
	flash.Parent = model
	local burst = Instance.new("ParticleEmitter")
	burst.Texture = Fx.FLASH
	burst.Color = WARM
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0.5) })
	burst.Transparency = NumberSequence.new(0.1, 1)
	burst.Lifetime = NumberRange.new(0.04, 0.07)
	burst.Rotation = NumberRange.new(0, 360)
	burst.Speed = NumberRange.new(4, 9)
	burst.SpreadAngle = Vector2.new(12, 12)
	burst.EmissionDirection = Enum.NormalId.Front
	burst.LightEmission = 1
	burst.LockedToPart = true
	burst.Enabled = false
	burst.Parent = flash
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = Fx.PUFF
	smoke.Color = ColorSequence.new(Color3.fromRGB(150, 148, 142))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1.1) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.78), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(0.5, 0.9)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.Speed = NumberRange.new(1.5, 3)
	smoke.Acceleration = Vector3.new(0, 1.4, 0)
	smoke.EmissionDirection = Enum.NormalId.Front
	smoke.Enabled = false
	smoke.Parent = flash
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 120)
	light.Range = 14
	light.Brightness = 3
	light.Enabled = false
	light.Parent = flash

	local rig: Rig? = nil
	local key = ""
	local right, left = Hands.new("R", model), Hands.new("L", model)

	-- предмет в левой руке при броске: болт или граната
	local thrown: { [string]: { part: BasePart, offset: CFrame } } = {}
	local inHand = "Bolt"
	local assets = game:GetService("ReplicatedStorage"):FindFirstChild("ViewWeapons", true)
	local looks = assets and assets:FindFirstChild("Thrown")
	for _, look in if looks then looks:GetChildren() else {} do
		for i, piece in look:GetChildren() do
			if piece:IsA("BasePart") then
				local part = piece:Clone()
				part.Name = "Thrown"
				part.CastShadow = false
				part.Transparency = 1
				part.Parent = model
				thrown[look.Name .. i] = { part = part, offset = piece.CFrame }
			end
		end
	end

	local clip: Clips.Clip? = nil -- что играет сейчас
	local clock, duration = 0, 1 -- секунды
	local heard = 0 -- сколько звуков набора уже прозвучало
	local after: (() -> ())? = nil -- что сделать по окончании
	local busyUntil = 0
	local stowed, hidden = false, false -- руки заняты вещью: ствол убирают, потом его не видно
	local idle, inspectAt = 0, 18
	local slash = 0
	local sinceShot = 9
	local pumped = #PUMP -- сколько щелчков помпы уже прозвучало после выстрела
	local flare = 0
	local breech = CFrame.identity
	local turns, turned = 0, 0 -- барабан: сколько камор пройдено и сколько показано
	local running, lowered = 0, 0
	local lastLook: CFrame? = nil
	local lagX, lagY = 0, 0
	local fall, speedY = 0, 0
	-- отдача: назад, вверх, вбок, крен. Пружины с затуханием
	local recoil = { x = { 0, 0, 0, 0 }, v = { 0, 0, 0, 0 } }

	local function start(next: Clips.Clip?, seconds: number, done: (() -> ())?)
		clip, clock, duration, after, heard = next, 0, math.max(seconds, 0.05), done, 0
	end

	local function equip(id: string, mods: Mods)
		local names = {}
		for slot, mod in mods do
			table.insert(names, slot .. "=" .. mod)
		end
		table.sort(names)
		local wanted = id .. "|" .. table.concat(names, ",")
		if wanted == key or clip == Clips.holster then
			return
		end
		local function swap()
			key = wanted
			if rig then
				for _, part in rig.parts do
					part:Destroy()
				end
			end
			rig = build(id, mods, model)
			turns, turned = 0, 0
			local cold = rig ~= nil and rig.spec.cold == true
			burst.Color = if cold then COLD else WARM
			light.Color = if cold then Color3.fromRGB(120, 190, 255) else Color3.fromRGB(255, 200, 120)
		end
		-- Насадку меняют в рюкзаке: заново доставать оружие нужно только при смене самого оружия.
		if key:match("^[^|]*") == id then
			swap()
			return
		end
		local function draw()
			swap()
			start(Clips.draw, 0.55)
		end
		if rig then
			start(Clips.holster, 0.22, draw)
		else
			draw()
		end
	end

	local a, b, c, d = {}, {}, {}, {} -- буферы для кадров
	local function offset(keys: Clips.Keys?, t: number, buffer: { number }, pivot: Vector3): CFrame
		if not keys then
			return CFrame.identity
		end
		local k = Clips.sample(keys, t, buffer)
		return CFrame.new(pivot + Vector3.new(k[1], k[2], k[3]))
			* CFrame.fromOrientation(math.rad(k[4]), math.rad(k[5]), math.rad(k[6]))
			* CFrame.new(-pivot)
	end

	local function update(camera: Camera, dt: number, view: View, id: string, mods: Mods)
		if view.active and not stowed then
			equip(id, mods)
		end
		local current = if hidden then nil else rig
		if not view.active or not current then
			model.Parent = nil
			flare, lastLook = 0, nil
			if not view.active and clip ~= Clips.holster and clip ~= Clips.draw then
				clip = nil
			end
			return
		end
		if model.Parent ~= camera then
			model.Parent = camera
		end
		dt = math.min(dt, 0.1)
		local spec = current.spec
		local aim, calm = view.aim, if view.reduced then 0 else 1
		clock += dt
		sinceShot += dt
		flare = math.max(0, flare - dt)

		local playing = clip
		if playing and clock >= duration then
			local done = after
			clip, after, playing = nil, nil, nil
			if done then
				done()
				if hidden then
					model.Parent = nil
					return
				end
				playing = clip
				current = rig or current
				spec = current.spec
			end
		end
		local t = math.clamp(clock / duration, 0, 1)
		if playing and playing.sounds then
			local cue = playing.sounds[heard + 1]
			if cue and t >= cue.t then
				heard += 1
				sound(cue.at, (key:match("^[^|]*")))
			end
		end

		-- долго стоим без дела: осмотреть оружие
		if playing or aim > 0.05 or view.travel > 0.05 or sinceShot < 4 then
			idle = 0
		else
			idle += dt
			if idle > inspectAt and calm == 1 and not spec.melee then
				idle, inspectAt = 0, 22 + math.random() * 20
				start(Clips.inspect, 4.2)
			end
		end
		if playing == Clips.inspect and (aim > 0.05 or view.travel > 0.3) then
			clip, playing = nil, nil
		end

		-- ствол отстаёт от взгляда и догоняет его
		local look = camera.CFrame
		if rig and (rig.scope or rig.scoped) and view.aim > Scope.FROM then
			look -= look.UpVector * 6 -- глаз у окуляра: оружие видно только через прицел, то есть не видно
		end
		if lastLook then
			local pitch, yaw = lastLook:ToObjectSpace(look):ToOrientation()
			lagX = math.clamp(lagX - yaw * 0.55, -0.16, 0.16)
			lagY = math.clamp(lagY - pitch * 0.55, -0.12, 0.12)
			local drop = math.clamp((look.Position.Y - lastLook.Position.Y) / math.max(dt, 1 / 240), -30, 30)
			drop -= math.clamp(drop, -2.5, 2.5) -- покачивание головы на ходу оружие не дёргает, прыжок и ступень — да
			speedY += (-190 * fall - 17 * speedY - drop * 1.5) * dt
			fall = math.clamp(fall + speedY * dt, -0.14, 0.1)
		end
		lastLook = look
		local settle = math.exp(-9 * dt)
		lagX *= settle
		lagY *= settle

		local steps = math.max(1, math.ceil(dt * 120))
		for _ = 1, steps do
			local h = dt / steps
			for i = 1, 4 do
				recoil.v[i] += (-(if i == 1 then 380 else 220) * recoil.x[i] - (if i == 1 then 24 else 17) * recoil.v[i]) * h
				recoil.x[i] += recoil.v[i] * h
			end
		end

		-- бег: ствол вниз и поперёк груди
		local run = if view.sprint and view.travel > 0.3 and sinceShot > 0.5 and (not playing or playing == Clips.inspect) then 1 else 0
		running += (run - running) * (1 - math.exp(-8 * dt))
		lowered += ((if view.crouch then 1 else 0) - lowered) * (1 - math.exp(-8 * dt))
		local free = 1 - aim * 0.88
		-- на ходу качается голова, а оружие в руках лишь плавно плывёт следом с небольшим опозданием
		local step, p = view.travel * free * calm, view.phase - 0.55
		local now = os.clock()
		local breath = free * calm

		local hold = spec.hold
		local hip = CFrame.new(hold.p) * CFrame.fromOrientation(math.rad(hold.pitch), math.rad(hold.yaw), math.rad(hold.roll))
		local sights = CFrame.new(0, -current.sight, -0.8 - spec.reach * 0.6) * CFrame.Angles(math.rad(spec.lift or 0), 0, 0)
		if current.eye then
			sights = CFrame.new(0, -current.sight, -current.eye)
		end
		local dash = spec.dash
		local steady = 1 - aim * 0.92 -- в прицеле подъём показывает камера: марка и мушка остаются там, куда летит пуля
		local frame = look
			* CFrame.fromOrientation(lagY * free, lagX * free, lagX * 0.5 * free)
			* CFrame.new(
				lagX * 0.35 * free
					+ math.sin(p) * step * (0.01 + 0.018 * running)
					+ math.sin(now * 0.83) * 0.007 * breath
					- 0.03 * lowered * free,
				math.sin(p * 2) * step * (0.006 + 0.014 * running)
					+ math.sin(now * 1.57) * 0.009 * breath
					+ fall * free
					+ 0.03 * lowered * free,
				0
			)
			* CFrame.fromOrientation(
				math.sin(p * 2 + 0.6) * step * (0.003 + 0.009 * running) + math.sin(now * 1.57 + 0.8) * 0.004 * breath,
				math.sin(p) * step * (0.004 + 0.018 * running),
				math.sin(p) * step * (0.007 + 0.02 * running) - 0.06 * lowered * free
			)
			* hip:Lerp(sights, aim)
			* CFrame.new(dash.p * running)
			* CFrame.fromOrientation(math.rad(dash.pitch) * running, math.rad(dash.yaw) * running, math.rad(dash.roll) * running)
			* CFrame.fromOrientation(0, 0, math.sin(aim * math.pi) * 0.12)
			* CFrame.new(0, recoil.x[2] * 0.12 * free, recoil.x[1])
			* CFrame.fromOrientation(recoil.x[2] * steady, recoil.x[3] * steady, recoil.x[4])
		if playing then
			frame *= offset(playing.gun, t, a, Vector3.zero)
		end
		local turn = spec.turn
		if turn then
			frame *= CFrame.fromOrientation(math.rad(turn.pitch), math.rad(turn.yaw), math.rad(turn.roll))
		end

		local barrel = frame
		if spec.hinge then
			local fold = if playing and playing.barrel then Clips.sample(playing.barrel, t, b)[1] else 0
			barrel = frame * CFrame.new(spec.hinge) * CFrame.Angles(-0.66 * fold, 0, 0) * CFrame.new(-spec.hinge)
		end
		-- затвор: выстрел гонит его назад, на пустом магазине пистолет остаётся открытым
		local rack = if spec.melee or spec.still or calm == 0 then 0 else math.clamp(1 - math.abs(sinceShot - 0.035) / 0.035, 0, 1)
		if spec.pump and calm > 0 then
			-- после выстрела левая рука передёргивает цевьё
			rack = math.clamp(math.min((sinceShot - 0.2) / 0.12, (0.56 - sinceShot) / 0.16), 0, 1)
			for i, cue in PUMP do
				if pumped < i and sinceShot >= cue.t then
					pumped = i
					if sinceShot < cue.t + 0.2 then
						sound(cue.at, (key:match("^[^|]*")))
					end
				end
			end
		end
		if spec.locks and view.ammo == 0 then
			rack = 1
		end
		if playing and playing.bolt then
			rack = Clips.sample(playing.bolt, t, c)[1]
		end
		-- крышка пулемёта и барабан гранатомёта
		local cover, drum = frame, frame
		if spec.cover then
			local open = if playing and playing.cover then Clips.sample(playing.cover, t, b)[1] else 0
			cover = frame * CFrame.new(spec.cover) * CFrame.Angles(-1.25 * open, 0, 0) * CFrame.new(-spec.cover)
		end
		if spec.drum then
			turned += (turns - turned) * (1 - math.exp(-16 * dt))
			local extra = if playing and playing.drum then Clips.sample(playing.drum, t, b)[1] else 0
			drum = frame * CFrame.new(spec.drum) * CFrame.Angles(0, 0, (turned + extra) * math.pi / 3) * CFrame.new(-spec.drum)
		end
		if spec.loose then
			-- выстрел виден, пока он в стволе или в руке
			local gone = view.ammo == 0 and not (playing and playing.mag)
			for _, item in current.built do
				if item.group == "mag" then
					item.part.LocalTransparencyModifier = if gone then 1 else 0
				end
			end
		end
		local groups: { [string]: CFrame } = {
			cover = cover,
			drum = drum,
			body = frame,
			barrel = barrel,
			mag = barrel * offset(playing and playing.mag, t, d, spec.magTop),
			bolt = frame * CFrame.new(0, 0, spec.boltMove * rack),
		}
		for i, item in current.built do
			current.frames[i] = groups[item.group] * item.offset
		end
		workspace:BulkMoveTo(current.parts, current.frames, Enum.BulkMoveMode.FireCFrameChanged)

		local lens = current.lens
		if lens then
			-- Марка стоит «в бесконечности»: на стекле она там, где его пересекает луч из глаза вдоль ствола.
			local plate = frame * lens.offset
			local eye = plate:PointToObjectSpace(camera.CFrame.Position)
			local span = math.max(eye.Z, 0.1) * 0.085 * PIXELS
			lens.plate.CFrame = plate
			lens.mark.Position = UDim2.fromOffset((LENS.X / 2 + eye.X) * PIXELS, (LENS.Y / 2 - eye.Y) * PIXELS)
			lens.mark.Size = UDim2.fromOffset(span, span)
		end

		local hands = spec.hands
		if right then
			local grip = hands.right
			local curl = grip.c
			if not spec.melee then
				-- палец на спуске
				curl = table.clone(curl)
				local pull = math.clamp(1 - sinceShot / 0.12, 0, 1)
				curl[1] += 8 * pull
				curl[2] += 16 * pull
			end
			right.pose(frame * Hands.palm(grip, "R"), look * ELBOW_R, curl)
		end
		if left then
			local pouch = look * CFrame.new(-0.3, -1.5, -0.35) * CFrame.Angles(0.9, -0.4, 0)
			local function anchor(name: string): (CFrame, { number }, Vector3)
				if name == "wind" then
					return look * CFrame.new(-0.85, -0.12, -1.0) * CFrame.fromOrientation(0.9, -0.2, 0.7), CLOSED, ELBOW_L
				elseif name == "fling" then
					return look * CFrame.new(-0.2, 0.02, -1.35) * CFrame.fromOrientation(-0.35, -0.15, 0.5), OPEN, ELBOW_L
				end
				local grip = if name == "mag" then current.magGrip or hands.mag elseif name == "bolt" then hands.bolt elseif name == "cover" then hands.cover elseif name == "grip" then hands.grip else nil
				if not grip then
					return pouch, (hands.mag or hands.right).c, ELBOW_L
				end
				local base = if name == "grip" then (if spec.pump then groups.bolt else barrel) else groups[name]
				return base * Hands.palm(grip, "L"), grip.c, grip.e or ELBOW_L
			end
			local from, to, k = "grip", "grip", 0
			if playing and playing.left then
				from, to, k = Clips.stop(playing.left, t)
			end
			if not hands.grip and not (playing and playing.left) then
				from, to, k = "pouch", "pouch", 0
			end
			local at, curl, elbow = anchor(from)
			if from ~= to then
				local goal, other, bent = anchor(to)
				local arc = math.sin(math.pi * k)
				at = at:Lerp(goal, k) + look:VectorToWorldSpace((if hands.grip then Vector3.new(-0.1, -0.05, 0.06) else Vector3.new(-0.36, -0.2, 0.02)) * arc) -- у пистолета рука обходит правую кисть слева
				curl = Hands.mix(curl, other, k, arc * 0.6)
				elbow = elbow:Lerp(bent, k)
			end
			left.pose(at, look * elbow, curl)
			local holding = playing == Clips.toss and t > 0.1 and t < Clips.TOSS_RELEASE
			for name, item in thrown do
				local visible = holding and name:sub(1, #inHand) == inHand
				item.part.Transparency = if visible then 0 else 1
				if visible then
					item.part.CFrame = at * CFrame.new(0.13, 0.05, -0.1) * CFrame.Angles(0, 0, 0.9) * item.offset
				end
			end
		end

		light.Enabled = flare > 0
		flash.CFrame = groups[current.muzzleGroup] * CFrame.new(current.muzzle)
		breech = groups.body
		-- прицеливание через оптику: сама трубка не должна закрывать цель
		local fade = math.clamp((aim - 0.55) * 4, 0, 1)
		local scope = current.scope
		if scope then
			scope.LocalTransparencyModifier = fade
		end
		for _, part in current.scopeParts do
			part.LocalTransparencyModifier = fade
		end
	end

	return {
		update = update,
		busy = function(): boolean
			return stowed or os.clock() < busyUntil or clip == Clips.holster or (clip == Clips.draw and clock < duration * 0.7)
		end,
		-- seconds = 0 обрывает перезарядку. empty: патронов в магазине не осталось, нужен затвор
		reload = function(seconds: number, empty: boolean?)
			busyUntil = os.clock() + math.max(0, seconds)
			if seconds > 0 then
				local set = Clips.reload[Items.base(key:match("^[^|]*") or "")]
				start(set and set[if empty then 2 else 1], seconds)
			elseif clip and clip ~= Clips.draw and clip ~= Clips.holster and clip ~= Clips.toss then
				clip = nil
			end
		end,
		-- Игрок лечится или ест (ItemHands): убрать оружие и потом достать его снова.
		stow = function(on: boolean)
			if on == stowed then
				return
			end
			stowed = on
			if on and rig and model.Parent then
				start(Clips.holster, 0.2, function()
					hidden = stowed
				end)
			else
				hidden = on
				clip, after = nil, nil
				if not on and rig then
					start(Clips.draw, 0.45)
				end
			end
		end,
		-- Бросок болта или гранаты. Возвращает паузу до момента, когда предмет покидает руку.
		toss = function(kind: string): number
			inHand = kind
			start(Clips.toss, 0.85)
			busyUntil = os.clock() + 0.6
			return 0.85 * Clips.TOSS_RELEASE
		end,
		-- Возвращает имя приглушённого звука, если стоит глушитель. heavy: усиленный удар ножом (ПКМ).
		fire = function(bright: boolean, heavy: boolean?): string?
			local current = rig
			sinceShot, pumped = 0, 0
			turns += 1
			if not current then
				return nil
			end
			local spec = current.spec
			if spec.melee then
				if heavy then
					start(Clips.heavySlash, 0.85)
				else
					slash = slash % #Clips.slashes + 1
					start(Clips.slashes[slash], 0.52)
				end
				return nil
			end
			if clip == Clips.inspect then
				clip = nil
			end
			local kick = spec.kick
			recoil.v[1] += 3.9 * kick
			recoil.v[2] += 1.7 * kick
			recoil.v[3] += (math.random() - 0.5) * 1.3 * kick
			recoil.v[4] += (math.random() - 0.5) * 2.2 * kick
			if bright and not current.quiet then
				flare = 0.045
				burst:Emit(5)
				smoke:Emit(2)
			elseif bright then
				smoke:Emit(1)
			end
			return if current.quiet then spec.muffled else nil
		end,
		-- Насколько прицел сужает взгляд, градусы.
		zoom = function(): number
			return if rig and (rig.scope or rig.scoped) then rig.scopeZoom or rig.spec.zoom or 24 else 24
		end,
		-- Стоит ли на стволе оптика (родная или прицел-модификация): открывается вид через неё.
		scoped = function(): boolean
			return rig ~= nil and (rig.scope ~= nil or rig.scoped)
		end,
		-- Сетка оптического прицела: "pso1", "susat" или nil (обычная).
		reticle = function(): string?
			return if rig then rig.reticle else nil
		end,
		-- Ствольная коробка в мире: отсюда вылетает гильза.
		breech = function(): CFrame?
			return if rig and not hidden then breech else nil
		end,
		-- Дульный срез, если выстрел этого ствола оставляет светящийся след.
		streak = function(): Vector3?
			return if rig and rig.spec.cold then flash.Position else nil
		end,
		-- Для проверки в Studio: замереть на доле t набора.
		freeze = function(next: Clips.Clip?, at: number)
			clip, clock, duration, heard = next, at, 1, 99
		end,
	}
end
return { new = new }
