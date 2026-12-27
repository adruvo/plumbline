class_name MineBot
extends RefCounted
## A simple miner that plays by the same rules as the player: digs to the best ore it can
## reach, reels in when the bag is full or the air gets short, and buys upgrades.
## Used by the balance test, the menu backdrop and the scripted playtest.

## How a miner plays. CAREFUL knows the way home and keeps a reserve. CARELESS plays like
## somebody in his first hour: he sees the air gauge but not what bends, weight and magnets
## do to the winch, and digs under loose rock. GREEDY knows it all and cuts it close.
enum Style { CAREFUL, CARELESS, GREEDY }

const STYLE_IDS: PackedStringArray = ["careful", "careless", "greedy"]
const WINDOW_X: int = 7
const WINDOW_UP: int = 3
const WINDOW_DOWN: int = 9
const UNREACHED: int = 1 << 30
## Ticks without digging anything after which it goes home, longer than any walk takes: an air
## pin and magnets can hold a miner in a place where the air never runs out.
const BORED: int = 1800
## Steps the cable may refuse until it turns around, and how much bolder every dive makes it
## that came home with nothing.
const REFUSALS: int = 2
const NERVE: float = 0.1
## Ticks it waits for a way that was open a moment ago.
const PATIENCE: int = 12
var move: Vector2i = Vector2i.ZERO
var reel: bool = false
var piton: bool = false
var dynamite: bool = false
## How bold the bot is with its air: 1.0 is careful, lower values cut it closer.
var caution: float = 1.0
## Cable heat at which it turns back.
var heat_limit: float = 0.62
## How it uses the fixed lines.
var rigs: RigCraft.Use = RigCraft.Use.WELL
## Spare share of the way home, and spare ticks on top.
var reserve: Vector2 = Vector2(1.3, 150.0)
## Share of the danger it sees in loose rock, gas and lava.
var fear: float = 0.5
var sees_the_winch: bool = true
## Share of the stretch of a spring line it uses.
var stretch_use: float = 0.5
## Strain at which it lets the cable rest while the heart hangs on it.
var strain_limit: float = 0.62
## Sends bags up on the runner and strikes the fork.
var uses_tools: bool = true
## How it chooses from the board, and the trip it did that for last.
var taste: JobCraft.Taste = JobCraft.Taste.JUDGEMENT
var chose_at: int = -1
## He turned round for want of anything to do; and where no ring fitted through his cable.
var gave_up: bool = false
var resting: bool = false
## It plays each heart as its plate says, not every one like the Heavy heart.
var knows_hearts: bool = true
var no_ring: Vector2i = Vector2i(-1, -1)
## The side it takes in every hall, 0 or 1. Empty: it judges for itself.
var patents: PackedInt32Array = PackedInt32Array()

var _path: Array[Vector2i] = []
## Where and when it planned last: something in the way there is waited for, not planned
## around again every tick.
var _planned_at: Vector2i = Vector2i(-9, -9)
var _planned_tick: int = -1000
var _returning: bool = false
var _idle_ticks: int = 0
## When it last broke a tile or stood at a winch.
var _busy_at: int = 0
var _refused: int = 0
var _cost: PackedInt32Array = PackedInt32Array()
var _from: PackedInt32Array = PackedInt32Array()
var _steps: PackedInt32Array = PackedInt32Array()
## What it costs to get into a cell, asked once per plan, and the cells waiting in the flood.
var _prices: PackedInt32Array = PackedInt32Array()
var _waiting: PackedByteArray = PackedByteArray()
## Cells of rooms he has not looked into, and what a look is worth to him.
var _lights: Dictionary[int, float] = {}


func _init() -> void:
	var size: int = MineWorld.WIDTH * MineWorld.HEIGHT
	_cost.resize(size)
	_from.resize(size)
	_steps.resize(size)
	_prices.resize(size)
	_waiting.resize(size)


static func of(style: Style) -> MineBot:
	var bot: MineBot = MineBot.new()
	match style:
		Style.CARELESS:
			bot.reserve = Vector2(1.0, 120.0)
			bot.fear = 0.0
			bot.sees_the_winch = false
			bot.heat_limit = 0.9
			bot.strain_limit = 0.86
			bot.stretch_use = 1.0
		Style.GREEDY:
			bot.reserve = Vector2(1.3, 30.0)
			bot.sees_the_winch = false
			bot.fear = 0.3
			bot.heat_limit = 0.88
			bot.strain_limit = 0.78
			bot.stretch_use = 1.0
	return bot


func is_returning() -> bool:
	return _returning


## Buys upgrades the way a sensible player would: cheap useful things first.
## Returns the ids bought, in order.
static func shop(profile: Profile) -> Array[StringName]:
	var bought: Array[StringName] = []
	for round: int in 64:
		var pick: StringName = &""
		var pick_price: float = 0.0
		for id: StringName in UpgradeTable.IDS:
			if profile.is_maxed(id) or not profile.sells(id):
				continue
			var price: float = float(profile.next_cost(id)) * ShopAdvice.WEIGHTS[id]
			if pick == &"" or price < pick_price:
				pick = id
				pick_price = price
		# Saves for the best next step instead of spending on whatever is affordable.
		if pick == &"" or not profile.can_buy(pick):
			break
		profile.buy(pick)
		bought.append(pick)
	return bought


## Sets move / reel / piton / dynamite for the next tick of the sim.
func decide(sim: MineSim) -> void:
	move = Vector2i.ZERO
	piton = false
	dynamite = false
	reel = _returning and not sim.at_base() and not sim.cable_cut
	if not sim.offer.is_empty():
		sim.offer_pick = PatentCraft.choice(self, sim)
	for event: Vector4i in sim.events:
		if event.x == MineSim.Ev.BREAK and absi(event.z - sim.cell.y) <= 2:
			_busy_at = sim.ticks
			_refused = 0
		elif event.x == MineSim.Ev.TAUT and not sim.pinched:
			# A shut valve opens again, a cable that is too short does not get longer.
			_refused += 1
	if sim.move_left > 1 or sim.state != MineSim.State.PLAYING or PatentCraft.goes(self, sim):
		return
	if sim.at_base():
		_busy_at = sim.ticks
		_returning = false
		_refused = 0
		reel = false
		_path.clear()
		piton = RigCraft.pulls_in(self, sim)
		if not piton:
			var aside: int = signi(MineWorld.SHAFT_X - sim.cell.x)
			move = Vector2i.DOWN if aside == 0 else Vector2i(aside, 0)
		if (sim.away > 0 and sim.move_left > 0) or TripDealer.is_busy(sim):
			# The last step home: he looks at the board before he goes again.
			move = Vector2i.ZERO
		JobCraft.choose(self, sim)
		if sim.send_now or sim.strike_now:
			# First the slip, then the way: once he is off the winch the board does not hear him.
			move = Vector2i.ZERO
		return
	if BotCraft.takes_cover(sim):
		reel = BotCraft.is_in_the_blast(sim)
		_path.clear()
		return
	var foe: Vector2i = BotCraft.foe(self, sim)
	if foe != Vector2i.ZERO:
		move = foe
		reel = false
		return
	var lifts: bool = uses_tools and RigCraft.hoists(self, sim)
	sim.send_now = lifts or (uses_tools and BotCraft.wants_to_send(self, sim))
	sim.strike_now = uses_tools and BotCraft.wants_to_strike(self, sim)
	var back: bool = JobCraft.goes_back(sim) or FoeCraft.pulls_free(self, sim)
	var waits_there: bool = JobCraft.stands(sim, _busy_at) or FoeCraft.holds_still(self, sim)
	if (back or waits_there) and not _returning and not _should_return(sim):
		_path.clear()
		reel = back
		return
	if sim.send_now:
		# The next tick decides anew, with an empty bag.
		_returning = _returning and not lifts
		return
	piton = BotCraft.wants_a_piton(self, sim) and RigCraft.may_hammer(self, sim)
	dynamite = BotCraft.wants_a_blast(self, sim)
	if sim.cable_cut:
		reel = false
		_follow_or_plan(sim, true)
		return
	var tired: bool = sim.ticks - _busy_at > BORED or _refused >= REFUSALS
	if not _returning and (tired or _should_return(sim)):
		_returning = true
		gave_up = tired
		_path.clear()
	if RigCraft.presses(self, sim, _returning):
		piton = true
		reel = false
	elif _returning:
		if not HeartCraft.act(self, sim):
			reel = not HeartCraft.rests(self, sim)
		# The winch cannot move the miner (a rock in the way): walk and dig out instead.
		var waits: bool = sim.move_left > 0 or sim.pinched or not reel
		_idle_ticks = 0 if waits else _idle_ticks + 1
		if _idle_ticks > 20:
			_follow_or_plan(sim, true)
	else:
		_follow_or_plan(sim, false)
		if move == Vector2i.ZERO and not _path_is_fresh(sim):
			_returning = true
			reel = true


func _should_return(sim: MineSim) -> bool:
	if sim.carries_heart or sim.haul.item > 0 or JobCraft.is_far_enough(sim):
		return true
	return (_is_full(sim) and RigCraft.lump(self, sim).x < 0) or must_go(sim)


func _is_full(sim: MineSim) -> bool:
	if (
		HeartCraft.keeps_the_bag(self, sim)
		or BotCraft.is_at_the_door(sim)
		or JobCraft.aim(sim).x >= 0
		or JobCraft.is_breaking(sim)
	):
		return false
	return sim.cargo_count() + sim.strand.trolley_count() >= BotCraft.room_for_ore(sim)


## Everything but the bag says that it is time to go home. spare: air it wants to have left for
## something else, as a share of the tank.
func must_go(sim: MineSim, spare: float = 0.0) -> bool:
	if BotCraft.is_at_the_door(sim):
		return false
	var limit: float = minf(
		heat_limit * PatentCraft.heat_share(sim) + NERVE * float(mini(sim.empty_dives, 3)), 0.92
	)
	if sim.strand.stress > limit * 0.5 and sim.pitons_left <= 0:
		return true
	if maxf(sim.heat, sim.fray) > limit or sim.carries_strongbox:
		return true
	# What is left of a hemp rope has to last for the way back too.
	var wear: float = sim.gear.fray * sim.rope.length() * float(sim.rope.corner_count())
	if sees_the_winch and sim.fray + wear * 0.5 * (1.0 + MineCable.load_share(sim)) > 0.9:
		return true
	if sim.in_gas() and fear > 0.0:
		return true
	var way_back: float = BotCraft.way_back(sim, sees_the_winch)
	# The air of a Breathing pin stays behind with the pin.
	var drain: float = maxf(MineAir.drain(sim), sim.gear.air_drain)
	var needed: float = (way_back * reserve.x + reserve.y) * drain * caution
	return sim.air < needed + spare * float(sim.gear.air_ticks)


func _follow_or_plan(sim: MineSim, to_surface: bool) -> void:
	if _path.is_empty() or not _next_is_valid(sim):
		if _path_is_fresh(sim):
			return
		_plan(sim, to_surface)
		if not _path.is_empty():
			_planned_at = sim.cell
			_planned_tick = sim.ticks
	if _path.is_empty():
		return
	move = _path[0] - sim.cell
	if not sim.world.is_solid(_path[0].x, _path[0].y):
		_path.remove_at(0)


func _path_is_fresh(sim: MineSim) -> bool:
	return sim.cell == _planned_at and sim.ticks - _planned_tick < PATIENCE


func _next_is_valid(sim: MineSim) -> bool:
	var next: Vector2i = _path[0]
	var delta: Vector2i = next - sim.cell
	if absi(delta.x) + absi(delta.y) != 1 or sim.rock_at(next):
		return false
	var kind: int = sim.world.tile(next.x, next.y)
	return (
		kind == Tiles.EMPTY
		or Tiles.hit_damage(kind, sim.gear.drill_power + JobRules.edge(sim, kind)) > 0
	)


func _plan(sim: MineSim, to_surface: bool) -> void:
	_path.clear()
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	var top: int = rows.x
	var bottom: int = rows.y
	var low: Vector2i = Vector2i(1, top)
	var high: Vector2i = Vector2i(MineWorld.WIDTH - 2, bottom)
	if not to_surface:
		low = Vector2i(maxi(sim.cell.x - WINDOW_X, 1), maxi(sim.cell.y - WINDOW_UP, top))
		high = Vector2i(
			mini(sim.cell.x + WINDOW_X, MineWorld.WIDTH - 2), mini(sim.cell.y + WINDOW_DOWN, bottom)
		)
		var wonder: Vector2i = RigCraft.goal(self, sim)
		wonder = BotCraft.wonder(sim) if wonder.x < 0 else wonder
		if wonder.x >= 0:
			low = low.min(wonder - Vector2i.ONE).max(Vector2i(1, top))
			high = high.max(wonder + Vector2i.ONE).min(Vector2i(MineWorld.WIDTH - 2, bottom))
	_lights = BotCraft.lights(sim)
	RigCraft.add_lumps(self, sim, _lights)
	var rush: bool = not to_surface and HeartCraft.heads_down(self, sim)
	if rush:
		low = Vector2i(1, top)
		high = Vector2i(MineWorld.WIDTH - 2, bottom)
	_flood(sim, low, high, to_surface)
	var goal: int = -1
	if to_surface:
		goal = MineWorld.index(sim.anchor.x, maxi(sim.anchor.y, 0))
		if _cost[goal] >= UNREACHED:
			goal = -1
	elif rush:
		goal = HeartCraft.goal(self, sim, _cost)
		goal = _deepest(sim, low, high) if goal < 0 else goal
	elif _is_full(sim):
		# There is no room for more ore: only the lump is worth going on for.
		goal = _lump_goal(sim)
	else:
		goal = _lump_goal(sim)
		if goal < 0:
			goal = _best_goal(sim, low, high, true)
		if goal < 0:
			# Nothing close by: look over everything the cable can reach.
			low = Vector2i(1, top)
			high = Vector2i(MineWorld.WIDTH - 2, bottom)
			_flood(sim, low, high, false)
			goal = _best_goal(sim, low, high, false)
	if goal < 0:
		return
	var at: int = goal
	var start: int = MineWorld.index(sim.cell.x, sim.cell.y)
	var guard: int = 0
	while at != start and at >= 0 and guard < 400:
		guard += 1
		_path.push_front(Vector2i(at % MineWorld.WIDTH, at / MineWorld.WIDTH))
		at = _from[at]
	if to_surface and sim.anchor == MineSim.ANCHOR:
		_path.append(Vector2i(MineWorld.SHAFT_X, MineWorld.SURFACE_ROW))


## The lump he set out for, when his cable gets him there. -1 for none.
func _lump_goal(sim: MineSim) -> int:
	var lump: Vector2i = RigCraft.lump(self, sim)
	var goal: int = MineWorld.index(lump.x, lump.y) if lump.x >= 0 else -1
	return goal if goal >= 0 and _cost[goal] < UNREACHED else -1


## Cheapest way to every cell of the window, in ticks of work, limited by the cable.
func _flood(sim: MineSim, low: Vector2i, high: Vector2i, ignore_cable: bool) -> void:
	_cost.fill(UNREACHED)
	_prices.fill(UNREACHED)
	_waiting.fill(0)
	var start: int = MineWorld.index(sim.cell.x, sim.cell.y)
	_cost[start] = 0
	_from[start] = -1
	_steps[start] = 0
	var reach: float = MineCable.limit(sim) * (1.0 + sim.gear.stretch * stretch_use)
	var slack: float = reach - sim.cable_used() - 0.6
	var hall: bool = sim.anchor != MineSim.ANCHOR
	var base_end: int = MineHalls.base_end(sim.anchor)
	var nets: bool = not sim.rigging.is_empty() and not sim.cable_cut
	var queue: Array[int] = [start]
	var head: int = 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		_waiting[at] = 0
		var x: int = at % MineWorld.WIDTH
		var y: int = at / MineWorld.WIDTH
		for dir: Vector2i in MineSim.DIRS:
			var nx: int = x + dir.x
			var ny: int = y + dir.y
			if nx < low.x or nx > high.x or ny < low.y or ny > high.y:
				continue
			var rail: bool = nets and sim.rigging.is_rail(Vector2i(nx, ny))
			if not ignore_cable and float(_steps[at] + 1) > slack and not rail:
				continue
			# Ore next to the lower winch: going there is a visit to the base, not a dive.
			if not ignore_cable and hall and absi(nx - sim.anchor.x) <= 1 and ny < base_end:
				continue
			var next: int = ny * MineWorld.WIDTH + nx
			var price: int = _prices[next]
			if price == UNREACHED:
				price = _price(sim, nx, ny)
				_prices[next] = price
			if price >= 0 and _cost[at] + price < _cost[next]:
				_cost[next] = _cost[at] + price
				_from[next] = at
				# The ring goes with him along a line: no cable runs out there.
				_steps[next] = 0 if rail else _steps[at] + 1
				if _waiting[next] == 0:
					_waiting[next] = 1
					queue.append(next)


## Ticks to get into a cell, -1 when the bot cannot or will not go there.
func _price(sim: MineSim, x: int, y: int) -> int:
	var kind: int = sim.world.tile(x, y)
	var price: int = sim.gear.walk_ticks + JobCraft.toll(sim, x)
	if kind != Tiles.EMPTY:
		var hit: int = Tiles.hit_damage(kind, sim.gear.drill_power + JobRules.edge(sim, kind))
		if hit <= 0 or Tiles.hp(kind) <= 0:
			return -1
		price += ceili(float(Tiles.hp(kind)) / float(hit)) * MineSim.HIT_TICKS
		if kind == Tiles.GAS and not sim.gear.gas_proof:
			price += int(600.0 * fear)
	if Tiles.falls(sim.world.tile(x, y - 1)):
		price += int(500.0 * fear)
	if sim.gas.has(y * MineWorld.WIDTH + x) and not sim.gear.gas_proof:
		price += int(400.0 * fear)
	if sim.rock_at(Vector2i(x, y)) or HeartCraft.shuns(self, sim, x, y):
		return -1
	if kind == Tiles.MAGMA or sim.lava.has(y * MineWorld.WIDTH + x):
		price += int(900.0 * fear)
	elif kind == Tiles.HOTROCK or sim.jets.has(y * MineWorld.WIDTH + x):
		price += 60
	elif (y >= MineWorld.KILN_ROW or sim.world.nature > 0) and sees_the_winch:
		if BotCraft.is_magnetic(sim, x, y):
			price += int(30.0 * maxf(sim.gear.grip, 1.0))
		if sim.world.beside(x, y, Tiles.GLAND):
			price += int(60.0 * sim.gear.acid_rate)
	if sim.has_nests and fear > 0.0 and sim.world.beside(x, y, Tiles.NEST):
		price += 60
	return price


## Which of the two relics on offer it takes: 0 or 1, see RelicTaste.
static func pick(sim: MineSim) -> int:
	var first: float = RelicTaste.of(sim.offer[0], sim)
	return 1 if sim.offer.size() > 1 and RelicTaste.of(sim.offer[1], sim) > first else 0


## The reachable cell worth the most per tick of work, or the deepest one when there is
## nothing to collect. -1 when the bot should go home.
func _best_goal(sim: MineSim, low: Vector2i, high: Vector2i, ore_only: bool) -> int:
	var best: int = -1
	var best_score: float = 0.0
	for y: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			var at: int = y * MineWorld.WIDTH + x
			if _cost[at] >= UNREACHED or _cost[at] == 0:
				continue
			var worth: float = _worth(sim, x, y)
			if worth > 0.0:
				var score: float = worth / (float(_cost[at]) + 40.0)
				if score > best_score:
					best_score = score
					best = at
	if best >= 0 or ore_only:
		return best
	return _deepest(sim, low, high)


## The cell furthest down that is not too far off the middle, -1 when there is none.
func _deepest(sim: MineSim, low: Vector2i, high: Vector2i) -> int:
	var deepest: int = -1
	var deepest_score: float = -1000000.0
	for y: int in range(maxi(low.y, sim.cell.y + 1), high.y + 1):
		for x: int in range(low.x, high.x + 1):
			var at: int = y * MineWorld.WIDTH + x
			if _cost[at] >= UNREACHED or _cost[at] == 0:
				continue
			var down: float = (
				float(y - sim.cell.y) * 30.0
				- float(_cost[at]) * 0.25
				- float(absi(x - MineWorld.SHAFT_X)) * 6.0
			)
			if down > deepest_score:
				deepest_score = down
				deepest = at
	return deepest


func _worth(sim: MineSim, x: int, y: int) -> float:
	var kind: int = sim.world.tile(x, y)
	var ore: int = Tiles.ore_index(kind)
	if ore >= 0:
		return float(Tiles.ORE_VALUE[ore])
	if kind == Tiles.RELIC:
		return 80.0
	var key: int = y * MineWorld.WIDTH + x
	if _lights.has(key):
		return _lights[key]
	if kind == Tiles.EMPTY and BotCraft.opens_a_skin(sim, Vector2i(x, y)):
		return BotCraft.SKIN
	if sim.items.has(key):
		return BotCraft.worth_of(self, sim, sim.items[key])
	if sim.drops.has(key):
		return BotCraft.worth_of_pile(sim.drops[key])
	return 0.0
