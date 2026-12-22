class_name YardWeather
extends Node2D
## Rain, wind with leaves, mist and snow over the yard. It changes while the miner is below,
## eases in and out, and never reaches under the ground: a picture, no rule.

const ART: float = MinerPainter.ART
const DROPS: int = 130
const LEAVES: int = 22
const FLAKES: int = 110
const BANKS: int = 7
## Half of the width and the height above the ground that is covered, in art pixels.
const SPAN: Vector2 = Vector2(330.0, 230.0)
const EASE: float = 0.7
const LEAF: Array[Color] = [Color("c8743a"), Color("a8a04a"), Color("d99a4a")]

var clock: float = 0.0
var light: SkyHour = SkyHour.at(0.0)
var kind: YardPlan.Weather = YardPlan.Weather.CLEAR
## Where the camera looks, in art pixels from the mouth of the shaft.
var look: float = 0.0
## 0 to 1, how much of the weather there is.
var share: float = 0.0

var _next: YardPlan.Weather = YardPlan.Weather.CLEAR


## at_once: nobody sees the change, so it does not have to ease in.
func turn_to(weather: YardPlan.Weather, at_once: bool) -> void:
	_next = weather
	if at_once:
		kind = weather
		share = 0.0 if kind == YardPlan.Weather.CLEAR else 1.0


func advance(delta: float) -> void:
	if kind != _next:
		share = move_toward(share, 0.0, delta * EASE)
		if share <= 0.0:
			kind = _next
	elif kind != YardPlan.Weather.CLEAR:
		share = move_toward(share, 1.0, delta * EASE)


## How gray the weather makes the sky.
func overcast() -> float:
	match kind:
		YardPlan.Weather.RAIN:
			return share
		YardPlan.Weather.SNOW:
			return share * 0.7
		YardPlan.Weather.MIST:
			return share * 0.45
	return 0.0


func snow() -> float:
	return share if kind == YardPlan.Weather.SNOW else 0.0


func _draw() -> void:
	if share <= 0.0 or kind == YardPlan.Weather.CLEAR:
		return
	draw_set_transform(SurfaceView.MOUTH, 0.0, Vector2(ART, ART))
	var time: float = 3.0 if Juice.reduced_motion else clock
	match kind:
		YardPlan.Weather.RAIN:
			_rain(time)
		YardPlan.Weather.WIND:
			_leaves(time)
		YardPlan.Weather.MIST:
			_mist(time)
		YardPlan.Weather.SNOW:
			_snowfall(time)


## The same place for a number every time, spread over the picture and wrapped around it.
func _spot(number: int, moved: Vector2) -> Vector2:
	var x: float = fposmod(float(number) * 97.31 + moved.x - look, SPAN.x * 2.0) - SPAN.x + look
	var y: float = fposmod(float(number) * 61.7 + moved.y, SPAN.y) - SPAN.y
	return Vector2(roundf(x), roundf(y))


func _count(most: int) -> int:
	return int(float(most) * share * (0.4 if Juice.simple_effects else 1.0))


func _rain(time: float) -> void:
	var tone: Color = Color(Color(0.72, 0.80, 0.94) * light.yard.lightened(0.2), 0.42)
	for drop: int in _count(DROPS):
		var speed: float = 250.0 + float(drop % 5) * 26.0
		var at: Vector2 = _spot(drop, Vector2(-time * speed * 0.22, time * speed))
		draw_rect(Rect2(at, Vector2(1.0, 3.0)), tone)
		draw_rect(Rect2(at + Vector2(-1.0, 3.0), Vector2(1.0, 3.0)), tone)
	for drop: int in _count(DROPS / 4):
		# Splashes on the ground.
		var beat: float = time * 2.6 + float(drop) * 0.37
		var age: float = beat - floorf(beat)
		var x: float = _spot(drop * 7 + int(beat) * 13, Vector2.ZERO).x
		var up: float = roundf(sin(age * PI) * 3.0)
		var splash: Color = Color(tone, 0.6 * (1.0 - age))
		draw_rect(Rect2(x - 1.0 - age * 2.0, -4.0 - up, 1.0, 1.0), splash)
		draw_rect(Rect2(x + 1.0 + age * 2.0, -4.0 - up, 1.0, 1.0), splash)


func _leaves(time: float) -> void:
	for leaf: int in _count(LEAVES):
		var speed: float = 62.0 + float(leaf % 4) * 17.0
		var at: Vector2 = _spot(leaf, Vector2(time * speed, time * 11.0))
		at.y = at.y * 0.45 - 6.0 + roundf(sin(time * 2.4 + float(leaf)) * 5.0)
		var turn: bool = fposmod(time * 3.0 + float(leaf) * 0.3, 1.0) < 0.5
		var tone: Color = Color(LEAF[leaf % LEAF.size()] * light.yard, share)
		draw_rect(Rect2(at, Vector2(3.0, 1.0) if turn else Vector2(2.0, 2.0)), tone)


func _mist(time: float) -> void:
	for bank: int in BANKS:
		var drift: float = time * (3.0 + float(bank % 3) * 1.6)
		var at: Vector2 = _spot(bank * 13, Vector2(drift, 0.0))
		var high: float = 30.0 + float(bank % 3) * 16.0
		var tone: Color = Color(0.80, 0.86, 0.94) * light.hills.lerp(Color.WHITE, 0.4)
		var area: Rect2 = Rect2(at.x - 130.0, -high * 0.8, 260.0, high * 1.1)
		LampGlow.draw_wide(self, area, Color(tone, 0.46 * share))


func _snowfall(time: float) -> void:
	for flake: int in _count(FLAKES):
		var speed: float = 17.0 + float(flake % 5) * 5.0
		var sway: float = sin(time * 0.9 + float(flake)) * 7.0
		var at: Vector2 = _spot(flake, Vector2(sway - time * 6.0, time * speed))
		var side: float = 2.0 if flake % 4 == 0 else 1.0
		draw_rect(Rect2(at, Vector2(side, side)), Color(0.95, 0.97, 1.0, 0.86))
