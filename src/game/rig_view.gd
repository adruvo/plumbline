class_name RigView
extends Node2D
## The fixed lines of MineRigging: one RigLineView for each, over them the irons, the hoist, the
## weights, the bags and the ring the live cable hangs from. Over the hitch he stands on a small
## picture says what the next press of the piton button does.

const CELL: float = 16.0
const BRASS: PackedColorArray = [Color("5a3d14"), Color("d9a441"), Color("ffe9a8")]
## Seconds he stands still before the picture shows.
const ICON_WAIT: float = 0.18
const WORDS: float = 1.1
const WARM_SECONDS: float = 0.4

var sim: MineSim
var view: MineView
var clock: float = 0.0
## The picture lies over the miner and his cable: MineView hangs it in after them.
var over: Node2D = Node2D.new()
var lodes: RigLodeView = RigLodeView.new()

var _irons: RigIronView = RigIronView.new()
## A speck of a line, drawn while the mine opens: the first line he ties must not wait for its
## shader.
var _speck: MeshInstance2D
var _still: float = 0.0
## He has tied it just now and not moved since.
var _fresh: bool = false
## There is a weight on the line he stands on.
var _heavy: bool = false
var _lines: Dictionary[FixedLine, RigLineView] = {}
var _made_of: int = -1
var _made_in: MineSim
## Rings and bags were drawn like this last: nothing is painted twice.
var _shown: Vector3 = Vector3.INF


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	over.draw.connect(_draw_icon)
	lodes.show_behind_parent = true
	add_child(lodes)
	_irons.show_behind_parent = true
	add_child(_irons)


func advance(now: float) -> void:
	if sim == null:
		return
	var delta: float = clampf(now - clock, 0.0, 0.1)
	clock = now
	_warm_up()
	lodes.sim = sim
	lodes.advance(now, view.camera)
	if _made_of != sim.rigging.changes or _made_in != sim:
		_make_lines()
	_still = 0.0 if sim.move_left > 0 else _still + delta
	_fresh = _fresh and sim.move_left == 0
	var under: FixedLine = sim.rigging.line_at(sim.cell)
	var heavy: bool = under != null and under.has_weight()
	if heavy != _heavy and sim.move_left == 0:
		# The words about the weight stand where the picture comes.
		_still = -WORDS
	_heavy = heavy
	var loads: Array[RigLoads.Load] = sim.rigging.loads.all
	var rides: bool = sim.move_left > 0 and sim.rigging.rides(sim)
	for line: FixedLine in _lines:
		var climbs: bool = not loads.is_empty() and sim.rigging.loads.is_on(line)
		_lines[line].advance(clock, delta, climbs or (rides and line == under))
		if climbs:
			_irons.turn(line, delta)
	# The rings and the picture over him stand still most of the time.
	var ring: Vector2i = MineRigging.ring(sim)
	var rise: float = clampf((_still - ICON_WAIT) * 6.0, -0.1, 1.0)
	var shown: Vector3 = Vector3(float(ring.x), float(ring.y + sim.cell.y * 1000), rise)
	if rides or not loads.is_empty() or shown != _shown:
		_shown = shown if not rides and loads.is_empty() else Vector3.INF
		queue_redraw()


func _warm_up() -> void:
	if _speck == null:
		_speck = MeshInstance2D.new()
		var run: PackedVector2Array = [Vector2.ZERO, Vector2(0.4, 0.0)]
		_speck.mesh = RigLineMesh.build(CableTable.LINE, run, RigLineView.COAT, 0.0, 1)
		_speck.material = RigLineMesh.look(view.light().texture)
		_speck.scale = Vector2(0.2, 0.2)
		_speck.show_behind_parent = true
		add_child(_speck)
	if _speck.visible:
		_speck.position = view.camera
		_speck.visible = clock < WARM_SECONDS


## The weight on a line has bitten into this rock.
func bite(tile: Vector2i) -> void:
	for line: FixedLine in _lines:
		if line.has_weight():
			_lines[line].bite(tile)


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
			_fresh = _fresh or line.hitch() == sim.cell
			var drawn: RigLineView = RigLineView.new(view.light().texture)
			drawn.line = line
			drawn.show_behind_parent = true
			add_child(drawn)
			_lines[line] = drawn
		_lines[line].sim = sim
		_lines[line].lay()
	_irons.sim = sim
	move_child(_irons, -1)
	_irons.lay()


func _draw() -> void:
	if sim == null or view == null:
		return
	for bag: RigLoads.Load in sim.rigging.loads.all:
		if bag.heavy:
			continue
		var at: Vector2 = (RigLoads.place(bag) * CELL).round()
		CableToolsView.paint_bag(self, at, int(bag.step * 3.0) % 2, bag.ores)
	_draw_ring()
	over.queue_redraw()


static func middle(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


## The brass ring the live cable hangs from.
func _draw_ring() -> void:
	if sim.cable_cut or sim.rigging.is_empty() or not sim.rigging.is_rail(MineRigging.ring(sim)):
		return
	var at: Vector2 = ring_place()
	if MineRigging.ring(sim) == sim.anchor:
		return
	var wide: Vector2 = RigArt.ring().get_size() * 0.5
	draw_texture_rect(RigArt.ring(), Rect2(at - wide * 0.5, wide), false)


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


## What the next press of the piton button does, over the iron he stands on. Not right after he
## tied it: he has seen what he did, and the offer to undo it would read as a refusal.
func _draw_icon() -> void:
	if _still < ICON_WAIT or sim.cable_cut or sim.at_base():
		return
	var does: RigHands.Press = RigHands.press_does(sim)
	if not [RigHands.Press.TIE, RigHands.Press.WEIGHT, RigHands.Press.UNTIE].has(does):
		return
	if does == RigHands.Press.UNTIE and _fresh:
		return
	var rise: float = clampf((_still - ICON_WAIT) * 6.0, 0.0, 1.0)
	var at: Vector2 = middle(sim.cell) + Vector2(0.0, -25.0 - rise * 3.0)
	over.draw_circle(at, 9.4, Color(RigLineView.COAT, 0.9 * rise))
	over.draw_arc(at, 8.6, 0.0, TAU, 24, Color(BRASS[1], rise), 1.3, true)
	match does:
		RigHands.Press.TIE:
			_knot(at, Color(RigLineView.TWINE, rise), 2.5)
		RigHands.Press.WEIGHT:
			_small_sack(at, rise)
		_:
			_knot(at, Color(RigLineView.TWINE, 0.7 * rise), 4.4)


## A figure of eight lying on its side with both ends out. Wider than its loops it has come apart.
func _knot(at: Vector2, tone: Color, wide: float) -> void:
	var open: float = PI * 0.32 if wide > 2.6 else 0.0
	for side: float in [-1.0, 1.0]:
		var from: float = open if side < 0.0 else PI + open
		var loop: Vector2 = at + Vector2(wide * side, 0.0)
		over.draw_arc(loop, 2.5, from, from + TAU - open * 2.0, 14, tone, 1.3, true)
		if open == 0.0:
			over.draw_line(
				at + Vector2(5.0 * side, 0.0), at + Vector2(6.8 * side, 3.0), tone, 1.3, true
			)


func _small_sack(at: Vector2, share: float) -> void:
	var twine: Color = Color(RigLineView.TWINE, share)
	over.draw_line(at + Vector2(0.0, -6.0), at + Vector2(0.0, -2.0), twine, 1.2)
	over.draw_circle(at + Vector2(0.0, 2.0), 4.4, Color(RigArt.CLOTH[3], share))
	over.draw_rect(Rect2(at + Vector2(-2.5, -3.0), Vector2(5.0, 1.4)), twine)


## In a hall, level with the winch or above it, the cable comes straight off the drum.
static func runs_off_the_drum(mine: MineSim) -> bool:
	if MineRigging.ring(mine) != mine.anchor:
		return false
	return mine.anchor.y > 0 and mine.rope.points.size() == 1 and mine.cell.y <= mine.anchor.y
