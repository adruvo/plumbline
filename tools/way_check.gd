class_name WayCheck
extends RefCounted
## Whether a mine can be finished: from every winch there is a way to the next one, to every place
## on it and to the heart, through rock his drill bites and no longer than his cable. Run by
## tools\balance.cmd ways over many mines and by journey_ways_test.gd over a few. Static functions.

## Levels of cable and drill of the poorest bot that got on from each winch of a journey, by its
## row, see tools\balance.cmd seven.
const LEAST: Dictionary[int, Vector2i] = {
	-1: Vector2i(5, 4),
	30: Vector2i(5, 4),
	64: Vector2i(5, 4),
	120: Vector2i(5, 4),
	172: Vector2i(5, 4)
}
## Nobody digs the shortest way there is: this much of the cable is left for it.
const SPARE: float = 0.05
## The daily dig has no goal but depth: the way has to go on for this share of the cable. The way to
## the gap of a plate takes the rest.
const LENT: float = 0.8
const STRAIGHT: int = 10
const SLANTED: int = 14


## A mine of a career with so many hearts in the yard, 0 for the first one. open: one bit for each
## place he solved there on an earlier try.
static func career(world_seed: int, nature: int, hearts: int, open: int = 0) -> MineSim:
	var profile: Profile = Profile.new()
	profile.levels = _levels(-1)
	profile.hearts = mini(hearts, 1)
	profile.places_open = open << (nature * JourneyTries.PLACES)
	for other: int in range(1, NatureTable.COUNT):
		if other != nature and profile.natures_won.size() < hearts - 1:
			profile.natures_won.append(other)
	var world: MineWorld = MineWorld.generate_career(world_seed, nature)
	var sim: MineSim = MineSim.new(world_seed, profile.levels, world)
	sim.goal_layer = DemoRules.LAST_LAYER
	GreatWinch.open(profile, sim)
	return sim


## The mine without a bottom, this many rounds down.
static func endless(world_seed: int, rounds: int) -> MineSim:
	var sim: MineSim = EndlessRules.start(world_seed, _levels(MineWorld.STATION.y), CableTable.LINE)
	for number: int in rounds:
		sim = EndlessRules.next(sim)
	return sim


## What nobody gets to in it, empty when all is well.
static func shut(sim: MineSim, is_lent: bool = false) -> PackedStringArray:
	var wrong: PackedStringArray = PackedStringArray()
	var way: Journey = sim.journey
	for winch: Vector2i in _winches(sim):
		if not is_lent:
			sim.set_levels(_levels(winch.y))
			_weakens(sim)
		var most: float = MineCable.limit(sim) * (1.0 - SPARE)
		var under: String = "under row %d" % winch.y
		var rows: Vector2i = MineWorld.range_below(winch)
		for number: int in way.places.size():
			var mouth: Vector2i = Vector2i(Journey.SHAFT, way.area(number).position.y)
			if mouth.y < winch.y or mouth.y > rows.y:
				continue
			_check(sim, winch, mouth, most, "place %d %s" % [number + 1, under], wrong)
			_let_through(sim, number)
		if winch != MineWorld.HEART_STATION:
			_check(sim, winch, _next(sim, winch), most, "the winch %s" % under, wrong)
		elif sim.goal_layer == DemoRules.LAST_LAYER:
			_check(sim, winch, sim.heart_home, most, "the heart", wrong)
		else:
			var floor_of_it: Vector2i = Vector2i(Journey.SHAFT, MineWorld.HEART_ROW + 1)
			_check(sim, winch, floor_of_it, most, "the bottom", wrong)
	return wrong


## The daily dig asks for depth only: from both of its winches the way goes on to the next one, or
## as far as the lent cable.
static func shut_daily(sim: MineSim) -> PackedStringArray:
	var wrong: PackedStringArray = PackedStringArray()
	var most: float = MineCable.limit(sim)
	for winch: Vector2i in _winches(sim):
		if winch.y >= MineWorld.STATION.y:
			break
		var wanted: int = mini(floori(most * LENT), _next(sim, winch).y - winch.y)
		var lowest: int = _lowest(sim, winch, most)
		if lowest < wanted:
			wrong.append("%d rows down from row %d, not %d" % [lowest, winch.y, wanted])
	return wrong


static func _lowest(sim: MineSim, winch: Vector2i, most: float) -> int:
	var lowest: int = 0
	var far: Dictionary[Vector2i, int] = lengths(sim, winch)
	for cell: Vector2i in far:
		if float(far[cell]) / STRAIGHT <= most:
			lowest = maxi(lowest, cell.y - winch.y)
	return lowest


static func _levels(row: int) -> Dictionary:
	var kit: Vector2i = LEAST[row]
	return {"cable": kit.x, "drill": kit.y}


static func _winches(sim: MineSim) -> Array[Vector2i]:
	var all: Array[Vector2i] = [sim.anchor]
	if sim.world.has_landing and sim.anchor.y < MineWorld.LANDING.y:
		all.append(MineWorld.LANDING)
	for winch: Vector2i in MineWorld.STATIONS:
		if winch.y > sim.anchor.y:
			all.append(winch)
	return all


static func _next(sim: MineSim, winch: Vector2i) -> Vector2i:
	if sim.world.has_landing and winch.y < MineWorld.LANDING.y:
		return MineWorld.LANDING
	for next: Vector2i in MineWorld.STATIONS:
		if next.y > winch.y:
			return next
	return MineWorld.HEART_STATION


## Under any winch he may have taken the sticks that leave less of his drill, see TwistRules.
static func _weakens(sim: MineSim) -> void:
	var never: PackedInt32Array = TwistTable.never[sim.world.nature]
	if sim.tally.has(Journey.EXPEDITION) and not never.has(TwistTable.POWDER):
		TwistRules.take(sim, TwistTable.POWDER)


## As if he had done everything there.
static func _let_through(sim: MineSim, number: int) -> void:
	var way: Journey = sim.journey
	for mark: String in ["c", "d"]:
		for cell: Vector2i in way.marked(number, mark):
			sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	way.let_through(sim, number)


static func _check(
	sim: MineSim, from: Vector2i, to: Vector2i, most: float, what: String, wrong: PackedStringArray
) -> void:
	var far: Dictionary[Vector2i, int] = lengths(sim, from)
	if not far.has(to):
		wrong.append("%s is shut" % what)
	elif float(far[to]) / STRAIGHT > most:
		var tiles: int = far[to] / STRAIGHT
		wrong.append("%s is %d m of cable away, %d are his" % [what, tiles, int(most)])


## Tenths of a metre of cable from one cell to all others through what he can dig. The cable goes
## slanted where it has room beside the corner.
static func lengths(sim: MineSim, from: Vector2i) -> Dictionary[Vector2i, int]:
	var seen: Dictionary[Vector2i, int] = {}
	var waits: Dictionary[int, Array] = {0: [from]}
	var now: int = 0
	var last: int = 0
	while now <= last:
		for cell: Vector2i in waits.get(now, []):
			if seen.has(cell):
				continue
			seen[cell] = now
			for x: int in range(-1, 2):
				for y: int in range(-1, 2):
					var next: Vector2i = cell + Vector2i(x, y)
					if seen.has(next) or next.y < from.y or not _opens(sim, next):
						continue
					var slants: bool = x != 0 and y != 0
					if slants and not _opens(sim, cell + Vector2i(x, 0)):
						if not _opens(sim, cell + Vector2i(0, y)):
							continue
					var then: int = now + (SLANTED if slants else STRAIGHT)
					if not waits.has(then):
						waits[then] = []
					waits[then].append(next)
					last = maxi(last, then)
		waits.erase(now)
		now += 1
	return seen


static func _opens(sim: MineSim, cell: Vector2i) -> bool:
	if not MineWorld.in_grid(cell.x, cell.y):
		return false
	if not sim.world.is_solid(cell.x, cell.y):
		return true
	var kind: int = sim.world.tile(cell.x, cell.y)
	if Tiles.hp(kind) <= 0:
		return false
	var blasts: bool = TwistRules.has(sim, TwistTable.POWDER)
	return MineDig.strength(sim, kind) > 0 or (blasts and not MineHazards.BLAST_PROOF.has(kind))
