class_name SecondQuench
extends JourneySecond
## Burning, the chain, and then: a casting hangs over the water and cools. Its color has to be that
## of the piece on the wall when his lever lets it down.

const MANY: int = 15
const WIDE: float = 0.085
const COOLS: Vector2i = Vector2i(110, 210)
const WANTED: Vector2 = Vector2(0.22, 0.72)
const NEXT: int = 26

## The heat it has to have, ticks it cools for, ticks it has hung there (below 0 it is not there
## yet), and those that turned out well.
var want: float = 0.5
var cools: int = 150
var clock: int = -NEXT
var good: int = 0


func kind() -> int:
	return Kind.QUENCH


func heat() -> float:
	return 1.0 - clampf(float(clock) / float(cools), 0.0, 1.0)


func begin(sim: MineSim, _way: Journey) -> void:
	_hang(sim)


func _hang(sim: MineSim) -> void:
	clock = -NEXT
	cools = sim.rng.range_int(COOLS.x, COOLS.y)
	want = snappedf(sim.rng.range_float(WANTED.x, WANTED.y), 0.01)


func update(sim: MineSim, _way: Journey) -> bool:
	clock += 1
	if clock == 0:
		_tell(sim, sim.cell, Journey.Second.COMES)
	if clock >= cools:
		_judge(sim, false)
	return good >= Journey.eased(sim, MANY)


func _judge(sim: MineSim, well: bool) -> void:
	good = good + 1 if well else maxi(good - 1, 0)
	_tell(sim, sim.cell, Journey.Second.HIT if well else Journey.Second.FAILS, good)
	_hang(sim)


func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	var pull: int = (way as JourneyForge).pulls(sim, number)
	if pull == 2 and clock >= 0:
		_judge(sim, absf(heat() - want) <= WIDE)
	return pull > 0


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return (way as JourneyForge).stand(number)


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var forge: JourneyForge = way as JourneyForge
	var now: bool = clock >= 0 and heat() <= want + 0.03
	return forge.lever_way(number) if now and not forge.is_held() else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(good, MANY)


func save() -> Dictionary:
	return {"want": want, "cools": cools, "good": good}


func restore(data: Dictionary) -> void:
	want = clampf(Loose.number(data.get("want", 0.5)), WANTED.x, WANTED.y)
	cools = clampi(Loose.whole(data.get("cools", 150)), COOLS.x, COOLS.y)
	good = clampi(Loose.whole(data.get("good", 0)), 0, MANY)
