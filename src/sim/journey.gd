class_name Journey
extends RefCounted
## What a mine with a heart of its own is about, from the shale down to the chamber, see
## docs/journeys.md. This one is that of a common mine: nothing. MineSim.journey is the state, the
## places are laid out when the mine begins.

## Value of the event JOURNEY, with a number times STEP on top.
enum Sign {
	CRACK,
	SMASH,
	BOUNCE,
	GONG,
	PAIR,
	OPENS,
	KNOCK,
	PIECE,
	LEVEL,
	LEAK,
	HALF,
	RIDE,
	RUBBLE,
	PLATE,
	BOB,
	LIFTS,
}

const STEP: int = 64
## First rows of the places in layers 2, 3 and 4, and the row over the last hall's floor.
const ROWS: PackedInt32Array = [38, 82, 137]
const FLOOR: int = MineWorld.HEART_ROW - 3
const SHAFT: int = MineWorld.SHAFT_X
## Ticks the mine counts as its own doing, see tools/balance_seven.gd.
const OWN: String = "journey_ticks"
## Set in a mine whose heart is not the first one: money buys an outfit for it, see OutfitRules.
const EXPEDITION: String = "expedition"

## What he presses in this tick.
var wish: Vector2i = Vector2i.ZERO
## Corners of the places from top to bottom, the last hall at the end, and which are done.
var places: Array[Vector2i] = []
var done: PackedInt32Array = PackedInt32Array()

## Cells of the marks somebody has asked for, see marked().
var _marks: Dictionary[String, Array] = {}


static func of(nature: int) -> Journey:
	match nature:
		NatureTable.HOLLOW:
			return JourneySwing.new()
		NatureTable.FAULTED:
			return JourneyScales.new()
	return Journey.new()


## A mine of a career begins, and nobody was in it yet.
static func begin(sim: MineSim) -> void:
	if sim.ticks > 0 or DrumRules.is_here(sim):
		return
	if MineHeart.kind(sim) == NatureTable.PLAIN:
		return
	sim.count(EXPEDITION)
	sim.journey = of(sim.world.nature)
	if sim.journey.kind() != NatureTable.PLAIN:
		JourneyGround.seal(sim)
		sim.journey.lay(sim)
		JourneyGround.open_ways(sim, sim.journey)
		_set_down(sim)


## The topsoil is all the same: these mines begin at the winch of Slate Landing.
static func _set_down(sim: MineSim) -> void:
	sim.landing = true
	sim.deepest_layer = 2
	sim.cell = MineWorld.LANDING
	sim.prev_cell = sim.cell
	sim.max_depth = sim.depth()
	MineCable.restring(sim, sim.cell)
	sim.light.update(sim.world, sim.cell, JobRules.lamp(sim))


func kind() -> int:
	return NatureTable.PLAIN


## Rooms of the places on the way, and of the last hall at the end.
func rooms() -> PackedInt32Array:
	return PackedInt32Array()


func lay(sim: MineSim) -> void:
	for number: int in ROWS.size():
		_place(sim, rooms()[number], ROWS[number], number)
	var hall: int = rooms()[ROWS.size()]
	_place(sim, hall, FLOOR + 1 - RoomTable.size(hall).y, ROWS.size())


func _place(sim: MineSim, room: int, row: int, number: int) -> void:
	var corner: Vector2i = Vector2i(SHAFT - RoomTable.size(room).x / 2, row)
	places.append(corner)
	done.append(0)
	JourneyGround.calm(sim, corner.y)
	JourneyGround.stamp(sim, room, corner, number + 2)


## Every tick, before the miner acts.
func update(_sim: MineSim) -> void:
	pass


## The mine moves him itself: true when nothing else may.
func leads(_sim: MineSim, _reel: bool) -> bool:
	return false


## The heart comes up on something else than his hook.
func bears_the_heart() -> bool:
	return false


## What the keeper says about the heart of this mine.
func rule_key(sim: MineSim) -> String:
	var heart: int = MineHeart.kind(sim)
	return (
		HeartTable.rule_key(heart) if kind() == NatureTable.PLAIN else HeartTable.journey_key(heart)
	)


## The last hall counts as one.
func count() -> int:
	return places.size()


func is_done(number: int) -> bool:
	return number < done.size() and done[number] > 0


## The place he is in, -1 for none.
func place_at(cell: Vector2i) -> int:
	for number: int in places.size():
		if area(number).has_point(cell):
			return number
	return -1


func area(number: int) -> Rect2i:
	return Rect2i(places[number], RoomTable.size(rooms()[number]))


## What the drawing of a place says about one of its cells, see JourneyShapes.
func mark_at(number: int, cell: Vector2i) -> String:
	var off: Vector2i = cell - places[number]
	if number < 0 or not Rect2i(Vector2i.ZERO, area(number).size).has_point(off):
		return "#"
	return RoomTable.mark(rooms()[number], off.x, off.y)


func marked(number: int, wanted: String) -> Array[Vector2i]:
	var key: String = wanted + str(number)
	if not _marks.has(key):
		_marks[key] = JourneyGround.marked(rooms()[number], places[number], wanted)
	var cells: Array[Vector2i] = _marks[key]
	return cells


func is_hall(number: int) -> bool:
	return number >= 0 and number == places.size() - 1


## Where he has something to do in the reach of this winch: (-1, -1) for nothing.
func goal(_sim: MineSim) -> Vector2i:
	return Vector2i(-1, -1)


## The next place that is not done between this winch and the next one, -1 for none.
func next_place(sim: MineSim) -> int:
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	for number: int in places.size():
		if not is_done(number) and places[number].y >= rows.x and places[number].y <= rows.y:
			return number
	return -1


## How far the thing to do is, as (have, need), for the panel. need 0: nothing to show.
func progress(_sim: MineSim) -> Vector2i:
	return Vector2i.ZERO


## What the panel calls it.
func task_key(sim: MineSim) -> String:
	var hall: bool = is_hall(place_at(sim.cell)) or sim.haul.item == RoomTable.Item.HALF
	return "JOURNEY_TASK_%s_%s" % [NatureTable.IDS[kind()].to_upper(), "HALL" if hall else "PLACE"]


## Somebody who has been here before is with him: a third less to do.
static func eased(sim: MineSim, many: int) -> int:
	return many - many / 3 if OutfitRules.has(sim, OutfitTable.GUIDE) else many


static func tell(sim: MineSim, at: Vector2i, sign: Sign, number: int = 0) -> void:
	sim.emit(MineSim.Ev.JOURNEY, at, sign + number * STEP)


func finish(sim: MineSim, number: int) -> void:
	done[number] = 1
	sim.count("journey_places")
	tell(sim, sim.cell, Sign.OPENS, number)


func save() -> Dictionary:
	var corners: Array = []
	for place: Vector2i in places:
		corners.append([place.x, place.y])
	return {"kind": NatureTable.IDS[kind()], "places": corners, "done": Array(done)}


static func restored(data: Dictionary) -> Journey:
	var made: Journey = of(NatureTable.IDS.find(str(data.get("kind", ""))))
	for corner: Variant in Loose.list(data.get("places", [])):
		made.places.append(Loose.cell(corner, Vector2i.ZERO))
	made.done = PackedInt32Array()
	for one: Variant in Loose.list(data.get("done", [])):
		made.done.append(clampi(Loose.whole(one), 0, 1))
	made.done.resize(made.places.size())
	if made.places.size() != ROWS.size() + 1:
		return Journey.new()
	made.restore(data)
	return made


func restore(_data: Dictionary) -> void:
	pass
