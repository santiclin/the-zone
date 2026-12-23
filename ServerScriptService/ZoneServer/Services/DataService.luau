--!strict
-- Сохранение профилей в DataStore с сессионной блокировкой и повторами.
-- В Studio без доступа к API работает в памяти (с предупреждением).

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Zone.Shared.Config)

local DataService = {}

type Record = { data: any, lock: { jobId: string, time: number }?, savedAt: number? }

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

-- Загрузить данные с захватом блокировки. Возвращает (данные или nil для нового игрока, ошибка).
function DataService.load(userId: number): (boolean, any)
	local k = key(userId)
	for attempt = 1, Config.Data.MaxLoadAttempts do
		local locked = false
		local loaded: any = nil
		local ok, err = update(k, function(old: Record?): Record?
			local now = os.time()
			if old and old.lock and old.lock.jobId ~= jobId() then
				local age = now - old.lock.time
				if age < Config.Data.SessionLockTimeout and attempt < Config.Data.MaxLoadAttempts then
					locked = true
					return nil
				end
			end
			loaded = if old then old.data else nil
			return { data = loaded, lock = { jobId = jobId(), time = now }, savedAt = if old then old.savedAt else nil }
		end)
		if ok and not locked then
			return true, loaded
		end
		if not ok then
			warn(("[Zone] load attempt %d for %d failed: %s"):format(attempt, userId, tostring(err)))
		end
		task.wait(math.min(2 ^ attempt, 10))
	end
	return false, "LOAD_FAILED"
end

-- Сохранить профиль. release=true снимает блокировку (выход игрока).
function DataService.save(userId: number, data: any, release: boolean): boolean
	local k = key(userId)
	for attempt = 1, 3 do
		local stolen = false
		local ok, err = update(k, function(old: Record?): Record?
			if old and old.lock and old.lock.jobId ~= jobId() then
				-- блокировку забрал другой сервер: не затираем его данные
				stolen = true
				return nil
			end
			return {
				data = data,
				lock = if release then nil else { jobId = jobId(), time = os.time() },
				savedAt = os.time(),
			}
		end)
		if ok then
			if stolen then
				warn(("[Zone] save skipped for %d: session lock held by another server"):format(userId))
				return false
			end
			return true
		end
		warn(("[Zone] save attempt %d for %d failed: %s"):format(attempt, userId, tostring(err)))
		task.wait(attempt)
	end
	return false
end

return DataService
