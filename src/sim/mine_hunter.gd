class_name MineHunter
extends RefCounted
## What lives in the rock and hears the drill. It sleeps in its den until there is noise near
## it, then it pushes through the rock towards the miner or his cable, strikes and makes off.
## It hears drilling and the winch: whoever stands still for a moment is lost to it. Whoever
## drills straight at it while it gets ready drives it away, and a blast or a falling rock
## finishes it. Timber keeps it out. One per MineSim at most, held by MineTales.

enum Mood { NONE, SLEEP, SEEK, LUNGE, FLEE }
## Value of the event HUNTER.
enum Sign { WAKE, CALM, LUNGE, BITE, FENDED, SLAIN }

## By layer: what it does when it strikes.
enum Bite { ORE, CABLE, HEAT, CLAMP, AIR }

const LAYERS: int = 5
## Ticks it needs for a tile, by layer. The winch is faster, a drill in hard rock is not.
const PACE: PackedInt32Array = [19, 17, 19, 22, 16]
## Tiles from which it hears the drill in its sleep.
const HEARS: float = 9.0
## The same for a rattle.
const LURES: float = 22.0
## Ticks without a sound until it has lost the miner.
const CALM_TICKS: int = 110
## Ticks it gets ready in front of the miner, and at the cable.
const LUNGE_TICKS: int = 48
const GNAW_TICKS: int = 130
const FLEE_STEPS: int = 9
## It comes back until it struck or was driven off this often.
const MOST_TRIES: int = 2
## Cable cells from the miner upwards at which it bites.
const CABLE_CELLS: int = 7
const BLAST_REACH: int = 2

const ORE_TAKEN: int = 3
const CABLE_TAKEN: float = 4.0
const HEAT_GIVEN: float = 0.3
const HEAT_MOST: float = 0.94
const AIR_TAKEN: float = 0.12
const KNOCK_AIR: float = 0.06
const CLAMP_TICKS: int = 540
const CLAMP_SLOW: float = 1.7
## Pieces of good ore in its den, and what it drops when it is driven off.
const SPOILS: int = 3

const DEN: Vector2i = Vector2i(4, 7)
const TRIES: int = 80

## 1 to 5, the layer it lives in.
var kind: int = 0
var mood: Mood = Mood.NONE
var at: Vector2i = Vector2i.ZERO
var from: Vector2i = Vector2i.ZERO
## Ticks left of the step or the lunge it is in, and how long that takes.
var left: int = 0
var total: int = 1
## Where it heard the last noise, and how long ago.
var heard: Vector2i = Vector2i.ZERO
var quiet: int = 0
var tries: int = 0
var steps: int = 0
## Something louder than the drill calls it here, (-1, -1) for nothing, see JobRules.
var lure: Vector2i = Vector2i(-1, -1)
## Its way there, looked for when it is needed, see HunterRoad.
var road: Dictionary[Vector2i, int] = {}
## Ticks its claws still hold the cable.
var clamp_left: int = 0


func save() -> Dictionary:
	return {
		"kind": kind,
		"mood": int(mood),
		"x": at.x,
		"y": at.y,
		"tries": tries,
		"clamp": clamp_left,
		"lure": [lure.x, lure.y],
	}


func restore(data: Dictionary) -> void:
	kind = clampi(Loose.whole(data.get("kind", 0)), 0, LAYERS)
	mood = clampi(Loose.whole(data.get("mood", 0)), 0, Mood.FLEE) as Mood
	at = Vector2i(Loose.whole(data.get("x", 0)), Loose.whole(data.get("y", 0)))
	from = at
	tries = maxi(Loose.whole(data.get("tries", 0)), 0)
	clamp_left = clampi(Loose.whole(data.get("clamp", 0)), 0, CLAMP_TICKS)
	lure = Loose.cell(data.get("lure", []), Vector2i(-1, -1))
	if kind == 0 or not MineWorld.in_grid(at.x, at.y):
		mood = Mood.NONE
	elif mood != Mood.NONE:
		# Wherever it was on its way to, it starts anew with the next noise.
		mood = Mood.SLEEP


func bite() -> Bite:
	return (kind - 1) as Bite


func bites_cable() -> bool:
	return bite() == Bite.CABLE or bite() == Bite.HEAT or bite() == Bite.CLAMP


## Where it is between two tiles, in tile units, for the view.
func place(alpha: float) -> Vector2:
	if mood == Mood.LUNGE or left <= 0:
		return Vector2(at) + Vector2(0.5, 0.5)
	var share: float = 1.0 - clampf((float(left) - alpha) / float(maxi(total, 1)), 0.0, 1.0)
	return Vector2(from).lerp(Vector2(at), share) + Vector2(0.5, 0.5)


## Lets one sleep beside the way down, in whole rock. False when it finds no den.
func settle(sim: MineSim, layer: int, rng: SimRng) -> bool:
	var rows: Vector2i = TaleTable.ROWS[layer - 1]
	var end: int = maxi(sim.anchor.y, 0) + int(MineCable.limit(sim))
	var low: int = clampi(end - 8, rows.x, rows.y)
	for attempt: int in TRIES:
		var side: int = 1 if rng.chance(0.5) else -1
		var x: int = sim.anchor.x + side * rng.range_int(DEN.x, DEN.y)
		var cell: Vector2i = Vector2i(x, rng.range_int(maxi(low - 12, rows.x), low))
		if not sim.world.is_solid(cell.x, cell.y) or not passes(sim, cell):
			continue
		sleep_at(cell, layer)
		return true
	return false


## One sleeps in this den now, whatever hunted here before.
func sleep_at(cell: Vector2i, layer: int) -> void:
	kind = layer
	mood = Mood.SLEEP
	at = cell
	from = cell
	left = 0
	tries = 0
	quiet = 0


func leave() -> void:
	mood = Mood.NONE
	be_called(Vector2i(-1, -1))
	clamp_left = 0


## A rattle calls it here, (-1, -1) once that is silent.
func be_called(cell: Vector2i) -> void:
	lure = cell
	road = {}


## It hears nothing but the rattle now: true when a way leads there from where it is.
func comes(sim: MineSim) -> bool:
	road = HunterRoad.to(sim, lure)
	if mood == Mood.NONE or not road.has(at):
		return false
	tries = 0
	left = 0
	mood = Mood.SLEEP if mood == Mood.SLEEP else Mood.SEEK
	return true


## Rock it can push through and tunnels it can cross. It shuns lava and wood, and water too as long
## as no rattle calls it.
static func passes(sim: MineSim, cell: Vector2i, wades: bool = false) -> bool:
	if cell.x < 1 or cell.x > MineWorld.WIDTH - 2 or cell.y < 1 or cell.y > MineWorld.HEIGHT - 3:
		return false
	var key: int = MineWorld.index(cell.x, cell.y)
	if (sim.water.has(key) and not wades) or sim.lava.has(key):
		return false
	var tile: int = sim.world.tile(cell.x, cell.y)
	if tile == Tiles.EMPTY:
		return true
	var closed: bool = LateRoom.KEPT.has(tile) or tile == Tiles.TIMBER or tile == Tiles.BOULDER
	return Tiles.hp(tile) > 0 and not closed


func update(sim: MineSim) -> void:
	clamp_left = 0 if sim.cable_cut else maxi(clamp_left - 1, 0)
	if mood == Mood.NONE:
		return
	if _is_struck(sim):
		_die(sim)
		return
	if sim.at_base() or sim.cell.y < 0:
		mood = Mood.SLEEP
		return
	_listen(sim)
	match mood:
		Mood.SLEEP:
			if quiet == 0 and _far(heard) <= (LURES if lure.x >= 0 else HEARS):
				mood = Mood.SEEK
				sim.emit(MineSim.Ev.HUNTER, at, Sign.WAKE)
		Mood.SEEK:
			_seek(sim)
		Mood.LUNGE:
			_lunge(sim)
		Mood.FLEE:
			_flee(sim)


## The drill at work, and the winch.
func _listen(sim: MineSim) -> void:
	var loud: bool = sim.dig_cooldown > 0 or (sim.reeling and sim.move_left > 0)
	if lure.x >= 0:
		heard = lure
		quiet = 0
	elif loud:
		heard = sim.cell
		quiet = 0
	else:
		quiet += 1


func _far(cell: Vector2i) -> float:
	return Vector2(cell).distance_to(Vector2(at))


func _seek(sim: MineSim) -> void:
	if left > 0:
		left -= 1
		if left > 0:
			return
		from = at
	if quiet >= CALM_TICKS:
		mood = Mood.SLEEP
		sim.emit(MineSim.Ev.HUNTER, at, Sign.CALM)
		return
	if lure.x >= 0 and maxi(absi(lure.x - at.x), absi(lure.y - at.y)) <= 1:
		JobRules.snap(sim)
		return
	# On its way to a rattle it bites once, whatever hangs in its way.
	if _reaches(sim) and (lure.x < 0 or tries == 0):
		mood = Mood.LUNGE
		total = GNAW_TICKS if bites_cable() else LUNGE_TICKS
		left = total
		sim.emit(MineSim.Ev.HUNTER, at, Sign.LUNGE)
		return
	if lure.x >= 0:
		_follow(sim)
	else:
		_step(sim, target(sim))


## One step on its way to the rattle. It looks again when the way is shut.
func _follow(sim: MineSim) -> void:
	var on: Vector2i = HunterRoad.nearer(sim, road, at)
	if on == at:
		road = HunterRoad.to(sim, lure)
		on = HunterRoad.nearer(sim, road, at)
	if on == at:
		_step(sim, lure)
		return
	total = PACE[kind - 1]
	left = total
	from = at
	at = on


## True when what it is after is beside it.
func _reaches(sim: MineSim) -> bool:
	if bites_cable() and sim.cable_cut:
		return false
	var gap: Vector2i = ((target(sim) if bites_cable() else sim.cell) - at).abs()
	return gap.x + gap.y <= 1


## What it is after: the miner, or the stretch of cable over his head that is nearest to it.
func target(sim: MineSim) -> Vector2i:
	if not bites_cable() or sim.cable_cut:
		return sim.cell if quiet == 0 else heard
	var best: Vector2i = sim.cell
	var nearest: float = INF
	var cells: Array[Vector2i] = sim.rope.cells()
	for index: int in range(cells.size() - 1, maxi(cells.size() - 1 - CABLE_CELLS, -1), -1):
		var cell: Vector2i = cells[index]
		if cell.y >= 0 and _far(cell) < nearest:
			nearest = _far(cell)
			best = cell
	return best


func _step(sim: MineSim, goal: Vector2i) -> void:
	var gap: Vector2i = goal - at
	var across: Vector2i = Vector2i(signi(gap.x), 0)
	var along: Vector2i = Vector2i(0, signi(gap.y))
	var ways: Array[Vector2i] = [across, along]
	if absi(gap.y) > absi(gap.x):
		ways = [along, across]
	# Round a corner when both straight ways are shut.
	ways.append_array([Vector2i(ways[0].y, ways[0].x), -Vector2i(ways[0].y, ways[0].x)])
	total = PACE[kind - 1]
	left = total
	from = at
	for way: Vector2i in ways:
		if way != Vector2i.ZERO and at + way != sim.cell and passes(sim, at + way):
			at += way
			return


func _lunge(sim: MineSim) -> void:
	left -= 1
	if left > 0:
		return
	if not _reaches(sim):
		# He is not where he was any more.
		mood = Mood.SEEK
		return
	_strike(sim)
	_make_off(sim)


func _strike(sim: MineSim) -> void:
	var full: float = float(sim.gear.air_ticks)
	match bite():
		Bite.ORE:
			var taken: int = 0
			for ore: int in Tiles.ORE_COUNT:
				var amount: int = mini(sim.cargo[ore], ORE_TAKEN - taken)
				sim.cargo[ore] -= amount
				taken += amount
			if taken == 0:
				sim.air = maxf(sim.air - full * KNOCK_AIR, 1.0)
		Bite.CABLE:
			if not sim.cable_cut:
				sim.splice_loss += CABLE_TAKEN
				sim.count("gnawed")
		Bite.HEAT:
			if not sim.cable_cut:
				sim.heat = minf(sim.heat + HEAT_GIVEN, maxf(HEAT_MOST, sim.heat))
		Bite.CLAMP:
			clamp_left = 0 if sim.cable_cut else CLAMP_TICKS
		Bite.AIR:
			sim.air = maxf(sim.air - full * AIR_TAKEN, 1.0)
	sim.count("hunter_bites")
	sim.emit(MineSim.Ev.HUNTER, at, Sign.BITE)


## A tone runs along the cable here: what hunts near it runs off, what sleeps there wakes up.
## True when it heard it.
func hear(sim: MineSim, cell: Vector2i, reach: float) -> bool:
	if mood == Mood.NONE or mood == Mood.FLEE or _far(cell) > reach:
		return false
	if mood == Mood.SLEEP:
		mood = Mood.SEEK
		heard = sim.cell
		quiet = 0
		sim.emit(MineSim.Ev.HUNTER, at, Sign.WAKE)
		return true
	sim.count("scared")
	sim.emit(MineSim.Ev.HUNTER, at, Sign.FENDED)
	_make_off(sim)
	return true


## The miner drives his drill at it. True when it was there and ready to strike.
func fend(sim: MineSim, cell: Vector2i) -> bool:
	if mood != Mood.LUNGE or cell != at or sim.dig_cooldown > 0:
		return false
	sim.dig_cooldown = MineSim.HIT_TICKS
	sim.count("fended")
	MineItems.add_drop(sim, sim.cell, _spoil(), 1)
	MineItems.collect_drops(sim)
	sim.emit(MineSim.Ev.HUNTER, at, Sign.FENDED)
	_make_off(sim)
	return true


func _spoil() -> int:
	return Tiles.ore_index(RoomTable.GOOD_ORE[kind - 1])


func _make_off(sim: MineSim) -> void:
	tries += 1
	if lure.x >= 0:
		mood = Mood.SEEK
		left = 0
		return
	mood = Mood.FLEE
	steps = FLEE_STEPS
	left = 0
	heard = sim.cell


func _flee(sim: MineSim) -> void:
	if left > 0:
		left -= 1
		if left > 0:
			return
		from = at
	steps -= 1
	if steps <= 0:
		mood = Mood.NONE if tries >= MOST_TRIES else Mood.SLEEP
		quiet = 1
		return
	var away: Vector2i = at - sim.cell
	if away == Vector2i.ZERO:
		away = Vector2i(1, 1)
	_step(sim, at + Vector2i(signi(away.x) * 9, 6 + absi(away.y)))
	total = PACE[kind - 1] / 2
	left = total


func _is_struck(sim: MineSim) -> bool:
	for event: Vector4i in sim.events:
		var gap: Vector2i = (Vector2i(event.y, event.z) - at).abs()
		if event.x == MineSim.Ev.BOOM and maxi(gap.x, gap.y) <= BLAST_REACH:
			return true
		if event.x == MineSim.Ev.ROCK_LAND and gap.x == 0 and gap.y <= 1:
			return true
	return false


## What it had hoarded stays behind.
func _die(sim: MineSim) -> void:
	sim.count("hunters")
	mood = Mood.NONE
	clamp_left = 0
	if sim.world.is_solid(at.x, at.y) and LateRoom.splits(sim, at, Vector2i(1, MineWorld.HEIGHT)):
		sim.world.set_tile(at.x, at.y, Tiles.EMPTY)
		LateRoom.touch(sim, at)
		sim.light_dirty = true
	MineItems.add_drop(sim, at, _spoil(), SPOILS)
	sim.emit(MineSim.Ev.HUNTER, at, Sign.SLAIN)
