class_name JourneySounds
extends RefCounted
## Sounds of the places of a journey, see Journey. Layers as in MineSounds: [start, duration,
## freq_from, freq_to, volume, noise_mix, decay_power].


static func layers() -> Dictionary[StringName, Array]:
	return {
		# A disc of brass as tall as a man: the stroke, and a tone that takes its time.
		&"gong":
		[
			[0.0, 0.05, 420.0, 180.0, 0.5, 0.5, 1.6],
			[0.0, 2.4, 131.0, 130.0, 0.42, 0.0, 1.6],
			[0.0, 1.9, 208.0, 207.0, 0.22, 0.0, 1.9],
			[0.01, 1.3, 353.0, 351.0, 0.16, 0.0, 2.2],
			[0.01, 0.7, 611.0, 608.0, 0.1, 0.0, 2.6]
		],
		# He with all his weight against loose stones.
		&"wall_crack":
		[
			[0.0, 0.12, 160.0, 60.0, 0.75, 0.5, 1.8],
			[0.03, 0.2, 900.0, 380.0, 0.2, 0.85, 1.6],
			[0.12, 0.16, 620.0, 300.0, 0.14, 0.9, 1.6]
		],
		&"wall_smash":
		[
			[0.0, 0.3, 120.0, 34.0, 0.95, 0.55, 1.7],
			[0.04, 0.5, 700.0, 160.0, 0.36, 0.92, 1.5],
			[0.22, 0.4, 420.0, 120.0, 0.24, 0.9, 1.4],
			[0.45, 0.35, 260.0, 90.0, 0.18, 0.85, 1.5]
		],
		# A piece of ore on a plate of iron.
		&"pan":
		[
			[0.0, 0.03, 1500.0, 900.0, 0.24, 0.4, 1.4],
			[0.0, 0.34, 523.0, 521.0, 0.2, 0.0, 2.6],
			[0.0, 0.22, 1318.0, 1312.0, 0.08, 0.0, 3.0]
		],
		# The beam comes to rest, and the rock under it lets go.
		&"level":
		[
			[0.0, 0.9, 262.0, 262.0, 0.26, 0.0, 1.8],
			[0.12, 0.9, 392.0, 392.0, 0.24, 0.0, 1.8],
			[0.24, 1.1, 523.0, 523.0, 0.2, 0.0, 1.8]
		],
		&"split":
		[
			[0.0, 1.1, 74.0, 32.0, 0.8, 0.6, 1.2],
			[0.0, 0.3, 1300.0, 260.0, 0.32, 0.8, 1.4],
			[0.35, 0.8, 300.0, 90.0, 0.26, 0.9, 1.1]
		],
		# Iron under a load that begins to climb.
		&"beam":
		[
			[0.0, 1.2, 98.0, 131.0, 0.42, 0.12, 1.0],
			[0.1, 1.0, 196.0, 262.0, 0.2, 0.05, 1.2],
			[0.0, 0.2, 240.0, 120.0, 0.4, 0.6, 1.8]
		],
	}
