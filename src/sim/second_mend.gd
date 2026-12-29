class_name SecondMend
extends JourneySecond
## Living, the Ear: the heart has lost its row. It knocks the row that is written over him, and one
## beat of it on the wrong side, over and over: he strikes the right drum when that beat comes.

const MANY: int = 7
const BEATS: int = 5
const REST: int = 44
const NEAR: int = 14

## The beat that is wrong, ticks of this round, rounds of this row, and the rows he has mended.
var wrong: int = 2
var clock: int = 0
var rounds: int = 0
var mended: int = 0


func kind() -> int:
	return Kind.MEND


func begin(sim: MineSim, way: Journey) -> void:
	_write(sim, way as JourneyEar)


func _write(sim: MineSim, ear: JourneyEar) -> void:
	ear.row.write(sim.rng, BEATS, 2, true)
	ear.row.played = BEATS
	wrong = sim.rng.range_int(1, BEATS - 1)
	clock = 0
	rounds = 0


## The side a beat is knocked on.
func side_of(row: BeatRow, beat: int) -> int:
	return 1 - row.sides[beat] if beat == wrong else row.sides[beat]


func update(sim: MineSim, way: Journey) -> bool:
	var ear: JourneyEar = way as JourneyEar
	var struck: int = ear.strike()
	if sim.cell != ear.stand(number):
		clock = 0
		return false
	if ear.row.many() != BEATS:
		_write(sim, ear)
	clock += 1
	var time: int = clock - BeatRow.LEAD
	ear.row.clock = clock
	for beat: int in BEATS:
		if ear.row.time_of(beat) == time:
			var side: int = side_of(ear.row, beat)
			Journey.tell(sim, ear.drum(number, side), Journey.Sign.DRUMS, side + 4)
	if struck >= 0:
		_judge(sim, ear, struck, time)
	if time > ear.row.time_of(BEATS - 1) + REST:
		clock = 0
		rounds += 1
	return mended >= Journey.eased(sim, MANY)


func _judge(sim: MineSim, ear: JourneyEar, struck: int, time: int) -> void:
	var off: int = absi(time - ear.row.time_of(wrong))
	if off <= NEAR and struck == ear.row.sides[wrong]:
		mended += 1
		_tell(sim, ear.drum(number, struck), Journey.Second.HIT, mended)
		_write(sim, ear)
		return
	mended = maxi(mended - 1, 0)
	_tell(sim, sim.cell, Journey.Second.FAILS)


func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	return (way as JourneyEar).hits(sim, number)


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return (way as JourneyEar).stand(number)


## It hears the row once before it knows.
func press(_sim: MineSim, way: Journey) -> Vector2i:
	var ear: JourneyEar = way as JourneyEar
	if rounds == 0 or ear.is_held() or ear.row.many() != BEATS:
		return Vector2i.ZERO
	if clock - BeatRow.LEAD != ear.row.time_of(wrong) - 1:
		return Vector2i.ZERO
	return JourneyEar.way_to(ear.row.sides[wrong])


func progress(_way: Journey) -> Vector2i:
	return Vector2i(mended, MANY)


func next() -> int:
	return Kind.SILENCE


func save() -> Dictionary:
	return {"wrong": wrong, "mended": mended}


func restore(data: Dictionary) -> void:
	wrong = clampi(Loose.whole(data.get("wrong", 2)), 1, BEATS - 1)
	mended = clampi(Loose.whole(data.get("mended", 0)), 0, MANY)
