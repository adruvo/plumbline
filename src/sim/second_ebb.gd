class_name SecondEbb
extends JourneySecond
## Burning, the cold way, and then: the lava comes up from below. He runs from it, and what it
## leaves when it goes is a new floor with new ore. He takes that before it comes again.

const MANY: int = 14
## Ticks from one flood to the next, and how many of them the lava is in the place.
const PERIOD: int = 600
const FLOOD: int = 270
const ROWS: float = 9.5
const LUMPS: int = 4
const SAFE: int = 3
const HURTS: int = 40
const WALK: int = 9

## Cells of the place with a lump, ticks of this tide and the lumps he has.
var lumps: Array[Vector2i] = []
var clock: int = 0
var taken: int = 0


func kind() -> int:
	return Kind.EBB


## Rows of lava over the floor.
func height() -> float:
	return sin(float(clock) / float(FLOOD) * PI) * ROWS if clock < FLOOD else 0.0


## The highest row the lava is in now.
func surface(way: Journey) -> float:
	return float((way as JourneyForge).floor_of(number)) + 1.0 - height()


func update(sim: MineSim, way: Journey) -> bool:
	clock = (clock + 1) % PERIOD
	if clock == PERIOD - 80:
		_tell(sim, sim.cell, Journey.Second.WARNS)
	elif clock == 0:
		lumps.clear()
		_tell(sim, sim.cell, Journey.Second.RUNS)
	elif clock == FLOOD:
		_lay(sim, way)
	if clock < FLOOD:
		if float(sim.cell.y) + 0.5 > surface(way) and clock % HURTS == 0:
			LavaFlow.burn(sim)
			taken = maxi(taken - 1, 0)
			_tell(sim, sim.cell, Journey.Second.FAILS)
		return false
	var off: Vector2i = sim.cell - way.places[number]
	if not lumps.has(off):
		return false
	lumps.erase(off)
	taken += 1
	_tell(sim, sim.cell, Journey.Second.HIT, taken)
	if sim.cargo_count() < sim.gear.bag_size:
		var ore: int = Tiles.ore_index(RoomTable.GOOD_ORE[number + 1])
		sim.cargo[ore] += 1
		sim.emit(MineSim.Ev.ORE, sim.cell, ore)
	return taken >= Journey.eased(sim, MANY)


func _lay(sim: MineSim, way: Journey) -> void:
	var row: int = (way as JourneyForge).floor_of(number) - way.places[number].y
	for turn: int in 40:
		var at: Vector2i = Vector2i(sim.rng.range_int(4, 14), row - sim.rng.range_int(0, 2))
		var cell: Vector2i = way.places[number] + at
		if lumps.size() < LUMPS and not lumps.has(at) and not sim.world.is_solid(cell.x, cell.y):
			lumps.append(at)
	_tell(sim, way.places[number] + Vector2i(9, row), Journey.Second.LAYS)


func goal(sim: MineSim, way: Journey) -> Vector2i:
	var safe: Vector2i = way.places[number] + Vector2i(9, SAFE)
	if clock < FLOOD:
		# On the way down again behind the lava.
		var row: int = int(surface(way)) - 3
		return Vector2i(safe.x, maxi(row, safe.y)) if clock > FLOOD / 2 else safe
	var best: Vector2i = safe
	var least: int = PERIOD - clock - (sim.cell.y - safe.y) * WALK
	for lump: Vector2i in lumps:
		var cell: Vector2i = way.places[number] + lump
		var far: int = (absi(cell.x - sim.cell.x) + absi(cell.y - sim.cell.y)) * WALK
		if far < least:
			least = far
			best = cell
	return best


func progress(_way: Journey) -> Vector2i:
	return Vector2i(taken, MANY)


func save() -> Dictionary:
	return {"taken": taken}


func restore(data: Dictionary) -> void:
	taken = clampi(Loose.whole(data.get("taken", 0)), 0, MANY)
