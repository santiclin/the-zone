--!strict
-- Рейтинг игрока: очки, ранг и место среди сталкеров. Остальных ведёт ALifeService (Core/People).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Ranks = require(Shared.Ranks)

local Rating = require(ServerStorage.ZoneServer.Core.Rating)
local People = require(ServerStorage.ZoneServer.Core.People)

local PlayerService = require(script.Parent.PlayerService)
local AIService = require(script.Parent.AIService)
local FactionService = require(script.Parent.FactionService)
local QuestService = require(script.Parent.QuestService)
local AnomalyService = require(script.Parent.AnomalyService)

type Session = PlayerService.Session

local RatingService = {}

RatingService.You = "Меченый"
local TOP = 20

-- Люди отрядов. Подставляет ALifeService: он зависит от этого модуля.
RatingService.people = (function()
	return nil
end) :: () -> People.State?

local places: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Место игрока; заодно говорит, когда он вошёл в двадцатку или в десятку.
local function review(s: Session)
	local state = RatingService.people()
	if state == nil then
		return
	end
	local _, place = People.table(state, RatingService.You, s.profile.rating, 0)
	local before = places[s.player]
	places[s.player] = place
	if before == nil or place >= before then
		return
	end
	for _, mark in { 1, 3, 10, TOP } do
		if place <= mark and before > mark then
			PlayerService.notify(
				s.player,
				"Success",
				if mark == 1
					then "Вы лучший сталкер Зоны"
					else ("Рейтинг сталкеров: вы на %d-м месте"):format(place),
				6
			)
			return
		end
	end
end

function RatingService.add(s: Session, points: number)
	if points <= 0 then
		return
	end
	local _, before = Ranks.of(s.profile.rating)
	s.profile.rating = Rating.add(s.profile.rating, points)
	local rank, after = Ranks.of(s.profile.rating)
	PlayerService.markDirty(s, "Ladder")
	if after > before then
		PlayerService.notify(s.player, "Success", "Новый ранг: " .. rank.name, 7)
	end
	review(s)
end

-- Счёт у людей изменился: таблицу надо показать заново.
function RatingService.refresh()
	for _, s in PlayerService.all() do
		PlayerService.markDirty(s, "Ladder")
	end
end

local function snapshot(s: Session): Types.LadderSnapshot
	local state = RatingService.people() or { list = {}, graves = {} }
	local rows, place = People.table(state, RatingService.You, s.profile.rating, TOP)
	return {
		score = math.floor(s.profile.rating),
		place = place,
		total = #state.list + 1,
		rows = rows,
		graves = state.graves,
	}
end

function RatingService.init()
	PlayerService.registerSnapshot("Ladder", "LadderSync", snapshot, 2)
	AIService.NpcKilled:Connect(function(killer, archetype, faction)
		local s = if killer then PlayerService.ready(killer) else nil
		-- за убийство мирных рейтинга нет
		if s and FactionService.isHostile(s, faction) then
			RatingService.add(s, Rating.kill(archetype))
		end
	end)
	QuestService.Finished:Connect(function(s, def)
		RatingService.add(s, Rating.quest(def.story == true))
	end)
	AnomalyService.ArtifactTaken:Connect(function(s)
		RatingService.add(s, Rating.Artifact)
	end)
	PlayerService.Reset:Connect(function(s)
		places[s.player] = nil
	end)
end

function RatingService.start() end

return RatingService
