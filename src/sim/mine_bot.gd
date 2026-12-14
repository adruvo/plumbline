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
## Ticks it waits for a way that was open a moment ago.
const PATIENCE: int = 12
const SHOP_WEIGHTS: Dictionary[StringName, float] = {
	UpgradeTable.CABLE: 0.55,
	UpgradeTable.DRILL: 0.8,
	UpgradeTable.TANK: 0.9,
	UpgradeTable.BAG: 0.8,
	UpgradeTable.LAMP: 3.0,
	UpgradeTable.WINCH: 1.3,
	UpgradeTable.GREASE: 2.2,
	UpgradeTable.BOOTS: 1.6,
	UpgradeTable.PITONS: 4.0,
	UpgradeTable.DYNAMITE: 3.5,
	UpgradeTable.SCANNER: 4.0,
	UpgradeTable.SHEATH: 4.0,
	UpgradeTable.JACKET: 1.5,
	UpgradeTable.BEACON: 6.0,
	UpgradeTable.SURVEY: 7.0,
}

## How much the bot likes each relic, in the order of RelicTable.
const RELIC_TASTE: PackedFloat32Array = [
	5.0,
	6.0,
	7.0,
	6.0,
	3.0,
	4.0,
	4.0,
	3.0,
	3.0,
	6.0,
	2.0,
	5.0,
	4.0,
	2.0,
	4.0,
	5.0,
	4.0,
	5.0,
	4.0,
	5.0,
	5.0,
	6.0,
	5.0,
	4.0,
	6.0,
	6.0,
	2.0,
	5.0,
	4.0,
	6.0
]

var move: Vector2i = Vector2i.ZERO
var reel: bool = false
var piton: bool = false
var dynamite: bool = false
## How bold the bot is with its air: 1.0 is careful, lower values cut it closer.
var caution: float = 1.0
## Cable heat at which it turns back.
var heat_limit: float = 0.62
## Spare share of the way home, and spare ticks on top.
var reserve: Vector2 = Vector2(1.3, 150.0)
## Share of the danger it sees in loose rock, gas and lava.
var fear: float = 1.0
var sees_the_winch: bool = true
## Share of the stretch of a spring line it uses.
var stretch_use: float = 0.5
## Strain at which it lets the cable rest while the heart hangs on it.
var strain_limit: float = 0.62

var _path: Array[Vector2i] = []
## Where and when it planned last: something in the way there is waited for, not planned
## around again every tick.
var _planned_at: Vector2i = Vector2i(-9, -9)
var _planned_tick: int = -1000
var _returning: bool = false
var _resting: bool = false
var _idle_ticks: int = 0
## When it last broke a tile or stood at a winch.
var _busy_at: int = 0
var _cost: PackedInt32Array = PackedInt32Array()
var _from: PackedInt32Array = PackedInt32Array()
var _steps: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	var size: int = MineWorld.WIDTH * MineWorld.HEIGHT
	_cost.resize(size)
	_from.resize(size)
	_steps.resize(size)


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
			var price: float = float(profile.next_cost(id)) * SHOP_WEIGHTS[id]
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
		sim.offer_pick = pick(sim)
	for event: Vector4i in sim.events:
		if event.x == MineSim.Ev.BREAK:
			_busy_at = sim.ticks
	if sim.move_left > 1 or sim.state != MineSim.State.PLAYING:
		return
	if sim.at_base():
		_busy_at = sim.ticks
		_returning = false
		reel = false
		_path.clear()
		if sim.cell.x != MineWorld.SHAFT_X:
			move = Vector2i(signi(MineWorld.SHAFT_X - sim.cell.x), 0)
		else:
			move = Vector2i.DOWN
		return
	piton = _wants_a_piton(sim)
	if sim.cable_cut:
		reel = false
		_follow_or_plan(sim, true)
		return
	if not _returning and (sim.ticks - _busy_at > BORED or _should_return(sim)):
		_returning = true
		_path.clear()
	if _returning:
		reel = not _rests(sim)
		# The winch cannot move the miner (a rock in the way): walk and dig out instead.
		var waits: bool = sim.move_left > 0 or sim.pinched or not reel
		_idle_ticks = 0 if waits else _idle_ticks + 1
		if _idle_ticks > 20:
			_follow_or_plan(sim, true)
		return
	_follow_or_plan(sim, false)
	if move == Vector2i.ZERO and not _path_is_fresh(sim):
		_returning = true
		reel = true


## Lets the cable rest between pulls at the heart.
func _rests(sim: MineSim) -> bool:
	if sim.tension > strain_limit:
		_resting = true
	elif sim.tension < strain_limit * 0.35:
		_resting = false
	return _resting


func _should_return(sim: MineSim) -> bool:
	if sim.carries_heart:
		return true
	if sim.strand.stress > heat_limit * 0.5 and sim.pitons_left <= 0:
		return true
	if maxf(sim.heat, sim.fray) > heat_limit or sim.carries_strongbox:
		return true
	# What is left of a hemp rope has to last for the way back too.
	var wear: float = sim.gear.fray * sim.rope.length() * float(sim.rope.corner_count())
	if sees_the_winch and sim.fray + wear * 0.5 * (1.0 + MineCable.load_share(sim)) > 0.9:
		return true
	if sim.cargo_count() >= sim.gear.bag_size:
		return true
	if sim.in_gas() and fear > 0.0:
		return true
	var per_tile: int = sim.gear.reel_ticks(0)
	if sees_the_winch:
		per_tile = MineCable.reel_ticks(sim)
	var way_back: float = sim.rope.length() * float(per_tile)
	if sees_the_winch and not sim.valves.is_empty() and sim.cell.y >= MineWorld.LAYER5_ROW:
		# Every valve above can hold the winch once.
		way_back += float(MineLiving.VALVE_SHUT) * 2.0
	var needed: float = (way_back * reserve.x + reserve.y) * MineAir.drain(sim) * caution
	return sim.air < needed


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
	return kind == Tiles.EMPTY or Tiles.hit_damage(kind, sim.gear.drill_power) > 0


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
	_flood(sim, low, high, to_surface)
	var goal: int = -1
	if to_surface:
		goal = MineWorld.index(sim.anchor.x, maxi(sim.anchor.y, 0))
		if _cost[goal] >= UNREACHED:
			goal = -1
	else:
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


## Cheapest way to every cell of the window, in ticks of work, limited by the cable.
func _flood(sim: MineSim, low: Vector2i, high: Vector2i, ignore_cable: bool) -> void:
	_cost.fill(UNREACHED)
	var start: int = MineWorld.index(sim.cell.x, sim.cell.y)
	_cost[start] = 0
	_from[start] = -1
	_steps[start] = 0
	var reach: float = MineCable.limit(sim) * (1.0 + sim.gear.stretch * stretch_use)
	var slack: float = reach - sim.cable_used() - 0.6
	var hall: bool = sim.anchor != MineSim.ANCHOR
	var base_end: int = sim.anchor.y + 3
	var queue: Array[int] = [start]
	var head: int = 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		var x: int = at % MineWorld.WIDTH
		var y: int = at / MineWorld.WIDTH
		for dir: Vector2i in MineSim.DIRS:
			var nx: int = x + dir.x
			var ny: int = y + dir.y
			if nx < low.x or nx > high.x or ny < low.y or ny > high.y:
				continue
			if not ignore_cable and float(_steps[at] + 1) > slack:
				continue
			# Ore next to the lower winch: going there is a visit to the base, not a dive.
			if not ignore_cable and hall and absi(nx - sim.anchor.x) <= 1 and ny < base_end:
				continue
			var price: int = _price(sim, nx, ny)
			if price < 0:
				continue
			var next: int = ny * MineWorld.WIDTH + nx
			if _cost[at] + price < _cost[next]:
				_cost[next] = _cost[at] + price
				_from[next] = at
				_steps[next] = _steps[at] + 1
				queue.append(next)


## Ticks to get into a cell, -1 when the bot cannot or will not go there.
func _price(sim: MineSim, x: int, y: int) -> int:
	var kind: int = sim.world.tile(x, y)
	var price: int = sim.gear.walk_ticks
	if kind != Tiles.EMPTY:
		var hit: int = Tiles.hit_damage(kind, sim.gear.drill_power)
		if hit <= 0 or Tiles.hp(kind) <= 0:
			return -1
		price += ceili(float(Tiles.hp(kind)) / float(hit)) * MineSim.HIT_TICKS
		if kind == Tiles.GAS and not sim.gear.gas_proof:
			price += int(600.0 * fear)
	if Tiles.falls(sim.world.tile(x, y - 1)):
		price += int(500.0 * fear)
	if sim.gas.has(y * MineWorld.WIDTH + x) and not sim.gear.gas_proof:
		price += int(400.0 * fear)
	if sim.rock_at(Vector2i(x, y)):
		return -1
	if kind == Tiles.MAGMA or sim.lava.has(y * MineWorld.WIDTH + x):
		price += int(900.0 * fear)
	elif kind == Tiles.HOTROCK or sim.jets.has(y * MineWorld.WIDTH + x):
		price += 60
	elif (y >= MineWorld.KILN_ROW or sim.world.nature > 0) and sees_the_winch:
		if _is_magnetic(sim, x, y):
			price += int(30.0 * maxf(sim.gear.grip, 1.0))
		if sim.world.beside(x, y, Tiles.GLAND):
			price += int(60.0 * sim.gear.acid_rate)
	if sim.has_nests and fear > 0.0 and sim.world.beside(x, y, Tiles.NEST):
		price += 60
	return price


## A brittle cable is pinned before it has too many bends, and whoever found a relic about
## pitons uses them too.
func _wants_a_piton(sim: MineSim) -> bool:
	if sim.pitons_left <= 0 or _returning or sim.cable_cut:
		return false
	if not sees_the_winch:
		# He does not count bends, but he hears the cable crack.
		return sim.strand.stress >= MineStrand.CRACK_WARN
	var bends: int = sim.rope.corner_count()
	if sim.gear.brittle > 0 and bends >= sim.gear.brittle:
		return true
	if sim.gear.has_relic(RelicTable.PULLEY) and sim.cable_left() < 12.0:
		return sim.rope.last_corner() >= 0 and bends > 0
	return sim.gear.has_relic(RelicTable.SHEARPIN) and bends >= 3


## Which of the two relics on offer it takes: 0 or 1. A plain list of what helps a miner
## who digs for ore and winds his cable in, moved by his cable.
static func pick(sim: MineSim) -> int:
	var best: int = 0
	var best_worth: float = -1.0
	for at: int in sim.offer.size():
		var worth: float = taste(sim.offer[at], sim.gear.cable)
		if worth > best_worth:
			best_worth = worth
			best = at
	return best


static func taste(relic: int, cable: int) -> float:
	var worth: float = RELIC_TASTE[relic]
	match relic:
		RelicTable.WORM, RelicTable.BEADS:
			worth += 2.0 if cable == CableTable.ROOT else 0.0
		RelicTable.PULLEY, RelicTable.SHEARPIN, RelicTable.AIRPIN:
			worth += 2.0 if cable == CableTable.GLASS else 0.0
		RelicTable.COIL, RelicTable.HOTWIRE:
			worth += 2.0 if CableTable.HEAT[cable] > 1.1 else 0.0
		RelicTable.SAW, RelicTable.HARVEST:
			worth += 1.0 if CableTable.SAW[cable] > 1 else 0.0
		RelicTable.PLUMB:
			worth += 1.0 if CableTable.STRETCH[cable] > 0.0 else 0.0
	return worth


static func _is_magnetic(sim: MineSim, x: int, y: int) -> bool:
	return sim.world.beside(x, y, Tiles.MAGNET) or sim.world.beside(x, y, Tiles.SPARK)


## The reachable cell worth the most per tick of work, or the deepest one when there is
## nothing to collect. -1 when the bot should go home.
func _best_goal(sim: MineSim, low: Vector2i, high: Vector2i, ore_only: bool) -> int:
	var best: int = -1
	var best_score: float = 0.0
	var deepest: int = -1
	var deepest_score: float = -1000000.0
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
			if y > sim.cell.y:
				var down: float = (
					float(y - sim.cell.y) * 30.0
					- float(_cost[at]) * 0.25
					- float(absi(x - MineWorld.SHAFT_X)) * 6.0
				)
				if down > deepest_score:
					deepest_score = down
					deepest = at
	if best >= 0 or ore_only:
		return best
	return deepest


func _worth(sim: MineSim, x: int, y: int) -> float:
	var kind: int = sim.world.tile(x, y)
	var ore: int = Tiles.ore_index(kind)
	if ore >= 0:
		return float(Tiles.ORE_VALUE[ore])
	if kind == Tiles.RELIC:
		return 80.0
	var key: int = y * MineWorld.WIDTH + x
	if sim.items.has(key):
		match sim.items[key]:
			RoomTable.Item.HEART:
				return 0.0 if sim.cable_cut else 9000.0
			RoomTable.Item.STRONGBOX:
				return 2000.0
		return 120.0
	if sim.drops.has(key):
		var pile: PackedInt32Array = sim.drops[key]
		var total: float = 0.0
		for index: int in Tiles.ORE_COUNT:
			total += float(pile[index] * Tiles.ORE_VALUE[index])
		return total
	return 0.0
