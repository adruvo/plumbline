class_name MineHaul
extends RefCounted
## Something heavy that hangs on the cable: a chest, a man, the bell of a job. The winch groans, and
## a cut leaves it lying there. The bell pulls: whoever stands still goes down with it, until a
## piton holds the cable. MineSim.haul is the state.

## Paid at the winch for what hung on the cable.
const CHEST_PAY: int = 70
const MAN_PAY: int = 60
## How much longer the winch takes with it, and how much more air two people breathe.
const CHEST_SLOW: float = 1.8
const MAN_SLOW: float = 1.35
const MAN_DRAIN: float = 1.35
## Ticks he may stand still with the bell, and those of every tile it pulls him down then.
const HOLD_TICKS: int = 45
const SINK_TICKS: int = 16

## The heavy find that hangs on the cable, a RoomTable.Item, 0 for none.
var item: int = 0
var idle: int = 0


func restore(saved: Variant) -> void:
	item = Loose.whole(saved)
	if not is_heavy(item):
		item = 0


static func is_heavy(thing: int) -> bool:
	return [RoomTable.Item.CHEST, RoomTable.Item.MAN, RoomTable.Item.BELL, RoomTable.Item.HALF].has(
		thing
	)


## Hangs a heavy find on the cable. False when there is no cable, or something on it.
func hook(sim: MineSim, thing: int) -> bool:
	if sim.cable_cut or item > 0 or sim.carries_heart:
		return false
	item = thing
	idle = 0
	if thing == RoomTable.Item.CHEST:
		sim.count(TaleTable.met_key(TaleTable.Tale.CHEST))
	elif thing == RoomTable.Item.MAN:
		sim.count(TaleTable.met_key(TaleTable.Tale.KNOCK))
	sim.emit(MineSim.Ev.HAUL, sim.cell, thing)
	return true


## The cable is gone: what hung on it stays where the miner stands.
func drop(sim: MineSim) -> void:
	if item == 0:
		return
	var cell: Vector2i = sim.cell
	for dir: Vector2i in [Vector2i.ZERO, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var near: Vector2i = sim.cell + dir
		var key: int = MineWorld.index(near.x, near.y)
		if near.y >= 0 and not sim.world.is_solid(near.x, near.y) and not sim.items.has(key):
			cell = near
			break
	if cell.y >= 0:
		sim.items[MineWorld.index(cell.x, cell.y)] = item
	item = 0


## At a winch: what hung on the cable is off it. Returns what it pays.
func deliver(sim: MineSim) -> int:
	if item == 0:
		return 0
	var thing: int = item
	item = 0
	if thing == RoomTable.Item.HALF:
		# It belongs into its pan: up here it is of no use, and it goes back to where it lay.
		var lay: Vector2i = sim.heart_home
		sim.items[MineWorld.index(lay.x, lay.y)] = thing
		return 0
	sim.emit(MineSim.Ev.HAUL_HOME, sim.cell, thing)
	match thing:
		RoomTable.Item.MAN:
			sim.count("rescued")
			return MAN_PAY
		RoomTable.Item.CHEST:
			sim.count("chests")
			return CHEST_PAY
	# The bell is paid by the slip.
	return 0


## Multiplier of the ticks the winch and the way on foot take.
func slow() -> float:
	match item:
		RoomTable.Item.CHEST, RoomTable.Item.BELL, RoomTable.Item.HALF:
			return CHEST_SLOW
		RoomTable.Item.MAN:
			return MAN_SLOW
	return 1.0


## The bell pulls him down while he does nothing.
func update(sim: MineSim) -> void:
	var works: bool = sim.move_left > 0 or sim.reeling or sim.dig_cooldown > 0
	if item != RoomTable.Item.BELL or works or sim.at_base() or sim.cable_cut:
		idle = 0
		return
	idle += 1
	var below: Vector2i = sim.cell + Vector2i.DOWN
	if idle < HOLD_TICKS or sim.world.is_solid(below.x, below.y) or _is_pinned(sim):
		return
	idle = HOLD_TICKS - 1
	if sim.walk(below):
		sim.hurry(SINK_TICKS)
		sim.emit(MineSim.Ev.JOB, below, JobRules.Sign.SINKS)


static func _is_pinned(sim: MineSim) -> bool:
	var last: int = sim.rope.points.size() - 1
	return last > 0 and sim.rope.kinds[last] == CableRope.PITON
