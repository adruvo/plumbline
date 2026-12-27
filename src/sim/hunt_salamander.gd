class_name HuntSalamander
extends HunterHabit
## The salamander likes a warm cable. It gets on it high over the miner and runs down to him, and
## every tile it is on gets hot. It does not cross iron: a piton in the cable throws it off, water
## on the way puts it out. What it passes melts: obsidian and slag beside the cable run off.

const PACE: int = 13
## Heat of a tick on the cable, and what it leaves when it comes all the way.
const HEAT: float = 0.0034
const BURST: float = 0.3
## Never so much that it alone burns a cold cable through.
const HEAT_MOST: float = 0.94
## Tiles over the miner at which it gets on: far enough for him to do something about it.
const HIGH: Vector2i = Vector2i(9, 17)
const MELTS: PackedInt32Array = [Tiles.OBSIDIAN, Tiles.SLAG]


func goal(sim: MineSim, me: MineHunter) -> Vector2i:
	if sim.cable_cut:
		return MineHunter.NOWHERE
	var cells: Array[Vector2i] = sim.rope.cells()
	var last: int = cells.size() - 1 - HIGH.x
	if last < 1:
		return MineHunter.NOWHERE
	var part: Array[Vector2i] = []
	for at: int in range(maxi(cells.size() - 1 - HIGH.y, 0), last + 1):
		if cells[at].y >= 0:
			part.append(cells[at])
	return nearest(part, me.at)


func seize(sim: MineSim, me: MineHunter) -> bool:
	me.from = me.at
	me.at = goal(sim, me)
	return true


func hold(sim: MineSim, me: MineHunter) -> void:
	if sim.cable_cut:
		me.end(sim, "cut")
		return
	if sim.heat < HEAT_MOST:
		sim.heat = minf(sim.heat + HEAT * sim.gear.heat_rate, HEAT_MOST)
	if me.left > 0:
		me.left -= 1
		return
	if sim.water.has(MineWorld.index(me.at.x, me.at.y)):
		me.perish(sim, "water")
		return
	var cells: Array[Vector2i] = sim.rope.cells()
	var index: int = cells.find(me.at)
	if index < 0:
		index = cells.find(nearest(cells, me.at))
	if index < 0:
		me.end(sim, "cut")
		return
	if index + 1 < cells.size() and _is_iron(sim, cells[index + 1]):
		me.end(sim, "piton", MineHunter.Sign.FENDED)
		return
	if index >= cells.size() - 2:
		sim.heat = minf(sim.heat + BURST * sim.gear.heat_rate, maxf(HEAT_MOST, sim.heat))
		sim.count("scorched")
		me.end(sim, "fed")
		return
	var next: Vector2i = cells[index + 1]
	me.from = me.at
	me.at = next
	me.total = PACE
	me.left = PACE
	_melt(sim, next)


static func _is_iron(sim: MineSim, cell: Vector2i) -> bool:
	for at: int in range(1, sim.rope.points.size()):
		if sim.rope.kinds[at] == CableRope.PITON:
			if sim.rope.points[at] / CableRope.UNIT == cell:
				return true
	return false


static func _melt(sim: MineSim, cell: Vector2i) -> void:
	for way: Vector2i in MineSim.DIRS:
		var near: Vector2i = cell + way
		if MELTS.has(sim.world.tile(near.x, near.y)):
			sim.break_tile(near, false)
			sim.count("melted")
