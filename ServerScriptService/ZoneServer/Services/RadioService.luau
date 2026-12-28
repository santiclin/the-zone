--!strict
-- Эфир Зоны: новости для КПК и радиоперехваты на экране, а также события, которые видны на карте.
-- Сам ничего не придумывает: пишут сюда ALifeService и EventService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Config = require(Shared.Config)

local PlayerService = require(script.Parent.PlayerService)

local RadioService = {}

local KEEP = 30
local PREFIX = "Радиоперехват. "

local news: { { text: string, hour: number } } = {}
local events: { Types.EventView } = {}
local lastLoud = -math.huge

local function changed()
	for _, s in PlayerService.all() do
		PlayerService.markDirty(s, "Zone")
	end
end

-- Новость попадает в КПК всегда. На экран — сразу (urgent) или если эфир давно молчал.
function RadioService.say(text: string, urgent: boolean?)
	table.insert(news, 1, { text = text, hour = Lighting.ClockTime })
	while #news > KEEP do
		table.remove(news)
	end
	changed()
	if urgent or os.clock() - lastLoud >= Config.ALife.NewsInterval then
		lastLoud = os.clock()
		for _, s in PlayerService.all() do
			if s.loaded then
				PlayerService.notify(s.player, "Radio", PREFIX .. text, 7)
			end
		end
	end
end

-- Показать событие на карте или обновить его.
function RadioService.put(view: Types.EventView)
	for i, old in events do
		if old.id == view.id then
			events[i] = view
			changed()
			return
		end
	end
	table.insert(events, view)
	changed()
end

function RadioService.drop(id: string)
	for i, old in events do
		if old.id == id then
			table.remove(events, i)
			changed()
			return
		end
	end
end

-- Новая игра или загрузка: прежние новости к ней не относятся.
function RadioService.clear()
	table.clear(news)
	table.clear(events)
	lastLoud = -math.huge
	changed()
end

function RadioService.init()
	PlayerService.registerSnapshot("Zone", "ZoneSync", function(): Types.ZoneSnapshot
		return { events = events, news = news }
	end, 0.5)
end

function RadioService.start() end

return RadioService
