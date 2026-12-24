class_name CableToolsView
extends Node2D
## What the miner sends along the cable, drawn over it: the bags of the runner on their wheels,
## and the tone of the tuning hammer that runs up the cable once and dies away. The rules are in
## MineRunner and MineFork.

const CELL: float = 16.0
const BAG: PackedColorArray = [Color("2a1a10"), Color("8a5430"), Color("c98a52")]
const WHEEL: PackedColorArray = [Color("20262c"), Color("aeb9c4"), Color("eef4f8")]
const TONE: Color = Color("9fe4ff")
## Tiles the bright part of a tone is long, and how far its rings reach out.
const LONG: float = 7.0
const RINGS: int = 4

var sim: MineSim
var view: MineView
var clock: float = 0.0


func _draw() -> void:
	if sim == null or view == null or sim.cable_cut:
		return
	for at: int in sim.runner.loads.size():
		_draw_bag(sim.runner.places[at], sim.runner.loads[at])
	if not sim.fork.way.is_empty():
		_draw_tone()


func _draw_bag(place: float, ores: PackedInt32Array) -> void:
	var at: Vector2 = MineRunner.point_at(sim.rope, place) * CELL
	if absf(at.y - view.camera.y) > CELL * 20.0:
		return
	paint_bag(self, at.round(), int(place * 3.0) % 2, ores)


## The bag on its two wheels. turn: 0 or 1, which way the wheels stand.
static func paint_bag(on: CanvasItem, at: Vector2, turn: int, ores: PackedInt32Array) -> void:
	for side: int in [-3, 1]:
		on.draw_rect(Rect2(at + Vector2(side - 1, -3), Vector2(4.0, 4.0)), WHEEL[0])
		on.draw_rect(Rect2(at + Vector2(side, -2), Vector2(2.0, 2.0)), WHEEL[1])
		on.draw_rect(Rect2(at + Vector2(side + turn, -2), Vector2(1.0, 1.0)), WHEEL[2])
	on.draw_rect(Rect2(at + Vector2(-1.0, 0.0), Vector2(2.0, 3.0)), WHEEL[1])
	on.draw_rect(Rect2(at + Vector2(-5.0, 3.0), Vector2(10.0, 9.0)), BAG[0])
	on.draw_rect(Rect2(at + Vector2(-4.0, 4.0), Vector2(8.0, 7.0)), BAG[1])
	on.draw_rect(Rect2(at + Vector2(-4.0, 4.0), Vector2(2.0, 6.0)), BAG[2])
	var shown: int = 0
	for ore: int in range(Tiles.ORE_COUNT - 1, -1, -1):
		if ores[ore] > 0 and shown < 3:
			var spot: Vector2 = at + Vector2(-3.0 + float(shown) * 2.5, 2.0)
			on.draw_rect(Rect2(spot, Vector2(2.0, 2.0)), TileAtlas.ore_color(ore))
			shown += 1
	LampGlow.draw(on, at + Vector2(0.0, 5.0), 13.0, Color(1.0, 0.78, 0.45, 0.22))


## The bright stretch of the cable that is on its way, and the rings it throws into the rock.
func _draw_tone() -> void:
	var head: Vector2 = _middle(sim.fork.way[0])
	if sim.rigging.is_rail(sim.fork.way[0]):
		_draw_tone_on_a_line()
		return
	var line: PackedVector2Array = sim.rope.polyline()
	var from: float = _place_of(line, sim.fork.way[0])
	var long: float = LONG
	for step: int in int(long * 3.0):
		var back: float = float(step) / 3.0
		var place: float = from + back
		if place > sim.rope.length():
			break
		var at: Vector2 = MineRunner.point_at(sim.rope, place) * CELL
		var share: float = 1.0 - back / long
		var sway: Vector2 = Vector2(sin(place * 5.0 + clock * 30.0) * 1.6 * share, 0.0)
		draw_rect(
			Rect2((at + sway - Vector2(1.0, 1.0)).round(), Vector2(2.0, 3.0)), Color(TONE, share)
		)
	LampGlow.draw(self, head, 34.0, Color(TONE, 0.3))
	for ring: int in RINGS:
		var back: float = float(ring) * 1.6
		var at: Vector2 = MineRunner.point_at(sim.rope, minf(from + back, sim.rope.length())) * CELL
		var wide: float = 6.0 + back * 7.0
		var fade: Color = Color(TONE, 0.5 * (1.0 - float(ring) / float(RINGS)))
		draw_arc(at, wide, 0.0, TAU, 20, fade, 1.0)


## On the fixed lines it runs from cell to cell.
func _draw_tone_on_a_line() -> void:
	var way: Array[Vector2i] = sim.fork.way
	for step: int in mini(int(LONG), way.size() - 1):
		var share: float = 1.0 - float(step) / LONG
		var sway: Vector2 = Vector2(sin(float(step) * 5.0 + clock * 30.0) * 1.6 * share, 0.0)
		draw_line(_middle(way[step]) + sway, _middle(way[step + 1]) + sway, Color(TONE, share), 2.0)
	LampGlow.draw(self, _middle(way[0]), 34.0, Color(TONE, 0.3))
	for ring: int in RINGS:
		var fade: Color = Color(TONE, 0.5 * (1.0 - float(ring) / float(RINGS)))
		draw_arc(_middle(way[0]), 6.0 + float(ring) * 11.0, 0.0, TAU, 20, fade, 1.0)


static func _middle(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


## Tiles from the winch at which the cable runs nearest to a cell.
func _place_of(line: PackedVector2Array, cell: Vector2i) -> float:
	var goal: Vector2 = Vector2(cell) + Vector2(0.5, 0.5)
	var best: float = 0.0
	var nearest: float = INF
	var run: float = 0.0
	for at: int in line.size() - 1:
		var close: Vector2 = Geometry2D.get_closest_point_to_segment(goal, line[at], line[at + 1])
		if close.distance_squared_to(goal) < nearest:
			nearest = close.distance_squared_to(goal)
			best = run + close.distance_to(line[at])
		run += line[at].distance_to(line[at + 1])
	return best
