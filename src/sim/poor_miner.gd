class_name PoorMiner
extends MineBot
## Plays badly on purpose, in the ways people do: with slow hands, without a plan, without
## reading a tip, greedy, or afraid of everything. PoorCareer says when such a player would
## switch the game off. There to find the places that are hard for no good reason.

enum Kind { SLOW, AIMLESS, DEAF, GREEDY, AFRAID }

const IDS: PackedStringArray = ["slow", "aimless", "deaf", "greedy", "afraid"]
## The slow one looks around after a step: how often, and for how many ticks. He thinks of the
## winch more than a second after he should have.
const PAUSES: float = 0.4
const PAUSE: Vector2i = Vector2i(15, 45)
const LATE_WINCH: int = 80
## Air at which the aimless one looks at the gauge, and at which the timid one has seen enough.
const RED: float = 0.3
const TIMID: float = 0.55
## Rows the timid one goes deeper than ever before in one trip.
const TIMID_ROWS: int = 7
## Ticks somebody who read no tip holds the winch of a cable that is cut.
const PUZZLED: int = 300
## How far the aimless one sees ore.
const SIGHT: int = 3
## Ticks without a step after which he tries something else.
const STUCK: int = 45

var kind: Kind = Kind.SLOW

var _rng: SimRng = SimRng.new(1)
## When he goes on after a look around, and when he first saw that he has to go home.
var _goes_on_at: int = 0
var _late_since: int = -1
var _cut_at: int = -1
var _way: Vector2i = Vector2i.DOWN
var _turn_at: int = 0
var _moved_at: int = 0
var _seen_at: Vector2i = Vector2i(-9, -9)
var _homeward: bool = false
## The deepest row when this trip began, for the timid one.
var _known: int = 0


static func who(which: Kind, seed_value: int = 1) -> PoorMiner:
	var miner: PoorMiner = PoorMiner.new()
	miner.kind = which
	miner._rng = SimRng.new(seed_value * 31 + int(which))
	match which:
		Kind.DEAF:
			miner.uses_tools = false
			miner.fear = 0.0
			miner.sees_the_winch = false
			miner.heat_limit = 0.95
			miner.strain_limit = 9.0
			miner.reserve = Vector2(1.1, 60.0)
		Kind.GREEDY:
			miner.fear = 0.0
			miner.sees_the_winch = false
			miner.heat_limit = 0.95
			miner.strain_limit = 0.92
			miner.reserve = Vector2(1.0, 0.0)
		Kind.AFRAID:
			miner.fear = 2.0
			miner.heat_limit = 0.35
			miner.strain_limit = 0.4
	return miner


func decide(sim: MineSim) -> void:
	if kind == Kind.AIMLESS:
		_wander(sim)
		return
	if sim.at_base():
		_known = sim.max_depth
	super(sim)
	match kind:
		Kind.SLOW:
			_come_late(sim)
		Kind.DEAF:
			_know_nothing(sim)


func must_go(sim: MineSim, spare: float = 0.0) -> bool:
	if kind == Kind.AFRAID and sim.air_fraction() < TIMID:
		return true
	if kind == Kind.AFRAID and sim.depth() >= _known + TIMID_ROWS:
		return true
	return super(sim, spare)


## Stands about between two steps, and lets the winch wait when it is high time.
func _come_late(sim: MineSim) -> void:
	sim.strike_now = false
	if sim.at_base():
		_late_since = -1
		return
	if sim.cell != _seen_at:
		_seen_at = sim.cell
		if not reel and _rng.next_float() < PAUSES:
			_goes_on_at = sim.ticks + _rng.range_int(PAUSE.x, PAUSE.y)
	if reel and _late_since < 0:
		_late_since = sim.ticks
	if sim.ticks < _goes_on_at or (reel and sim.ticks - _late_since < LATE_WINCH):
		move = Vector2i.ZERO
		reel = false


## No piton, no stick, no tool, and with a cut cable he first holds the winch.
func _know_nothing(sim: MineSim) -> void:
	piton = false
	dynamite = false
	if not sim.cable_cut:
		_cut_at = -1
		return
	if _cut_at < 0:
		_cut_at = sim.ticks
	if sim.ticks - _cut_at < PUZZLED:
		move = Vector2i.ZERO
		reel = true


## Down and to the sides, to ore he happens to see, and home when the gauge is red.
func _wander(sim: MineSim) -> void:
	move = Vector2i.ZERO
	reel = false
	piton = false
	dynamite = false
	if not sim.offer.is_empty():
		sim.offer_pick = _rng.next_int() % sim.offer.size()
	if sim.move_left > 0:
		return
	if sim.cell != _seen_at:
		_seen_at = sim.cell
		_moved_at = sim.ticks
	if sim.at_base():
		_homeward = false
		_moved_at = sim.ticks
		var aside: int = signi(MineWorld.SHAFT_X - sim.cell.x)
		move = Vector2i(aside, 0) if aside != 0 else Vector2i.DOWN
		return
	var stuck: bool = sim.ticks - _moved_at > STUCK
	var full: bool = sim.cargo_count() >= sim.gear.bag_size
	_homeward = _homeward or full or sim.air_fraction() < RED or sim.carries_heart
	if _homeward and not sim.cable_cut and not stuck:
		reel = true
		return
	if stuck or sim.ticks >= _turn_at:
		_way = _guess(sim)
		_turn_at = sim.ticks + _rng.range_int(40, 150)
		if stuck:
			_moved_at = sim.ticks
	move = _way


func _guess(sim: MineSim) -> Vector2i:
	if not _homeward:
		var ore: Vector2i = _ore_in_sight(sim)
		if ore != Vector2i.ZERO and _rng.next_float() < 0.7:
			return Vector2i(0, signi(ore.y)) if ore.x == 0 else Vector2i(signi(ore.x), 0)
	var up: bool = _homeward or sim.cable_cut
	var dice: float = _rng.next_float()
	if dice < 0.5:
		return Vector2i.UP if up else Vector2i.DOWN
	if dice < 0.92:
		return Vector2i.LEFT if _rng.next_float() < 0.5 else Vector2i.RIGHT
	return Vector2i.DOWN if up else Vector2i.UP


func _ore_in_sight(sim: MineSim) -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	var least: int = 99
	for y: int in range(-SIGHT, SIGHT + 1):
		for x: int in range(-SIGHT, SIGHT + 1):
			var far: int = absi(x) + absi(y)
			if far == 0 or far >= least:
				continue
			if Tiles.ore_index(sim.world.tile(sim.cell.x + x, sim.cell.y + y)) >= 0:
				least = far
				best = Vector2i(x, y)
	return best
