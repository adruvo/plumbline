class_name RigRules
extends RefCounted
## What the mine does to the fixed lines of MineRigging: the rules of the layers, hunters, falling
## rock, and what riders and weights saw. Static functions on a MineSim.

## Pieces and rules that have met, for the log: one counter for each pair.
const PAIR: String = "rig_x_"


static func note(sim: MineSim, piece: String, rule: String) -> void:
	sim.count(PAIR + piece + "_" + rule)


static func update(sim: MineSim) -> void:
	var number: int = 0
	for line: FixedLine in sim.rigging.net():
		number += 1
		if not sim.rigging.lines.has(line):
			continue
		line.age += 1
		line.clamped = maxi(line.clamped - 1, 0)
		if (sim.ticks + number) % RigTable.LOOK_TICKS == 0:
			_look(sim, line)
		if line.has_weight() and (sim.ticks + number * 5) % RigTable.SAW_TICKS == 0:
			_saw_by_itself(sim, line)
	if sim.cable == CableTable.ROOT and sim.ticks % Loadout.TICKS_PER_SECOND == 0:
		sim.rigging.recount(sim)


## One line feels what is beside it.
static func _look(sim: MineSim, line: FixedLine) -> void:
	if _is_shut_in(sim, line):
		return
	var load_sum: float = 0.0
	var hottest: Vector2i = line.hitch()
	var eater: Vector2i = Vector2i(-1, -1)
	for cell: Vector2i in line.way:
		if cell.y < 0:
			continue
		var at: int = MineWorld.index(cell.x, cell.y)
		if sim.water.has(at):
			load_sum -= 1.0
		elif cell.y >= MineWorld.LAYER2_ROW and MineCable.is_hot(sim, cell):
			load_sum += 1.0
			hottest = cell
		if sim.jets.has(at) or sim.lava.has(at):
			load_sum += MineCable.VENT_HEAT
			hottest = cell
		if cell.y >= MineWorld.LAYER5_ROW and sim.world.beside(cell.x, cell.y, Tiles.GLAND):
			eater = cell
		elif sim.has_nests and sim.world.beside(cell.x, cell.y, Tiles.NEST):
			eater = cell
	if line.parent != null:
		# Hot cells of the lines it hangs from count too: cutting a cable up does not cool it.
		load_sum += maxf(line.parent.load, 0.0)
	line.load = load_sum
	_warm(sim, line, load_sum, hottest)
	if sim.rigging.lines.has(line):
		_eat(sim, line, eater)


## Rock has come into the cells of the line. True when that parted it.
static func _is_shut_in(sim: MineSim, line: FixedLine) -> bool:
	for cell: Vector2i in line.way:
		if not sim.world.is_solid(cell.x, cell.y):
			continue
		var fresh: Array[Vector2i] = FixedLine.route(line.rope)
		if fresh.is_empty() or fresh[-1] != line.hitch():
			part(sim, line, cell, MineRigging.Sign.PARTED)
			return true
		line.measure()
		sim.rigging.renew(sim)
		return false
	return false


static func _warm(sim: MineSim, line: FixedLine, load_sum: float, at: Vector2i) -> void:
	var before: float = line.heat
	var ticks: float = float(RigTable.LOOK_TICKS)
	if load_sum > RigTable.HEAT_FREE:
		var rate: float = sim.gear.heat_rate * TaleRules.heat_rate(sim)
		line.heat += (load_sum - RigTable.HEAT_FREE) / MineCable.HEAT_TICKS * rate * ticks
	else:
		line.heat = maxf(line.heat - ticks / MineCable.COOL_TICKS, 0.0)
	if before < RigTable.HEAT_WARN and line.heat >= RigTable.HEAT_WARN:
		note(sim, "line", "heat")
		sim.emit(MineSim.Ev.RIG, at, MineRigging.Sign.WARN)
	if line == sim.rigging.line_at(MineRigging.ring(sim)) and not sim.cable_cut:
		sim.heat = maxf(sim.heat, line.heat * RigTable.HEAT_RUNS)
	if line.heat >= 1.0:
		sim.count("rig_burnt")
		line.heat = 0.0 if part(sim, line, at, MineRigging.Sign.BURNT) else 0.5


## Glands and grubs have all the time in the world: a line lies still.
static func _eat(sim: MineSim, line: FixedLine, at: Vector2i) -> void:
	if at.x < 0 or MineLiving.holds_still(sim):
		line.eaten = maxi(line.eaten - RigTable.EATEN_STEP * RigTable.LOOK_TICKS, 0)
		return
	var before: int = line.eaten
	line.eaten += RigTable.EATEN_STEP * RigTable.LOOK_TICKS
	if before < RigTable.EATEN_FULL / 2 and line.eaten >= RigTable.EATEN_FULL / 2:
		note(sim, "line", "glands" if at.y >= MineWorld.LAYER5_ROW else "grubs")
		sim.emit(MineSim.Ev.RIG, at, MineRigging.Sign.WARN)
	if line.eaten >= RigTable.EATEN_FULL:
		line.eaten = 0
		part(sim, line, at, MineRigging.Sign.PARTED)


## Share of its length a line costs: roots feed it after a while.
static func cost(sim: MineSim, line: FixedLine) -> float:
	if sim.cable != CableTable.ROOT:
		return 1.0
	return lerpf(1.0, RigTable.GROWN_COST, minf(float(line.age) / RigTable.GROW_TICKS, 1.0))


## A rider or a bag goes from one step of the line up to another: it saws at the bends between
## them, and hemp loses threads there.
static func pass_over(sim: MineSim, line: FixedLine, from: int, to: int) -> void:
	for at: int in range(line.bends.size() - 1, -1, -1):
		if at >= line.bends.size() or line.bends[at] > from or line.bends[at] <= to:
			continue
		if sim.gear.fray > 0.0:
			line.wear += sim.gear.fray * RigTable.RIDE_WEAR
			note(sim, "line", "hemp")
			if line.wear >= 1.0:
				line.wear = 0.5
				part(sim, line, line.way[line.bends[at]], MineRigging.Sign.PARTED)
				return
		_saw(sim, line, at, sim.gear.saws_any_rock)
		if not sim.rigging.lines.has(line):
			return


## The line with a weight on it runs over the bend next to the hitch all by itself.
static func _saw_by_itself(sim: MineSim, line: FixedLine) -> void:
	for at: int in range(line.points.size() - 1, -1, -1):
		if _saw(sim, line, at, true):
			note(sim, "weight", "saw")
			return


## One bite at a bend. False when the rock there does not give way to a cable.
static func _saw(sim: MineSim, line: FixedLine, bend: int, any_rock: bool) -> bool:
	if sim.gear.saw_power <= 0 and not any_rock:
		return false
	var tile: Vector2i = line.rope.corner_tile(line.points[bend])
	if not MineWorld.in_grid(tile.x, tile.y):
		return false
	var kind: int = sim.world.tile(tile.x, tile.y)
	if not Tiles.sawable(kind, MineWorld.layer_of(tile.y), any_rock):
		return false
	if kind == Tiles.SHALE or kind == Tiles.CRYSTAL:
		note(sim, "line", "shale")
	var key: int = MineWorld.index(tile.x, tile.y)
	var left: int = sim.damage.get(key, Tiles.hp(kind)) - maxi(sim.gear.saw_power, 1)
	if left > 0:
		sim.damage[key] = left
		sim.dirty_cells.append(tile)
		sim.emit(MineSim.Ev.RIG, tile, MineRigging.Sign.SAWED)
		return true
	sim.count("rig_sawn")
	sim.emit(MineSim.Ev.SAWN, tile, kind)
	sim.break_tile(tile, false)
	return true


## Something falls or goes off in this cell. Chain shrugs it off.
static func strike(sim: MineSim, cell: Vector2i) -> void:
	for line: FixedLine in sim.rigging.net():
		if not sim.rigging.lines.has(line) or not line.rope.crosses_cell(cell):
			continue
		note(sim, "line", "rock")
		if sim.cable != CableTable.CHAIN:
			part(sim, line, cell, MineRigging.Sign.PARTED)


## A line tears here, with all that hangs from it below. Who hangs there himself loses his cable,
## or his sheath saves both. False when it holds.
static func part(sim: MineSim, line: FixedLine, at: Vector2i, how: MineRigging.Sign) -> bool:
	var rig: MineRigging = sim.rigging
	var step: int = line.way.find(at)
	if step < 0:
		step = _step_beside(line, at)
	var keeps: bool = sim.cable == CableTable.LINE and step > RigTable.SPLICE_LEAST
	var gone: Array[FixedLine] = []
	for other: FixedLine in rig.lines:
		if other == line:
			if not keeps:
				gone.append(other)
			continue
		var over: FixedLine = other
		while over.parent != null and over.parent != line:
			over = over.parent
		if over.parent == line and (not keeps or line.way.find(over.way[0]) >= step):
			gone.append(other)
	if _hangs_there(sim, line, step, gone, keeps) and not sim.cut_cable(at):
		return false
	for other: FixedLine in gone:
		rig.loads.fall(sim, other, 0)
		RigHands.drop_weight(sim, other)
		rig.lines.erase(other)
		_lose(sim, other, other.irons.size() - other.lent)
		if not other.old:
			rig.lost_length += other.length * cost(sim, other)
	if keeps:
		_shorten(sim, line, step)
	rig.renew(sim)
	# What is left of his cable hung from a piece that is gone.
	if sim.stump != null and sim.stump.points[0].y >= 0:
		var hangs_from: Vector2i = sim.stump.points[0] / CableRope.UNIT
		if hangs_from != sim.anchor and not rig.is_rail(hangs_from):
			sim.stump = null
	sim.count("rig_parted")
	sim.emit(MineSim.Ev.RIG, at, how)
	return true


## What is left of a common line is tied off over the tear.
static func _shorten(sim: MineSim, line: FixedLine, step: int) -> void:
	var before: float = line.length
	sim.rigging.loads.fall(sim, line, step)
	RigHands.drop_weight(sim, line)
	line.way.resize(step)
	var kept: Array[Vector2i] = []
	for iron: Vector2i in line.irons:
		if line.way.has(iron) and iron != line.hitch():
			kept.append(iron)
	var torn: int = line.irons.size() - kept.size() - 1
	kept.append(line.hitch())
	line.irons = kept
	line.lent = mini(line.lent, kept.size())
	line.lay(sim.rigging.junctions(line))
	_lose(sim, line, maxi(torn, 0))
	# The iron of the hitch is gone with what hung below, a new one holds the end.
	sim.rigging.owes += iron_price(line)
	if not line.old:
		sim.rigging.lost_length += maxf(before - line.length, 0.0)
	note(sim, "line", "splice")


## Irons that went with a line: new ones wait at the winch, and are not free.
static func _lose(sim: MineSim, line: FixedLine, irons: int) -> void:
	sim.rigging.lost_irons += irons
	sim.rigging.owes += irons * iron_price(line)


static func iron_price(line: FixedLine) -> int:
	var layer: int = MineWorld.layer_of(maxi(line.hitch().y, 0))
	return RigTable.IRON_PRICE[clampi(layer, 1, 5) - 1]


static func _step_beside(line: FixedLine, at: Vector2i) -> int:
	var best: int = 0
	for step: int in line.way.size():
		var nearer: bool = (
			(line.way[step] - at).length_squared() < (line.way[best] - at).length_squared()
		)
		best = step if nearer else best
	return best


## His cable runs over the place that tears.
static func _hangs_there(
	sim: MineSim, line: FixedLine, step: int, gone: Array[FixedLine], keeps: bool
) -> bool:
	if sim.cable_cut:
		return false
	var ring: Vector2i = MineRigging.ring(sim)
	var on: FixedLine = sim.rigging.line_at(ring)
	if on == null or sim.rigging.steps_home(ring) == 0:
		return false
	if on == line:
		return not keeps or sim.rigging.step_at(ring) >= step
	return gone.has(on)


## A hunter sets its teeth into the net here. True when it was a line and not the live cable.
static func bitten(sim: MineSim, cell: Vector2i, bite: MineHunter.Bite) -> bool:
	var line: FixedLine = sim.rigging.line_at(cell)
	if line == null:
		return false
	note(sim, "line", "hunter")
	match bite:
		MineHunter.Bite.CABLE:
			part(sim, line, cell, MineRigging.Sign.PARTED)
		MineHunter.Bite.HEAT:
			line.heat = minf(line.heat + RigTable.BITE_HEAT, MineHunter.HEAT_MOST)
		MineHunter.Bite.CLAMP:
			line.clamped = RigTable.CLAMP_TICKS
	return true


## The cells of the live cable, and when it is shorter than this the net above its ring before
## them: the winch first.
static func cable_over(sim: MineSim, least: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = sim.rope.cells()
	if sim.rigging.is_empty() or cells.size() > least:
		return cells
	cells = cells.duplicate()
	var at: Vector2i = MineRigging.ring(sim)
	while cells.size() <= least and sim.rigging.up_from(at) != at:
		at = sim.rigging.up_from(at)
		cells.push_front(at)
	return cells


## The cells of the net a tone runs through once it has reached the ring: up to the winch first,
## then along every other line.
static func tone(sim: MineSim) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var rig: MineRigging = sim.rigging
	if rig.is_empty():
		return cells
	var known: Dictionary[Vector2i, bool] = {}
	var at: Vector2i = MineRigging.ring(sim)
	while rig.is_rail(at) and not known.has(at):
		known[at] = true
		cells.append(at)
		at = rig.up_from(at)
	for line: FixedLine in rig.net():
		for cell: Vector2i in line.way:
			if not known.has(cell):
				known[cell] = true
				cells.append(cell)
	if not cells.is_empty():
		note(sim, "line", "hammer")
	return cells


## A weight keeps a valve open.
static func props(sim: MineSim, valve: Vector2i) -> bool:
	var line: FixedLine = sim.rigging.line_at(valve)
	if line == null or not line.has_weight():
		return false
	note(sim, "weight", "valve")
	return true
