class_name TripLog
extends RefCounted
## What held the miner back on a trip: the winch house names the part that helps against it,
## see ShopAdvice. Watches a MineSim while he is away from the winch. MineSim.log holds it.

enum Stop { AIR, BAG, CABLE, ROCK, HEAT, BENDS }

const COUNT: int = 6
const IDS: PackedStringArray = ["air", "bag", "cable", "rock", "heat", "bends"]
## Shares of air and cable that count as the last bit of it.
const LAST_AIR: float = 0.2
const LAST_CABLE: float = 0.05
## Blows that bounce off before the rock is called too hard.
const BLOWS: int = 2
## Home with less than this share of the air is a narrow escape.
const NARROW: float = 0.1
const HOT: float = 0.75
const MANY_BENDS: int = 6

var air: float = 1.0
var cable: float = 1.0
var blows: int = 0
var heat: float = 0.0
var bends: int = 0
var full: bool = false
## Share of the air that was left at the end of the last trip.
var home_air: float = 1.0
## Of the last trip, the worst first.
var stops: PackedInt32Array = PackedInt32Array()


func update(sim: MineSim) -> void:
	if sim.away <= 0:
		return
	air = minf(air, sim.air_fraction())
	heat = maxf(heat, sim.heat)
	full = full or sim.cargo_count() >= sim.gear.bag_size
	if not sim.cable_cut:
		cable = minf(cable, sim.cable_left() / MineCable.limit(sim))
		bends = maxi(bends, sim.rope.corner_count())
	for event: Vector4i in sim.events:
		if event.x == MineSim.Ev.DIG_BLOCKED and event.w != Tiles.BEDROCK:
			blows += 1
	if sim.state == MineSim.State.LOST:
		close()


## The trip is over: what stopped him, and a new page.
func close() -> void:
	stops.clear()
	if air <= LAST_AIR:
		stops.append(Stop.AIR)
	if full:
		stops.append(Stop.BAG)
	if cable <= LAST_CABLE:
		stops.append(Stop.CABLE)
	if blows >= BLOWS:
		stops.append(Stop.ROCK)
	if heat >= HOT:
		stops.append(Stop.HEAT)
	if bends >= MANY_BENDS:
		stops.append(Stop.BENDS)
	home_air = air
	air = 1.0
	cable = 1.0
	blows = 0
	heat = 0.0
	bends = 0
	full = false


func was_narrow() -> bool:
	return home_air > 0.0 and home_air <= NARROW


## What the profile keeps from a trip besides the money: who he met, and what held him back.
## The winch house is asked between two mines as well.
static func note(profile: Profile, sim: MineSim) -> void:
	TripDealer.note(profile, sim)
	note_curios(profile, sim.tally)
	EndlessRules.fetch_pack(profile, sim)
	sim.tally["stake"] = StakeRules.note(profile, sim)
	profile.stops = sim.log.stops.duplicate()
	profile.home.trip_over()


## Keeps one of every small find that came up in this mine.
static func note_curios(profile: Profile, tally: Dictionary[String, int]) -> void:
	for curio: int in CurioTable.COUNT:
		if tally.has(CurioTable.TALLY + CurioTable.IDS[curio]) and not profile.curios.has(curio):
			profile.curios.append(curio)


func save() -> Dictionary:
	return {
		"air": air,
		"home_air": home_air,
		"cable": cable,
		"blows": blows,
		"heat": heat,
		"bends": bends,
		"full": full,
		"stops": ids_of(stops),
	}


func restore(data: Dictionary) -> void:
	air = clampf(Loose.number(data.get("air", 1.0)), 0.0, 1.0)
	home_air = clampf(Loose.number(data.get("home_air", 1.0)), 0.0, 1.0)
	cable = clampf(Loose.number(data.get("cable", 1.0)), 0.0, 1.0)
	blows = maxi(Loose.whole(data.get("blows", 0)), 0)
	heat = clampf(Loose.number(data.get("heat", 0.0)), 0.0, 1.0)
	bends = maxi(Loose.whole(data.get("bends", 0)), 0)
	full = data.get("full", false) == true
	stops = numbers_of(data.get("stops", []))


## Saved by name, so the list may grow.
static func ids_of(list: PackedInt32Array) -> Array[String]:
	var ids: Array[String] = []
	for stop: int in list:
		ids.append(IDS[stop])
	return ids


static func numbers_of(source: Variant) -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	if source is Array:
		var names: Array = source
		for id: Variant in names:
			var stop: int = IDS.find(str(id))
			if stop >= 0 and not list.has(stop):
				list.append(stop)
	return list
