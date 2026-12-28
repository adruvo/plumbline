class_name SecondSmallPans
extends JourneySecond
## Faulted, the stones: a small pair of scales hangs on the great beam. What lay in the one pan has
## to be shared out now, so that both small pans weigh the same.

## Cells of the small pans from the corner of the place.
const PANS: Array[Vector2i] = [Vector2i(6, 2), Vector2i(10, 2)]
const TAKES: int = 16

## The small pan every stone lies in by its spot: 0 and 1, -1 in the great one, and the one in his
## hands.
var shares: Dictionary[int, int] = {}
var held: int = -1

var _still: int = 0
var _armed: bool = true


func kind() -> int:
	return Kind.SMALL_PANS


## Two shares of the same weight, as spots of the one: empty when these stones cannot be shared.
static func half_of(weights: PackedInt32Array, laid: PackedInt32Array) -> PackedInt32Array:
	var sum: int = 0
	for spot: int in laid:
		sum += weights[spot]
	for mask: int in 1 << laid.size():
		var half: PackedInt32Array = PackedInt32Array()
		var weighs: int = 0
		for at: int in laid.size():
			if mask & (1 << at):
				half.append(laid[at])
				weighs += weights[laid[at]]
		if weighs * 2 == sum:
			return half
	return PackedInt32Array()


func begin(_sim: MineSim, way: Journey) -> void:
	for spot: int in (way as JourneyScales).stones.laid:
		shares[spot] = -1


func weight(way: Journey, pan: int) -> int:
	var sum: int = 0
	for spot: int in shares:
		sum += (way as JourneyScales).stones.weights[spot] if shares[spot] == pan else 0
	return sum


func update(sim: MineSim, way: Journey) -> bool:
	var stands: bool = sim.move_left == 0 and (way.wish == Vector2i.ZERO) and not sim.reeling
	_still = _still + 1 if stands else 0
	var pan: int = PANS.find(sim.cell - way.places[number])
	var great: bool = (way as JourneyScales).pan_at(number, sim.cell) == _side(sim, way)
	_armed = _armed or (pan < 0 and not great)
	if _still < TAKES or not _armed or (pan < 0 and not great):
		return false
	_still = 0
	_armed = false
	if held >= 0:
		shares[held] = pan if pan >= 0 else -1
		held = -1
		_tell(sim, sim.cell, Journey.Second.LAYS, absi(weight(way, 0) - weight(way, 1)))
		return _is_shared(way)
	for spot: int in shares:
		if shares[spot] == pan:
			held = spot
			_tell(sim, sim.cell, Journey.Second.TAKES)
			break
	return false


## The side of the great pan with his stones.
func _side(sim: MineSim, way: Journey) -> int:
	return (way as JourneyScales).stone_side(sim)


func _is_shared(way: Journey) -> bool:
	return held < 0 and not shares.values().has(-1) and weight(way, 0) == weight(way, 1)


func leaves(_sim: MineSim, _way: Journey) -> void:
	if held >= 0:
		shares[held] = -1
		held = -1


func goal(sim: MineSim, way: Journey) -> Vector2i:
	var stones: JourneyStones = (way as JourneyScales).stones
	var half: PackedInt32Array = half_of(stones.weights, PackedInt32Array(shares.keys()))
	if not _armed:
		return Vector2i(Journey.SHAFT, way.places[number].y + 3)
	if held >= 0:
		return way.places[number] + PANS[0 if half.has(held) else 1]
	return Vector2i(Journey.SHAFT + _side(sim, way) * 6, way.area(number).end.y - 2)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(shares.size() - shares.values().count(-1), shares.size())


func next() -> int:
	return Kind.DRIP


func save() -> Dictionary:
	var all: Array = []
	for spot: int in shares:
		all.append([spot, shares[spot]])
	return {"shares": all}


func restore(data: Dictionary) -> void:
	for raw: Variant in Loose.list(data.get("shares", [])):
		var one: Vector2i = Loose.cell(raw, Vector2i(0, -1))
		shares[clampi(one.x, 0, JourneyStones.SPOTS.size() - 1)] = clampi(one.y, -1, 1)
