--!strict
-- Создано scripts/audio/battle.py: куски файла battle.ogg в секундах.
local clips: { [string]: { NumberRange } } = {
	pistol = { NumberRange.new(0.000, 1.700), NumberRange.new(1.850, 3.550) },
	rifle = { NumberRange.new(3.700, 5.400), NumberRange.new(5.550, 7.250), NumberRange.new(7.400, 9.100) },
	shotgun = { NumberRange.new(9.250, 10.950), NumberRange.new(11.100, 12.800) },
	whiz = { NumberRange.new(12.950, 13.290), NumberRange.new(13.440, 13.780), NumberRange.new(13.930, 14.270), NumberRange.new(14.420, 14.760), NumberRange.new(14.910, 15.250) },
	boom = { NumberRange.new(15.400, 17.600) },
	radio = { NumberRange.new(17.750, 21.588), NumberRange.new(21.738, 25.125), NumberRange.new(25.275, 28.575) },
}
return clips
