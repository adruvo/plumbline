class_name ScreenShake
extends RefCounted
## The one way the picture may move by itself: a single soft swing that dies down, for the few
## blows of a descent that deserve it. Never noise, never two on top of each other, and a long
## rest after each, however often a view asks. Everything else in the mine is felt through what
## is hit: dust, chips and the body of the miner.

## Farthest the picture goes, in pixels at 1080p.
const REACH: float = 5.0
const SECONDS: float = 0.45
## From the start of one swing to the next that is let through.
const REST: float = 20.0
## The largest value of the curve in update(), so that REACH is what is seen.
const PEAK: float = 0.61003

## The screen shake of the settings: 0 none at all, 1 full.
var strength: float = 1.0

var _way: Vector2 = Vector2.ZERO
var _age: float = INF


## Asks for a swing that starts in this direction. False when there is none: switched off,
## reduced motion, or the last one is not long enough ago.
func swing(way: Vector2) -> bool:
	if strength <= 0.0 or Juice.reduced_motion or _age < REST or way.is_zero_approx():
		return false
	_way = way.normalized()
	_age = 0.0
	return true


func is_active() -> bool:
	return _age < SECONDS and strength > 0.0 and not Juice.reduced_motion


## Moves on and returns the offset for this frame: out, back a little past the middle, still.
func update(delta: float) -> Vector2:
	_age += delta
	if not is_active():
		return Vector2.ZERO
	var share: float = _age / SECONDS
	var left: float = 1.0 - share
	var curve: float = sin(share * TAU) * left * left / PEAK
	return _way * curve * REACH * minf(strength, 1.0)


func stop() -> void:
	_age = maxf(_age, SECONDS)
