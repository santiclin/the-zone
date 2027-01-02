--!strict
-- Прибор ночного видения: включён ли он и сколько в нём заряда. Картинку делает клиент (NightVision).
-- Заряд не хранится в сохранении: после загрузки прибор полон.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Goggles = require(ServerStorage.ZoneServer.Core.Goggles)
local InventoryCore = require(ServerStorage.ZoneServer.Core.Inventory)
local Items = require(ReplicatedStorage.Zone.Shared.Items)

local Lib = script.Parent.Parent.Lib
local Net = require(Lib.Net)
local PlayerService = require(script.Parent.PlayerService)

local GogglesService = {}

local ITEM = "tool_nvg"
local TICK = 1
local charges: { [Player]: number } = {}

local function on(s: PlayerService.Session): boolean
	return s.character ~= nil and s.character:GetAttribute("ZoneNvg") == true
end

local function set(s: PlayerService.Session, value: boolean)
	if s.character then
		s.character:SetAttribute("ZoneNvg", if value then true else nil)
	end
end

local function show(player: Player, charge: number)
	local shown = math.round(charge * 100) / 100
	if player:GetAttribute("ZoneNvgCharge") ~= shown then
		player:SetAttribute("ZoneNvgCharge", shown)
	end
end

local function owns(s: PlayerService.Session): boolean
	return InventoryCore.countOf(s.profile.inventory, ITEM) > 0
end

function GogglesService.init()
	assert(Items.exists(ITEM), "нет предмета " .. ITEM)
	Net.onEvent("SetNvg", 4, 4, function(player: Player, want: any)
		local s = PlayerService.alive(player)
		if type(want) ~= "boolean" or s == nil then
			return
		end
		if want and not owns(s) then
			PlayerService.notify(player, "Info", "Прибора ночного видения нет", 2.5)
		elseif want and not Goggles.ready(charges[player] or 1) then
			PlayerService.notify(
				player,
				"Info",
				"Прибор разряжен, дайте ему отдохнуть",
				2.5
			)
		else
			set(s, want)
		end
	end)
	PlayerService.Loaded:Connect(function(s)
		charges[s.player] = 1
		show(s.player, 1)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		charges[player] = nil
	end)
end

function GogglesService.start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			for player, s in PlayerService.all() do
				local working = on(s)
				local charge = Goggles.step(charges[player] or 1, working, TICK)
				charges[player] = charge
				show(player, charge)
				if working and (charge <= 0 or not owns(s)) then
					set(s, false)
					if charge <= 0 then
						PlayerService.notify(
							player,
							"Info",
							"Прибор ночного видения разрядился",
							3
						)
					end
				end
			end
		end
	end)
end

return GogglesService
