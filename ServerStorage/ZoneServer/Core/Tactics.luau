--!strict
-- Что делать стрелку в бою: за укрытие, в обход, прижать огнём, наступать, ждать, отойти. Чистая логика.
-- Где именно встать, решает TacticsService: ему нужна карта.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Zone.Shared.Config)

local C = Config.Tactics

local Tactics = {}

-- Cover: прячется и выглядывает. Strafe: без укрытия, стреляет и перебегает. Flank: в обход.
-- Push: наступает. Suppress: бьёт очередями по углу. Hold: ждёт с прицелом на углу. Fallback: отходит.
export type Plan = "Cover" | "Strafe" | "Flank" | "Push" | "Suppress" | "Hold" | "Fallback"

export type View = {
	visible: boolean, -- видит противника сейчас
	unseen: number, -- сколько секунд его не видит никто из своих
	dist: number,
	best: number, -- на каком расстоянии его оружие лучше всего
	health: number, -- 0..1
	hurt: boolean, -- в него только что попали
	busy: boolean, -- противник перезаряжается или лечится
	mates: number, -- сколько своих, кроме него, дерутся с тем же противником
	flanking: number, -- и чем они заняты
	pushing: number,
	pinning: number,
	automatic: boolean, -- стреляет очередями
	free: boolean, -- может уходить далеко: не часовой и не боец арены
	retired: boolean?, -- в этом бою уже отступал
	skill: number, -- 0..1
	nerve: number,
}

local ORDER: { Plan } = { "Cover", "Strafe", "Flank", "Push", "Suppress", "Hold", "Fallback" }

-- На каком расстоянии удобно драться: дробовику в упор, винтовке издалека.
function Tactics.best(range: number): number
	return math.clamp(range * 0.36, 16, 62)
end

-- Сколько бойцов могут одновременно обходить или наступать.
function Tactics.wing(mates: number): number
	return if mates <= 0 then 0 else math.max(1, math.floor((mates + 1) / 2.5))
end

-- Насколько хочется каждого: ноль — не вариант.
function Tactics.weigh(v: View): { [string]: number }
	local w: { [string]: number } = {}
	local wing = Tactics.wing(v.mates)
	local weak = 1 - v.health
	if v.visible then
		w.Cover = 1.3 + v.skill * 1.4 + (if v.hurt then 1.6 else 0) + weak * 1.5
		w.Strafe = 1 + v.nerve * 0.8
		if v.free and v.flanking < wing and not v.hurt then
			w.Flank = 0.1 + v.skill * 0.6
		end
		if v.pushing < wing + 1 then
			w.Push = (if v.dist > v.best then v.nerve * 1.1 else v.nerve * 0.25) + (if v.busy then 2.2 * v.nerve else 0)
		end
	else
		-- чем дольше противник не показывается, тем меньше терпения
		local late = math.clamp(v.unseen / 6, 0, 1.5)
		w.Hold = 1.4 - late * 0.6 + (1 - v.nerve) * 0.6
		w.Cover = 0.5 + v.skill * 0.6
		if v.automatic and v.pinning == 0 and v.unseen < 7 then
			w.Suppress = 0.8 + v.skill + (if v.flanking > 0 then 1.2 else 0)
		end
		if v.free and v.flanking < math.max(1, wing) then
			w.Flank = 0.6 + v.skill * 1.5
		end
		if v.pushing < wing + 1 then
			w.Push = v.nerve * (0.4 + late * 1.6) + (if v.busy then 2 * v.nerve else 0)
		end
	end
	if v.free and not v.retired and v.health < 0.4 then
		-- последний раненый не стоит до конца, пока за спиной есть куда отойти
		w.Fallback = weak * (if v.mates == 0 then 2.2 else 1.2) * (1.3 - v.nerve)
	end
	return w
end

-- roll: 0..1. Лучший вариант выпадает чаще, но не всегда: иначе врага можно выучить.
function Tactics.choose(v: View, roll: number): Plan
	local w = Tactics.weigh(v)
	local sum = 0
	for _, plan in ORDER do
		sum += math.max(0, w[plan] or 0) ^ 1.6
	end
	local at = roll * sum
	for _, plan in ORDER do
		local k = math.max(0, w[plan] or 0) ^ 1.6
		if k > 0 then
			at -= k
			if at <= 0 then
				return plan :: any
			end
		end
	end
	if v.visible then
		return "Strafe"
	end
	return "Hold"
end

-- Насколько место годится: близко, на удобном расстоянии от противника, прячет целиком.
export type Spot = { walk: number, dist: number, best: number, whole: boolean, straight: boolean, far: boolean }
function Tactics.rate(s: Spot): number
	local score = (if s.whole then 7 else 0) + (if s.straight then 3 else 0)
	if s.far then
		return score + math.min(s.dist, 90) * 0.25 - s.walk * 0.1
	end
	return score - s.walk * 0.45 - math.abs(s.dist - s.best) * 0.12
end

-- Точка обхода: угол angle градусов вокруг противника, side: 1 или -1.
function Tactics.around(from: Vector3, at: Vector3, angle: number, side: number, radius: number): Vector3
	local flat = (from - at) * Vector3.new(1, 0, 1)
	local dir = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
	return at + CFrame.Angles(0, math.rad(angle) * side, 0) * dir * radius
end

-- Куда заходит зверь стаи: первый прямо, остальные по дуге с разных сторон.
function Tactics.pack(from: Vector3, at: Vector3, index: number): Vector3
	local dist = ((from - at) * Vector3.new(1, 0, 1)).Magnitude
	if index % 3 == 0 or dist < C.PackNear then
		return at
	end
	return Tactics.around(from, at, C.PackAngle, if index % 3 == 1 then 1 else -1, dist * 0.62)
end

-- Точка поиска: свой сектор у каждого, с каждым шагом дальше от места, где видели противника.
function Tactics.search(center: Vector3, index: number, step: number): Vector3
	local angle = index * 2.399 + step * 0.9
	local r = math.min(C.SearchRing * step, C.SearchFar)
	return center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
end

return Tactics
