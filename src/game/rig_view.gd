class_name RigView
extends Node2D
## The fixed lines of MineRigging: one RigLineView for each, over them the irons, the hoist, the
## weights, the bags and the ring the live cable hangs from. Over the hitch he stands on a small
## picture says what the next press of the piton button does.

const CELL: float = 16.0
## Cells beside and over the camera in which a hitch is drawn.
const SHOWN: Vector2 = Vector2(18.0, 11.0)
const IRON: PackedColorArray = [Color("20262c"), Color("7d8894"), Color("dfe7ee")]
const BRASS: PackedColorArray = [Color("5a3d14"), Color("d9a441"), Color("ffe9a8")]
const SACK: PackedColorArray = [Color("2a1a10"), Color("7a5a38"), Color("b58e5c")]
## Ticks he stands still before the picture shows.
const ICON_WAIT: float = 0.18

var sim: MineSim
var view: MineView
var clock: float = 0.0

var _still: float = 0.0
var _was_moving: bool = false
var _lines: Dictionary[FixedLine, RigLineView] = {}
var _made_of: int = -1
var _made_in: MineSim
var _turn: int = 0
var _wheel: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func advance(now: float) -> void:
	if sim == null:
		return
	var delta: float = clampf(now - clock, 0.0, 0.1)
	clock = now
	if _made_of != sim.rigging.changes or _made_in != sim:
		_make_lines()
	_still = 0.0 if sim.move_left > 0 else _still + delta
	if _lines.is_empty():
		if _still > 0.0 or _was_moving:
			queue_redraw()
		_was_moving = _still > 0.0
		return
	var busy: Dictionary[FixedLine, bool] = {}
	if sim.move_left > 0 and sim.rigging.rides(sim):
		busy[sim.rigging.line_at(sim.cell)] = true
	for bag: RigLoads.Load in sim.rigging.loads.all:
		busy[bag.line] = true
		_wheel += delta * 7.0
	# A line that hangs still is painted anew only now and then, for the light on it: all of them
	# in every frame would cost more than the rest of the mine.
	_turn = (_turn + 1) % _lines.size()
	var number: int = 0
	for line: FixedLine in _lines:
		_lines[line].advance(clock, delta, busy.has(line), number == _turn)
		number += 1
	queue_redraw()


func _make_lines() -> void:
	_made_of = sim.rigging.changes
	_made_in = sim
	var shown: Array[FixedLine] = sim.rigging.net()
	if sim.rigging.old != null:
		shown.push_front(sim.rigging.old)
	for line: FixedLine in _lines.keys():
		if not shown.has(line):
			_lines[line].queue_free()
			_lines.erase(line)
	for line: FixedLine in shown:
		if not _lines.has(line):
			var drawn: RigLineView = RigLineView.new()
			drawn.line = line
			drawn.show_behind_parent = true
			add_child(drawn)
			_lines[line] = drawn
		_lines[line].sim = sim
		_lines[line].lay()


func _draw() -> void:
	if sim == null or view == null:
		return
	for line: FixedLine in _lines:
		if line != sim.rigging.old:
			_draw_hitch(line)
	for bag: RigLoads.Load in sim.rigging.loads.all:
		var at: Vector2 = (RigLoads.place(bag) * CELL).round()
		CableToolsView.paint_bag(self, at, int(bag.step * 3.0) % 2, bag.ores)
	_draw_ring()
	_draw_icon()


static func middle(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


func _draw_hitch(line: FixedLine) -> void:
	var at: Vector2 = middle(line.hitch())
	if absf(at.y - view.camera.y) > CELL * SHOWN.y or absf(at.x - view.camera.x) > CELL * SHOWN.x:
		return
	for iron: Vector2i in line.irons:
		if iron != line.hitch():
			_iron(middle(iron))
	_iron(at)
	# The knot: three turns of the line round the iron.
	var tone: Color = MineActors.cable_color(sim.cable).lerp(RigLineView.TAR, 0.3)
	draw_rect(Rect2(at + Vector2(-4.0, -2.0), Vector2(8.0, 6.0)), RigLineView.COAT)
	for turn: int in 3:
		draw_rect(Rect2(at + Vector2(-3.0, -1.0 + float(turn) * 1.7), Vector2(6.0, 1.1)), tone)
	if sim.gear.rig >= RigTable.HOIST and sim.cable != CableTable.GLASS:
		_block(at + Vector2(0.0, -8.0))
	if line.has_weight():
		_weight(line, at)


func _iron(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-2.0, -8.0), Vector2(4.0, 11.0)), IRON[0])
	draw_rect(Rect2(at + Vector2(-1.0, -7.0), Vector2(2.0, 9.0)), IRON[1])
	draw_rect(Rect2(at + Vector2(-1.0, -7.0), Vector2(1.0, 9.0)), IRON[2])
	draw_rect(Rect2(at + Vector2(-3.0, -9.0), Vector2(6.0, 2.0)), IRON[0])
	draw_rect(Rect2(at + Vector2(-2.0, -9.0), Vector2(4.0, 1.0)), IRON[2])


## The wheel of the hoist, which turns while something climbs.
func _block(at: Vector2) -> void:
	draw_circle(at, 5.2, IRON[0])
	draw_circle(at, 4.0, BRASS[0])
	draw_circle(at, 3.0, BRASS[1])
	for spoke: int in 3:
		var way: Vector2 = Vector2.from_angle(_wheel + float(spoke) * PI / 3.0) * 2.8
		draw_line(at - way, at + way, BRASS[0], 0.9)
	draw_circle(at, 1.1, BRASS[2])


## A sack of ore under the hitch. It sways a little and drops a hand's breadth when the line saws.
func _weight(line: FixedLine, at: Vector2) -> void:
	var sway: float = sin(clock * 1.7 + at.x) * (0.4 if Juice.reduced_motion else 1.3)
	var low: Vector2 = at + Vector2(sway, 11.0)
	draw_line(at + Vector2(0.0, 3.0), low, RigLineView.COAT, 3.0)
	draw_line(at + Vector2(0.0, 3.0), low, RigLineView.TWINE, 1.0)
	draw_colored_polygon(
		PackedVector2Array(
			[
				low + Vector2(-3.0, -2.0),
				low + Vector2(3.0, -2.0),
				low + Vector2(7.0, 6.0),
				low + Vector2(5.0, 11.0),
				low + Vector2(-5.0, 11.0),
				low + Vector2(-7.0, 6.0)
			]
		),
		SACK[0]
	)
	draw_rect(Rect2(low + Vector2(-5.0, 3.0), Vector2(10.0, 6.0)), SACK[1])
	draw_rect(Rect2(low + Vector2(-4.0, 1.0), Vector2(3.0, 7.0)), SACK[2])
	draw_rect(Rect2(low + Vector2(-3.0, -1.0), Vector2(6.0, 1.0)), RigLineView.TWINE)
	var shown: int = 0
	for ore: int in Tiles.ORE_COUNT:
		if line.weight[ore] > 0 and shown < 3:
			var spot: Vector2 = (
				low + Vector2(-3.0 + float(shown) * 2.6, 4.0 + float(shown % 2) * 2.0)
			)
			draw_rect(Rect2(spot, Vector2(2.0, 2.0)), TileAtlas.ore_color(ore))
			shown += 1


## The brass ring the live cable hangs from.
func _draw_ring() -> void:
	if sim.cable_cut or sim.rigging.is_empty() or not sim.rigging.is_rail(MineRigging.ring(sim)):
		return
	var at: Vector2 = ring_place()
	if MineRigging.ring(sim) == sim.anchor:
		return
	draw_arc(at, 3.6, 0.0, TAU, 14, IRON[0], 3.2, true)
	draw_arc(at, 3.6, 0.0, TAU, 14, BRASS[1], 1.7, true)
	draw_arc(at, 3.6, PI, PI * 1.6, 8, BRASS[2], 1.0, true)


## Where the ring is drawn: with him while he rides, else on its cell.
func ring_place() -> Vector2:
	var at: Vector2 = middle(MineRigging.ring(sim))
	if sim.rigging.rides(sim) and sim.move_left > 0:
		at = middle(sim.prev_cell).lerp(middle(sim.cell), sim.move_progress())
	return _on_line(at)


## The nearest point of the drawn line.
func _on_line(at: Vector2) -> Vector2:
	var line: FixedLine = sim.rigging.line_at(MineRigging.ring(sim))
	if line == null:
		return at
	var best: Vector2 = at
	var nearest: float = CELL * CELL * 2.0
	var corners: PackedVector2Array = line.rope.polyline()
	for index: int in corners.size() - 1:
		var close: Vector2 = Geometry2D.get_closest_point_to_segment(
			at, corners[index] * CELL, corners[index + 1] * CELL
		)
		if close.distance_squared_to(at) < nearest:
			nearest = close.distance_squared_to(at)
			best = close
	return best


## What the next press of the piton button does, over the iron he stands on.
func _draw_icon() -> void:
	if _still < ICON_WAIT or sim.cable_cut or sim.at_base():
		return
	var does: RigHands.Press = RigHands.press_does(sim)
	if not [RigHands.Press.TIE, RigHands.Press.WEIGHT, RigHands.Press.UNTIE].has(does):
		return
	var rise: float = clampf((_still - ICON_WAIT) * 6.0, 0.0, 1.0)
	var at: Vector2 = middle(sim.cell) + Vector2(0.0, -25.0 - rise * 3.0)
	draw_circle(at, 9.4, Color(RigLineView.COAT, 0.9 * rise))
	draw_arc(at, 8.6, 0.0, TAU, 24, Color(BRASS[1], rise), 1.3, true)
	match does:
		RigHands.Press.TIE:
			_knot(at, Color(RigLineView.TWINE, rise))
		RigHands.Press.WEIGHT:
			_small_sack(at, rise)
		_:
			_knot(at, Color(RigLineView.TWINE, 0.55 * rise))
			draw_line(
				at + Vector2(-5.0, 5.0), at + Vector2(5.0, -5.0), Color("ff8a6a", rise), 1.6, true
			)


## A figure of eight lying on its side with both ends out.
func _knot(at: Vector2, tone: Color) -> void:
	for side: float in [-1.0, 1.0]:
		draw_arc(at + Vector2(2.5 * side, 0.0), 2.5, 0.0, TAU, 14, tone, 1.3, true)
		draw_line(at + Vector2(5.0 * side, 0.0), at + Vector2(6.8 * side, 3.0), tone, 1.3, true)


func _small_sack(at: Vector2, share: float) -> void:
	draw_line(
		at + Vector2(0.0, -6.0), at + Vector2(0.0, -2.0), Color(RigLineView.TWINE, share), 1.2
	)
	draw_circle(at + Vector2(0.0, 2.0), 4.4, Color(SACK[2], share))
	draw_rect(Rect2(at + Vector2(-2.5, -3.0), Vector2(5.0, 1.4)), Color(RigLineView.TWINE, share))
