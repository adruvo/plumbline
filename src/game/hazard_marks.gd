class_name HazardMarks
extends Node2D
## Shapes over the dangers of the mine for players who do not tell them apart by color: with
## the color-safe setting every hazard gets its own sign, light with a dark outline, so heat,
## gas, sparks, glands and the rest differ by form. Draws only the seen tiles near the camera.

enum Sign { WAVES, DOTS, ZIGZAG, RING, ARROWS, CROSS, BARS }

const CELL: float = 16.0
const REACH: Vector2i = Vector2i(18, 12)
## A sign covers about two thirds of its tile and stays a little see-through, so a wall of
## hot rock reads as a pattern and not as noise over the art.
const SCALE: float = 0.65
const INK: Color = Color(1.0, 0.97, 0.9, 0.7)
const OUTLINE: Color = Color(0.0, 0.0, 0.0, 0.55)

const SIGNS: Dictionary[int, Sign] = {
	Tiles.HOTROCK: Sign.WAVES,
	Tiles.MAGMA: Sign.WAVES,
	Tiles.GAS: Sign.DOTS,
	Tiles.SPARK: Sign.ZIGZAG,
	Tiles.GLAND: Sign.RING,
	Tiles.VENT: Sign.ARROWS,
	Tiles.PULSE: Sign.RING,
	Tiles.NEST: Sign.CROSS,
	Tiles.MAGNET: Sign.BARS,
}

var sim: MineSim
var view: MineView


## The sign a tile kind gets, -1 for none.
static func sign_of(kind: int) -> int:
	return SIGNS.get(kind, -1)


func _draw() -> void:
	if not Palette.color_safe or sim == null or view == null:
		return
	var middle: Vector2i = Vector2i((view.camera / CELL).floor())
	for y: int in range(maxi(middle.y - REACH.y, 0), middle.y + REACH.y + 1):
		for x: int in range(middle.x - REACH.x, middle.x + REACH.x + 1):
			if not MineWorld.in_grid(x, y) or not sim.light.is_explored(x, y):
				continue
			var at: int = MineWorld.index(x, y)
			var kind: int = sim.world.tile(x, y)
			var mark: int = sign_of(kind)
			if sim.lava.has(at):
				mark = Sign.WAVES
			elif sim.gas.has(at):
				mark = Sign.DOTS
			if mark >= 0:
				_draw_sign(mark as Sign, Vector2(x, y) * CELL)
	draw_set_transform(Vector2.ZERO)


func _draw_sign(mark: Sign, corner: Vector2) -> void:
	draw_set_transform(corner + Vector2(CELL, CELL) * 0.5, 0.0, Vector2(SCALE, SCALE))
	var c: Vector2 = Vector2.ZERO
	match mark:
		Sign.WAVES:
			var points: PackedVector2Array = PackedVector2Array()
			for step: int in 7:
				var x: float = c.x - 5.0 + float(step) * (10.0 / 6.0)
				points.append(Vector2(x, c.y + (1.5 if step % 2 == 0 else -1.5)))
			_stroke(points)
		Sign.DOTS:
			for offset: Vector2 in [Vector2(-3, -3), Vector2(3, -2), Vector2(-1, 3), Vector2(4, 4)]:
				draw_circle(c + offset, 1.8, OUTLINE)
				draw_circle(c + offset, 1.1, INK)
		Sign.ZIGZAG:
			_stroke(
				PackedVector2Array(
					[c + Vector2(-4, -5), c + Vector2(1, -1), c + Vector2(-2, 1), c + Vector2(4, 5)]
				)
			)
		Sign.RING:
			draw_arc(c, 4.0, 0.0, TAU, 16, OUTLINE, 2.6)
			draw_arc(c, 4.0, 0.0, TAU, 16, INK, 1.2)
		Sign.ARROWS:
			for dx: float in [-3.0, 3.0]:
				_stroke(
					PackedVector2Array(
						[
							c + Vector2(dx - 2.0, 0.0),
							c + Vector2(dx, -3.0),
							c + Vector2(dx + 2.0, 0.0)
						]
					)
				)
				_stroke(PackedVector2Array([c + Vector2(dx, -3.0), c + Vector2(dx, 4.0)]))
		Sign.CROSS:
			_stroke(PackedVector2Array([c + Vector2(-4, -4), c + Vector2(4, 4)]))
			_stroke(PackedVector2Array([c + Vector2(4, -4), c + Vector2(-4, 4)]))
		Sign.BARS:
			for dx: float in [-3.0, 0.0, 3.0]:
				_stroke(PackedVector2Array([c + Vector2(dx, -4.0), c + Vector2(dx, 4.0)]))


func _stroke(points: PackedVector2Array) -> void:
	draw_polyline(points, OUTLINE, 2.6)
	draw_polyline(points, INK, 1.2)
