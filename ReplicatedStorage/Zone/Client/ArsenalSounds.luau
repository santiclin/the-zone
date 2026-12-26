--!strict
-- Создано scripts/audio/arsenal.py, руками не править: куски файла arsenal.ogg в секундах.
type Set = { [string]: { NumberRange } }
local clips: { shots: Set, soft: Set, hurt: Set, whiz: { NumberRange }, boom: { NumberRange }, hands: { [string]: { [string]: NumberRange } } } = {
	shots = {
		pistol_vektor = { NumberRange.new(0.000, 1.100) },
		smg_kestrel = { NumberRange.new(1.250, 2.064) },
		rifle_kvr = { NumberRange.new(2.214, 3.614), NumberRange.new(3.764, 5.164), NumberRange.new(5.314, 6.714), NumberRange.new(6.864, 8.264) },
		dmr_lance = { NumberRange.new(8.414, 11.014) },
		shotgun_hound = { NumberRange.new(11.164, 13.164) },
	},
	soft = {
		pistol = { NumberRange.new(13.314, 13.573) },
		smg = { NumberRange.new(13.723, 13.909), NumberRange.new(14.059, 14.258) },
		rifle = { NumberRange.new(14.408, 15.058), NumberRange.new(15.208, 15.858), NumberRange.new(16.008, 16.658), NumberRange.new(16.808, 17.458) },
	},
	hurt = {
		bullet = { NumberRange.new(17.608, 17.968), NumberRange.new(18.118, 18.478), NumberRange.new(18.628, 18.988) },
		blow = { NumberRange.new(19.138, 19.498), NumberRange.new(19.648, 20.008) },
		claw = { NumberRange.new(20.158, 20.578), NumberRange.new(20.728, 21.148), NumberRange.new(21.298, 21.718) },
		fall = { NumberRange.new(21.868, 22.468) },
		burn = { NumberRange.new(22.618, 23.318), NumberRange.new(23.468, 24.168) },
		shock = { NumberRange.new(24.318, 24.818), NumberRange.new(24.968, 25.468) },
		voice = { NumberRange.new(25.618, 25.972), NumberRange.new(26.122, 26.486), NumberRange.new(26.636, 26.887), NumberRange.new(27.037, 27.482), NumberRange.new(27.632, 28.082) },
		death = { NumberRange.new(28.232, 28.600) },
		pulse = { NumberRange.new(28.750, 29.550) },
	},
	whiz = { NumberRange.new(29.700, 30.300), NumberRange.new(30.450, 31.050), NumberRange.new(31.200, 31.800), NumberRange.new(31.950, 32.550) },
	boom = { NumberRange.new(32.700, 35.300), NumberRange.new(35.450, 37.302) },
	hands = {
		common = {
			draw = NumberRange.new(37.452, 38.164),
			holster = NumberRange.new(38.314, 38.966),
			dry = NumberRange.new(39.116, 39.297),
			click = NumberRange.new(39.447, 39.550),
			slash = NumberRange.new(39.700, 39.999),
			swing = NumberRange.new(40.149, 40.469),
		},
		pistol_vektor = {
			magOut = NumberRange.new(40.619, 40.919),
			magIn = NumberRange.new(41.069, 41.429),
			slide = NumberRange.new(41.579, 41.924),
			ready = NumberRange.new(42.074, 42.392),
			dry = NumberRange.new(42.542, 42.702),
		},
		smg_kestrel = {
			magOut = NumberRange.new(42.852, 43.132),
			magIn = NumberRange.new(43.282, 43.552),
			rack = NumberRange.new(43.702, 43.984),
			ready = NumberRange.new(44.134, 44.544),
		},
		rifle_kvr = {
			magOut = NumberRange.new(44.694, 45.044),
			magIn = NumberRange.new(45.194, 45.484),
			rack = NumberRange.new(45.634, 45.913),
			ready = NumberRange.new(46.063, 46.473),
		},
		dmr_lance = {
			magOut = NumberRange.new(46.623, 46.963),
			magIn = NumberRange.new(47.113, 47.513),
			rack = NumberRange.new(47.663, 48.027),
			ready = NumberRange.new(48.177, 48.587),
		},
		shotgun_hound = {
			open = NumberRange.new(48.737, 49.037),
			shellsOut = NumberRange.new(49.187, 49.377),
			shell1 = NumberRange.new(49.527, 49.727),
			shell2 = NumberRange.new(49.877, 50.077),
			close = NumberRange.new(50.227, 50.687),
			ready = NumberRange.new(50.837, 51.016),
		},
	},
}
return clips
