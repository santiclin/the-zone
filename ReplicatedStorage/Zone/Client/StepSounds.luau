--!strict
-- Границы шагов в файле Clips.STEPS, секунды. Пишет scripts/audio/steps.py, руками не править.
return {
	Ground = { NumberRange.new(0.150, 0.650), NumberRange.new(0.730, 1.230), NumberRange.new(1.310, 1.810), NumberRange.new(1.890, 2.390), NumberRange.new(2.470, 2.970), NumberRange.new(3.050, 3.550), NumberRange.new(3.630, 4.130) },
	Grass = { NumberRange.new(4.210, 4.710), NumberRange.new(4.790, 5.290), NumberRange.new(5.370, 5.870), NumberRange.new(5.950, 6.450), NumberRange.new(6.530, 7.030), NumberRange.new(7.110, 7.610), NumberRange.new(7.690, 8.190) },
	Leaves = { NumberRange.new(8.270, 8.770), NumberRange.new(8.850, 9.350), NumberRange.new(9.430, 9.930), NumberRange.new(10.010, 10.510), NumberRange.new(10.590, 11.090), NumberRange.new(11.170, 11.670), NumberRange.new(11.750, 12.250) },
	Gravel = { NumberRange.new(12.330, 12.830), NumberRange.new(12.910, 13.410), NumberRange.new(13.490, 13.990), NumberRange.new(14.070, 14.570), NumberRange.new(14.650, 15.150), NumberRange.new(15.230, 15.730), NumberRange.new(15.810, 16.310) },
	Stone = { NumberRange.new(16.390, 16.890), NumberRange.new(16.970, 17.470), NumberRange.new(17.550, 18.050), NumberRange.new(18.130, 18.630), NumberRange.new(18.710, 19.210), NumberRange.new(19.290, 19.790), NumberRange.new(19.870, 20.370) },
	Wood = { NumberRange.new(20.450, 20.950), NumberRange.new(21.030, 21.530), NumberRange.new(21.610, 22.110), NumberRange.new(22.190, 22.690), NumberRange.new(22.770, 23.270), NumberRange.new(23.350, 23.850), NumberRange.new(23.930, 24.430) },
	Metal = { NumberRange.new(24.510, 25.010), NumberRange.new(25.090, 25.590), NumberRange.new(25.670, 26.170), NumberRange.new(26.250, 26.750), NumberRange.new(26.830, 27.330), NumberRange.new(27.410, 27.910), NumberRange.new(27.990, 28.490) },
	Mud = { NumberRange.new(28.570, 29.070), NumberRange.new(29.150, 29.650), NumberRange.new(29.730, 30.230), NumberRange.new(30.310, 30.810), NumberRange.new(30.890, 31.390), NumberRange.new(31.470, 31.970), NumberRange.new(32.050, 32.550) },
	Water = { NumberRange.new(32.630, 33.130), NumberRange.new(33.210, 33.710), NumberRange.new(33.790, 34.290), NumberRange.new(34.370, 34.870), NumberRange.new(34.950, 35.450), NumberRange.new(35.530, 36.030), NumberRange.new(36.110, 36.610) },
	Ladder = { NumberRange.new(36.690, 37.190), NumberRange.new(37.270, 37.770), NumberRange.new(37.850, 38.350), NumberRange.new(38.430, 38.930), NumberRange.new(39.010, 39.510), NumberRange.new(39.590, 40.090), NumberRange.new(40.170, 40.670) },
} :: { [string]: { NumberRange } }
