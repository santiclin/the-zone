--!strict
-- За что растёт рейтинг: убитые враги, сданные задания, найденные артефакты, события. Чистая логика.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Zone.Shared.Types)

local Rating = {}

Rating.Most = 9999
Rating.Artifact = 12
Rating.Emission = 10
Rating.Point = 60 -- занял точку
Rating.Head = 0.12 -- доля счёта убитого соперника из рейтинга, которая достаётся победителю

local QUEST_STORY = 45
local QUEST_SIDE = 22

local kills: { [string]: number } = {
	mut_gnawer = 2,
	mut_howler = 5,
	mut_bloater = 6,
	mut_crawler = 8,
	mut_tusker = 10,
	mut_shade = 28,
	mut_puppeteer = 40,
	mut_behemoth = 70,
	zombie = 5,
	rookie_drifter = 4,
	campfire_drifter = 4,
	bandit_scout = 5,
	bandit_raider = 8,
	deserter = 9,
	veteran_drifter = 12,
	village_guard = 14,
	military_patrol = 14,
	choir_exo = 30,
	leader = 60,
}

-- Каким бойца считают в Зоне, если своего счёта у него нет.
local standing: { [string]: number } = {
	bandit_raider = 300,
	deserter = 350,
	veteran_drifter = 850,
	village_guard = 900,
	military_patrol = 800,
	scientist = 250,
	choir_exo = 1900,
}

function Rating.kill(archetype: string): number
	return kills[archetype] or 3
end

function Rating.standing(archetype: string): number
	return standing[archetype] or 0
end

function Rating.quest(story: boolean): number
	return if story then QUEST_STORY else QUEST_SIDE
end

function Rating.add(value: number, delta: number): number
	return math.clamp(value + delta, 0, Rating.Most)
end

-- В прежних сохранениях счёта нет: он складывается из убитых и сданных заданий.
function Rating.sanitize(
	raw: any,
	killed: { [string]: number },
	quests: Types.QuestLog,
	getQuest: (string) -> Types.QuestDef?
): number
	if type(raw) == "number" and raw == raw then
		return math.floor(Rating.add(raw, 0))
	end
	local sum = 0
	for id, n in killed do
		sum += Rating.kill(id) * n
	end
	for id in quests.completed do
		local def = getQuest(id)
		sum += Rating.quest(def ~= nil and def.story == true)
	end
	return math.floor(Rating.add(sum, 0))
end

return Rating
