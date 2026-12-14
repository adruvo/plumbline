class_name StrandSounds
extends RefCounted
## Sounds of the cable that lives its own life, of nests and of orders. Layers as in
## MineSounds: [start, duration, freq_from, freq_to, volume, noise_mix, decay_power].


static func layers() -> Dictionary[StringName, Array]:
	return {
		# A root pushes into the rock: a soft creak that climbs, then it sits.
		&"root":
		[
			[0.0, 0.07, 170.0, 210.0, 0.3, 0.35, 1.4],
			[0.07, 0.07, 205.0, 250.0, 0.3, 0.3, 1.4],
			[0.14, 0.1, 250.0, 320.0, 0.3, 0.25, 1.6],
			[0.2, 0.25, 440.0, 430.0, 0.16, 0.0, 2.6]
		],
		# Glass under load sings before it breaks.
		&"crack_warn":
		[
			[0.0, 0.5, 2093.0, 2210.0, 0.16, 0.0, 0.9],
			[0.0, 0.5, 2110.0, 2240.0, 0.14, 0.0, 0.9],
			[0.12, 0.02, 4200.0, 2600.0, 0.35, 0.6, 1.0],
			[0.31, 0.02, 4600.0, 2900.0, 0.35, 0.6, 1.0]
		],
		&"cracked":
		[
			[0.0, 0.03, 5200.0, 1800.0, 0.5, 0.8, 1.0],
			[0.02, 0.35, 3136.0, 3080.0, 0.18, 0.02, 2.4],
			[0.06, 0.4, 2349.0, 2300.0, 0.16, 0.02, 2.4],
			[0.13, 0.4, 4186.0, 4100.0, 0.1, 0.02, 2.6],
			[0.0, 0.2, 240.0, 90.0, 0.35, 0.4, 2.0]
		],
		# Many small teeth.
		&"gnaw": _teeth(9, 0.055, 0.24),
		&"gnawed":
		[
			[0.0, 0.05, 700.0, 300.0, 0.4, 0.8, 1.2],
			[0.06, 0.05, 620.0, 260.0, 0.4, 0.8, 1.2],
			[0.13, 0.22, 330.0, 120.0, 0.4, 0.25, 1.8]
		],
		# The piton whines out of the rock and rings as it flies.
		&"pin_torn":
		[
			[0.0, 0.12, 520.0, 980.0, 0.3, 0.2, 0.8],
			[0.1, 0.05, 300.0, 120.0, 0.6, 0.6, 1.6],
			[0.12, 0.4, 2480.0, 2420.0, 0.2, 0.0, 2.6],
			[0.12, 0.3, 3710.0, 3650.0, 0.12, 0.0, 3.0]
		],
		# A stamp on paper, twice.
		&"order":
		[
			[0.0, 0.1, 150.0, 70.0, 0.75, 0.45, 2.2],
			[0.16, 0.12, 170.0, 75.0, 0.8, 0.45, 2.2],
			[0.2, 0.5, 1175.0, 1175.0, 0.14, 0.0, 2.8],
			[0.2, 0.5, 1762.0, 1762.0, 0.08, 0.0, 3.0]
		],
		&"order_lost":
		[
			[0.0, 0.08, 2600.0, 1600.0, 0.22, 0.97, 0.8],
			[0.09, 0.2, 3000.0, 1200.0, 0.26, 0.97, 1.2],
			[0.05, 0.25, 180.0, 95.0, 0.3, 0.1, 1.8]
		],
		&"dig_nest":
		[
			[0.0, 0.07, 190.0, 90.0, 0.5, 0.7, 1.8],
			[0.03, 0.04, 760.0, 1050.0, 0.14, 0.1, 1.2],
			[0.06, 0.04, 820.0, 1180.0, 0.12, 0.1, 1.2]
		],
		&"break_nest":
		[
			[0.0, 0.26, 130.0, 50.0, 0.6, 0.75, 1.6],
			[0.05, 0.05, 900.0, 1400.0, 0.15, 0.1, 1.0],
			[0.11, 0.05, 1050.0, 1600.0, 0.13, 0.1, 1.0],
			[0.18, 0.06, 840.0, 1350.0, 0.11, 0.1, 1.0]
		],
	}


static func _teeth(count: int, gap: float, volume: float) -> Array:
	var bites: Array = []
	for bite: int in count:
		var pitch: float = 1100.0 + float((bite * 5) % 7) * 130.0
		bites.append([float(bite) * gap, 0.035, pitch, pitch * 0.55, volume, 0.7, 1.4])
	return bites


## Length of a sound in seconds: where its last layer ends.
static func seconds_of(parts: Array) -> float:
	var end: float = 0.0
	for part: Array in parts:
		var start: float = part[0]
		var length: float = part[1]
		end = maxf(end, start + length)
	return end
