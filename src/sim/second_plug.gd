class_name SecondPlug
extends JourneySecond
## Burning, the Foundry: the third pour is not his. The lava breaks into the hall and lifts a great
## plug of stone. He stands on it and goes up with it, and he steers it with his weight, for lava
## runs out of the roof as well.

const MANY: int = 11
const CLIMB: int = 110
const HALF: int = 1
const LEAN: float = 0.034
const DRAG: float = 0.86
## The lava from the roof: ticks between two, of which it warns, and ticks it runs.
const EVERY: int = 230
const WARNS: int = 105
const RUNS: int = 60
const WIDE: float = 1.7
const FALLS: int = 2
const SIDE: float = 7.0

## Tiles of the plug from the middle and its speed, rows it has climbed, ticks towards the next,
## and the column (from the middle) and clock of what comes from the roof.
var at: float = 0.0
var speed: float = 0.0
var up: int = 0
var climb: int = 0
var spout: float = 0.0
var clock: int = 0


func kind() -> int:
	return Kind.PLUG


func begin(sim: MineSim, way: Journey) -> void:
	_tell(sim, Vector2i(Journey.SHAFT, _floor(way)), Journey.Second.RUNS)


func _floor(way: Journey) -> int:
	return (way as JourneyForge).floor_of(number)


## The cell in the middle of the plug.
func plug(way: Journey) -> Vector2i:
	return Vector2i(Journey.SHAFT + roundi(at), _floor(way) - up)


func rides(sim: MineSim, way: Journey) -> bool:
	var off: Vector2i = sim.cell - plug(way)
	return off.y == -1 and absi(off.x) <= HALF


func is_warning() -> bool:
	return clock >= EVERY - WARNS


func runs() -> bool:
	return clock < RUNS and up + climb > 0 and spout != 0.0


func update(sim: MineSim, way: Journey) -> bool:
	if not rides(sim, way):
		if sim.move_left == 0 and sim.cell.y >= plug(way).y and sim.ticks % 40 == 0 and up > 0:
			LavaFlow.burn(sim)
		return false
	var before: Vector2i = plug(way)
	speed = speed * DRAG + float(sim.cell.x - before.x) * LEAN * (1.0 - DRAG)
	at = clampf(at + speed, -SIDE, SIDE)
	climb += 1
	clock += 1
	if climb >= CLIMB:
		climb = 0
		up += 1
		_tell(sim, sim.cell, Journey.Second.HIT, up)
	if clock == EVERY - WARNS:
		spout = at if absf(at) > 0.05 else 0.05
		_tell(sim, way.places[number] + Vector2i(12 + roundi(at), 1), Journey.Second.WARNS)
	if clock >= EVERY:
		clock = 0
		_tell(sim, way.places[number] + Vector2i(12 + roundi(spout), 1), Journey.Second.SHOOTS)
	if runs() and absf(at - spout) < WIDE:
		up = maxi(up - roundi(FALLS * patience()), 0)
		climb = 0
		clock = RUNS
		LavaFlow.burn(sim)
		_tell(sim, sim.cell, Journey.Second.FAILS)
	var shift: Vector2i = plug(way) - before
	if shift != Vector2i.ZERO:
		Journey.slide(sim, sim.cell + shift, 12)
	return up >= MANY


## Down is stone, and nothing but his feet moves him on it.
func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	return rides(sim, way) and way.wish == Vector2i.DOWN


func goal(sim: MineSim, way: Journey) -> Vector2i:
	return sim.cell if rides(sim, way) else plug(way) + Vector2i.UP


func press(sim: MineSim, way: Journey) -> Vector2i:
	if not rides(sim, way):
		return Vector2i.ZERO
	var side: int = 0
	if is_warning() or runs():
		side = 1 if spout <= 0.0 else -1
		if absf(at - spout) > WIDE + 0.6:
			side = 0
	var step: int = side - (sim.cell.x - plug(way).x)
	return Vector2i(signi(step), 0)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(up, MANY)


func save() -> Dictionary:
	return {"at": snappedf(at, 0.01), "up": up}


func restore(data: Dictionary) -> void:
	at = clampf(Loose.number(data.get("at", 0.0)), -SIDE, SIDE)
	up = clampi(Loose.whole(data.get("up", 0)), 0, MANY)
