class_name RigLineView
extends Node2D
## One fixed line: the cable of the miner in a duller, tarred coat with whippings of white twine, so
## that it is never taken for the live cable. It swings while somebody or a bag runs on it, and
## jerks with every bite of a weight. Where it saws, it sinks into a kerf in the rock.

const CELL: float = 16.0
## Pixels between two points of the picture, and between two whippings.
const GAP: float = 6.0
const WHIPPING: float = 30.0
const SWING_SECONDS: float = 0.5
const COAT: Color = Color("0b0a10")
const TAR: Color = Color("4a4550")
const TWINE: Color = Color("f2e8cf")
const HOT: Color = Color("ff7a3a")
## Steps of heat and wear that are worth a new picture.
const STEP: float = 0.04
## How deep a kerf gets before the rock goes, in pixels, and the fresh cut in it.
const KERF: float = 7.5
const CUT: Color = Color("f4e2bd")

var sim: MineSim
var line: FixedLine

var _look: ShaderMaterial
var _mesh: ArrayMesh
var _swing: float = 0.0
## The jerk of the last bite, dying down.
var _jerk: float = 0.0
var _heat: float = 0.0
var _wear: float = 0.0
## Bends that are cut into the rock: where the rock begins, how deep, which way.
var _kerfs: Array[PackedVector2Array] = []
var _hitch: RigHitchView = RigHitchView.new()


func _init(light: Texture2D = null) -> void:
	_look = RigLineMesh.look(light)
	material = _look


func _ready() -> void:
	add_child(_hitch)


## busy: something runs on it. climbs: it is a bag.
func advance(clock: float, delta: float, busy: bool, climbs: bool) -> void:
	_hitch.advance(clock, delta, climbs)
	var before: float = _swing + _jerk
	_swing = move_toward(_swing, 1.0 if busy else 0.0, delta / SWING_SECONDS)
	_jerk = move_toward(_jerk, 0.0, delta * 2.2)
	if _swing + _jerk != before:
		var still: float = 0.3 if Juice.reduced_motion else 1.0
		_look.set_shader_parameter("swing", (_swing + _jerk * 1.6) * still)
	if absf(line.heat - _heat) > STEP:
		_heat = line.heat
		_look.set_shader_parameter("heat", _heat)
	if absf(line.wear - _wear) > STEP:
		lay()


## The weight on it bit into this rock.
func bite(tile: Vector2i) -> void:
	for at: int in line.points:
		if line.rope.corner_tile(at) == tile:
			_jerk = 1.0
			_hitch.dip()
			lay()
			return


## Finds its points again after it was tied, pulled straight or sank into the rock.
func lay() -> void:
	_wear = line.wear
	var corners: PackedVector2Array = _corners()
	var run: PackedVector2Array = PackedVector2Array()
	for at: int in corners.size() - 1:
		var from: Vector2 = corners[at]
		var to: Vector2 = corners[at + 1]
		var steps: int = maxi(int(from.distance_to(to) / GAP), 1)
		for step: int in range(0 if at == 0 else 1, steps + 1):
			run.append(from.lerp(to, float(step) / float(steps)))
	var color: Color = MineActors.cable_color(sim.cable).lerp(TAR, 0.72 if line.old else 0.48)
	_mesh = RigLineMesh.build(sim.cable, run, color, line.wear, int(WHIPPING / GAP))
	queue_redraw()
	_hitch.sim = sim
	_hitch.line = line
	_hitch.lay()


## The corners in pixels. One that has eaten into the rock lies deeper.
func _corners() -> PackedVector2Array:
	_kerfs.clear()
	var corners: PackedVector2Array = line.rope.polyline()
	for at: int in corners.size():
		corners[at] *= CELL
	if line.parent == null and line.root == MineSim.ANCHOR and not line.old:
		corners[0] = SurfaceView.MOUTH + Vector2(0.0, SurfaceView.HUB.y * MinerPainter.ART)
	for at: int in line.points:
		var tile: Vector2i = line.rope.corner_tile(at)
		if tile.x < 0:
			continue
		var gone: float = 1.0 - sim.tile_health(tile.x, tile.y)
		if gone <= 0.0:
			continue
		var way: Vector2 = (RigView.middle(tile) - corners[at]).normalized()
		var bottom: Vector2 = corners[at] + way * KERF * gone
		_kerfs.append(PackedVector2Array([corners[at], bottom, way.orthogonal()]))
		corners[at] = bottom
	return corners


func _draw() -> void:
	for kerf: PackedVector2Array in _kerfs:
		# A dark notch, open towards the line, with a bright fresh cut along its bottom.
		var side: Vector2 = kerf[2]
		var way: Vector2 = side.orthogonal()
		var mouth: Vector2 = kerf[0] + way * 2.0
		if mouth.distance_to(kerf[1]) < kerf[0].distance_to(kerf[1]):
			mouth = kerf[0] - way * 2.0
		var notch: PackedVector2Array = [
			mouth + side * 4.6, mouth - side * 4.6, kerf[1] - side * 2.4, kerf[1] + side * 2.4
		]
		draw_colored_polygon(notch, COAT)
		draw_line(notch[1], notch[2], CUT, 0.9)
		draw_line(notch[2], notch[3], CUT, 0.9)
		draw_line(notch[3], notch[0], CUT, 0.9)
	if _mesh != null and _mesh.get_surface_count() > 0:
		draw_mesh(_mesh, null)
