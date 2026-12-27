class_name RelicShelf
extends RefCounted
## Which of the closed relics, see RelicTable.closed, a miner has opened: the order of a chart opens
## the one its card names, the first heart the next two in the row. Static functions on a Profile.

## Closed relics the first heart opens.
const HEART_OPENS: int = 2


## Those that lie in the chests of a new mine.
static func open(profile: Profile) -> PackedInt32Array:
	var all: PackedInt32Array = profile.opened.duplicate()
	var more: int = HEART_OPENS if profile.hearts > 0 else 0
	for relic: int in RelicTable.closed():
		if more > 0 and not all.has(relic):
			all.append(relic)
			more -= 1
	return all


## Those nobody has opened yet.
static func still_closed(profile: Profile) -> PackedInt32Array:
	var opened: PackedInt32Array = open(profile)
	var closed: PackedInt32Array = PackedInt32Array()
	for relic: int in RelicTable.closed():
		if not opened.has(relic):
			closed.append(relic)
	return closed


## An order was filled. Returns the relic that is in the chests from now on, -1 for none.
static func fill_order(profile: Profile, prize: int) -> int:
	var closed: PackedInt32Array = still_closed(profile)
	profile.orders_done += 1
	if closed.is_empty():
		return -1
	var relic: int = prize if closed.has(prize) else closed[0]
	profile.opened.append(relic)
	return relic
