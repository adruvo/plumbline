class_name CableWay
extends RefCounted
## How much cable the way down takes: from one winch to the next, and from the last one to the
## heart, through what his drill bites. Static functions on a MineSim.

const STRAIGHT: int = 10
const SLANTED: int = 14
const NOWHERE: Vector2i = Vector2i(-1, -1)


## The most cable he needs under any winch of this mine, in metres. 0 where no way leads on.
static func longest(sim: MineSim) -> float:
	var most: int = 0
	for winch: Vector2i in winches(sim):
		var to: Vector2i = sim.heart_home
		if winch != MineWorld.HEART_STATION:
			to = below(sim, winch)
		var far: int = lengths(sim, winch, to).get(to, 0)
		most = maxi(most, far)
	return float(most) / STRAIGHT


## Every winch from the one he hangs on.
static func winches(sim: MineSim) -> Array[Vector2i]:
	var all: Array[Vector2i] = [sim.anchor]
	if sim.world.has_landing and sim.anchor.y < MineWorld.LANDING.y:
		all.append(MineWorld.LANDING)
	for winch: Vector2i in MineWorld.STATIONS:
		if winch.y > sim.anchor.y:
			all.append(winch)
	return all


static func below(sim: MineSim, winch: Vector2i) -> Vector2i:
	if sim.world.has_landing and winch.y < MineWorld.LANDING.y:
		return MineWorld.LANDING
	for next: Vector2i in MineWorld.STATIONS:
		if next.y > winch.y:
			return next
	return MineWorld.HEART_STATION


## Tenths of a metre of cable from one cell to all others through what he can dig. The cable goes
## slanted where it has room beside the corner. to: it is enough to know the way there.
static func lengths(
	sim: MineSim, from: Vector2i, to: Vector2i = NOWHERE
) -> Dictionary[Vector2i, int]:
	var seen: Dictionary[Vector2i, int] = {}
	var waits: Dictionary[int, Array] = {0: [from]}
	var now: int = 0
	var last: int = 0
	while now <= last:
		for cell: Vector2i in waits.get(now, []):
			if seen.has(cell):
				continue
			seen[cell] = now
			if cell == to:
				return seen
			for x: int in range(-1, 2):
				for y: int in range(-1, 2):
					var next: Vector2i = cell + Vector2i(x, y)
					if seen.has(next) or next.y < from.y or not _opens(sim, next):
						continue
					var slants: bool = x != 0 and y != 0
					if slants and not _opens(sim, cell + Vector2i(x, 0)):
						if not _opens(sim, cell + Vector2i(0, y)):
							continue
					var then: int = now + (SLANTED if slants else STRAIGHT)
					if not waits.has(then):
						waits[then] = []
					waits[then].append(next)
					last = maxi(last, then)
		waits.erase(now)
		now += 1
	return seen


static func _opens(sim: MineSim, cell: Vector2i) -> bool:
	if not MineWorld.in_grid(cell.x, cell.y):
		return false
	if not sim.world.is_solid(cell.x, cell.y):
		return true
	var kind: int = sim.world.tile(cell.x, cell.y)
	if Tiles.hp(kind) <= 0:
		return false
	var blasts: bool = TwistRules.has(sim, TwistTable.POWDER)
	return MineDig.strength(sim, kind) > 0 or (blasts and not MineHazards.BLAST_PROOF.has(kind))
