class_name OrderRules
extends RefCounted
## Watches the order of a mine (see OrderTable) while it is played. Static functions on a
## MineSim: the counters are its tally, the state is kept there too.

enum Status { NONE, OPEN, DONE, LOST }

const STEP: int = 30


static func update(sim: MineSim) -> void:
	if sim.order == OrderTable.NONE or sim.ticks % STEP != 0:
		return
	sim.peak("minutes", sim.ticks / Loadout.TICKS_PER_SECOND / 60)
	if status(sim) != Status.OPEN:
		return
	var cap: String = OrderTable.counter(sim.order, "cap")
	if not cap.is_empty() and value(sim, cap) > OrderTable.amount(sim.order, "cap"):
		sim.count("order_lost")
		sim.emit(MineSim.Ev.ORDER_LOST, sim.cell, sim.order)
	elif value(sim, OrderTable.counter(sim.order, "need")) >= OrderTable.amount(sim.order, "need"):
		sim.count("order_done")
		sim.emit(MineSim.Ev.ORDER_DONE, sim.cell, sim.order)


static func status(sim: MineSim) -> Status:
	if sim.order == OrderTable.NONE:
		return Status.NONE
	if value(sim, "order_done") > 0:
		return Status.DONE
	return Status.LOST if value(sim, "order_lost") > 0 else Status.OPEN


static func value(sim: MineSim, key: String) -> int:
	return sim.tally.get(key, 0)


## (done, wanted) of what the order asks for.
static func progress(sim: MineSim) -> Vector2i:
	var most: int = OrderTable.amount(sim.order, "need")
	return Vector2i(mini(value(sim, OrderTable.counter(sim.order, "need")), most), most)


## (now, allowed) of what it forbids, x is -1 when it forbids nothing.
static func cap(sim: MineSim) -> Vector2i:
	var key: String = OrderTable.counter(sim.order, "cap")
	if key.is_empty():
		return Vector2i(-1, 0)
	return Vector2i(value(sim, key), OrderTable.amount(sim.order, "cap"))
