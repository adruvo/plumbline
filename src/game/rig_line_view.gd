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
const KERF: float = 8.0
## The picture of the rock begins this far inside its tile.
const EDGE: float = 4.0
const CUT: Color = Color("f4e2bd")

var sim: MineSim
var line: FixedLine

var _rest: ShaderMaterial
var _own: ShaderMaterial
var _mesh: ArrayMesh
var _swing: float = 0.0
## The jerk of the last bite, dying down.
var _jerk: float = 0.0
var _heat: float = 0.0
var _wear: float = 0.0
## Bends that are cut into the rock: where the rock begins, how deep, which way.
var _kerfs: Array[PackedVector2Array] = []
var _sack: RigSackView = RigSackView.new()


func _init(light: Texture2D = null) -> void:
	_rest = RigLineMesh.look(light)
	material = _rest


func _ready() -> void:
	add_child(_sack)


## busy: something runs on it.
func advance(clock: float, delta: float, busy: bool) -> void:
	_sack.advance(clock, delta)
	var before: float = _swing + _jerk
	_swing = move_toward(_swing, 1.0 if busy else 0.0, delta / SWING_SECONDS)
	_jerk = move_toward(_jerk, 0.0, delta * 2.2)
	if _swing + _jerk != before or absf(line.heat - _heat) > STEP:
		_heat = line.heat if absf(line.heat - _heat) > STEP else _heat
		_stir()
	if absf(line.wear - _wear) > STEP:
		lay()


## Lines at rest share one material, so that they are drawn in one go.
func _stir() -> void:
	if _swing + _jerk + _heat <= 0.0:
		material = _rest
		return
	if _own == null:
		_own = _rest.duplicate()
	material = _own
	var still: float = 0.3 if Juice.reduced_motion else 1.0
	_own.set_shader_parameter("swing", (_swing + _jerk * 1.6) * still)
	_own.set_shader_parameter("heat", _heat)


## The weight on it bit into this rock.
func bite(tile: Vector2i) -> void:
	for at: int in line.points:
		if line.rope.corner_tile(at) == tile:
			_jerk = 1.0
			_sack.dip()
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
	_sack.sim = sim
	_sack.line = line
	_sack.lay()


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
		var rim: Vector2 = corners[at] + way * EDGE
		var bottom: Vector2 = rim + way * KERF * gone
		_kerfs.append(PackedVector2Array([rim, bottom, way.orthogonal()]))
		corners[at] = bottom
	return corners


func _draw() -> void:
	for kerf: PackedVector2Array in _kerfs:
		# A dark notch that opens at the corner of the rock, with the fresh cut bright around it.
		var deep: Vector2 = kerf[1] - kerf[0]
		var wide: float = minf(deep.length() + 1.0, 5.0)
		var way: Vector2 = deep.normalized()
		var side: Vector2 = kerf[2]
		var floor_at: Vector2 = kerf[1] + way * 2.6
		var notch: PackedVector2Array = [
			kerf[0],
			kerf[0] + (way + side) * wide,
			floor_at + side * (wide - 0.8),
			floor_at - side * (wide - 0.8),
			kerf[0] + (way - side) * wide
		]
		draw_colored_polygon(notch, COAT)
		draw_polyline(notch.slice(1), CUT, 1.0)
	if _mesh != null and _mesh.get_surface_count() > 0:
		draw_mesh(_mesh, null)
