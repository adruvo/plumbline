class_name CablePreview
extends Control
## A small living picture of one cable type: it hangs from a winch, bends around a rock
## and carries a miner, each type in its own way. Uses the tiles and the rope of the mine.

## Screen pixels per world unit, a tile is 16 units.
const ZOOM: float = 4.6
const CELL: float = 16.0
## Rock and back wall behind each cable: the place it was made for.
const ROCKS: PackedInt32Array = [
	Tiles.SHALE, Tiles.STONE, Tiles.BASALT, Tiles.FERRITE, Tiles.DIRT, Tiles.STEELROCK
]
const WALLS: PackedInt32Array = [1, 0, 3, 4, 0, 4]

var cable: int = CableTable.LINE
var _clock: float = 0.0
var _miner: MinerPainter = MinerPainter.new()


func _init() -> void:
	_miner.pose = MinerPainter.Pose.HANG
	# On the open side of the rock.
	_miner.flip = -1.0


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(ZOOM, ZOOM))
	var area: Vector2 = size / ZOOM
	var corner: Vector2 = Vector2(roundf(area.x * 0.58), roundf(area.y * 0.4))
	_draw_rock(corner, area)
	var time: float = 0.0 if Juice.reduced_motion else _clock
	var winch: Vector2 = Vector2(roundf(area.x * 0.3), 4.5)
	var miner: Vector2 = Vector2(corner.x - 5.5, area.y - 16.0)
	var strain: float = 0.0
	match cable:
		CableTable.LINE:
			miner += Vector2(sin(time * 1.5) * 1.6 - 1.6, 0.0)
		CableTable.SPRING:
			strain = 0.5 + 0.5 * sin(time * 3.2)
			miner += Vector2(0.0, strain * 5.0 - 5.0)
		CableTable.CHAIN:
			miner += Vector2(sin(time * 0.7) * 0.5 - 0.5, -1.0)
		CableTable.HEMP:
			strain = 0.45
			miner += Vector2(sin(time * 1.1) * 1.2 - 1.2, 0.0)
		CableTable.ROOT:
			miner += Vector2(sin(time * 0.9) * 1.0 - 1.0, sin(time * 0.9) * 1.5)
		CableTable.GLASS:
			miner += Vector2(sin(time * 1.3) * 0.8 - 0.8, 0.0)
			LampGlow.draw(self, corner, 40.0, Color(MineActors.cable_color(cable), 0.22))
	LampGlow.draw(self, miner + Vector2(4.0, 2.0), 26.0, Color(1.0, 0.8, 0.5, 0.22))
	_draw_rope([winch, corner + Vector2(-0.8, -0.8), miner + Vector2(0.0, 2.0)], strain)
	if cable == CableTable.ROOT:
		RopePainter.roots(self, corner, 0.75 + 0.25 * sin(time * 0.9), 1)
	_draw_winch(winch)
	_draw_miner(miner)


## The rock of the layer where the cable is at home, with the back wall behind it.
func _draw_rock(corner: Vector2, area: Vector2) -> void:
	var atlas: Texture2D = MineView.atlas_texture()
	var kind: int = ROCKS[cable]
	var back: int = WALLS[cable]
	var origin: Vector2 = Vector2(fposmod(corner.x, CELL) - CELL, fposmod(corner.y, CELL) - CELL)
	for y: int in ceili(area.y / CELL) + 1:
		for x: int in ceili(area.x / CELL) + 1:
			var at: Vector2 = origin + Vector2(float(x), float(y)) * CELL
			var rock: bool = at.x >= corner.x - 0.5 and at.y >= corner.y - 0.5
			var variant: int = TileAtlas.variant_at(x, y)
			var cell: int = TileAtlas.BACK_FIRST + back * TileAtlas.VARIANTS + variant
			if rock:
				cell = kind * TileAtlas.VARIANTS + variant
			var near: float = 1.0 - clampf(at.distance_to(corner) / 60.0, 0.0, 0.7)
			var tint: Color = Color.WHITE if rock else Color(0.5, 0.5, 0.55)
			tint = Color(tint.r * near, tint.g * near, tint.b * near)
			draw_texture_rect_region(
				atlas, Rect2(at, Vector2(CELL, CELL)), TileAtlas.region(cell), tint
			)
	var edge: Color = Color(1.0, 0.92, 0.78, 0.4)
	draw_rect(Rect2(corner, Vector2(area.x - corner.x, 0.6)), edge)
	draw_rect(Rect2(corner, Vector2(0.6, area.y - corner.y)), edge)


func _draw_rope(line: PackedVector2Array, strain: float) -> void:
	var points: PackedVector2Array = PackedVector2Array([line[0]])
	var colors: PackedColorArray = PackedColorArray([MineActors.cable_color(cable)])
	for at: int in line.size() - 1:
		var steps: int = maxi(int(line[at].distance_to(line[at + 1]) / 5.0), 1)
		for step: int in range(1, steps + 1):
			points.append(line[at].lerp(line[at + 1], float(step) / float(steps)))
			colors.append(MineActors.cable_color(cable))
	RopePainter.paint(self, cable, points, colors, strain)


func _draw_winch(at: Vector2) -> void:
	draw_rect(Rect2(at.x - 12.0, 0.0, 24.0, 2.0), Color("6b4426"))
	draw_rect(Rect2(at.x - 12.0, 0.0, 24.0, 0.7), Color("8c5d35"))
	draw_circle(at, 4.4, Color("57616c"))
	draw_circle(at, 3.2, MineActors.cable_color(cable).darkened(0.25))
	draw_circle(at, 1.2, Color("c3ccd6"))


func _draw_miner(at: Vector2) -> void:
	_miner.clock = 0.0 if Juice.reduced_motion else _clock
	_miner.paint(self, at + Vector2(0.0, 2.0) - _miner.hook(), ZOOM)
