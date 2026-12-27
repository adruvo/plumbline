class_name HunterHabit
extends RefCounted
## What one kind of beast is after and what it does to the cable once it is there: one file for
## each, see docs/hunters.md. This one is the plain beast that everything else is told by.

## Tiles in a row that the winch pulls in until what holds the cable is torn off.
const TEARS: int = 3

var _reeled: int = 0
var _last: Vector2i = Vector2i(-1, -1)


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


## A tone only shakes those with a grip of iron loose for a while, as often as he likes: the winch,
## iron, water or the drill finish them. False when this one runs off.
func shaken(sim: MineSim, me: MineHunter) -> bool:
	if not HunterTable.HARDY.has(me.kind):
		return false
	if me.mood == MineHunter.Mood.HOLD:
		let_go(sim, me)
	me.mood = MineHunter.Mood.SEEK
	me.from = me.at
	me.total = HunterTable.DAZE
	me.left = me.total
	me.tell(sim, MineHunter.Sign.CALM)
	return true


## Tiles of cable it keeps from the miner.
func keeps() -> float:
	return 0.0


## Multiplier of the time the winch needs.
func slows() -> float:
	return 1.0


## From here on the pull of the winch counts.
func take_the_winch(sim: MineSim) -> void:
	_reeled = 0
	_last = sim.cell


## Tiles the winch pulled in without a rest: true when that tears the cable away.
func count_the_winch(sim: MineSim) -> bool:
	if sim.cell != _last:
		_reeled = _reeled + 1 if sim.reeling else 0
		_last = sim.cell
	elif sim.move_left == 0 and not sim.reeling:
		_reeled = 0
	return _reeled >= TEARS


## Everything he hangs on, from the winch down to him: the tied lines over the ring and the live
## cable.
static func hanging(sim: MineSim) -> Array[Vector2i]:
	var live: Array[Vector2i] = sim.rope.cells()
	var ring: Vector2i = MineRigging.ring(sim)
	var line: FixedLine = sim.rigging.line_at(ring)
	if line == null:
		return live
	if live.is_empty():
		live.append(ring)
	var step: int = sim.rigging.step_at(ring)
	while line != null:
		var over: Array[Vector2i] = line.way.slice(0, maxi(step, 0))
		over.append_array(live)
		live = over
		step = line.parent.way.find(line.way[0]) if line.parent != null else 0
		line = line.parent
	return live


## A piton of the cable or of a line is in this cell: the salamander does not climb over iron.
static func is_iron(sim: MineSim, cell: Vector2i) -> bool:
	var line: FixedLine = sim.rigging.line_at(cell)
	if line != null and line.irons.has(cell):
		return true
	for at: int in range(1, sim.rope.points.size()):
		if sim.rope.kinds[at] == CableRope.PITON:
			if sim.rope.points[at] / CableRope.UNIT == cell:
				return true
	return false


## The cell of the cable nearest to it out of these.
static func nearest(cells: Array[Vector2i], to: Vector2i) -> Vector2i:
	var best: Vector2i = MineHunter.NOWHERE
	for cell: Vector2i in cells:
		if best == MineHunter.NOWHERE:
			best = cell
		elif cell.distance_squared_to(to) < best.distance_squared_to(to):
			best = cell
	return best
