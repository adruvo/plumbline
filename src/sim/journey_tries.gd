class_name JourneyTries
extends RefCounted
## Another try at a mine whose heart he has not brought up yet: the places he solved there are still
## open, and he begins at the winch under them: he does the same thing twice only where he failed,
## and the way down he knows is not dug again. Once a heart came out of a kind
## of mine, all of them are shut again for who comes back. Static functions.

## Tally with one bit for each place that was open from the start and that he has not come to yet.
const OPEN: String = "journey_open"
## Marks of a place that are in the way until it is done, see JourneyShapes.
const SHUT: PackedStringArray = ["c", "d", "4"]
const PLACES: int = 3
const ALL: int = (1 << PLACES) - 1


## Before Journey.begin.
static func begin(sim: MineSim, profile: Profile) -> void:
	var nature: int = sim.world.nature
	if profile.mines_seen & (1 << nature) != 0:
		sim.tally[TwistRules.AGAIN] = 1
	var open: int = (profile.places_open >> (nature * PLACES)) & ALL
	if open != 0:
		sim.tally[OPEN] = open


## The mine is over, however it ended.
static func close(sim: MineSim, profile: Profile) -> void:
	if not sim.tally.has(Journey.EXPEDITION):
		return
	var nature: int = sim.world.nature
	profile.mines_seen |= 1 << nature
	var bits: int = 0
	if sim.state != MineSim.State.WON:
		for number: int in PLACES:
			bits |= 1 << number if sim.journey.is_done(number) else 0
	profile.places_open &= ~(ALL << (nature * PLACES))
	profile.places_open |= bits << (nature * PLACES)


## The mine is laid out, and nobody was in it yet.
static func open_up(sim: MineSim, way: Journey) -> void:
	var open: int = sim.tally.get(OPEN, 0)
	for number: int in mini(PLACES, way.count()):
		if open & (1 << number) != 0:
			_leave_open(sim, way, number)


static func _leave_open(sim: MineSim, way: Journey, number: int) -> void:
	for mark: String in SHUT:
		for cell: Vector2i in way.marked(number, mark):
			sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
			if way is JourneySwing:
				(way as JourneySwing).cracks.erase(MineWorld.index(cell.x, cell.y))
	way.done[number] = 1


## All is dealt: he goes down to the winch under the last place that is open without a gap.
static func go_on(sim: MineSim) -> void:
	var open: int = sim.tally.get(OPEN, 0)
	var solved: int = 0
	while open & (1 << solved) != 0:
		solved += 1
	if solved > 0:
		sim.begin_at_station(solved)
		PatentRules.lay_out_skipped(sim)


## He comes to a place that he left open himself, or begins under it: it is said once.
static func greets(sim: MineSim, number: int) -> void:
	var open: int = sim.tally.get(OPEN, 0)
	var passed: int = open & ((1 << sim.stations) - 1)
	if sim.at_base() and passed != 0:
		sim.tally[OPEN] = open & ~passed
		Journey.tell(sim, sim.cell, Journey.Sign.STILL_OPEN, sim.stations - 1)
		return
	if number < 0 or open & (1 << number) == 0:
		return
	sim.tally[OPEN] = open & ~(1 << number)
	Journey.tell(sim, sim.cell, Journey.Sign.STILL_OPEN, number)
