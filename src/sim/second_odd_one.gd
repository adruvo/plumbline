class_name SecondOddOne
extends JourneySecond
## Faulted, the balance: both halves lie in their pans, but the great beam hangs askew. One of eight
## weights is false, and it looks like all the others. The small scales tell him which, and he
## throws it down the shaft.

enum { HANGS = -1, GONE = 2 }

const MANY: int = 8
const ROW: int = 2
## Where the weights hang, from the left edge of the hall, and the cells of the small pans.
const SPOTS: PackedInt32Array = [3, 5, 7, 9, 17, 19, 21, 23]
const PANS: Array[Vector2i] = [Vector2i(11, 5), Vector2i(15, 5)]
const SHAFT_AT: Vector2i = Vector2i(13, 11)
const LIFTS: int = 12
## How many the bot lays into the pans before it knows.
const WEIGHS: int = 6

var odd: int = 0
## Where each of them is: HANGS, a pan, or GONE. held: the one in his hands, -1 for none.
var lies: PackedInt32Array = PackedInt32Array()
var held: int = -1

var _still: int = 0
var _armed: bool = true


func _init() -> void:
	lies.resize(MANY)
	lies.fill(HANGS)


func kind() -> int:
	return Kind.ODD_ONE


func begin(sim: MineSim, _way: Journey) -> void:
	odd = sim.rng.range_int(0, MANY - 1)


## How much more the left pan weighs.
func apart() -> int:
	var sum: int = 0
	for one: int in MANY:
		if lies[one] == 0 or lies[one] == 1:
			sum += (2 if one == odd else 1) * (1 if lies[one] == 0 else -1)
	return sum


func update(sim: MineSim, way: Journey) -> bool:
	var stands: bool = sim.move_left == 0 and way.wish == Vector2i.ZERO and not sim.reeling
	_still = _still + 1 if stands else 0
	var off: Vector2i = sim.cell - way.places[number]
	var pan: int = PANS.find(off)
	var hook: int = SPOTS.find(off.x) if off.y == ROW else -1
	var throws: bool = held >= 0 and off == SHAFT_AT
	if pan < 0 and hook < 0 and not throws:
		_armed = true
		return false
	if _still < LIFTS or not _armed:
		return false
	_still = 0
	_armed = false
	if throws:
		return _throw(sim)
	if held < 0:
		held = lies.rfind(pan) if pan >= 0 else (hook if lies[hook] == HANGS else -1)
		if held >= 0:
			lies[held] = GONE
			_tell(sim, sim.cell, Journey.Second.TAKES)
		return false
	lies[held] = pan if pan >= 0 else HANGS
	held = -1
	_tell(sim, sim.cell, Journey.Second.LAYS, absi(apart()))
	return false


func _throw(sim: MineSim) -> bool:
	var right: bool = held == odd
	held = -1
	_tell(sim, sim.cell, Journey.Second.HIT if right else Journey.Second.FAILS)
	if not right:
		# It was a good one. All of them hang there again, and another is the false one.
		lies.fill(HANGS)
		odd = sim.rng.range_int(0, MANY - 1)
	return right


func leaves(_sim: MineSim, _way: Journey) -> void:
	if held >= 0:
		lies[held] = HANGS
		held = -1


## Some of the good ones against each other, then he knows it: as fast as somebody who thinks.
func goal(_sim: MineSim, way: Journey) -> Vector2i:
	var corner: Vector2i = way.places[number]
	if not _armed:
		return corner + Vector2i(13, 4)
	var laid: int = lies.count(0) + lies.count(1)
	if held == odd:
		return corner + SHAFT_AT
	if held >= 0:
		return corner + PANS[laid % 2]
	for one: int in MANY:
		if laid < WEIGHS and one != odd and lies[one] == HANGS:
			return corner + Vector2i(SPOTS[one], ROW)
	return corner + Vector2i(SPOTS[odd], ROW)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(0, 1)


func save() -> Dictionary:
	return {"odd": odd, "lies": Array(lies)}


func restore(data: Dictionary) -> void:
	odd = clampi(Loose.whole(data.get("odd", 0)), 0, MANY - 1)
	var all: Array = Loose.list(data.get("lies", []))
	for one: int in mini(all.size(), MANY):
		var where: int = Loose.whole(all[one])
		lies[one] = where if where == 0 or where == 1 else HANGS
