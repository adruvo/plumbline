class_name MineSounds
extends RefCounted
## Every sound of the game, synthesized in code: layered gliding tones and noise with
## simple envelopes. Built once and cached.

const RATE: int = 22050
const AMBIENT_RATE: int = 11025
const AMBIENT_SECONDS: float = 6.0

static var _cache: Dictionary[StringName, AudioStreamWAV] = {}


## Name to stream for all game sounds. The first call takes a moment.
static func all() -> Dictionary[StringName, AudioStreamWAV]:
	if not _cache.is_empty():
		return _cache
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
	_cache[&"reel"] = _reel_loop()
	_cache[&"ambient"] = _ambient_loop()
	return _cache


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


## Cave air: low drone with slow beating, loops without a seam.
static func _ambient_loop() -> AudioStreamWAV:
	var frames: int = int(AMBIENT_SECONDS * float(AMBIENT_RATE))
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(frames)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var smooth: float = 0.0
	for frame: int in frames:
		var time: float = float(frame) / float(AMBIENT_RATE)
		var swell: float = 0.6 + 0.4 * sin(time * TAU / AMBIENT_SECONDS)
		var drone: float = sin(time * TAU * 55.0) * 0.3 + sin(time * TAU * 82.5) * 0.18 * swell
		drone += sin(time * TAU * 110.5) * 0.1 + sin(time * TAU * 165.0) * 0.05 * (1.0 - swell)
		smooth = lerpf(smooth, rng.randf_range(-1.0, 1.0), 0.04)
		buffer[frame] = drone * 0.6 + smooth * 0.35
	return _wav(buffer, AMBIENT_RATE, true)


static func _wav(buffer: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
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
