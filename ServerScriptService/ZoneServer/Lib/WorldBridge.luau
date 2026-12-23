--!strict
-- Мост к миру Antigravity (ServerScriptService.ZoneWorld.ZoneWorldAPI, CONTRACTS §3).
-- Все вызовы необязательны: если API нет, сервер работает сам.

local ServerScriptService = game:GetService("ServerScriptService")

local WorldBridge = {}

local api: any = nil
local resolved = false

local function getApi(): any
	if resolved then
		return api
	end
	local folder = ServerScriptService:FindFirstChild("ZoneWorld")
	local module = folder and folder:FindFirstChild("ZoneWorldAPI")
	if module and module:IsA("ModuleScript") then
		resolved = true
		local ok, result = pcall(require, module)
		if ok and type(result) == "table" then
			api = result
		else
			warn("[Zone] ZoneWorldAPI require failed: " .. tostring(result))
		end
	end
	return api
end

local function call(name: string, ...: any)
	local a = getApi()
	if a and type(a[name]) == "function" then
		local ok, err = pcall(a[name], ...)
		if not ok then
			warn(("[Zone] ZoneWorldAPI.%s failed: %s"):format(name, tostring(err)))
		end
	end
end

function WorldBridge.triggerBlowout(warningSec: number, peakSec: number)
	call("TriggerBlowout", warningSec, peakSec)
end

function WorldBridge.anomalyDischarge(anomaly: Instance)
	call("TriggerAnomalyDischarge", anomaly)
end

function WorldBridge.available(): boolean
	return getApi() ~= nil
end

return WorldBridge
