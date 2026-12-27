class_name HuntWarden
extends HunterHabit
## The warden takes the cable for a splinter. It gets on it at the top and sews the way home shut
## from there down: a stitch every few tiles, and each one costs the miner time on his way up.
## It does not matter to it whether that is a live cable or a tied line. Pitons keep the rock round
## them open, a tone tears all stitches it runs through, and it makes room for who comes up at it on
## the winch. While it sews, the other holes in the rock are forgotten and do not heal.

const PACE: int = 26
const EVERY: int = 3
## Ticks a stitch holds him up.
const TEAR_TICKS: int = 46
const AIR_TAKEN: float = 0.1
## Tiles from which it lets go of who comes up at it on the winch.
const MEETS: int = 4
## Tiles it leaves free over the miner, and rows it looks for the top of its part of the cable.
const NEAR: int = 5
const HIGH: int = 46

var _since: int = 0


func hears() -> float:
	return 14.0


func goal(sim: MineSim, _me: MineHunter) -> Vector2i:
	var top: int = _top(sim)
	return hanging(sim)[top] if top >= 0 else MineHunter.NOWHERE


static func _top(sim: MineSim) -> int:
	if sim.cable_cut:
		return -1
	var cells: Array[Vector2i] = hanging(sim)
	if cells.size() < NEAR * 2:
		return -1
	return maxi(cells.size() - HIGH, mini(3, cells.size() - 1))


## It does not walk to the top of a long cable, it comes out of the rock there.
func arm() -> int:
	return 60


func seize(sim: MineSim, me: MineHunter) -> bool:
	var top: int = _top(sim)
	if top < 0:
		return false
	me.at = hanging(sim)[top]
	me.from = me.at
	_since = 0
	take_the_winch(sim)
	return true


func hold(sim: MineSim, me: MineHunter) -> void:
	if sim.cable_cut:
		me.end(sim, "cut")
		return
	var pulled: bool = count_the_winch(sim)
	if me.left > 0 and not pulled:
		me.left -= 1
		return
	var cells: Array[Vector2i] = hanging(sim)
	var index: int = cells.find(me.at)
	if index < 0:
		index = cells.find(nearest(cells, me.at))
	if index < 0:
		me.end(sim, "cut")
		return
	if pulled and index >= cells.size() - 1 - MEETS:
		me.end(sim, "winch", MineHunter.Sign.FENDED)
		return
	if me.left > 0:
		me.left -= 1
		return
	if index >= cells.size() - 2:
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * AIR_TAKEN, 1.0)
		sim.count("embraced")
		me.end(sim, "fed")
		return
	_since += 1
	if _since >= EVERY and index < cells.size() - NEAR and _can_sew(sim, me.at):
		_since = 0
		sim.tales.stitches[MineWorld.index(me.at.x, me.at.y)] = true
		me.tell(sim, MineHunter.Sign.STIR)
	me.from = me.at
	me.at = cells[index + 1]
	me.total = PACE
	me.left = PACE


static func _can_sew(sim: MineSim, cell: Vector2i) -> bool:
	for at: int in range(1, sim.rope.points.size()):
		if sim.rope.kinds[at] != CableRope.PITON:
			continue
		var gap: Vector2i = (sim.rope.points[at] / CableRope.UNIT - cell).abs()
		if maxi(gap.x, gap.y) <= MineLiving.PITON_HOLD:
			return false
	return cell.y > 0


## Ticks a step into this cell takes longer: the miner tears the stitch there.
static func tear(sim: MineSim, cell: Vector2i) -> int:
	if (
		sim.tales.stitches.is_empty()
		or not sim.tales.stitches.erase(MineWorld.index(cell.x, cell.y))
	):
		return 0
	sim.count("stitches")
	sim.emit(MineSim.Ev.STITCH, cell)
	return TEAR_TICKS
