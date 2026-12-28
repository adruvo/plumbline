class_name SecondLadle
extends JourneySecond
## Burning, the first mould, and then: the roof drips. He is the ladle: he catches the drops, and
## three of them he carries to the mould.

const MANY: int = 18
const HOLDS: int = 3
const FALL: int = 11
const EVERY: int = 78
const MOST: int = 3
const ROW: int = 9
## Ticks he needs for a cell, for the bot.
const WALK: int = 8

## Column in the place and ticks of every drop that falls, how many are in the ladle and how many
## in the mould.
var drops: Array[Vector2i] = []
var held: int = 0
var brought: int = 0
var clock: int = 0


func kind() -> int:
	return Kind.LADLE


## The cell a drop is in.
func cell_of(way: Journey, drop: Vector2i) -> Vector2i:
	return way.places[number] + Vector2i(drop.x, 1 + drop.y / FALL)


## Where he empties it: beside the mould.
func tip(way: Journey) -> Vector2i:
	return way.marked(number, "m")[0] + Vector2i(-1, 1)


func update(sim: MineSim, way: Journey) -> bool:
	if clock % EVERY == 0 and drops.size() < MOST:
		_drip(sim, way)
	clock += 1
	var still: Array[Vector2i] = []
	for drop: Vector2i in drops:
		var next: Vector2i = drop + Vector2i(0, 1)
		var at: Vector2i = cell_of(way, next)
		if at == sim.cell and held < HOLDS:
			held += 1
			_tell(sim, at, Journey.Second.TAKES, held)
		elif at.y > (way as JourneyForge).floor_of(number):
			_tell(sim, at, Journey.Second.MISSES)
		else:
			still.append(next)
	drops = still
	if held > 0 and sim.cell == tip(way):
		brought += held
		held = 0
		_tell(sim, sim.cell + Vector2i.RIGHT, Journey.Second.HIT, brought)
	return brought >= Journey.eased(sim, MANY)


func _drip(sim: MineSim, way: Journey) -> void:
	for turn: int in 8:
		var column: int = sim.rng.range_int(3, 12)
		var near: bool = false
		for drop: Vector2i in drops:
			near = near or absi(drop.x - column) < 3
		if not near:
			drops.append(Vector2i(column, 0))
			_tell(sim, way.places[number] + Vector2i(column, 1), Journey.Second.COMES)
			return


func goal(sim: MineSim, way: Journey) -> Vector2i:
	if held >= HOLDS or held + brought >= Journey.eased(sim, MANY):
		return tip(way)
	var best: Vector2i = way.places[number] + Vector2i(8, ROW)
	var least: int = 1 << 20
	for drop: Vector2i in drops:
		var at: Vector2i = cell_of(way, drop)
		var row: int = maxi(way.places[number].y + ROW, at.y + 2)
		var last: int = (way as JourneyForge).floor_of(number)
		var spot: Vector2i = Vector2i(at.x, mini(row, last))
		var far: int = (absi(sim.cell.x - spot.x) + absi(sim.cell.y - spot.y)) * WALK
		var time: int = (last - at.y) * FALL
		if far < time and time < least:
			least = time
			best = spot
	return best


func progress(_way: Journey) -> Vector2i:
	return Vector2i(brought + held, MANY)


func save() -> Dictionary:
	return {"held": held, "brought": brought}


func restore(data: Dictionary) -> void:
	held = clampi(Loose.whole(data.get("held", 0)), 0, HOLDS)
	brought = clampi(Loose.whole(data.get("brought", 0)), 0, MANY)
