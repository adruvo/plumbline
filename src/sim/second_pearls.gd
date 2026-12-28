class_name SecondPearls
extends JourneySecond
## Drowned, the tub, and then: it fills up once more, and gas lies on the water. Shells open at the
## bottom, one at a time, and what he breathes down there is the bubbles.

const MANY: int = 14
const BREATH: int = 420
const BUBBLE: int = 230
const RISES: float = 2.4
const EVERY: int = 170
const NEAR: float = 1.2
## Columns and rows from the corner of the place where shells are.
const FROM: Vector2i = Vector2i(4, 8)
const TO: Vector2i = Vector2i(12, 15)
const APART: int = 6

var breath: int = BREATH
var found: int = 0
var shell: Vector2i = Vector2i(8, 15)
## Bubbles as (column, row) from the corner of the place.
var bubbles: Array[Vector2] = []

var _faints: bool = false


func kind() -> int:
	return Kind.PEARLS


func begin(sim: MineSim, way: Journey) -> void:
	(way as JourneyLocks).levels[0] = JourneyLocks.full(0)
	_open_one(sim)


func _open_one(sim: MineSim) -> void:
	var before: Vector2i = shell
	for round: int in 12:
		shell = Vector2i(sim.rng.range_int(FROM.x, TO.x), sim.rng.range_int(FROM.y, TO.y))
		var off: Vector2i = (shell - before).abs()
		if off.x + off.y >= APART:
			return


func update(sim: MineSim, way: Journey) -> bool:
	var corner: Vector2i = way.places[number]
	var spot: Vector2 = Vector2(sim.cell - corner)
	var top: float = float((way as JourneyLocks).surface(0) - corner.y)
	if sim.ticks % EVERY == 0:
		bubbles.append(Vector2(sim.rng.range_int(FROM.x, TO.x), TO.y))
	for at: int in range(bubbles.size() - 1, -1, -1):
		bubbles[at].y -= RISES * SECOND
		if bubbles[at].distance_to(spot) <= NEAR:
			breath = mini(breath + BUBBLE, BREATH)
			_tell(sim, sim.cell, Journey.Second.RUNS)
			bubbles.remove_at(at)
		elif bubbles[at].y <= top:
			bubbles.remove_at(at)
	breath = maxi(breath - 1, 0)
	if breath == 0:
		breath = BREATH
		found = maxi(found - 1, 0)
		_faints = true
		_tell(sim, sim.cell, Journey.Second.FAILS)
	_faints = _faints and spot.y > top
	if breath < 160 and breath % 50 == 0:
		_tell(sim, sim.cell, Journey.Second.WARNS)
	if sim.cell - corner != shell:
		return false
	found += 1
	_tell(sim, sim.cell, Journey.Second.HIT, found)
	_open_one(sim)
	return found >= Journey.eased(sim, MANY)


## Out of breath he drifts up.
func leads(sim: MineSim, _way: Journey, _reel: bool) -> bool:
	return _faints and sim.move_left == 0 and Journey.slide(sim, sim.cell + Vector2i.UP, 7)


## A bubble he can reach comes first when he is short of breath, or when it is on his way.
func goal(sim: MineSim, way: Journey) -> Vector2i:
	var corner: Vector2i = way.places[number]
	var spot: Vector2 = Vector2(sim.cell - corner)
	var best: Vector2 = Vector2.ZERO
	for bubble: Vector2 in bubbles:
		var nearer: bool = bubble.distance_to(spot) < best.distance_to(spot)
		if bubble.y > 5.0 and (best == Vector2.ZERO or nearer):
			best = bubble
	var far: float = best.distance_to(spot)
	if best != Vector2.ZERO and breath < BREATH - BUBBLE and (breath < 260 or far < 4.0):
		return corner + Vector2i(roundi(best.x), roundi(best.y - far * 0.25))
	return corner + shell


func progress(_way: Journey) -> Vector2i:
	return Vector2i(found, MANY)


func save() -> Dictionary:
	return {"breath": breath, "found": found, "shell": [shell.x, shell.y]}


func restore(data: Dictionary) -> void:
	breath = clampi(Loose.whole(data.get("breath", BREATH)), 1, BREATH)
	found = clampi(Loose.whole(data.get("found", 0)), 0, MANY)
	shell = Loose.cell(data.get("shell", []), Vector2i(8, 15)).clamp(FROM, TO)
