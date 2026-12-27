class_name MineHunter
extends RefCounted
## The body and the senses of what lives in the rock. It sleeps in its den until there is noise near
## it, then it pushes through the rock towards what it is after, gets ready, and takes hold.
## It hears drilling and the winch: whoever stands still for a moment is lost to it. Whoever
## drills straight at it drives it away, a tone does the same, and a blast or a falling rock
## finishes it. What it is after and what it does there is its habit, see HunterHabit and
## docs/hunters.md. MineTales holds two of them at most.

enum Mood { NONE, SLEEP, SEEK, LUNGE, FLEE, HOLD }
## Value of the event HUNTER, with ten times the kind added, see sign_of.
enum Sign { WAKE, CALM, LUNGE, BITE, FENDED, SLAIN, STIR, GONE }

const NOWHERE: Vector2i = Vector2i(-1, -1)
## Tiles from which it hears the drill in its sleep.
const HEARS: float = 9.0
## The same for a rattle.
const LURES: float = 22.0
## Ticks it holds on when a rattle calls it.
const LURED_HOLD: int = 200
## Ticks without a sound until it has lost the miner.
const CALM_TICKS: int = 110
## Ticks after which it stands still itself and listens.
const LISTENS: int = 40
const FLEE_STEPS: int = 9
## It comes back until it struck or was driven off this often.
const MOST_TRIES: int = 2
const BLAST_REACH: int = 2
## What makes it drop a piece of its ore beside the cable: the answers that need a plan.
const EARNS: PackedStringArray = ["piton", "winch"]
## Pieces of good ore in its den, and what it drops when it is driven off.
const SPOILS: int = 3
const DEN: Vector2i = Vector2i(4, 7)
const TRIES: int = 80
## Tiles behind it that it remembers.
const TRAIL: int = 8

## HunterTable.Kind, and the layer whose ore it hoards.
var kind: int = 0
var layer: int = 1
var habit: HunterHabit = HunterHabit.new()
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
## Something louder than the drill calls it here, NOWHERE for nothing, see JobRules.
var lure: Vector2i = NOWHERE
## Its way there, looked for when it is needed, see HunterRoad.
var road: Dictionary[Vector2i, int] = {}
## The tiles it came through, the last one first.
var trail: Array[Vector2i] = []
## The place on a fixed line it goes for, see RigPrey.
var prey: Vector2i = NOWHERE


func save() -> Dictionary:
	return {
		"kind": kind,
		"layer": layer,
		"mood": int(mood),
		"x": at.x,
		"y": at.y,
		"tries": tries,
		"lure": [lure.x, lure.y],
	}


func restore(data: Dictionary) -> void:
	be(clampi(Loose.whole(data.get("kind", 0)), 0, HunterTable.COUNT))
	layer = clampi(Loose.whole(data.get("layer", kind)), 1, HunterTable.COUNT)
	mood = clampi(Loose.whole(data.get("mood", 0)), 0, Mood.HOLD) as Mood
	at = Vector2i(Loose.whole(data.get("x", 0)), Loose.whole(data.get("y", 0)))
	from = at
	tries = maxi(Loose.whole(data.get("tries", 0)), 0)
	lure = Loose.cell(data.get("lure", []), NOWHERE)
	if kind == 0 or not MineWorld.in_grid(at.x, at.y):
		mood = Mood.NONE
	elif mood != Mood.NONE:
		# Wherever it was on its way to, it starts anew with the next noise.
		mood = Mood.SLEEP


## It is one of these from now on, with the habit of its kind.
func be(new_kind: int) -> void:
	kind = new_kind
	habit = HunterHabit.of(kind)


func is_about() -> bool:
	return mood != Mood.NONE


## Awake and after somebody.
func hunts() -> bool:
	return mood == Mood.SEEK or mood == Mood.LUNGE or mood == Mood.HOLD


## Kind and sign of an event HUNTER: two of them may be about.
static func kind_of(value: int) -> int:
	return value / 10


static func sign_of(value: int) -> Sign:
	return (value % 10) as Sign


func tell(sim: MineSim, sign: Sign) -> void:
	sim.emit(MineSim.Ev.HUNTER, at, kind * 10 + int(sign))


## Where it is between two tiles, in tile units, for the view.
func place(alpha: float) -> Vector2:
	if mood == Mood.LUNGE or left <= 0:
		return Vector2(at) + Vector2(0.5, 0.5)
	var share: float = 1.0 - clampf((float(left) - alpha) / float(maxi(total, 1)), 0.0, 1.0)
	return Vector2(from).lerp(Vector2(at), share) + Vector2(0.5, 0.5)


## Lets one sleep near the way down. False when there is no place for it.
func settle(sim: MineSim, new_kind: int, home: int, rng: SimRng) -> bool:
	var before: int = kind
	be(new_kind)
	var den: Vector2i = habit.den(sim, home, rng)
	if den == NOWHERE:
		be(before)
		return false
	sleep_at(den, new_kind, home)
	return true


## Whole rock beside the way down that it can push through.
static func beside_the_way(sim: MineSim, home: int, rng: SimRng) -> Vector2i:
	var rows: Vector2i = TaleTable.ROWS[home - 1]
	var end: int = maxi(sim.anchor.y, 0) + int(MineCable.limit(sim))
	var low: int = clampi(end - 8, rows.x, rows.y)
	for attempt: int in TRIES:
		var side: int = 1 if rng.chance(0.5) else -1
		var x: int = sim.anchor.x + side * rng.range_int(DEN.x, DEN.y)
		var cell: Vector2i = Vector2i(x, rng.range_int(maxi(low - 12, rows.x), low))
		if sim.world.is_solid(cell.x, cell.y) and passes(sim, cell):
			return cell
	return NOWHERE


## One sleeps in this den now, whatever hunted here before.
func sleep_at(cell: Vector2i, new_kind: int, home: int) -> void:
	be(new_kind)
	layer = home
	mood = Mood.SLEEP
	at = cell
	from = cell
	left = 0
	tries = 0
	quiet = 0
	trail.clear()


func leave(sim: MineSim) -> void:
	if mood == Mood.HOLD:
		habit.let_go(sim, self)
	mood = Mood.NONE
	be_called(NOWHERE)
	prey = NOWHERE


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
	if mood == Mood.NONE:
		return
	if _is_struck(sim):
		_die(sim)
		return
	if sim.at_base() or sim.cell.y < 0:
		if mood == Mood.HOLD:
			habit.let_go(sim, self)
		mood = Mood.SLEEP
		return
	_listen(sim)
	if mood == Mood.SLEEP or mood == Mood.SEEK:
		RigPrey.announce(sim, self)
	match mood:
		Mood.SLEEP:
			if (quiet == 0 and _far(heard) <= _ears(sim)) or habit.feels(sim, self):
				mood = Mood.SEEK
				trail.clear()
				tell(sim, Sign.WAKE)
		Mood.SEEK:
			_seek(sim)
		Mood.LUNGE:
			_lunge(sim)
		Mood.HOLD:
			steps -= 1
			if steps <= 0:
				end(sim, "time")
			else:
				habit.hold(sim, self)
		Mood.FLEE:
			_flee(sim)


## The drill at work, and the winch.
func _listen(sim: MineSim) -> void:
	var loud: bool = sim.dig_cooldown > 0 or (sim.reeling and sim.move_left > 0)
	if lure.x >= 0:
		heard = lure
		quiet = 0
	elif loud or sim.carries_heart:
		heard = sim.cell
		quiet = 0
	elif prey != NOWHERE:
		heard = prey
		quiet = 0
	else:
		quiet += 1


func _ears(sim: MineSim) -> float:
	return LURES if lure.x >= 0 or sim.carries_heart else habit.hears()


func _far(cell: Vector2i) -> float:
	return Vector2(cell).distance_to(Vector2(at))


## Steps from here to there.
func gap_to(cell: Vector2i) -> int:
	var gap: Vector2i = (cell - at).abs()
	return gap.x + gap.y


func _seek(sim: MineSim) -> void:
	if left > 0:
		left -= 1
		if left > 0:
			return
		from = at
	if quiet > 0 and habit.feels(sim, self):
		quiet = 0
	if quiet >= CALM_TICKS:
		mood = Mood.SLEEP
		sim.count("still_%s" % HunterTable.id_of(kind))
		tell(sim, Sign.CALM)
		return
	if lure.x >= 0 and maxi(absi(lure.x - at.x), absi(lure.y - at.y)) <= 1:
		JobRules.snap(sim)
		return
	if quiet > LISTENS:
		return
	var goal: Vector2i = _after(sim)
	# On its way to a rattle it takes hold once, whatever hangs in its way.
	var reach: int = habit.arm() if lure.x < 0 and prey == NOWHERE else 1
	if goal != NOWHERE and gap_to(goal) <= reach and (lure.x < 0 or tries == 0):
		mood = Mood.LUNGE
		total = HunterTable.READY[kind - 1] if prey == NOWHERE else RigPrey.GNAW_TICKS
		left = total
		tell(sim, Sign.LUNGE)
		return
	if lure.x >= 0:
		_follow(sim)
	elif goal != NOWHERE:
		step(sim, goal)


## One step on its way to the rattle. It looks again when the way is shut.
func _follow(sim: MineSim) -> void:
	var on: Vector2i = HunterRoad.nearer(sim, road, at)
	if on == at:
		road = HunterRoad.to(sim, lure)
		on = HunterRoad.nearer(sim, road, at)
	if on == at:
		step(sim, lure)
		return
	move_to(sim, on)


func move_to(sim: MineSim, on: Vector2i, ticks: int = 0) -> void:
	total = ticks if ticks > 0 else HunterTable.PACE[kind - 1]
	left = total
	from = at
	if on == at:
		return
	trail.push_front(at)
	if trail.size() > TRAIL:
		trail.pop_back()
	at = on
	habit.stepped(sim, self)


func step(sim: MineSim, goal: Vector2i) -> void:
	var gap: Vector2i = goal - at
	var across: Vector2i = Vector2i(signi(gap.x), 0)
	var along: Vector2i = Vector2i(0, signi(gap.y))
	var ways: Array[Vector2i] = [across, along]
	if absi(gap.y) > absi(gap.x):
		ways = [along, across]
	# Round a corner when both straight ways are shut.
	ways.append_array([Vector2i(ways[0].y, ways[0].x), -Vector2i(ways[0].y, ways[0].x)])
	for way: Vector2i in ways:
		if way != Vector2i.ZERO and at + way != sim.cell and habit.goes(sim, at + way):
			move_to(sim, at + way)
			if sim.rigging.is_rail(at):
				# It runs along a line like the miner does.
				total = ceili(float(total) * RigTable.SLIDE)
				left = total
			return
	move_to(sim, at)


## What climbs a fixed line goes before the live cable.
func _after(sim: MineSim) -> Vector2i:
	return prey if prey != NOWHERE else habit.goal(sim, self)


func _lunge(sim: MineSim) -> void:
	left -= 1
	if left > 0:
		return
	var goal: Vector2i = _after(sim)
	if goal == NOWHERE or gap_to(goal) > (habit.arm() if prey == NOWHERE else 1):
		# What it was after is not there any more.
		mood = Mood.SEEK
		return
	if prey != NOWHERE:
		if RigRules.bitten(sim, prey, kind):
			sim.count("hunter_bites")
			tell(sim, Sign.BITE)
		_make_off(sim)
		return
	steps = HunterTable.HOLDS[kind - 1] if lure.x < 0 else LURED_HOLD
	if sim.carries_heart:
		steps = mini(steps, HunterTable.RIDE_HOLD)
	left = 0
	mood = Mood.HOLD
	if not habit.seize(sim, self):
		sim.count("missed_%s" % HunterTable.id_of(kind))
		mood = Mood.HOLD
		_make_off(sim)
		tell(sim, Sign.CALM)
		return
	MineHeart.jerk(sim, HunterTable.JERK)
	sim.count("hunter_bites")
	sim.count("held_%s" % HunterTable.id_of(kind))
	if mood == Mood.HOLD:
		tell(sim, Sign.BITE)


## It lets go of whatever it held and makes off. how: what made it, for the counters.
func end(sim: MineSim, how: String, sign: Sign = Sign.GONE) -> void:
	if mood == Mood.NONE or mood == Mood.FLEE:
		return
	sim.count("beat_%s_%s" % [HunterTable.id_of(kind), how])
	if sign == Sign.FENDED:
		TwistRules.trophy(sim)
	if EARNS.has(how):
		MineItems.add_drop(sim, at, _spoil(), 1)
	tell(sim, sign)
	_make_off(sim)


## A tone runs along the cable here: what hunts near it runs off, what sleeps there wakes up.
## True when it heard it.
func hear(sim: MineSim, cell: Vector2i, reach: float) -> bool:
	if mood == Mood.NONE or mood == Mood.FLEE or _far(cell) > reach:
		return false
	if mood == Mood.SLEEP:
		mood = Mood.SEEK
		heard = sim.cell
		quiet = 0
		trail.clear()
		tell(sim, Sign.WAKE)
		return true
	sim.count("scared")
	if not habit.shaken(sim, self):
		end(sim, "tone", Sign.FENDED)
	return true


## The miner drives his drill at it. True when it was there and ready to strike.
func fend(sim: MineSim, cell: Vector2i) -> bool:
	if (mood != Mood.LUNGE and mood != Mood.HOLD) or cell != at or sim.dig_cooldown > 0:
		return false
	sim.dig_cooldown = MineSim.HIT_TICKS
	sim.count("fended")
	MineItems.add_drop(sim, sim.cell, _spoil(), 1)
	MineItems.collect_drops(sim)
	end(sim, "drill", Sign.FENDED)
	return true


func _spoil() -> int:
	return Tiles.ore_index(RoomTable.GOOD_ORE[layer - 1])


func _make_off(sim: MineSim) -> void:
	if mood == Mood.HOLD:
		habit.let_go(sim, self)
	tries += 1
	if lure.x >= 0:
		mood = Mood.SEEK
		left = 0
		return
	mood = Mood.FLEE
	prey = NOWHERE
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
	step(sim, at + Vector2i(signi(away.x) * 9, 6 + absi(away.y)))
	total = maxi(HunterTable.PACE[kind - 1] / 2, 1)
	left = total


func _is_struck(sim: MineSim) -> bool:
	for event: Vector4i in sim.events:
		var gap: Vector2i = (Vector2i(event.y, event.z) - at).abs()
		if event.x == MineSim.Ev.BOOM and maxi(gap.x, gap.y) <= BLAST_REACH:
			sim.count("beat_%s_blast" % HunterTable.id_of(kind))
			return true
		if event.x == MineSim.Ev.ROCK_LAND and gap.x == 0 and gap.y <= 1:
			sim.count("beat_%s_rock" % HunterTable.id_of(kind))
			return true
	return false


## It is finished. What it had hoarded stays behind.
func _die(sim: MineSim) -> void:
	if mood == Mood.HOLD:
		habit.let_go(sim, self)
	sim.count("hunters")
	mood = Mood.NONE
	if sim.world.is_solid(at.x, at.y) and LateRoom.splits(sim, at, Vector2i(1, MineWorld.HEIGHT)):
		sim.world.set_tile(at.x, at.y, Tiles.EMPTY)
		LateRoom.touch(sim, at)
		sim.light_dirty = true
	MineItems.add_drop(sim, at, _spoil(), SPOILS)
	tell(sim, Sign.SLAIN)


## The same, by what is no blast.
func perish(sim: MineSim, how: String) -> void:
	sim.count("beat_%s_%s" % [HunterTable.id_of(kind), how])
	_die(sim)
