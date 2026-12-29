class_name JourneyEar
extends Journey
## The mine of the Listening heart. It hears him, and it knocks: a drum of skin hangs in every
## place, and he knocks the same row of beats back with his hammer. Every beat is seen as well as
## heard. See docs/journeys.md.

const HALL: int = 3
const PACE: int = 2
## Beats of every row, by place. The rows of the hall are the lids of the ear.
const LENGTHS: Array[Array] = [[3, 4, 4, 5, 5], [3, 4, 5, 5, 6, 6], [], [4, 5]]
const PLACES_WITH_TIME: PackedInt32Array = [0, 3]
## The third place: a small heart that falters. Ticks between two beats, one after the other, and
## good knocks for each.
const TEMPOS: PackedInt32Array = [56, 42, 66, 48]
const EACH: int = 7
const BEATS: int = 28
const NEAR: float = 0.28
## The way to every drum: left, right, down.
const WAYS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]

var row: BeatRow = BeatRow.new()
## Rows he has answered in the place he is at, and which place that is.
var rows_done: PackedInt32Array = [0, 0, 0, 0]
var at_place: int = -1
## The rows of the lids, for the one that is silent.
var lids: Array[PackedInt32Array] = []
## The faltering heart: ticks since its last beat, good knocks, and whether this beat had one.
var pulse: int = 0
var kept: int = 0
var answered: bool = false

var _was_pressed: bool = false
var _side: int = -1


func kind() -> int:
	return NatureTable.LIVING


func rooms() -> PackedInt32Array:
	return [RoomTable.TIMPANI, RoomTable.TRIO, RoomTable.PACE, RoomTable.EAR]


## Where he hangs to reach every drum of a place.
func stand(number: int) -> Vector2i:
	var drum: Vector2i = marked(number, "8")[0]
	return drum + Vector2i.RIGHT


## The cell of a drum: 0 left, 1 right, 2 down.
func drum(number: int, side: int) -> Vector2i:
	return stand(number) + WAYS[side]


func leads(sim: MineSim, _reel: bool) -> bool:
	if sim.cable_cut:
		return false
	if sim.carries_heart:
		sim.count(OWN)
		var heart: HeartHearing = sim.heart as HeartHearing
		return heart != null and heart.knock(wish.x)
	var number: int = place_at(sim.cell)
	if number < 0 or is_done(number):
		return false
	return hits(sim, number)


## He strikes at a drum: strike() has the side once for every stroke.
func hits(sim: MineSim, number: int) -> bool:
	if wish == Vector2i.ZERO or mark_at(number, sim.cell + wish) != "8":
		_was_pressed = false
		return false
	if not _was_pressed:
		_side = 2 if wish.y > 0 else (0 if wish.x < 0 else 1)
		tell(sim, sim.cell + wish, Sign.DRUMS, _side)
	_was_pressed = true
	return true


func is_held() -> bool:
	return _was_pressed


## The side he has struck since the last tick, -1 for none.
func strike() -> int:
	var side: int = _side
	_side = -1
	return side


func update(sim: MineSim) -> void:
	var number: int = place_at(sim.cell)
	has_the_word = false
	if wish == Vector2i.ZERO:
		_was_pressed = false
	if number < 0 or is_done(number) or second != null or sim.cable_cut:
		return
	if sim.cell != stand(number):
		row.again()
		_side = -1
		return
	has_the_word = true
	sim.count(OWN)
	if number == PACE:
		_keep_pace(sim)
		return
	if at_place != number or row.many() == 0:
		at_place = number
		_write(sim, number)
	match play(sim, number):
		BeatRow.Out.RIGHT:
			_answered(sim, number)
		BeatRow.Out.WRONG:
			row.again()


## The row goes on by one tick, and says what is heard.
func play(sim: MineSim, number: int) -> BeatRow.Out:
	var out: BeatRow.Out = row.tick(strike())
	match out:
		BeatRow.Out.BEAT:
			tell(sim, drum(number, row.sides[row.played - 1]), Sign.KNOCKS, row.played)
		BeatRow.Out.RIGHT:
			tell(sim, sim.cell, Sign.ANSWERS, rows_done[number] + 1)
		BeatRow.Out.WRONG:
			tell(sim, sim.cell, Sign.GARBLED)
	return out


func rows_of(sim: MineSim, number: int) -> int:
	var many: int = (LENGTHS[number] as Array).size()
	return many if number == HALL else eased(sim, many)


func _write(sim: MineSim, number: int) -> void:
	var lengths: Array = LENGTHS[number]
	var many: int = lengths[mini(rows_done[number], lengths.size() - 1)]
	row.write(sim.rng, many, marked(number, "8").size(), PLACES_WITH_TIME.has(number))


func _answered(sim: MineSim, number: int) -> void:
	rows_done[number] += 1
	if number == HALL:
		lids.append(row.sides.duplicate())
		lids.append(row.gaps.duplicate())
	if rows_done[number] >= rows_of(sim, number):
		solve(sim, number)
	else:
		_write(sim, number)


func tempo() -> int:
	return TEMPOS[mini(kept / EACH, TEMPOS.size() - 1)]


## It wants a knock on every beat, and he sees it swell before the beat comes.
func _keep_pace(sim: MineSim) -> void:
	var every: int = tempo()
	var side: int = strike()
	pulse += 1
	var off: int = mini(pulse, every - pulse)
	if side >= 0:
		if float(off) <= float(every) * NEAR and not answered:
			answered = true
			kept += 1
			tell(sim, sim.cell, Sign.ANSWERS, kept)
		else:
			_falters(sim)
	if pulse == every / 2:
		if not answered:
			_falters(sim)
		answered = false
	if pulse >= every:
		pulse = 0
		tell(sim, sim.cell, Sign.KNOCKS, 1)
	if kept >= eased(sim, BEATS):
		solve(sim, PACE)


func _falters(sim: MineSim) -> void:
	if kept > 0:
		tell(sim, sim.cell, Sign.GARBLED)
	kept = maxi(kept - 1, 0)


func after(number: int) -> int:
	var kinds: PackedInt32Array = [
		JourneySecond.Kind.STILL,
		JourneySecond.Kind.VALVES,
		JourneySecond.Kind.FALSE_BEAT,
		JourneySecond.Kind.MEND
	]
	return kinds[number] if number < kinds.size() else JourneySecond.Kind.NONE


func let_through(sim: MineSim, number: int) -> void:
	var cells: Array[Vector2i] = marked(number, "d")
	for cell: Vector2i in cells:
		JourneyGround.open(sim, cell)
	JourneyGround.settle(sim, cells)
	finish(sim, number)


func goal(sim: MineSim) -> Vector2i:
	var number: int = next_place(sim)
	if number < 0 or sim.carries_heart:
		return Vector2i(-1, -1)
	return stand(number)


func press(sim: MineSim) -> Vector2i:
	var number: int = place_at(sim.cell)
	if number < 0 or sim.cell != stand(number) or _was_pressed:
		return Vector2i.ZERO
	if number == PACE:
		return Vector2i.LEFT if pulse == tempo() - 1 else Vector2i.ZERO
	return way_to(row.answer())


static func way_to(side: int) -> Vector2i:
	return WAYS[side] if side >= 0 else Vector2i.ZERO


func progress(sim: MineSim) -> Vector2i:
	var number: int = place_at(sim.cell)
	if number < 0 or is_done(number):
		return Vector2i.ZERO
	if number == PACE:
		return Vector2i(kept, eased(sim, BEATS))
	return Vector2i(rows_done[number], rows_of(sim, number))


func save() -> Dictionary:
	var data: Dictionary = super()
	var said: Array = []
	for lid: PackedInt32Array in lids:
		said.append(Array(lid))
	(
		data
		. merge(
			{
				"row": row.save(),
				"rows": Array(rows_done),
				"at": at_place,
				"lids": said,
				"pulse": pulse,
				"kept": kept,
			}
		)
	)
	return data


func restore(data: Dictionary) -> void:
	row.restore(Loose.dict(data.get("row", {})))
	rows_done = Loose.amounts(data.get("rows", []), 4)
	rows_done.resize(4)
	at_place = clampi(Loose.whole(data.get("at", -1)), -1, HALL)
	lids.clear()
	for lid: Variant in Loose.list(data.get("lids", [])):
		lids.append(BeatRow.numbers(lid, BeatRow.LONG))
	pulse = clampi(Loose.whole(data.get("pulse", 0)), 0, TEMPOS[2])
	kept = clampi(Loose.whole(data.get("kept", 0)), 0, BEATS)
