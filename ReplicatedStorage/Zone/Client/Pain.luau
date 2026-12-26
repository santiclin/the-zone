--!strict
-- Чем звучит урон по игроку: набор ArsenalSounds.hurt, пауза между повторами и урон, с которого слышен стон.
export type Look = { set: string?, pause: number, groan: number }
local Pain = {}

local LOOKS: { [string]: Look } = {
	Bullet = { set = "bullet", pause = 0.05, groan = 3 },
	Melee = { set = "blow", pause = 0.1, groan = 3 },
	Claw = { set = "claw", pause = 0.1, groan = 3 },
	Gravity = { set = "blow", pause = 0.35, groan = 3 },
	Fall = { set = "fall", pause = 0.2, groan = 5 },
	Fire = { set = "burn", pause = 0.55, groan = 1 },
	Chemical = { set = "burn", pause = 0.8, groan = 1.5 },
	Emission = { set = "burn", pause = 1.2, groan = 4 },
	Electric = { set = "shock", pause = 0.3, groan = 1 },
	Psi = { set = "pulse", pause = 1.1, groan = 6 },
	Bleeding = { set = "pulse", pause = 2.2, groan = 6 },
	-- о радиации говорит счётчик Гейгера, о голоде и жажде полоски
	Radiation = { set = nil, pause = 1, groan = 8 },
	Starvation = { set = nil, pause = 1, groan = 8 },
	Dehydration = { set = nil, pause = 1, groan = 8 },
}
Pain.looks = LOOKS

function Pain.of(kind: string): Look
	return LOOKS[kind] or LOOKS.Melee
end

function Pain.volume(amount: number): number
	return math.clamp(0.35 + amount / 60, 0.35, 0.8)
end

return Pain
