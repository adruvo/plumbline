class_name MineTales
extends RefCounted
## What this trip has to tell, from the sixth one on: one tale of TaleTable at a time, dealt
## while the miner stands at a winch. Every one is dealt once before any comes again, then the
## hunters, the bets and the moods of the rock go on. In the endless mine all of them do, so a
## round never runs out of tales. Contracts and the digs of the day and the week have none.
## TaleRules has what each of them does. MineSim.tales holds the state.

## How the last trip ended for its tale.
enum End { MISSED, MET, LOST }

const SALT: int = 0x7A1E
## Rows over the end of the cable in which a room may lie, and tiles beside the way down.
const NEAR_END: int = 16
const GAPS: Vector2i = Vector2i(2, 6)
## Row the cable has to reach before the tales of the shale are told.
const SHALE_REACH: int = 40
## Chance of a tale once all of a layer are told, and of a hunter that is known already on a
## trip that brings something else.
const AGAIN_CHANCE: float = 0.75
const HUNTER_CHANCE: float = 0.22

## True in a mine of a career, and in the mine without a bottom.
var open: bool = false
## The mine without a bottom: there every tale may come again, whoever knows them all by now.
var deeper: bool = false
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
## Ticks until something happens, or until the time of a bet is up, and rows it is about.
var left: int = 0
var goal: int = 0
## Deepest row and most bends of this trip.
var deep: int = 0
## Presents that last until he is home: a sharp drill, wet felt on the cable, magnets asleep,
## ore without weight, a rock that holds still, and ticks without breathing.
var edge: int = 0
var felt: bool = false
var still: bool = false
var light: bool = false
var calm: bool = false
var hush: int = 0
## A bird that knows gas, for the rest of the mine.
var canary: bool = false
## Rock that is about to crack.
var cracks: Array[Vector2i] = []
## The old machine: its cell and the rows it still digs.
var engine: Vector3i = Vector3i(-1, -1, 0)
var hunter: MineHunter = MineHunter.new()
## Trips on which he was sent for a tool in vain, and the one the keeper gave him for this trip.
var waited: int = 0
var gift: int = TaleTable.NONE


func save() -> Dictionary:
	return {
		"open": open,
		"deeper": deeper,
		"told": ids_of(told),
		"known": ids_of(known),
		"now": id_of(now),
		"met": met,
		"is_new": is_new,
		"more": ids_of(more),
		"unheard": ids_of(unheard),
		"seen": ids_of(seen),
		"spot": [spot.x, spot.y],
		"last": id_of(last),
		"last_end": int(last_end),
		"trip": trip,
		"purse": purse,
		"left": left,
		"goal": goal,
		"deep": deep,
		"edge": edge,
		"felt": felt,
		"still": still,
		"light": light,
		"calm": calm,
		"hush": hush,
		"canary": canary,
		"engine": [engine.x, engine.y, engine.z],
		"hunter": hunter.save(),
		"waited": waited,
		"gift": id_of(gift),
	}


func restore(data: Dictionary) -> void:
	open = data.get("open", false) == true
	deeper = data.get("deeper", false) == true
	told = numbers_of(data.get("told", []))
	known = numbers_of(data.get("known", []))
	now = TaleTable.IDS.find(str(data.get("now", "")))
	met = data.get("met", false) == true
	is_new = data.get("is_new", false) == true
	more = numbers_of(data.get("more", []))
	unheard = numbers_of(data.get("unheard", []))
	seen = numbers_of(data.get("seen", []))
	var place: Array = _list(data.get("spot", []))
	if place.size() == 2:
		spot = Vector2i(Loose.whole(place[0]), Loose.whole(place[1]))
	last = TaleTable.IDS.find(str(data.get("last", "")))
	last_end = clampi(Loose.whole(data.get("last_end", 0)), 0, End.LOST) as End
	trip = maxi(Loose.whole(data.get("trip", 0)), 0)
	purse = maxi(Loose.whole(data.get("purse", 0)), 0)
	left = maxi(Loose.whole(data.get("left", 0)), 0)
	goal = maxi(Loose.whole(data.get("goal", 0)), 0)
	deep = maxi(Loose.whole(data.get("deep", 0)), 0)
	edge = clampi(Loose.whole(data.get("edge", 0)), 0, TaleRules.EDGE)
	felt = data.get("felt", false) == true
	still = data.get("still", false) == true
	light = data.get("light", false) == true
	calm = data.get("calm", false) == true
	hush = clampi(Loose.whole(data.get("hush", 0)), 0, TaleRules.HUSH_TICKS)
	canary = data.get("canary", false) == true
	var machine: Array = _list(data.get("engine", []))
	if machine.size() == 3:
		engine = Vector3i(Loose.whole(machine[0]), Loose.whole(machine[1]), Loose.whole(machine[2]))
	hunter.restore(Loose.dict(data.get("hunter", {})))
	waited = clampi(Loose.whole(data.get("waited", 0)), 0, TaleTable.PATIENCE)
	gift = TaleTable.IDS.find(str(data.get("gift", "")))


static func id_of(tale: int) -> String:
	return TaleTable.IDS[tale] if TaleTable.is_valid(tale) else ""


## Tales are saved by name, so the table may grow.
static func ids_of(tales: PackedInt32Array) -> Array[String]:
	var ids: Array[String] = []
	for tale: int in tales:
		ids.append(id_of(tale))
	return ids


static func numbers_of(source: Variant) -> PackedInt32Array:
	var tales: PackedInt32Array = PackedInt32Array()
	for id: Variant in _list(source):
		var tale: int = TaleTable.IDS.find(str(id))
		if tale >= 0 and not tales.has(tale):
			tales.append(tale)
	return tales


static func _list(value: Variant) -> Array:
	if value is Array:
		var list: Array = value
		return list
	return []


## A mine of a career: this miner has heard these tales. Deals the first one when he is past
## his first trips.
static func begin(sim: MineSim, profile: Profile) -> void:
	join(sim, profile)
	if profile.first_dives >= FirstDives.COUNT:
		next(sim)
		RigLodes.open(sim, profile.deepest_layer)


## A mine that was begun before there were any tales goes on with them from the next trip.
static func join(sim: MineSim, profile: Profile) -> void:
	sim.tales.open = true
	sim.tales.deeper = EndlessRules.runs(sim)
	# In another mine he does not start to look all over again.
	for tale: int in TaleTable.FIRST:
		if profile.tales_told.has(tale) and not profile.tales_known.has(tale):
			sim.tales.waited = 1
	for tale: int in profile.tales_told:
		if not sim.tales.told.has(tale):
			sim.tales.told.append(tale)
	for tale: int in profile.tales_known:
		if not sim.tales.known.has(tale):
			sim.tales.known.append(tale)


## The profile keeps what was told and met. What he heard at the winch before he left for
## another mine is told again there: he never went down for it.
static func note(profile: Profile, sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	for tale: int in tales.told:
		var ahead: bool = (tale == tales.now and tales.is_new) or tales.unheard.has(tale)
		var waits: bool = ahead and sim.away == 0 and not tales.known.has(tale)
		if not waits and not profile.tales_told.has(tale):
			profile.tales_told.append(tale)
	TaleRules.keep_tools(profile, sim)
	for tale: int in sim.tales.known:
		if not profile.tales_known.has(tale):
			profile.tales_known.append(tale)


## The layer he digs in from this winch, as far as his cable goes: 1 to 5.
static func layer_of_trip(sim: MineSim) -> int:
	if sim.anchor != MineSim.ANCHOR:
		return MineWorld.layer_of(sim.anchor.y)
	return 2 if int(MineCable.limit(sim)) >= SHALE_REACH else 1


## Through the bottom into the next round: he takes along what he knows, and what he was told
## up there is over.
static func fall(from: MineSim, to: MineSim) -> void:
	to.tales.restore(from.tales.save())
	to.tales.engine = Vector3i(-1, -1, 0)
	next(to)


## The miner is back at a winch: how the trip ended, and what the next one brings.
static func next(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if not tales.open:
		return
	tales._close()
	tales._deal(sim)


## He begins at a lower winch: what was laid out at the surface is for another time.
static func move(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if tales.trip == 0:
		return
	RigLodes.open(sim, sim.deepest_layer)
	var waiting: PackedInt32Array = tales.unheard.duplicate()
	if tales.is_new:
		waiting.append(tales.now)
	for tale: int in waiting:
		if not tales.known.has(tale):
			tales.told.remove_at(tales.told.find(tale))
	tales._close()
	tales.last = TaleTable.NONE
	tales.trip = 1
	tales._deal(sim)


func _deal(sim: MineSim) -> void:
	var layer: int = layer_of_trip(sim)
	_lose_patience(sim, layer)
	var rng: SimRng = SimRng.new(sim.world.seed_value ^ (SALT * (told.size() + 1)) ^ (trip * 7919))
	is_new = false
	for tale: int in _deck(sim, layer, rng):
		if not _waits_already(sim, tale) and not TaleRules.lay_out(sim, tale, layer, rng):
			continue
		now = tale
		is_new = not told.has(tale)
		if is_new:
			told.append(tale)
		break
	_deal_more(sim, layer, rng)
	var known_hunter: bool = known.has(TaleTable.hunter_of(layer))
	if known_hunter and more.is_empty() and hunter.mood == MineHunter.Mood.NONE:
		if not TaleTable.is_bet(now) and rng.chance(HUNTER_CHANCE):
			hunter.settle(sim, layer, rng)


## Nobody goes without a tool because he dug past it: after two trips in vain the keeper has it.
func _lose_patience(sim: MineSim, layer: int) -> void:
	gift = TaleTable.NONE
	for tale: int in TaleTable.FIRST:
		if not TaleRules.is_due(sim, tale, layer):
			continue
		waited += 1
		if waited > TaleTable.PATIENCE:
			waited = 0
			gift = tale
			if not told.has(tale):
				told.append(tale)
			known.append(tale)
			TaleRules.keep_found(sim)
			sim.emit(MineSim.Ev.ITEM, sim.cell, TaleRules.item_of(tale))
		return
	waited = 0


## Rooms, people and hunters he may come across besides. The keeper keeps them to himself:
## their light is seen through the rock.
func _deal_more(sim: MineSim, layer: int, rng: SimRng) -> void:
	var place: Vector2i = spot
	var clock: int = left
	for tale: int in _deck(sim, layer, rng, true):
		if more.size() >= TaleTable.MORE[layer - 1]:
			break
		# What runs on the clock of the trip has it for itself.
		var alone: bool = TaleTable.is_bet(tale) or TaleRules.TIMED.has(tale)
		var second: bool = TaleTable.is_hunter(tale) and hunter.mood != MineHunter.Mood.NONE
		if tale == now or alone or second:
			continue
		if not _waits_already(sim, tale) and not TaleRules.lay_out(sim, tale, layer, rng):
			continue
		more.append(tale)
		if not told.has(tale):
			told.append(tale)
			unheard.append(tale)
	spot = place
	left = clock


## A room of an earlier trip that nobody has looked into yet and that this cable reaches.
func _waits_already(sim: MineSim, tale: int) -> bool:
	var kind: int = TaleTable.ROOM[tale]
	if kind < 0 or known.has(tale) or tale == TaleTable.Tale.STAR:
		return false
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	for room: Vector4i in sim.rooms:
		var middle: Vector2i = Vector2i(room.y, room.z) + RoomTable.size(room.x) / 2
		var way: Vector2i = (middle - sim.anchor).abs()
		if room.x != kind or room.w != 0 or middle.y < rows.x or middle.y > rows.y:
			continue
		if float(way.x + way.y + LateRoom.SPARE) <= MineCable.limit(sim):
			spot = middle
			return true
	return false


## This trip has it, as its own tale or besides.
func has(tale: int) -> bool:
	return tale == now or more.has(tale)


func _close() -> void:
	last = now
	last_end = End.MET if met else End.MISSED
	if TaleTable.is_bet(now) and not met:
		last_end = End.LOST
	elif not met and not seen.is_empty():
		# He missed the one he heard about and found another.
		last = seen[seen.size() - 1]
		last_end = End.MET
	if deeper and TaleTable.is_place(last) and not is_new:
		# Another smith, another crypt: what the keeper said about the first one is said.
		last = TaleTable.NONE
	trip += 1
	now = TaleTable.NONE
	met = false
	more.clear()
	unheard.clear()
	seen.clear()
	spot = Vector2i(-1, -1)
	left = 0
	goal = 0
	deep = 0
	edge = 0
	felt = false
	still = false
	light = false
	calm = false
	hush = 0
	cracks.clear()
	hunter.leave()


## What may be dealt from this winch, in order: first what was never told, then what he went
## past, then what may come again. only_new leaves the last ones out.
func _deck(sim: MineSim, layer: int, rng: SimRng, only_new: bool = false) -> PackedInt32Array:
	var fresh: PackedInt32Array = PackedInt32Array()
	var past: Array[int] = []
	var old: Array[int] = []
	for tale: int in TaleTable.COUNT:
		var fits: bool = (
			TaleTable.LAYER[tale] == layer or (layer == 2 and TaleTable.LAYER[tale] == 1)
		)
		if TaleTable.FIRST.has(tale):
			# He hears of a tool until he has it.
			if TaleRules.is_due(sim, tale, layer):
				fresh.insert(0, tale)
			continue
		if fits and not told.has(tale):
			fresh.append(tale)
			continue
		if tale == last:
			continue
		if fits and not known.has(tale):
			past.append(tale)
		elif (deeper or TaleTable.AGAIN.has(tale)) and (fits or TaleTable.is_bet(tale)):
			old.append(tale)
	rng.shuffle(past)
	fresh.append_array(PackedInt32Array(past))
	if not deeper and (only_new or (fresh.is_empty() and not rng.chance(AGAIN_CHANCE))):
		return fresh
	rng.shuffle(old)
	fresh.append_array(PackedInt32Array(old))
	return fresh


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


## At a winch: what no bag holds changes hands.
func deliver() -> int:
	var paid: int = purse
	purse = 0
	return paid


## Metres to the place the keeper speaks of, 0 when he speaks of none.
func depth_told(offset: int = 0) -> int:
	return spot.y + 1 + offset if spot.y >= 0 else 0
