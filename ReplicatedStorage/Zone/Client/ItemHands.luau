--!strict
-- Руки от первого лица, пока игрок лечится, ест или пьёт. Оружие на это время убирает WeaponController.stow.
-- Сами движения записаны в ItemClips, время задаёт сервер (ItemUsed).
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clips = require(script.Parent.ViewClips)
local Hands = require(script.Parent.ViewHands)
local Moves = require(script.Parent.ItemClips)

type Piece = { part: BasePart, offset: CFrame, cap: boolean, hinge: CFrame? }
type Held = { prop: Moves.Prop, pieces: { Piece } }

local ELBOW_R = Vector3.new(0.95, -1.35, 0.6)
local ELBOW_L = Vector3.new(-0.95, -1.35, 0.6)
local ACROSS = CFrame.Angles(0, math.pi / 2, 0) -- цилиндр Roblox лежит вдоль X
local DROP = 0.18 -- прервали: руки падают вниз за столько секунд

local function frame(keys: Clips.Keys, t: number, buffer: { number }): CFrame
	local k = Clips.sample(keys, t, buffer)
	return CFrame.new(k[1], k[2], k[3]) * CFrame.fromOrientation(math.rad(k[4]), math.rad(k[5]), math.rad(k[6]))
end

local function new(sound: (string) -> ())
	local model = Instance.new("Model")
	model.Name = "ViewItem"
	local right, left = Hands.new("R", model), Hands.new("L", model)
	local move: Moves.Move? = nil
	local held: { Held } = {}
	local bands: { BasePart } = {}
	local clock, duration, heard = 0, 1, 0
	local falling: number? = nil
	local a, b = {}, {}

	-- Без этого вещь при первом применении появлялась в руках с опозданием: её модель ещё качалась.
	task.spawn(function()
		local looks = ReplicatedStorage.Zone.WorldAssets.ViewWeapons:WaitForChild("Held", 30)
		if looks then
			ContentProvider:PreloadAsync({ looks })
		end
	end)

	local function clear()
		for _, item in held do
			for _, piece in item.pieces do
				piece.part:Destroy()
			end
		end
		for _, band in bands do
			band:Destroy()
		end
		table.clear(held)
		table.clear(bands)
		move, falling = nil, nil
		model.Parent = nil
	end

	local function take(prop: Moves.Prop, looks: Instance?): Held
		local pieces: { Piece } = {}
		local look = looks and looks:FindFirstChild(prop.look)
		local sources: { Instance } = if look then look:GetChildren() else {}
		for _, source in sources do
			if source:IsA("BasePart") then
				local part = source:Clone()
				part.Parent = model
				local hinge = source:GetAttribute("Hinge")
				table.insert(pieces, {
					part = part,
					offset = source.CFrame,
					cap = source.Name == "Cap",
					hinge = if typeof(hinge) == "CFrame" then hinge else nil,
				})
			end
		end
		return { prop = prop, pieces = pieces }
	end

	local function start(id: string, seconds: number)
		clear()
		local next = Moves[id]
		if next == nil then
			return
		end
		move = next
		clock, duration, heard = 0, math.max(seconds, 0.1), 0
		local looks = ReplicatedStorage.Zone.WorldAssets.ViewWeapons:FindFirstChild("Held")
		for _, prop in next.props do
			table.insert(held, take(prop, looks))
		end
		local band = looks and looks:FindFirstChild("Band")
		if next.wrap and band and band:IsA("BasePart") then
			for _ = 1, next.wrap.count do
				local part = band:Clone()
				part.Parent = model
				table.insert(bands, part)
			end
		end
	end

	local function show(part: BasePart, visible: boolean)
		part.LocalTransparencyModifier = if visible then 0 else 1
	end

	local function update(camera: Camera, dt: number, active: boolean)
		local now = move
		if now == nil then
			return
		end
		clock += dt
		local drop = 0
		if falling then
			falling += dt
			drop = (falling / DROP) ^ 2 * 1.2
		end
		if clock >= duration or (falling and falling >= DROP) then
			clear()
			return
		end
		if not active then
			model.Parent = nil
			return
		end
		if model.Parent ~= camera then
			model.Parent = camera
		end
		local t = clock / duration
		local cue = now.sounds[heard + 1]
		if cue and t >= cue.t and not falling then
			heard += 1
			sound(cue.at)
		end
		local breath = math.sin(os.clock() * 1.57) * 0.006
		local look = camera.CFrame * CFrame.new(0, breath - drop, 0)
		local r, l = frame(now.right, t, a), frame(now.left, t, b)
		local orbit = now.orbit
		if orbit then
			-- круг вокруг предплечья: сверху, от себя, снизу, на себя
			local k = math.clamp((t - orbit.from) / (orbit.to - orbit.from), 0, 1)
			local turn = k * k * (3 - 2 * k) * orbit.turns * 2 * math.pi
			local rest = orbit.radius
			r = CFrame.new(0, (math.cos(turn) - 1) * rest, -math.sin(turn) * rest) * r
		end
		local palmR, palmL = look * r, look * l
		if right then
			right.pose(palmR, look * ELBOW_R, now.holdR)
		end
		if left then
			-- поперёк груди предплечье лежит только тогда, когда кисть уже наверху
			local bent = now.elbowL
			local up = math.clamp((l.Position.Y + 1.2) / 0.6, 0, 1)
			left.pose(palmL, look * (if bent then ELBOW_L:Lerp(bent, up) else ELBOW_L), now.holdL)
		end
		for _, item in held do
			local prop = item.prop
			local visible = t >= (prop.from or 0) and t < (prop.to or 1)
			local base = (if prop.hand == "R" then palmR else palmL) * prop.at
			local lid = prop.lid
			local open = if lid then math.clamp((t - lid.from) / (lid.to - lid.from), 0, 1) else 0
			for _, piece in item.pieces do
				local hinge = piece.hinge
				if lid and hinge then
					-- крышка держится на краю и встаёт дыбом
					local turn = CFrame.Angles(-math.rad(lid.angle) * open * (2 - open), 0, 0)
					piece.part.CFrame = base * hinge * turn * hinge:ToObjectSpace(piece.offset)
				else
					piece.part.CFrame = base * piece.offset
				end
				show(piece.part, visible and not (piece.cap and prop.cap ~= nil and t > prop.cap))
			end
		end
		local wrap = now.wrap
		if wrap then
			local done = (t - wrap.from) / (wrap.to - wrap.from) * #bands
			for i, band in bands do
				band.CFrame = palmL * CFrame.new(0, 0, wrap.first + (i - 1) * wrap.step) * ACROSS
				show(band, done >= i - 0.5)
			end
		end
	end

	return {
		start = start,
		-- Прервали: руки уходят вниз, вещь остаётся в рюкзаке.
		stop = function()
			if move and falling == nil then
				falling = 0
			end
		end,
		update = update,
		-- Для проверки в Studio: замереть на доле t.
		freeze = function(id: string, t: number)
			start(id, 1e6)
			clock, heard = t * 1e6, 99
		end,
	}
end

return { new = new }
