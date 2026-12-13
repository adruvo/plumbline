class_name MineCable
extends RefCounted
## What the cable does beside being long and bent: the winch, sawing through the rock it is
## wrapped around, stretching, weight, heat, and the broken end that can be spliced.
## Static functions that work on a MineSim.

## Ticks between two looks at the heat.
const HEAT_STEP: int = 6
## Cells of hot rock a cable can touch without getting hotter.
const HEAT_FREE: float = 2.0
## Ticks until one hot cell more than HEAT_FREE burns the cable through.
const HEAT_TICKS: float = 9000.0
const COOL_TICKS: float = 1500.0
const VENT_HEAT: float = 10.0
const WARM: float = 0.55
## Heat left when a sheath took the burn.
const HEAT_AFTER_SHEATH: float = 0.45
const RECOIL_TICKS: int = 34
const STRETCH_SLOWDOWN: float = 8.0
const SNAP_SPEED: float = 1.9


## Tiles of cable the miner has with him on this trip.
static func limit(sim: MineSim) -> float:
	return maxf(sim.gear.cable_length + sim.spare_cable - sim.splice_loss, 1.0)


## The same with the stretch of a spring line.
static func reach(sim: MineSim) -> float:
	return limit(sim) * (1.0 + sim.gear.stretch)


## 0 up to the normal length, 1 when stretched as far as it goes.
static func strain(sim: MineSim, length: float) -> float:
	if sim.gear.stretch <= 0.0:
		return 0.0
	var normal: float = limit(sim)
	return clampf((length - normal) / (normal * sim.gear.stretch), 0.0, 1.0)


## Extra ticks of one step with this much cable out.
static func drag(sim: MineSim, length: float, move: Vector2i) -> int:
	var extra: float = strain(sim, length) * STRETCH_SLOWDOWN
	if sim.gear.weight > 0.0:
		# Heavy links pull down: the way down is easy, every other way is not.
		extra += -1.0 if move == Vector2i.DOWN else sim.gear.weight * length
	return roundi(extra)


## Ticks the winch needs for the next tile.
static func reel_ticks(sim: MineSim) -> int:
	var ticks: float = float(sim.gear.reel_ticks(sim.rope.corner_count()))
	if strain(sim, sim.rope.length()) > 0.0:
		ticks /= SNAP_SPEED
	if sim.gear.has_relic(RelicTable.BALLAST):
		ticks /= 1.0 + float(sim.cargo_count()) / float(maxi(sim.gear.bag_size, 1))
	if sim.gear.has_relic(RelicTable.COIL):
		ticks /= 1.0 + sim.heat
	return maxi(ceili(ticks), 2)


## The rope one cell shorter: its end in the open neighbor that shortens it the most.
## Null when there is no way back.
static func pulled(sim: MineSim, rope: CableRope) -> CableRope:
	var best: CableRope = null
	var best_length: float = rope.length() - 0.0001
	if best_length <= 0.0:
		return null
	var from: Vector2i = rope.end_cell()
	for dir: Vector2i in MineSim.DIRS:
		var target: Vector2i = from + dir
		if target.y < MineWorld.SURFACE_ROW or sim.world.is_solid(target.x, target.y):
			continue
		if sim.rock_at(target):
			continue
		var moved: CableRope = rope.duplicate_rope()
		moved.move_end(target)
		var length: float = moved.length()
		if length < best_length:
			best_length = length
			best = moved
	return best


## One tile of cable ran over every bend: the Shale Deeps rule. Soft rock wears away under
## the cable until the bend falls out of it.
static func saw(sim: MineSim) -> void:
	for at: int in range(sim.rope.points.size() - 1, 0, -1):
		if at >= sim.rope.points.size():
			continue
		var tile: Vector2i = sim.rope.corner_tile(at)
		if not MineWorld.in_grid(tile.x, tile.y):
			continue
		var kind: int = sim.world.tile(tile.x, tile.y)
		var layer: int = MineWorld.layer_of(tile.y)
		if not Tiles.sawable(kind, layer, sim.gear.saws_any_rock):
			continue
		var key: int = MineWorld.index(tile.x, tile.y)
		var left: int = sim.damage.get(key, Tiles.hp(kind)) - sim.gear.saw_power
		if left > 0:
			sim.damage[key] = left
			sim.dirty_cells.append(tile)
			sim.emit(MineSim.Ev.SAW, tile, kind)
			continue
		sim.count("sawn")
		sim.emit(MineSim.Ev.SAWN, tile, kind)
		sim.break_tile(tile, false)
		if sim.cable_cut:
			return


## The Kiln rule: cable that lies beside hot rock heats up, and at full heat it burns
## through at the hottest place.
static func update_heat(sim: MineSim) -> void:
	if sim.ticks % HEAT_STEP != 0:
		return
	sim.hot_cells.clear()
	var load_sum: float = 0.0
	if not sim.cable_cut and not sim.at_base():
		for cell: Vector2i in sim.rope.cells():
			var key: int = MineWorld.index(cell.x, cell.y)
			if cell.y >= 0 and sim.water.has(key):
				load_sum -= 1.0
			elif cell.y >= MineWorld.LAYER2_ROW and _is_hot(sim, cell):
				load_sum += 1.0
				sim.hot_cells.append(cell)
			if sim.jets.has(key):
				load_sum += VENT_HEAT
	var before: float = sim.heat
	if load_sum > HEAT_FREE:
		sim.heat += ((load_sum - HEAT_FREE) / HEAT_TICKS * sim.gear.heat_rate * float(HEAT_STEP))
	else:
		sim.heat = maxf(sim.heat - float(HEAT_STEP) / COOL_TICKS, 0.0)
	if sim.at_base():
		sim.heat = 0.0
	if before < WARM and sim.heat >= WARM:
		sim.emit(MineSim.Ev.HEAT_WARN, sim.cell)
	sim.peak("heat_peak", int(minf(sim.heat, 1.0) * 100.0))
	if sim.heat >= 1.0:
		var at: Vector2i = sim.cell
		if not sim.hot_cells.is_empty():
			at = sim.hot_cells[sim.hot_cells.size() / 2]
		sim.emit(MineSim.Ev.BURN, at)
		sim.heat = 0.0 if sim.cut_cable(at) else HEAT_AFTER_SHEATH


static func _is_hot(sim: MineSim, cell: Vector2i) -> bool:
	if sim.world.beside_hot(cell.x, cell.y):
		return true
	for dir: Vector2i in MineSim.DIRS:
		if sim.lava.has(MineWorld.index(cell.x + dir.x, cell.y + dir.y)):
			return true
	return false


## Remembers the part of the cable between the winch and the cut, for a splice.
static func keep_stump(sim: MineSim, at: Vector2i) -> void:
	sim.stump = null
	if not sim.gear.can_splice:
		return
	var rope: CableRope = sim.rope.duplicate_rope()
	for step: int in 200:
		if rope == null or rope.length() < 1.0:
			return
		if not rope.crosses_cell(at) and rope.end_cell() != at:
			sim.stump = rope
			return
		rope = pulled(sim, rope)


## Ties the broken end to the harness when the miner stands at it. The knot costs cable.
static func try_splice(sim: MineSim) -> void:
	if not sim.cable_cut or sim.stump == null:
		return
	var gap: Vector2i = (sim.cell - sim.stump.end_cell()).abs()
	if gap.x + gap.y > 1:
		return
	for cell: Vector2i in sim.stump.cells():
		for dir: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var near: Vector2i = cell + dir
			if sim.world.is_solid(near.x, near.y) and sim.stump.crosses_cell(near):
				# Rock came down on the loose end: nothing left to tie.
				sim.stump = null
				return
	sim.stump.move_end(sim.cell)
	sim.rope = sim.stump
	sim.stump = null
	sim.cable_cut = false
	sim.splice_loss += CableTable.SPLICE_LOSS
	sim.count("splices")
	sim.emit(MineSim.Ev.SPLICE, sim.cell)


## A fresh cable from a winch to the miner, who stands on the surface with it or somewhere
## in the same open hall.
static func restring(sim: MineSim, winch: Vector2i) -> void:
	sim.anchor = winch
	sim.stump = null
	sim.splice_loss = 0.0
	sim.heat = 0.0
	sim.rope.reset(winch)
	var corners: Array[Vector2i] = [sim.cell]
	if winch == MineWorld.STATION:
		# Along the ceiling of the hall, over the stumps of rock on its floor.
		corners = [
			Vector2i(winch.x, MineWorld.LAYER3_ROW),
			Vector2i(sim.cell.x, MineWorld.LAYER3_ROW),
			sim.cell,
		]
	var at: Vector2i = winch
	for corner: Vector2i in corners:
		while at != corner:
			at += (corner - at).sign()
			sim.rope.move_end(at)
