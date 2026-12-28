--!strict
-- Финал у игрока: порталы на станции, капсулы О-Сознания, вспышка при переходе. Всё решает сервер,
-- здесь только вид и звук по атрибутам точек (тег Zone_FinalePoint: Open, Pulse, Struck, Broken).
local Collection = game:GetService("CollectionService")
local Run = game:GetService("RunService")
local Clips = require(script.Parent.Clips)
local Fx = require(script.Parent.Fx)
local Tags = require(script.Parent.Parent.Shared.Tags)

local SWIRL = "rbxassetid://139140004696270" -- scripts/fx/meadow.py
local RING = "rbxassetid://125681057452086"
-- границы кусков, их печатает scripts/audio/finale.py
local SOUND = {
	hum = NumberRange.new(0.2, 6.2),
	pass = NumberRange.new(6.6, 8.5),
	smash = NumberRange.new(12.2, 16.4),
	thrown = NumberRange.new(16.8, 20.2),
	hit = { NumberRange.new(8.9, 9.6), NumberRange.new(10, 10.7), NumberRange.new(11.1, 11.8) },
}
local CHOIR, WAY = Color3.fromRGB(96, 226, 206), Color3.fromRGB(255, 226, 164) -- обычный портал и последний
local FAR = 420

type Portal = {
	part: BasePart,
	folder: Folder,
	discs: { ImageLabel },
	rims: { ImageLabel },
	light: PointLight,
	sparks: ParticleEmitter,
	hum: Clips.Voice,
	pass: Clips.Voice,
	size: number, -- 0 закрыт, 1 открыт
	flash: number,
	color: Color3,
	phase: number,
}

local function start(root: Frame, options: { [string]: boolean })
	local rng = Random.new()
	local portals: { [BasePart]: Portal } = {}
	local ears = Clips.flat()
	local veil = Instance.new("Frame")
	veil.Name = "PortalFlash"
	veil.Size = UDim2.new(1, 200, 1, 200)
	veil.Position = UDim2.fromOffset(-100, -100)
	veil.BackgroundTransparency = 1
	veil.BorderSizePixel = 0
	veil.ZIndex = 20
	veil.Parent = root
	local glare, fade = 0, 1

	local function open(part: BasePart)
		local folder = Instance.new("Folder")
		folder.Name = "ZonePortalLook"
		local last = part:GetAttribute("Role") == "Final"
		local color = if last then WAY else CHOIR
		local side = math.max(part.Size.X, part.Size.Y) * 1.25
		local discs: { ImageLabel }, rims: { ImageLabel } = {}, {}
		-- три слоя воронки один за другим: сбоку видна глубина
		for layer = 1, 3 do
			local sheet = Instance.new("Part")
			sheet.Name = "Sheet" .. layer
			sheet.Size = Vector3.new(side, side, 0.05)
			sheet.Transparency = 1
			sheet.Anchored, sheet.CanCollide, sheet.CanQuery, sheet.CanTouch, sheet.CastShadow = true, false, false, false, false
			sheet.CFrame = part.CFrame * CFrame.new(0, 0, (layer - 2) * 0.35)
			sheet.Parent = folder
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local gui = Instance.new("SurfaceGui")
				gui.Face = face
				gui.CanvasSize = Vector2.new(512, 512)
				gui.LightInfluence = 0
				gui.Brightness = if last then 2.2 else 1.7
				gui.MaxDistance = FAR
				gui.Parent = sheet
				if layer == 2 then
					local depth = Instance.new("ImageLabel") -- тёмная глубина за рукавами
					depth.Image = Fx.GLOW
					depth.ImageColor3 = if last then Color3.fromRGB(255, 240, 206) else Color3.fromRGB(8, 34, 36)
					depth.ImageTransparency = if last then 0.25 else 0.1
					depth.BackgroundTransparency = 1
					depth.AnchorPoint = Vector2.new(0.5, 0.5)
					depth.Position = UDim2.fromScale(0.5, 0.5)
					depth.Size = UDim2.fromScale(1, 1)
					depth.Parent = gui
				end
				local image = Instance.new("ImageLabel")
				image.Image = if layer == 3 then RING else SWIRL
				image.ImageColor3 = if layer == 1 then color:Lerp(Color3.new(1, 1, 1), 0.45) else color
				image.BackgroundTransparency = 1
				image.AnchorPoint = Vector2.new(0.5, 0.5)
				image.Position = UDim2.fromScale(0.5, 0.5)
				image.Size = UDim2.fromScale(0.02, 0.02)
				image.ZIndex = 2
				image:SetAttribute("Way", if face == Enum.NormalId.Front then 1 else -1)
				image:SetAttribute("Layer", layer)
				image.Parent = gui
				table.insert(if layer == 3 then rims else discs, image)
			end
		end
		local core = Instance.new("Part")
		core.Name = "Core"
		core.Size = Vector3.new(part.Size.X * 0.7, part.Size.Y * 0.8, 0.4)
		core.Transparency = 1
		core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch, core.CastShadow = true, false, false, false, false
		core.CFrame = part.CFrame
		core.Parent = folder
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = if last then 34 else 24
		light.Brightness = 0
		light.Parent = core
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = Fx.SPARK
		sparks.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.3))
		sparks.LightEmission = 1
		sparks.LightInfluence = 0
		sparks.Lifetime = NumberRange.new(0.7, 1.7)
		sparks.Speed = NumberRange.new(0.5, 3)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Acceleration = Vector3.new(0, 1.4, 0)
		sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.26), NumberSequenceKeypoint.new(1, 0) })
		sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
		sparks.Rate = if last then 26 else 16
		sparks.Enabled = false
		sparks.Parent = core
		folder.Parent = workspace
		portals[part] = {
			part = part,
			folder = folder,
			discs = discs,
			rims = rims,
			light = light,
			sparks = sparks,
			hum = Clips.on(core, 70),
			pass = Clips.on(core, 130),
			size = 0,
			flash = 0,
			color = color,
			phase = rng:NextNumber(0, 6),
		}
	end

	local function pulse(p: Portal)
		p.flash = 1
		p.sparks:Emit(26)
		if options.sound then
			p.pass.play(Clips.FINALE, SOUND.pass, 1, rng:NextNumber(0.94, 1.06))
		end
	end

	-- ============================================================ капсулы
	local function capsule(model: Model)
		local at = model:GetPivot() * CFrame.new(0, 5.4, 0)
		local host = Instance.new("Part")
		host.Name = "ZoneCapsuleSound"
		host.Size = Vector3.new(4.4, 7, 4.4)
		host.Transparency = 1
		host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.CastShadow = true, false, false, false, false
		host.CFrame = at
		host.Parent = workspace
		local knock, smash = Clips.on(host, 90), Clips.on(host, 160)
		local function burst(texture: string, count: number, size: number, speed: number, life: number, fall: number, tint: Color3)
			local e = Instance.new("ParticleEmitter")
			e.Texture = texture
			e.Color = ColorSequence.new(tint)
			e.LightInfluence = 0.6
			e.LightEmission = 0.25
			e.Lifetime = NumberRange.new(life * 0.5, life)
			e.Speed = NumberRange.new(speed * 0.3, speed)
			e.SpreadAngle = Vector2.new(180, 60)
			e.Acceleration = Vector3.new(0, -fall, 0)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 0.4) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-300, 300)
			e.Enabled = false
			e.Parent = host
			return function(share: number)
				e:Emit(math.ceil(count * share))
			end
		end
		local glass = burst(Fx.CLOD, 90, 0.34, 20, 1.3, 46, Color3.fromRGB(190, 236, 224))
		local spray = burst(Fx.PUFF, 40, 2.4, 13, 1.5, 24, Color3.fromRGB(120, 196, 180))
		local flash = Instance.new("PointLight")
		flash.Color, flash.Range, flash.Brightness = CHOIR, 30, 0
		flash.Parent = host
		local near = function(): boolean
			local cam = workspace.CurrentCamera
			return cam ~= nil and (cam.CFrame.Position - at.Position).Magnitude < 120
		end
		model:GetAttributeChangedSignal("Struck"):Connect(function()
			if not near() then
				return
			end
			glass(0.12)
			if options.sound then
				knock.play(Clips.FINALE, SOUND.hit[rng:NextInteger(1, 3)], 0.8, rng:NextNumber(0.92, 1.08))
			end
		end)
		model:GetAttributeChangedSignal("Broken"):Connect(function()
			-- при загрузке сохранения состояние меняется без ударов: тогда тихо
			local struck = model:GetAttribute("Struck")
			local fresh = type(struck) == "number" and workspace:GetServerTimeNow() - struck < 2
			if model:GetAttribute("Broken") ~= true or not fresh or not near() then
				return
			end
			glass(1)
			spray(1)
			if options.sound then
				smash.play(Clips.FINALE, SOUND.smash, 1, rng:NextNumber(0.95, 1.05))
			end
			task.spawn(function()
				for i = 20, 0, -1 do
					flash.Brightness = 6 * (i / 20) ^ 2
					task.wait(0.04)
				end
			end)
		end)
	end

	local function add(inst: Instance)
		if inst:IsA("Model") then
			capsule(inst)
		elseif inst:IsA("BasePart") then
			local part = inst :: BasePart
			local function check()
				if part:GetAttribute("Open") == true and portals[part] == nil then
					open(part)
				end
			end
			part:GetAttributeChangedSignal("Open"):Connect(check)
			part:GetAttributeChangedSignal("Pulse"):Connect(function()
				local p = portals[part]
				if p then
					pulse(p)
				end
			end)
			check()
		end
	end
	for _, inst in Collection:GetTagged(Tags.FinalePoint) do
		add(inst)
	end
	Collection:GetInstanceAddedSignal(Tags.FinalePoint):Connect(add)

	local frame = 0
	Run.PreRender:Connect(function(dt: number)
		if glare > 0 then
			glare = math.max(0, glare - dt / fade)
			veil.BackgroundTransparency = 1 - glare * glare
		end
		local cam = workspace.CurrentCamera
		if cam == nil or next(portals) == nil then
			return
		end
		frame += 1
		local now = os.clock()
		for part, p in portals do
			local want = if part.Parent ~= nil and part:GetAttribute("Open") == true then 1 else 0
			p.size += (want - p.size) * (1 - math.exp(-dt * (if want == 1 then 3.2 else 5)))
			p.flash = math.max(0, p.flash - dt * 1.6)
			if want == 0 and p.size < 0.02 then
				p.hum.stop()
				p.folder:Destroy()
				portals[part] = nil
				continue
			end
			local gap = (cam.CFrame.Position - part.Position).Magnitude
			p.sparks.Enabled = gap < 160 and p.size > 0.5
			if gap < 80 and options.sound then
				if not p.hum.busy() then
					p.hum.play(Clips.FINALE, SOUND.hum, 0.55, 0.96 + p.phase * 0.012, true)
				end
			elseif p.hum.busy() then
				p.hum.stop()
			end
			-- порталов три десятка: за спиной не рисуются, дальние обновляются через два кадра на третий
			if gap > FAR or gap > 24 and cam.CFrame.LookVector:Dot(part.Position - cam.CFrame.Position) < 0 then
				continue
			end
			if gap > 170 and (frame + math.floor(p.phase)) % 3 ~= 0 then
				continue
			end
			local wave = 1 + 0.03 * math.sin(now * 2.3 + p.phase)
			for _, list in { p.discs, p.rims } do
				for _, image in list do
					local layer, way = image:GetAttribute("Layer") :: number, image:GetAttribute("Way") :: number
					local size = p.size * (if layer == 1 then 0.8 elseif layer == 2 then 0.98 else 1.04) * wave * (1 + p.flash * 0.22)
					image.Size = UDim2.fromScale(size, size)
					image.Rotation = way * (now * (if layer == 1 then 130 elseif layer == 2 then 70 else -22) + p.phase * 60) % 360
					image.ImageTransparency = math.clamp((if layer == 2 then 0.25 else 0.08) - p.flash * 0.3, 0, 1)
				end
			end
			p.light.Brightness = p.size * (1.6 + 0.3 * math.sin(now * 7 + p.phase) + p.flash * 7)
		end
	end)

	-- Игрока выбросило на станцию или он вошёл в портал.
	return function(kind: string)
		local thrown = kind == "Thrown"
		veil.BackgroundColor3 = if thrown then Color3.fromRGB(214, 255, 246) else Color3.fromRGB(150, 240, 226)
		glare, fade = 1, if thrown then 2.2 else 0.7
		if options.sound then
			if thrown then
				ears.play(Clips.FINALE, SOUND.thrown, 1)
			else
				ears.play(Clips.FINALE, SOUND.pass, 0.8)
			end
		end
	end
end

return { start = start }
