--!strict
-- Статистика для страницы игры в Creator Hub (AnalyticsService). Модуль ни от кого не зависит: сервисы зовут его сами,
-- события по сигналам собирает MetricsService. Из Studio Roblox ничего не принимает, поэтому последние записи
-- хранятся здесь: их показывает ZoneDevHook:Invoke("metrics").

local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local Metrics = {}

local CURRENCY = "Rubles"
local KEEP = 60
local IN_STUDIO = RunService:IsStudio()
local recent: { string } = {}

local KEYS: { string } = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}

local function note(text: string)
	if IN_STUDIO then
		table.insert(recent, text)
		if #recent > KEEP then
			table.remove(recent, 1)
		end
	end
end

-- Сбой статистики не должен ломать покупку или задание.
local function send(text: string, fn: () -> ())
	note(text)
	local ok, err = (pcall :: any)(fn)
	if not ok then
		note("ошибка: " .. tostring(err))
		if not IN_STUDIO then
			warn("[Zone] статистика: " .. tostring(err))
		end
	end
end

local function fields(values: { string }): { [string]: string }
	local out: { [string]: string } = {}
	for i, value in values do
		if KEYS[i] then
			out[KEYS[i]] = value
		end
	end
	return out
end

export type MoneyKind = "Shop" | "Gameplay" | "Onboarding"

-- amount > 0: получил, amount < 0: потратил. balance: сколько стало после.
function Metrics.money(player: Player, amount: number, balance: number, kind: MoneyKind, sku: string)
	if amount == 0 then
		return
	end
	local flow = if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
	send(("money %s %d → %d %s %s"):format(flow.Name, math.abs(amount), balance, kind, sku), function()
		AnalyticsService:LogEconomyEvent(player, flow, CURRENCY, math.abs(amount), balance, kind, sku)
	end)
end

-- Первые шаги новичка: Roblox учитывает каждый шаг один раз за всё время.
local ONBOARDING = { "Joined", "IntroDone", "FirstQuestTaken", "FirstQuestDone", "SecondQuestDone", "ThirdQuestDone" }

function Metrics.onboarding(player: Player, name: string)
	local step = table.find(ONBOARDING, name)
	if step == nil then
		return
	end
	send(("onboarding %d %s"):format(step, name), function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

-- Сюжет: session одна на прохождение, чтобы новая игра считалась заново.
function Metrics.story(player: Player, session: string, chapter: number, name: string)
	send(("story %d %s"):format(chapter, name), function()
		AnalyticsService:LogFunnelStepEvent(player, "MainLine", session, chapter, name)
	end)
end

function Metrics.event(player: Player, name: string, value: number, ...: string)
	local values = { ... }
	send(("event %s %g %s"):format(name, value, table.concat(values, " ")), function()
		AnalyticsService:LogCustomEvent(player, name, value, fields(values))
	end)
end

function Metrics.recent(): { string }
	return table.clone(recent)
end

return Metrics
