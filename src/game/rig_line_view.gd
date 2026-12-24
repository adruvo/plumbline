class_name RigLineView
extends Node2D
## One fixed line: the cable of the miner in a duller, tarred coat with whippings of white twine, so
## that it is never taken for the live cable. It swings while somebody or a bag runs on it.

const CELL: float = 16.0
## Pixels between two points the painter gets, and between two whippings.
const GAP: float = 6.0
const WHIPPING: float = 30.0
const SWING_SECONDS: float = 0.5
const COAT: Color = Color("0b0a10")
const TAR: Color = Color("4a4550")
const TWINE: Color = Color("f2e8cf")
const HOT: Color = Color("ff7a3a")

var sim: MineSim
var line: FixedLine

var _run: PackedVector2Array = PackedVector2Array()
var _swing: float = 0.0
var _clock: float = 0.0
var _hitch: RigHitchView = RigHitchView.new()


func _ready() -> void:
	add_child(_hitch)


## busy: something runs on it. looks: it is its turn to look how much light falls on it.
## climbs: it is a bag.
func advance(clock: float, delta: float, busy: bool, climbs: bool, looks: bool) -> void:
	_clock = clock
	_hitch.advance(clock, delta, climbs)
	var before: float = _swing
	_swing = move_toward(_swing, 1.0 if busy else 0.0, delta / SWING_SECONDS)
	if looks or _swing > 0.0 or before > 0.0:
		queue_redraw()


## Finds its points again after it was tied or pulled straight.
func lay() -> void:
	var corners: PackedVector2Array = line.rope.polyline()
	var run: PackedVector2Array = PackedVector2Array()
	for at: int in corners.size() - 1:
		var from: Vector2 = corners[at] * CELL
		if at == 0 and line.parent == null and line.root == MineSim.ANCHOR and not line.old:
			from = SurfaceView.MOUTH + Vector2(0.0, SurfaceView.HUB.y * MinerPainter.ART)
		var to: Vector2 = corners[at + 1] * CELL
		var steps: int = maxi(int(from.distance_to(to) / GAP), 1)
		for step: int in range(0 if at == 0 else 1, steps + 1):
			run.append(from.lerp(to, float(step) / float(steps)))
	_run = run
	queue_redraw()
	_hitch.sim = sim
	_hitch.line = line
	_hitch.lay()


func _draw() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var base: Color = MineActors.cable_color(sim.cable).lerp(TAR, 0.72 if line.old else 0.48)
	base = base.lerp(HOT, line.heat * 0.7)
	var sway: float = _swing * (0.3 if Juice.reduced_motion else 1.0)
	for at: int in _run.size():
		var point: Vector2 = _run[at]
		if sway > 0.0 and at > 0 and at < _run.size() - 1:
			var side: Vector2 = (_run[at + 1] - _run[at - 1]).orthogonal().normalized()
			point += side * sin(_clock * 24.0 + float(at) * 0.9) * 0.9 * sway
		points.append(point)
		colors.append(base.darkened(0.45 * (1.0 - _lit(point))))
	if points.size() < 2:
		return
	draw_polyline(points, COAT, 4.4, true)
	RopePainter.paint(self, sim.cable, points, colors, maxf(line.wear, 0.0))
	var every: int = int(WHIPPING / GAP)
	var twine: PackedVector2Array = PackedVector2Array()
	var tones: PackedColorArray = PackedColorArray()
	for at: int in range(every / 2, points.size() - 1, every):
		var along: Vector2 = (points[at + 1] - points[at]).normalized()
		var across: Vector2 = along.orthogonal() * 2.1
		for turn: float in [-1.2, 1.2]:
			twine.append(points[at] + along * turn - across)
			twine.append(points[at] + along * turn + across)
			tones.append(TWINE.darkened(0.55 * (1.0 - _lit(points[at]))))
	if not tones.is_empty():
		draw_multiline_colors(twine, tones, 1.0)
	if line.heat > 0.3:
		draw_polyline(points, Color(HOT, 0.22 * line.heat), 8.0, true)


func _lit(point: Vector2) -> float:
	var row: int = floori(point.y / CELL)
	if row < 1:
		return 1.0
	return float(sim.light.light_at(floori(point.x / CELL), row)) / 255.0
