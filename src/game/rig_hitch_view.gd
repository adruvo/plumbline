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
		_put(RigArt.iron(), RigView.middle(iron) + Vector2(0.0, -3.0))
	var tone: Color = MineActors.cable_color(sim.cable).lerp(RigLineView.TAR, 0.12)
	_put(RigArt.knot(), at + Vector2(0.6, 3.4), tone)
	if sim.gear.rig >= RigTable.HOIST and sim.cable != CableTable.GLASS:
		draw_line(at + Vector2(0.0, -6.0), at + Vector2(-6.0, -6.0), IRON[0], 3.0)
		draw_line(at + Vector2(0.0, -6.0), at + Vector2(-6.0, -6.0), IRON[1], 1.4)
		draw_set_transform(at + Vector2(-6.0, -4.0), _wheel)
		_put(RigArt.wheel(), Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)


func _put(picture: Texture2D, at: Vector2, tint: Color = Color.WHITE) -> void:
	var wide: Vector2 = picture.get_size() * MinerPainter.ART
	draw_texture_rect(picture, Rect2(at - wide * 0.5, wide), false, tint)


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
