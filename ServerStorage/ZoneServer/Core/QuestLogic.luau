--!strict
-- Чистая логика квестов: доступность, принятие, прогресс, сдача.
-- Цели Collect не хранят прогресс: он считается по инвентарю в момент проверки.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Zone.Shared
local Types = require(Shared.Types)
local Items = require(Shared.Items)
local ReputationCore = require(script.Parent.Reputation)

type QuestDef = Types.QuestDef
type QuestLog = Types.QuestLog
type QuestProgress = Types.QuestProgress

export type CountFn = (target: string) -> number

local QuestLogic = {}

function QuestLogic.newLog(): QuestLog
	return { active = {}, completed = {} }
end

function QuestLogic.sanitize(raw: any, getDef: (string) -> QuestDef?): QuestLog
	local log = QuestLogic.newLog()
	if type(raw) ~= "table" then
		return log
	end
	if type(raw.completed) == "table" then
		for id, n in raw.completed do
			if type(id) == "string" and getDef(id) and type(n) == "number" then
				log.completed[id] = math.max(1, math.floor(n))
			end
		end
	end
	if type(raw.active) == "table" then
		for id, p in raw.active do
			local def = if type(id) == "string" then getDef(id) else nil
			if def and type(p) == "table" then
				local progress: { number } = {}
				for i = 1, #def.objectives do
					local v = if type(p.progress) == "table" then p.progress[i] else nil
					progress[i] = if type(v) == "number"
						then math.clamp(math.floor(v), 0, def.objectives[i].count)
						else 0
				end
				log.active[id] = {
					id = id,
					progress = progress,
					acceptedAt = if type(p.acceptedAt) == "number" then p.acceptedAt else 0,
				}
			end
		end
	end
	QuestLogic.catchUp(log, getDef)
	return log
end

local function reached(log: QuestLog, ids: { string }): boolean
	for _, id in ids do
		if log.active[id] or log.completed[id] then
			return true
		end
	end
	return false
end

-- Новые задания посреди сюжета не возвращают назад того, кто это место уже прошёл: они засчитаны без награды.
function QuestLogic.catchUp(log: QuestLog, getDef: (string) -> QuestDef?)
	local queue: { string } = {}
	for id in log.active do
		table.insert(queue, id)
	end
	for id in log.completed do
		table.insert(queue, id)
	end
	while #queue > 0 do
		local def = getDef(table.remove(queue) :: string)
		local requires: { string } = if def and def.story and def.requires then def.requires else {}
		for _, id in requires do
			local before = getDef(id)
			local since = before and before.since
			if since and not reached(log, { id }) and reached(log, since) then
				log.completed[id] = 1
				table.insert(queue, id)
			end
		end
	end
end

function QuestLogic.isAvailable(log: QuestLog, def: QuestDef, rep: ReputationCore.ReputationMap): (boolean, string?)
	if log.active[def.id] then
		return false, "Задание уже взято"
	end
	if log.completed[def.id] then
		return false, "Задание уже выполнено"
	end
	if def.requires then
		for _, req in def.requires do
			if not log.completed[req] then
				return false, "Сначала выполните предыдущие задания"
			end
		end
	end
	if def.requiresAny then
		local one = false
		for _, id in def.requiresAny do
			one = one or log.completed[id] ~= nil
		end
		if not one then
			return false, "Сначала выполните предыдущие задания"
		end
	end
	if def.excludes then
		for _, other in def.excludes do
			if log.active[other] or log.completed[other] then
				return false, "Вы уже выбрали другую сторону"
			end
		end
	end
	if def.minReputation then
		if ReputationCore.get(rep, def.minReputation.faction) < def.minReputation.value then
			return false, "Недостаточная репутация"
		end
	end
	return true, nil
end

function QuestLogic.accept(
	log: QuestLog,
	def: QuestDef,
	rep: ReputationCore.ReputationMap,
	now: number
): (boolean, string?)
	local ok, reason = QuestLogic.isAvailable(log, def, rep)
	if not ok then
		return false, reason
	end
	local progress: { number } = {}
	for i = 1, #def.objectives do
		progress[i] = 0
	end
	log.active[def.id] = { id = def.id, progress = progress, acceptedAt = now }
	return true, nil
end

-- Текущий прогресс цели (Collect — по инвентарю).
function QuestLogic.current(def: QuestDef, progress: QuestProgress, index: number, countOf: CountFn): number
	local obj = def.objectives[index]
	if obj.kind == "Collect" then
		return math.min(obj.count, countOf(obj.target))
	end
	return math.min(obj.count, progress.progress[index] or 0)
end

function QuestLogic.isComplete(def: QuestDef, progress: QuestProgress, countOf: CountFn): boolean
	for i, obj in def.objectives do
		if QuestLogic.current(def, progress, i, countOf) < obj.count then
			return false
		end
	end
	return true
end

-- Сделана ли цель хоть в одном взятом или сданном задании. По этому карта помнит, что игрок в ней изменил.
function QuestLogic.did(
	log: QuestLog,
	defs: { [string]: QuestDef },
	kind: Types.QuestObjectiveKind,
	target: string
): boolean
	for id, def in defs do
		local progress = log.active[id]
		local completed = log.completed[id] ~= nil
		if not completed and progress == nil then
			continue
		end
		for i, obj in def.objectives do
			if obj.kind == kind and obj.target == target then
				if completed or (progress and (progress.progress[i] or 0) >= obj.count) then
					return true
				end
			end
		end
	end
	return false
end

-- Зарегистрировать игровое событие. keys — все ключи, которыми может совпасть цель
-- (например, для убийства: {"mut_gnawer", "faction:Mutants"}). Возвращает изменённые квесты.
function QuestLogic.record(
	log: QuestLog,
	getDef: (string) -> QuestDef?,
	kind: Types.QuestObjectiveKind,
	keys: { string },
	amount: number?
): { string }
	local changed: { string } = {}
	for id, progress in log.active do
		local def = getDef(id)
		if def == nil then
			continue
		end
		local touched = false
		for i, obj in def.objectives do
			if obj.kind == kind and table.find(keys, obj.target) ~= nil then
				-- «Поговорить» засчитывается только после предыдущих целей (кроме Collect — она по инвентарю)
				if kind == "Talk" or obj.inOrder then
					local blocked = false
					for j = 1, i - 1 do
						local prev = def.objectives[j]
						if prev.kind ~= "Collect" and (progress.progress[j] or 0) < prev.count then
							blocked = true
							break
						end
					end
					if blocked then
						continue
					end
				end
				local before = progress.progress[i] or 0
				if before < obj.count then
					progress.progress[i] = math.min(obj.count, before + (amount or 1))
					touched = true
				end
			end
		end
		if touched then
			table.insert(changed, id)
		end
	end
	return changed
end

-- Цель Interact взятого задания, до которой ещё не дошла очередь: текст того, что надо сделать раньше.
function QuestLogic.tooEarly(log: QuestLog, getDef: (string) -> QuestDef?, target: string): string?
	for id, progress in log.active do
		local def = getDef(id)
		local objectives: { Types.QuestObjectiveDef } = if def then def.objectives else {}
		for i, obj in objectives do
			if obj.kind ~= "Interact" or obj.target ~= target or not obj.inOrder then
				continue
			end
			for j = 1, i - 1 do
				local prev = objectives[j]
				if prev.kind ~= "Collect" and (progress.progress[j] or 0) < prev.count then
					return prev.text
				end
			end
		end
	end
	return nil
end

export type Quarry = { quest: string, index: number, target: string, left: number, trophy: boolean }

-- На кого игрок сейчас охотится по заданиям и сколько ещё нужно. trophy — нужна добыча с туши, а не само убийство.
function QuestLogic.quarry(log: QuestLog, getDef: (string) -> QuestDef?, countOf: CountFn): { Quarry }
	local out: { Quarry } = {}
	for id, progress in log.active do
		local def = getDef(id)
		if def == nil then
			continue
		end
		for i, obj in def.objectives do
			local source = if obj.kind == "Collect" then obj.source else nil
			local trophy = source ~= nil
			local have = if trophy then countOf(obj.target) else progress.progress[i] or 0
			if (trophy or obj.kind == "Kill") and have < obj.count then
				local q: Quarry = {
					quest = id,
					index = i,
					target = source or obj.target,
					left = obj.count - have,
					trophy = trophy :: any,
				}
				table.insert(out, q)
			end
		end
	end
	return out
end

-- Засчитать цель, которую больше не выполнить: таких в Зоне не осталось.
function QuestLogic.credit(log: QuestLog, def: QuestDef, index: number, amount: number)
	local progress = log.active[def.id]
	local obj = def.objectives[index]
	if progress and obj then
		progress.progress[index] = math.min(obj.count, (progress.progress[index] or 0) + amount)
	end
end

-- Ключи, которые игрок уже заслужил: цель с gives выполнена или задание с ключом в награде сдано.
function QuestLogic.earnedKeys(log: QuestLog, defs: { [string]: QuestDef }): { string }
	local out: { string } = {}
	for id, def in defs do
		local progress, done = log.active[id], log.completed[id] ~= nil
		for i, obj in def.objectives do
			if obj.gives and (done or progress and (progress.progress[i] or 0) >= obj.count) then
				table.insert(out, obj.gives)
			end
		end
		local items: { { id: string, count: number } } = def.rewards.items or {}
		for _, reward in items do
			if done and Items.isKey(reward.id) then
				table.insert(out, reward.id)
			end
		end
	end
	return out
end

function QuestLogic.finish(log: QuestLog, def: QuestDef)
	log.active[def.id] = nil
	log.completed[def.id] = (log.completed[def.id] or 0) + 1
end

function QuestLogic.abandon(log: QuestLog, def: QuestDef): (boolean, string?)
	if log.active[def.id] == nil then
		return false, "NOT_FOUND"
	end
	if def.story then
		return false, "LOCKED"
	end
	log.active[def.id] = nil
	return true, nil
end

function QuestLogic.view(def: QuestDef, progress: QuestProgress?, countOf: CountFn, giverName: string): Types.QuestView
	local objectives = {}
	local ready = progress ~= nil
	for i, obj in def.objectives do
		local cur = if progress then QuestLogic.current(def, progress, i, countOf) else 0
		local done = cur >= obj.count
		if not done then
			ready = false
		end
		table.insert(objectives, { text = obj.text, current = cur, required = obj.count, done = done, hint = obj.hint })
	end
	return {
		id = def.id,
		title = def.title,
		description = def.description,
		story = def.story,
		giver = def.giver,
		giverName = giverName,
		ready = ready,
		objectives = objectives,
		rewards = def.rewards,
	}
end

return QuestLogic
