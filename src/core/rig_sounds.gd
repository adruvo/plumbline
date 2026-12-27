class_name RigSounds
extends RefCounted
## Sounds of the fixed lines, see MineRigging. Layers as in MineSounds: [start, duration, freq_from,
## freq_to, volume, noise_mix, decay_power].


static func layers() -> Dictionary[StringName, Array]:
	return {
		# Rope drawn tight round iron: two rubs, then the knot bites and the line hums.
		&"rig_tie":
		[
			[0.0, 0.09, 310.0, 420.0, 0.26, 0.75, 1.0],
			[0.11, 0.1, 350.0, 520.0, 0.3, 0.75, 1.0],
			[0.22, 0.06, 190.0, 95.0, 0.7, 0.4, 1.8],
			[0.23, 0.55, 147.0, 146.0, 0.24, 0.0, 2.2],
			[0.23, 0.45, 294.0, 293.0, 0.13, 0.0, 2.6]
		],
		&"rig_untie":
		[
			[0.0, 0.1, 520.0, 330.0, 0.28, 0.75, 1.0],
			[0.1, 0.12, 420.0, 230.0, 0.26, 0.75, 1.2],
			[0.2, 0.18, 1240.0, 1220.0, 0.12, 0.0, 2.6]
		],
		# The brass ring closes on the line.
		&"rig_clip":
		[
			[0.0, 0.03, 2900.0, 2100.0, 0.24, 0.3, 1.2],
			[0.04, 0.22, 1760.0, 1750.0, 0.16, 0.0, 2.6],
			[0.04, 0.16, 2637.0, 2620.0, 0.08, 0.0, 3.0]
		],
		# A sack drops into its rope and the rope takes it.
		&"rig_weight":
		[
			[0.0, 0.16, 140.0, 48.0, 0.85, 0.35, 1.9],
			[0.05, 0.2, 300.0, 210.0, 0.24, 0.7, 1.4],
			[0.2, 0.5, 98.0, 97.0, 0.28, 0.0, 2.2]
		],
		# The pawl of the hoist, and off it goes.
		&"rig_hoist": _pawl(6),
		&"rig_pull_in": _pawl(11),
		&"rig_saw":
		[[0.0, 0.07, 900.0, 640.0, 0.18, 0.9, 0.9], [0.08, 0.09, 700.0, 500.0, 0.2, 0.9, 1.1]],
		&"rig_part":
		[
			[0.0, 0.05, 1500.0, 400.0, 0.6, 0.7, 1.1],
			[0.03, 0.3, 260.0, 70.0, 0.55, 0.3, 1.8],
			[0.05, 0.35, 880.0, 330.0, 0.2, 0.1, 1.6]
		],
		&"rig_warn":
		[[0.0, 0.2, 622.0, 587.0, 0.2, 0.15, 1.4], [0.22, 0.24, 622.0, 554.0, 0.2, 0.15, 1.6]],
		&"rig_found":
		[
			[0.0, 0.05, 1900.0, 1500.0, 0.3, 0.3, 1.4],
			[0.05, 0.45, 392.0, 392.0, 0.26, 0.0, 2.0],
			[0.17, 0.45, 523.0, 523.0, 0.26, 0.0, 2.0],
			[0.29, 0.7, 784.0, 784.0, 0.26, 0.0, 2.2]
		],
	}


static func _pawl(clicks: int) -> Array:
	var parts: Array = []
	for click: int in clicks:
		var start: float = float(click) * 0.055
		parts.append([start, 0.03, 1400.0 + float(click) * 60.0, 700.0, 0.26, 0.45, 1.4])
	parts.append([0.0, float(clicks) * 0.055 + 0.1, 92.0, 128.0, 0.3, 0.15, 0.9])
	return parts
