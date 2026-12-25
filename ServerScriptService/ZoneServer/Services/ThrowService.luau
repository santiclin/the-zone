--!strict
-- Метательные предметы: болт разряжает аномалию, граната взрывается по таймеру.
-- Клиент присылает только предмет и направление; полёт, взрыв и урон считает сервер.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Types = require(Shared.Types)

local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local Throwing = require(ServerStorage.ZoneServer.Core.Throwing)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local Markers = require(Lib.Markers)
local PlayerService = require(script.Parent.PlayerService)
local InventoryService = require(script.Parent.InventoryService)
local VitalsService = require(script.Parent.VitalsService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local AIService = require(script.Parent.AIService)
local AnomalyService = require(script.Parent.AnomalyService)

local ThrowService = {}

local T = Config.Throwing
local folder: Folder

local function blast(player: Player, position: Vector3, stats: Types.ThrowableStats)
	local damage, radius = stats.damage or 0, stats.radius or 0
	-- центр чуть выше земли, чтобы неровность пола не закрывала цель
	local center = position + Vector3.new(0, 1, 0)
	local npcFolder = Workspace:FindFirstChild("ZoneNpcs")

	local victims: { AIService.Npc } = {}
	for _, npc in AIService.all() do
		if npc.alive and (npc.root.Position - center).Magnitude < radius then
			table.insert(victims, npc)
		end
	end
	local characters: { any } = { folder, npcFolder }
	for _, s in PlayerService.all() do
		if s.character then
			table.insert(characters, s.character)
		end
	end
	local function reaches(target: Vector3): boolean
		return not EnvironmentService.isCombatDisabled(target)
			and Markers.raycast(center, target - center, characters) == nil
	end

	-- бросивший мог выйти, пока горел запал
	local attacker = if player.Parent then player else nil
	local hits: { Types.HitInfo } = {}
	for _, npc in victims do
		local at = npc.root.Position
		if reaches(at) then
			local amount = damage * Throwing.blastFactor((at - center).Magnitude, radius)
			local applied, killed = AIService.damage(npc, amount, "Bullet", attacker, T.BlastPenetration)
			table.insert(hits, {
				position = at,
				targetId = npc.id,
				damage = math.floor(applied * 10) / 10,
				headshot = false,
				killed = killed,
			})
		end
	end
	for _, s in PlayerService.all() do
		if s.loaded and not s.dead and s.root and (s.player == player or Config.Combat.AllowPvP) then
			local at = s.root.Position
			local factor = Throwing.blastFactor((at - center).Magnitude, radius)
			if factor > 0 and reaches(at) then
				VitalsService.damage(s.player, damage * factor, "Bullet", {
					source = "Граната",
					sourcePosition = center,
					penetration = T.BlastPenetration,
				})
			end
		end
	end
	AIService.noise(center, T.BlastNoise, player)
	Net.sendAll("Explosion", center, radius)
	if #hits > 0 and player.Parent then
		Net.send(player, "HitConfirm", -1, hits)
	end
end

-- Вид предмета: модель из ViewWeapons.Thrown, приваренная к невидимому телу. Нет модели: видно само тело.
local function dress(part: BasePart, kind: string)
	local zone = ReplicatedStorage:FindFirstChild("Zone")
	local assets = zone and zone:FindFirstChild("WorldAssets")
	local weapons = assets and assets:FindFirstChild("ViewWeapons")
	local thrown = weapons and weapons:FindFirstChild("Thrown")
	local look = thrown and thrown:FindFirstChild(kind)
	if not look then
		return
	end
	part.Transparency = 1
	for _, piece in look:GetChildren() do
		if piece:IsA("BasePart") then
			local clone = piece:Clone()
			clone.CFrame = part.CFrame * piece.CFrame
			clone.Anchored = false
			clone.Massless = true
			clone.Parent = part
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = clone
			weld.Parent = clone
		end
	end
end

local function launch(player: Player, id: string, origin: Vector3, direction: Vector3, stats: Types.ThrowableStats)
	local part = Instance.new("Part")
	part.Name = "Thrown_" .. id
	part.Size = if stats.kind == "Bolt" then Vector3.new(0.36, 0.17, 0.17) else Vector3.new(0.42, 0.5, 0.42)
	part.Color = if stats.kind == "Bolt" then Color3.fromRGB(150, 140, 125) else Color3.fromRGB(70, 80, 55)
	part.Material = Enum.Material.Metal
	part.CanQuery = false
	part.CFrame = CFrame.lookAt(origin, origin + direction)
	dress(part, stats.kind)
	part.Parent = folder
	part:SetNetworkOwner(nil)
	part.AssemblyAngularVelocity = Vector3.new(math.random(-14, 14), math.random(-14, 14), math.random(-14, 14))
	part.AssemblyLinearVelocity = direction * T.Speed + Vector3.new(0, T.Lift, 0)

	task.spawn(function()
		local deadline = os.clock() + (if stats.kind == "Bolt" then T.BoltLifetime else stats.fuse or 3)
		local discharged = false
		while os.clock() < deadline and part.Parent do
			if stats.kind == "Bolt" and not discharged then
				discharged = AnomalyService.discharge(part.Position)
			end
			task.wait(0.05)
		end
		local at = if part.Parent then part.Position else nil
		part:Destroy()
		if at and stats.kind == "Grenade" then
			blast(player, at, stats)
		end
	end)
end

local function throw(player: Player, itemId: any, direction: any)
	if not Net.isString(itemId) or not Net.isVector(direction) then
		return
	end
	local dir = direction :: Vector3
	if dir.Magnitude < 0.5 or dir.Magnitude > 1.5 then
		return
	end
	dir = dir.Unit
	local s = PlayerService.alive(player)
	local def = Items.get(itemId)
	local stats = def and def.throwable
	if s == nil or stats == nil or s.reloading or os.clock() < s.busyUntil then
		return
	end
	if stats.kind == "Grenade" and s.combatDisabled then
		PlayerService.notify(player, "Warning", "В лагере гранаты бросать нельзя", 2)
		return
	end
	local head = (s.head or s.root) :: BasePart
	local origin = head.Position + dir * 2.5
	if Markers.raycast(head.Position, dir * 3, { s.character :: any, folder }) then
		PlayerService.notify(player, "Warning", "Слишком близко к препятствию", 2)
		return
	end
	if not InventoryCore.removeById(s.profile.inventory, itemId, 1) then
		return
	end
	s.busyUntil = os.clock() + T.Cooldown
	InventoryService.changed(s)
	launch(player, itemId, origin, dir, stats)
end

function ThrowService.init()
	local f = Instance.new("Folder")
	f.Name = "ZoneThrown"
	f.Parent = Workspace
	folder = f
	Net.onEvent("ThrowItem", 2, 2, throw)
end

function ThrowService.start() end

return ThrowService
