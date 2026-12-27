class_name HunterHabit
extends RefCounted
## What one kind of beast is after and what it does to the cable once it is there: one file for
## each, see docs/hunters.md. This one is the plain beast that everything else is told by.


static func of(kind: int) -> HunterHabit:
	match kind:
		HunterTable.Kind.MOLE:
			return HuntMole.new()
		HunterTable.Kind.EEL:
			return HuntEel.new()
		HunterTable.Kind.SALAMANDER:
			return HuntSalamander.new()
		HunterTable.Kind.CRAB:
			return HuntCrab.new()
		HunterTable.Kind.WARDEN:
			return HuntWarden.new()
	return HunterHabit.new()


## A place where it sleeps, MineHunter.NOWHERE for none.
func den(sim: MineSim, home: int, rng: SimRng) -> Vector2i:
	return MineHunter.beside_the_way(sim, home, rng)


func hears() -> float:
	return MineHunter.HEARS


## Tiles from which it takes hold of its goal.
func arm() -> int:
	return 1


## The cell it is after right now, MineHunter.NOWHERE while there is nothing for it.
## Something touches it: that wakes it without a sound.
func feels(_sim: MineSim, _me: MineHunter) -> bool:
	return false


func goal(_sim: MineSim, _me: MineHunter) -> Vector2i:
	return MineHunter.NOWHERE


func goes(sim: MineSim, cell: Vector2i) -> bool:
	return MineHunter.passes(sim, cell)


## It pushed into the next tile, me.trail[0] is the one it came from.
func stepped(_sim: MineSim, _me: MineHunter) -> void:
	pass


## It takes hold. False when that fails, and then it makes off.
func seize(_sim: MineSim, _me: MineHunter) -> bool:
	return false


## Every tick while it holds on. It ends itself with me.end.
func hold(_sim: MineSim, _me: MineHunter) -> void:
	pass


## It lets go, for whatever reason: the cable is as if it had never been there.
func let_go(_sim: MineSim, _me: MineHunter) -> void:
	pass


## Tiles of cable it keeps from the miner.
func keeps() -> float:
	return 0.0


## Multiplier of the time the winch needs.
func slows() -> float:
	return 1.0


## The cell of the cable nearest to it out of these.
static func nearest(cells: Array[Vector2i], to: Vector2i) -> Vector2i:
	var best: Vector2i = MineHunter.NOWHERE
	for cell: Vector2i in cells:
		if best == MineHunter.NOWHERE:
			best = cell
		elif cell.distance_squared_to(to) < best.distance_squared_to(to):
			best = cell
	return best
