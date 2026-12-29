class_name SecondLift
extends JourneySecond
## Burning, the Foundry: both pieces still sit in their moulds. He draws them out with the winch
## while they are dark. When one glows it is soft, and who pulls then tears it: he lets go. It is
## what the heart asks of him on the way up.

const PIECES: int = 2
## Ticks of pulling for a piece, and what it slips back when he pulled it soft.
const LONG: int = 560
const SLIPS: int = 90
## Ticks it stays dark at least and at most, it warns, and it glows.
const DARK: Vector2i = Vector2i(95, 210)
const WARNS: int = 42
const GLOWS: int = 64
## How far from the shaft he stands.
const ASIDE: int = 4
const SAYS: int = 80

## Pieces that are out, ticks this one has been pulled, ticks until it glows (below 0: it glows),
## and whether he has torn it in this glow.
var out: int = 0
var pulled: int = 0
var left: int = 150
var torn: bool = false


func kind() -> int:
	return Kind.LIFT


## -1 while the left piece is drawn, 1 for the right one.
func side() -> int:
	return -1 if out == 0 else 1


func stand(way: Journey) -> Vector2i:
	return Vector2i(Journey.SHAFT + side() * ASIDE, (way as JourneyForge).floor_of(number))


func is_warning() -> bool:
	return left >= 0 and left < WARNS


func glows() -> bool:
	return left < 0


func share() -> float:
	return clampf(float(pulled) / float(LONG), 0.0, 1.0)


func update(sim: MineSim, way: Journey) -> bool:
	if sim.cell == stand(way):
		left -= 1
	if left == -1:
		_tell(sim, sim.cell, Journey.Second.COMES)
	if left < -GLOWS:
		left = sim.rng.range_int(DARK.x, DARK.y)
		torn = false
	return out >= PIECES


func leads(sim: MineSim, way: Journey, reel: bool) -> bool:
	if not reel or out >= PIECES or sim.cell != stand(way):
		return false
	if glows():
		if not torn:
			torn = true
			pulled = maxi(pulled - SLIPS, 0)
			_tell(sim, sim.cell, Journey.Second.FAILS)
		return true
	pulled += 1
	if pulled % SAYS == 0:
		_tell(sim, sim.cell, Journey.Second.RUNS)
	if pulled >= Journey.eased(sim, LONG):
		out += 1
		pulled = 0
		left = DARK.y
		_tell(sim, sim.cell, Journey.Second.HIT, out)
	return true


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return stand(way)


func reels(_sim: MineSim, _way: Journey) -> bool:
	return not glows()


func progress(_way: Journey) -> Vector2i:
	return Vector2i((out * LONG + pulled) * 10 / LONG, PIECES * 10)


func next() -> int:
	return Kind.PLUG


func save() -> Dictionary:
	return {"out": out, "pulled": pulled, "left": left}


func restore(data: Dictionary) -> void:
	out = clampi(Loose.whole(data.get("out", 0)), 0, PIECES)
	pulled = clampi(Loose.whole(data.get("pulled", 0)), 0, LONG - 1)
	left = clampi(Loose.whole(data.get("left", 150)), -GLOWS, DARK.y)
