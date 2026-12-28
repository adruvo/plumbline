class_name HeartHearing
extends HeartRule
## The heart of a living mine since 0.31.0. It beats out of time, and who moves on a beat is heard.
## Three times on the way it stops and knocks a row, left and right, and he knocks it back. See
## JourneyEar.

const EVERY: Vector2i = Vector2i(130, 250)
const WARNS: int = 62
## Ticks around the beat in which he must not move, and what it costs.
const HEARS: int = 10
const HEARD: float = 0.4
const PULLS: float = 0.05
## Where it stops: rows from the bottom, rows between two, how many times, and beats of each row.
const FIRST: int = 9
const APART: int = 13
const STOPS: int = 3
const BEATS: PackedInt32Array = [3, 4, 5]
const WRONG: float = 0.3

## Ticks until the next beat, those of this beat, the stops behind him and the row it knocks.
var left: int = 170
var hears: int = 0
var past: int = 0
var asks: bool = false
var row: BeatRow = BeatRow.new()
## Rows he got wrong at this stop.
var tries: int = 0

var _was: int = 0
var _side: int = -1


func is_warning() -> bool:
	return not asks and left <= WARNS


## He presses to a side. True while the heart waits for him.
func knock(way: int) -> bool:
	if not asks:
		return false
	if way != 0 and way != _was:
		_side = 0 if way < 0 else 1
	_was = way
	return true


func tick(sim: MineSim) -> void:
	if asks:
		_listen(sim)
		return
	var risen: int = sim.heart_home.y - sim.cell.y
	if past < STOPS and risen >= FIRST + APART * past and sim.move_left == 0:
		asks = true
		tries = 0
		_side = -1
		hears = 0
		row.write(sim.rng, BEATS[past], 2, false)
		Journey.tell(sim, sim.cell, Journey.Sign.SNAG, 1)
		return
	left -= 1
	if left == WARNS:
		Journey.tell(sim, sim.cell, Journey.Sign.TUG, 3)
	if left <= 0:
		left = sim.rng.range_int(EVERY.x, EVERY.y)
		hears = HEARS
		Journey.tell(sim, sim.cell, Journey.Sign.KNOCKS, 1)
	if hears == 0:
		return
	hears -= 1
	if sim.move_left > 0:
		hears = 0
		sim.count("caught")
		Journey.tell(sim, sim.cell, Journey.Sign.TUG, 4)
		MineHeart.jerk(sim, HEARD)


func _listen(sim: MineSim) -> void:
	var struck: int = _side
	_side = -1
	match row.tick(struck):
		BeatRow.Out.BEAT:
			var side: int = -1 if row.sides[row.played - 1] == 0 else 1
			Journey.tell(sim, sim.cell + Vector2i(side, 0), Journey.Sign.KNOCKS, row.played)
		BeatRow.Out.KNOCK:
			Journey.tell(sim, sim.cell, Journey.Sign.DRUMS, struck)
		BeatRow.Out.RIGHT:
			asks = false
			past += 1
			left = EVERY.y
			Journey.tell(sim, sim.cell, Journey.Sign.SNAG)
		BeatRow.Out.WRONG:
			row.again()
			tries += 1
			Journey.tell(sim, sim.cell, Journey.Sign.GARBLED)
			sim.count("garbled")
			MineHeart.jerk(sim, WRONG)


func pull(_sim: MineSim) -> float:
	return PULLS


func rest(_sim: MineSim) -> float:
	return 0.06 if asks else HeartTable.SOFT_REST * 3.0


func beat(_sim: MineSim) -> void:
	pass


func save() -> Array:
	return [left, past, 1 if asks else 0, row.save()]


func restore(saved: Array) -> void:
	if saved.size() != 4:
		return
	left = clampi(Loose.whole(saved[0]), 1, EVERY.y)
	past = clampi(Loose.whole(saved[1]), 0, STOPS)
	row.restore(Loose.dict(saved[3]))
	asks = Loose.whole(saved[2]) == 1 and past < STOPS and row.many() > 0
