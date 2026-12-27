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
	## A lump, see RigLodes: slow, and it stays on the line whether he is at the winch or not.
	var heavy: bool = false
	## What a marked lump pays when it is up, 0 for every other, see RigJobs.
	var prize: int = 0
	## Ticks it has hung still at a bend.
	var held: int = 0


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


## A lump hangs itself onto a line at this step.
func hang(line: FixedLine, step: int, ores: PackedInt32Array, prize: int = 0) -> void:
	var bag: Load = Load.new()
	bag.ores = ores
	bag.line = line
	bag.step = float(step)
	bag.heavy = true
	bag.prize = prize
	line.use()
	all.append(bag)


## Something hangs on this line.
func is_on(line: FixedLine) -> bool:
	return all.any(func(bag: Load) -> bool: return bag.line == line)


## Why the hoist does not take his bag now, "" when it does.
static func refusal(sim: MineSim) -> String:
	if sim.gear.rig < RigTable.HOIST or sim.cable == CableTable.GLASS:
		return "GAME_HOIST_NONE"
	if not sim.rigging.rides(sim) or sim.at_base():
		return "GAME_HOIST_LINE"
	if sim.rigging.line_at(sim.cell).is_hot():
		return "GAME_HOIST_HOT"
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
	RigJobs.hoisted(sim)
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
		speed = LodeTable.SPEED if bag.heavy else speed
		speed *= RigTable.WEIGHT_UP if bag.line.has_weight() else 1.0
		var before: int = ceili(bag.step)
		bag.step -= sim.gear.reel_speed * speed / float(Loadout.TICKS_PER_SECOND)
		if RigJobs.is_held(sim, bag, before, ceili(bag.step)):
			continue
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
	if bag.heavy:
		sim.rigging.lodes.delivered(bag.ores)
		sim.count("rig_lumps_home")
		sim.emit(MineSim.Ev.RIG, sim.anchor, MineRigging.Sign.LUMP_HOME)
		if bag.prize == HeartTable.HALF:
			HeartBroken.half_home(sim)
		elif bag.prize > 0:
			RigJobs.lump_home(sim, bag.prize)
		return
	sim.emit(MineSim.Ev.RUNNER, sim.anchor, MineRunner.Sign.HOME)


## A lump so near the winch that no line can be tied to it: he rolls it there himself.
func roll(sim: MineSim, ores: PackedInt32Array, prize: int) -> void:
	var bag: Load = Load.new()
	bag.heavy = true
	bag.ores = ores
	bag.prize = prize
	_pay(sim, bag)


## The bags are taken off the lines of this winch: the miner is there himself. A lump goes on
## climbing, unless the lines themselves come in.
func come_home(sim: MineSim, lumps_too: bool = false) -> void:
	for bag: Load in all.duplicate():
		if bag.line.root == sim.anchor and (lumps_too or not bag.heavy):
			all.erase(bag)
			if bag.prize > 0 and bag.step > 0.0 and cell_of(bag).y >= 0:
				# Nobody pulls the marked one up by winding the line in.
				sim.rigging.lodes.put(cell_of(bag), bag.ores, 0, bag.prize)
				continue
			_pay(sim, bag)


## The line becomes his live cable again: what climbs it hangs on that now.
func leave(sim: MineSim, line: FixedLine) -> void:
	for bag: Load in all.duplicate():
		if bag.line != line:
			continue
		all.erase(bag)
		if bag.heavy:
			sim.rigging.lodes.put(cell_of(bag), bag.ores, 0, bag.prize)
		else:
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
		if bag.heavy:
			# It lies where the line let go of it and waits for another one.
			sim.rigging.lodes.put(cell, bag.ores, 0, bag.prize)
			sim.emit(MineSim.Ev.RIG, cell, MineRigging.Sign.LUMP_FELL)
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
					"heavy": bag.heavy,
					"prize": bag.prize,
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
		bag.heavy = row.get("heavy", false) == true
		bag.prize = maxi(Loose.whole(row.get("prize", 0)), 0)
		bag.ores = pieces(row.get("ores", []))
		all.append(bag)


## Pieces of every ore out of a save.
static func pieces(raw: Variant) -> PackedInt32Array:
	var ores: PackedInt32Array = PackedInt32Array()
	ores.resize(Tiles.ORE_COUNT)
	if raw is Array:
		var list: Array = raw
		for ore: int in mini(list.size(), Tiles.ORE_COUNT):
			ores[ore] = maxi(Loose.whole(list[ore]), 0)
	return ores
