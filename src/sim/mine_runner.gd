class_name MineRunner
extends RefCounted
## The runner: a hook with a bag that climbs the cable on its own. The miner sends the ore he
## has with him up and goes on digging. What is on its way is as safe as the cable it hangs
## on: every bend slows it and is sawed at as it passes, a shut valve holds it, and a cut drops
## it into the mine where it was. MineSim.runner holds the state.

## Value of the event RUNNER.
enum Sign { SENT, BEND, HOME, LOST, REFUSED }

## Share of the speed of the winch at which it climbs.
const SPEED: float = 0.7
## Tiles of cable it needs over the miner.
const LEAST: float = 4.0

## The bags on their way, and how many tiles of cable are still over each of them.
var loads: Array[PackedInt32Array] = []
var places: PackedFloat32Array = PackedFloat32Array()
## Bags sent since the miner stood at a winch.
var sent: int = 0


## Why it does not go now, as a key for the player, "" when it does.
static func refusal(sim: MineSim) -> String:
	if sim.gear.runner <= 0:
		return "GAME_RUNNER_NONE"
	if sim.cable_cut:
		return "GAME_RUNNER_CUT"
	if sim.runner.left(sim) <= 0:
		return "GAME_RUNNER_OUT"
	var out: float = sim.rope.length() + float(sim.rigging.steps_home(MineRigging.ring(sim)))
	if sim.at_base() or out < LEAST or sim.carries_heart:
		return "GAME_RUNNER_NEAR"
	return "GAME_RUNNER_EMPTY" if sim.cargo_count() == 0 else ""


## Bags that can still be sent on this trip.
func left(sim: MineSim) -> int:
	return maxi(sim.gear.runner - sent, 0)


func send(sim: MineSim) -> bool:
	if not refusal(sim).is_empty():
		sim.emit(MineSim.Ev.RUNNER, sim.cell, Sign.REFUSED)
		return false
	loads.append(sim.cargo.duplicate())
	places.append(sim.rope.length())
	sent += 1
	sim.cargo.fill(0)
	sim.count("sent")
	sim.emit(MineSim.Ev.RUNNER, sim.cell, Sign.SENT)
	return true


func update(sim: MineSim) -> void:
	if loads.is_empty() or sim.cable_cut or sim.pinched:
		return
	var long: float = sim.rope.length()
	for at: int in range(loads.size() - 1, -1, -1):
		var before: float = minf(places[at], long)
		var bends: PackedInt32Array = bends_over(sim.rope, before)
		var slow: float = 1.0 + sim.gear.corner_friction * float(sim.strand.braking(bends.size()))
		var speed: float = sim.gear.reel_speed * SPEED / slow
		places[at] = before - speed / float(Loadout.TICKS_PER_SECOND)
		if not bends.is_empty():
			var bend: int = bends[bends.size() - 1]
			if bend < sim.rope.points.size() and reach_of(sim.rope, bend) > places[at]:
				_pass_bend(sim, bend)
				if sim.cable_cut:
					return
		if places[at] > 0.0:
			continue
		if sim.rigging.loads.take(sim, loads[at]):
			loads.remove_at(at)
			places.remove_at(at)
		else:
			_arrive(sim, at)


## It runs over a bend like the cable does behind the winch: soft rock gives way, a rope of
## hemp loses threads.
func _pass_bend(sim: MineSim, bend: int) -> void:
	sim.emit(MineSim.Ev.RUNNER, sim.rope.points[bend] / CableRope.UNIT, Sign.BEND)
	MineCable.chafe(sim, 1.0)
	if not sim.cable_cut:
		MineCable.saw_at(sim, bend)


func _arrive(sim: MineSim, at: int) -> void:
	var ores: PackedInt32Array = loads[at]
	loads.remove_at(at)
	places.remove_at(at)
	MineItems.pay(sim, ores, sim.anchor)
	sim.emit(MineSim.Ev.RUNNER, sim.anchor, Sign.HOME)


## Everything on its way is taken off the cable at the winch: the miner is there himself, or
## they have pulled it in without him.
func come_home(sim: MineSim) -> void:
	while not loads.is_empty():
		_arrive(sim, loads.size() - 1)


## The cable is cut: what hangs on it falls to where it is.
func drop(sim: MineSim) -> void:
	for at: int in loads.size():
		var cell: Vector2i = sim.rope.open_cell(
			point_at(sim.rope, places[at]) * float(CableRope.UNIT)
		)
		if cell.y < 0:
			# It was all but home.
			MineItems.pay(sim, loads[at], sim.anchor)
			sim.emit(MineSim.Ev.RUNNER, sim.anchor, Sign.HOME)
			continue
		for ore: int in Tiles.ORE_COUNT:
			MineItems.add_drop(sim, cell, ore, loads[at][ore])
		sim.emit(MineSim.Ev.RUNNER, cell, Sign.LOST)
	loads.clear()
	places.clear()


## A place on the cable, this many tiles from the winch, in tile units.
static func point_at(rope: CableRope, tiles: float) -> Vector2:
	var rest: float = maxf(tiles, 0.0)
	for at: int in rope.points.size():
		var from: Vector2 = Vector2(rope.points[at]) / float(CableRope.UNIT)
		var to: Vector2i = rope.points[at + 1] if at + 1 < rope.points.size() else rope.end
		var gap: Vector2 = Vector2(to) / float(CableRope.UNIT) - from
		if rest <= gap.length():
			return from + gap.limit_length(rest)
		rest -= gap.length()
	return Vector2(rope.end) / float(CableRope.UNIT)


## Tiles of cable between the winch and a point of the rope.
static func reach_of(rope: CableRope, point: int) -> float:
	var tiles: float = 0.0
	for at: int in mini(point, rope.points.size() - 1):
		tiles += Vector2(rope.points[at + 1] - rope.points[at]).length()
	return tiles / float(CableRope.UNIT)


## The bends between a place on the cable and the winch, from the winch down.
static func bends_over(rope: CableRope, tiles: float) -> PackedInt32Array:
	var bends: PackedInt32Array = PackedInt32Array()
	var reach: float = 0.0
	for at: int in range(1, rope.points.size()):
		reach += Vector2(rope.points[at] - rope.points[at - 1]).length() / float(CableRope.UNIT)
		if reach >= tiles:
			break
		if rope.kinds[at] == CableRope.CORNER:
			bends.append(at)
	return bends


## Pieces on their way.
func count() -> int:
	var total: int = 0
	for ores: PackedInt32Array in loads:
		for amount: int in ores:
			total += amount
	return total


func save() -> Dictionary:
	var bags: Array = []
	for at: int in loads.size():
		bags.append({"ores": Array(loads[at]), "place": places[at]})
	return {"sent": sent, "bags": bags}


func restore(data: Dictionary) -> void:
	sent = maxi(Loose.whole(data.get("sent", 0)), 0)
	loads.clear()
	places.clear()
	var raw: Variant = data.get("bags", [])
	if not raw is Array:
		return
	var bags: Array = raw
	for entry: Variant in bags:
		var bag: Dictionary = Loose.dict(entry)
		var ores: PackedInt32Array = PackedInt32Array()
		ores.resize(Tiles.ORE_COUNT)
		var pieces: Variant = bag.get("ores", [])
		if pieces is Array:
			var list: Array = pieces
			for ore: int in mini(list.size(), Tiles.ORE_COUNT):
				ores[ore] = maxi(Loose.whole(list[ore]), 0)
		loads.append(ores)
		places.append(maxf(Loose.number(bag.get("place", 0.0)), 0.0))
