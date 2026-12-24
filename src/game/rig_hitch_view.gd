class_name RigHitchView
extends Node2D
## The end of a fixed line: its irons, the knot, the wheel of the hoist and the sack that weighs it
## down. Painted once and only again when something about it changes. The sack hangs from a node of
## its own, so that it sways without being painted.

const IRON: PackedColorArray = [Color("20262c"), Color("7d8894"), Color("dfe7ee")]

var sim: MineSim
var line: FixedLine

var _wheel: float = 0.0
var _sack: Node2D = Node2D.new()


func _ready() -> void:
	_sack.draw.connect(_draw_sack)
	add_child(_sack)


func lay() -> void:
	queue_redraw()
	_sack.queue_redraw()


## climbs: a bag is on its way up this line, and the wheel turns.
func advance(clock: float, delta: float, climbs: bool) -> void:
	if line.has_weight():
		var far: float = 0.4 if Juice.reduced_motion else 1.3
		_sack.position.x = sin(clock * 1.7 + float(line.hitch().x)) * far
	if climbs:
		_wheel += delta * 7.0
		queue_redraw()


func _draw() -> void:
	if line == sim.rigging.old:
		return
	var at: Vector2 = RigView.middle(line.hitch())
	for iron: Vector2i in line.irons:
		if iron != line.hitch():
			_iron(RigView.middle(iron))
	_iron(at)
	# The knot: a loop through the eye of the iron and an end that hangs down.
	var tone: Color = MineActors.cable_color(sim.cable).lerp(RigLineView.TAR, 0.2)
	var eye: Vector2 = at + Vector2(0.0, 3.0)
	var end: PackedVector2Array = PackedVector2Array(
		[eye + Vector2(2.0, 2.0), eye + Vector2(3.8, 3.4), eye + Vector2(4.0, 5.0)]
	)
	draw_polyline(end, RigLineView.COAT, 3.4, true)
	draw_circle(eye, 4.6, RigLineView.COAT)
	draw_polyline(end, tone, 1.5, true)
	draw_circle(eye, 3.5, tone)
	for turn: float in [-1.0, 1.0]:
		draw_line(
			eye + Vector2(-2.8, turn * 1.6),
			eye + Vector2(2.4, turn * 1.6 - 1.4),
			RigLineView.COAT,
			0.8
		)
	draw_line(eye + Vector2(-1.8, 2.6), eye + Vector2(1.6, -2.8), RigLineView.TWINE, 1.5, true)
	if sim.gear.rig >= RigTable.HOIST and sim.cable != CableTable.GLASS:
		draw_line(at + Vector2(0.0, -6.0), at + Vector2(-6.0, -6.0), IRON[0], 3.0)
		draw_line(at + Vector2(0.0, -6.0), at + Vector2(-6.0, -6.0), IRON[1], 1.4)
		_block(at + Vector2(-6.0, -4.0))


func _iron(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-2.0, -8.0), Vector2(4.0, 11.0)), IRON[0])
	draw_rect(Rect2(at + Vector2(-1.0, -7.0), Vector2(2.0, 9.0)), IRON[1])
	draw_rect(Rect2(at + Vector2(-1.0, -7.0), Vector2(1.0, 9.0)), IRON[2])
	draw_rect(Rect2(at + Vector2(-3.0, -9.0), Vector2(6.0, 2.0)), IRON[0])
	draw_rect(Rect2(at + Vector2(-2.0, -9.0), Vector2(4.0, 1.0)), IRON[2])


## The wheel of the hoist, which turns while something climbs.
func _block(at: Vector2) -> void:
	draw_circle(at, 5.2, IRON[0])
	draw_circle(at, 4.0, RigView.BRASS[0])
	draw_circle(at, 3.0, RigView.BRASS[1])
	for spoke: int in 3:
		var way: Vector2 = Vector2.from_angle(_wheel + float(spoke) * PI / 3.0) * 2.8
		draw_line(at - way, at + way, RigView.BRASS[0], 0.9)
	draw_circle(at, 1.1, RigView.BRASS[2])


## A sack of ore: under the hitch where the shaft goes on, else on its floor.
func _draw_sack() -> void:
	if not line.has_weight():
		return
	var cell: Vector2i = line.hitch()
	var at: Vector2 = RigView.middle(cell)
	var top: Vector2 = at + Vector2(0.0, 7.0)
	if sim.world.is_solid(cell.x, cell.y + 1):
		top = at + Vector2(1.0, -6.0)
	_sack.draw_line(at, top + Vector2(0.0, 3.0), RigLineView.COAT, 3.0)
	_sack.draw_line(at, top + Vector2(0.0, 3.0), RigLineView.TWINE, 1.0)
	var wide: Vector2 = Vector2(RigArt.SIZE) * MinerPainter.ART
	_sack.draw_texture_rect(RigArt.sack(), Rect2(top - Vector2(wide.x * 0.5, 0.0), wide), false)
	# What is in it looks out over the cord.
	var shown: int = 0
	for ore: int in range(Tiles.ORE_COUNT - 1, -1, -1):
		if line.weight[ore] > 0 and shown < 3:
			var spot: Vector2 = top + Vector2(-2.5 + float(shown) * 1.8, 0.4 - float(shown % 2))
			_sack.draw_rect(Rect2(spot, Vector2(1.8, 1.8)), TileAtlas.ore_color(ore))
			shown += 1
