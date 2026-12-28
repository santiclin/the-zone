--!strict
-- Выбор разговора под людей и обстановку, подстановка имён. Чистая логика.

local ServerStorage = game:GetService("ServerStorage")
local Chatter = require(ServerStorage.ZoneServer.Data.Chatter)

type Talk = Chatter.Talk

export type Scene = {
	factions: { string }, -- кто стоит рядом, по одной записи на человека
	night: boolean,
	events: { [string]: boolean }, -- виды идущих событий
	completed: { [string]: any },
	rank: number,
	words: { [string]: string }, -- подстановки
	heard: { [string]: number }, -- разговор → каким по счёту он звучал в последний раз
}

local SLOWEST = 0.92 -- самый низкий голос звучит медленнее записи (VoiceController)

local Conversation = {}

local COMMON: { [string]: boolean } = { Drifters = true, Freedom = true, Researchers = true }

function Conversation.voices(talk: Talk): number
	local most = 1
	for _, line in talk.lines do
		most = math.max(most, line.who)
	end
	return most
end

-- Кто из стоящих может вести этот разговор: их номера в scene.factions. nil — людей не хватает.
function Conversation.cast(talk: Talk, scene: Scene): { number }?
	local out: { number } = {}
	local need = Conversation.voices(talk)
	for i, faction in scene.factions do
		local fits = if talk.factions then table.find(talk.factions, faction) ~= nil else COMMON[faction] == true
		if fits and #out < need then
			table.insert(out, i)
		end
	end
	return if #out == need then out else nil
end

function Conversation.fits(talk: Talk, scene: Scene): boolean
	if talk.night ~= nil and talk.night ~= scene.night then
		return false
	elseif talk.event and not scene.events[talk.event] then
		return false
	elseif talk.after and scene.completed[talk.after] == nil then
		return false
	elseif talk.minRank and scene.rank < talk.minRank then
		return false
	elseif talk.maxRank and scene.rank > talk.maxRank then
		return false
	elseif talk.needs and scene.words[talk.needs] == nil then
		return false
	end
	return Conversation.cast(talk, scene) ~= nil
end

-- Сначала то, чего игрок ещё не слышал; слышанное — начиная с самого давнего.
function Conversation.choose(talks: { Talk }, scene: Scene, rng: () -> number): Talk?
	local pool: { Talk } = {}
	local oldest = math.huge
	for _, talk in talks do
		if not Conversation.fits(talk, scene) then
			continue
		end
		local at = scene.heard[talk.id] or 0
		if at < oldest then
			oldest = at
			table.clear(pool)
		end
		if at == oldest then
			table.insert(pool, talk)
			-- о том, что происходит прямо сейчас, говорят охотнее
			if talk.event or talk.after or talk.minRank then
				table.insert(pool, talk)
			end
		end
	end
	if #pool == 0 then
		return nil
	end
	return pool[math.clamp(math.floor(rng() * #pool) + 1, 1, #pool)]
end

function Conversation.fill(text: string, words: { [string]: string }): string
	return (text:gsub("{(%a+)}", function(key)
		return words[key] or ""
	end))
end

-- Сколько секунд звучит реплика: столько же её читают.
function Conversation.seconds(text: string, clip: { from: number, to: number }?): number
	local read = math.clamp(1.6 + (utf8.len(text) or #text) * 0.055, 2.4, 8)
	return if clip then math.max(read, (clip.to - clip.from) / SLOWEST) else read
end

return Conversation
