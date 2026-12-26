--!strict
-- Отдача: каждый выстрел уводит взгляд вверх и вбок, потом прицел частично возвращается сам.
-- Сервер бьёт туда, куда смотрит камера, поэтому отдача меняет и точку попадания. Чистый расчёт, без Instance.
local Recoil = {}

-- up, side: градусы за выстрел. back: какая доля подъёма вернётся сама. roll: качание камеры, градусы.
export type Stats = { up: number, side: number, back: number, roll: number }
Recoil.stats = {
	pistol_vektor = { up = 1.7, side = 0.45, back = 0.8, roll = 0.7 },
	smg_kestrel = { up = 0.62, side = 0.42, back = 0.6, roll = 0.45 },
	rifle_kvr = { up = 0.95, side = 0.5, back = 0.6, roll = 0.6 },
	dmr_lance = { up = 3.1, side = 0.7, back = 0.72, roll = 1.1 },
	rifle_val = { up = 0.72, side = 0.36, back = 0.62, roll = 0.45 },
	rifle_vintar = { up = 1.15, side = 0.3, back = 0.72, roll = 0.5 },
	rifle_aks74u = { up = 1.1, side = 0.72, back = 0.58, roll = 0.7 },
	rifle_tr301 = { up = 0.78, side = 0.38, back = 0.62, roll = 0.5 },
	rifle_gauss = { up = 5.2, side = 0.5, back = 0.85, roll = 1.4 },
	mg_pkm = { up = 0.98, side = 0.85, back = 0.55, roll = 0.9 },
	pistol_hawk = { up = 3.4, side = 0.8, back = 0.78, roll = 1.2 },
	launcher_rg6 = { up = 3.6, side = 0.7, back = 0.85, roll = 1.3 },
	launcher_rpg7 = { up = 2.4, side = 1.4, back = 0.7, roll = 2.2 },
	shotgun_chaser = { up = 4.2, side = 0.9, back = 0.82, roll = 1.5 },
	shotgun_hound = { up = 4.8, side = 1.1, back = 0.8, roll = 1.8 },
} :: { [string]: Stats }

local AIM, CROUCH = 0.8, 0.78 -- в прицеле и присев ствол держат крепче
local HOLD = 0.1 -- сколько секунд после выстрела прицел не возвращается
local HEAT = 0.07 -- прирост отдачи с каждым выстрелом очереди
local HEAT_TOP = 1.4

export type Gun = {
	kick: (id: string, aim: number, crouch: boolean, tuned: number?) -> (), -- tuned: множитель от улучшений
	step: (dt: number, pulled: number) -> (number, number, number),
}

function Recoil.new(random: (() -> number)?): Gun
	local roll: () -> number = random or function()
		return math.random()
	end
	local pending, side = 0, 0 -- ещё не показанный увод, градусы
	local climb = 0 -- подъём, который вернётся сам
	local since, heat = 9, 1
	local lean, tilt, spin = 0, 0, 0
	local function kick(id: string, aim: number, crouch: boolean, tuned: number?)
		local s = Recoil.stats[id]
		if not s then
			return
		end
		heat = if since > 0.35 then 1 else math.min(HEAT_TOP, heat + HEAT)
		local k = heat * (1 + (AIM - 1) * aim) * (if crouch then CROUCH else 1) * (tuned or 1)
		local up = s.up * k * (0.88 + roll() * 0.24)
		pending += up
		climb += up * s.back
		-- в очереди ствол тянет в одну сторону, иногда меняя её
		if since > 0.35 or roll() < 0.22 then
			lean = if roll() < 0.42 then -1 else 1
		end
		side += s.side * k * lean * (0.35 + roll() * 0.9)
		spin += s.roll * k * (roll() - 0.5) * 60
		since = 0
	end
	-- pulled: на сколько градусов игрок сам опустил взгляд с прошлого кадра. Возвращает поворот взгляда
	-- вверх и вбок за этот кадр и крен камеры, в градусах.
	local function step(dt: number, pulled: number): (number, number, number)
		since += dt
		local quick = 1 - math.exp(-34 * dt)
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
		end
		return up, turn, tilt
	end
	return { kick = kick, step = step }
end

return Recoil
