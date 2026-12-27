--!strict
-- Серверная обёртка над Remotes: создание каналов, rate limit, безопасные обработчики.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Zone.Shared
local Remotes = require(Shared.Remotes)
local Types = require(Shared.Types)

type ActionResult = Types.ActionResult

local Net = {}

local FUNCTION_RATE = 12 -- вызовов RemoteFunction в секунду на игрока

type Bucket = { tokens: number, last: number }
local buckets: { [Player]: { [string]: Bucket } } = {}

local function allow(player: Player, key: string, rate: number, burst: number): boolean
	local perPlayer = buckets[player]
	if perPlayer == nil then
		perPlayer = {}
		buckets[player] = perPlayer
	end
	local now = os.clock()
	local b = perPlayer[key]
	if b == nil then
		b = { tokens = burst, last = now }
		perPlayer[key] = b
	end
	b.tokens = math.min(burst, b.tokens + (now - b.last) * rate)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function Net.init()
	Remotes.createAll()
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

function Net.ok(data: any?, message: string?): ActionResult
	return { ok = true, data = data, message = message }
end

function Net.fail(err: string, message: string?): ActionResult
	return { ok = false, err = err, message = message }
end

function Net.send(player: Player, name: string, ...: any)
	Remotes.event(name):FireClient(player, ...)
end

function Net.sendAll(name: string, ...: any)
	Remotes.event(name):FireAllClients(...)
end

function Net.sendAllExcept(except: Player?, name: string, ...: any)
	local remote = Remotes.event(name)
	for _, p in Players:GetPlayers() do
		if p ~= except then
			remote:FireClient(p, ...)
		end
	end
end

-- Клиентское событие. rate — событий/с, burst — допустимый всплеск.
function Net.onEvent(name: string, rate: number, burst: number, handler: (Player, ...any) -> ())
	Remotes.event(name).OnServerEvent:Connect(function(player: Player, ...: any)
		if not allow(player, "e:" .. name, rate, burst) then
			return
		end
		local ok, err = (pcall :: any)(handler, player, ...)
		if not ok then
			warn(("[Zone] %s handler error for %s: %s"):format(name, player.Name, tostring(err)))
		end
	end)
end

-- Второй слушатель события, у которого уже есть onEvent с ограничением частоты. Только для дешёвых обработчиков.
function Net.listen(name: string, handler: (Player) -> ())
	Remotes.event(name).OnServerEvent:Connect(handler)
end

-- RemoteFunction. Обработчик возвращает ActionResult; ошибки превращаются в INTERNAL.
function Net.onInvoke(name: string, handler: (Player, ...any) -> ActionResult)
	Remotes.func(name).OnServerInvoke = function(player: Player, ...: any): ActionResult
		if not allow(player, "functions", FUNCTION_RATE, FUNCTION_RATE) then
			return Net.fail("RATE_LIMITED", "Слишком часто")
		end
		local ok, result = pcall(handler, player, ...)
		if not ok then
			warn(("[Zone] %s invoke error for %s: %s"):format(name, player.Name, tostring(result)))
			return Net.fail("INTERNAL", "Ошибка сервера")
		end
		return result
	end
end

-- ============================================================ валидация аргументов

function Net.isString(v: any, maxLen: number?): boolean
	return type(v) == "string" and #v > 0 and #v <= (maxLen or 64)
end

function Net.isCount(v: any, max: number?): boolean
	return type(v) == "number" and v == v and v >= 1 and v <= (max or 10000) and math.floor(v) == v
end

function Net.isVector(v: any): boolean
	if typeof(v) ~= "Vector3" then
		return false
	end
	local vec = v :: Vector3
	return vec.X == vec.X and vec.Y == vec.Y and vec.Z == vec.Z and vec.Magnitude < 1e6
end

return Net
