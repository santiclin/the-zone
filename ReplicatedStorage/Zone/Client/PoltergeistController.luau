--!strict
-- Полтергейст на экране: дрожащий воздух, искры, гул, мигающие лампы вокруг. Полёт вещей рисует клиент,
-- сервер присылает бросок и место, где вещь ляжет (PoltergeistService).
local Collection = game:GetService("CollectionService")
local Run = game:GetService("RunService")
local Zone = script.Parent.Parent
local Tags = require(Zone.Shared.Tags)
local Net = require(Zone.Shared.Remotes)
local Flight = require(Zone.Shared.Poltergeist)
local Clips = require(script.Parent.Clips)
local Sounds = require(script.Parent.AnomalySounds)
local Battle = require(script.Parent.BattleSounds)
local Steps = require(script.Parent.StepSounds)
local Fx = require(script.Parent.Fx)
local Light = require(script.Parent.LightController)

local BOLT = "rbxassetid://81492549134544" -- anomaly_textures.py
local HEARD = 70
local M = Enum.Material

type Haunt = {
	core: BasePart,
	sparks: ParticleEmitter,
	bolts: ParticleEmitter,
	glow: PointLight,
	hum: Clips.Voice,
	hurt: number,
}
type Move = {
	part: BasePart,
	kind: string,
	from: CFrame,
	way: Vector3,
	seconds: number,
	land: CFrame?,
	began: number,
	spin: Vector3,
	struck: boolean,
}

local function emitter(parent: Instance, texture: string, colour: Color3, size: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = ColorSequence.new(colour)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Brightness = 2.5
	e.Size = NumberSequence.new(size, size * 0.3)
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Shape = Enum.ParticleEmitterShape.Sphere
	e.Rotation = NumberRange.new(0, 360)
	e.Parent = parent
	return e
end

local function start(options: { sound: boolean })
	local haunts: { [Instance]: Haunt } = {}
	local moves: { [BasePart]: Move } = {}

	local function spot(name: string): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = Vector3.one * 0.2
		p.Parent = workspace
		return p
	end
	local points: { { at: BasePart, voice: Clips.Voice } } = {}
	for i = 1, 4 do
		local at = spot("PolterSound")
		points[i] = { at = at, voice = Clips.on(at, HEARD) }
	end
	local turn = 0
	local function play(at: Vector3, asset: string, region: NumberRange, volume: number, speed: number)
		if not options.sound then
			return
		end
		turn = turn % #points + 1
		points[turn].at.Position = at
		points[turn].voice.play(asset, region, volume, speed)
	end
	local dust = spot("PolterDust")
	local puff = emitter(dust, Fx.PUFF, Color3.fromRGB(128, 122, 110), 1.6)
	puff.LightEmission, puff.LightInfluence, puff.Brightness = 0, 1, 1
	puff.Size = NumberSequence.new(1, 3.4)
	puff.Transparency = NumberSequence.new(0.55, 1)
	puff.Lifetime, puff.Speed, puff.Enabled = NumberRange.new(0.5, 1.1), NumberRange.new(1, 4), false
	local flash = emitter(dust, BOLT, Color3.fromRGB(170, 214, 255), 3)
	flash.Lifetime, flash.Speed, flash.Enabled = NumberRange.new(0.08, 0.3), NumberRange.new(0, 3), false

	local function knock(part: BasePart, at: Vector3)
		dust.Position = at
		puff:Emit(5)
		local metal = part.Material == M.Metal or part.Material == M.CorrodedMetal or part.Name == "Barrel"
		local set = if metal then Steps.MetalLand else Steps.WoodLand
		play(at, Clips.STEPS, set[math.random(#set)], 1.4, 0.72 + math.random() * 0.12)
	end

	local function added(core: Instance)
		if haunts[core] or not core:IsA("BasePart") or not core:IsDescendantOf(workspace) then
			return
		end
		local sparks = emitter(core, Fx.SPARK, Color3.fromRGB(176, 216, 255), 0.3)
		sparks.Lifetime, sparks.Speed, sparks.Rate = NumberRange.new(0.2, 0.7), NumberRange.new(1, 7), 7
		local bolts = emitter(core, BOLT, Color3.fromRGB(150, 200, 255), 2.2)
		bolts.Lifetime, bolts.Speed, bolts.Rate = NumberRange.new(0.05, 0.16), NumberRange.new(0), 1.2
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(150, 196, 255), 16, 0
		glow.Parent = core
		local hum = Clips.on(core, HEARD)
		haunts[core] = { core = core, sparks = sparks, bolts = bolts, glow = glow, hum = hum, hurt = 0 }
	end
	local function removed(core: Instance)
		haunts[core] = nil
		Light.haunted[core] = nil
	end
	Collection:GetInstanceAddedSignal(Tags.Ghost):Connect(added)
	Collection:GetInstanceRemovedSignal(Tags.Ghost):Connect(removed)
	for _, core in Collection:GetTagged(Tags.Ghost) do
		added(core)
	end

	local function event(kind: string, part: Instance?, from: CFrame, way: Vector3, seconds: number, land: CFrame?)
		if kind == "gone" then
			dust.Position = from.Position
			flash:Emit(14)
			puff:Emit(10)
			play(from.Position, Clips.ANOMALIES, Sounds.Arc.burst, 1, 0.8)
			return
		end
		if not part or not part:IsA("BasePart") then
			return -- вещь далеко и ещё не подгрузилась
		end
		if kind == "lift" then
			play(from.Position, Clips.ANOMALIES, Sounds.Gravity.burst, 0.8, 1.5)
		elseif kind == "fly" then
			play(from.Position, Clips.BATTLE, Battle.whiz[math.random(#Battle.whiz)], 1, 0.5)
		end
		moves[part] = {
			part = part,
			kind = kind,
			from = if kind == "lift" then from else (part :: BasePart).CFrame.Rotation + from.Position,
			way = way,
			seconds = seconds,
			land = land,
			began = os.clock(),
			spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 9,
			struck = kind == "fall",
		}
	end
	Net.event(Net.ServerEvents.Poltergeist).OnClientEvent:Connect(event)

	-- Возвращает false, когда вещь легла.
	local function carry(m: Move, now: number): boolean
		local t = now - m.began
		if m.kind == "lift" then
			local k = t / m.seconds
			local shake = Vector3.new(math.noise(now * 9, 1), math.noise(now * 9, 5), math.noise(now * 9, 9)) * 0.5
			local turned = m.spin * math.min(k, 1) * 0.12
			m.part.CFrame = (m.from.Rotation * CFrame.Angles(turned.X, turned.Y, turned.Z))
				+ Flight.lift(m.from.Position, m.way.Y, k)
				+ shake
			return k < 3 -- сервер вот-вот пришлёт бросок
		end
		if t < m.seconds then
			local s = m.spin * t
			m.part.CFrame = (m.from.Rotation * CFrame.Angles(s.X, s.Y, s.Z)) + Flight.at(m.from.Position, m.way, t)
			return true
		end
		local land = m.land
		if not land then
			return false
		end
		if m.kind == "fly" then -- долетела: дальше падает туда, где ляжет
			m.kind, m.from, m.began, m.seconds = "fall", m.part.CFrame, now, 0
			knock(m.part, m.part.Position)
			t = 0
		end
		local long = math.max(0.12, Flight.drop(m.from.Y - land.Y))
		local k = math.clamp(t / long, 0, 1)
		local flat = m.from:Lerp(land, k)
		m.part.CFrame = flat.Rotation + Vector3.new(flat.X, m.from.Y + (land.Y - m.from.Y) * k * k, flat.Z)
		if k >= 1 then
			m.part.CFrame = land
			knock(m.part, land.Position - Vector3.yAxis * (m.part.Size.Y / 2))
			return false
		end
		return true
	end

	Run.PreRender:Connect(function()
		local now = os.clock()
		for part, m in moves do
			if not part.Parent or not carry(m, now) then
				moves[part] = nil
			end
		end
		if next(haunts) == nil then
			return
		end
		local camera = workspace.CurrentCamera
		local clock = workspace:GetServerTimeNow()
		for core, h in haunts do
			local a = h.core:GetAttributes() :: { [string]: any }
			if typeof(a.From) ~= "Vector3" or typeof(a.To) ~= "Vector3" then
				continue
			end
			local at = Flight.drift(a.From, a.To, a.Began or 0, a.Seconds or 0, clock)
			at += Vector3.new(math.noise(now * 1.3, 2), math.noise(now * 1.7, 4), math.noise(now * 1.1, 6)) * 1.4
			h.core.Position = at
			local close = camera ~= nil and (at - camera.CFrame.Position).Magnitude < HEARD
			local hot = (a.Lifting or 0) > clock
			if a.Hurt and a.Hurt ~= h.hurt then
				h.hurt = a.Hurt
				h.sparks:Emit(16)
				h.bolts:Emit(3)
				play(at, Clips.ANOMALIES, Sounds.Shockwave.burst, 0.5, 1.9)
			end
			-- в момент броска его видно: воздух мутнеет и светится
			h.core.Transparency = if hot then 0.72 else 0.9
			h.sparks.Rate = if hot then 60 else 7
			h.bolts.Rate = if hot then 16 else 1.2
			h.glow.Brightness = if hot then 2.4 + math.noise(now * 22) * 2 else 0.25
			if close then
				Light.haunted[core] = at
			else
				Light.haunted[core] = nil
			end
			if close and options.sound then
				if not h.hum.busy() then
					h.hum.play(Clips.ANOMALIES, Sounds.Arc.loop, 0.5, 0.62, true)
				end
				h.hum.volume(if hot then 0.9 else 0.45)
			elseif h.hum.busy() then
				h.hum.stop()
			end
		end
	end)
end

return { start = start }
