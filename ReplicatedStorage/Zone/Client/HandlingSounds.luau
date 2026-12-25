--!strict
-- Создано scripts/audio/handling.py: куски файла handling.ogg в секундах.
local clips: { [string]: NumberRange } = {
	magOut = NumberRange.new(0.000, 0.420),
	magIn = NumberRange.new(0.570, 0.990),
	rack = NumberRange.new(1.140, 1.640),
	slide = NumberRange.new(1.790, 2.140),
	open = NumberRange.new(2.290, 2.740),
	shellsOut = NumberRange.new(2.890, 3.640),
	shellsIn = NumberRange.new(3.790, 4.190),
	close = NumberRange.new(4.340, 4.790),
	draw = NumberRange.new(4.940, 5.490),
	swing = NumberRange.new(5.640, 5.960),
	dry = NumberRange.new(2.290, 2.350),
}
return clips
