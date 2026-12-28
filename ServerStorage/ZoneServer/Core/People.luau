--!strict
-- Люди отрядов поимённо: кто жив, у кого какой счёт, кто погиб. Чистая логика.
-- Число бойцов ведёт Core/ALife, здесь имена подгоняются под него (reconcile).

local ServerStorage = game:GetService("ServerStorage")
local Legends = require(ServerStorage.ZoneServer.Data.Legends)
local NpcNames = require(ServerStorage.ZoneServer.Data.NpcNames)

export type Person = {
	name: string,
	faction: string,
	squad: string,
	score: number,
}

export type Grave = {
	name: string,
	faction: string,
	score: number,
	place: number, -- место в рейтинге перед гибелью
	killer: string?, -- кто убил, если известно
}

export type State = {
	list: { Person },
	graves: { Grave }, -- последние погибшие, свежие в начале
}

-- Отряд, у которого люди записаны поимённо.
export type Crew = { id: string, faction: string, size: number }

export type Event = { kind: "Died" | "Joined", person: Person, place: number }

export type Row = { place: number, name: string, faction: string, score: number, you: boolean }

local People = {}

local GRAVES = 6
local CEILING = 4500 -- чем ближе к нему счёт, тем медленнее он растёт
local FRESH_MIN, FRESH_MAX = 30, 2200 -- с чем приходят на место погибших

-- Люди с баз: в поле не ходят, поэтому список лучших не пустеет, даже когда отряды выбиты.
local camps: { Crew } = {
	{ id = "camp_drifters", faction = "Drifters", size = 5 },
	{ id = "camp_bulwark", faction = "Bulwark", size = 3 },
	{ id = "camp_freedom", faction = "Freedom", size = 3 },
}
People.Camps = camps

-- Кого считают сталкерами. Солдаты и Хор в рейтинге не состоят.
local ranked: { [string]: boolean } =
	{ Drifters = true, Freedom = true, Bulwark = true, Scavengers = true, Researchers = true }

function People.ranked(faction: string): boolean
	return ranked[faction] == true
end

function People.crew(state: State, squad: string): { Person }
	local out: { Person } = {}
	for _, p in state.list do
		if p.squad == squad then
			table.insert(out, p)
		end
	end
	return out
end

function People.find(state: State, name: string): Person?
	for _, p in state.list do
		if p.name == name then
			return p
		end
	end
	return nil
end

-- Место с таким счётом: первое — у лучшего.
function People.place(state: State, score: number): number
	local place = 1
	for _, p in state.list do
		if p.score > score then
			place += 1
		end
	end
	return place
end

local function newcomer(state: State, crew: Crew, rng: () -> number): Person?
	local taken: { [string]: any } = {}
	for _, p in state.list do
		taken[p.name] = true
	end
	for _, g in state.graves do
		taken[g.name] = true
	end
	local name = NpcNames.pick(crew.faction, taken, function(n)
		return math.clamp(math.floor(rng() * n) + 1, 1, n)
	end)
	if name == nil then
		return nil
	end
	-- почти все они новички, но изредка с окраин возвращается бывалый
	local score = math.floor(FRESH_MIN + (FRESH_MAX - FRESH_MIN) * rng() ^ 5)
	return { name = name, faction = crew.faction, squad = crew.id, score = score }
end

-- Убрать человека. killer nil: кто убил, неизвестно.
function People.bury(state: State, person: Person, killer: string?): number
	local i = table.find(state.list, person)
	local place = People.place(state, person.score)
	if i then
		table.remove(state.list, i)
		table.insert(
			state.graves,
			1,
			{ name = person.name, faction = person.faction, score = person.score, place = place, killer = killer }
		)
		while #state.graves > GRAVES do
			table.remove(state.graves)
		end
	end
	return place
end

-- Человек ушёл из отряда жить на точке: из рейтинга он выбывает живым.
function People.leave(state: State, squad: string)
	local weakest: Person? = nil
	for _, p in People.crew(state, squad) do
		if weakest == nil or p.score < weakest.score then
			weakest = p
		end
	end
	local i = if weakest then table.find(state.list, weakest) else nil
	if i then
		table.remove(state.list, i)
	end
end

-- Кто гибнет в фоновом бою: слабых убивают чаще.
local function unlucky(crew: { Person }, rng: () -> number): Person
	local total = 0
	for _, p in crew do
		total += 1 / (p.score + 150)
	end
	local roll = rng() * total
	for _, p in crew do
		roll -= 1 / (p.score + 150)
		if roll <= 0 then
			return p
		end
	end
	return crew[#crew]
end

-- Подогнать имена под число бойцов в отрядах.
function People.reconcile(state: State, crews: { Crew }, rng: () -> number): { Event }
	local events: { Event } = {}
	local all = table.clone(crews)
	table.move(camps, 1, #camps, #all + 1, all)
	for _, crew in all do
		if not ranked[crew.faction] then
			continue
		end
		local list = People.crew(state, crew.id)
		while #list > crew.size do
			local person = unlucky(list, rng)
			table.remove(list, table.find(list, person) :: number)
			table.insert(events, { kind = "Died", person = person, place = People.bury(state, person, nil) })
		end
		while #list < crew.size do
			local person = newcomer(state, crew, rng)
			if person == nil then
				break
			end
			table.insert(list, person)
			table.insert(state.list, person)
			table.insert(events, { kind = "Joined", person = person, place = People.place(state, person.score) })
		end
	end
	return events
end

function People.new(crews: { Crew }, rng: () -> number): State
	local state: State = { list = {}, graves = {} }
	local all = table.clone(crews)
	table.move(camps, 1, #camps, #all + 1, all)
	for _, crew in all do
		local known: { Legends.Legend } = Legends[crew.id] or {}
		for i = 1, if ranked[crew.faction] then math.min(#known, crew.size) else 0 do
			local l = known[i]
			table.insert(state.list, { name = l.name, faction = crew.faction, squad = crew.id, score = l.score })
		end
	end
	People.reconcile(state, crews, rng)
	return state
end

-- Дело отряда идёт в счёт одному из его людей: чаще тому, кто сильнее. Возвращает, кому.
function People.gain(state: State, squad: string, points: number, rng: () -> number): Person?
	local crew = People.crew(state, squad)
	if #crew == 0 then
		return nil
	end
	local total = 0
	for _, p in crew do
		total += p.score + 200
	end
	local roll, who = rng() * total, crew[#crew]
	for _, p in crew do
		roll -= p.score + 200
		if roll <= 0 then
			who = p
			break
		end
	end
	who.score += points * math.max(0.05, 1 - who.score / CEILING)
	return who
end

-- Удача отряда расходится по своим: кому-то на базе группировки тоже достаётся.
function People.share(state: State, faction: string, points: number, rng: () -> number)
	for _, crew in camps do
		if crew.faction == faction then
			People.gain(state, crew.id, points, rng)
		end
	end
end

-- Первые most мест вместе с игроком. Второе значение — место самого игрока, оно бывает и ниже.
function People.table(state: State, you: string, score: number, most: number): ({ Row }, number)
	local all: { Row } = { { place = 0, name = you, faction = "Drifters", score = math.floor(score), you = true } }
	for _, p in state.list do
		table.insert(all, { place = 0, name = p.name, faction = p.faction, score = math.floor(p.score), you = false })
	end
	table.sort(all, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		elseif a.you ~= b.you then
			return a.you -- при равном счёте игрок выше
		end
		return a.name < b.name
	end)
	local mine, out = 0, {}
	for i, row in all do
		row.place = i
		if row.you then
			mine = i
		end
		if i <= most then
			table.insert(out, row)
		end
	end
	return out, mine
end

-- ============================================================ сохранение

export type SavedPeople = State

function People.save(state: State): State
	local out: State = { list = {}, graves = {} }
	for _, p in state.list do
		local copy = table.clone(p)
		copy.score = math.floor(p.score)
		table.insert(out.list, copy)
	end
	for _, g in state.graves do
		table.insert(out.graves, table.clone(g))
	end
	return out
end

local function text(v: any): string?
	return if type(v) == "string" and v ~= "" and #v <= 120 then v else nil
end

local function num(v: any, most: number): number
	return if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, most) else 0
end

function People.sanitize(raw: any): State?
	if type(raw) ~= "table" or type(raw.list) ~= "table" then
		return nil
	end
	local out: State = { list = {}, graves = {} }
	local seen: { [string]: boolean } = {}
	for i = 1, math.min(#raw.list, 200) do
		local r = raw.list[i]
		if type(r) ~= "table" then
			continue
		end
		local name, faction, squad = text(r.name), text(r.faction), text(r.squad)
		if name and faction and squad and ranked[faction] and not seen[name] then
			seen[name] = true
			table.insert(out.list, { name = name, faction = faction, squad = squad, score = num(r.score, 9999) })
		end
	end
	if type(raw.graves) == "table" then
		for i = 1, math.min(#raw.graves, GRAVES) do
			local r = raw.graves[i]
			local name, faction = nil :: string?, nil :: string?
			if type(r) == "table" then
				name, faction = text(r.name), text(r.faction)
			end
			if name and faction then
				table.insert(out.graves, {
					name = name,
					faction = faction,
					score = num(r.score, 9999),
					place = num(r.place, 999),
					killer = text(r.killer),
				})
			end
		end
	end
	return out
end

return People
