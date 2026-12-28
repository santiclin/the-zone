--!strict
-- Чистая проверка: может ли игрок взять, выполнить и сдать каждое задание на данной карте.
-- Описание карты (WorldInfo) собирает ReachabilityService по маркерам Zone_*.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Zone.Shared.Types)
local Items = require(ReplicatedStorage.Zone.Shared.Items)
local Arena = require(script.Parent.Parent.Data.Arena)

type QuestDef = Types.QuestDef
type Set = { [string]: boolean }

export type WorldInfo = {
	npcs: Set, -- id торговцев и квестодателей, стоящих на карте
	regions: Set, -- RegionId объёмов Zone_RegionVolume
	objectives: Set, -- ObjectiveId объектов Zone_QuestObject
	kills: Set, -- "<archetypeId>" и "faction:<id>" из точек спавна
	items: Set, -- "<itemId>" и "category:<категория>", которые можно добыть
	shelter: boolean, -- есть ли укрытие от выброса
	arena: boolean, -- есть ли ворота на ринг
	posts: Set, -- Garrison точек появления: места, которые можно зачистить
	finale: Set, -- Role точек Zone_FinalePoint
	escorts: Set, -- GuestId людей, которых можно довести до места
}

local Reachability = {}

local FINALE: { [string]: { string } } = {
	finale_battle = { "Start", "Portal", "Rally" },
	finale_portal = { "Final", "Hall" },
	finale_capsules = { "Capsule" },
}

local function objectiveProblem(kind: string, target: string, world: WorldInfo): string?
	if kind == "Kill" then
		return if target == "any" or world.kills[target]
			then nil
			else "нет точки спавна для цели " .. target
	elseif kind == "Collect" then
		return if world.items[target] then nil else "негде добыть " .. target
	elseif kind == "Reach" then
		return if world.regions[target] then nil else "нет Zone_RegionVolume с RegionId=" .. target
	elseif kind == "Interact" then
		return if world.objectives[target] then nil else "нет Zone_QuestObject с ObjectiveId=" .. target
	elseif kind == "Talk" then
		return if world.npcs[target] then nil else "нет на карте NPC " .. target
	elseif kind == "Event" then
		if target == "EmissionSurvived" then
			return if world.shelter then nil else "нет укрытия от выброса"
		end
		if Arena.get(target) then
			return if world.arena then nil else "нет ворот арены"
		end
		local post = string.match(target, "^Clear:(.+)$")
		if post then
			return if world.posts[post] then nil else "нет точек появления с Garrison=" .. post
		end
		local guest = string.match(target, "^Escort:(.+)$")
		if guest then
			return if world.escorts[guest] then nil else "некого довести: GuestId=" .. guest
		end
		local parts = FINALE[target]
		if parts then
			for _, role in parts do
				if not world.finale[role] then
					return "нет Zone_FinalePoint с Role=" .. role
				end
			end
			return nil
		end
		return "неизвестное событие " .. target
	end
	return "неизвестный тип цели " .. kind
end

export type Box = { id: string, needs: string? } -- контейнер карты и ключ от него, если он заперт

-- Какие ключи можно получить: из заданий и из контейнеров, до которых дошёл черёд.
function Reachability.keys(quests: { [string]: QuestDef }, boxes: { Box }, inside: { [string]: string }): Set
	local out: Set = {}
	for _, def in quests do
		for _, obj in def.objectives do
			if obj.gives then
				out[obj.gives] = true
			end
		end
		local items: { { id: string, count: number } } = def.rewards.items or {}
		for _, reward in items do
			if Items.isKey(reward.id) then
				out[reward.id] = true
			end
		end
	end
	local changed = true
	while changed do
		changed = false
		for _, box in boxes do
			local key = inside[box.id]
			if key and not out[key] and (box.needs == nil or out[box.needs]) then
				out[key] = true
				changed = true
			end
		end
	end
	return out
end

-- Возвращает {questId -> список причин}. Пустая таблица — проходимы все задания.
function Reachability.check(quests: { [string]: QuestDef }, world: WorldInfo): { [string]: { string } }
	local out: { [string]: { string } } = {}
	local function add(id: string, text: string)
		local list = out[id] or {}
		out[id] = list
		table.insert(list, text)
	end
	for id, def in quests do
		if not world.npcs[def.giver] then
			add(id, "нет на карте NPC " .. def.giver)
		end
		if def.receiver and not world.npcs[def.receiver] then
			add(id, "нет на карте NPC " .. def.receiver)
		end
		for _, obj in def.objectives do
			local problem = objectiveProblem(obj.kind, obj.target, world)
			if problem then
				add(id, problem)
			end
		end
	end
	-- задание, стоящее после непроходимого, тоже недоступно
	local changed = true
	while changed do
		changed = false
		for id, def in quests do
			if out[id] == nil then
				local requires: { string } = def.requires or {}
				for _, req in requires do
					if out[req] or quests[req] == nil then
						add(id, "не выполнить предыдущее задание " .. req)
						changed = true
					end
				end
				local any = def.requiresAny
				if any and out[id] == nil then
					local open = false
					for _, req in any do
						open = open or (quests[req] ~= nil and out[req] == nil)
					end
					if not open then
						add(id, "не выполнить ни одну из веток перед заданием")
						changed = true
					end
				end
			end
		end
	end
	return out
end

return Reachability
