class_name SecondValves
extends JourneySecond
## Living, the choir: two valves of skin stand across the place, and each opens on its own beat. He
## goes from one side to the other and back, through one and then through the other.

const MANY: int = 12
const PERIOD: int = 210
const OPEN: int = 62
const WARNS: int = 26
## Columns of the valves, and the tick each of them opens in.
const COLUMNS: PackedInt32Array = [6, 12]
const OPENS: PackedInt32Array = [0, 96]
const ENDS: PackedInt32Array = [4, 14]
const ROW: int = 6
const LOSES: int = 1

## The side he has to get to (0 left, 1 right), ticks of the beat, and the ways he has made.
var side: int = 1
var clock: int = 0
var made: int = 0


func kind() -> int:
	return Kind.VALVES


func begin(sim: MineSim, way: Journey) -> void:
	side = 0 if sim.cell.x - way.places[number].x > 9 else 1


## Ticks since this valve opened, more than OPEN while it is shut.
func since(valve: int) -> int:
	return posmod(clock - OPENS[valve], PERIOD)


func is_open(valve: int) -> bool:
	return since(valve) < OPEN


func update(sim: MineSim, way: Journey) -> bool:
	clock = (clock + 1) % PERIOD
	var column: int = sim.cell.x - way.places[number].x
	for valve: int in COLUMNS.size():
		var at: Vector2i = way.places[number] + Vector2i(COLUMNS[valve], ROW)
		if since(valve) == 0:
			_tell(sim, at, Journey.Second.COMES)
		elif since(valve) == OPEN:
			_tell(sim, at, Journey.Second.TURNS)
			if column == COLUMNS[valve]:
				_squeezed(sim)
	if column == ENDS[side]:
		made += 1
		side = 1 - side
		_tell(sim, sim.cell, Journey.Second.HIT, made)
	return made >= Journey.eased(sim, MANY)


## It shuts on him and throws him back.
func _squeezed(sim: MineSim) -> void:
	made = maxi(made - LOSES, 0)
	_tell(sim, sim.cell, Journey.Second.FAILS)
	var back: Vector2i = sim.cell + Vector2i(-1 if side == 1 else 1, 0)
	if not sim.world.is_solid(back.x, back.y):
		Journey.slide(sim, back, 8)


## Nobody gets through one that is shut.
func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	var valve: int = COLUMNS.find(sim.cell.x + way.wish.x - way.places[number].x)
	var here: bool = COLUMNS.has(sim.cell.x - way.places[number].x)
	return way.wish.x != 0 and valve >= 0 and not here and not is_open(valve)


func goal(sim: MineSim, way: Journey) -> Vector2i:
	var corner: Vector2i = way.places[number]
	var column: int = sim.cell.x - corner.x
	var step: int = 1 if side == 1 else -1
	var order: PackedInt32Array = [0, 1] if side == 1 else [1, 0]
	for valve: int in order:
		var ahead: int = (COLUMNS[valve] - column) * step
		if ahead <= 0:
			continue
		var gate: Vector2i = corner + Vector2i(COLUMNS[valve] - step, ROW)
		if ahead == 1 and sim.cell.y == gate.y and since(valve) < OPEN - 30:
			return corner + Vector2i(COLUMNS[valve] + step, ROW)
		return gate
	return corner + Vector2i(ENDS[side], ROW)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(made, MANY)


func next() -> int:
	return Kind.NERVES


func save() -> Dictionary:
	return {"side": side, "clock": clock, "made": made}


func restore(data: Dictionary) -> void:
	side = clampi(Loose.whole(data.get("side", 1)), 0, 1)
	clock = clampi(Loose.whole(data.get("clock", 0)), 0, PERIOD - 1)
	made = clampi(Loose.whole(data.get("made", 0)), 0, MANY)
