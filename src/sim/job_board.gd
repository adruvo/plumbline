class_name JobBoard
extends RefCounted
## The board at the winch: the two slips on it, the one the miner has with him, and what the last
## one came to. TripDealer hangs the slips up, JobRules has what the jobs do. It is MineSim.board.

var slips: Array[JobSlip] = []
## Kinds that are still to be tried for the board, see TripDealer.hang.
var deck: PackedInt32Array = PackedInt32Array()
## Number of the slip he took, -1 for none, and whether its place in the mine is laid out.
var taken: int = -1
var built: bool = false
## The kind he took on the trip before, how that ended and what it paid, for the keeper.
var last: int = JobTable.NONE
var last_won: bool = false
var last_pay: int = 0
## Kinds he took at least once, over his whole career.
var known: PackedInt32Array = PackedInt32Array()
## Drill power of the bit he has with him on this trip.
var edge: int = 0
## The old machine: its cell and the rows it still digs.
var engine: Vector3i = Vector3i(-1, -1, 0)
## Pieces and coins that went up the cable in the dark, before he is home himself.
var sent: Vector2i = Vector2i.ZERO


## The job he has with him, null for none.
func job() -> JobSlip:
	return slips[taken] if taken >= 0 and taken < slips.size() else null


## The job of this kind while it can still be done, null otherwise.
func doing(kind: int) -> JobSlip:
	var slip: JobSlip = job()
	return slip if slip != null and slip.kind == kind and not slip.lost else null


## He took one of this kind: the last of those he knows is the one he had last.
func learn(kind: int) -> void:
	if known.has(kind):
		known.remove_at(known.find(kind))
	known.append(kind)


func kinds() -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for slip: JobSlip in slips:
		found.append(slip.kind)
	return found


## Takes a slip, or puts back the one he has. False when there is no such slip, and once he has
## been down with it.
func choose(index: int) -> bool:
	if index < 0 or index >= slips.size() or built or not deck.is_empty():
		return false
	taken = -1 if taken == index else index
	return true


## True when the place of this slip would lie in the one of another.
func meets(slip: JobSlip) -> bool:
	for one: JobSlip in slips:
		if one.corner.x < 0 or slip.corner.x < 0:
			continue
		if _area(one).intersects(_area(slip)):
			return true
	return false


static func _area(slip: JobSlip) -> Rect2i:
	var size: Vector2i = Vector2i.ONE
	if JobTable.room_of(slip.kind) >= 0:
		size = RoomTable.size(JobTable.room_of(slip.kind))
	var area: Rect2i = Rect2i(slip.corner, size)
	return (area.expand(slip.other) if slip.other.x >= 0 else area).grow(2)


## The trip is over: the slips come down.
func clear() -> void:
	slips.clear()
	deck.clear()
	taken = -1
	built = false
	edge = 0
	sent = Vector2i.ZERO


func save() -> Dictionary:
	var rows: Array = []
	for slip: JobSlip in slips:
		rows.append(slip.save())
	return {
		"slips": rows,
		"deck": ids_of(deck),
		"taken": taken,
		"built": built,
		"last": JobTable.id_of(last),
		"last_won": last_won,
		"last_pay": last_pay,
		"known": ids_of(known),
		"edge": edge,
		"engine": [engine.x, engine.y, engine.z],
		"sent": [sent.x, sent.y],
	}


## old: the tales of a descent saved before 0.20.0, which had the bit and the machine.
func restore(data: Dictionary, old: Dictionary = {}) -> void:
	for raw: Variant in Loose.list(data.get("slips", [])):
		var slip: JobSlip = JobSlip.from(Loose.dict(raw))
		if slip != null:
			slips.append(slip)
	deck = numbers_of(data.get("deck", []))
	taken = clampi(Loose.whole(data.get("taken", -1)), -1, slips.size() - 1)
	built = data.get("built", false) == true
	last = JobTable.find(str(data.get("last", "")))
	last_won = data.get("last_won", false) == true
	last_pay = maxi(Loose.whole(data.get("last_pay", 0)), 0)
	known = numbers_of(data.get("known", []))
	edge = clampi(Loose.whole(data.get("edge", old.get("edge", 0))), 0, JobRules.EDGE)
	var machine: Array = Loose.list(data.get("engine", old.get("engine", [])))
	if machine.size() == 3:
		engine = Vector3i(Loose.whole(machine[0]), Loose.whole(machine[1]), Loose.whole(machine[2]))
	sent = Loose.pair(data.get("sent", []))


## Kinds are saved by name, so the table may grow and shrink.
static func ids_of(kinds_known: PackedInt32Array) -> Array[String]:
	var ids: Array[String] = []
	for kind: int in kinds_known:
		ids.append(JobTable.id_of(kind))
	return ids


static func numbers_of(source: Variant) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for id: Variant in Loose.list(source):
		var kind: int = JobTable.find(str(id))
		if kind >= 0 and not found.has(kind):
			found.append(kind)
	return found
