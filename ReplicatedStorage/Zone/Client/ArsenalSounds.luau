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
		rifle_val = { NumberRange.new(13.314, 13.974), NumberRange.new(14.124, 14.784) },
		shotgun_chaser = { NumberRange.new(14.934, 16.634) },
	},
	soft = {
		pistol = { NumberRange.new(16.784, 17.043) },
		smg = { NumberRange.new(17.193, 17.379), NumberRange.new(17.529, 17.728) },
		rifle = { NumberRange.new(17.878, 18.528), NumberRange.new(18.678, 19.328), NumberRange.new(19.478, 20.128), NumberRange.new(20.278, 20.928) },
	},
	hurt = {
		bullet = { NumberRange.new(21.078, 21.438), NumberRange.new(21.588, 21.948), NumberRange.new(22.098, 22.458) },
		blow = { NumberRange.new(22.608, 22.968), NumberRange.new(23.118, 23.478) },
		claw = { NumberRange.new(23.628, 24.048), NumberRange.new(24.198, 24.618), NumberRange.new(24.768, 25.188) },
		fall = { NumberRange.new(25.338, 25.938) },
		burn = { NumberRange.new(26.088, 26.788), NumberRange.new(26.938, 27.638) },
		shock = { NumberRange.new(27.788, 28.288), NumberRange.new(28.438, 28.938) },
		voice = { NumberRange.new(29.088, 29.472), NumberRange.new(29.622, 30.020), NumberRange.new(30.170, 30.418), NumberRange.new(30.568, 31.018), NumberRange.new(31.168, 31.477) },
		death = { NumberRange.new(31.627, 32.013) },
		pulse = { NumberRange.new(32.163, 32.963) },
	},
	whiz = { NumberRange.new(33.113, 33.713), NumberRange.new(33.863, 34.463), NumberRange.new(34.613, 35.213), NumberRange.new(35.363, 35.963) },
	boom = { NumberRange.new(36.113, 38.713), NumberRange.new(38.863, 40.715) },
	hands = {
		common = {
			draw = NumberRange.new(40.865, 41.577),
			holster = NumberRange.new(41.727, 42.379),
			dry = NumberRange.new(42.529, 42.710),
			click = NumberRange.new(42.860, 42.964),
			slash = NumberRange.new(43.114, 43.412),
			swing = NumberRange.new(43.562, 43.882),
		},
		pistol_vektor = {
			magOut = NumberRange.new(44.032, 44.332),
			magIn = NumberRange.new(44.482, 44.842),
			slide = NumberRange.new(44.992, 45.337),
			ready = NumberRange.new(45.487, 45.806),
			dry = NumberRange.new(45.956, 46.116),
		},
		smg_kestrel = {
			magOut = NumberRange.new(46.266, 46.546),
			magIn = NumberRange.new(46.696, 46.966),
			rack = NumberRange.new(47.116, 47.397),
			ready = NumberRange.new(47.547, 47.957),
		},
		rifle_kvr = {
			magOut = NumberRange.new(48.107, 48.457),
			magIn = NumberRange.new(48.607, 48.897),
			rack = NumberRange.new(49.047, 49.326),
			ready = NumberRange.new(49.476, 49.886),
		},
		dmr_lance = {
			magOut = NumberRange.new(50.036, 50.376),
			magIn = NumberRange.new(50.526, 50.926),
			rack = NumberRange.new(51.076, 51.441),
			ready = NumberRange.new(51.591, 52.001),
		},
		shotgun_hound = {
			open = NumberRange.new(52.151, 52.451),
			shellsOut = NumberRange.new(52.601, 52.791),
			shell1 = NumberRange.new(52.941, 53.141),
			shell2 = NumberRange.new(53.291, 53.491),
			close = NumberRange.new(53.641, 54.101),
			ready = NumberRange.new(54.251, 54.429),
		},
		rifle_val = {
			magOut = NumberRange.new(54.579, 54.879),
			magIn = NumberRange.new(55.029, 55.309),
			rack = NumberRange.new(55.459, 55.980),
			ready = NumberRange.new(56.130, 56.540),
		},
		shotgun_chaser = {
			shell1 = NumberRange.new(56.690, 57.003),
			pumpBack = NumberRange.new(57.153, 57.467),
			pumpFront = NumberRange.new(57.617, 57.795),
			ready = NumberRange.new(57.945, 58.124),
		},
	},
}
return clips
