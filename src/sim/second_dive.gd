class_name SecondDive
extends JourneySecond
## Drowned, the tub: it is full, and the stoppers lie at the bottom of it. He pulls them out one by
## one, with the breath he takes along. An empty bag lifts him off, a full one lets him sink.

const SPOTS: PackedInt32Array = [5, 8, 11, 6]
const ROW: int = 15
## Ticks every stopper asks for, and ticks of breath he has.
const PULLS: PackedInt32Array = [150, 210, 270, 330]
const BREATH: int = 400
const FILLS: int = 5
## Rows the water falls with each.
const FALLS: float = 1.5

var breath: int = BREATH
var pulled: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])

var _gasps: bool = false


func kind() -> int:
	return Kind.DIVE


func begin(_sim: MineSim, way: Journey) -> void:
	(way as JourneyLocks).levels[0] = JourneyLocks.full(0)


func out(sim: MineSim) -> int:
	var many: int = 0
	for spot: int in SPOTS.size():
		many += 1 if pulled[spot] >= Journey.eased(sim, PULLS[spot]) else 0
	return many


func spot_at(way: Journey, spot: int) -> Vector2i:
	return way.places[number] + Vector2i(SPOTS[spot], ROW)


func is_under(sim: MineSim, way: Journey) -> bool:
	return sim.cell.y > (way as JourneyLocks).surface(0)


func update(sim: MineSim, way: Journey) -> bool:
	var locks: JourneyLocks = way as JourneyLocks
	if not is_under(sim, way):
		breath = mini(breath + FILLS, BREATH)
		_gasps = _gasps and breath < BREATH / 2
	else:
		breath = maxi(breath - 1, 0)
		if breath == 0 and not _gasps:
			_gasps = true
			_tell(sim, sim.cell, Journey.Second.FAILS)
		elif breath % 60 == 0 and breath < 200:
			_tell(sim, sim.cell, Journey.Second.WARNS)
	var had: int = out(sim)
	if way.wish.y > 0 and not _gasps:
		for spot: int in SPOTS.size():
			if sim.cell == spot_at(way, spot) and pulled[spot] < Journey.eased(sim, PULLS[spot]):
				pulled[spot] += 1
				if sim.ticks % 30 == 0:
					_tell(sim, sim.cell, Journey.Second.RUNS)
	var now: int = out(sim)
	if now > had:
		_tell(sim, sim.cell, Journey.Second.HIT, now)
	var wanted: float = JourneyLocks.full(0) - FALLS * float(now)
	locks.levels[0] = move_toward(locks.levels[0], wanted, SECOND)
	return now == SPOTS.size()


## Out of breath: the water takes him up, whatever he presses.
func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	if not _gasps or sim.move_left > 0 or not is_under(sim, way):
		# He holds on to a stopper.
		return way.wish.y > 0 and sim.cell.y == way.places[number].y + ROW
	return Journey.slide(sim, sim.cell + Vector2i.UP, 7)


func goal(sim: MineSim, way: Journey) -> Vector2i:
	var up: Vector2i = Vector2i(sim.cell.x, (way as JourneyLocks).surface(0) - 1)
	var under: bool = is_under(sim, way)
	var rows: int = sim.cell.y - up.y
	if (under and breath < 60 + rows * 9) or (not under and breath < BREATH - 10):
		return up
	for spot: int in SPOTS.size():
		if pulled[spot] < Journey.eased(sim, PULLS[spot]):
			return spot_at(way, spot)
	return up


func press(sim: MineSim, way: Journey) -> Vector2i:
	return Vector2i.DOWN if is_under(sim, way) else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	var many: int = 0
	for spot: int in SPOTS.size():
		many += 1 if pulled[spot] >= PULLS[spot] * 2 / 3 else 0
	return Vector2i(many, SPOTS.size())


func next() -> int:
	return Kind.PEARLS


func save() -> Dictionary:
	return {"breath": breath, "pulled": Array(pulled)}


func restore(data: Dictionary) -> void:
	breath = clampi(Loose.whole(data.get("breath", BREATH)), 0, BREATH)
	pulled = Loose.amounts(data.get("pulled", []), SPOTS.size())
