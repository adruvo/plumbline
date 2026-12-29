class_name SecondLamps
extends SecondSwing
## Hollow, first gulf, and then: lamps hang in the air. One lights up when he turns round right at
## it. Who swings past it blows the last one out.

const MANY: int = 9
const ROW: int = 5
## Tiles from the middle where they may hang, and how near he has to turn.
const PLACES: PackedFloat32Array = [1.5, 2.3, 3.1, 3.8]
const NEAR: float = 0.42

## Which one is next, on what side of the middle, and how many burn.
var place: int = 1
var side: int = 1
var lit: int = 0


func kind() -> int:
	return Kind.LAMPS


func begin(sim: MineSim, _way: Journey) -> void:
	_hang(sim)


func _hang(sim: MineSim) -> void:
	side = -side
	place = posmod(place + sim.rng.range_int(1, PLACES.size() - 1), PLACES.size())


func lamp_at() -> float:
	return PLACES[place] * float(side)


func swings(sim: MineSim, _swing: JourneySwing) -> bool:
	if turned * float(side) <= 0.0:
		return false
	var past: float = absf(turned) - PLACES[place]
	if absf(past) <= NEAR:
		lit += 1
		_tell(sim, sim.cell, Journey.Second.HIT, lit)
		_hang(sim)
		return lit >= Journey.eased(sim, MANY)
	if past > 0.0 and lit > 0:
		lit -= 1
		_tell(sim, sim.cell, Journey.Second.FAILS)
	return false


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return way.places[number] + Vector2i(Journey.SHAFT - way.places[number].x, ROW)


func press(sim: MineSim, way: Journey) -> Vector2i:
	var swing: JourneySwing = way as JourneySwing
	var more: float = PLACES[place] - width(swing, sim)
	return Vector2i.ZERO if absf(more) < NEAR * 0.4 else push(swing, more > 0.0)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(lit, MANY)


func save() -> Dictionary:
	return {"place": place, "side": side, "lit": lit}


func restore(data: Dictionary) -> void:
	place = clampi(Loose.whole(data.get("place", 1)), 0, PLACES.size() - 1)
	side = -1 if Loose.whole(data.get("side", 1)) < 0 else 1
	lit = clampi(Loose.whole(data.get("lit", 0)), 0, MANY)
