class_name SurfaceFront
extends Node2D
## What lies over the first row of rock: the grass, the hatch that opens for the miner and
## the cable between the wheel and the mouth of the shaft.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const OPEN_SPEED: float = 5.0
## Flowers that grow around the shaft when the heart has come up, and how far, in art pixels.
const FLOWERS: int = 150
## The flowers that stay leave this much ground free around the miner and the winch.
const CLEARING: float = 44.0
const MEADOW: float = 330.0
const PETALS: int = 44
const HEADS: Array[Color] = [
	Color("ff5a5f"), Color("ff9a8a"), Color("ffd76a"), Color("fff3e0"), Color("e07ad0")
]
const STEM: Color = Color("4f8a3c")

var sim: MineSim
var clock: float = 0.0
var look: Vector2 = Vector2.ZERO
## Where the miner is, in tiles.
var miner: Vector2 = Vector2.ZERO
## True while the heart comes up: the hatch waits for it, and closes under it.
var heart_row: float = INF
## 0 before the heart is up .. 1 with the whole yard in flower.
var bloom: float = 0.0
## Flowers that stay: the mines whose heart is up made the ground good again.
var meadow: float = 0.0
var light: SkyHour = SkyHour.at(0.0)
var snow: float = 0.0

## He stands by while the heart comes up.
var _watcher: MinerPainter = MinerPainter.new()
var _open: float = 0.0
var _last_clock: float = 0.0


func _draw() -> void:
	var delta: float = clampf(clock - _last_clock, 0.0, 0.1)
	_last_clock = clock
	if sim == null:
		return
	var wanted: float = 1.0 if miner.y > -0.45 else 0.0
	if heart_row != INF:
		wanted = 1.0 if heart_row > -1.2 else 0.0
	_open = wanted if Juice.reduced_motion else move_toward(_open, wanted, delta * OPEN_SPEED)
	if look.y > SurfaceView.UNSEEN:
		return
	var art: SurfaceArt = SurfaceArt.shared()
	for x: int in range(-MineView.MARGIN_TILES, MineWorld.WIDTH + MineView.MARGIN_TILES):
		if not sim.world.is_solid(x, 0):
			continue
		var part: Rect2 = Rect2(float(posmod(x * 5, 4)) * 28.0, 0.0, 28.0, 14.0)
		var at: Rect2 = Rect2(Vector2(float(x) * CELL, -6.0 * ART), part.size * ART)
		draw_texture_rect_region(art.turf, at, part, light.yard)
		if snow > 0.0:
			var deep: float = roundf(snow * 3.0) * ART
			var white: Color = Color(Color("e9f0fb") * light.yard, snow)
			draw_rect(Rect2(float(x) * CELL, -deep, CELL, deep + ART), white)
	_draw_hatch(art)
	if maxf(bloom, meadow) > 0.0:
		_draw_flowers()
	if heart_row != INF:
		_watcher.clock = clock
		_watcher.paint(self, SurfaceView.MOUTH + Vector2(-50.0, -13.0) * ART)


func _draw_hatch(art: SurfaceArt) -> void:
	# Turned in steps, so it stays a thing of pixels.
	var angle: float = roundf(_open * 4.0) / 4.0 * PI * 0.5
	for side: float in [-1.0, 1.0]:
		var hinge: Vector2 = SurfaceView.MOUTH + Vector2(side * CELL * 0.5, 0.0)
		draw_set_transform(hinge, angle * -side, Vector2(ART * -side, ART))
		draw_texture(art.hatch, Vector2.ZERO, light.yard)
	draw_set_transform(Vector2.ZERO)


## The nearer to the shaft, the earlier a flower opens. Petals rise from the open ones.
func _draw_flowers() -> void:
	draw_set_transform(SurfaceView.MOUTH, 0.0, Vector2(ART, ART))
	for number: int in FLOWERS:
		# A few low ones stay for good, the tall ones are only for the morning of the heart.
		var spin: int = absi(number * 7919 + 13) % 1000
		var stays: bool = spin % 11 < 3
		var grows: float = maxf(bloom, meadow * (1.0 - snow)) if stays else bloom
		var side: float = 1.0 if number % 2 == 0 else -1.0
		var away: float = 16.0 + MEADOW * float(number) / float(FLOWERS) + float(spin % 5) - 2.0
		if bloom <= 0.0 and away < CLEARING:
			continue
		var grown: float = clampf((grows * 1.25 - away / MEADOW) * 5.0, 0.0, 1.0)
		if grown <= 0.0:
			continue
		var most: float = 5.0 + float(spin % 11)
		if stays:
			most = lerpf(2.0 + float(spin % 4), most, bloom)
		var tall: float = roundf(most * grown)
		var sway: float = 0.0 if Juice.reduced_motion else roundf(sin(clock * 1.6 + away * 0.05))
		var foot: Vector2 = Vector2(roundf(side * away), -3.0)
		draw_rect(Rect2(foot - Vector2(0.0, tall), Vector2(1.0, tall)), STEM * light.yard)
		if grown > 0.35:
			var leaf: float = -2.0 if spin % 2 == 0 else 1.0
			draw_rect(
				Rect2(foot + Vector2(leaf, -3.0), Vector2(2.0, 1.0)),
				STEM.lightened(0.2) * light.yard
			)
		var head: Vector2 = foot + Vector2(sway if grown > 0.9 else 0.0, -tall)
		var tone: Color = Color(HEADS[spin % HEADS.size()] * light.yard, 1.0)
		tone = tone.darkened(0.3 * (1.0 - bloom))
		if grown < 0.6:
			draw_rect(Rect2(head + Vector2(-1.0, -2.0), Vector2(2.0, 2.0)), tone.darkened(0.2))
			continue
		# Four petals with a dark rim round a yellow eye.
		var rim: Color = tone.darkened(0.55)
		draw_rect(Rect2(head + Vector2(-3.0, -4.0), Vector2(7.0, 3.0)), rim)
		draw_rect(Rect2(head + Vector2(-1.0, -6.0), Vector2(3.0, 7.0)), rim)
		draw_rect(Rect2(head + Vector2(-2.0, -3.0), Vector2(5.0, 1.0)), tone)
		draw_rect(Rect2(head + Vector2(0.0, -5.0), Vector2(1.0, 5.0)), tone)
		draw_rect(Rect2(head + Vector2(-1.0, -4.0), Vector2(3.0, 3.0)), tone)
		draw_rect(Rect2(head + Vector2(0.0, -3.0), Vector2(1.0, 1.0)), Color("fff0a0"))
	if bloom > 0.0 and not Juice.reduced_motion and not Juice.simple_effects:
		for petal: int in PETALS:
			var age: float = fposmod(clock * 0.11 + float(petal) * 0.618, 1.0)
			var from: float = (float(petal) / float(PETALS) - 0.5) * 2.0 * MEADOW * bloom
			var spot: Vector2 = Vector2(
				from + sin(age * 9.0 + float(petal)) * 8.0, -8.0 - age * 90.0
			)
			var pale: Color = Color(HEADS[petal % 2], sin(age * PI) * bloom)
			draw_rect(Rect2(spot.round(), Vector2(3.0, 2.0)), pale)
	draw_set_transform(Vector2.ZERO)
