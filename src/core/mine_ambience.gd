class_name MineAmbience
extends RefCounted
## The air of every layer, synthesized in code: loops without a seam and without a melody.
## The yard above them has the birds of the day, the crickets of the night and the rain.
## Every layer has a bed (a tone or a breath of noise) and things that happen in it: wood
## that creaks, drops that fall, rock that cracks, iron that rings, flesh that gurgles.

const RATE: int = 11025
const SECONDS: float = 8.0
## Loudest sample a loop may have: five of them fade into one another.
const PEAK: float = 0.9

var _buffer: PackedFloat32Array = PackedFloat32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Samples of a loop by the name of its sound.
static func build(sound: StringName) -> PackedFloat32Array:
	var made: MineAmbience = MineAmbience.new()
	made._buffer.resize(int(SECONDS * float(RATE)))
	match sound:
		&"ambient":
			made._topsoil()
		&"ambient_shale":
			made._shale()
		&"ambient_kiln":
			made._kiln()
		&"ambient_vault":
			made._vault()
		&"yard_day":
			made._birds()
		&"yard_night":
			made._crickets()
		&"yard_rain":
			made._rain()
		_:
			made._living()
	return limit(made._buffer, PEAK)


## Turns a sound down as a whole when its loudest sample is above peak. Never clips.
static func limit(buffer: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var loudest: float = 0.0
	for value: float in buffer:
		loudest = maxf(loudest, absf(value))
	if loudest <= peak:
		return buffer
	var share: float = peak / loudest
	for at: int in buffer.size():
		buffer[at] *= share
	return buffer


## A steady tone. The frequency is rounded so that the loop holds whole waves; swells is how
## often it comes and goes in one loop.
func _tone(freq: float, volume: float, swells: int = 0, shift: float = 0.0) -> void:
	var whole: float = roundf(freq * SECONDS) / SECONDS
	for frame: int in _buffer.size():
		var time: float = float(frame) / float(RATE)
		var swell: float = 1.0
		if swells > 0:
			swell = 0.5 + 0.5 * sin(time * TAU * float(swells) / SECONDS + shift)
		_buffer[frame] += sin(time * TAU * whole) * volume * swell


## Moving air: noise without its high end. soft is how dull it is, 0.01 a rumble, 0.2 a hiss.
func _wind(volume: float, soft: float, swells: int, shift: float, noise_seed: int) -> void:
	_rng.seed = noise_seed
	var count: int = _buffer.size()
	var overlap: int = int(0.4 * float(RATE))
	var noise: PackedFloat32Array = PackedFloat32Array()
	noise.resize(count + overlap)
	var smooth: float = 0.0
	for frame: int in noise.size():
		smooth = lerpf(smooth, _rng.randf_range(-1.0, 1.0), soft)
		noise[frame] = smooth
	for frame: int in count:
		var value: float = noise[frame]
		if frame < overlap:
			# The end runs on into the start, so the loop has no seam.
			var share: float = float(frame) / float(overlap)
			value = value * sqrt(share) + noise[count + frame] * sqrt(1.0 - share)
		var swell: float = sin(float(frame) / float(count) * TAU * float(swells) + shift)
		_buffer[frame] += value * volume * pow(0.5 + 0.5 * swell, 1.5)


## One short sound somewhere in the loop: a gliding tone with noise in it that dies away.
func _event(
	at: float, seconds: float, from: float, to: float, volume: float, noise: float, fall: float
) -> void:
	var first: int = int(at * float(RATE))
	var frames: int = int(seconds * float(RATE))
	var phase: float = 0.0
	for frame: int in frames:
		var share: float = float(frame) / float(frames)
		phase += TAU * lerpf(from, to, share) / float(RATE)
		var shape: float = minf(float(frame) / 30.0, 1.0) * pow(1.0 - share, fall)
		var wave: float = sin(phase) * (1.0 - noise) + _rng.randf_range(-1.0, 1.0) * noise
		_buffer[(first + frame) % _buffer.size()] += wave * shape * volume


## Draught in the shaft, the headframe working in the wind, crumbs of soil.
func _topsoil() -> void:
	_wind(1.5, 0.03, 2, 0.0, 3)
	_wind(0.5, 0.16, 3, 2.1, 4)
	_tone(55.0, 0.16, 1)
	_tone(82.5, 0.07, 2, 1.0)
	for creak: Vector2 in [Vector2(1.3, 190.0), Vector2(5.6, 165.0)]:
		for grain: int in 9:
			# Wood slips in small steps that come faster and faster.
			var at: float = creak.x + pow(float(grain) / 9.0, 0.7) * 0.5
			_event(at, 0.06, creak.y + float(grain) * 7.0, creak.y, 0.13, 0.25, 1.6)
	for crumb: int in 12:
		_event(_rng.randf() * SECONDS, 0.03, 900.0, 300.0, _rng.randf_range(0.03, 0.09), 0.8, 2.0)


## Water in slate: drops with an echo, a trickle behind the wall, a thin whistle.
func _shale() -> void:
	_tone(73.5, 0.16, 1, 1.2)
	_tone(110.0, 0.08, 2)
	_wind(0.16, 0.45, 2, 0.6, 8)
	_tone(587.0, 0.012, 1, 2.4)
	_rng.seed = 12
	for drop: Vector2 in [
		Vector2(0.35, 1180.0),
		Vector2(1.5, 1570.0),
		Vector2(1.72, 1320.0),
		Vector2(3.1, 990.0),
		Vector2(4.4, 1760.0),
		Vector2(5.05, 1250.0),
		Vector2(6.6, 1410.0)
	]:
		for echo: int in 4:
			var loud: float = 0.3 * pow(0.42, float(echo))
			_event(drop.x + float(echo) * 0.21, 0.12, drop.y, drop.y * 1.28, loud, 0.0, 3.4)
	for bubble: int in 22:
		var pitch: float = _rng.randf_range(380.0, 760.0)
		_event(2.2 + _rng.randf() * 1.6, 0.05, pitch, pitch * 1.5, 0.045, 0.05, 1.6)


## Fire behind the rock: a rumble that breathes, crackling, and gas that catches.
func _kiln() -> void:
	_wind(3.2, 0.018, 2, 0.0, 17)
	_tone(41.0, 0.28, 2)
	_tone(61.5, 0.1, 1)
	for crackle: int in 70:
		var loud: float = pow(_rng.randf(), 2.0) * 0.3 + 0.04
		_event(_rng.randf() * SECONDS, _rng.randf_range(0.004, 0.02), 1800.0, 700.0, loud, 0.9, 1.0)
	for puff: Vector2 in [Vector2(2.4, 0.4), Vector2(6.3, 0.3)]:
		_event(puff.x, 1.1, 74.0, 34.0, puff.y, 0.28, 1.8)
		_event(puff.x + 0.04, 0.5, 600.0, 200.0, puff.y * 0.3, 0.9, 1.6)
	for tick: int in 5:
		# Hot rock that lets go of its heat.
		_event(3.6 + float(tick) * 0.19, 0.05, 1260.0, 1190.0, 0.07, 0.1, 2.4)


## Two coils that beat against each other, plates that ring, a relay that drops.
func _vault() -> void:
	_tone(60.0, 0.22)
	_tone(60.5, 0.2)
	_tone(120.0, 0.07, 2)
	_tone(181.0, 0.035, 3, 1.0)
	_wind(0.22, 0.3, 1, 3.0, 21)
	for ping: Vector3 in [
		Vector3(0.9, 412.0, 0.1), Vector3(3.4, 538.0, 0.07), Vector3(6.1, 347.0, 0.1)
	]:
		# Plates are not strings: their overtones do not fit.
		for part: Vector2 in [Vector2(1.0, 1.0), Vector2(2.76, 0.5), Vector2(5.4, 0.22)]:
			var freq: float = ping.y * part.x
			_event(ping.x, 2.4 / part.x + 0.5, freq, freq, ping.z * part.y, 0.0, 2.2)
	for relay: float in [2.2, 2.31, 5.2, 7.35]:
		_event(relay, 0.02, 2100.0, 800.0, 0.16, 0.5, 1.4)
		_event(relay + 0.015, 0.05, 260.0, 190.0, 0.1, 0.1, 2.0)


## Something very large that breathes, and what goes down inside it.
func _living() -> void:
	_wind(1.7, 0.06, 2, 0.0, 29)
	_wind(0.7, 0.22, 2, 2.6, 30)
	_tone(49.0, 0.22, 2, 0.4)
	_tone(73.5, 0.08, 1)
	for gurgle: Vector2 in [Vector2(1.9, 95.0), Vector2(4.7, 120.0), Vector2(6.9, 80.0)]:
		for gulp: int in 6:
			var pitch: float = gurgle.y * _rng.randf_range(0.9, 1.7)
			_event(
				gurgle.x + float(gulp) * _rng.randf_range(0.07, 0.12),
				0.13,
				pitch,
				pitch * 1.9,
				0.17,
				0.06,
				1.3
			)
	_event(3.3, 1.5, 138.0, 104.0, 0.09, 0.12, 0.8)


## Birds in the pines and a breath of wind: two notes that answer each other, short runs that
## never come twice the same way.
func _birds() -> void:
	_wind(0.5, 0.08, 2, 0.4, 41)
	for call: Vector3 in [Vector3(0.6, 3300.0, 0.16), Vector3(4.9, 3050.0, 0.1)]:
		for note: int in 6:
			var pitch: float = call.y if note % 2 == 0 else call.y * 0.79
			_event(call.x + float(note) * 0.17, 0.11, pitch, pitch * 0.97, call.z, 0.02, 1.2)
	for run: Vector2 in [Vector2(2.3, 0.09), Vector2(3.6, 0.05), Vector2(6.7, 0.08)]:
		var at: float = run.x
		for note: int in 9:
			var from: float = _rng.randf_range(2300.0, 4100.0)
			var long: float = _rng.randf_range(0.04, 0.09)
			_event(at, long, from, from * _rng.randf_range(0.75, 1.3), run.y, 0.02, 1.1)
			at += long + _rng.randf_range(0.01, 0.05)


## Two crickets that are not quite together, and an owl far away.
func _crickets() -> void:
	_wind(0.35, 0.05, 1, 1.7, 47)
	for cricket: Vector4 in [Vector4(0.1, 4150.0, 0.5, 0.085), Vector4(0.3, 3820.0, 0.8, 0.05)]:
		for chirp: int in int(SECONDS / cricket.z):
			for pulse: int in 3:
				var at: float = cricket.x + float(chirp) * cricket.z + float(pulse) * 0.034
				_event(at, 0.024, cricket.y, cricket.y * 1.01, cricket.w, 0.0, 0.9)
	for hoot: Vector2 in [Vector2(5.0, 0.2), Vector2(5.55, 0.12), Vector2(5.75, 0.36)]:
		_event(hoot.x, hoot.y, 392.0, 366.0, 0.07, 0.03, 0.7)


## Rain on the roof and on the ground, and a gutter that drips.
func _rain() -> void:
	_wind(0.42, 0.6, 1, 0.0, 53)
	_wind(0.5, 0.25, 2, 2.0, 54)
	_wind(1.2, 0.03, 1, 1.0, 55)
	for drop: int in 90:
		var pitch: float = _rng.randf_range(900.0, 2400.0)
		var loud: float = _rng.randf_range(0.03, 0.1)
		_event(_rng.randf() * SECONDS, 0.02, pitch, pitch * 0.6, loud, 0.5, 2.0)
	for drip: int in 9:
		_event(0.4 + float(drip) * 0.86, 0.07, 1050.0, 1400.0, 0.1, 0.0, 2.6)
