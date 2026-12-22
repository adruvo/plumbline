class_name MineMotes
extends Node2D
## What floats in the air of the tunnels: dust that the lamp catches near the surface, embers
## that rise in the hot layers, sparks that drift along the field in the Vault, spores in the
## living rock. Two depths: near motes go with the rock, far ones move slower, smaller and
## dimmer. Only drawn over open cells. Fixed buffers, nothing allocated while it runs.

const COUNT: int = 72
## Share of the motes that lie deeper, and how much slower those move with the camera.
const FAR_SHARE: float = 0.45
const FAR_DEPTH: float = 0.18
## World units per art pixel.
const ART: float = 16.0 / 28.0
## Per layer (MineChunk.back_of): color, drift in world units a second, size in art pixels.
const STYLES: Array[Dictionary] = [
	{"color": Color(1.0, 0.86, 0.62, 0.55), "drift": Vector2(1.5, 2.5), "size": 1.0, "lit": true},
	{"color": Color(0.78, 0.92, 0.9, 0.5), "drift": Vector2(-1.0, 3.0), "size": 1.0, "lit": true},
	{"color": Color(1.0, 0.62, 0.25, 0.85), "drift": Vector2(0.8, -7.0), "size": 1.0, "lit": false},
	{"color": Color(1.0, 0.55, 0.2, 0.9), "drift": Vector2(1.2, -10.0), "size": 1.0, "lit": false},
	{"color": Color(0.62, 0.7, 1.0, 0.85), "drift": Vector2(6.0, 0.0), "size": 1.0, "lit": false},
	{"color": Color(1.0, 0.62, 0.7, 0.6), "drift": Vector2(0.5, -1.5), "size": 2.0, "lit": true},
]

var sim: MineSim
## Where the headlamp points.
var look: Vector2 = Vector2.DOWN

var _spot: PackedVector2Array = PackedVector2Array()
var _phase: PackedFloat32Array = PackedFloat32Array()
var _speed: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0
var _camera: Vector2 = Vector2.ZERO
var _size: Vector2 = Vector2.ZERO
var _lamp: Vector2 = Vector2.ZERO
var _reach: float = 64.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 2718
	_spot.resize(COUNT)
	_phase.resize(COUNT)
	_speed.resize(COUNT)
	for index: int in COUNT:
		_spot[index] = Vector2(_rng.randf(), _rng.randf())
		_phase[index] = _rng.randf() * TAU
		_speed[index] = _rng.randf_range(0.6, 1.4)


## Is mote index one of the far ones.
static func is_far(index: int) -> bool:
	return float(index) < float(COUNT) * FAR_SHARE


## Moves the motes on. camera and lamp in world units, size: the world on screen.
func advance(delta: float, camera: Vector2, size: Vector2, lamp: Vector2, reach: float) -> void:
	_clock += delta
	_camera = camera
	_size = size
	_lamp = lamp
	_reach = maxf(reach, 16.0)
	if sim == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var style: Dictionary = style_at(camera.y)
	var drift: Vector2 = style["drift"]
	var calm: float = 0.4 if Juice.reduced_motion else 1.0
	for index: int in range(0, COUNT, 3 if Juice.simple_effects else 1):
		var move: Vector2 = drift * _speed[index] * calm * delta
		move.x += sin(_clock * 0.9 + _phase[index]) * 2.0 * calm * delta
		var far: float = 0.6 if is_far(index) else 1.0
		# Spots are kept as a share of the screen, so a mote that leaves comes back on the other
		# side and the screen is never empty.
		_spot[index] = (_spot[index] + move * far / size).posmod(1.0)
	queue_redraw()


## How the air looks at a depth in world units.
static func style_at(world_y: float) -> Dictionary:
	var row: int = floori(world_y / MineView.CELL)
	return STYLES[MineChunk.back_of(maxi(row, 0))]


## Where mote index is drawn, in world units.
func spot_of(index: int) -> Vector2:
	# Near motes stay where they are in the world; far ones follow the camera a little, they lie
	# deeper. Both wrap around the screen.
	var follow: float = 1.0 - FAR_DEPTH if is_far(index) else 1.0
	return _camera - _size * 0.5 + (_spot[index] * _size - _camera * follow).posmodv(_size)


func _draw() -> void:
	if sim == null or _size.x <= 0.0:
		return
	var style: Dictionary = style_at(_camera.y)
	var tint: Color = style["color"]
	var lit: bool = style["lit"]
	var pixels: float = style["size"]
	var size: float = pixels * ART
	for index: int in range(0, COUNT, 3 if Juice.simple_effects else 1):
		var at: Vector2 = spot_of(index)
		if at.y < MineView.CELL:
			continue
		var cell: Vector2i = Vector2i((at / MineView.CELL).floor())
		if sim.world.tile(cell.x, cell.y) != Tiles.EMPTY:
			continue
		var color: Color = tint
		var twinkle: float = 0.6 + 0.4 * sin(_clock * 3.0 * _speed[index] + _phase[index])
		color.a *= twinkle
		if lit:
			# Dust is only seen where the lamp catches it.
			color.a *= 0.2 + 0.8 * smoothstep(_reach * 1.3, _reach * 0.2, at.distance_to(_lamp))
			var ahead: float = (at - _lamp).normalized().dot(look)
			color.a = minf(color.a * (0.7 + 1.6 * smoothstep(0.75, 0.97, ahead)), 1.0)
		var side: float = size
		if is_far(index):
			color.a *= 0.55
			side = ART
		if color.a < 0.03:
			continue
		draw_rect(Rect2((at / ART).floor() * ART, Vector2(side, side)), color)
