--!strict
-- Сохранение профилей в DataStore с сессионной блокировкой и повторами.
-- В Studio без доступа к API работает в памяти (с предупреждением).

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Zone.Shared.Config)
local Lease = require(game:GetService("ServerStorage").ZoneServer.Core.Lease)

local DataService = {}

type Record = Lease.Record

local store: DataStore? = nil
local mock = false
local memory: { [string]: Record } = {}

local function key(userId: number): string
	return "u_" .. tostring(userId)
end

local function jobId(): string
	return if game.JobId ~= "" then game.JobId else "studio"
end

function DataService.init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Data.StoreName)
	end)
	if ok then
		store = result
		-- проверочный запрос: в Studio без "Enable Studio Access to API Services" он падает
		local probeOk, err = pcall(function()
			(result :: DataStore):GetAsync("__probe")
		end)
		if not probeOk then
			if RunService:IsStudio() then
				warn("[Zone] DataStore недоступен в Studio (" .. tostring(err) .. "). Профили хранятся в памяти.")
				mock = true
			else
				warn("[Zone] DataStore probe failed: " .. tostring(err))
			end
		end
	else
		warn("[Zone] GetDataStore failed: " .. tostring(result) .. ". Профили хранятся в памяти.")
		mock = true
	end
end

function DataService.start() end

function DataService.isMock(): boolean
	return mock
end

local function update(k: string, transform: (Record?) -> Record?): (boolean, string?)
	if mock or store == nil then
		local nextValue = transform(memory[k])
		if nextValue then
			memory[k] = nextValue
		end
		return true, nil
	end
	local ds = store :: DataStore
	local ok, err = pcall(function()
		ds:UpdateAsync(k, function(old: any)
			return transform(if type(old) == "table" then old else nil)
		end)
	end)
	return ok, if ok then nil else tostring(err)
end

-- Операции с одним профилем идут строго по очереди: автосейв, выход и повторный вход не обгоняют друг друга.
local queues: { [string]: { tail: number, serving: number } } = {}

local function exclusive(k: string, fn: () -> (boolean, any)): (boolean, any)
	local q = queues[k]
	if q == nil then
		q = { tail = 0, serving = 1 }
		queues[k] = q
	end
	q.tail += 1
	local ticket = q.tail
	while q.serving ~= ticket do
		task.wait(0.05)
	end
	local ran, ok, value = (pcall :: any)(fn)
	q.serving += 1
	if q.serving > q.tail then
		queues[k] = nil
	end
	if not ran then
		error(ok, 0) -- при сбое здесь текст ошибки
	end
	return ok, value
end

-- Токен текущей сессии игрока на этом сервере.
local tokens: { [number]: string } = {}

-- Загрузить данные с захватом аренды. Возвращает (true, данные или nil для нового игрока)
-- либо (false, "LOCKED" | "LOAD_FAILED").
function DataService.load(userId: number): (boolean, any)
	local k = key(userId)
	return exclusive(k, function(): (boolean, any)
		local token = HttpService:GenerateGUID(false)
		local reason = "LOAD_FAILED"
		for attempt = 1, Config.Data.MaxLoadAttempts do
			local locked = false
			local loaded: any = nil
			local ok, err = update(k, function(old: Record?): Record?
				local record = Lease.acquire(old, token, jobId(), os.time(), Config.Data.SessionLockTimeout)
				locked = record == nil
				loaded = if record then record.data else nil
				return record
			end)
			if ok and not locked then
				tokens[userId] = token
				return true, loaded
			end
			reason = if locked then "LOCKED" else "LOAD_FAILED"
			if not ok then
				warn(("[Zone] load attempt %d for %d failed: %s"):format(attempt, userId, tostring(err)))
			end
			if attempt < Config.Data.MaxLoadAttempts then
				task.wait(math.min(2 ^ attempt, 10))
			end
		end
		return false, reason
	end)
end

-- Общая запись владельца аренды: повторы, отказ чужой или завершённой сессии.
local function commit(userId: number, finish: boolean, transform: (Record?, string) -> Record?): boolean
	local token = tokens[userId]
	if token == nil then
		return false
	end
	local k = key(userId)
	local saved = exclusive(k, function(): (boolean, any)
		if tokens[userId] ~= token then
			return false, nil -- сессия уже завершена более ранней операцией из очереди
		end
		for attempt = 1, 3 do
			local rejected = false
			local ok, err = update(k, function(old: Record?): Record?
				local record = transform(old, token)
				rejected = record == nil
				return record
			end)
			if ok then
				if finish or rejected then
					tokens[userId] = nil
				end
				if rejected then
					warn(("[Zone] save skipped for %d: lease is owned by another session"):format(userId))
				end
				return not rejected, nil
			end
			warn(("[Zone] save attempt %d for %d failed: %s"):format(attempt, userId, tostring(err)))
			task.wait(attempt)
		end
		return false, nil
	end)
	return saved
end

-- Сохранить профиль. release=true завершает сессию (выход игрока).
function DataService.save(userId: number, data: any, release: boolean): boolean
	return commit(userId, release, function(old, token)
		return Lease.write(old, token, jobId(), data, os.time(), release)
	end)
end

-- Завершить сессию, не трогая сохранённые данные (вход отменён).
function DataService.release(userId: number): boolean
	return commit(userId, true, function(old, token)
		return Lease.release(old, token)
	end)
end

return DataService
