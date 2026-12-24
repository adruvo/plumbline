class_name RigSackView
extends Node2D
## The sack that weighs a fixed line down. It hangs one cell up the line where the miner does not
## hide it, and sways and drops without being painted again.

var sim: MineSim
var line: FixedLine

var _dip: float = 0.0


func lay() -> void:
	visible = line.has_weight()
	queue_redraw()


func advance(clock: float, delta: float) -> void:
	if not visible:
		return
	var far: float = 0.4 if Juice.reduced_motion else 1.3
	_dip = move_toward(_dip, 0.0, delta * 1.8)
	position.x = sin(clock * 1.7 + float(line.hitch().x)) * far
	position.y = sin(_dip * PI) * 4.0


## The line gave a little: the weight on it drops.
func dip() -> void:
	_dip = 1.0


## Where the sack is tied on: a cell above the hitch, on the side with room.
func sack_place() -> Vector2:
	var step: int = maxi(line.way.size() - 2, 0)
	var cell: Vector2i = line.way[step]
	var side: float = 1.0
	if sim.world.is_solid(cell.x + 1, cell.y) and not sim.world.is_solid(cell.x - 1, cell.y):
		side = -1.0
	return RigView.middle(cell) + Vector2(3.5 * side, -7.0)


func _draw() -> void:
	if line == null or not line.has_weight():
		return
	var top: Vector2 = sack_place()
	var from: Vector2 = Vector2(RigView.middle(line.way[maxi(line.way.size() - 2, 0)]).x, top.y)
	draw_line(from, top + Vector2(0.0, 3.0), RigLineView.COAT, 3.0)
	draw_line(from, top + Vector2(0.0, 3.0), RigLineView.TWINE, 1.2)
	var wide: Vector2 = Vector2(RigArt.SIZE) * MinerPainter.ART * 1.15
	draw_texture_rect(RigArt.sack(), Rect2(top - Vector2(wide.x * 0.5, 0.0), wide), false)
	# What is in it looks out over the cord.
	var shown: int = 0
	for ore: int in range(Tiles.ORE_COUNT - 1, -1, -1):
		if line.weight[ore] > 0 and shown < 3:
			var spot: Vector2 = top + Vector2(-2.5 + float(shown) * 1.8, 0.4 - float(shown % 2))
			draw_rect(Rect2(spot, Vector2(1.8, 1.8)), TileAtlas.ore_color(ore))
			shown += 1
