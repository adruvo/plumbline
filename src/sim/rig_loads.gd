class_name RigLoads
extends RefCounted
## Bags that climb the fixed lines by themselves: the ones a runner brought to the ring, and the
## one that hangs on the hoist. One per MineRigging.


class Load:
	extends RefCounted
	var ores: PackedInt32Array = PackedInt32Array()
	var line: FixedLine
	## Steps of the way it still has to climb on this line.
	var step: float = 0.0
	## Hung there by the miner, not by a runner.
	var hoisted: bool = false


var all: Array[Load] = []


## The bag of a runner has come to the ring: from here on it climbs the line. False when the ring
## sits at the winch.
func take(sim: MineSim, ores: PackedInt32Array, hoisted: bool = false) -> bool:
	var ring: Vector2i = MineRigging.ring(sim)
	var line: FixedLine = sim.rigging.line_at(ring)
	if line == null or sim.cable_cut or sim.rigging.step_at(ring) <= 0:
		return false
	var bag: Load = Load.new()
	bag.ores = ores
	bag.line = line
	bag.step = float(sim.rigging.step_at(ring))
	bag.hoisted = hoisted
	line.use()
	all.append(bag)
	if not hoisted:
		RigRules.note(sim, "line", "runner")
	return true


## Why the hoist does not take his bag now, "" when it does.
static func refusal(sim: MineSim) -> String:
	if sim.gear.rig < RigTable.HOIST or sim.cable == CableTable.GLASS:
		return "GAME_HOIST_NONE"
	if not sim.rigging.rides(sim) or sim.at_base():
		return "GAME_HOIST_LINE"
	if sim.rigging.steps_home(sim.cell) < int(MineRunner.LEAST):
		return "GAME_RUNNER_NEAR"
	for bag: Load in sim.rigging.loads.all:
		if bag.hoisted:
			return "GAME_HOIST_BUSY"
	return "GAME_RUNNER_EMPTY" if sim.cargo_count() == 0 else ""


## The send button on a line: the bag goes up on the hoist. False leaves it to the runner.
func hoist(sim: MineSim) -> bool:
	if not refusal(sim).is_empty() or not take(sim, sim.cargo.duplicate(), true):
		return false
	sim.cargo.fill(0)
	sim.count("rig_hoists")
	RigRules.note(sim, "hoist", "layer%d" % MineWorld.layer_of(maxi(sim.cell.y, 0)))
	sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.HOISTED)
	return true


func update(sim: MineSim) -> void:
	for at: int in range(all.size() - 1, -1, -1):
		if at >= all.size():
			continue
		var bag: Load = all[at]
		if bag.line.root != sim.anchor or bag.line.clamped > 0:
			continue
		var speed: float = RigTable.HOIST_SPEED if bag.hoisted else RigTable.RUNNER_SPEED
		speed *= RigTable.WEIGHT_UP if bag.line.has_weight() else 1.0
		var before: int = ceili(bag.step)
		bag.step -= sim.gear.reel_speed * speed / float(Loadout.TICKS_PER_SECOND)
		if ceili(bag.step) < before:
			RigRules.pass_over(sim, bag.line, before, ceili(bag.step))
		if bag.step > 0.0 or not all.has(bag):
			continue
		if bag.line.parent != null:
			bag.step = float(bag.line.parent.way.find(bag.line.way[0]))
			bag.line = bag.line.parent
		if bag.step <= 0.0:
			all.erase(bag)
			_pay(sim, bag)


func _pay(sim: MineSim, bag: Load) -> void:
	MineItems.pay(sim, bag.ores, sim.anchor)
	sim.emit(MineSim.Ev.RUNNER, sim.anchor, MineRunner.Sign.HOME)


## All of it is taken off the lines of this winch: the miner is there himself.
func come_home(sim: MineSim) -> void:
	for bag: Load in all.duplicate():
		if bag.line.root == sim.anchor:
			all.erase(bag)
			_pay(sim, bag)


## The line becomes his live cable again: what climbs it hangs on that now.
func leave(sim: MineSim, line: FixedLine) -> void:
	for bag: Load in all.duplicate():
		if bag.line == line:
			all.erase(bag)
			sim.runner.loads.append(bag.ores)
			sim.runner.places.append(maxf(bag.step, 0.1))


## The line has torn over this step: what hung below it lies in the mine.
func fall(sim: MineSim, line: FixedLine, step: int) -> void:
	for bag: Load in all.duplicate():
		if bag.line != line or ceili(bag.step) < step:
			continue
		all.erase(bag)
		var cell: Vector2i = cell_of(bag)
		if cell.y < 0:
			_pay(sim, bag)
			continue
		for ore: int in Tiles.ORE_COUNT:
			MineItems.add_drop(sim, cell, ore, bag.ores[ore])
		sim.emit(MineSim.Ev.RUNNER, cell, MineRunner.Sign.LOST)


static func cell_of(bag: Load) -> Vector2i:
	return bag.line.way[clampi(ceili(bag.step), 0, bag.line.way.size() - 1)]


## Where it hangs between two cells, in tile units, for the view.
static func place(bag: Load) -> Vector2:
	var low: int = clampi(floori(bag.step), 0, bag.line.way.size() - 1)
	var high: int = mini(low + 1, bag.line.way.size() - 1)
	var share: float = clampf(bag.step - float(low), 0.0, 1.0)
	return Vector2(bag.line.way[low]).lerp(Vector2(bag.line.way[high]), share) + Vector2(0.5, 0.5)


func save(lines: Array[FixedLine]) -> Array:
	var rows: Array = []
	for bag: Load in all:
		(
			rows
			. append(
				{
					"ores": Array(bag.ores),
					"line": lines.find(bag.line),
					"step": bag.step,
					"hoisted": bag.hoisted,
				}
			)
		)
	return rows


func restore(raw: Variant, lines: Array[FixedLine]) -> void:
	all.clear()
	if not raw is Array:
		return
	var rows: Array = raw
	for entry: Variant in rows:
		var row: Dictionary = Loose.dict(entry)
		var number: int = Loose.whole(row.get("line", -1))
		if number < 0 or number >= lines.size():
			continue
		var bag: Load = Load.new()
		bag.line = lines[number]
		bag.step = clampf(Loose.number(row.get("step", 0.0)), 0.0, float(bag.line.way.size() - 1))
		bag.hoisted = row.get("hoisted", false) == true
		bag.ores.resize(Tiles.ORE_COUNT)
		var pieces: Variant = row.get("ores", [])
		if pieces is Array:
			var list: Array = pieces
			for ore: int in mini(list.size(), Tiles.ORE_COUNT):
				bag.ores[ore] = maxi(Loose.whole(list[ore]), 0)
		all.append(bag)
