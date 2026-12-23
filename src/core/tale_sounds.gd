class_name TaleSounds
extends RefCounted
## Sounds of the trips after the first five: what hunts the miner, what he finds down there,
## and the old keeper muttering into his beard. Layers as in MineSounds:
## [start, duration, freq_from, freq_to, volume, noise_mix, decay_power].

## How many ways the keeper has to mutter.
const VOICES: int = 3
## Syllables of a mutter as (start, length, pitch from, pitch to).
static var _syllables: Array[PackedVector4Array] = [
	PackedVector4Array(
		[
			Vector4(0.0, 0.11, 148.0, 132.0),
			Vector4(0.14, 0.09, 158.0, 150.0),
			Vector4(0.26, 0.15, 139.0, 118.0),
			Vector4(0.47, 0.1, 150.0, 141.0),
			Vector4(0.6, 0.2, 132.0, 104.0)
		]
	),
	PackedVector4Array(
		[
			Vector4(0.0, 0.14, 132.0, 146.0),
			Vector4(0.18, 0.09, 150.0, 138.0),
			Vector4(0.34, 0.1, 144.0, 150.0),
			Vector4(0.47, 0.24, 150.0, 112.0)
		]
	),
	PackedVector4Array(
		[
			Vector4(0.0, 0.09, 160.0, 146.0),
			Vector4(0.12, 0.09, 142.0, 136.0),
			Vector4(0.23, 0.09, 150.0, 138.0),
			Vector4(0.36, 0.17, 134.0, 126.0),
			Vector4(0.6, 0.12, 140.0, 152.0)
		]
	)
]


static func layers() -> Dictionary[StringName, Array]:
	var sounds: Dictionary[StringName, Array] = {
		# Something large turns over in its sleep.
		&"hunter_wake":
		[
			[0.0, 0.5, 74.0, 128.0, 0.6, 0.22, 0.8],
			[0.08, 0.5, 150.0, 236.0, 0.22, 0.35, 0.9],
			[0.42, 0.36, 128.0, 66.0, 0.55, 0.3, 1.6],
			[0.3, 0.3, 900.0, 380.0, 0.12, 0.95, 1.2]
		],
		# It draws breath through its teeth.
		&"hunter_ready":
		[
			[0.0, 0.42, 380.0, 940.0, 0.24, 0.9, 0.6],
			[0.0, 0.42, 96.0, 170.0, 0.4, 0.2, 0.7],
			[0.4, 0.05, 1500.0, 900.0, 0.3, 0.5, 1.2],
			[0.47, 0.05, 1650.0, 940.0, 0.3, 0.5, 1.2]
		],
		&"hunter_bite":
		[
			[0.0, 0.06, 1200.0, 300.0, 0.6, 0.75, 1.0],
			[0.04, 0.22, 190.0, 58.0, 0.7, 0.35, 1.8],
			[0.13, 0.06, 900.0, 260.0, 0.4, 0.7, 1.2]
		],
		&"hunter_hurt":
		[
			[0.0, 0.05, 2200.0, 1300.0, 0.4, 0.5, 1.4],
			[0.02, 0.3, 560.0, 210.0, 0.42, 0.18, 1.4],
			[0.1, 0.34, 430.0, 150.0, 0.26, 0.3, 1.6]
		],
		&"hunter_dig":
		[[0.0, 0.16, 210.0, 90.0, 0.42, 0.8, 1.2], [0.07, 0.14, 160.0, 74.0, 0.4, 0.85, 1.4]],
		&"canary":
		[
			[0.0, 0.07, 3100.0, 3900.0, 0.2, 0.0, 0.9],
			[0.09, 0.06, 3500.0, 4200.0, 0.2, 0.0, 0.9],
			[0.17, 0.05, 3900.0, 3400.0, 0.18, 0.0, 0.9],
			[0.24, 0.05, 3900.0, 3400.0, 0.18, 0.0, 0.9],
			[0.31, 0.16, 3300.0, 4400.0, 0.2, 0.0, 1.4]
		],
		&"star":
		[
			[0.0, 0.9, 1568.0, 1568.0, 0.16, 0.0, 2.2],
			[0.07, 0.9, 2093.0, 2093.0, 0.14, 0.0, 2.2],
			[0.14, 1.0, 2637.0, 2637.0, 0.13, 0.0, 2.2],
			[0.0, 0.5, 5200.0, 2400.0, 0.05, 0.9, 1.4]
		],
		&"anvil":
		[
			[0.0, 0.05, 2600.0, 1900.0, 0.5, 0.3, 1.4],
			[0.0, 0.7, 1244.0, 1240.0, 0.2, 0.0, 2.6],
			[0.0, 0.5, 3110.0, 3100.0, 0.1, 0.0, 2.8],
			[0.3, 0.05, 2700.0, 2000.0, 0.4, 0.3, 1.4],
			[0.3, 0.8, 1318.0, 1314.0, 0.18, 0.0, 2.6]
		],
		# The great clock strikes once and stops, and the rock lets its breath go.
		&"clock":
		[
			[0.0, 0.03, 1800.0, 1200.0, 0.4, 0.5, 1.2],
			[0.18, 0.03, 1600.0, 1100.0, 0.4, 0.5, 1.2],
			[0.36, 1.3, 392.0, 391.0, 0.34, 0.0, 1.8],
			[0.36, 0.9, 784.0, 782.0, 0.16, 0.0, 2.2],
			[0.36, 0.6, 1175.0, 1172.0, 0.1, 0.0, 2.4]
		],
		&"breath":
		[
			[0.0, 1.5, 260.0, 620.0, 0.32, 0.96, 0.6],
			[0.1, 1.4, 98.0, 147.0, 0.3, 0.1, 0.9],
			[0.6, 1.2, 392.0, 440.0, 0.1, 0.1, 1.6]
		],
		&"machine":
		[
			[0.0, 0.1, 90.0, 60.0, 0.7, 0.4, 1.4],
			[0.11, 0.09, 130.0, 80.0, 0.5, 0.5, 1.4],
			[0.0, 0.2, 700.0, 520.0, 0.12, 0.85, 1.0]
		],
		&"melt":
		[
			[0.0, 0.9, 1400.0, 500.0, 0.26, 0.95, 1.0],
			[0.1, 0.7, 220.0, 130.0, 0.3, 0.2, 1.2],
			[0.55, 0.6, 880.0, 880.0, 0.16, 0.0, 2.4],
			[0.68, 0.6, 1320.0, 1320.0, 0.13, 0.0, 2.4]
		],
		&"water_break":
		[
			[0.0, 0.25, 160.0, 50.0, 0.7, 0.5, 1.4],
			[0.1, 1.7, 1100.0, 380.0, 0.42, 0.97, 0.9],
			[0.3, 0.12, 520.0, 900.0, 0.12, 0.1, 1.2],
			[0.62, 0.1, 640.0, 1080.0, 0.1, 0.1, 1.2]
		],
		&"lights":
		[
			[0.0, 0.6, 1760.0, 1772.0, 0.1, 0.0, 1.4],
			[0.18, 0.6, 2217.0, 2230.0, 0.1, 0.0, 1.4],
			[0.36, 0.8, 2637.0, 2650.0, 0.1, 0.0, 1.6]
		],
	}
	for voice: int in VOICES:
		sounds[voice_name(voice)] = _mutter(_syllables[voice])
	return sounds


static func voice_name(voice: int) -> StringName:
	return StringName("keeper_%d" % posmod(voice, VOICES))


## Syllables with a chest under them and a nose over them: words nobody can make out.
static func _mutter(syllables: PackedVector4Array) -> Array:
	var parts: Array = []
	for part: Vector4 in syllables:
		parts.append([part.x, part.y, part.z, part.w, 0.4, 0.04, 0.6])
		parts.append([part.x, part.y, part.z * 2.02, part.w * 2.0, 0.26, 0.03, 0.7])
		parts.append([part.x, part.y, part.z * 4.1, part.w * 3.6, 0.12, 0.08, 0.8])
		parts.append([part.x, 0.02, 1700.0, 900.0, 0.05, 0.9, 1.0])
	return parts
