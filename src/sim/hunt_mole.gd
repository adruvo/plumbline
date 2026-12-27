class_name HuntMole
extends HunterHabit
## The mole hears where the cable hangs free, digs a real tunnel to it and hauls it in: the way of
## the cable gets longer and has new bends. Its tunnel stays, and so does the ore it dug out. A
## piton over it keeps the cable too tight for it.

## Tiles it hauls the cable into its tunnel, and ticks for each.
const HAULS: int = 4
const HAUL_TICKS: int = 26
## The part of the free cable it goes for, in tiles over the miner: not right over his head, where
## he would only have to turn round, and not where he cannot see it.
const PART: Vector2i = Vector2i(2, 7)

var _hauled: int = 0


func goal(sim: MineSim, me: MineHunter) -> Vector2i:
	var free: Array[Vector2i] = CableHold.free_cells(sim)
	if free.size() < 3:
		return MineHunter.NOWHERE
	return nearest(free.slice(PART.x, PART.y), me.at)


func stepped(sim: MineSim, me: MineHunter) -> void:
	if sim.world.is_solid(me.at.x, me.at.y) and me.mood == MineHunter.Mood.SEEK:
		sim.break_tile(me.at, false)
		sim.count("mole_dug")


func seize(sim: MineSim, me: MineHunter) -> bool:
	_hauled = 0
	if me.trail.is_empty():
		return false
	var cell: Vector2i = goal(sim, me)
	return CableHold.hook(sim, cell) and CableHold.haul(sim, me.at)


func hold(sim: MineSim, me: MineHunter) -> void:
	if CableHold.held(sim.rope) < 0:
		me.end(sim, "cut")
		return
	if me.left > 0:
		me.left -= 1
		return
	if _hauled >= HAULS or me.trail.is_empty():
		return
	var back: Vector2i = me.trail.pop_front()
	if back == sim.cell or not CableHold.haul(sim, back):
		_hauled = HAULS
		return
	_hauled += 1
	me.from = me.at
	me.at = back
	me.total = HAUL_TICKS
	me.left = HAUL_TICKS


func let_go(sim: MineSim, _me: MineHunter) -> void:
	CableHold.release(sim)
