class_name SecondBlind
extends JourneySecond
## Living, the faltering heart, and then: something blind lives here. It hears every step of his
## and crawls to where the last one was. He leads it over the mouth that is open.

const MANY: int = 8
const SPEED: float = 0.055
const NEAR: float = 0.95
const BITES: float = 0.8
const MOUTHS: Array[Vector2i] = [Vector2i(5, 7), Vector2i(11, 5), Vector2i(8, 10), Vector2i(11, 9)]
const HOMES: Array[Vector2i] = [Vector2i(13, 2), Vector2i(3, 12), Vector2i(3, 2), Vector2i(13, 12)]
## How far behind a mouth the bot waits.
const BEHIND: float = 2.4

var at: Vector2 = Vector2(13.0, 2.0)
## Cell of the place where it heard him last.
var heard: Vector2i = Vector2i(8, 6)
var mouth: int = 0
var fed: int = 0


func kind() -> int:
	return Kind.BLIND


func begin(sim: MineSim, way: Journey) -> void:
	heard = sim.cell - way.places[number]


func update(sim: MineSim, way: Journey) -> bool:
	var he: Vector2i = sim.cell - way.places[number]
	if sim.move_left > 0 and he != heard:
		heard = he
	at = at.move_toward(Vector2(heard), SPEED)
	if at.distance_to(Vector2(MOUTHS[mouth])) < NEAR:
		fed += 1
		_tell(sim, way.places[number] + MOUTHS[mouth], Journey.Second.HIT, fed)
		mouth = (mouth + sim.rng.range_int(1, MOUTHS.size() - 1)) % MOUTHS.size()
		_come(he)
		_tell(sim, way.places[number] + Vector2i(at), Journey.Second.COMES)
	elif at.distance_to(Vector2(he)) < BITES:
		fed = maxi(fed - 1, 0)
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * LavaFlow.BURN, 1.0)
		_come(he)
		_tell(sim, sim.cell, Journey.Second.FAILS)
	return fed >= Journey.eased(sim, MANY)


## From the corner that is furthest from him.
func _come(he: Vector2i) -> void:
	var best: Vector2i = HOMES[0]
	for home: Vector2i in HOMES:
		if home.distance_squared_to(he) > best.distance_squared_to(he):
			best = home
	at = Vector2(best)


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	var hole: Vector2 = Vector2(MOUTHS[mouth])
	var spot: Vector2i = Vector2i((hole + (hole - at).normalized() * BEHIND).round())
	return way.places[number] + spot.clamp(Vector2i(3, 2), Vector2i(13, 12))


func progress(_way: Journey) -> Vector2i:
	return Vector2i(fed, MANY)


func save() -> Dictionary:
	return {"mouth": mouth, "fed": fed}


func restore(data: Dictionary) -> void:
	mouth = clampi(Loose.whole(data.get("mouth", 0)), 0, MOUTHS.size() - 1)
	fed = clampi(Loose.whole(data.get("fed", 0)), 0, MANY)
