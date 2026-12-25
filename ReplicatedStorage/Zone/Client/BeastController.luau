--!strict
-- Голоса мутантов: возня и рык вдали, рёв при виде жертвы, крик при ударе, ранении и смерти.
-- Клиент узнаёт обо всём из атрибутов ZoneState, ZoneStrike и события NpcHit; на сервер ничего не уходит.
-- Записи: Pro Sound Effects из библиотеки Roblox (ASSETS.md).
local Collection = game:GetService("CollectionService")
local Clips = require(script.Parent.Clips)

type Set = { string }
export type Beast = {
	pitch: number, -- ниже 1: зверь крупнее, чем в записи
	volume: number,
	range: number,
	calm: Set,
	alert: Set,
	strike: Set,
	hurt: Set,
	death: Set,
}
type Kind = "calm" | "alert" | "strike" | "hurt" | "death"

local PIGS = { "9117361668", "9117361076", "9117361361" }
local GRUNTS = { "9117344368", "9117344600" }
local GOLIATH = { "9114628818", "9114630281", "9114628321", "9114628620", "9114628598", "9114628113" }
local GOLIATH_SHORT = { "9114628357", "9114627550", "9114627415", "9114629311" }
local SCREECH = { "9125474519", "9125474235", "9125475148", "9125474878" }
local SCREECH_SHORT = { "9125474505", "9125474229", "9125474511", "9125474866" }
local SCREECH_LONG = { "9125474863", "9125474518", "9125474560", "9125475139" }

local BEASTS: { [string]: Beast } = {
	Gnawer = {
		pitch = 0.62,
		volume = 1.1,
		range = 70,
		calm = { "9118058248", "9118058682", "9118058012", "9118057295", "9118056709", "9118059660" },
		alert = { "9118055004", "9117003596" },
		strike = { "9118055004", "9118058248" },
		hurt = { "9118058682", "9118055004" },
		death = { "9117003596" },
	},
	Howler = {
		pitch = 0.95,
		volume = 1.2,
		range = 170,
		calm = { "9120790529" },
		alert = { "9120790555" },
		strike = { "9120790555" },
		hurt = { "9120790555" },
		death = { "9120790555" },
	},
	Tusker = { pitch = 0.78, volume = 1.2, range = 110, calm = GRUNTS, alert = PIGS, strike = GRUNTS, hurt = PIGS, death = PIGS },
	Bloater = { pitch = 0.6, volume = 1.2, range = 90, calm = { "9114663862" }, alert = GRUNTS, strike = GRUNTS, hurt = GRUNTS, death = PIGS },
	Crawler = { pitch = 0.72, volume = 0.9, range = 100, calm = { "9114663862" }, alert = SCREECH, strike = SCREECH_SHORT, hurt = SCREECH_SHORT, death = SCREECH_LONG },
	Shade = { pitch = 0.5, volume = 1, range = 90, calm = { "9114663862" }, alert = SCREECH, strike = SCREECH_SHORT, hurt = SCREECH_SHORT, death = SCREECH_LONG },
	Puppeteer = { pitch = 0.85, volume = 1.1, range = 110, calm = GOLIATH, alert = GOLIATH, strike = GOLIATH_SHORT, hurt = GOLIATH_SHORT, death = GOLIATH },
	Behemoth = {
		pitch = 0.66,
		volume = 1.6,
		range = 200,
		calm = GOLIATH_SHORT,
		alert = { "9113980319" },
		strike = GOLIATH_SHORT,
		hurt = GOLIATH_SHORT,
		death = { "9113980319" },
	},
}

-- прежние имена видов с карты
local ALIAS: { [string]: string } = {
	BlindDog = "Gnawer",
	Pseudodog = "Howler",
	Flesh = "Bloater",
	Boar = "Tusker",
	Snork = "Crawler",
	Bloodsucker = "Shade",
	Controller = "Puppeteer",
}

type Throat = {
	beast: Beast,
	pitch: number,
	sound: Clips.Voice?,
	part: Instance?,
	state: string,
	quietUntil: number,
	watches: { RBXScriptConnection },
}

local rng = Random.new()

local function new(options: { [string]: boolean })
	local throats: { [Instance]: Throat } = {}
	local packUntil = 0 -- стая не ревёт хором

	local function cry(model: Instance, kind: Kind, chance: number, urgent: boolean)
		local throat = throats[model]
		local camera = workspace.CurrentCamera
		if not (options.sound and throat and camera and model:IsA("Model")) then
			return
		end
		local part = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
		local now = os.clock()
		if part == nil or rng:NextNumber() > chance then
			return
		end
		if (model:GetPivot().Position - camera.CFrame.Position).Magnitude > throat.beast.range then
			return
		end
		if not urgent and (now < throat.quietUntil or now < packUntil) then
			return
		end
		if not throat.sound or throat.part ~= part then
			throat.sound = Clips.on(part, throat.beast.range)
			throat.part = part
		end
		local set = throat.beast[kind]
		local sound = throat.sound :: Clips.Voice
		local pitch = throat.pitch * rng:NextNumber(0.94, 1.06) * (if kind == "death" then 0.88 else 1)
		sound.play(set[rng:NextInteger(1, #set)], Clips.WHOLE, throat.beast.volume * (if kind == "calm" then 0.55 else 1), pitch)
		throat.quietUntil = now + (if kind == "calm" then rng:NextNumber(8, 18) else rng:NextNumber(1.6, 3.2))
		packUntil = now + (if kind == "calm" then 3 else 0.5)
	end

	local function add(model: Instance)
		local name = model:GetAttribute("MutantType")
		if throats[model] or type(name) ~= "string" then
			return
		end
		local beast = BEASTS[ALIAS[name] or name]
		if beast == nil then
			return -- огонёк молчит
		end
		throats[model] = {
			beast = beast,
			pitch = beast.pitch * rng:NextNumber(0.93, 1.07),
			state = tostring(model:GetAttribute("ZoneState")),
			quietUntil = 0,
			watches = {
				model:GetAttributeChangedSignal("ZoneState"):Connect(function()
					local throat = throats[model]
					if throat == nil then
						return
					end
					local before, state = throat.state, tostring(model:GetAttribute("ZoneState"))
					throat.state = state
					local hunting = state == "Chase" or state == "Attack"
					if hunting and before ~= "Chase" and before ~= "Attack" then
						cry(model, "alert", 1, false)
					end
				end),
				model:GetAttributeChangedSignal("ZoneStrike"):Connect(function()
					cry(model, "strike", 0.7, false)
				end),
			},
		}
	end
	local function remove(model: Instance)
		local throat = throats[model]
		if throat then
			throats[model] = nil
			for _, watch in throat.watches do
				watch:Disconnect()
			end
		end
	end
	for _, model in Collection:GetTagged("Zone_Npc") do
		add(model)
	end
	Collection:GetInstanceAddedSignal("Zone_Npc"):Connect(add)
	Collection:GetInstanceRemovedSignal("Zone_Npc"):Connect(function(model)
		task.delay(1, remove, model) -- предсмертный крик приходит сразу после снятия метки
	end)

	-- далёкая возня: по одному голосу за раз
	task.spawn(function()
		while true do
			task.wait(rng:NextNumber(3, 8))
			local camera = workspace.CurrentCamera
			local near: { Instance } = {}
			for model, throat in throats do
				if
					camera
					and model:IsA("Model")
					and (throat.state == "Patrol" or throat.state == "Idle" or throat.state == "Rest")
					and (model:GetPivot().Position - camera.CFrame.Position).Magnitude < throat.beast.range
				then
					table.insert(near, model)
				end
			end
			if #near > 0 then
				cry(near[rng:NextInteger(1, #near)], "calm", 0.7, false)
			end
		end
	end)

	return {
		hit = function(model: Instance, killed: boolean)
			cry(model, if killed then "death" else "hurt", if killed then 1 else 0.6, killed)
		end,
	}
end

return { new = new, BEASTS = BEASTS }
