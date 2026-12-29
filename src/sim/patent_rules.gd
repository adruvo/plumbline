class_name PatentRules
extends RefCounted
## The two patents of every hall: who walks up to one of the machines is asked which of the two he
## wants. The first trips are a trial, then it is bolted on. Who took the lift past a hall picks one
## of its two at the start. Static functions on a MineSim.

## Columns from the winch to the chain one hangs on: past the workbench and the brass tube.
const SIDE: int = 6
## Trips out of the hall after which it is bolted on.
const TRIALS: int = 3
## Counters of MineSim.tally: trips he came back from since he has one of a hall, and the hall he
## left with one, plus one.
const TRIPS: String = "patent_%d"
const OUT: String = "patent_out"
const BOTH_HALL: int = 1


## Mines that somebody lends the kit for have none.
static func has_any(sim: MineSim) -> bool:
	return sim.tales.open and sim.goal_layer > DemoRules.WALL_LAYER


## The patent of this hall he has, -1 for none.
static func taken(sim: MineSim, hall: int) -> int:
	for side: int in 2:
		if sim.relics.has(PatentTable.of(hall, side)):
			return PatentTable.of(hall, side)
	return -1


## Trips until it is bolted on, 0 when it is.
static func trials_left(sim: MineSim, hall: int) -> int:
	return maxi(TRIALS - Loose.whole(sim.tally.get(TRIPS % hall, 0)), 0)


static func can_take(sim: MineSim, hall: int) -> bool:
	if not has_any(sim) or sim.stations <= hall:
		return false
	if has_both(sim, hall):
		return false
	return taken(sim, hall) < 0 or trials_left(sim, hall) > 0 or takes_both(sim, hall)


## The Swinging heart in the yard: he can have both of the hall in the middle.
static func takes_both(sim: MineSim, hall: int) -> bool:
	return hall == BOTH_HALL and sim.gifts.has(HeartTable.Gift.PATENTS)


static func has_both(sim: MineSim, hall: int) -> bool:
	return sim.relics.has(PatentTable.of(hall, 0)) and sim.relics.has(PatentTable.of(hall, 1))


static func place(hall: int, side: int) -> Vector2i:
	return MineWorld.STATIONS[hall] + Vector2i(SIDE if side == 1 else -SIDE, 0)


## The hall he is in, -1 for none.
static func hall_at(cell: Vector2i) -> int:
	for hall: int in MineWorld.STATIONS.size():
		var top: int = MineWorld.range_below(MineWorld.STATIONS[hall]).x
		if cell.y >= top and cell.y < top + MineWorld.HALL_ROWS:
			return hall
	return -1


## The floor between the two machines is swept when the winch of the hall starts: nobody has to dig
## his way to a patent.
static func sweep(sim: MineSim, hall: int) -> void:
	if not has_any(sim):
		return
	var winch: Vector2i = MineWorld.STATIONS[hall]
	for x: int in range(winch.x - SIDE - 1, winch.x + SIDE + 2):
		for y: int in range(winch.y - 2, winch.y + 1):
			if sim.world.is_solid(x, y) and sim.world.tile(x, y) != Tiles.BEDROCK:
				sim.world.set_tile(x, y, Tiles.EMPTY)
				LateRoom.touch(sim, Vector2i(x, y))
	sim.light_dirty = true


## Called for every cell he reaches.
static func enter(sim: MineSim) -> void:
	var hall: int = hall_at(sim.cell)
	if hall < 0:
		var home: int = hall_at(sim.anchor)
		if home >= 0 and taken(sim, home) >= 0:
			sim.tally[OUT] = home + 1
		return
	if sim.tally.get(OUT, 0) == hall + 1:
		sim.tally.erase(OUT)
		sim.count(TRIPS % hall)
	if not can_take(sim, hall):
		return
	for side: int in 2:
		if sim.cell.x == place(hall, side).x:
			_ask(sim, hall, side)


## Both are laid out as in a chest, the one he stands at first. The one he has is no news, and who
## may have both gets the second one without a question.
static func _ask(sim: MineSim, hall: int, side: int) -> void:
	var patent: int = PatentTable.of(hall, side)
	if sim.relics.has(patent) or not sim.offer.is_empty():
		return
	if taken(sim, hall) >= 0 and takes_both(sim, hall):
		take(sim, patent)
		return
	_lay_out(sim, hall)
	sim.offer_pick = side


static func _lay_out(sim: MineSim, hall: int) -> void:
	sim.offer = PackedInt32Array([PatentTable.of(hall, 0), PatentTable.of(hall, 1)])
	sim.offer_pick = 0
	sim.emit(MineSim.Ev.OFFER, sim.cell, sim.offer[0])


static func take(sim: MineSim, patent: int) -> void:
	if sim.relics.has(patent):
		return
	var at: int = sim.relics.find(PatentTable.other(patent))
	if at >= 0 and not takes_both(sim, PatentTable.hall_of(patent)):
		sim.relics.remove_at(at)
	sim.relics.append(patent)
	MineItems.refit(sim)
	sim.emit(MineSim.Ev.PATENT, sim.cell, patent)


## Lays out the two of the first hall above him that he has none of. False when there is none left.
static func lay_out_skipped(sim: MineSim) -> bool:
	if not has_any(sim) or not sim.offer.is_empty():
		return false
	for hall: int in sim.stations - 1:
		if taken(sim, hall) < 0:
			_lay_out(sim, hall)
			return true
	return false
