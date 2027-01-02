--!strict
-- Каноничная концовка: Меченый расстреливает капсулы О-Сознания, темнота, тучи расходятся, и он приходит в себя
-- в старом саду за Зоной. Оглядывается, идёт против солнца, садится, ложится в траву и засыпает.
-- Время t идёт по звуку meadow.ogg; зал снят до него, при t<0 (LEAD секунд). Кадры расписаны в секундах сцены r = t + LEAD.
-- Сад собирает GardenScene.
local Garden = require(script.Parent.GardenScene)
local Puppet = require(script.Parent.Puppet)
local Body = require(script.Parent.Body)
local Motion = require(script.Parent.Motion)
local SeatPose = require(script.Parent.SeatPose)
local HandPose = require(script.Parent.HandPose)
local Arsenal = require(script.Parent.ArsenalSounds)
local Lines = require(script.Parent.EndingLines)
local Clips = require(script.Parent.Clips)
local Fx = require(script.Parent.Fx)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")

local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad
local rgb = Color3.fromRGB
local noise = math.noise
local smooth = Motion.smooth

local HALL = CF(-200, -134.2, -1450) -- пол зала капсул, восьмая посередине
local LEAD = 38.2
local HUM, SMASH = NumberRange.new(0.2, 6.2), NumberRange.new(12.2, 16.4) -- как в FinaleController
local VAT, VATLIGHT = rgb(226, 206, 44), rgb(214, 212, 74) -- капсулы горят жёлтым

-- зал: что когда происходит
local GO, STOP = 3.6, 7.4 -- идёт к капсулам
local PLACE = 13.5 -- где останавливается
local DRAW = 16 -- автомат в руках
local COCK = 25.3
local AIM = 27.2
local FIRE, ROUNDS, GAP = 30.1, 20, 0.105
local DARK, CLOUDS, FIELD = 32.3, 34.8, 38.5
-- сад
local GOLD, SEATED, LAID = 53.5, 60, 68
local ROLL = 79.4
local CLOSE, BLADE, HIGH = 81.1, 86, 87.8

export type Scene = {
	lead: () -> number,
	cuts: { number },
	ready: () -> boolean,
	view: (t: number) -> (CFrame, number),
	veil: (t: number) -> (number, Color3),
	destroy: () -> (),
}

-- Сколько секунд он уже идёт: разгоняется и останавливается плавно.
local function walked(r: number, from: number, to: number): number
	local long, a, b = to - from, 0.8, 1
	local s = math.clamp(r - from, 0, long)
	if s < a then
		return s * s / (2 * a)
	elseif s < long - b then
		return s - a / 2
	end
	return long - a / 2 - b / 2 - (long - s) ^ 2 / (2 * b)
end

local function bump(r: number, a: number, b: number, c: number, d: number): number
	return smooth(r, a, b) * (1 - smooth(r, c, d))
end

local function pose3(x: number, y: number, z: number, pitch: number, yaw: number, roll: number): CFrame
	return CF(x, y, z) * CFrame.fromOrientation(rad(pitch), rad(yaw), rad(roll))
end
-- Автомат от правого плеча: перед грудью, стволом вверх у лица, у плеча.
local LOW = pose3(-0.44, -0.5, -0.85, 12, 58, 0)
local UP = pose3(-0.5, -0.5, -0.72, 62, 34, 6)
local SHOULDER = pose3(-0.2, 0.4, -1, 0, 3, 0)
local SCALE = 0.92
local GRIP = CF(V(0.03, -0.36, 0.13) * SCALE) * A(rad(18), 0, 0) -- как в Rig.luau
local GUARD = CF(V(0, -0.18, -0.95) * SCALE) * CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, V(-0.87, 0, -0.5), V(-0.5, 0, 0.87))
local TRIGGER = V(-0.02, -0.31, -0.15) * SCALE
local MUZZLE = V(0, 0.01, -2.33) * SCALE
local PORT = V(0.1, 0.06, -0.3) * SCALE

local HomeScene = {}

function HomeScene.new(assets: Instance, options: { [string]: boolean }): Scene
	local garden = Garden.new(assets)
	local O, SUN, SIDE, BED = Garden.ORIGIN, Garden.SUN, Garden.SIDE, Garden.BED
	local land = Garden.land
	local root = Instance.new("Folder")
	root.Name = "ZoneHomeScene"
	root.Parent = workspace
	local started = os.clock()
	local now = -1 -- секунда сцены

	local function still(size: Vector3, parent: Instance?): Part
		local p = Instance.new("Part")
		p.Size, p.Transparency = size, 1
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = parent or root
		return p
	end

	-- ============================================================ Меченый
	local hero = Puppet.new((assets:FindFirstChild("Meadow") :: any).Hero, root) :: Puppet.Puppet
	local gear = hero.model:FindFirstChild("Headgear")
	local mask = gear and gear:FindFirstChild("mask_canvas")
	local hood = gear and gear:FindFirstChild("hood_canvas") :: BasePart?
	if mask then
		mask:Destroy()
	end
	local HEAD = hero.model:FindFirstChild("Head") :: BasePart
	local TORSO = hero.model:FindFirstChild("UpperTorso") :: BasePart
	local rig, pose = hero.rig, hero.pose
	local leg, floor = rig.leg, hero.floor
	local sole = (rig.ankle[1] + rig.ankle[2]) / 2
	local joint = TORSO:FindFirstChild("RightShoulderRigAttachment", true) :: Attachment
	local shoulder = TORSO.CFrame:PointToObjectSpace(joint.WorldPosition)
	local others = Puppet.hider(HALL.Position)

	-- лицо: моргает, говорит, щурится
	local controls = HEAD:FindFirstChildOfClass("FaceControls") :: any
	local shown: { [string]: number } = {}
	local function face(name: string, value: number)
		if controls and math.abs((shown[name] or 0) - value) > 0.01 then
			shown[name] = value
			controls[name] = value
		end
	end
	local function speaking(t: number): number
		for _, line in Lines.refusal.lines do
			if t > line.from and t < line.to then
				return math.min(1, (t - line.from) * 5, (line.to - t) * 5)
			end
		end
		return 0
	end
	local function mimic(r: number)
		local t = r - LEAD
		local beat = r + 1.3 * noise(math.floor(r / 3.1), 5)
		local blink = math.max(0, 1 - math.abs(beat % 3.1 - 1.4) / 0.11)
		local squint = 0.16 + 0.3 * bump(r, GOLD, GOLD + 0.4, SEATED - 0.5, SEATED) + 0.12 * bump(r, LAID, LAID + 1, ROLL, CLOSE)
		local fire = bump(r, FIRE - 0.5, FIRE, DARK, DARK + 1)
		local sleep = smooth(r, 84.2, 86) -- засыпает
		local lids = math.max(blink, squint + 0.2 * fire, sleep, 0.5 * bump(r, CLOSE, CLOSE + 0.4, 83, 84))
		face("LeftEyeClosed", lids)
		face("RightEyeClosed", lids)
		local talk = speaking(t)
		face("JawDrop", talk * (0.07 + 0.13 * math.abs(noise(t * 5.2, 3)) * 2) + 0.12 * fire)
		face("Pucker", talk * 0.5 * math.max(0, noise(t * 3.7, 11)))
		face("LeftLipStretcher", 0.5 * fire)
		face("RightLipStretcher", 0.5 * fire)
		face("LeftBrowLowerer", 0.6 * fire)
		face("RightBrowLowerer", 0.6 * fire)
		local soft = 0.35 + 0.35 * smooth(r, CLOUDS, FIELD) - 0.35 * fire
		face("LeftInnerBrowRaiser", soft)
		face("RightInnerBrowRaiser", soft)
		face("LeftOuterBrowRaiser", soft * 0.5)
		face("RightOuterBrowRaiser", soft * 0.5)
	end

	-- ============================================================ автомат
	local pieces: { { part: BasePart, at: CFrame } } = {}
	local views = assets:FindFirstChild("ViewWeapons")
	local source = views and views:FindFirstChild("rifle_kvr")
	if source then
		for _, d in source:GetChildren() do
			if d:IsA("BasePart") then
				local p = d:Clone()
				p.Size = d.Size * SCALE
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, true
				p.Parent = root
				table.insert(pieces, { part = p, at = CF(d.Position * SCALE) * d.CFrame.Rotation })
			end
		end
	end
	local handle = CFrame.identity -- в осях корня
	local held = false
	local function grasp(on: boolean)
		if on == held then
			return
		end
		held = on
		if on then
			HandPose.hold(hero.model, rig.grips, { right = GRIP, trigger = TRIGGER, palm = true })
		else
			HandPose.fist(hero.model, 0.28)
		end
	end
	local function rounds(r: number): (number, number) -- сколько выстрелов уже было и сколько прошло с последнего
		local n = math.floor((r - FIRE) / GAP) + 1
		if n < 1 then
			return 0, 9
		end
		n = math.min(n, ROUNDS)
		return n, r - FIRE - (n - 1) * GAP
	end
	local function carry(r: number)
		if r < DRAW then
			-- на спине, стволом вверх наискось
			handle = hero.chest * CF(0.12, -0.6, 0.86) * A(0, 0, rad(-26)) * A(rad(90), 0, 0) * A(0, 0, rad(-90))
			return
		end
		local up, aim = smooth(r, DRAW + 1, DRAW + 2), smooth(r, AIM, AIM + 0.9)
		local at = LOW:Lerp(UP, up)
		-- передёргивает затвор
		local pull = bump(r, COCK + 0.2, COCK + 0.45, COCK + 0.5, COCK + 0.62)
		at *= CF(0, 0, 0.05 * pull) * A(rad(-4) * bump(r, COCK, COCK + 0.3, COCK + 0.7, COCK + 1.1), 0, 0)
		at = at:Lerp(SHOULDER, aim)
		local _, since = rounds(r)
		if since < 0.3 then
			local w = if since < 0.02 then since / 0.02 else (1 - (since - 0.02) / 0.28) ^ 2
			at *= CF(0.012 * noise(r * 31, 2), 0.02 * w, 0.13 * w) * A(0.05 * w, 0.02 * noise(r * 27, 6), 0)
		end
		at *= CF(0, 0.008 * math.sin(r * 1.7), 0)
		handle = CF(hero.chest * shoulder) * hero.chest.Rotation:Lerp(CFrame.identity, aim) * at
	end

	-- вспышка и гильзы
	local flash = still(V(0.1, 0.1, 0.1))
	local fireLight = Instance.new("PointLight")
	fireLight.Color, fireLight.Range, fireLight.Brightness, fireLight.Shadows = rgb(255, 196, 92), 16, 0, false
	fireLight.Parent = flash
	local star = Instance.new("BillboardGui")
	star.Size, star.LightInfluence, star.Brightness, star.Enabled = UDim2.fromScale(1.5, 1.5), 0, 3, false
	star.Parent = flash
	local burst = Instance.new("ImageLabel")
	burst.Size, burst.BackgroundTransparency, burst.Image, burst.ImageColor3 = UDim2.fromScale(1, 1), 1, Fx.FLASH, rgb(255, 220, 150)
	burst.Parent = star
	type Shell = { part: Part, from: CFrame?, seed: number }
	local shells: { Shell } = {}
	for i = 1, ROUNDS do
		local p = still(V(0.17, 0.055, 0.055))
		p.Shape = Enum.PartType.Cylinder
		p.Material, p.Color, p.Reflectance = Enum.Material.Metal, rgb(196, 156, 74), 0.2
		shells[i] = { part = p, from = nil, seed = i }
	end

	-- ============================================================ зал капсул
	type Glow = { light: Light, power: number, color: Color3, order: number }
	local glows: { Glow } = {}
	local painted: { { part: BasePart, color: Color3, clear: number } } = {}
	local fluids: { { part: Part, order: number } } = {}
	local found = false
	local function release()
		for _, g in glows do
			g.light.Brightness, g.light.Color = g.power, g.color
		end
		for _, q in painted do
			q.part.Color, q.part.Transparency = q.color, q.clear
		end
		table.clear(glows)
		table.clear(painted)
	end
	-- Сервер на время сцены возвращает капсулы целыми; пока их нет, ждём. late: берём что есть.
	local function hall(late: boolean)
		if found then
			return
		end
		local world = workspace:FindFirstChild("ZoneWorld") :: any
		local region = world and world:FindFirstChild("Regions") and world.Regions:FindFirstChild("ChoirCapsules")
		local hooks = region and region:FindFirstChild("GameplayHooks")
		if not hooks or not region:FindFirstChild("Architecture") or not region.Architecture:FindFirstChild("Vat") then
			return
		end
		local lit: { Light } = {}
		for i = 1, 7 do
			local c = hooks:FindFirstChild("Capsule" .. i)
			local l = c and c:FindFirstChildWhichIsA("PointLight", true)
			if l then
				lit[i] = l
			elseif not late then
				return
			end
		end
		for i, l in lit :: { [number]: Light } do
			table.insert(glows, { light = l, power = l.Brightness, color = l.Color, order = i })
			l.Color = VATLIGHT
			local glow = l.Parent
			if glow and glow:IsA("BasePart") then
				table.insert(painted, { part = glow, color = glow.Color, clear = glow.Transparency })
				glow.Color, glow.Transparency = VAT, 0.35
				local vat = l:FindFirstAncestor("Whole")
				local inner: { Instance } = if vat then vat:GetDescendants() else {}
				for _, d in inner do -- за стеклом движок прозрачное не рисует
					if d:IsA("BasePart") and d.Material == Enum.Material.Glass then
						table.insert(painted, { part = d, color = d.Color, clear = d.Transparency })
						d.Transparency = 1
					end
				end
				-- светится вся жидкость, а не одно дно
				local fluid = still(V(6.7, 4.9, 4.9))
				fluid.Shape = Enum.PartType.Cylinder
				fluid.Material, fluid.Color, fluid.Transparency = Enum.Material.Neon, VAT, 0.6
				fluid.CFrame = CF(glow.Position + V(0, 3.4, 0)) * A(0, 0, rad(90))
				table.insert(fluids, { part = fluid, order = i })
			end
		end
		for _, d in region.Architecture:GetDescendants() do -- лампа под потолком
			if d:IsA("PointLight") and d.Parent and d.Parent:IsA("BasePart") then
				table.insert(glows, { light = d, power = d.Brightness, color = d.Color, order = 8 })
				d.Color = rgb(190, 200, 120)
			end
		end
		found = true
	end
	-- свет капсул на лице и холодный край сзади: настоящие лампы зала до него почти не достают
	local function lamp(color: Color3, range: number, shadows: boolean): (Part, PointLight)
		local p = still(V(0.2, 0.2, 0.2))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, 0, shadows
		l.Parent = p
		return p, l
	end
	local keyPart, key = lamp(rgb(164, 206, 78), 17, true)
	local rimPart, rim = lamp(rgb(214, 196, 70), 13, false)
	local fillPart, fill = lamp(rgb(150, 172, 120), 44, false) -- чтобы стены не пропадали в черноте
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name, grade.Enabled = "ZoneHomeGrade", false
	grade.Parent = Lighting

	local pace = Puppet.pace(hero) * 0.72
	local function hallZ(r: number): number
		return PLACE + (walked(STOP, GO, STOP) - walked(r, GO, STOP)) * pace
	end
	local function inHall(r: number)
		Puppet.stand(hero, r)
		for i = 1, 2 do
			pose.ankle[i] *= V(0.7, 1, 0.8)
		end
		local go = walked(r, GO, STOP)
		Puppet.walk(hero, go * 0.72, bump(r, GO, GO + 0.7, STOP - 0.8, STOP + 0.1))
		hero.at = HALL * CF(0, 0, hallZ(r))
		local aim = smooth(r, AIM, AIM + 0.8)
		if aim > 0 then -- встаёт к стрельбе: левая нога вперёд, вес на неё
			pose.ankle[1] = pose.ankle[1]:Lerp(V(-0.4, 0, -0.75) / leg, aim)
			pose.ankle[2] = pose.ankle[2]:Lerp(V(0.45, 0, 0.6) / leg, aim)
			pose.hip = pose.hip:Lerp(V(0, leg * 0.94, -0.1) / leg, aim)
			pose.rot[1] *= A(rad(-5) * aim, 0, 0)
		end
		hero.options.chest, hero.options.chestWeight = A(rad(-7), rad(-26), 0), aim
		-- сначала смотрит в темноту сбоку, потом на капсулы, на автомат, снова на капсулы
		local aside = bump(r, 1.6, 2.4, 3, 3.9)
		local around = bump(r, 9.6, 10.4, 14.6, 15.4)
		local down = bump(r, 15.5, 16.1, 17.3, 18.2) + 0.6 * bump(r, 20.6, 21, 21.6, 22.2) + 0.8 * bump(r, COCK - 0.3, COCK + 0.2, COCK + 1, COCK + 1.5)
		local yaw = rad(52) * aside + rad(20) * math.sin((r - 10.4) * 0.95) * around + rad(18) * down + rad(24) * bump(r, 21.9, 22.3, 24.6, 25.2)
		local pitch = rad(5) * around - rad(20) * down + rad(3) * math.sin(r * 0.8)
		local _, since = rounds(r)
		local kick = if r < FIRE + ROUNDS * GAP + 0.3 then math.max(0, 1 - since / 0.1) else 0
		hero.look = A(0, yaw * (1 - aim) + rad(-4) * aim, 0) * A(pitch * (1 - aim) + rad(1.6) * kick, 0, rad(9) * aim)
		hero.lookWeight = 0.95
		if kick > 0 then
			pose.rot[2] *= A(rad(1.5) * kick, 0, 0)
		end
	end

	-- ============================================================ сад: позы
	local function facing(way: Vector3): CFrame
		return CFrame.lookAt(Vector3.zero, way)
	end
	local function put(spot: Vector3, turn: CFrame)
		hero.at = O * CF(spot.X, land(spot.X, spot.Z), spot.Z) * turn
	end
	local function narrow()
		for i = 1, 2 do
			pose.ankle[i] *= V(0.58, 1, 0.7)
		end
	end
	-- стоит вполоборота к камере и не понимает, где он
	local function wonder(r: number)
		Puppet.stand(hero, r)
		narrow()
		local toUs = smooth(r, 39.7, 41.3)
		local away = bump(r, 49, 50.3, 52.2, 53.3)
		put(Vector3.zero, A(0, rad(-76 - 34 * toUs + 26 * away), 0))
		local yaw = rad(20) * (1 - toUs) - rad(50) * toUs + rad(66) * away
		yaw += rad(15) * noise(r * 0.45, 3) * 2 * toUs * (1 - away) + rad(24) * bump(r, 44, 44.8, 45.6, 46.4)
		local pitch = rad(7) * noise(r * 0.37, 8) * 2 + rad(8) * bump(r, 42.6, 43.4, 44.2, 45) - rad(7) * away
		hero.look, hero.lookWeight = A(0, yaw, 0) * A(pitch, 0, 0), 0.95
		pose.rot[2] *= A(0, yaw * 0.24, 0)
	end
	-- против солнца: оглянулся, пошёл, нагнулся к траве
	local OFF, HALT = 55.3, 58.6
	local slow = Puppet.pace(hero) * 0.7
	local run = walked(HALT, OFF, HALT) * slow
	local function leave(r: number)
		Puppet.stand(hero, r)
		narrow()
		local go = walked(r, OFF, HALT)
		local back = 1 - smooth(r, 54.6, 55.7)
		put(BED - SUN * (run - go * slow), facing(SUN) * A(0, rad(-28) * back, 0))
		Puppet.walk(hero, go * 0.7, bump(r, OFF, OFF + 0.8, HALT - 0.8, HALT + 0.1))
		hero.look, hero.lookWeight = A(0, rad(-62) * back + rad(14) * noise(r * 0.8, 2) * (1 - back), 0) * A(rad(-8) * (1 - back), 0, 0), 0.9
		local bow = smooth(r, HALT - 0.2, SEATED + 0.2)
		pose.hip = pose.hip:Lerp(V(0, leg * 0.72, 0.5) / leg, bow)
		for i = 1, 2 do
			pose.knee[i] = pose.knee[i]:Lerp(V(if i == 1 then -0.25 else 0.25, 0.25, -1).Unit, bow)
		end
		pose.rot[1] *= A(rad(-34) * bow, 0, 0)
		pose.rot[2] *= A(rad(-20) * bow, 0, 0)
	end
	-- садится, откидывается на руку и смотрит вокруг
	local SEAT: SeatPose.Seat = { log = false, at = V(0, -0.16, 1.3) }
	local function rest(r: number)
		Puppet.stand(hero, r)
		narrow()
		put(BED, facing(SUN))
		local squat, seat = smooth(r, SEATED - 0.6, SEATED + 0.7), smooth(r, SEATED + 0.5, SEATED + 2.1)
		pose.hip = pose.hip:Lerp(V(0, 1.2 - sole, 0.72) / leg, squat)
		for i = 1, 2 do
			pose.knee[i] = pose.knee[i]:Lerp(V(if i == 1 then -0.3 else 0.3, 0.3, -1).Unit, squat)
		end
		pose.rot[1] = pose.rot[1]:Lerp(A(rad(-32), 0, 0), squat)
		pose.rot[2] = pose.rot[2]:Lerp(A(rad(-18), rad(-10), 0), squat)
		pose.rot[3] = pose.rot[3]:Lerp(A(rad(20), 0, 0), squat)
		SeatPose.apply(pose, rig, SEAT, 0, r, seat)
		local lean = smooth(r, SEATED + 2, SEATED + 4)
		pose.rot[1] = pose.rot[1]:Lerp(A(rad(20), 0, 0), lean)
		pose.rot[2] = pose.rot[2]:Lerp(A(rad(4), 0, 0), lean)
		local yaw = rad(34) * math.sin((r - SEATED) * 0.9) * lean
		hero.look, hero.lookWeight = A(0, yaw, 0) * A(rad(10) * lean + rad(8) * bump(r, 65, 66, 67.5, 68), 0, 0), lean * 0.9
	end
	-- лежит на спине, потом поворачивается на правый бок и поджимает ноги
	local S = SEAT.at.Z
	local function curl(r: number): number
		return smooth(r, ROLL, ROLL + 1.7)
	end
	local function lie(r: number)
		Puppet.stand(hero, r)
		local k = curl(r)
		local breath = math.sin(r * (if r > 84 then 1.15 else 1.5))
		pose.hip = V(0, 0.42 - sole, S) / leg
		pose.ankle[1] = (V(-0.42, 0.05, S - rig.reach * 0.985) / leg):Lerp(V(-0.1, 1.25, S - 1.15) / leg, k)
		pose.ankle[2] = (V(0.5, 0, S - rig.reach * 0.7) / leg):Lerp(V(0.14, 0.75, S - 1.5) / leg, k)
		pose.knee[1] = V(-0.3, 1, -0.1).Unit:Lerp(V(-0.05, 1, -0.5).Unit, k)
		pose.knee[2] = V(0.22, 1, -0.1).Unit:Lerp(V(0, 1, -0.3).Unit, k)
		pose.rot[10] = (A(rad(58), 0, 0) * A(0, 0.35, 0)):Lerp(A(rad(40), 0, 0), k)
		pose.rot[11] = A(0, -0.15, 0):Lerp(A(rad(46), 0, 0), k)
		pose.rot[1] = A(rad(86), 0, 0)
		pose.rot[2] = A(rad(2 + 0.9 * breath), 0, 0):Lerp(A(rad(-20 + 0.9 * breath), 0, 0), k)
		-- голова: смотрит в небо, на словах чуть водит, на боку ложится щекой на руку
		local turn = rad(7) * noise(r * 0.3, 4) * 2 * (1 - k)
		pose.rot[3] = (A(rad(-8), 0, 0) * A(0, turn, 0)):Lerp(A(rad(-10), 0, rad(-9)), k)
		local high = 0.42 + 0.3 * math.sin(math.pi * k * 0.5)
		put(BED, facing(SUN) * CF(0, high, 0) * A(0, 0, rad(-88) * k) * CF(0, -0.42, 0))
	end

	hero.step = function()
		local r = now
		hero.options.chestWeight = 0
		if r < DARK + 1 then
			inHall(math.max(r, 0))
		elseif r < GOLD then
			wonder(r)
		elseif r < SEATED then
			leave(r)
		elseif r < LAID then
			rest(r)
		else
			lie(r)
		end
	end

	-- кисть i в точку в осях корня; веса складываются, как в Puppet.hand
	local function press(i: number, at: Vector3, fingers: Vector3, thumb: Vector3, weight: number, pole: Vector3)
		if weight <= 0.001 then
			return
		end
		local m = V(if i == 1 then -1 else 1, 1, 1)
		local goal = Body.palm(rig, i, at * m, fingers * m, thumb * m)
		local before, had = hero.hands.target[i], hero.hands.weight[i]
		hero.hands.target[i] = if before and had > 0.001 then before:Lerp(goal, weight) else goal
		hero.hands.pole[i] = if had > 0.001 then hero.hands.pole[i]:Lerp(pole * m, weight) else pole * m
		hero.hands.weight[i] = had + (1 - had) * weight
	end
	hero.arms = function()
		local r = now
		if r < DARK + 1 then
			carry(r)
			grasp(r >= DRAW)
			if r < DRAW then
				-- тянется за автоматом
				Puppet.hand(hero, 2, V(0.75, 1.1, 0.35), V(-0.2, 0.3, 1), V(-1, 0, 0), smooth(r, 14.9, 15.9), V(2, 1.6, 0))
				return
			end
			hero.hands.target[1], hero.hands.target[2] = handle * GUARD, handle * GRIP
			hero.hands.weight[1], hero.hands.weight[2] = 1, 1
			hero.hands.pole[1] = hero.chest * V(-1, -3, -0.4)
			hero.hands.pole[2] = hero.chest * V(1.6, -2.4, 0.5)
			return
		end
		grasp(false)
		if r < GOLD then
			return
		elseif r < SEATED then
			-- раздвигает траву, нагнувшись
			local bow = smooth(r, HALT, SEATED + 0.2)
			for i = 1, 2 do
				press(i, V(0.55, floor + 1.5, -1.5), V(0, -0.6, -1), V(-1, 0.1, 0), bow * 0.9, V(2, floor + 2.4, 0))
			end
			return
		elseif r < LAID then
			local down = smooth(r, SEATED + 0.2, SEATED + 1.3)
			press(2, V(1.15, floor + 0.2, S + 0.85), V(0.5, 0.02, 1), V(1, 0, -0.5), down, V(2.4, floor + 1.8, S + 0.6))
			local l = SeatPose.hands(rig, 0, 0)
			local w = smooth(r, SEATED + 0.8, SEATED + 2)
			if w > 0 then
				hero.hands.target[1], hero.hands.weight[1], hero.hands.pole[1] = l, w, hero.chest * V(-2.2, -1.6, 0.5)
			end
			press(1, V(1.1, floor + 0.2, S + 1.2), V(0.5, 0.02, 1), V(1, 0, -0.5), smooth(r, SEATED + 2, SEATED + 3.2), V(2.4, floor + 1.6, S + 1.2))
			return
		end
		local k = curl(r)
		-- левая вдоль тела; правая ложится предплечьем на лоб
		press(1, V(0.95, floor + 0.3, S + 0.7), V(0.15, -0.05, -1), V(-0.6, 0.6, 0), 1, V(1.7, floor + 0.9, S + 1.6))
		press(2, V(1.5, floor + 0.35, S + 1.1), V(0.3, 0.05, -1), V(-0.6, 0.6, 0), 1, V(2.2, floor + 0.6, S + 1.8))
		local brow = smooth(r, LAID + 0.7, LAID + 2)
		press(2, V(1.5, floor + 1.5, S + 2.7), V(-0.6, 0.6, 0.5), V(0, 0.4, -1), smooth(r, LAID + 0.2, LAID + 1.1), V(2.4, floor + 1, S + 2.4))
		press(2, V(-0.2, floor + 1.04, S + 2.8), V(-1, -0.25, 0), V(0, 0.35, -1), brow, V(1.9, floor + 0.9, S + 2.4))
		-- на боку: правая под щекой, левая перед грудью
		press(2, V(0.4, floor + 1.62, S + 1.62), V(-0.05, -0.15, 1), V(-0.6, 0.8, 0), k, V(1, floor + 2.3, S + 0.9))
		press(1, V(-0.25, floor + 1.95, S + 1.3), V(-0.9, 0.05, 0.5), V(-0.4, 0.1, 1), k, V(0.9, floor + 1.9, S + 0.5))
	end

	local function guns(r: number)
		local place = hero.root.CFrame
		local seen = r < DARK + 1
		for _, q in pieces do
			q.part.CFrame = if seen then place * handle * q.at else CF(0, -400, 0)
		end
		local n, since = rounds(r)
		local lit = n > 0 and since < 0.05
		fireLight.Brightness = if lit then 1.5 + 0.6 * noise(n * 3.3, 1) else 0
		star.Enabled = lit
		if n > 0 and seen then
			flash.CFrame = place * handle * CF(MUZZLE + V(0, 0, -0.25))
			burst.Rotation = n * 77
		end
		for i, s in shells do
			if i <= n and not s.from then
				s.from = place * handle
				s.part.Transparency = 0
			end
			local from = s.from
			if from then
				local q = r - FIRE - (i - 1) * GAP
				local speed = from:VectorToWorldSpace(V(5 + 2 * noise(i * 1.7, 2), 5.5 + 2 * noise(i * 2.3, 5), 1 + 2 * noise(i * 1.3, 8)))
				s.part.CFrame = CF(from * PORT + speed * q - V(0, 16 * q * q, 0)) * A(q * 19 + i, q * 13, i)
				if r > DARK + 1 then
					s.part.Transparency = 1
				end
			end
		end
	end
	local loop = Run.PreSimulation:Connect(function()
		Puppet.draw(hero)
		guns(now)
	end)

	-- ============================================================ тучи расходятся
	local SKY = O * CF(0, 420, 0) * A(0, rad(64), 0) * A(rad(40), 0, 0)
	type Cloud = { part: Part, gui: BillboardGui, image: ImageLabel, at: Vector3, away: Vector3, dark: number }
	local clouds: { Cloud } = {}
	do
		local rng = Random.new(5)
		for i = 1, 120 do
			local ring = i / 120
			local a = rng:NextNumber(0, 6.28)
			local out = V(math.cos(a), math.sin(a) * 0.62, 0)
			local p = still(V(0.2, 0.2, 0.2))
			local gui = Instance.new("BillboardGui")
			local size = rng:NextNumber(52, 92)
			gui.Size, gui.LightInfluence, gui.Brightness = UDim2.fromScale(size, size * 0.72), 0, 1
			gui.MaxDistance, gui.Enabled = 1000, false
			local image = Instance.new("ImageLabel")
			image.Size, image.BackgroundTransparency, image.Image = UDim2.fromScale(1, 1), 1, Fx.PUFF
			image.Rotation = rng:NextNumber(0, 360)
			image.Parent = gui
			gui.Parent = p
			local far = 84 + 34 * ring
			clouds[i] = { part = p, gui = gui, image = image, at = out * (6 + 96 * math.sqrt(rng:NextNumber())) + V(0, 0, -far), away = out, dark = rng:NextNumber(0, 0.5) }
		end
	end
	local rays: { { part: Part, gui: BillboardGui, image: ImageLabel, lean: number } } = {}
	for i = 1, 7 do
		local p = still(V(0.2, 0.2, 0.2))
		local gui = Instance.new("BillboardGui")
		gui.Size, gui.LightInfluence, gui.Brightness, gui.Enabled = UDim2.fromScale(130, 130), 0, 1, false
		local image = Instance.new("ImageLabel")
		image.AnchorPoint, image.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		image.Size, image.BackgroundTransparency, image.Image = UDim2.fromScale(0.05 + 0.012 * (i % 3), 1), 1, Fx.GLOW
		image.Rotation = -8 - i * 7
		image.ImageColor3 = rgb(236, 242, 246)
		image.Parent = gui
		gui.Parent = p
		rays[i] = { part = p, gui = gui, image = image, lean = i }
	end
	local cloudy = false
	local function heavens(r: number)
		local on = r > DARK and r < FIELD
		if on ~= cloudy then
			cloudy = on
			for _, c in clouds do
				c.gui.Enabled = on
			end
			for _, q in rays do
				q.gui.Enabled = on
			end
		end
		if not on then
			return
		end
		local open = smooth(r, 35.6, 39.6)
		local bright = smooth(r, 35, 37.4)
		for i, c in clouds do
			local drift = V(noise(i * 0.7, r * 0.1) * 5, noise(i * 0.9, r * 0.1, 4) * 3, 0)
			c.part.CFrame = SKY * CF(c.at + c.away * (46 * open) + drift)
			local level = math.clamp(0.1 + 0.86 * bright - c.dark * (1 - 0.55 * open), 0.04, 1)
			c.image.ImageColor3 = Color3.new(level * 0.96, level * 0.98, level)
			c.image.ImageTransparency = 0.2 * open
		end
		local shine = bump(r, 35.2, 36.4, 37, 38.3)
		for i, q in rays do
			local lean = rad(q.image.Rotation)
			q.part.CFrame = SKY * CF(-16 + math.sin(-lean) * 46, 26 - math.cos(lean) * 46, -70)
			q.image.ImageTransparency = 1 - shine * (0.16 + 0.1 * noise(r * 0.8, i))
		end
	end

	-- ============================================================ мотылёк на травинке
	local blade: { Part } = {}
	for i = 1, 16 do
		local p = still(V(0.026 * (1.06 - i / 16), 0.004, 0.1))
		p.Material, p.Color = Enum.Material.SmoothPlastic, rgb(120, 168, 44):Lerp(rgb(206, 210, 96), i / 16)
		blade[i] = p
	end
	type Bit = { part: Part, at: CFrame, side: number, span: number, mesh: SpecialMesh, scale: Vector3 }
	local moth: { Bit } = {}
	local function bit(size: Vector3, at: CFrame, color: Color3, side: number)
		local p = still(V(0.05, 0.05, 0.05))
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Scale = Enum.MeshType.Sphere, size / 0.05
		mesh.Parent = p
		p.Material, p.Color, p.Transparency = Enum.Material.SmoothPlastic, color, 1
		table.insert(moth, { part = p, at = at, side = side, span = size.X, mesh = mesh, scale = mesh.Scale })
	end
	bit(V(0.022, 0.022, 0.05), CF(0, 0, -0.02), rgb(222, 170, 62), 0)
	bit(V(0.018, 0.018, 0.022), CF(0, 0.002, -0.05), rgb(86, 62, 36), 0)
	for i = 1, 4 do
		bit(V(0.02 - 0.003 * i, 0.02 - 0.003 * i, 0.03), CF(0, 0, 0.002 + i * 0.016), if i % 2 == 0 then rgb(196, 124, 40) else rgb(240, 200, 92), 0)
	end
	for side = -1, 1, 2 do
		bit(V(0.13, 0.0015, 0.05), CF(0, 0.008, -0.028) * A(0, side * 0.3, 0), rgb(206, 190, 142), side)
		bit(V(0.095, 0.0015, 0.056), CF(0, 0.006, 0.004) * A(0, side * -0.35, 0), rgb(188, 164, 112), side)
	end
	local lens = CF() -- откуда смотрит камера крупного плана
	local function insect(r: number, cam: CFrame)
		local near = r >= CLOSE and r < HIGH
		-- травинка выгнута дугой перед самым объективом
		local function along(k: number): Vector3
			return (lens * CF(-0.26 + 0.34 * k, -0.17 + 0.17 * math.sin(k * 2.1) + 0.006 * math.sin(r * 2 + k), -0.5)).Position
		end
		for i, p in blade do
			local a, b = along((i - 1) / 16), along(i / 16)
			p.Transparency = if near then 0 else 1
			p.Size = V(p.Size.X, p.Size.Y, (b - a).Magnitude * 1.3)
			p.CFrame = CFrame.lookAt((a + b) / 2, b, lens.UpVector)
		end
		local fly = r >= BLADE - 1 and r < 96
		local at = CF()
		local size, flap = 0.6, 0
		if near then
			local off = smooth(r, 86.9, 87.9)
			local tip = along(0.97)
			at = CFrame.lookAt(tip, tip + lens:VectorToWorldSpace(V(0.9, 0.3 + off, 0.15)), lens.UpVector)
				+ lens:VectorToWorldSpace(V(0.16 * off + 0.05 * noise(r * 4, 1) * off, 0.014 + 0.24 * off * off, 0.06 * off))
			flap = smooth(r, 86.6, 86.9)
		elseif fly then
			-- взлетает мимо камеры, которая смотрит сверху
			local k = (r - 90.4) / 4
			size = 0.8
			local p = cam * V(1.1 - 1.5 * k + 0.12 * noise(r * 2, 3), 0.25 - 0.1 * k + 0.1 * noise(r * 2.4, 9), -5 + 4.55 * smooth(k, 0, 1))
			at = CFrame.lookAt(p, cam * V(-3, 0.5, 2), cam.LookVector * -1)
			flap = if k > 0 and k < 1.25 then 1 else 0
			fly = flap > 0
		end
		for _, q in moth do
			q.part.Transparency = if fly then (if q.side == 0 then 0 else 0.3) else 1
			if fly then
				q.mesh.Scale = q.scale * size
				if q.side == 0 then
					q.part.CFrame = at * CF(q.at.Position * size)
				else
					local lift = 0.5 + math.sin(r * 62 + q.side * 0.2) * 0.85 * flap
					q.part.CFrame = at * CF(q.at.Position * size) * A(0, 0, q.side * lift) * q.at.Rotation * CF(q.side * q.span * size / 2, 0, 0)
				end
			end
		end
	end

	-- ============================================================ блики и резкость
	local gui = Instance.new("ScreenGui")
	gui.ResetOnSpawn = false -- игра под сценой уже возродила игрока
	gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "ZoneHomeFlare", true, 1, false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local discs: { { frame: Frame, far: number, size: number } } = {}
	for _, q in { { 0.42, 0.045, 255, 236, 220 }, { 0.62, 0.075, 214, 250, 232 }, { 0.86, 0.05, 255, 240, 228 }, { 1.05, 0.12, 255, 244, 214 } } do
		local f = Instance.new("Frame")
		f.AnchorPoint, f.BorderSizePixel = Vector2.new(0.5, 0.5), 0
		f.Size, f.SizeConstraint = UDim2.fromScale(q[2], q[2]), Enum.SizeConstraint.RelativeXX
		f.BackgroundColor3 = rgb(q[3], q[4], q[5])
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = f
		f.Parent = gui
		table.insert(discs, { frame = f, far = q[1], size = q[2] })
	end
	local function flares(r: number)
		gui.Enabled = r >= GOLD and r < SEATED
		if not gui.Enabled then
			return
		end
		-- лежат на линии от солнца через середину кадра и ползут, пока камера сдвигается
		local k = (r - GOLD) / (SEATED - GOLD)
		local from = Vector2.new(0.72 + 0.05 * k, -0.15)
		local way = Vector2.new(0.5, 0.5) - from
		for i, d in discs do
			local p = from + way * (1 + d.far * 1.15)
			d.frame.Position = UDim2.fromScale(p.X, p.Y)
			d.frame.BackgroundTransparency = 0.8 + 0.03 * i + 0.05 * noise(r * 0.9, i)
		end
	end
	local focus = Instance.new("DepthOfFieldEffect")
	focus.Name, focus.Enabled = "ZoneHomeFocus", false
	focus.Parent = Lighting
	local function sharp(at: number, radius: number, near: number, far: number)
		focus.Enabled = true
		focus.FocusDistance, focus.InFocusRadius, focus.NearIntensity, focus.FarIntensity = at, radius, near, far
	end

	-- ============================================================ звук до сада
	local hum, tool = Clips.flat(), Clips.flat()
	local barrels = { Clips.flat(), Clips.flat(), Clips.flat(), Clips.flat() }
	hum.preload(Clips.FINALE)
	tool.preload(Clips.ARSENAL)
	for _, b in barrels do
		b.preload(Clips.ARSENAL)
	end
	local stage, fired = 0, 0
	local function sounds(r: number)
		if not options.sound or r < 0 then
			return
		end
		local kit = (Arsenal :: any).hands.rifle_kvr
		if stage == 0 then
			stage = 1
			hum.play(Clips.FINALE, HUM, 0, 0.8, true)
		elseif stage == 1 and r >= DRAW then
			stage = 2
			if kit then
				tool.play(Clips.ARSENAL, kit.ready, 0.6, 1)
			end
		elseif stage == 2 and r >= COCK + 0.2 then
			stage = 3
			if kit then
				tool.play(Clips.ARSENAL, kit.rack, 0.8, 1)
			end
		elseif stage == 3 and r >= DARK - 0.25 then
			stage = 4
			hum.play(Clips.FINALE, SMASH, 0.8, 0.95)
		end
		if stage >= 1 and stage < 4 then
			hum.volume(0.45 * smooth(r, 0, 3) + 0.2 * smooth(r, 24, 30))
		end
		local n = rounds(r)
		if n > fired then
			fired = n
			local set = (Arsenal :: any).shots.rifle_kvr
			barrels[n % #barrels + 1].play(Clips.ARSENAL, set[n % #set + 1], 0.5, 0.97 + 0.05 * noise(n * 1.3, 2))
		end
	end

	-- ============================================================ кадры
	local function at(x: number, up: number, z: number): Vector3
		return O * V(x, land(x, z) + up, z)
	end
	local function by(along: number, across: number, up: number): Vector3 -- от места, где он лёг: к солнцу, вправо, вверх
		local p = BED + SUN * along + SIDE * across
		return at(p.X, up, p.Z)
	end
	local function shine(part: Part, light: PointLight, where: Vector3, power: number)
		part.Position = where
		light.Brightness = power
	end
	local function inside(r: number): (CFrame, number)
		local z = hallZ(r)
		local shake = V(noise(r * 0.5, 1), noise(r * 0.6, 4), noise(r * 0.5, 8)) * 0.05
		local hz = V(0, 4.9, z)
		if r < 2 then
			shine(keyPart, key, HALL * V(-3.5, 6.5, z - 6), 1.5)
			shine(rimPart, rim, HALL * V(3, 8, z + 4), 0.5)
			return CFrame.lookAt(HALL * V(0.6 - 0.1 * r, 4.5, z - 5.4) + shake, HALL * V(0.9, 4.1, z)), 42
		elseif r < GO then
			shine(keyPart, key, HALL * V(-5, 6, z - 4), 1.1)
			shine(rimPart, rim, HALL * V(4, 7, z + 2), 0.35)
			return CFrame.lookAt(HALL * V(-3.6, 4.7, z - 1.5 + 0.15 * r) + shake, HALL * V(0, 4.45, z - 0.9)), 42
		elseif r < 7 then
			-- со спины: он тёмный, впереди горят капсулы
			shine(keyPart, key, HALL * V(0, 8, z - 9), 0.9)
			shine(rimPart, rim, HALL * V(0, 5, z - 6), 0.5)
			return CFrame.lookAt(HALL * V(2.2, 4.6, z + 4.6) + shake, HALL * V(1.2, 4.2, z - 8)), 50
		elseif r < 10 then
			shine(keyPart, key, HALL * V(-3, 7, z - 5), 0.8)
			shine(rimPart, rim, HALL * V(4, 7, z - 4), 0.6)
			local k = (r - 7) / 3
			return CFrame.lookAt(HALL * V(0.6 - 0.8 * k, 18.5, 29.5 - 0.6 * k) + shake, HALL * V(0, 1.5, 3)), 58
		elseif r < DRAW then
			-- лицо: камера медленно обходит его сбоку
			local k = smooth(r, 9.5, DRAW + 0.5)
			local a = rad(14 - 46 * k)
			shine(keyPart, key, HALL * V(-3.2, 5.8, z - 3.6), 1.9)
			shine(rimPart, rim, HALL * V(3, 7, z + 2.5), 0.9)
			return CFrame.lookAt(HALL * (hz + V(math.sin(a) * 2.9, 0.05, -math.cos(a) * 2.9)) + shake * 0.6, HALL * (hz + V(0.3, -0.25, 0))), 38
		elseif r < 18 then
			-- снизу: автомат в руках
			shine(keyPart, key, HALL * V(-3, 5, z - 3.6), 2)
			shine(rimPart, rim, HALL * V(3, 7, z + 2), 0.9)
			return CFrame.lookAt(HALL * V(0.9, 2.5, z - 2.9) + shake, HALL * V(-0.25, 4.3, z)), 46
		elseif r < 22 then
			local k = smooth(r, 18, 22)
			shine(keyPart, key, HALL * V(1.6, 5.7, z - 3.8), 2)
			shine(rimPart, rim, HALL * V(-3, 6.5, z + 2), 0.9)
			return CFrame.lookAt(HALL * V(0.55 - 0.3 * k, 4.95, z - 2.5) + shake * 0.5, HALL * V(-0.28, 4.8, z)), 36
		elseif r < 25 then
			-- лицо в тени, за спиной горит капсула
			shine(keyPart, key, HALL * V(1.8, 5.2, z - 5), 1.1)
			shine(rimPart, rim, HALL * V(5, 5.5, z - 1), 1)
			return CFrame.lookAt(HALL * V(-2.3, 4.85, z - 2) + shake * 0.5, HALL * V(0.15, 4.72, z - 0.35)), 44
		elseif r < AIM then
			shine(keyPart, key, HALL * V(-3.4, 5.6, z - 3), 2)
			shine(rimPart, rim, HALL * V(2, 6.5, z + 2.5), 0.8)
			return CFrame.lookAt(HALL * V(-2.5, 4.9, z - 1.5) + shake * 0.5, HALL * V(0, 4.72, z - 0.3)), 38
		elseif r < FIRE - 0.2 then
			local k = smooth(r, AIM, FIRE)
			shine(keyPart, key, HALL * V(-3.4, 5.6, z - 5), 1.8)
			shine(rimPart, rim, HALL * V(3.5, 6.5, z + 2), 0.8)
			return CFrame.lookAt(HALL * V(-2.4 + 0.2 * k, 4, z - 5.6 + 0.2 * k) + shake, HALL * V(0.25, 4.15, z)), 42
		end
		-- снизу вплотную: очередь, лицо в отсветах, капсулы гаснут
		local _, since = rounds(r)
		local jolt = math.max(0, 1 - since / 0.1)
		shine(keyPart, key, HALL * V(-3, 5, z - 4), 1.9 * (1 - 0.75 * smooth(r, 31, DARK)))
		shine(rimPart, rim, HALL * V(3, 6.5, z + 2), 0.9)
		local rough = V(noise(r * 21, 1), noise(r * 23, 4), 0) * 0.07 * jolt
		return CFrame.lookAt(HALL * V(-1.5, 3.95, z - 2.5) + rough, HALL * V(0.02, 4.68, z - 0.35)), 42
	end
	local function outside(r: number): (CFrame, number)
		local drift = V(noise(r * 0.2, 1), noise(r * 0.23, 5), noise(r * 0.17, 9)) * 0.08
		if r < FIELD then
			sharp(90, 400, 0, 0)
			return SKY * A(rad(1.5) * (r - CLOUDS), 0, 0), 56
		elseif r < 46.8 then
			-- портрет: сначала только капюшон, потом он оборачивается
			sharp(2.9, 2.2, 0, 0.45)
			return CFrame.lookAt(at(0.1, 4.95, 2.9) + drift * 0.5, at(0.5, 4.75, 0)), 40
		elseif r < GOLD then
			sharp(6.5, 5, 0, 0.3)
			local k = smooth(r, 46.8, GOLD)
			return CFrame.lookAt(at(-0.3 + 0.3 * k, 4.3, 6.4) + drift, at(1.3, 3.85, 0)), 42
		elseif r < SEATED then
			-- против солнца, из травы
			sharp(11, 9, 0, 0.1)
			local k = (r - GOLD) / (SEATED - GOLD)
			return CFrame.lookAt(by(-run - 7.5 + 0.5 * k, 0.6, 2.5) + drift, by(0, 2.9, 4.6)), 46
		elseif r < LAID then
			-- сквозь высокую траву: сел, его почти не видно
			sharp(11, 8, 0, 0.25)
			local k = smooth(r, SEATED, LAID)
			return CFrame.lookAt(by(1.6 - 0.5 * k, 11.5, 2.7) + drift, by(0.6, 0, 1.9)), 42
		elseif r < CLOSE then
			-- сверху: голова слева, предплечье на лбу
			local k = smooth(r, ROLL + 0.3, CLOSE)
			local creep = smooth(r, LAID, ROLL) * 0.35
			sharp(3, 3, 0, 0.1)
			local top = CFrame.lookAt(by(-S - 1.7 - creep * 0.4, 0.05, 4 - creep), by(-S - 1.7 - creep * 0.4, 0, 0.5), O:VectorToWorldSpace(-SIDE))
			local low = CFrame.lookAt(by(-S - 2.2, 1.75, 1.25), by(-S - 2.5, 0.2, 0.7), V(0, 1, 0))
			return CF(top.Position:Lerp(low.Position, k)) * top.Rotation:Lerp(low.Rotation, k) + drift * 0.3, 40
		elseif r < HIGH then
			-- вплотную: щека на ладони, потом резкость уходит на травинку
			local spot = HEAD.Position
			local from = spot + O:VectorToWorldSpace(SIDE * 1.5 + SUN * 0.1) + V(0, 0.12, 0) + drift * 0.15
			lens = CFrame.lookAt(from, spot + O:VectorToWorldSpace(SUN * 0.12) + V(0, -0.03, 0))
			local k = smooth(r, BLADE, BLADE + 0.6)
			sharp(1.5 - k, 1 - 0.8 * k, 0, 0.15 + 0.85 * k)
			return lens, 34
		end
		-- сверху и всё выше: свернулся на боку посреди травы
		sharp(12, 20, 0, 0)
		local k = math.clamp((r - HIGH) / 10, 0, 1)
		local high = 9 + 10 * (k * (2 - k)) :: number
		local spot = by(-1.3, 0.3 + 0.5 * k, 0)
		local turn = rad(-14 + 10 * k)
		local up = O:VectorToWorldSpace(-SIDE * math.cos(turn) + SUN * math.sin(turn))
		return CFrame.lookAt(spot + V(0, high, 0) + drift, spot, up), 44
	end

	local function view(t: number): (CFrame, number)
		local r = t + LEAD
		now = r
		hall(os.clock() - started > 9)
		sounds(r)
		mimic(r)
		if hood then
			hood.Transparency = if r < LAID then 0 else 1
		end
		garden.light(if r < DARK + 0.6 then nil elseif r >= GOLD and r < SEATED then "gold" else "day")
		heavens(r)
		flares(r)
		grade.Enabled = true
		if r < DARK + 0.6 then
			focus.Enabled = false
			grade.TintColor, grade.Saturation, grade.Contrast, grade.Brightness = rgb(226, 238, 200), -0.16, 0.04, 0.01
			others.step()
			for _, g in glows do
				local q = r - FIRE - 0.5 - g.order * 0.16
				local k = if q < 0 then 1 elseif q < 0.25 then 0.4 + 0.9 * math.abs(noise(r * 19, g.order)) else 0.1
				g.light.Brightness = g.power * 1.2 * k
			end
			for _, f in fluids do
				local q = r - FIRE - 0.5 - f.order * 0.16
				f.part.Transparency = if q < 0 then 0.6 + 0.03 * noise(r * 2, f.order) else 0.6 + 0.4 * smooth(q, 0, 0.3)
			end
			fillPart.CFrame = HALL * CF(0, 11, 20)
			fill.Brightness = 0.55
			return inside(math.max(r, 0))
		end
		key.Brightness, rim.Brightness, fill.Brightness = 0, 0, 0
		grade.TintColor, grade.Saturation, grade.Contrast, grade.Brightness = rgb(255, 250, 226), 0.1, 0.08, 0
		if r < FIELD then
			grade.TintColor, grade.Saturation = rgb(236, 242, 255), -0.15
		elseif r >= GOLD and r < SEATED then
			grade.TintColor, grade.Brightness = rgb(255, 240, 200), 0.05
		end
		garden.dress(r >= GOLD and r < SEATED, r >= LAID, r >= ROLL + 0.5 and r < HIGH)
		garden.air(r)
		local cam, fov = outside(r)
		insect(r, cam)
		return cam, fov
	end
	view(-LEAD - 1)

	return {
		-- зал далеко от игрока мог не догрузиться: тогда сцена начинается с туч
		lead = function()
			return if found then LEAD else LEAD - CLOUDS + 0.2
		end,
		cuts = {},
		ready = function()
			return garden.ready() and (found or os.clock() - started > 10)
		end,
		view = view,
		veil = function(t)
			local r = t + LEAD
			return smooth(r, DARK - 0.25, DARK) * (1 - smooth(r, CLOUDS, CLOUDS + 1.6)), Color3.new()
		end,
		destroy = function()
			loop:Disconnect()
			hum.stop()
			tool.stop()
			for _, b in barrels do
				b.stop()
			end
			release()
			others.stop()
			garden.destroy()
			gui:Destroy()
			focus:Destroy()
			grade:Destroy()
			root:Destroy()
		end,
	}
end

return HomeScene
