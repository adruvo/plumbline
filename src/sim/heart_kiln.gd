class_name HeartKiln
extends HeartRule
## The heart of a burning mine since 0.31.0. Lava climbs after it, and beside the way stand plates
## of thin rock: he breaks one, and the lava runs off there. Now and then the heart flares, and who
## pulls it while it does strains the cable. See JourneyForge.

## Ticks the lava takes for a row, and rows it starts under the heart.
const CLIMBS: int = 30
const UNDER: float = 7.0
const STRAIN: float = 1.1
## Rows between two plates, ticks he pushes against one, rows the lava falls and ticks it stays.
const APART: int = 9
const BREAKS: int = 34
const FALLS: float = 6.0
const STAYS: int = 150
## Ticks from one flare to the next, those it warns, those it burns, and what a pull costs then.
const EVERY: int = 330
const WARNS: int = 60
const BURNS: int = 66
const FLARE: float = 0.8
const PULLS: float = 0.05
## Three times the lava breaks in under him and the heart does not move on until so many plates are
## broken: rows from the bottom, rows between two, plates, ticks for one, and the wrong side.
const FIRST: int = 10
const APART_STOPS: int = 13
const STOPS: int = 3
const PLATES: int = 4
const HARDER: int = 44
const SURGE: int = 15
const LEADS: float = 2.6
const WRONG: float = 0.26

## Row of the plate that comes next and its side; how far it is broken.
var plate: int = -1
var side: int = 1
var broken: int = 0
var clock: int = 0
## Stops behind him, and the plates that are left of this one: 0 while nothing holds him.
var past: int = 0
var holds: int = 0

var _row: float = -1.0
var _held: int = 0
var _next: int = -1
var _wrong: int = 0


func is_warning() -> bool:
	return clock >= EVERY - WARNS - BURNS and clock < EVERY - BURNS


func burns() -> bool:
	return clock >= EVERY - BURNS


func is_at_plate(sim: MineSim) -> bool:
	return plate >= 0 and absi(sim.cell.y - plate) <= 1


func breaks_at() -> int:
	return HARDER if holds > 0 else BREAKS


## He pushes to a side. True when he stands for it.
func push(sim: MineSim, way: int) -> bool:
	if holds > 0 and way == -side:
		_wrong += 1
		if _wrong % 30 == 1:
			Journey.tell(sim, sim.cell, Journey.Sign.SPILLS)
			MineHeart.jerk(sim, WRONG)
	if way != side or not is_at_plate(sim):
		return holds > 0
	broken += 1
	if broken % 12 == 1:
		Journey.tell(sim, Vector2i(sim.cell.x + side, plate), Journey.Sign.CRACK)
	if broken < breaks_at():
		return true
	_leads_off(sim)
	return true


func _leads_off(sim: MineSim) -> void:
	if holds == 0:
		Journey.tell(sim, Vector2i(sim.cell.x + side, plate), Journey.Sign.CASTS, 9)
		_row = minf(_row + FALLS, float(sim.heart_home.y) + UNDER)
		_held = STAYS
		sim.count("lava_led")
		_go_on(sim)
		return
	Journey.tell(sim, Vector2i(sim.cell.x + side, plate), Journey.Sign.CASTS, holds)
	_row = minf(_row + LEADS, float(sim.heart_home.y) + UNDER)
	broken = 0
	holds -= 1
	side = side if sim.rng.chance(0.3) else -side
	if holds == 0:
		past += 1
		_held = STAYS
		_go_on(sim)
		Journey.tell(sim, sim.cell, Journey.Sign.SNAG)


## The lava breaks in, and nothing goes up before it is led off.
func _stops(sim: MineSim) -> void:
	var risen: int = sim.heart_home.y - sim.cell.y
	if holds > 0 or past >= STOPS or sim.move_left > 0 or risen < FIRST + APART_STOPS * past:
		return
	holds = PLATES
	broken = 0
	_wrong = 0
	plate = sim.cell.y
	side = -1 if sim.rng.chance(0.5) else 1
	Journey.tell(sim, sim.cell, Journey.Sign.SNAG, 1)


func _go_on(sim: MineSim) -> void:
	broken = 0
	plate = -1
	_next = sim.cell.y - APART


func tick(sim: MineSim) -> void:
	if _row < 0.0:
		_row = float(sim.heart_home.y) + UNDER
		_next = sim.cell.y - APART / 2
	_climb(sim)
	_stops(sim)
	if plate < 0 and sim.cell.y <= _next:
		plate = sim.cell.y - 2
		side = -1 if sim.rng.chance(0.5) else 1
	elif plate >= 0 and sim.cell.y < plate - 1:
		_go_on(sim)
	clock += 1
	if clock == EVERY - WARNS - BURNS:
		Journey.tell(sim, sim.cell, Journey.Sign.TUG, 1)
	elif clock == EVERY - BURNS:
		Journey.tell(sim, sim.cell, Journey.Sign.TUG, 2)
	elif clock >= EVERY:
		clock = 0


func _climb(sim: MineSim) -> void:
	if _held > 0:
		_held -= 1
	else:
		_row -= 1.0 / float(SURGE if holds > 0 else CLIMBS)
	if _row <= float(sim.cell.y) + 1.0:
		_row = float(sim.cell.y) + 1.0
		sim.count("lava_at_him")
		MineHeart.jerk(sim, STRAIN / float(Loadout.TICKS_PER_SECOND))


func pull(_sim: MineSim) -> float:
	return FLARE if burns() else PULLS


func beat(_sim: MineSim) -> void:
	pass


func blast(sim: MineSim, at: Vector2i) -> void:
	if at.y >= sim.cell.y:
		_held = HeartTable.LAVA_HOLD
		sim.count("lava_held")


func lava_row() -> float:
	return _row


func save() -> Array:
	return [snappedf(_row, 0.001), _held, _next, plate, side, broken, clock, past, holds]


func restore(saved: Array) -> void:
	if saved.size() != 9:
		return
	_row = clampf(Loose.number(saved[0]), -1.0, float(MineWorld.HEIGHT))
	_held = clampi(Loose.whole(saved[1]), 0, HeartTable.LAVA_HOLD)
	_next = clampi(Loose.whole(saved[2]), -1, MineWorld.HEIGHT)
	plate = clampi(Loose.whole(saved[3]), -1, MineWorld.HEIGHT)
	side = -1 if Loose.whole(saved[4]) < 0 else 1
	broken = clampi(Loose.whole(saved[5]), 0, BREAKS - 1)
	clock = clampi(Loose.whole(saved[6]), 0, EVERY - 1)
	past = clampi(Loose.whole(saved[7]), 0, STOPS)
	holds = clampi(Loose.whole(saved[8]), 0, PLATES)
