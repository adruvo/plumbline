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
	BEAT,
	HEAL,
	GLAND_WARN,
	GLAND_BURST,
	VALVE_WARN,
	VALVE_SHUT,
	PINCHED,
	HEART_TAKEN,
	HEART_LOST,
	STRAIN_WARN,
	OFFER,
	ROOTED,
	CRACK_WARN,
	CRACKED,
	GNAW_WARN,
	GNAWED,
	PIN_TORN,
	ORDER_DONE,
	ORDER_LOST,
	KNOCK,
	HAUL,
	HAUL_HOME,
	RIFT,
	TALE,
	HUNTER,
}

const HIT_TICKS: int = 9
const WOBBLE_TICKS: int = 40
const FALL_TICKS: int = 5
const FUSE_TICKS: int = 150
const GAS_TICKS: int = 480
const GAS_CELLS: int = 12
const GAS_DRAIN: float = 5.0
const ROCK_AIR_LOSS: float = 0.25
const BLAST_AIR_LOSS: float = 0.3
const SURFACE_REFILL_TICKS: float = 75.0
## Tiles from the winch that make a trip a dive, even with an empty bag.
const DIVE_REACH: int = 5
const WIN_BONUS: int = 150
## Paid for breaking the gate under the Kiln, and the lock under the Magnet Vault.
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
## Reaching this layer ends the descent as a win: 3 in the demo and the daily dig. See
## DemoRules for the goals behind the last layer, the heart and the endless mine.
var goal_layer: int = DemoRules.LAST_LAYER
## Shift of this mine, 0 to ShiftTable.LAST: every one adds a rule.
var shift: int = 0

## The order that came with the chart of this mine, see OrderTable.
var order: int = OrderTable.NONE
## How many of the closed relics lie in chests, see RelicTable.FIRST_CLOSED.
var relics_open: int = RelicTable.COUNT - RelicTable.FIRST_CLOSED
## The two relics of an open chest while the miner makes up his mind.
var offer: PackedInt32Array = PackedInt32Array()
## Which of them he takes when the mine goes on, PaidHelp.BOTH for both.
var offer_pick: int = 0
var strand: MineStrand = MineStrand.new()
var has_nests: bool = false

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
## Lower winches that run: the Ember Hall, the Iron Hall, the Living Hall.
var stations: int = 0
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
## Cable the worn drum ate since the last hall, see ShiftTable.
var drum_loss: float = 0.0
## Rows above the first one of this grid, and number of the round, in an endless mine.
var depth_offset: int = 0
var round_number: int = 0
## The broken end that still hangs from the winch after a cut, null when there is none.
var stump: CableRope
var carries_strongbox: bool = false
## What the first trips of a new player bring, nothing in any other mine.
var first: FirstDives = FirstDives.new()
## What the later trips bring, see TaleTable.
var tales: MineTales = MineTales.new()
var log: TripLog = TripLog.new()
## The heart hangs on the cable, and how close that is to parting: 0 slack .. 1 gone.
var carries_heart: bool = false
## Set by the player who ends a dive, from any place: the air runs out in the next tick.
var gives_up: bool = false
var tension: float = 0.0
var heart_home: Vector2i = ANCHOR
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
## See MineFluids._is_calm: changes of the rock, cells of water, rounds without a move.
var water_rest: Vector3i = Vector3i.ZERO
var lava: Dictionary[int, int] = {}
var lava_volume: int = 0
var vents: Array[Vector2i] = []
## Cells full of steam right now.
var jets: Dictionary[int, int] = {}
var pulses: Array[Vector2i] = []
## Holes in the Living Rock that want to close, with the beats they have been open.
var scars: Dictionary[int, int] = {}
var glands: Array[Vector2i] = []
## How far glands that felt the cable have swollen, see MineLiving.
var swell: Dictionary[int, int] = {}
var valves: Array[Vector2i] = []
## A shut valve holds the cable: no winch, and no more cable either.
var pinched: bool = false
## Cells where the cable lies beside hot rock, and beside magnet rock.
var hot_cells: Array[Vector2i] = []
var held_cells: Array[Vector2i] = []
var events: Array[Vector4i] = []
## Cells whose look changed since the view last cleared this list.
var dirty_cells: Array[Vector2i] = []
var light_dirty: bool = true
## Nobody looks: careers of the bot skip the light, it costs more than all the rules.
var blind: bool = false
## Ticks until the drill can bite again.
var dig_cooldown: int = 0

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
	vents = world.cells_of(Tiles.VENT)
	pulses = world.cells_of(Tiles.PULSE)
	glands = world.cells_of(Tiles.GLAND)
	valves = world.valves.duplicate()
	has_nests = world.tiles.has(Tiles.NEST)
	heart_home = world.heart
	restock()
	MineItems.survey(self)
	light.update(world, cell, gear.lamp_radius)


## Advances one tick. move is one of the four directions or zero.
func step(move: Vector2i, reel: bool, use_piton: bool, use_dynamite: bool) -> void:
	events.clear()
	if state != State.PLAYING:
		return
	MineItems.take_offer(self, offer_pick)
	ticks += 1
	dig_cooldown = maxi(dig_cooldown - 1, 0)
	MineHazards.update(self)
	MineFluids.update(self)
	MineMagnets.update(self)
	MineLiving.update(self)
	MineHeart.update(self)
	MineShift.update(self)
	FirstDives.update(self)
	TaleRules.update(self)
	MineCable.update_heat(self)
	strand.update(self)
	OrderRules.update(self)
	MineAir.update(self)
	log.update(self)
	if state != State.PLAYING:
		return
	if move_left > 0:
		move_left -= 1
		if move_left == 0:
			_arrive()
	if move_left == 0 and state == State.PLAYING and not dragged:
		_act(move, reel, use_piton, use_dynamite)
	if light_dirty and not blind:
		light_dirty = false
		light.update(world, cell, gear.lamp_radius)
		if cable == CableTable.GLASS and not cable_cut:
			light.shine(rope.cells())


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


## Starts the descent at a lower winch that already runs, counted from 1.
func begin_at_station(number: int = 1) -> void:
	stations = number
	deepest_layer = 2 + number
	cell = MineWorld.STATIONS[number - 1]
	prev_cell = cell
	max_depth = depth()
	MineCable.restring(self, cell)
	MineTales.move(self)
	light.update(world, cell, gear.lamp_radius)


## Rows below the surface, 0 on the surface.
func depth() -> int:
	return maxi(cell.y + 1, 0) + depth_offset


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


func _act(move: Vector2i, reel: bool, use_piton: bool, use_dynamite: bool) -> void:
	reeling = false
	if use_piton:
		MineDig.place_piton(self)
	if use_dynamite:
		MineDig.place_bomb(self)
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
	MineDig.push(self, target)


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
	if rock_at(target) or MineLiving.blocks(self, target):
		return false
	var ticks_needed: int = gear.walk_ticks
	if cable_cut:
		ticks_needed = ceili(float(ticks_needed) * CableTable.CLIMB[cable])
	else:
		var moved: CableRope = rope.duplicate_rope()
		moved.move_end(target)
		var length: float = MineCable.used(self, moved)
		var too_far: bool = length > MineCable.reach(self) + 0.001 or pinched or carries_heart
		if too_far and length > cable_used():
			if ticks - _last_taut_tick >= TAUT_REPEAT_TICKS:
				_last_taut_tick = ticks
				emit(Ev.TAUT, cell)
			return false
		var runs_out: bool = moved.length() > rope.length()
		grip = length - moved.length()
		rope = moved
		peak("bends_peak", rope.total_corners())
		if rope.points.size() == 1:
			peak("plumb", target.y - anchor.y)
		ticks_needed += MineCable.drag(self, length, target - cell)
		if carries_heart:
			ticks_needed = ceili(float(ticks_needed) * MineHeart.SLOW)
		if runs_out:
			MineCable.wear(self)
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
	if not cable_cut:
		MineDig.take_piton(self)
	MineCable.try_splice(self)
	if at_base():
		MineHalls.arrive(self)
	var layer: int = MineWorld.layer_of(cell.y) if cell.y >= 0 else 0
	if layer > deepest_layer:
		deepest_layer = layer
		emit(Ev.LAYER, cell, layer)
		if layer >= 4:
			count("gate" if layer == 4 else "lock")
		if layer >= goal_layer:
			win(WIN_BONUS if layer == 3 else (GATE_BONUS if layer == 4 else CORE_BONUS))
			return
	if goal_layer > 3:
		MineHalls.enter(self)


## The descent is over and won: sells the bag and pays the bonus.
func win(bonus: int) -> void:
	MineItems.sell(self)
	banked += bonus
	state = State.WON
	emit(Ev.WIN, cell, bonus)


func break_tile(target: Vector2i, by_miner: bool) -> void:
	MineDig.break_tile(self, target, by_miner)


## One cell back along the cable. The cable runs over every bend and saws at it.
func _reel_step() -> bool:
	if pinched:
		if ticks - _last_taut_tick >= TAUT_REPEAT_TICKS:
			_last_taut_tick = ticks
			emit(Ev.PINCHED, cell)
		return false
	var ticks_needed: int = MineCable.reel_ticks(self)
	var shorter: CableRope = MineCable.pulled(self, rope)
	if shorter == null and MineDig.take_piton(self):
		shorter = MineCable.pulled(self, rope)
	if shorter == null:
		return false
	MineCable.whip(self)
	var target: Vector2i = shorter.end_cell()
	rope = shorter
	ticks_needed += strand.uproot(self)
	grip = MineMagnets.grip(self, rope)
	facing = target - cell
	reeling = true
	_start_move(target, ticks_needed)
	emit(Ev.REEL, cell)
	MineCable.saw(self)
	MineCable.wear(self)
	return true


## Returns false when the sheath took the hit and the cable holds.
func cut_cable(at: Vector2i) -> bool:
	if sheath_left > 0:
		sheath_left -= 1
		emit(Ev.SHEATH, at)
		return false
	if gear.has_relic(RelicTable.SHEARPIN) and rope.tear_piton():
		emit(Ev.PIN_TORN, at)
		return false
	count("cuts")
	if shift >= ShiftTable.SHORT_CABLE:
		cut_loss = minf(cut_loss + ShiftTable.CUT_LOSS, ShiftTable.CUT_LOSS_MOST)
	MineHeart.drop(self)
	FirstDives.drop(self)
	MineCable.keep_stump(self, at)
	cable_cut = true
	reeling = false
	strand.drop_trolley(self)
	rope.reset(anchor)
	emit(Ev.CUT, at)
	if cargo_count() > 0 and cell.y >= 0 and not gear.has_relic(RelicTable.KNIFE):
		for ore: int in Tiles.ORE_COUNT:
			if cargo[ore] > 0:
				MineItems.add_drop(self, cell, ore, cargo[ore])
		cargo.fill(0)
		emit(Ev.STRANDED, cell)
	return true
