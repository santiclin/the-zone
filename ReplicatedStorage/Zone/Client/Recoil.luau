--!strict
-- Отдача: каждый выстрел уводит взгляд вверх и вбок, потом прицел частично возвращается сам.
-- Сервер бьёт туда, куда смотрит камера, поэтому отдача меняет и точку попадания. Чистый расчёт, без Instance.
local Items = require(script.Parent.Parent.Shared.Items)

local Recoil = {}

-- up, side: градусы за выстрел. back: какая доля подъёма вернётся сама. roll: качание камеры, градусы.
export type Stats = { up: number, side: number, back: number, roll: number }
Recoil.stats = {
	pistol_vektor = { up = 2.3, side = 0.55, back = 0.82, roll = 0.8 },
	smg_kestrel = { up = 0.92, side = 0.5, back = 0.7, roll = 0.5 },
	rifle_kvr = { up = 1.3, side = 0.6, back = 0.7, roll = 0.65 },
	dmr_lance = { up = 4.1, side = 0.8, back = 0.78, roll = 1.2 },
	rifle_val = { up = 1.05, side = 0.45, back = 0.7, roll = 0.5 },
	rifle_vintar = { up = 1.7, side = 0.4, back = 0.76, roll = 0.55 },
	rifle_aks74u = { up = 1.5, side = 0.8, back = 0.68, roll = 0.75 },
	rifle_tr301 = { up = 1.1, side = 0.45, back = 0.7, roll = 0.55 },
	rifle_gauss = { up = 5.4, side = 0.6, back = 0.86, roll = 1.5 },
	mg_pkm = { up = 1.35, side = 0.95, back = 0.66, roll = 0.95 },
	pistol_hawk = { up = 4.4, side = 0.9, back = 0.82, roll = 1.3 },
	launcher_rg6 = { up = 4.4, side = 0.8, back = 0.86, roll = 1.4 },
	launcher_rpg7 = { up = 3.4, side = 1.5, back = 0.76, roll = 2.3 },
	shotgun_chaser = { up = 5, side = 1, back = 0.84, roll = 1.6 },
	shotgun_hound = { up = 5.4, side = 1.2, back = 0.83, roll = 1.9 },
} :: { [string]: Stats }

local AIM, CROUCH = 0.8, 0.78 -- в прицеле и присев ствол держат крепче
local HOLD = 0.1 -- сколько секунд после выстрела прицел не возвращается
local HEAT = 0.07 -- прирост отдачи с каждым выстрелом очереди
local HEAT_TOP = 1.4
local LIMIT, LEAST = 7, 0.22 -- чем выше ствол уже задран очередью (градусы), тем слабее он поднимается дальше
local JOLT = 26 -- рывок взгляда вверх: за доли секунды туда и обратно, поверх настоящего подъёма
local BLOOM, BLOOM_TOP = 5, 30

export type Gun = {
	kick: (id: string, aim: number, crouch: boolean, tuned: number?) -> (), -- tuned: множитель от улучшений
	step: (dt: number, pulled: number) -> (number, number, number, number),
	bloom: () -> number, -- на сколько пикселей разошлось перекрестие
}

function Recoil.new(random: (() -> number)?): Gun
	local roll: () -> number = random or function()
		return math.random()
	end
	local pending, side = 0, 0 -- ещё не показанный увод, градусы
	local climb = 0 -- подъём, который вернётся сам
	local since, heat = 9, 1
	local lean, tilt, spin = 0, 0, 0
	local jolt, push = 0, 0
	local bloom = 0
	local function kick(id: string, aim: number, crouch: boolean, tuned: number?)
		local s = Recoil.stats[Items.base(id)]
		if not s then
			return
		end
		heat = if since > 0.35 then 1 else math.min(HEAT_TOP, heat + HEAT)
		local k = heat * (1 + (AIM - 1) * aim) * (if crouch then CROUCH else 1) * (tuned or 1)
		local up = s.up * k * (0.88 + roll() * 0.24) * math.max(LEAST, 1 - climb / LIMIT)
		pending += up
		climb += up * s.back
		-- в очереди ствол тянет в одну сторону, иногда меняя её
		if since > 0.35 or roll() < 0.22 then
			lean = if roll() < 0.42 then -1 else 1
		end
		side += s.side * k * lean * (0.35 + roll() * 0.9)
		spin += s.roll * k * (roll() - 0.5) * 60
		push += s.up * k * JOLT
		bloom = math.min(BLOOM_TOP, bloom + 3 + s.up * k * BLOOM)
		since = 0
	end
	-- pulled: на сколько градусов игрок сам опустил взгляд с прошлого кадра. Возвращает поворот взгляда
	-- вверх и вбок за этот кадр, крен камеры и рывок вверх, в градусах.
	local function step(dt: number, pulled: number): (number, number, number, number)
		since += dt
		bloom *= math.exp(-6 * dt)
		local quick = 1 - math.exp(-46 * dt)
		local up, turn = pending * quick, side * quick
		pending -= up
		side -= turn
		-- игрок уже погасил часть подъёма мышью: второй раз её не возвращаем
		climb = math.max(0, climb - math.max(0, pulled))
		if since > HOLD and climb > 0 then
			local back = climb * (1 - math.exp(-6.5 * dt))
			climb -= back
			up -= back
		end
		for _ = 1, math.max(1, math.ceil(dt * 120)) do
			local h = dt / math.max(1, math.ceil(dt * 120))
			spin += (-380 * tilt - 22 * spin) * h
			tilt += spin * h
			push += (-430 * jolt - 27 * push) * h
			jolt += push * h
		end
		return up, turn, tilt, jolt
	end
	return {
		kick = kick,
		step = step,
		bloom = function(): number
			return bloom
		end,
	}
end

return Recoil
