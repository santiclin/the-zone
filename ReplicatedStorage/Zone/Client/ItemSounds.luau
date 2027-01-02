--!strict
-- Чем звучат лечение, еда и питьё: имя из ItemClips -> запись, громкость, скорость и куски в секундах.
-- Записи ProSoundEffects из Creator Store (ASSETS.md). Границы сняты с формы волны, громкость выровнена по ней же.
export type Sound = { asset: string, volume: number, speed: number, cuts: { NumberRange } }

local cut = NumberRange.new

local ItemSounds: { [string]: Sound } = {
	uncap = { asset = "9120289660", volume = 0.16, speed = 1.35, cuts = { cut(0, 0.3) } },
	cork = { asset = "9119210557", volume = 0.2, speed = 1, cuts = { cut(0.1, 0.4) } },
	tab = { asset = "9119526231", volume = 0.3, speed = 1.1, cuts = { cut(0, 0.35) } },
	gulp = { asset = "9114172109", volume = 0.5, speed = 1, cuts = { cut(0.5, 0.85) } },
	swallow = { asset = "9114171960", volume = 0.55, speed = 1, cuts = { cut(0.25, 0.65) } },
	latch = { asset = "9120289660", volume = 0.18, speed = 0.85, cuts = { cut(0, 0.35) } },
	inject = { asset = "9113046854", volume = 0.35, speed = 1, cuts = { cut(0, 0.26) } },
	pills = { asset = "9114074418", volume = 1.1, speed = 1.5, cuts = { cut(0.25, 0.75), cut(1.05, 1.5) } },
	pour = { asset = "9114074418", volume = 1.1, speed = 1.4, cuts = { cut(2.75, 3.05) } },
	crust = { asset = "9114224933", volume = 0.5, speed = 0.75, cuts = { cut(1.85, 2.15) } },
	chew = { asset = "9114224933", volume = 1.8, speed = 0.85, cuts = { cut(3.2, 3.75), cut(4.25, 4.6) } },
	stab = { asset = "9116524904", volume = 0.45, speed = 1.6, cuts = { cut(0.75, 1.05), cut(1.35, 1.6) } },
	saw = { asset = "9113450910", volume = 0.35, speed = 1.15, cuts = { cut(0.1, 0.5) } },
	pry = { asset = "9116524904", volume = 0.6, speed = 1.35, cuts = { cut(0.2, 0.7) } },
	unroll = { asset = "9113722142", volume = 0.6, speed = 1, cuts = { cut(8.1, 8.4), cut(8.45, 8.8), cut(7.6, 7.95) } },
	tear = { asset = "9113836369", volume = 0.35, speed = 0.9, cuts = { cut(0, 0.55) } },
}

return ItemSounds
