class_name MineStrand
extends RefCounted
## What the strand itself does while it lies in the rock: a root line takes root at its
## bends, a brittle cable cracks when there are too many of them, grubs gnaw at a cable that
## lies still, and ore hangs on it with the Trolley. One per MineSim, which hands itself in.

const STEP: int = 6
## Ticks a bend has to stand until it has taken root, the cable one root lets out, and how
## many can feed the line.
const ROOT_TICKS: int = 150
const ROOT_LENGTH: float = 3.0
const ROOT_MOST: int = 9
## Ticks the winch needs to tear a root loose.
const TEAR_TICKS: int = 10
## Ticks one bend too many needs to crack a cable, and how many too many count.
const CRACK_TICKS: float = 420.0
const CRACK_MOST: int = 3
const REST_TICKS: float = 150.0
const CRACK_WARN: float = 0.3
const AFTER_SHEATH: float = 0.4
## Stress a spark puts into glass.
const SPARK_STRESS: float = 0.35
## Ticks beside a nest until a piece of the cable is gone, and how much.
const GNAW_TICKS: int = 420
const GNAW_WARN: int = 180
const GNAW_LOSS: float = 3.0

## Ticks every bend has stood, by its point in the rope.
var roots: Dictionary[Vector2i, int] = {}
## 0 whole .. 1 cracks at the last bend.
var stress: float = 0.0
## Ticks the grubs of a nest have been at the cable, by tile index.
var gnaw: Dictionary[int, int] = {}
## Ore that hangs on the cable.
var trolley: PackedInt32Array = PackedInt32Array()
## Most bends of this trip.
var trip_bends: int = 0
## Ticks the cable still slides over its bends as if there were none, see MineLiving.open_pocket.
var slick: int = 0


func _init() -> void:
	trolley.resize(Tiles.ORE_COUNT)


func update(sim: MineSim) -> void:
	slick = 0 if sim.at_base() else maxi(slick - 1, 0)
	if sim.ticks % STEP != 0:
		return
	if sim.cable_cut or sim.at_base():
		roots.clear()
		gnaw.clear()
		stress = 0.0
		return
	trip_bends = maxi(trip_bends, sim.rope.total_corners() + sim.rigging.bends_over(sim))
	if sim.gear.cable == CableTable.ROOT:
		_grow_roots(sim)
	if sim.gear.brittle > 0:
		_strain(sim)
	if sim.has_nests and sim.fork.calm_left == 0 and CableTable.BITE[sim.gear.cable] > 0.0:
		_gnaw(sim)


## The trip is over: the ore on the cable was sold, the next trip begins without bends.
func reset() -> void:
	roots.clear()
	gnaw.clear()
	stress = 0.0
	trip_bends = 0
	trolley.fill(0)


## Cable the roots, the pitons and the magnets let out on top of what is on the drum.
func extra_length(sim: MineSim) -> float:
	var extra: float = ROOT_LENGTH * float(mini(rooted(), ROOT_MOST))
	if sim.gear.has_relic(RelicTable.PULLEY):
		extra += RelicTable.PULLEY_LENGTH * float(sim.rope.piton_count())
	if sim.gear.has_relic(RelicTable.POLE):
		var held: float = float(sim.held_cells.size()) * RelicTable.POLE_LENGTH
		extra += minf(held, RelicTable.POLE_MOST)
	return extra


## Bends that have taken root.
func rooted() -> int:
	var count: int = 0
	for point: Vector2i in roots:
		count += 1 if roots[point] >= ROOT_TICKS else 0
	return count


## Forgets the bends the winch just pulled out. Returns the ticks that took.
func uproot(sim: MineSim) -> int:
	if roots.is_empty():
		return 0
	var ticks: int = 0
	for point: Vector2i in roots.keys():
		if sim.rope.points.has(point):
			continue
		ticks += tear_ticks(roots[point])
		roots.erase(point)
	return ticks


## Ticks the winch needs to tear a root of this age loose, 0 when it has not taken root.
static func tear_ticks(age: int) -> int:
	return TEAR_TICKS if age >= ROOT_TICKS else 0


## Ticks the winch will need for all the roots on the way home.
func tear_ahead() -> int:
	var ticks: int = 0
	for point: Vector2i in roots:
		ticks += tear_ticks(roots[point])
	return ticks


func trolley_count() -> int:
	var total: int = 0
	for amount: int in trolley:
		total += amount
	return total


## The miner comes upon ore his bag has no room for, dug or winched over: it goes onto the
## cable.
func hook(sim: MineSim, pile: PackedInt32Array) -> int:
	if sim.cable_cut or not sim.gear.has_relic(RelicTable.TROLLEY):
		return 0
	var hooked: int = 0
	for ore: int in range(Tiles.ORE_COUNT - 1, -1, -1):
		var amount: int = mini(pile[ore], RelicTable.TROLLEY_MOST - trolley_count())
		trolley[ore] += amount
		pile[ore] -= amount
		hooked += amount
	return hooked


## The cable is gone: what hung on it lies where the miner is.
func drop_trolley(sim: MineSim) -> void:
	for ore: int in Tiles.ORE_COUNT:
		if trolley[ore] > 0 and sim.cell.y >= 0:
			MineItems.add_drop(sim, sim.cell, ore, trolley[ore])
	trolley.fill(0)


## Bends that slow the winch down right now.
func braking(bends: int) -> int:
	return 0 if slick > 0 else bends


## Multiplier of the price of ore on this trip.
func pay(sim: MineSim) -> float:
	if not sim.gear.has_relic(RelicTable.BEADS):
		return 1.0
	return 1.0 + RelicTable.BEADS_PAY * float(mini(trip_bends, RelicTable.BEADS_MOST))


func _grow_roots(sim: MineSim) -> void:
	for at: int in sim.rope.points.size():
		if sim.rope.kinds[at] != CableRope.CORNER:
			continue
		var point: Vector2i = sim.rope.points[at]
		var before: int = roots.get(point, 0)
		roots[point] = mini(before + STEP, ROOT_TICKS)
		if before < ROOT_TICKS and before + STEP >= ROOT_TICKS:
			sim.count("roots")
			sim.emit(MineSim.Ev.ROOTED, point / CableRope.UNIT)
	uproot(sim)


func _strain(sim: MineSim) -> void:
	var over: int = mini(sim.rope.corner_count() - sim.gear.brittle, CRACK_MOST)
	if over <= 0:
		stress = maxf(stress - float(STEP) / REST_TICKS, 0.0)
		return
	# Pulling it in is the way out, so it takes half as much on the way.
	var share: float = 0.5 if sim.reeling else 1.0
	add_stress(sim, float(over * STEP) / CRACK_TICKS * share)


func add_stress(sim: MineSim, amount: float) -> void:
	var before: float = stress
	stress += amount
	if before < CRACK_WARN and stress >= CRACK_WARN:
		sim.emit(MineSim.Ev.CRACK_WARN, sim.cell)
	if stress < 1.0:
		return
	var at: Vector2i = sim.cell
	var corner: int = sim.rope.last_corner()
	if corner >= 0:
		at = sim.rope.points[corner] / CableRope.UNIT
	sim.emit(MineSim.Ev.CRACKED, at)
	stress = 0.0 if sim.cut_cable(at) else AFTER_SHEATH


func _gnaw(sim: MineSim) -> void:
	var still: bool = sim.move_left == 0
	var touched: Dictionary[int, bool] = {}
	for cell: Vector2i in sim.rope.cells():
		for dir: Vector2i in MineSim.DIRS:
			var near: Vector2i = cell + dir
			if sim.world.tile(near.x, near.y) == Tiles.NEST:
				touched[MineWorld.index(near.x, near.y)] = true
	for key: int in gnaw.keys():
		if not touched.has(key) or not still:
			gnaw[key] -= STEP * 2
			if gnaw[key] <= 0:
				gnaw.erase(key)
	if not still:
		return
	for key: int in touched:
		var before: int = gnaw.get(key, 0)
		var after: int = before + roundi(float(STEP) * CableTable.BITE[sim.gear.cable])
		gnaw[key] = after
		if before < GNAW_WARN and after >= GNAW_WARN:
			sim.emit(MineSim.Ev.GNAW_WARN, MineWorld.cell_of(key))
		if after < GNAW_TICKS:
			continue
		gnaw[key] = 0
		sim.splice_loss += GNAW_LOSS
		sim.count("gnawed")
		sim.emit(MineSim.Ev.GNAWED, MineWorld.cell_of(key), int(GNAW_LOSS))


func save() -> Dictionary:
	var standing: Array = []
	for point: Vector2i in roots:
		standing.append([point.x, point.y, roots[point]])
	return {
		"roots": standing,
		"stress": stress,
		"trolley": Array(trolley),
		"trip_bends": trip_bends,
		"slick": slick,
	}


func restore(data: Dictionary) -> void:
	slick = clampi(Loose.whole(data.get("slick", 0)), 0, MineLiving.SLICK_TICKS)
	var standing: Variant = data.get("roots", [])
	if standing is Array:
		var rows: Array = standing
		for raw: Variant in rows:
			if raw is Array:
				var row: Array = raw
				if row.size() >= 3:
					var point: Vector2i = Vector2i(Loose.whole(row[0]), Loose.whole(row[1]))
					roots[point] = clampi(Loose.whole(row[2]), 0, ROOT_TICKS)
	stress = clampf(Loose.number(data.get("stress", 0.0)), 0.0, 0.99)
	trip_bends = maxi(Loose.whole(data.get("trip_bends", 0)), 0)
	var hung: Variant = data.get("trolley", [])
	if hung is Array:
		var ores: Array = hung
		for ore: int in mini(ores.size(), Tiles.ORE_COUNT):
			trolley[ore] = maxi(Loose.whole(ores[ore]), 0)
