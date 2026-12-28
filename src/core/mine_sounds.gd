class_name MineSounds
extends RefCounted
## Every sound of the game, synthesized in code: layered gliding tones and noise with
## simple envelopes. Built once and cached.

const RATE: int = 22050
## Loudest sample of a single sound: several of them play at once.
const PEAK: float = 0.92
## The loops of the layers, from the surface down.
const AMBIENT: Array[StringName] = [
	&"ambient", &"ambient_shale", &"ambient_kiln", &"ambient_vault", &"ambient_living"
]
## The loops of the yard above.
const YARD: Array[StringName] = [&"yard_day", &"yard_night", &"yard_rain"]
## The grinding of the bends: one loop of this length with this many catches in it.
const GRIND_SECONDS: float = 0.5
const GRIND_GRAINS: int = 9
## Hz of the creak in every catch, falling by a fifth.
const GRIND_CREAK: float = 310.0

static var _cache: Dictionary[StringName, AudioStreamWAV] = {}
static var _task: int = -1
static var _yard_cache: Dictionary[StringName, AudioStreamWAV] = {}
static var _yard_task: int = -1


## Starts to make the sounds in the background. Called at launch: it takes most of a second,
## which nobody should have to wait for when the first descent begins.
static func prepare() -> void:
	if _cache.is_empty() and _task < 0:
		_task = WorkerThreadPool.add_task(_build)
	if _yard_cache.is_empty() and _yard_task < 0:
		_yard_task = WorkerThreadPool.add_task(_build_yard)


## Name to stream for all game sounds. Waits for prepare when it has not finished.
static func all() -> Dictionary[StringName, AudioStreamWAV]:
	prepare()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	return _cache


## The loops of the yard. They are apart, so the first descent does not wait for them.
static func yard() -> Dictionary[StringName, AudioStreamWAV]:
	prepare()
	if _yard_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_yard_task)
		_yard_task = -1
	return _yard_cache


## False while the loops of the yard are still being made.
static func is_yard_made() -> bool:
	if _yard_task >= 0:
		return WorkerThreadPool.is_task_completed(_yard_task)
	return not _yard_cache.is_empty()


static func _build_yard() -> void:
	for loop: StringName in YARD:
		_yard_cache[loop] = _wav(MineAmbience.build(loop), MineAmbience.RATE, true)


static func _build() -> void:
	_cache[&"dig_soft"] = _make(0.08, [[0.0, 0.08, 150.0, 70.0, 0.55, 0.6, 2.0]])
	_cache[&"dig_hard"] = _make(
		0.08,
		[[0.0, 0.07, 330.0, 170.0, 0.45, 0.4, 2.0], [0.0, 0.025, 1900.0, 900.0, 0.25, 0.2, 1.5]]
	)
	_cache[&"clang"] = _make(
		0.22,
		[[0.0, 0.22, 1210.0, 1190.0, 0.3, 0.05, 3.0], [0.0, 0.18, 1830.0, 1800.0, 0.2, 0.0, 3.5]]
	)
	_cache[&"break"] = _make(
		0.24, [[0.0, 0.24, 120.0, 45.0, 0.6, 0.75, 1.6], [0.02, 0.1, 700.0, 300.0, 0.15, 0.9, 2.0]]
	)
	_cache[&"ore"] = _make(
		0.3, [[0.0, 0.3, 880.0, 880.0, 0.3, 0.0, 3.0], [0.0, 0.22, 1760.0, 1760.0, 0.14, 0.0, 4.0]]
	)
	_cache[&"bag_full"] = _make(
		0.24, [[0.0, 0.1, 300.0, 290.0, 0.3, 0.0, 1.5], [0.12, 0.12, 230.0, 220.0, 0.3, 0.0, 1.5]]
	)
	_cache[&"taut"] = _make(
		0.3, [[0.0, 0.3, 190.0, 140.0, 0.45, 0.02, 2.2], [0.0, 0.2, 385.0, 280.0, 0.2, 0.0, 3.0]]
	)
	_cache[&"piton"] = _make(
		0.16,
		[[0.0, 0.16, 2050.0, 1950.0, 0.25, 0.05, 3.0], [0.0, 0.05, 240.0, 120.0, 0.4, 0.5, 2.0]]
	)
	_cache[&"fuse"] = _make(0.2, [[0.0, 0.2, 3000.0, 2400.0, 0.12, 0.95, 0.8]])
	_cache[&"boom"] = _make(
		1.0, [[0.0, 1.0, 95.0, 28.0, 0.9, 0.7, 2.2], [0.0, 0.25, 500.0, 120.0, 0.4, 0.9, 2.5]]
	)
	_cache[&"wobble"] = _make(0.5, [[0.0, 0.5, 58.0, 50.0, 0.5, 0.55, 0.8]])
	_cache[&"rock_land"] = _make(0.35, [[0.0, 0.35, 85.0, 38.0, 0.8, 0.65, 2.0]])
	_cache[&"cut"] = _make(
		0.35,
		[[0.0, 0.06, 2600.0, 1200.0, 0.4, 0.8, 1.5], [0.03, 0.32, 900.0, 180.0, 0.4, 0.05, 2.0]]
	)
	_cache[&"sheath"] = _make(
		0.25,
		[[0.0, 0.25, 1520.0, 1500.0, 0.25, 0.0, 3.0], [0.04, 0.2, 2260.0, 2240.0, 0.2, 0.0, 3.0]]
	)
	_cache[&"gas"] = _make(0.9, [[0.0, 0.9, 2400.0, 1700.0, 0.2, 0.97, 1.2]])
	_cache[&"hurt"] = _make(0.28, [[0.0, 0.28, 210.0, 85.0, 0.55, 0.45, 1.8]])
	_cache[&"low_air"] = _make(0.14, [[0.0, 0.14, 980.0, 980.0, 0.22, 0.0, 1.2]])
	_cache[&"sold"] = _notes([660.0, 880.0, 1320.0], 0.075, 0.26, 0.26)
	_cache[&"buy"] = _notes([523.0, 784.0], 0.09, 0.24, 0.28)
	_cache[&"relic"] = _notes([523.0, 659.0, 784.0, 1047.0, 1319.0], 0.11, 0.7, 0.22)
	_cache[&"win"] = _notes([392.0, 523.0, 659.0, 784.0, 1047.0, 1319.0], 0.13, 0.8, 0.24)
	_cache[&"layer"] = _make(
		1.1,
		[
			[0.0, 1.1, 110.0, 108.0, 0.4, 0.0, 2.0],
			[0.0, 1.0, 165.0, 164.0, 0.25, 0.0, 2.4],
			[0.0, 0.8, 331.0, 329.0, 0.12, 0.0, 3.0]
		]
	)
	_cache[&"blackout"] = _make(
		1.3, [[0.0, 1.3, 220.0, 52.0, 0.5, 0.05, 1.2], [0.0, 1.2, 111.0, 40.0, 0.35, 0.1, 1.0]]
	)
	_add_rock_sounds()
	_add_cable_sounds()
	_add_vault_sounds()
	_add_moment_sounds()
	_cache[&"reel"] = _reel_loop()
	_cache[&"grind"] = grind_loop()
	_add_living_sounds()
	var strand: Dictionary[StringName, Array] = StrandSounds.layers()
	strand.merge(TaleSounds.layers())
	strand.merge(HunterSounds.layers())
	strand.merge(GroundSounds.layers())
	strand.merge(RigSounds.layers())
	strand.merge(JourneySounds.layers())
	strand.merge(JourneySoundsDeep.layers())
	for sound: StringName in strand:
		_cache[sound] = _make(StrandSounds.seconds_of(strand[sound]), strand[sound])
	for loop: StringName in AMBIENT:
		_cache[loop] = _wav(MineAmbience.build(loop), MineAmbience.RATE, true)


## Every rock answers the drill in its own voice: shale snaps, basalt thuds, glass rings.
static func _add_rock_sounds() -> void:
	_cache[&"dig_shale"] = _make(
		0.09,
		[[0.0, 0.05, 620.0, 260.0, 0.4, 0.55, 2.4], [0.03, 0.05, 1450.0, 900.0, 0.16, 0.5, 2.0]]
	)
	_cache[&"dig_basalt"] = _make(
		0.11, [[0.0, 0.11, 115.0, 62.0, 0.7, 0.35, 2.2], [0.0, 0.03, 820.0, 400.0, 0.2, 0.4, 2.0]]
	)
	_cache[&"dig_glass"] = _make(
		0.13,
		[[0.0, 0.13, 2350.0, 2300.0, 0.2, 0.04, 3.2], [0.0, 0.05, 540.0, 260.0, 0.35, 0.5, 2.0]]
	)
	_cache[&"dig_wood"] = _make(
		0.1, [[0.0, 0.1, 240.0, 165.0, 0.5, 0.25, 2.6], [0.0, 0.04, 900.0, 500.0, 0.15, 0.8, 2.0]]
	)
	_cache[&"break_shale"] = _make(
		0.26,
		[
			[0.0, 0.2, 320.0, 120.0, 0.45, 0.7, 1.8],
			[0.05, 0.08, 1300.0, 700.0, 0.2, 0.7, 2.0],
			[0.12, 0.1, 980.0, 520.0, 0.16, 0.7, 2.0]
		]
	)
	_cache[&"break_basalt"] = _make(
		0.34, [[0.0, 0.34, 88.0, 34.0, 0.8, 0.55, 1.8], [0.02, 0.1, 480.0, 190.0, 0.2, 0.8, 2.0]]
	)
	_cache[&"break_wood"] = _make(
		0.24, [[0.0, 0.07, 420.0, 180.0, 0.5, 0.6, 1.8], [0.07, 0.16, 260.0, 120.0, 0.4, 0.5, 2.0]]
	)
	_cache[&"shatter"] = _make(
		0.5,
		[
			[0.0, 0.3, 2640.0, 2610.0, 0.16, 0.05, 2.6],
			[0.04, 0.3, 3520.0, 3480.0, 0.13, 0.05, 2.8],
			[0.09, 0.36, 1980.0, 1950.0, 0.13, 0.05, 2.6],
			[0.0, 0.08, 900.0, 400.0, 0.3, 0.8, 1.6]
		]
	)
	_cache[&"lava"] = _make(
		0.9, [[0.0, 0.9, 70.0, 42.0, 0.6, 0.4, 1.2], [0.0, 0.6, 1700.0, 900.0, 0.12, 0.95, 1.4]]
	)
	_cache[&"hiss"] = _make(0.7, [[0.0, 0.7, 3200.0, 2100.0, 0.16, 0.97, 1.5]])
	_cache[&"vent"] = _make(
		0.95, [[0.0, 0.95, 1900.0, 1200.0, 0.34, 0.96, 1.0], [0.0, 0.4, 95.0, 60.0, 0.4, 0.3, 1.6]]
	)


static func _add_cable_sounds() -> void:
	_cache[&"saw"] = _make(
		0.12,
		[[0.0, 0.12, 420.0, 560.0, 0.2, 0.75, 1.0], [0.0, 0.1, 1250.0, 1500.0, 0.08, 0.4, 1.2]]
	)
	_cache[&"sawn"] = _make(
		0.4,
		[
			[0.0, 0.2, 260.0, 90.0, 0.55, 0.7, 1.8],
			[0.02, 0.38, 587.0, 587.0, 0.16, 0.0, 2.6],
			[0.08, 0.3, 880.0, 880.0, 0.12, 0.0, 3.0]
		]
	)
	_cache[&"heat"] = _make(
		0.6, [[0.0, 0.6, 2600.0, 3400.0, 0.1, 0.9, 1.0], [0.0, 0.5, 440.0, 620.0, 0.2, 0.05, 1.6]]
	)
	_cache[&"recoil"] = _make(0.3, [[0.0, 0.3, 160.0, 420.0, 0.35, 0.03, 1.8]])
	_cache[&"splice"] = _notes([392.0, 587.0, 784.0], 0.07, 0.3, 0.26)
	_cache[&"room"] = _notes([294.0, 440.0], 0.16, 0.9, 0.2)
	_cache[&"item"] = _notes([659.0, 988.0], 0.07, 0.3, 0.26)
	_cache[&"station"] = _notes([196.0, 294.0, 392.0, 587.0, 784.0], 0.12, 0.9, 0.24)


## Pitch factor for the n-th ore in a streak: climbs a pentatonic scale.
static func streak_pitch(streak: int) -> float:
	var scale: PackedFloat32Array = PackedFloat32Array([1.0, 1.125, 1.25, 1.5, 1.667, 1.875])
	var step: int = clampi(streak - 1, 0, 11)
	return scale[step % 6] * (2.0 if step >= 6 else 1.0)


## Layers are [start, duration, freq_from, freq_to, volume, noise_mix, decay_power].
static func _make(seconds: float, layers: Array, rate: int = RATE) -> AudioStreamWAV:
	var frames: int = maxi(int(seconds * float(rate)), 1)
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(frames)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	for raw: Array in layers:
		var start: float = raw[0]
		var duration: float = raw[1]
		var from: float = raw[2]
		var to: float = raw[3]
		var volume: float = raw[4]
		var noise: float = raw[5]
		var decay: float = raw[6]
		var first: int = int(start * float(rate))
		var count: int = mini(int(duration * float(rate)), frames - first)
		var phase: float = 0.0
		var attack: float = minf(0.004 * float(rate), float(count) * 0.25)
		for frame: int in count:
			var progress: float = float(frame) / float(count)
			phase += TAU * lerpf(from, to, progress) / float(rate)
			var envelope: float = minf(float(frame) / maxf(attack, 1.0), 1.0)
			envelope *= pow(1.0 - progress, decay)
			var wave: float = sin(phase) * (1.0 - noise) + rng.randf_range(-1.0, 1.0) * noise
			buffer[first + frame] += wave * envelope * volume
	return _wav(buffer, rate, false)


static func _notes(freqs: Array, gap: float, ring: float, volume: float) -> AudioStreamWAV:
	var layers: Array = []
	for index: int in freqs.size():
		var freq: float = freqs[index]
		layers.append([float(index) * gap, ring, freq, freq, volume, 0.0, 2.6])
		layers.append(
			[float(index) * gap, ring * 0.6, freq * 2.0, freq * 2.0, volume * 0.3, 0.0, 3.5]
		)
	return _make(float(freqs.size()) * gap + ring, layers)


## Winch motor: a buzzing loop with a whole number of cycles.
static func _reel_loop() -> AudioStreamWAV:
	var seconds: float = 0.25
	var frames: int = int(seconds * float(RATE))
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(frames)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for frame: int in frames:
		var time: float = float(frame) / float(RATE)
		var saw: float = fmod(time * 88.0, 1.0) * 2.0 - 1.0
		var click: float = 1.0 if fmod(time * 16.0, 1.0) < 0.12 else 0.0
		buffer[frame] = (
			saw * 0.16 + sin(time * TAU * 176.0) * 0.08 + rng.randf_range(-1, 1) * click * 0.16
		)
	return _wav(buffer, RATE, true)


## A cable dragged round a bend of rock: stick and slip. Grains of rough noise, GRIND_RATE a
## second, each one a dull creak that falls a little, on a low groan. Every grain starts and
## ends in silence and the loop holds a whole number of them, so it loops without a click.
static func grind_loop() -> AudioStreamWAV:
	var frames: int = int(GRIND_SECONDS * float(RATE))
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(frames)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 23
	var grain_frames: int = frames / GRIND_GRAINS
	var rough: float = 0.0
	var dull: float = 0.0
	var phase: float = 0.0
	for frame: int in frames:
		var grain: int = frame / grain_frames
		var into: float = float(frame % grain_frames) / float(grain_frames)
		# A short catch, then the slip dies away; every third grain catches harder.
		var envelope: float = minf(into / 0.08, 1.0) * pow(1.0 - into, 1.6)
		envelope *= 1.0 if grain % 3 == 0 else 0.62
		# Noise through two one-pole low passes: rope on rock is dull, not a hiss.
		rough = lerpf(rough, rng.randf_range(-1.0, 1.0), 0.15)
		dull = lerpf(dull, rough, 0.15)
		phase += TAU * lerpf(GRIND_CREAK, GRIND_CREAK * 0.8, into) / float(RATE)
		buffer[frame] = (dull * 2.6 + sin(phase) * 0.25) * envelope
	return _wav(buffer, RATE, true)


## Iron that rings, coils that hum, and the ways a cable gives up.
static func _add_vault_sounds() -> void:
	_cache[&"dig_iron"] = _make(
		0.14,
		[[0.0, 0.14, 760.0, 740.0, 0.22, 0.03, 3.4], [0.0, 0.06, 190.0, 95.0, 0.55, 0.35, 2.2]]
	)
	_cache[&"break_iron"] = _make(
		0.34, [[0.0, 0.34, 540.0, 515.0, 0.2, 0.02, 2.6], [0.0, 0.26, 105.0, 48.0, 0.6, 0.6, 1.8]]
	)
	_cache[&"hum"] = _make(
		1.4, [[0.0, 1.4, 92.0, 148.0, 0.35, 0.02, 0.5], [0.0, 1.4, 184.0, 296.0, 0.16, 0.0, 0.5]]
	)
	_cache[&"pulse"] = _make(
		0.9, [[0.0, 0.9, 210.0, 64.0, 0.6, 0.06, 1.4], [0.0, 0.3, 840.0, 260.0, 0.2, 0.1, 2.0]]
	)
	_cache[&"spark"] = _make(
		0.22,
		[[0.0, 0.05, 3400.0, 1800.0, 0.35, 0.8, 1.2], [0.06, 0.14, 2600.0, 900.0, 0.3, 0.85, 1.6]]
	)
	_cache[&"grip"] = _make(
		0.3, [[0.0, 0.3, 420.0, 180.0, 0.35, 0.05, 2.4], [0.02, 0.1, 1300.0, 1250.0, 0.2, 0.0, 3.0]]
	)
	_cache[&"fray"] = _make(
		0.4, [[0.0, 0.1, 900.0, 500.0, 0.3, 0.95, 1.4], [0.14, 0.2, 1200.0, 420.0, 0.35, 0.95, 1.6]]
	)
	_cache[&"spill"] = _notes([1320.0, 1100.0, 880.0, 740.0], 0.05, 0.16, 0.2)
	_cache[&"rumble"] = _make(2.2, [[0.0, 2.2, 38.0, 62.0, 0.8, 0.5, 0.4]])


## The big moments: a cable that whips away, a chest, a new layer, vessels that tear.
static func _add_moment_sounds() -> void:
	_cache[&"step_grass"] = _make(
		0.08, [[0.0, 0.07, 900.0, 500.0, 0.2, 0.92, 1.4], [0.0, 0.06, 115.0, 70.0, 0.35, 0.3, 2.0]]
	)
	_cache[&"step_rock"] = _make(
		0.07, [[0.0, 0.06, 215.0, 120.0, 0.4, 0.4, 2.2], [0.0, 0.02, 1500.0, 900.0, 0.16, 0.7, 1.4]]
	)
	_cache[&"step_flesh"] = _make(
		0.1, [[0.0, 0.09, 125.0, 60.0, 0.4, 0.25, 1.6], [0.02, 0.06, 420.0, 720.0, 0.1, 0.2, 1.2]]
	)
	_cache[&"land"] = _make(
		0.2, [[0.0, 0.18, 112.0, 42.0, 0.7, 0.35, 2.0], [0.0, 0.07, 500.0, 200.0, 0.22, 0.9, 1.6]]
	)
	# Two knocks of a hammer on a board, and it stands.
	_cache[&"built"] = _make(
		0.7,
		[
			[0.0, 0.08, 330.0, 190.0, 0.5, 0.35, 2.2],
			[0.16, 0.08, 370.0, 210.0, 0.55, 0.35, 2.2],
			[0.32, 0.12, 150.0, 80.0, 0.6, 0.4, 2.0],
			[0.34, 0.36, 784.0, 784.0, 0.12, 0.0, 2.4],
			[0.34, 0.36, 1175.0, 1175.0, 0.07, 0.0, 2.6]
		]
	)
	# Three knocks with an iron on rock, far away.
	_cache[&"knock"] = _make(
		0.95,
		[
			[0.0, 0.12, 270.0, 190.0, 0.62, 0.12, 2.6],
			[0.0, 0.05, 1450.0, 1200.0, 0.2, 0.2, 2.4],
			[0.27, 0.12, 262.0, 184.0, 0.55, 0.12, 2.6],
			[0.27, 0.05, 1400.0, 1160.0, 0.17, 0.2, 2.4],
			[0.54, 0.16, 250.0, 170.0, 0.66, 0.12, 2.4],
			[0.54, 0.3, 1320.0, 1290.0, 0.08, 0.02, 2.6]
		]
	)
	_cache[&"rift"] = _make(
		1.6,
		[
			[0.0, 0.1, 1800.0, 300.0, 0.6, 0.9, 1.6],
			[0.05, 0.8, 120.0, 30.0, 0.85, 0.5, 1.2],
			[0.2, 1.3, 900.0, 260.0, 0.24, 0.96, 1.2]
		]
	)
	_cache[&"whip"] = _make(
		1.0,
		[
			[0.0, 0.5, 140.0, 34.0, 0.7, 0.15, 1.8],
			[0.05, 0.6, 1500.0, 240.0, 0.2, 0.75, 1.4],
			[0.42, 0.1, 3200.0, 900.0, 0.35, 0.8, 1.6],
			[0.5, 0.5, 410.0, 396.0, 0.12, 0.0, 2.6]
		]
	)
	_cache[&"chest"] = _make(
		1.5,
		[
			[0.0, 0.32, 95.0, 160.0, 0.35, 0.55, 0.8],
			[0.2, 1.2, 392.0, 392.0, 0.16, 0.0, 1.6],
			[0.3, 1.1, 587.0, 587.0, 0.14, 0.0, 1.7],
			[0.4, 1.0, 784.0, 784.0, 0.12, 0.0, 1.8],
			[0.5, 0.9, 1175.0, 1175.0, 0.09, 0.0, 2.0],
			[0.2, 1.0, 2600.0, 5200.0, 0.03, 0.4, 1.2]
		]
	)
	_cache[&"arrival"] = _make(
		2.4,
		[
			[0.0, 2.4, 55.0, 54.0, 0.55, 0.02, 1.6],
			[0.0, 1.8, 82.5, 82.0, 0.3, 0.0, 1.8],
			[0.0, 0.9, 700.0, 90.0, 0.16, 0.9, 1.2],
			[0.25, 1.8, 220.0, 222.0, 0.12, 0.0, 1.8],
			[0.45, 1.7, 330.0, 331.0, 0.09, 0.0, 2.0]
		]
	)
	_cache[&"torn"] = _make(
		1.3,
		[
			[0.0, 0.3, 900.0, 120.0, 0.4, 0.7, 1.4],
			[0.12, 0.3, 700.0, 100.0, 0.35, 0.7, 1.4],
			[0.0, 1.3, 70.0, 30.0, 0.8, 0.12, 1.5]
		]
	)
	_cache[&"morning"] = _make(
		3.0,
		[
			[0.0, 3.0, 196.0, 196.0, 0.16, 0.0, 1.3],
			[0.25, 2.7, 294.0, 294.0, 0.14, 0.0, 1.4],
			[0.5, 2.5, 392.0, 392.0, 0.12, 0.0, 1.5],
			[0.8, 2.2, 494.0, 494.0, 0.1, 0.0, 1.6],
			[1.1, 1.9, 784.0, 784.0, 0.06, 0.0, 1.8]
		]
	)


## Wet, soft and slow: rock that is alive, and what it does to a cable.
static func _add_living_sounds() -> void:
	_cache[&"dig_bone"] = _make(
		0.1, [[0.0, 0.1, 520.0, 300.0, 0.4, 0.25, 2.6], [0.0, 0.05, 150.0, 80.0, 0.5, 0.4, 2.0]]
	)
	_cache[&"dig_flesh"] = _make(0.12, [[0.0, 0.12, 180.0, 70.0, 0.6, 0.5, 1.6]])
	_cache[&"break_bone"] = _make(
		0.3,
		[
			[0.0, 0.08, 900.0, 300.0, 0.4, 0.6, 1.6],
			[0.05, 0.22, 240.0, 90.0, 0.5, 0.4, 1.8],
			[0.12, 0.08, 700.0, 380.0, 0.2, 0.5, 2.0]
		]
	)
	_cache[&"break_flesh"] = _make(
		0.34, [[0.0, 0.3, 140.0, 48.0, 0.7, 0.55, 1.5], [0.06, 0.22, 420.0, 160.0, 0.25, 0.8, 1.8]]
	)
	_cache[&"heal"] = _make(0.4, [[0.0, 0.4, 70.0, 150.0, 0.4, 0.5, 0.9]])
	_cache[&"swell"] = _make(
		0.7, [[0.0, 0.7, 180.0, 460.0, 0.3, 0.1, 0.7], [0.0, 0.7, 90.0, 230.0, 0.3, 0.05, 0.7]]
	)
	_cache[&"burst"] = _make(
		0.55,
		[[0.0, 0.18, 300.0, 70.0, 0.7, 0.6, 1.6], [0.05, 0.5, 2600.0, 1500.0, 0.25, 0.95, 1.4]]
	)
	_cache[&"valve"] = _make(
		0.3, [[0.0, 0.3, 110.0, 52.0, 0.8, 0.2, 2.0], [0.0, 0.06, 600.0, 240.0, 0.25, 0.6, 1.6]]
	)
	_cache[&"heartbeat"] = _make(
		0.5, [[0.0, 0.2, 62.0, 38.0, 0.95, 0.04, 1.8], [0.22, 0.24, 52.0, 34.0, 0.7, 0.04, 1.8]]
	)
	_cache[&"strain"] = _make(
		0.5, [[0.0, 0.5, 330.0, 250.0, 0.3, 0.1, 1.2], [0.0, 0.4, 668.0, 498.0, 0.14, 0.05, 1.4]]
	)


static func _wav(raw: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var buffer: PackedFloat32Array = MineAmbience.limit(raw, PEAK)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(buffer.size() * 2)
	for frame: int in buffer.size():
		bytes.encode_s16(frame * 2, int(clampf(buffer[frame], -1.0, 1.0) * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		# The last frame that is played. One more reads past the buffer and crashes Android.
		stream.loop_end = buffer.size() - 1
	return stream
