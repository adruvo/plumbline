class_name SecondTowers
extends JourneySecond
## Iron, the lanes that turn, and then: plates lie ready, and he builds two towers of them. A plate
## holds only on one of the other pole. He has two to choose from, and looks ahead.

const MANY: int = 14
const TAKES: int = 9
const ROW: int = 14
const TOWERS: PackedInt32Array = [4, 12]
const PILES: PackedInt32Array = [7, 9]
const HEIGHT: int = 7

## Poles of the plates in each tower from the bottom up, those that lie ready, and the one in his
## hands: 0 for none.
var towers: Array[PackedInt32Array] = [PackedInt32Array([1]), PackedInt32Array([1])]
var ready_ones: PackedInt32Array = PackedInt32Array([1, -1])
var held: int = 0
var built: int = 0

var _still: int = 0


func kind() -> int:
	return Kind.TOWERS


func top(tower: int) -> int:
	return towers[tower][-1]


func update(sim: MineSim, way: Journey) -> bool:
	var stands: bool = sim.move_left == 0 and way.wish == Vector2i.ZERO and not sim.reeling
	_still = _still + 1 if stands else 0
	var cell: Vector2i = sim.cell - way.places[number]
	if _still != TAKES or cell.y != ROW:
		return false
	var pile: int = PILES.find(cell.x)
	var tower: int = TOWERS.find(cell.x)
	if held == 0 and pile >= 0:
		held = ready_ones[pile]
		ready_ones[pile] = 1 if sim.rng.chance(0.5) else -1
		_tell(sim, sim.cell, Journey.Second.TAKES)
	elif held != 0 and tower >= 0:
		return _lay(sim, tower)
	return false


func _lay(sim: MineSim, tower: int) -> bool:
	if top(tower) == held:
		# It springs off and takes the topmost one along.
		if towers[tower].size() > 1:
			towers[tower].remove_at(towers[tower].size() - 1)
			built = maxi(built - 1, 0)
		held = 0
		_tell(sim, sim.cell, Journey.Second.FAILS)
		return false
	towers[tower].append(held)
	held = 0
	built += 1
	_tell(sim, sim.cell, Journey.Second.HIT, built)
	if towers[tower].size() > HEIGHT:
		towers[tower] = towers[tower].slice(-1)
	return built >= Journey.eased(sim, MANY)


## The plate that leaves the two towers different after it, if there is one.
func goal(sim: MineSim, way: Journey) -> Vector2i:
	var corner: Vector2i = way.places[number]
	if sim.cell.y < corner.y + ROW - 2:
		return (way as JourneyPoles).way_down(number)
	if held != 0:
		var tower: int = 0 if top(0) != held else 1
		return corner + Vector2i(TOWERS[tower], ROW)
	for pile: int in PILES.size():
		if top(0) != ready_ones[pile] or top(1) != ready_ones[pile]:
			return corner + Vector2i(PILES[pile], ROW)
	return corner + Vector2i(PILES[0], ROW)


func press(sim: MineSim, way: Journey) -> Vector2i:
	return Vector2i.DOWN if sim.cell.y < way.places[number].y + ROW - 2 else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(built, MANY)


func save() -> Dictionary:
	return {
		"left": Array(towers[0]),
		"right": Array(towers[1]),
		"ready": Array(ready_ones),
		"held": held,
		"built": built
	}


static func _poles(value: Variant, least: int) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for one: Variant in Loose.list(value).slice(0, HEIGHT):
		found.append(-1 if Loose.whole(one) < 0 else 1)
	while found.size() < least:
		found.append(1)
	return found


func restore(data: Dictionary) -> void:
	towers = [_poles(data.get("left", []), 1), _poles(data.get("right", []), 1)]
	ready_ones = _poles(data.get("ready", []), PILES.size()).slice(0, PILES.size())
	held = signi(Loose.whole(data.get("held", 0)))
	built = clampi(Loose.whole(data.get("built", 0)), 0, MANY)
