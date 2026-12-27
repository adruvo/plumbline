class_name MineRigging
extends RefCounted
## The net of fixed lines the miner builds from his own cable, see docs/rigging.md. MineSim.rope
## is only the live part of the cable: it begins at the ring, which sits at the winch or on a cell
## of a line. Wherever the miner touches a line the ring is with him. MineSim.rigging holds the
## state, RigRules what the mine does to the lines, RigLoads what climbs them.

## Value of the event RIG.
enum Sign {
	TIED,
	UNTIED,
	CLIPPED,
	WEIGHTED,
	HOISTED,
	PULLED_IN,
	ASKED,
	REFUSED,
	JOINED,
	WARN,
	BURNT,
	PARTED,
	SAWED,
	WOUND,
	TOO_HEAVY,
	LUMP_UP,
	LUMP_FELL,
	LUMP_HOME,
	HUNTED,
	PAID,
	LUMP_HAND
}

## Lines of every winch, each after the one it hangs from.
var lines: Array[FixedLine] = []
var loads: RigLoads = RigLoads.new()
var lodes: RigLodes = RigLodes.new()
## The lodes and the old line of the next trip are not laid out yet, see TripDealer.
var behind: bool = false
## The line of an earlier miner that waits for somebody, null for none.
var old: FixedLine = null
## Pieces he has found by now, see RigTable, and trips on which he went past the old line.
var found: int = 0
## No piece of it is to be found in this mine.
var closed: bool = false
var waited: int = 0
## Cable and irons that went with torn lines, until he stands at a winch.
var lost_length: float = 0.0
var lost_irons: int = 0
## Coins he owes the keeper for new irons: they come off what he sells.
var owes: int = 0
## The player holds a direction on: a slide follows the line round its corners.
var follows: bool = false
## Counts every change of the net, for the picture.
var changes: int = 0
## When he last pressed the piton button at a winch, see RigHands.
var asked_at: int = -1000

## Cells of the lines of this winch, by tile index: the number of the line and the step on it.
var _rail: Dictionary[int, Vector2i] = {}
## The cells the net keeps open, see MineLiving.
var _open: Dictionary[int, bool] = {}
## The winch he works from, as of the last renew().
var _winch: Vector2i = Vector2i(-1, -1)
var _length: float = 0.0
var _grip: float = 0.0
var _sliding: bool = false


static func key(cell: Vector2i) -> int:
	return MineWorld.index(cell.x, cell.y)


func is_empty() -> bool:
	return _rail.is_empty()


func is_rail(cell: Vector2i) -> bool:
	return _rail.has(key(cell))


## The line that runs through a cell, null for none.
func line_at(cell: Vector2i) -> FixedLine:
	return lines[_rail[key(cell)].x] if _rail.has(key(cell)) else null


func step_at(cell: Vector2i) -> int:
	return _rail[key(cell)].y if _rail.has(key(cell)) else -1


## The place on the drum of everything that is tied off below this winch.
func tied() -> float:
	return _length + _grip + lost_length


## Irons that are not in the bag because a line holds them.
func irons_out() -> int:
	var count: int = lost_irons
	for line: FixedLine in lines:
		if line.root == _winch:
			count += line.irons.size() - line.lent
	return count


## The lines of the winch he works from.
func net() -> Array[FixedLine]:
	return lines.filter(func(line: FixedLine) -> bool: return line.root == _winch)


## The cell of the ring, the start of the live cable.
static func ring(sim: MineSim) -> Vector2i:
	return sim.rope.points[0] / CableRope.UNIT if sim.rope.points[0].y >= 0 else sim.anchor


## He hangs on a line with no live cable out.
func rides(sim: MineSim) -> bool:
	if _rail.is_empty() or sim.cable_cut or sim.carries_heart:
		return false
	return sim.rope.points.size() == 1 and sim.rope.points[0] == sim.rope.end and is_rail(sim.cell)


## Steps along the net from a cell of it to the winch.
func steps_home(cell: Vector2i) -> int:
	if not is_rail(cell):
		return 0
	var steps: int = step_at(cell)
	var line: FixedLine = line_at(cell)
	while line.parent != null:
		steps += line.parent.way.find(line.way[0])
		line = line.parent
	return steps


## Ticks the winch needs from the ring to the end of the net.
func ticks_home(sim: MineSim) -> float:
	if _rail.is_empty():
		return 0.0
	return float(steps_home(ring(sim)) * sim.gear.reel_ticks(0)) * (1.0 + MineCable.LOAD_SLOW)


## Bends of the lines between the ring and the winch: he does not feel them, a bet does.
func bends_over(sim: MineSim) -> int:
	var line: FixedLine = line_at(ring(sim))
	var step: int = step_at(ring(sim))
	var count: int = 0
	while line != null:
		for bend: int in line.bends:
			count += 1 if bend <= step else 0
		step = line.parent.way.find(line.way[0]) if line.parent != null else 0
		line = line.parent
	return count


## The next cell towards the winch, the same cell when there is none.
func up_from(cell: Vector2i) -> Vector2i:
	var line: FixedLine = line_at(cell)
	return line.way[step_at(cell) - 1] if line != null and step_at(cell) > 0 else cell


## Called once a tick, before the miner acts.
func update(sim: MineSim) -> void:
	if lines.is_empty() and old == null:
		return
	RigRules.update(sim)
	loads.update(sim)


## He goes along the net: the ring goes with him, no cable runs out.
func carries(sim: MineSim, target: Vector2i) -> bool:
	return is_rail(target) and rides(sim)


## Share of its time a step along the net takes: down it he slides, unless it burns his hands.
func pace(target: Vector2i, from: Vector2i) -> float:
	var slides: bool = steps_home(target) > steps_home(from) and not line_at(target).is_hot()
	return RigTable.SLIDE if slides else 1.0


## Which way a held direction leads on a line he slides down: round its corners.
func lead(sim: MineSim, move: Vector2i) -> Vector2i:
	if not follows or not rides(sim):
		_sliding = false
		return move
	var line: FixedLine = line_at(sim.cell)
	var step: int = step_at(sim.cell)
	# Down the old line he is led in any case: whoever has never seen one would dig past its bends.
	var led: bool = _sliding or (line.old and move == Vector2i.DOWN)
	if led and step + 1 < line.way.size():
		var straight: Vector2i = sim.cell + move
		if line_at(straight) == line and step_at(straight) == step + 1:
			return move
		return line.way[step + 1] - sim.cell
	return move


func let_go() -> void:
	_sliding = false


## He has come to a cell: the ring is with him wherever a line runs, and a lump there hangs itself
## onto it.
func arrive(sim: MineSim) -> void:
	_clip(sim)
	RigLodes.touch(sim)


func _clip(sim: MineSim) -> void:
	if old != null and not sim.cable_cut and old.way.has(sim.cell):
		RigFinds.join(sim)
	if _rail.is_empty() or sim.carries_heart or not is_rail(sim.cell):
		return
	var here: Vector2i = CableRope.center(sim.cell)
	if sim.cable_cut:
		sim.cable_cut = false
		sim.stump = null
		sim.count("rig_rescues")
		sim.emit(MineSim.Ev.CABLE_BACK, sim.cell)
	elif sim.rope.points.size() == 1 and sim.rope.points[0] == here:
		_free_kinks(sim)
		return
	else:
		sim.pitons_left = mini(sim.pitons_left + sim.rope.piton_count(), sim.gear.pitons)
		if sim.rope.points[0] != here and not sim.at_base():
			sim.emit(MineSim.Ev.RIG, sim.cell, Sign.CLIPPED)
	_put_ring(sim)
	_free_kinks(sim)


## Another line hangs from it.
func is_held(line: FixedLine) -> bool:
	return lines.any(func(other: FixedLine) -> bool: return other.parent == line)


func _put_ring(sim: MineSim) -> void:
	HunterPack.shake_off(sim)
	sim.rope.reset(sim.cell)
	sim.grip = 0.0
	sim.strand.uproot(sim)


## He goes one cell along the net by his own feet.
func glide(sim: MineSim, target: Vector2i) -> void:
	_sliding = steps_home(target) > steps_home(sim.cell)
	line_at(target).use()
	sim.count("rig_steps")


## The winch pulls the ring up one cell, past every bend. False when something is in the way.
func ride_up(sim: MineSim) -> bool:
	_sliding = false
	var target: Vector2i = up_from(sim.cell)
	if target == sim.cell or sim.rock_at(target) or MineLiving.blocks(sim, target):
		return false
	var line: FixedLine = line_at(sim.cell)
	var step: int = step_at(sim.cell)
	if line.clamped > 0:
		return false
	line.use()
	var ticks: float = float(MineCable.reel_ticks(sim))
	if line.has_weight():
		ticks = float(sim.gear.reel_ticks(0)) / RigTable.WEIGHT_UP
	if sim.gear.stretch > 0.0:
		ticks /= RigTable.SPRING_UP
	sim.count("rig_steps")
	# The ring goes with him: he does not clip on anew at every cell.
	sim.rope.reset(target)
	sim.pull_to(target, maxi(ceili(ticks), 2) + HuntWarden.tear(sim, target))
	RigRules.pass_over(sim, line, step, step - 1)
	return true


## A whole cable again, and new irons for the torn ones.
func at_winch() -> void:
	lost_length = 0.0
	lost_irons = 0
	_sliding = false


## Rock was dug or fell: every line pulls straight where it can, and tears where it is shut in.
func settle(sim: MineSim) -> void:
	if lines.is_empty():
		return
	var moved: bool = false
	for line: FixedLine in net():
		if line.bends.is_empty() and not line.kinked:
			continue
		var held: bool = _holds_ring(sim, line)
		if line.kinked != held and (line.kinked or _is_loose(line)):
			line.kinked = held
			lay(sim, line)
			moved = true
		elif not held or line.kinked:
			moved = line.relax() or moved
	if moved:
		renew(sim)


## The ring has left a line that waited for it.
func _free_kinks(sim: MineSim) -> void:
	var moved: bool = false
	for line: FixedLine in lines:
		if line.kinked:
			line.kinked = _holds_ring(sim, line)
			lay(sim, line)
			moved = true
	if moved:
		renew(sim)


func _is_loose(line: FixedLine) -> bool:
	var copy: CableRope = line.rope.duplicate_rope()
	copy.relax()
	return copy.points != line.rope.points


func _holds_ring(sim: MineSim, line: FixedLine) -> bool:
	if sim.cable_cut:
		return false
	var at: Vector2i = ring(sim)
	return line_at(at) == line and at != line.hitch() and at != line.way[0]


## Cells of a line from which others hang.
func junctions(line: FixedLine) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for other: FixedLine in lines:
		if other.parent == line:
			cells.append(other.way[0])
	return cells


## The lines that hang from it and the ring hold it where they are.
func lay(sim: MineSim, line: FixedLine) -> void:
	var pins: Array[Vector2i] = junctions(line)
	if line.kinked:
		pins.append(ring(sim))
	line.lay(pins)


## Works out anew which cells the net runs through and what it costs.
func renew(sim: MineSim) -> void:
	changes += 1
	_winch = sim.anchor
	_rail.clear()
	_open.clear()
	for number: int in lines.size():
		var line: FixedLine = lines[number]
		if line.root != sim.anchor:
			continue
		for step: int in line.way.size():
			var at: int = key(line.way[step])
			if not _rail.has(at):
				_rail[at] = Vector2i(number, step)
			MineLiving.hold(_open, line.way[step], 1)
		MineLiving.hold(_open, line.hitch(), MineLiving.PITON_HOLD)
	recount(sim)


func recount(sim: MineSim) -> void:
	_length = 0.0
	_grip = 0.0
	for line: FixedLine in lines:
		if line.root != sim.anchor:
			continue
		line.held = 0
		for cell: Vector2i in line.way:
			line.held += 1 if sim.world.beside(cell.x, cell.y, Tiles.MAGNET) else 0
		if not line.old:
			_length += line.length * RigRules.cost(sim, line)
		if not line.has_weight():
			_grip += float(line.held) * sim.gear.grip


## The cells the net keeps open in rock that grows back.
func open_cells() -> Dictionary[int, bool]:
	return _open


func save() -> Dictionary:
	var rows: Array = []
	for line: FixedLine in lines:
		rows.append(line.save(lines.find(line.parent)))
	return {
		"lines": rows,
		"old": old.save(-1) if old != null else {},
		"lost": [lost_length, lost_irons, owes],
		"loads": loads.save(lines),
		"lodes": lodes.save(),
		"found": found,
		"waited": waited,
		"behind": behind,
	}


func restore(sim: MineSim, data: Dictionary) -> void:
	behind = data.get("behind", false) == true
	lines.clear()
	var rows: Variant = data.get("lines", [])
	if rows is Array:
		var list: Array = rows
		for raw: Variant in list:
			var line: FixedLine = FixedLine.new(sim.world, sim.anchor)
			var row: Dictionary = Loose.dict(raw)
			var above: int = Loose.whole(row.get("parent", -1))
			if not line.restore(row) or above >= lines.size():
				# One broken line takes the net with it, not the mine.
				lines.clear()
				break
			line.parent = lines[above] if above >= 0 else null
			lines.append(line)
	for line: FixedLine in lines:
		lay(sim, line)
	old = FixedLine.new(sim.world, sim.anchor)
	if old.restore(Loose.dict(data.get("old", {}))):
		old.lay([])
	else:
		old = null
	var lost: Variant = data.get("lost", [])
	if lost is Array:
		var pair: Array = lost
		if pair.size() == 3:
			owes = maxi(Loose.whole(pair[2]), 0)
			lost_length = maxf(Loose.number(pair[0]), 0.0)
			lost_irons = maxi(Loose.whole(pair[1]), 0)
	found = clampi(Loose.whole(data.get("found", 0)), 0, RigTable.LAST)
	waited = maxi(Loose.whole(data.get("waited", 0)), 0)
	loads.restore(data.get("loads", []), lines)
	lodes.restore(Loose.dict(data.get("lodes", {})))
	renew(sim)
	if not sim.cable_cut and ring(sim) != sim.anchor and not is_rail(ring(sim)):
		# The net was broken, and with it what his cable hung from.
		sim.cable_cut = true
		sim.rope.reset(sim.anchor)
