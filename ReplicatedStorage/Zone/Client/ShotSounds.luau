--!strict
-- Создано scripts/audio/shots.py: куски файла shots.ogg в секундах, выстрелы через глушитель.
local clips: { [string]: { NumberRange } } = {
	pistol = { NumberRange.new(0.000, 0.500), NumberRange.new(0.650, 1.150), NumberRange.new(1.300, 1.800) },
	smg = { NumberRange.new(1.950, 2.370), NumberRange.new(2.520, 2.940), NumberRange.new(3.090, 3.510) },
	rifle = { NumberRange.new(3.660, 4.260), NumberRange.new(4.410, 5.010), NumberRange.new(5.160, 5.760) },
}
return clips
