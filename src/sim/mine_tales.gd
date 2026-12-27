class_name MineTales
extends RefCounted
## What this trip has by itself, see TaleTable, and what became of it: the state that TripDealer
## fills, and that TaleRules and GroundRules change. MineSim.tales holds it.

## How the last trip ended for its tale.
enum End { MISSED, MET }

## Openings laid out in a mine that brings none of them.
const NO_OPENING: int = 6

## True in a mine of a career, and in the mine without a bottom.
var open: bool = false
## The mine without a bottom: there every tale may come again, whoever knows them all by now.
var deeper: bool = false
## Openings laid out so far, see TaleTable.OPENINGS.
var opening: int = NO_OPENING
## Tales dealt so far and the ones the miner met, over his whole career.
var told: PackedInt32Array = PackedInt32Array()
var known: PackedInt32Array = PackedInt32Array()
## The tale of this trip, TaleTable.NONE for none, and whether he met it.
var now: int = TaleTable.NONE
var met: bool = false
## This trip tells it for the first time.
var is_new: bool = false
## What else this trip has on the way, and everything it brought that he met by now.
var more: PackedInt32Array = PackedInt32Array()
var seen: PackedInt32Array = PackedInt32Array()
## Those of them that lie in the mine for the first time.
var unheard: PackedInt32Array = PackedInt32Array()
## Where it lies, (-1, -1) for nowhere in particular.
var spot: Vector2i = Vector2i(-1, -1)
## The tale of the trip before, how that ended, and how many trips this mine has seen.
var last: int = TaleTable.NONE
var last_end: End = End.MISSED
var trip: int = 0
## Paid at the winch: what no bag holds.
var purse: int = 0
## Ticks until the ground moves.
var left: int = 0
## Presents that last until he is home: wet felt on the cable, magnets asleep, ore without weight,
## a rock that holds still, and ticks without breathing.
var felt: bool = false
var still: bool = false
var light: bool = false
var calm: bool = false
var hush: int = 0
## A bird that knows gas, for the rest of the mine.
var canary: bool = false
## Rock that is about to crack.
var cracks: Array[Vector2i] = []
## Ticks until the rock splits, and ticks a cut vein still beats.
var tremor: int = 0
var roused: int = 0
## The beast of this trip, and another one that lives near it, see HunterPack.
var hunter: MineHunter = MineHunter.new()
var rival: MineHunter = MineHunter.new()
## Cells the warden has sewn shut.
var stitches: Dictionary[int, bool] = {}
## Trips on which he was sent for a tool in vain, and the one the keeper gave him for this trip.
var waited: int = 0
## The rest of what lies on the way of this trip is still to be laid out, see TripDealer.go_on.
var owes: bool = false
var gift: int = TaleTable.NONE


func save() -> Dictionary:
	return {
		"open": open,
		"owes": owes,
		"deeper": deeper,
		"opening": opening,
		"told": ids_of(told),
		"known": ids_of(known),
		"now": TaleTable.id_of(now),
		"met": met,
		"is_new": is_new,
		"more": ids_of(more),
		"unheard": ids_of(unheard),
		"seen": ids_of(seen),
		"spot": [spot.x, spot.y],
		"last": TaleTable.id_of(last),
		"last_end": int(last_end),
		"trip": trip,
		"purse": purse,
		"left": left,
		"felt": felt,
		"still": still,
		"light": light,
		"calm": calm,
		"hush": hush,
		"canary": canary,
		"tremor": tremor,
		"roused": roused,
		"hunter": hunter.save(),
		"rival": rival.save(),
		"stitches": stitches.keys(),
		"waited": waited,
		"gift": TaleTable.id_of(gift),
	}


## old: what a descent saved before 0.20.0 had under "first", for the openings.
func restore(data: Dictionary, old: Dictionary = {}) -> void:
	owes = data.get("owes", false) == true
	open = data.get("open", false) == true
	deeper = data.get("deeper", false) == true
	var made: Variant = data.get("opening", old.get("opening", NO_OPENING))
	opening = clampi(Loose.whole(made), 0, NO_OPENING)
	told = numbers_of(data.get("told", []))
	known = numbers_of(data.get("known", []))
	now = TaleTable.find(str(data.get("now", "")))
	met = data.get("met", false) == true
	is_new = data.get("is_new", false) == true and now >= 0
	more = numbers_of(data.get("more", []))
	unheard = numbers_of(data.get("unheard", []))
	seen = numbers_of(data.get("seen", []))
	spot = Loose.cell(data.get("spot", []), Vector2i(-1, -1))
	last = TaleTable.find(str(data.get("last", "")))
	last_end = clampi(Loose.whole(data.get("last_end", 0)), 0, End.MET) as End
	trip = maxi(Loose.whole(data.get("trip", 0)), 0)
	purse = maxi(Loose.whole(data.get("purse", 0)), 0)
	left = maxi(Loose.whole(data.get("left", 0)), 0) if now >= 0 else 0
	felt = data.get("felt", false) == true
	still = data.get("still", false) == true
	light = data.get("light", false) == true
	calm = data.get("calm", false) == true
	hush = clampi(Loose.whole(data.get("hush", 0)), 0, TaleRules.HUSH_TICKS)
	canary = data.get("canary", false) == true
	var shakes: Variant = data.get("tremor", old.get("tremor", 0))
	tremor = clampi(Loose.whole(shakes), 0, GroundRules.WARN_TICKS)
	var beats: Variant = data.get("roused", old.get("roused", 0))
	roused = clampi(Loose.whole(beats), 0, GroundRules.ROUSED_TICKS)
	hunter.restore(Loose.dict(data.get("hunter", {})))
	rival.restore(Loose.dict(data.get("rival", {})))
	stitches.clear()
	for key: Variant in Loose.list(data.get("stitches", [])):
		stitches[Loose.whole(key)] = true
	waited = clampi(Loose.whole(data.get("waited", 0)), 0, TaleTable.PATIENCE)
	gift = TaleTable.find(str(data.get("gift", "")))


## Tales are saved by name, so the table may grow and shrink.
static func ids_of(tales: PackedInt32Array) -> Array[String]:
	var ids: Array[String] = []
	for tale: int in tales:
		ids.append(TaleTable.id_of(tale))
	return ids


static func numbers_of(source: Variant) -> PackedInt32Array:
	var tales: PackedInt32Array = PackedInt32Array()
	for id: Variant in Loose.list(source):
		var tale: int = TaleTable.find(str(id))
		if tale >= 0 and not tales.has(tale):
			tales.append(tale)
	return tales


## This trip has it, as its own tale or besides.
func has(tale: int) -> bool:
	return tale == now or more.has(tale)


## He met what this trip had to tell, or something else on the way: rooms of earlier trips are
## still there.
func meet(tale: int = now) -> void:
	if tale == now:
		met = true
	if not TaleTable.is_valid(tale):
		return
	if not seen.has(tale):
		seen.append(tale)
	if not known.has(tale):
		known.append(tale)


## The trip is over: what it left him with ends here.
func close(sim: MineSim) -> void:
	last = now
	last_end = End.MET if met else End.MISSED
	if not met and not seen.is_empty():
		# He missed the one he heard about and found another.
		last = seen[seen.size() - 1]
		last_end = End.MET
	if deeper and TaleTable.is_place(last) and not is_new:
		# Another hermit, another crypt: what the keeper said about the first one is said.
		last = TaleTable.NONE
	trip += 1
	now = TaleTable.NONE
	met = false
	more.clear()
	unheard.clear()
	seen.clear()
	spot = Vector2i(-1, -1)
	left = 0
	felt = false
	still = false
	light = false
	calm = false
	hush = 0
	cracks.clear()
	stitches.clear()
	HunterPack.leave(sim)


## At a winch: what no bag holds changes hands.
func deliver() -> int:
	var paid: int = purse
	purse = 0
	return paid


## Metres to the place the keeper speaks of, 0 when he speaks of none.
func depth_told(offset: int = 0) -> int:
	return spot.y + 1 + offset if spot.y >= 0 else 0
