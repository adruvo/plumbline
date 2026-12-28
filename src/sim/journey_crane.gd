class_name JourneyCrane
extends RefCounted
## The crane of the last iron hall: from its cabin he drives a great magnet along the roof, lifts
## the plates off the chamber and lays them into the bays at both sides. Once he comes by with the
## heart, the magnet takes it off his hook. See JourneyPoles.

enum Load { NONE, PLATE, HEART }

const PLATES: int = 3
## Tiles from the middle to the end of its rail and to the middle of a bay, and how exactly he has
## to stop over what he wants.
const END: float = 9.0
const BAY: float = 6.5
const NEAR: float = 0.8
const WIDE: float = 1.8
## Tiles a second it gains and loses, and its fastest; slower with a plate.
const GAINS: float = 6.0
const DRAGS: float = 1.8
const FASTEST: float = 6.0
## Ticks the magnet needs down and up again.
const LOWERS: int = 100
## Where the snatched heart goes, and rows under the roof it is set down at.
const ROW: int = 3
const FLIES: float = 7.0

var at: float = 6.0
var speed: float = 0.0
var load: int = Load.NONE
## Plates that still lie on the chamber.
var left: int = PLATES
## Ticks until the magnet is up again, 0 when it is.
var lowers: int = 0
var snatched: bool = false
var gave_back: bool = false
## The cell he gets the heart back in.
var rest: Vector2i = Vector2i.ZERO


## He stands in the cabin.
func is_worked(sim: MineSim, way: JourneyPoles) -> bool:
	return way.mark_at(Journey.ROWS.size(), sim.cell) == "q"


## Nothing is left for it to lift.
func is_idle() -> bool:
	return left == 0 and load == Load.NONE and lowers == 0


## Returns true once the chamber is free.
func update(sim: MineSim, way: JourneyPoles) -> bool:
	_snatch(sim, way)
	var push: int = 0
	if is_worked(sim, way) and lowers == 0 and not is_idle():
		push = way.wish.x
		sim.count(Journey.OWN)
		if way.wish.y > 0:
			_lower(sim)
	if load == Load.HEART and lowers == 0 and not is_worked(sim, way):
		# It takes the heart to the far end and waits there.
		push = signi(roundi(FLIES - at))
	if lowers > 0:
		lowers -= 1
		if lowers == LOWERS / 2:
			_touch(sim, way)
	drive(push)
	return left == 0 and load != Load.PLATE


## It rolls on for a while after the lever is let go.
func drive(push: int) -> void:
	var second: float = 1.0 / float(Loadout.TICKS_PER_SECOND)
	speed += float(push) * GAINS * second
	speed *= 1.0 - DRAGS * second
	speed = clampf(speed, -FASTEST, FASTEST) if lowers == 0 else 0.0
	at += speed * second
	if absf(at) > END:
		at = END * signf(at)
		speed = 0.0


func _lower(_sim: MineSim) -> void:
	lowers = LOWERS


## The magnet is down.
func _touch(sim: MineSim, way: JourneyPoles) -> void:
	var place: Vector2i = way.places[Journey.ROWS.size()]
	var spot: Vector2i = Vector2i(Journey.SHAFT + roundi(at), place.y + 11)
	match load:
		Load.NONE when absf(at) <= NEAR and left > 0:
			left -= 1
			load = Load.PLATE
			Journey.tell(sim, spot, Journey.Sign.GRAB, left)
		Load.PLATE when absf(absf(at) - BAY) <= WIDE:
			load = Load.NONE
			Journey.tell(sim, spot, Journey.Sign.SET_DOWN, PLATES - left)
		Load.HEART when absf(at) <= NEAR:
			load = Load.NONE
			gave_back = true
			rest = Vector2i(Journey.SHAFT, place.y + ROW)
			sim.items[MineWorld.index(rest.x, rest.y)] = RoomTable.Item.HEART
			Journey.tell(sim, rest, Journey.Sign.SET_DOWN, PLATES)
		_:
			Journey.tell(sim, spot, Journey.Sign.JAM)


## The way out goes under the magnet, and what hangs on his hook is of iron too.
func _snatch(sim: MineSim, way: JourneyPoles) -> void:
	if snatched or not sim.carries_heart or lowers > 0:
		return
	var floor_row: int = way.area(Journey.ROWS.size()).end.y - 4
	if sim.cell.y > floor_row:
		return
	snatched = true
	load = Load.HEART
	at = float(sim.cell.x - Journey.SHAFT)
	speed = 0.0
	sim.carries_heart = false
	sim.tension = 0.0
	Journey.tell(sim, sim.cell, Journey.Sign.SNATCH)


## What he presses in the cabin.
func press() -> Vector2i:
	if lowers > 0:
		return Vector2i.ZERO
	var wanted: float = 0.0
	if load == Load.PLATE:
		wanted = BAY if left % 2 == 0 else -BAY
	var off: float = wanted - at
	# He lets go early: it rolls on for a while.
	if absf(off) < NEAR * 0.7 and absf(speed) < 0.6:
		return Vector2i.DOWN
	return Vector2i(signi(roundi((off - speed * 0.55) * 4.0)), 0)


func save() -> Dictionary:
	return {
		"at": at,
		"load": load,
		"left": left,
		"snatched": snatched,
		"back": gave_back,
		"rest": [rest.x, rest.y],
	}


func restore(data: Dictionary) -> void:
	at = clampf(Loose.number(data.get("at", at)), -END, END)
	load = clampi(Loose.whole(data.get("load", 0)), 0, Load.size() - 1)
	left = clampi(Loose.whole(data.get("left", PLATES)), 0, PLATES)
	snatched = data.get("snatched", false) == true
	gave_back = data.get("back", false) == true
	rest = Loose.pair(data.get("rest", []))
