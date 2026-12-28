class_name PatentCraft
extends RefCounted
## How MineBot chooses between the two patents of a hall, and what it does with the ones it has. It
## looks at the cable, the kit, the rock and its relics, as somebody would who has read both plates.
## Static functions.

## Bends at which a miner with more pitons than he can count sets one.
const RIVET_BENDS: int = 2
## Pieces of ore round a piton that make it worth a place on the Fuse line, and all of them together
## that are worth a stick.
const FUSE_ORE: int = 2
const FUSE_WORTH: int = 3
const NEAR: int = 1
## How much earlier he turns round for heat when he breathes through the cable.
const BREATHER_HEAT: float = 0.75


## The step towards the patent he wants, zero when there is none to fetch here.
static func way(bot: MineBot, sim: MineSim) -> Vector2i:
	var hall: int = PatentRules.hall_at(sim.cell)
	if hall < 0 or sim.cable_cut or not PatentRules.can_take(sim, hall):
		return Vector2i.ZERO
	if PatentRules.taken(sim, hall) >= 0:
		return Vector2i.ZERO
	var side: int = side_of(bot, sim, hall)
	var gap: int = PatentRules.place(hall, side).x - sim.cell.x
	return Vector2i(signi(gap), 0)


## He is on his way to it: that comes before everything else in a hall.
static func goes(bot: MineBot, sim: MineSim) -> bool:
	var step: Vector2i = way(bot, sim)
	if step == Vector2i.ZERO:
		return false
	bot.move = step
	bot.reel = false
	return true


## Which of the two on the cards of a chest or of the lift.
static func choice(bot: MineBot, sim: MineSim) -> int:
	if TwistTable.is_valid(sim.offer[0]):
		return 0
	if not PatentTable.is_valid(sim.offer[0]):
		return RelicTaste.pick(sim)
	return side_of(bot, sim, PatentTable.hall_of(sim.offer[0]))


static func side_of(bot: MineBot, sim: MineSim, hall: int) -> int:
	if bot.patents.size() > hall:
		return bot.patents[hall]
	return 1 if lean(sim, hall) > 0.0 else 0


## Below 0 for the left one, above for the right one.
static func lean(sim: MineSim, hall: int) -> float:
	match hall:
		0:
			return _lean_ember(sim)
		1:
			return _lean_iron(sim)
	return _lean_living(sim)


static func _has(sim: MineSim, relics: Array[int]) -> float:
	var count: int = 0
	for relic: int in relics:
		count += 1 if sim.relics.has(relic) else 0
	return float(count)


static func _is(sim: MineSim, natures: Array[int]) -> float:
	return 1.0 if natures.has(sim.world.nature) else 0.0


## Long drum or Twin hook.
static func _lean_ember(sim: MineSim) -> float:
	var kit: float = (sim.gear.cable_length - 62.0) / 20.0
	# What a bag of ten costs him, against what the bends of a double bag do.
	kit += 0.6 if sim.gear.bag_size > 15 else -0.6
	kit += (0.15 - sim.gear.corner_friction) * 8.0
	var rock: float = _is(sim, [NatureTable.HOLLOW]) - _is(sim, [NatureTable.FAULTED])
	var found: float = _has(sim, [RelicTable.BALLAST, RelicTable.HOOK, RelicTable.PULLEY])
	# Reach opens rows, a bag only shortens the count of trips: it has to earn its place.
	kit -= 0.6
	return kit + rock + found - _has(sim, [RelicTable.TROLLEY, RelicTable.COIL, RelicTable.AIRHOSE])


## Rivet gun or Plumb drill.
static func _lean_iron(sim: MineSim) -> float:
	var kit: float = 0.8 if sim.gear.drill_power < 7 else 0.1
	kit -= 1.0 if sim.gear.brittle > 0 or sim.cable == CableTable.ROOT else 0.0
	kit += 0.6 if sim.cable == CableTable.SPRING or sim.cable == CableTable.CHAIN else 0.0
	var rock: float = _is(sim, [NatureTable.HOLLOW, NatureTable.DROWNED])
	rock -= _is(sim, [NatureTable.FAULTED, NatureTable.BURNING])
	var pins: float = _has(sim, [RelicTable.PULLEY, RelicTable.AIRPIN, RelicTable.SHEARPIN])
	pins += _has(sim, [RelicTable.WORM, RelicTable.BEADS, RelicTable.KNIFE, PatentTable.TWINHOOK])
	return kit + rock + _has(sim, [RelicTable.PLUMB, RelicTable.SHOE]) - pins * 0.5


## Breather line or Fuse line.
static func _lean_living(sim: MineSim) -> float:
	var air: float = float(sim.gear.air_ticks) / float(Loadout.TICKS_PER_SECOND)
	var kit: float = (air - 180.0) / 40.0
	kit += 1.0 if sim.gear.fray > 0.0 or sim.cable == CableTable.GLASS else 0.0
	kit += _is(sim, [NatureTable.BURNING, NatureTable.IRON])
	kit += _has(sim, [PatentTable.RIVETGUN, RelicTable.CHARGE, RelicTable.BELL, RelicTable.AIRPIN])
	return kit - _has(sim, [RelicTable.SHEARPIN, RelicTable.WORM, PatentTable.PLUMBDRILL])


## A piton that one of his patents makes worth setting.
static func wants_a_piton(sim: MineSim) -> bool:
	if sim.pitons_left <= 0:
		return false
	if sim.gear.has_relic(PatentTable.FUSELINE) and sim.dynamite_left > 0:
		if BotCraft.ore_around(sim, NEAR) >= FUSE_ORE and not _pinned_near(sim):
			return true
	return sim.gear.has_relic(PatentTable.RIVETGUN) and sim.rope.corner_count() >= RIVET_BENDS


static func _pinned_near(sim: MineSim) -> bool:
	for cell: Vector2i in PerkRules.charges(sim):
		var gap: Vector2i = (cell - sim.cell).abs()
		if cell != sim.cell and maxi(gap.x, gap.y) <= NEAR + 1:
			return true
	return false


## Enough ore round the pitons, and he is out of the way himself.
static func wants_a_blast(sim: MineSim) -> bool:
	if sim.rope.piton_count() == 0 or sim.cargo_count() >= sim.gear.bag_size:
		return false
	var ore: int = 0
	for center: Vector2i in PerkRules.charges(sim):
		for cell: Vector2i in MineHazards.blast_cells(sim, center):
			if cell == sim.cell:
				return false
			ore += 1 if Tiles.ore_index(sim.world.tile(cell.x, cell.y)) >= 0 else 0
	return ore >= FUSE_WORTH


static func heat_share(sim: MineSim) -> float:
	return BREATHER_HEAT if sim.gear.has_relic(PatentTable.BREATHER) else 1.0
