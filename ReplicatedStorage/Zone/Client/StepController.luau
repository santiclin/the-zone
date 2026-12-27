--!strict
-- Шаги игрока и людей вокруг. Звук: живые записи NOX SOUND, CC0 (собирает scripts/audio/steps.py), стандартные звуки персонажа Roblox выключены.
local Players = game:GetService("Players")
local Clips = require(script.Parent.Clips)
local Regions = require(script.Parent.StepSounds)

local M = Enum.Material
local SURFACE: { [Enum.Material]: string } = {
	[M.Grass] = "Grass",
	[M.LeafyGrass] = "Leaves",
	[M.Ground] = "Ground",
	[M.Sand] = "Sand",
	[M.Snow] = "Sand",
	[M.Salt] = "Sand",
	[M.Fabric] = "Ground",
	[M.Carpet] = "Ground",
	[M.Leather] = "Ground",
	[M.Cardboard] = "Ground",
	[M.Rubber] = "Ground",
	[M.Mud] = "Mud",
	[M.Water] = "Water",
	[M.Pebble] = "Gravel",
	[M.Wood] = "Wood",
	[M.WoodPlanks] = "Wood",
	[M.RoofShingles] = "Wood",
	[M.Metal] = "Metal",
	[M.CorrodedMetal] = "Metal",
	[M.DiamondPlate] = "Metal",
	[M.Foil] = "Metal",
	[M.CeramicTiles] = "Tile",
	[M.Marble] = "Tile",
	[M.Granite] = "Tile",
	[M.Glass] = "Tile",
}
local GAIN = 2 -- файл записан вполовину тише, чтобы удары не сплющивались (QUIET в steps.py)
local HEARD = 48 -- дальше чужих шагов не слышно
local POOL = 8

export type Gait = "Walk" | "Run" | "Crouch"
local LOUD: { [string]: number } = { Walk = 0.34, Run = 0.6, Crouch = 0.13 }

local Steps = {}
local audible = true
local last: { [string]: number } = {}

function Steps.surface(material: Enum.Material): string
	return SURFACE[material] or "Stone"
end

-- Случайный кусок, но не тот же, что в прошлый раз. Нет записи толчка или приземления — берётся бег.
type Move = "" | "Run" | "Jump" | "Land"
local function pick(surface: string, move: Move): NumberRange
	local kind = surface .. move
	if not Regions[kind] then
		kind = if move ~= "" and Regions[surface .. "Run"] then surface .. "Run" else surface
	end
	local list = Regions[kind]
	local i = math.random(#list - 1)
	if last[kind] and i >= last[kind] then
		i += 1
	end
	last[kind] = i
	return list[i]
end

local function pace(kind: string): number
	return (if kind == "Ladder" then 0.96 else 0.93) + math.random() * 0.12
end

function Steps.start()
	local own = { Clips.flat(), Clips.flat() }
	for _, voice in own do
		voice.preload(Clips.STEPS)
	end
	local turn = 0
	local function play(kind: string, volume: number, move: Move)
		if not audible then
			return
		end
		turn = turn % #own + 1
		own[turn].play(Clips.STEPS, pick(kind, move), GAIN * volume * (0.88 + math.random() * 0.2), pace(kind))
	end

	local stood = M.Grass -- последняя опора: в прыжке движок сообщает Air
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = false
	local function under(h: Humanoid): string
		if h.FloorMaterial ~= M.Air then
			stood = h.FloorMaterial
		end
		local root = h.RootPart
		if root and h.Parent then
			params.FilterDescendantsInstances = { h.Parent }
			local hit = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), params)
			if hit and hit.Material == M.Water then
				return "Water"
			end
		end
		return Steps.surface(stood)
	end

	-- прыжок и приземление
	local function follow(character: Model)
		local h = character:WaitForChild("Humanoid", 20)
		local root = character:WaitForChild("HumanoidRootPart", 20)
		if not (h and h:IsA("Humanoid") and root and root:IsA("BasePart")) then
			return
		end
		local function mute(d: Instance)
			if d:IsA("Sound") then
				d.Volume = 0
				d:Stop()
				task.defer(d.Destroy, d)
			end
		end
		for _, d in root:GetChildren() do
			mute(d)
		end
		root.ChildAdded:Connect(mute)
		local fall = 0
		h.StateChanged:Connect(function(_, now)
			if now == Enum.HumanoidStateType.Jumping then
				play(under(h), 0.3, "Jump")
			elseif now == Enum.HumanoidStateType.Freefall then
				fall = os.clock()
			elseif now == Enum.HumanoidStateType.Landed then
				local air = os.clock() - fall
				if air > 0.18 then -- на ступенях движок тоже «падает», это не прыжок
					local loud = math.clamp(0.28 + air * 0.4, 0.28, 0.62)
					play(under(h), loud, "Land")
				end
			end
		end)
	end
	local player = Players.LocalPlayer
	task.spawn(function()
		local scripts = player:WaitForChild("PlayerScripts", 20)
		local stock = scripts and scripts:WaitForChild("RbxCharacterSounds", 20)
		if stock and stock:IsA("LocalScript") then
			stock.Enabled = false
		end
		if player.Character then
			follow(player.Character)
		end
		player.CharacterAdded:Connect(follow)
	end)

	local foot = 0
	local rung = 0
	local controller = {}
	-- phase — та же, что качает камеру: шаг слышен в нижней точке.
	function controller.update(h: Humanoid?, phase: number, moving: boolean, gait: Gait, sound: boolean)
		audible = sound
		local now = math.floor((phase - math.pi * 0.75) / math.pi)
		local beat = now ~= foot
		foot = now
		local root = h and h.RootPart
		if not (h and root) then
			return
		end
		if h:GetState() == Enum.HumanoidStateType.Climbing then
			local y = root.Position.Y
			if math.abs(y - rung) > 1.7 then
				rung = y
				play("Ladder", 0.42, "")
			end
			return
		end
		rung = root.Position.Y
		if beat and moving and h.FloorMaterial ~= M.Air then
			local v = root.AssemblyLinearVelocity
			if v.X * v.X + v.Z * v.Z > 2 then -- упёрся в стену: ноги стоят
				play(under(h), LOUD[gait], if gait == "Run" then "Run" else "")
			end
		end
	end
	return controller
end

-- ============================================================ чужие шаги

type Spot = { part: BasePart, voice: Clips.Voice }
local spots: { Spot } = {}
local nextSpot = 0
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude
ground.IgnoreWater = false

function Steps.other(root: BasePart, floor: number, distance: number, running: boolean)
	if not audible or distance > HEARD then
		return
	end
	ground.FilterDescendantsInstances = { root.Parent :: Instance }
	local at = root.Position
	local hit = workspace:Raycast(Vector3.new(at.X, floor + 1.2, at.Z), Vector3.new(0, -2.6, 0), ground)
	if not hit then
		return
	end
	nextSpot = nextSpot % POOL + 1
	local spot = spots[nextSpot]
	if not spot then
		local part = Instance.new("Part")
		part.Name, part.Size, part.Transparency = "ZoneStep", Vector3.one * 0.2, 1
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Parent = workspace
		spot = { part = part, voice = Clips.on(part, HEARD) }
		spots[nextSpot] = spot
	end
	spot.part.Position = hit.Position
	local kind = Steps.surface(hit.Material)
	spot.voice.play(Clips.STEPS, pick(kind, if running then "Run" else ""), GAIN * (if running then 0.85 else 0.5), pace(kind))
end

return Steps
