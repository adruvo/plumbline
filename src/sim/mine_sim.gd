class_name MineSim
extends RefCounted
## One descent: the miner on the cable, digging, air, cargo, hazards and the surface.
## Pure rules. The view calls step() once per fixed tick and reads the state and events.

enum State { PLAYING, LOST, WON }

## Event kinds. Every event is Vector4i(kind, x, y, value).
enum Ev {
	DIG_HIT,
	DIG_BLOCKED,
	BREAK,
	ORE,
	BAG_FULL,
	STEP,
	TAUT,
	REEL,
	PITON_SET,
	PITON_TAKEN,
	BOMB_SET,
	BOOM,
	WOBBLE,
	ROCK_START,
	ROCK_LAND,
	ROCK_HIT,
	CUT,
	SHEATH,
	STRANDED,
	GAS,
	SOLD,
	SURFACE,
	RELIC,
	PICKUP,
	BLACKOUT,
	WIN,
	LAYER,
	CABLE_BACK,
	SAW,
	SAWN,
	SPLICE,
	HEAT_WARN,
	BURN,
	LAVA,
	HARDEN,
	VENT_WARN,
	VENT,
	SCALD,
	ITEM,
	ROOM,
	STATION,
	RESCUE,
	SHATTER,
	RECOIL,
	PULSE_WARN,
	PULSE,
	PULSE_HIT,
	SPARK,
	GRIPPED,
	FRAY_WARN,
	FRAYED,
	SPILL,
	QUAKE_WARN,
	QUAKE,
}

const HIT_TICKS: int = 9
const WOBBLE_TICKS: int = 40
const FALL_TICKS: int = 5
const FUSE_TICKS: int = 150
const GAS_TICKS: int = 480
const GAS_CELLS: int = 12
const GAS_DRAIN: float = 5.0
const CUT_SLOWDOWN: float = 1.6
const ROCK_AIR_LOSS: float = 0.25
const BLAST_AIR_LOSS: float = 0.3
const SURFACE_REFILL_TICKS: float = 75.0
## Tiles from the winch that make a trip a dive, even with an empty bag.
const DIVE_REACH: int = 5
const WIN_BONUS: int = 150
## Paid for breaking the gate under the Kiln, and for the lock under the Magnet Vault.
const GATE_BONUS: int = 600
const CORE_BONUS: int = 2500
const WATER_SLOWDOWN: float = 1.6
const WATER_DRAIN: float = 2.0
const TAUT_REPEAT_TICKS: int = 24
const DIRS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
const ANCHOR: Vector2i = Vector2i(MineWorld.SHAFT_X, MineWorld.SURFACE_ROW)

var world: MineWorld
var rope: CableRope
var light: LightField = LightField.new()
var gear: Loadout
var levels: Dictionary = {}
var relics: PackedInt32Array = PackedInt32Array()
## Cable type of this mine, see CableTable.
var cable: int = CableTable.LINE
var rng: SimRng
## Reaching this layer ends the descent as a win: 3 in the demo and the daily dig.
var goal_layer: int = DemoRules.LAST_LAYER
## Shift of this mine, 0 to ShiftTable.LAST: every one adds a rule.
var shift: int = 0

var state: State = State.PLAYING
var ticks: int = 0
var cell: Vector2i = ANCHOR
var prev_cell: Vector2i = ANCHOR
var facing: Vector2i = Vector2i.DOWN
var move_left: int = 0
var move_total: int = 1
var reeling: bool = false
var air: float = 0.0
var cargo: PackedInt32Array = PackedInt32Array()
var pitons_left: int = 0
var dynamite_left: int = 0
var sheath_left: int = 0
var cable_cut: bool = false
var banked: int = 0
var max_depth: int = 0
var dives: int = 0
var deepest_layer: int = 0
var ore_streak: int = 0
## The winch the cable runs to: the surface, or the station in the Ember Hall.
var anchor: Vector2i = ANCHOR
## Lower winches that run: 1 in the Ember Hall, 2 with the one in the Iron Hall.
var stations: int = 0
var station_open: bool:
	get:
		return stations > 0
## 0 cold .. 1 burns through.
var heat: float = 0.0
## 0 new .. 1 parts at a bend. Only a hemp rope wears out.
var fray: float = 0.0
## Tiles of cable that magnet rock holds on to.
var grip: float = 0.0
## A pulse stone has the miner: no step and no winch of his own.
var dragged: bool = false
## The bag was already shaken on this stretch of the spring line.
var whipped: bool = false
var last_pulse_hit: int = -1000
## How far from the winch the miner has been since he last stood at it.
var away: int = 0
var spare_cable: float = 0.0
var splice_loss: float = 0.0
## Cable lost to cuts for the rest of the mine, see ShiftTable.
var cut_loss: float = 0.0
## The broken end that still hangs from the winch after a cut, null when there is none.
var stump: CableRope
var carries_strongbox: bool = false
var bell_used: bool = false
## Counters for contracts and stats: cuts, sawn, rooms, relics, ore_0, heat_peak and so on.
var tally: Dictionary[String, int] = {}
## Dives in a row that came back with nothing to sell: the mine is picked clean in reach.
var empty_dives: int = 0

var damage: Dictionary[int, int] = {}
var drops: Dictionary[int, PackedInt32Array] = {}
var gas: Dictionary[int, int] = {}
var bombs: Array[Vector3i] = []
var wobbles: Array[Vector3i] = []
var rocks: Array[Vector4i] = []
var rooms: Array[Vector4i] = []
var items: Dictionary[int, int] = {}
var water: Dictionary[int, int] = {}
var lava: Dictionary[int, int] = {}
var lava_volume: int = 0
var vents: Array[Vector2i] = []
## Cells full of steam right now.
var jets: Dictionary[int, int] = {}
var pulses: Array[Vector2i] = []
## Cells where the cable lies beside hot rock, and beside magnet rock.
var hot_cells: Array[Vector2i] = []
var held_cells: Array[Vector2i] = []
var events: Array[Vector4i] = []
## Cells whose look changed since the view last cleared this list.
var dirty_cells: Array[Vector2i] = []
var light_dirty: bool = true

var _dig_cooldown: int = 0
var _last_taut_tick: int = -1000
var _hang_ticks: int = 0


func _init(
	world_seed: int = 0,
	upgrade_levels: Dictionary = {},
	mine: MineWorld = null,
	cable_type: int = CableTable.LINE,
	shift_number: int = 0
) -> void:
	shift = shift_number
	world = mine if mine != null else MineWorld.generate(world_seed)
	cable = cable_type
	rng = SimRng.new(world_seed ^ 0x5EED)
	rope = CableRope.new(world, ANCHOR)
	cargo.resize(Tiles.ORE_COUNT)
	levels = upgrade_levels.duplicate()
	gear = Loadout.from_levels(levels, relics, cable, shift)
	air = float(gear.air_ticks)
	rooms = world.rooms.duplicate()
	items = world.items.duplicate()
	drops = world.loot.duplicate(true)
	for key: int in world.water:
		water[key] = 1
	vents = _all_of(Tiles.VENT)
	pulses = _all_of(Tiles.PULSE)
	restock()
	MineItems.survey(self)
	light.update(world, cell, gear.lamp_radius)


## Advances one tick. move is one of the four directions or zero.
func step(move: Vector2i, reel: bool, use_piton: bool, use_dynamite: bool) -> void:
	events.clear()
	if state != State.PLAYING:
		return
	ticks += 1
	_dig_cooldown = maxi(_dig_cooldown - 1, 0)
	MineHazards.update(self)
	MineFluids.update(self)
	MineMagnets.update(self)
	MineShift.update(self)
	MineCable.update_heat(self)
	MineAir.update(self)
	if state != State.PLAYING:
		return
	if move_left > 0:
		move_left -= 1
		if move_left == 0:
			_arrive()
	if move_left == 0 and state == State.PLAYING and not dragged:
		_act(move, reel, use_piton, use_dynamite)
	if light_dirty:
		light_dirty = false
		light.update(world, cell, gear.lamp_radius)


## New gear after a purchase. Refills what the surface refills.
func set_levels(upgrade_levels: Dictionary) -> void:
	levels = upgrade_levels.duplicate()
	gear = Loadout.from_levels(levels, relics, cable, shift)
	air = minf(air, float(gear.air_ticks))
	if at_base():
		restock()
	MineItems.survey(self)
	light_dirty = true


func at_surface() -> bool:
	return cell.y <= MineWorld.SURFACE_ROW


## True at a winch: on the surface, or at the station in the Ember Hall once it runs.
func at_base() -> bool:
	if at_surface():
		return true
	return MineHalls.winch_near(self) >= 0


## Starts the descent at a lower winch that already runs: 1 the Ember Hall, 2 the Iron Hall.
func begin_at_station(number: int = 1) -> void:
	stations = number
	deepest_layer = 2 + number
	cell = MineWorld.STATIONS[number - 1]
	prev_cell = cell
	max_depth = depth()
	MineCable.restring(self, cell)
	light.update(world, cell, gear.lamp_radius)


## Rows below the surface, 0 on the surface.
func depth() -> int:
	return maxi(cell.y + 1, 0)


func cargo_count() -> int:
	var total: int = 0
	for amount: int in cargo:
		total += amount
	return total


func cargo_value() -> int:
	return MineItems.value_of(self, cargo)


func cable_used() -> float:
	return 0.0 if cable_cut else rope.length() + grip


func cable_left() -> float:
	return maxf(MineCable.limit(self) - cable_used(), 0.0)


func air_fraction() -> float:
	return clampf(air / float(maxi(gear.air_ticks, 1)), 0.0, 1.0)


func in_gas() -> bool:
	return gas.has(MineWorld.index(cell.x, cell.y)) and cell.y >= 0


## Leaderboard score of the descent: what was sold plus a little for every row reached.
func score() -> int:
	return banked + max_depth * 5


## Hit points left of a tile as a share of its full strength, 1.0 when untouched.
func tile_health(x: int, y: int) -> float:
	var at: int = MineWorld.index(x, y)
	if not damage.has(at):
		return 1.0
	return float(damage[at]) / float(maxi(Tiles.hp(world.tile(x, y)), 1))


func rock_at(target: Vector2i) -> bool:
	for rock: Vector4i in rocks:
		if rock.x == target.x and rock.y == target.y:
			return true
	return false


## Time the fraction of the current move that is done, for drawing between cells.
func move_progress() -> float:
	return 1.0 - float(move_left) / float(maxi(move_total, 1))


## Adds to a counter of this descent.
func count(key: String, amount: int = 1) -> void:
	var before: int = tally.get(key, 0)
	tally[key] = before + amount


## Keeps the highest value a counter ever had.
func peak(key: String, value: int) -> void:
	var best: int = tally.get(key, 0)
	if value > best:
		tally[key] = value


func emit(kind: Ev, at: Vector2i, value: int = 0) -> void:
	events.append(Vector4i(kind, at.x, at.y, value))


func restock() -> void:
	pitons_left = maxi(gear.pitons - rope.piton_count(), 0)
	dynamite_left = gear.dynamite
	sheath_left = gear.sheath


func in_water() -> bool:
	return cell.y >= 0 and water.has(MineWorld.index(cell.x, cell.y))


func _all_of(kind: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var at: int = world.tiles.find(kind)
	while at >= 0:
		cells.append(MineWorld.cell_of(at))
		at = world.tiles.find(kind, at + 1)
	return cells


func _act(move: Vector2i, reel: bool, use_piton: bool, use_dynamite: bool) -> void:
	reeling = false
	if use_piton:
		_place_piton()
	if use_dynamite:
		_place_bomb()
	if reel and not cable_cut and cell != anchor and _reel_step():
		return
	if move == Vector2i.ZERO:
		_hang()
		return
	_hang_ticks = 0
	facing = move
	var target: Vector2i = cell + move
	if target.y < MineWorld.SURFACE_ROW or target.x < 1 or target.x > MineWorld.WIDTH - 2:
		return
	if world.is_solid(target.x, target.y):
		_dig(target)
	else:
		walk(target)


## A stretched spring line pulls the miner back when he stops pushing.
func _hang() -> void:
	if cable_cut or MineCable.strain(self, cable_used()) <= 0.0:
		_hang_ticks = 0
		return
	_hang_ticks += 1
	if _hang_ticks >= MineCable.RECOIL_TICKS:
		emit(Ev.RECOIL, cell)
		_reel_step()


## One step into an open cell, if the cable lets him. Returns false when it does not.
func walk(target: Vector2i) -> bool:
	if rock_at(target):
		return false
	var ticks_needed: int = gear.walk_ticks
	if cable_cut:
		ticks_needed = ceili(float(ticks_needed) * CUT_SLOWDOWN)
	else:
		var moved: CableRope = rope.duplicate_rope()
		moved.move_end(target)
		var length: float = MineCable.used(self, moved)
		if length > MineCable.reach(self) + 0.001 and length > cable_used():
			if ticks - _last_taut_tick >= TAUT_REPEAT_TICKS:
				_last_taut_tick = ticks
				emit(Ev.TAUT, cell)
			return false
		grip = length - moved.length()
		rope = moved
		peak("bends_peak", rope.total_corners())
		ticks_needed += MineCable.drag(self, length, target - cell)
	if target.y >= 0 and water.has(MineWorld.index(target.x, target.y)):
		ticks_needed = ceili(float(ticks_needed) * WATER_SLOWDOWN)
	_start_move(target, maxi(ticks_needed, 2))
	emit(Ev.STEP, target)
	return true


## Sets how long the step that just began takes.
func hurry(ticks_needed: int) -> void:
	move_total = ticks_needed
	move_left = ticks_needed


func _start_move(target: Vector2i, ticks_needed: int) -> void:
	prev_cell = cell
	cell = target
	move_total = maxi(ticks_needed, 1)
	move_left = move_total
	max_depth = maxi(max_depth, depth())
	light_dirty = true
	if not at_base():
		away = maxi(away, absi(cell.x - anchor.x) + absi(cell.y - anchor.y))


func _arrive() -> void:
	MineItems.arrive(self)
	if not cable_cut and rope.take_piton_at_end():
		pitons_left = mini(pitons_left + 1, gear.pitons)
		emit(Ev.PITON_TAKEN, cell)
	MineCable.try_splice(self)
	if at_base():
		MineHalls.arrive(self)
	var layer: int = MineWorld.layer_of(cell.y) if cell.y >= 0 else 0
	if layer > deepest_layer:
		deepest_layer = layer
		emit(Ev.LAYER, cell, layer)
		if layer == 4:
			count("gate")
		if layer >= goal_layer:
			_win(WIN_BONUS if layer == 3 else (GATE_BONUS if layer == 4 else CORE_BONUS))
			return
	if goal_layer > 3:
		MineHalls.enter(self)


func _win(bonus: int) -> void:
	MineItems.sell(self)
	banked += bonus
	state = State.WON
	emit(Ev.WIN, cell, bonus)


func _dig(target: Vector2i) -> void:
	if _dig_cooldown > 0:
		return
	_dig_cooldown = HIT_TICKS
	var kind: int = world.tile(target.x, target.y)
	var hit: int = Tiles.hit_damage(kind, gear.drill_power)
	if hit <= 0 or Tiles.hp(kind) <= 0:
		emit(Ev.DIG_BLOCKED, target, kind)
		return
	var at: int = MineWorld.index(target.x, target.y)
	var left: int = damage.get(at, Tiles.hp(kind)) - hit
	if left > 0:
		damage[at] = left
		dirty_cells.append(target)
		emit(Ev.DIG_HIT, target, kind)
		return
	break_tile(target, true)


func break_tile(target: Vector2i, by_miner: bool) -> void:
	var kind: int = world.tile(target.x, target.y)
	world.set_tile(target.x, target.y, Tiles.EMPTY)
	damage.erase(MineWorld.index(target.x, target.y))
	dirty_cells.append(target)
	light_dirty = true
	emit(Ev.BREAK, target, kind)
	var ore: int = Tiles.ore_index(kind)
	if ore >= 0:
		if by_miner and cargo_count() < gear.bag_size:
			cargo[ore] += 1
			ore_streak += 1
			emit(Ev.ORE, target, ore)
		else:
			MineItems.add_drop(self, target, ore, 1)
			if by_miner:
				emit(Ev.BAG_FULL, target, ore)
	elif by_miner:
		ore_streak = 0
	match kind:
		Tiles.RELIC:
			if by_miner:
				MineItems.grant_relic(self, target)
		Tiles.GAS:
			MineHazards.release_gas(self, target)
		Tiles.MAGMA:
			MineFluids.release_lava(self, target)
		Tiles.CRYSTAL:
			MineHazards.shatter_crystals(self, target)
	if not cable_cut:
		rope.relax()
	loosen_above(target)


func _place_piton() -> void:
	if pitons_left <= 0 or at_base() or cable_cut:
		return
	if rope.place_piton():
		pitons_left -= 1
		emit(Ev.PITON_SET, cell)


func _place_bomb() -> void:
	if dynamite_left <= 0 or at_base():
		return
	for bomb: Vector3i in bombs:
		if bomb.x == cell.x and bomb.y == cell.y:
			return
	dynamite_left -= 1
	bombs.append(Vector3i(cell.x, cell.y, FUSE_TICKS))
	emit(Ev.BOMB_SET, cell)


## One cell back along the cable. The cable runs over every bend and saws at it.
func _reel_step() -> bool:
	var ticks_needed: int = MineCable.reel_ticks(self)
	var shorter: CableRope = MineCable.pulled(self, rope)
	if shorter == null:
		return false
	MineCable.whip(self)
	var target: Vector2i = shorter.end_cell()
	rope = shorter
	grip = MineMagnets.grip(self, rope)
	facing = target - cell
	reeling = true
	_start_move(target, ticks_needed)
	emit(Ev.REEL, cell)
	MineCable.saw(self)
	MineCable.wear(self)
	return true


func loosen_above(opened: Vector2i) -> void:
	var above: Vector2i = opened + Vector2i.UP
	if not Tiles.falls(world.tile(above.x, above.y)) or above.y < 0:
		return
	for wobble: Vector3i in wobbles:
		if wobble.x == above.x and wobble.y == above.y:
			return
	wobbles.append(Vector3i(above.x, above.y, MineShift.wobble_ticks(self)))
	emit(Ev.WOBBLE, above)


## Returns false when the sheath took the hit and the cable holds.
func cut_cable(at: Vector2i) -> bool:
	if sheath_left > 0:
		sheath_left -= 1
		emit(Ev.SHEATH, at)
		return false
	count("cuts")
	if shift >= ShiftTable.SHORT_CABLE:
		cut_loss += ShiftTable.CUT_LOSS
	MineCable.keep_stump(self, at)
	cable_cut = true
	reeling = false
	rope.reset(anchor)
	emit(Ev.CUT, at)
	if cargo_count() > 0 and cell.y >= 0:
		for ore: int in Tiles.ORE_COUNT:
			if cargo[ore] > 0:
				MineItems.add_drop(self, cell, ore, cargo[ore])
		cargo.fill(0)
		emit(Ev.STRANDED, cell)
	return true
