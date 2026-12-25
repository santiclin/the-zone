--!strict
-- Создано scripts/audio/anomalies.py: круг фона и срабатывание, секунды в файле anomalies.ogg.
local clips: { [string]: { loop: NumberRange, burst: NumberRange } } = {
	Thermal = { loop = NumberRange.new(0.200, 9.800), burst = NumberRange.new(62.400, 64.800) },
	Arc = { loop = NumberRange.new(10.600, 20.200), burst = NumberRange.new(65.200, 67.200) },
	Gravity = { loop = NumberRange.new(21.000, 30.600), burst = NumberRange.new(67.600, 70.000) },
	Shockwave = { loop = NumberRange.new(31.400, 41.000), burst = NumberRange.new(70.400, 72.200) },
	Acid = { loop = NumberRange.new(41.800, 51.400), burst = NumberRange.new(72.600, 74.600) },
	Psi = { loop = NumberRange.new(52.200, 61.800), burst = NumberRange.new(75.000, 78.000) },
}
return clips
