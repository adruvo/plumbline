class_name JourneyStones
extends RefCounted
## The third pair of scales of the Faulted mine: stones with their weight on them instead of ore.
## He carries them one by one into the lighter pan until both are the same to the last grain, and he
## may take one out again. See JourneyScales.

const PLACE: int = 2
## Where they lie, from the corner of the place.
const SPOTS: Array[Vector2i] = [
	Vector2i(4, 4),
	Vector2i(5, 4),
	Vector2i(6, 6),
	Vector2i(7, 6),
	Vector2i(10, 6),
	Vector2i(11, 4),
	Vector2i(12, 4)
]
const HEAVIEST: int = 9
## How many of them are right, and with somebody who knows it.
const RIGHT: int = 4
const EASED: int = 3
## Ticks he has to stand still to lift one, and to take one out of the pan.
const LIFTS: int = 12
const TAKES: int = 50

## Weight of the stone at each spot, 0 for one that is not there, the one in his hands and where he
## had it from, and the spots of those in the pan.
var weights: PackedInt32Array = PackedInt32Array()
var lies: PackedInt32Array = PackedInt32Array()
var held: int = -1
var laid: PackedInt32Array = PackedInt32Array()
var need: int = 0

## Spots of the fewest stones that make it level.
var _answer: PackedInt32Array = PackedInt32Array()
var _still: int = 0
## He has to step off the pan before he can take one out of it.
var _armed: bool = false


## The same stones in the same mine, and none of so many is one too many.
func deal(world_seed: int, many: int) -> void:
	# They can be shared out into two halves of the same weight as well, see SecondSmallPans.
	for round: int in 200:
		_draw(SimRng.new(world_seed * 41 + round), many)
		_answer = _find()
		var halves: PackedInt32Array = SecondSmallPans.half_of(weights, _answer)
		if _answer.size() == many and not halves.is_empty():
			return


func _draw(rng: SimRng, many: int) -> void:
	var pool: PackedInt32Array = PackedInt32Array(range(1, HEAVIEST + 1))
	weights.clear()
	lies.clear()
	for spot: int in SPOTS.size():
		var pick: int = rng.pick_index(pool.size())
		weights.append(pool[pick])
		pool.remove_at(pick)
		lies.append(1)
	need = 0
	var spots: Array = range(SPOTS.size())
	for one: int in many:
		var pick: int = rng.pick_index(spots.size())
		var spot: int = spots[pick]
		need += weights[spot]
		spots.remove_at(pick)


func has() -> int:
	var sum: int = 0
	for spot: int in laid:
		sum += weights[spot]
	return sum


## off: his cell from the corner of the place. on_pan: he stands on the lighter pan. Returns the
## sign of what he did, -1 for nothing.
func update(off: Vector2i, on_pan: bool, stands: bool) -> int:
	_armed = _armed or not on_pan
	_still = _still + 1 if stands else 0
	if on_pan and held >= 0 and _still >= LIFTS:
		laid.append(held)
		held = -1
		_armed = false
		_still = 0
		return Journey.Sign.LEVEL if has() == need else Journey.Sign.PIECE
	if on_pan and held < 0 and _armed and _still >= TAKES and has() != need and not laid.is_empty():
		held = laid[-1]
		laid.remove_at(laid.size() - 1)
		_armed = false
		_still = 0
		return Journey.Sign.LIFTS
	var spot: int = SPOTS.find(off)
	if spot >= 0 and held < 0 and lies[spot] > 0 and _still >= LIFTS:
		lies[spot] = 0
		held = spot
		_still = 0
		return Journey.Sign.LIFTS
	return -1


## What he had in his hands lies where it lay before.
func let_go() -> void:
	if held >= 0:
		lies[held] = 1
		held = -1


## The stones that make it level together: a guide knows them.
func answer() -> PackedInt32Array:
	return _answer


func _find() -> PackedInt32Array:
	var best: PackedInt32Array = PackedInt32Array()
	for mask: int in 1 << SPOTS.size():
		var sum: int = 0
		var some: PackedInt32Array = PackedInt32Array()
		for spot: int in SPOTS.size():
			if mask & (1 << spot):
				sum += weights[spot]
				some.append(spot)
		if sum == need and (best.is_empty() or some.size() < best.size()):
			best = some
	return best


## The spot he goes to next, -1 when what he has belongs into the pan or all of it is there.
func next() -> int:
	if held >= 0:
		return -1
	for spot: int in answer():
		if not laid.has(spot):
			return spot
	return -1


func save() -> Dictionary:
	return {
		"weights": Array(weights),
		"lies": Array(lies),
		"held": held,
		"laid": Array(laid),
		"need": need,
	}


func restore(source: Variant) -> void:
	var data: Dictionary = Loose.dict(source)
	weights = Loose.amounts(data.get("weights", []), SPOTS.size())
	lies = Loose.amounts(data.get("lies", []), SPOTS.size())
	if weights.has(0):
		deal(0, RIGHT)
		return
	held = clampi(Loose.whole(data.get("held", -1)), -1, SPOTS.size() - 1)
	need = Loose.whole(data.get("need", 0))
	_answer = _find()
	laid.clear()
	for spot: Variant in Loose.list(data.get("laid", [])):
		laid.append(clampi(Loose.whole(spot), 0, SPOTS.size() - 1))
