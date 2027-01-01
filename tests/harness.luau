--!nocheck
-- Lune-харнесс: позволяет запускать "чистые" модули проекта вне Roblox.
-- Строит дерево экземпляров по sourcemap.json (Rojo) и эмулирует script / game / require.
-- Работает только для модулей без Roblox-сервисов (Core, Data, Shared-данные).

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local luneTask = require("@lune/task")

local Harness = {}

local root = serde.decode("json", fs.readFile("sourcemap.json"))

local proxies = {}
local nodeOf = {}
local parentOf = {}
local moduleCache = {}

local makeProxy

local function childByName(node, name)
	for _, child in node.children or {} do
		if child.name == name then
			return child
		end
	end
	return nil
end

local function sourcePath(node)
	for _, p in node.filePaths or {} do
		if p:match("%.luau?$") then
			return p
		end
	end
	return nil
end

makeProxy = function(node, parent)
	if proxies[node] then
		return proxies[node]
	end
	local proxy = {}
	proxies[node] = proxy
	nodeOf[proxy] = node
	parentOf[proxy] = parent
	setmetatable(proxy, {
		__index = function(self, key)
			if key == "Parent" then
				return parentOf[self]
			elseif key == "Name" then
				return node.name
			elseif key == "JobId" then
				return "test-job"
			elseif key == "ClassName" then
				return node.className
			elseif key == "WaitForChild" or key == "FindFirstChild" then
				return function(_, name)
					local c = childByName(node, name)
					return c and makeProxy(c, self) or nil
				end
			elseif key == "GetService" then
				return function(_, name)
					local c = childByName(node, name)
					if c then
						return makeProxy(c, self)
					end
					return Harness.fakeService(name)
				end
			elseif key == "GetChildren" then
				return function()
					local out = {}
					for _, c in node.children or {} do
						table.insert(out, makeProxy(c, self))
					end
					return out
				end
			end
			local c = childByName(node, key)
			if c then
				return makeProxy(c, self)
			end
			error(("%s is not a valid member of %s"):format(tostring(key), node.name), 2)
		end,
		__tostring = function()
			return "Instance<" .. node.name .. ">"
		end,
	})
	return proxy
end

local game = makeProxy(root, nil)

local fakeServices = {}
function Harness.fakeService(name)
	if fakeServices[name] then
		return fakeServices[name]
	end
	local svc = {}
	if name == "RunService" then
		svc.IsServer = function()
			return true
		end
		svc.IsClient = function()
			return false
		end
		svc.IsStudio = function()
			return true
		end
	elseif name == "HttpService" then
		svc.GenerateGUID = function()
			return tostring(math.random(1, 1e9))
		end
	end
	fakeServices[name] = svc
	return svc
end

local customRequire

-- Паузы сжаты, чтобы проверка повторов шла миллисекунды, а порядок событий сохранялся.
local fastTask = table.clone(luneTask)
fastTask.wait = function(t)
	return luneTask.wait((t or 0) / 500)
end
Harness.task = fastTask

local function environmentFor(proxy)
	return {
		script = proxy,
		game = game,
		require = customRequire,
		task = fastTask,
		warn = function() end,
		Vector3 = roblox.Vector3,
		Vector2 = roblox.Vector2,
		Color3 = roblox.Color3,
		CFrame = roblox.CFrame,
		NumberRange = roblox.NumberRange,
		Enum = roblox.Enum,
		typeof = roblox.typeof or typeof,
	}
end

customRequire = function(target)
	local node = nodeOf[target]
	if node == nil then
		error("harness require: unsupported target " .. tostring(target), 2)
	end
	local cached = moduleCache[node]
	if cached ~= nil then
		return cached.value
	end
	local path = sourcePath(node)
	if path == nil then
		error("harness require: no source for " .. node.name, 2)
	end
	local source = fs.readFile(path)
	local chunk = luau.load(source, { debugName = path, environment = environmentFor(target) })
	local value = chunk()
	moduleCache[node] = { value = value }
	return value
end

Harness.game = game
Harness.require = customRequire

-- Удобный доступ: Harness.module("ServerStorage.ZoneServer.Core.Inventory")
function Harness.module(path: string)
	local current = game
	for part in path:gmatch("[^%.]+") do
		current = current[part]
	end
	return customRequire(current)
end

-- ============================================================ мини-фреймворк тестов

local results = { passed = 0, failed = 0, failures = {} }
local currentSuite = ""

function Harness.describe(name: string, fn: () -> ())
	local prev = currentSuite
	currentSuite = if prev == "" then name else prev .. " / " .. name
	fn()
	currentSuite = prev
end

function Harness.it(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		results.passed += 1
	else
		results.failed += 1
		table.insert(results.failures, currentSuite .. " / " .. name .. "\n    " .. tostring(err))
	end
end

local function fmt(v)
	if type(v) == "string" then
		return string.format("%q", v)
	end
	return tostring(v)
end

function Harness.expect(actual)
	local e = {}
	function e.toBe(expected)
		if actual ~= expected then
			error(("expected %s, got %s"):format(fmt(expected), fmt(actual)), 2)
		end
	end
	function e.toBeNear(expected, eps)
		eps = eps or 1e-6
		if type(actual) ~= "number" or math.abs(actual - expected) > eps then
			error(("expected ~%s, got %s"):format(fmt(expected), fmt(actual)), 2)
		end
	end
	function e.toBeTruthy()
		if not actual then
			error("expected truthy, got " .. fmt(actual), 2)
		end
	end
	function e.toBeFalsy()
		if actual then
			error("expected falsy, got " .. fmt(actual), 2)
		end
	end
	function e.toBeGreaterThan(n)
		if not (type(actual) == "number" and actual > n) then
			error(("expected > %s, got %s"):format(fmt(n), fmt(actual)), 2)
		end
	end
	function e.toBeLessThan(n)
		if not (type(actual) == "number" and actual < n) then
			error(("expected < %s, got %s"):format(fmt(n), fmt(actual)), 2)
		end
	end
	return e
end

Harness.Vector3 = roblox.Vector3

function Harness.results()
	return results
end

-- Детерминированный ГСЧ для тестов.
function Harness.rng(seed: number): () -> number
	local state = seed
	return function()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
end

-- Реплики, которые идут текстом, пока владелец не разрешит озвучку новых глав сюжета.
-- people: собеседник целиком, quests: рассказ о задании, next: только «к кому идти дальше».
Harness.silent = {
	people = { stone_voice = true },
	quests = {
		main_refusal = true, -- слова журнала, их никто не произносит
		story_01b_talk_wolf = true, -- авто-квест после первых крыс
		-- задания, переданные от Пидоровича Крейну (ждут озвучки голосом Крейна)
		story_02_depot = true,
		story_03_first_artifact = true,
		story_10_drifters = true,
		story_11_open_air = true,
		side_scout_pda = true,
		side_scrap_hot = true,
	},
	-- переговоры в финале, написанные после последней записи
	radio = {
		["Бродяга: «Меченый, мы на крыше! Двое нас, зато с патронами»"] = true,
		["Бродяга: «Прикроем с парапета. Голову не поднимай»"] = true,
		["Бродяга: «Высоко забрались. Отсюда их как в тире видно»"] = true,
	},
	next = {
		story_09_depth = true, -- в реплике Вельца Пидорович заменён на Крейна
	},
	-- слова, после смены которых старая запись не подходит
	names = {
		"Мы не ждали, что ты согласишься",
		"Тогда иди в зал",
		"не Крейну",
	} :: { string },
}

-- В реплике новое имя или она сама новая: она ждёт записи и идёт текстом.
function Harness.renamed(text)
	for _, name in Harness.silent.names do
		if string.find(text, name, 1, true) then
			return true
		end
	end
	return false
end

return Harness
