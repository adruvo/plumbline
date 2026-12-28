class_name SecondLever
extends JourneySecond
## Faulted, second scales, and then: a beam with three hooks at each side. Something hangs on the
## left, and he hangs weights on the right. The further out one hangs, the more it does.

## What hangs on the left in every round: its weight, and the hook it is on.
const LOADS: Array[Vector2i] = [
	Vector2i(1, 2),
	Vector2i(3, 1),
	Vector2i(2, 3),
	Vector2i(4, 2),
	Vector2i(5, 1),
	Vector2i(5, 2),
	Vector2i(7, 2),
	Vector2i(4, 3)
]
const ROW: int = 4
## Columns from the middle to the first hook and to the next one.
const FIRST: int = 2
const STEP: int = 1
const HOOKS: int = 3
## Where his weights of 1, 2 and 3 lie, from the corner of the place.
const RACKS: Array[Vector2i] = [Vector2i(4, 1), Vector2i(8, 1), Vector2i(12, 1)]
const TAKES: int = 9
const HOLDS: int = 40

var round_at: int = 0
## The weight on every hook of the right side, 0 for none, and the one in his hands.
var hung: PackedInt32Array = PackedInt32Array([0, 0, 0])
var held: int = 0

var _still: int = 0
var _level: int = 0


func kind() -> int:
	return Kind.LEVER


func load_now() -> Vector2i:
	return LOADS[mini(round_at, LOADS.size() - 1)]


static func hook_at(way: Journey, place: int, side: int, hook: int) -> Vector2i:
	return way.places[place] + Vector2i(8 + side * (FIRST + STEP * hook), ROW)


## How much more the left side does.
func apart() -> int:
	var sum: int = load_now().x * load_now().y
	for hook: int in HOOKS:
		sum -= hung[hook] * (hook + 1)
	return sum


func update(sim: MineSim, way: Journey) -> bool:
	_carry(sim, way)
	if apart() < 0:
		hung.fill(0)
		_tell(sim, sim.cell, Journey.Second.FAILS)
	_level = _level + 1 if apart() == 0 else 0
	if _level < HOLDS:
		return false
	_level = 0
	round_at += 1
	hung.fill(0)
	held = 0
	_tell(sim, hook_at(way, number, 1, 1), Journey.Second.HIT, round_at)
	return round_at >= Journey.eased(sim, LOADS.size())


func _carry(sim: MineSim, way: Journey) -> void:
	var stands: bool = sim.move_left == 0 and way.wish == Vector2i.ZERO and not sim.reeling
	_still = _still + 1 if stands else 0
	if _still < TAKES or _level > 0:
		return
	var rack: int = RACKS.find(sim.cell - way.places[number])
	if rack >= 0 and held != rack + 1:
		held = rack + 1
		_tell(sim, sim.cell, Journey.Second.TAKES)
	for hook: int in HOOKS:
		if held > 0 and hung[hook] == 0 and sim.cell == hook_at(way, number, 1, hook):
			hung[hook] = held
			held = 0
			_tell(sim, sim.cell, Journey.Second.LAYS)


## The free hook and the weight that do most of what is missing without doing too much.
func _best(weight: int) -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	for hook: int in HOOKS:
		for one: int in range(1, 4):
			var does: int = one * (hook + 1)
			if hung[hook] == 0 and does <= apart() and does > best.x * (best.y + 1):
				if weight == 0 or weight == one:
					best = Vector2i(one, hook)
	return best


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	if apart() == 0:
		return way.places[number] + Vector2i(8, 3)
	var best: Vector2i = _best(held)
	if held > 0 and best.x > 0:
		return hook_at(way, number, 1, best.y)
	return way.places[number] + RACKS[maxi(_best(0).x, 1) - 1]


func progress(_way: Journey) -> Vector2i:
	return Vector2i(round_at, LOADS.size())


func save() -> Dictionary:
	return {"round": round_at, "hung": Array(hung)}


func restore(data: Dictionary) -> void:
	round_at = clampi(Loose.whole(data.get("round", 0)), 0, LOADS.size() - 1)
	hung = Loose.amounts(data.get("hung", []), HOOKS)
	for hook: int in HOOKS:
		hung[hook] = mini(hung[hook], 3)
