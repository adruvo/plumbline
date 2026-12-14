class_name SurfaceFront
extends Node2D
## What lies over the first row of rock: the grass, the hatch that opens for the miner and
## the cable between the wheel and the mouth of the shaft.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const OPEN_SPEED: float = 5.0

var sim: MineSim
var clock: float = 0.0
var look: Vector2 = Vector2.ZERO
## Where the miner is, in tiles.
var miner: Vector2 = Vector2.ZERO
## True while the heart comes up: the hatch waits for it, and closes under it.
var heart_row: float = INF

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
	if look.y > 260.0:
		return
	var art: SurfaceArt = SurfaceArt.shared()
	for x: int in range(-MineView.MARGIN_TILES, MineWorld.WIDTH + MineView.MARGIN_TILES):
		if not sim.world.is_solid(x, 0):
			continue
		var part: Rect2 = Rect2(float(posmod(x * 5, 4)) * 28.0, 0.0, 28.0, 14.0)
		var at: Rect2 = Rect2(Vector2(float(x) * CELL, -6.0 * ART), part.size * ART)
		draw_texture_rect_region(art.turf, at, part)
	_draw_hatch(art)
	if heart_row != INF:
		_watcher.clock = clock
		_watcher.paint(self, SurfaceView.MOUTH + Vector2(-50.0, -13.0) * ART)


func _draw_hatch(art: SurfaceArt) -> void:
	# Turned in steps, so it stays a thing of pixels.
	var angle: float = roundf(_open * 4.0) / 4.0 * PI * 0.5
	for side: float in [-1.0, 1.0]:
		var hinge: Vector2 = SurfaceView.MOUTH + Vector2(side * CELL * 0.5, 0.0)
		draw_set_transform(hinge, angle * -side, Vector2(ART * -side, ART))
		draw_texture(art.hatch, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
