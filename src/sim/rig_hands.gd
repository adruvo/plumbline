class_name RigHands
extends RefCounted
## What the miner does to the net of MineRigging with the piton button: ties a line, hangs a weight
## on it, takes it back, pulls everything in. Static functions on a MineSim.

## What a press of the piton button would do right now.
enum Press { NONE, PITON, TIE, WEIGHT, UNTIE, STUCK, PULL_IN }


static func press_does(sim: MineSim) -> Press:
	var rig: MineRigging = sim.rigging
	if (sim.gear.rig <= 0 and rig.is_empty()) or sim.carries_heart:
		return Press.PITON
	if sim.at_base():
		return Press.PULL_IN if not rig.is_empty() else Press.NONE
	if sim.cable_cut:
		return Press.NONE
	var line: FixedLine = rig.line_at(sim.cell)
	if line != null and rig.rides(sim):
		if sim.cell != line.hitch():
			return Press.STUCK
		if _can_weigh(sim, line):
			return Press.WEIGHT
		return Press.UNTIE if not rig.is_held(line) else Press.STUCK
	var last: int = sim.rope.points.size() - 1
	if sim.rope.kinds[last] == CableRope.PITON and sim.rope.points[last] == sim.rope.end:
		var room: bool = rig.net().size() < RigTable.MOST_LINES
		room = room and sim.gear.rig > 0
		return Press.TIE if room and sim.rope.length() >= RigTable.LEAST else Press.STUCK
	return Press.PITON


## The piton button. True when it was about the net.
static func press(sim: MineSim) -> bool:
	var rig: MineRigging = sim.rigging
	match press_does(sim):
		Press.TIE:
			tie(sim)
		Press.WEIGHT:
			_hang_weight(sim, rig.line_at(sim.cell))
		Press.UNTIE:
			untie(sim, rig.line_at(sim.cell))
		Press.STUCK:
			sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.REFUSED)
		Press.PULL_IN:
			if sim.ticks - rig.asked_at <= RigTable.TWICE_TICKS:
				rig.asked_at = -1000
				pull_in(sim)
			else:
				rig.asked_at = sim.ticks
				sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.ASKED)
		_:
			return false
	return true


## Ties the live cable off at the piton he stands on. The line keeps its heat and its wear.
static func tie(sim: MineSim) -> FixedLine:
	var rig: MineRigging = sim.rigging
	HunterPack.shake_off(sim)
	var line: FixedLine = FixedLine.new(sim.world, sim.anchor)
	line.parent = rig.line_at(MineRigging.ring(sim))
	line.rope = sim.rope
	line.rope.take_piton_at_end()
	for at: int in line.rope.points.size():
		if line.rope.kinds[at] == CableRope.PITON:
			line.irons.append(line.rope.points[at] / CableRope.UNIT)
	line.irons.append(sim.cell)
	line.measure()
	if line.way.is_empty():
		# The cable squeezes through a gap no ring fits through.
		line.rope.place_piton()
		sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.REFUSED)
		return null
	line.heat = sim.heat
	line.wear = sim.fray
	sim.heat = 0.0
	sim.fray = 0.0
	rig.lines.append(line)
	put_new_rope(sim)
	if line.parent != null:
		rig.lay(sim, line.parent)
	rig.renew(sim)
	sim.count("rig_tied")
	if line.held > 0:
		RigRules.note(sim, "line", "magnets")
	sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.TIED)
	RigLodes.touch(sim)
	return line


static func put_new_rope(sim: MineSim) -> void:
	sim.rope = CableRope.new(sim.world, sim.cell)
	sim.grip = 0.0
	sim.strand.uproot(sim)


## Takes the hitch out: the line is his live cable again, with what it went through.
static func untie(sim: MineSim, line: FixedLine) -> void:
	var rig: MineRigging = sim.rigging
	_take_weight(sim, line)
	rig.loads.leave(sim, line)
	rig.lines.erase(line)
	sim.rope = line.rope
	sim.heat = maxf(sim.heat, line.heat)
	sim.fray = maxf(sim.fray, line.wear)
	if line.old:
		# The old irons stay in the rock, nobody counts on them.
		for at: int in range(sim.rope.points.size() - 1, 0, -1):
			if sim.rope.kinds[at] == CableRope.PITON:
				sim.rope.tear_piton()
	sim.pitons_left += 1 - line.lent
	if line.parent != null:
		rig.lay(sim, line.parent)
	rig.renew(sim)
	sim.count("rig_untied")
	sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.UNTIED)


## At the winch: everything that is tied off below it is wound up, and paid what hung on it.
static func pull_in(sim: MineSim) -> void:
	var rig: MineRigging = sim.rigging
	rig.loads.come_home(sim, true)
	for line: FixedLine in rig.net():
		if line.has_weight():
			MineItems.pay(sim, line.weight, sim.anchor)
		rig.lines.erase(line)
	sim.restock_irons()
	rig.renew(sim)
	sim.count("rig_pulled")
	sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.PULLED_IN)


## He is back from a trip: a line that nothing ran on for a while comes in by itself, so that what
## he has forgotten does not bind his cable for ever.
static func wind_in(sim: MineSim) -> void:
	var rig: MineRigging = sim.rigging
	var gone: int = 0
	for line: FixedLine in rig.net():
		line.idle += 1
		if line.idle < RigTable.IDLE_TRIPS or rig.loads.is_on(line):
			continue
		if line.has_weight():
			MineItems.pay(sim, line.weight, sim.anchor)
		rig.lines.erase(line)
		gone += 1
	if gone == 0:
		return
	sim.restock_irons()
	rig.renew(sim)
	sim.count("rig_wound", gone)
	sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.WOUND)


## The heart is too heavy for a ring: the way to the winch becomes one live cable again.
static func gather(sim: MineSim) -> void:
	var rig: MineRigging = sim.rigging
	if rig.is_empty():
		return
	var path: Array[Vector2i] = []
	var pins: Array[Vector2i] = []
	var at: Vector2i = MineRigging.ring(sim)
	while rig.is_rail(at):
		path.push_front(at)
		if rig.line_at(at).irons.has(at) and rig.line_at(at).lent == 0:
			pins.append(at)
		if rig.up_from(at) == at:
			break
		at = rig.up_from(at)
	for cell: Vector2i in FixedLine.route(sim.rope):
		if path.is_empty() or path[-1] != cell:
			path.append(cell)
	for point: int in sim.rope.points.size():
		if sim.rope.kinds[point] == CableRope.PITON:
			pins.append(sim.rope.points[point] / CableRope.UNIT)
	for line: FixedLine in rig.net():
		sim.heat = maxf(sim.heat, line.heat)
		sim.fray = maxf(sim.fray, line.wear)
		drop_weight(sim, line)
		rig.lines.erase(line)
	rig.loads.come_home(sim, true)
	sim.rope = CableRope.new(sim.world, sim.anchor)
	for cell: Vector2i in path:
		sim.rope.move_end(cell)
		if pins.has(cell) and cell != sim.cell:
			sim.rope.place_piton()
	rig.renew(sim)
	sim.pitons_left = maxi(sim.gear.pitons - sim.rope.piton_count() - rig.lost_irons, 0)
	sim.count("rig_heart")


static func _can_weigh(sim: MineSim, line: FixedLine) -> bool:
	if sim.gear.rig < RigTable.WEIGHT or line.has_weight() or sim.cable == CableTable.GLASS:
		return false
	return sim.cargo_count() >= RigTable.WEIGHT_PIECES


## The cheapest pieces of the bag go onto the hitch.
static func _hang_weight(sim: MineSim, line: FixedLine) -> void:
	var rig: MineRigging = sim.rigging
	line.weight.resize(Tiles.ORE_COUNT)
	var left: int = RigTable.WEIGHT_PIECES
	for ore: int in Tiles.ORE_COUNT:
		var amount: int = mini(sim.cargo[ore], left)
		sim.cargo[ore] -= amount
		line.weight[ore] += amount
		left -= amount
	rig.renew(sim)
	sim.count("rig_weights")
	sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.WEIGHTED)


static func _take_weight(sim: MineSim, line: FixedLine) -> void:
	drop_weight(sim, line)
	MineItems.collect_drops(sim)


static func drop_weight(sim: MineSim, line: FixedLine) -> void:
	for ore: int in line.weight.size():
		MineItems.add_drop(sim, line.hitch(), ore, line.weight[ore])
	line.weight.clear()


## The keeper takes what new irons cost out of a sale, never more than half of it.
static func after_the_bill(sim: MineSim, value: int) -> int:
	var part: int = mini(sim.rigging.owes, value / 2)
	if part <= 0:
		return value
	sim.rigging.owes -= part
	sim.count("rig_bill", part)
	sim.emit(MineSim.Ev.RIG, sim.anchor, MineRigging.Sign.PAID)
	return value - part
