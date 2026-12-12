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
const WIN_BONUS: int = 150
const TAUT_REPEAT_TICKS: int = 24
const DIRS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
const ANCHOR: Vector2i = Vector2i(MineWorld.SHAFT_X, MineWorld.SURFACE_ROW)

var world: MineWorld
var rope: CableRope
var light: LightField = LightField.new()
var gear: Loadout
var levels: Dictionary = {}
var relics: PackedInt32Array = PackedInt32Array()
var rng: SimRng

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
## Dives in a row that came back with nothing to sell: the mine is picked clean in reach.
var empty_dives: int = 0

var damage: Dictionary[int, int] = {}
var drops: Dictionary[int, PackedInt32Array] = {}
var gas: Dictionary[int, int] = {}
var bombs: Array[Vector3i] = []
var wobbles: Array[Vector3i] = []
var rocks: Array[Vector4i] = []
var events: Array[Vector4i] = []
## Cells whose look changed since the view last cleared this list.
var dirty_cells: Array[Vector2i] = []
var light_dirty: bool = true

var _dig_cooldown: int = 0
var _was_below: bool = false
var _last_taut_tick: int = -1000


func _init(world_seed: int = 0, upgrade_levels: Dictionary = {}, mine: MineWorld = null) -> void:
	world = mine if mine != null else MineWorld.generate(world_seed)
	rng = SimRng.new(world_seed ^ 0x5EED)
	rope = CableRope.new(world, ANCHOR)
	cargo.resize(Tiles.ORE_COUNT)
	levels = upgrade_levels.duplicate()
	gear = Loadout.from_levels(levels, relics)
	air = float(gear.air_ticks)
	_restock()
	light.update(world, cell, gear.lamp_radius)


## Advances one tick. move is one of the four directions or zero.
func step(move: Vector2i, reel: bool, use_piton: bool, use_dynamite: bool) -> void:
	events.clear()
	if state != State.PLAYING:
		return
	ticks += 1
	_dig_cooldown = maxi(_dig_cooldown - 1, 0)
	MineHazards.update(self)
	_update_air()
	if state != State.PLAYING:
		return
	if move_left > 0:
		move_left -= 1
		if move_left == 0:
			_arrive()
	if move_left == 0 and state == State.PLAYING:
		_act(move, reel, use_piton, use_dynamite)
	if light_dirty:
		light_dirty = false
		light.update(world, cell, gear.lamp_radius)


## New gear after a purchase. Refills what the surface refills.
func set_levels(upgrade_levels: Dictionary) -> void:
	levels = upgrade_levels.duplicate()
	gear = Loadout.from_levels(levels, relics)
	air = minf(air, float(gear.air_ticks))
	if at_surface():
		_restock()
	light_dirty = true


func at_surface() -> bool:
	return cell.y <= MineWorld.SURFACE_ROW


## Rows below the surface, 0 on the surface.
func depth() -> int:
	return maxi(cell.y + 1, 0)


func cargo_count() -> int:
	var total: int = 0
	for amount: int in cargo:
		total += amount
	return total


func cargo_value() -> int:
	return _value_of(cargo)


func cable_used() -> float:
	return 0.0 if cable_cut else rope.length()


func cable_left() -> float:
	return maxf(gear.cable_length - cable_used(), 0.0)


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


func emit(kind: Ev, at: Vector2i, value: int = 0) -> void:
	events.append(Vector4i(kind, at.x, at.y, value))


func _restock() -> void:
	pitons_left = maxi(gear.pitons - rope.piton_count(), 0)
	dynamite_left = gear.dynamite
	sheath_left = gear.sheath


func _update_air() -> void:
	if at_surface():
		air = minf(air + float(gear.air_ticks) / SURFACE_REFILL_TICKS, float(gear.air_ticks))
		return
	var drain: float = gear.air_drain
	if in_gas() and not gear.gas_proof:
		drain *= GAS_DRAIN
	air -= drain
	if air <= 0.0:
		air = 0.0
		state = State.LOST
		emit(Ev.BLACKOUT, cell)


func _act(move: Vector2i, reel: bool, use_piton: bool, use_dynamite: bool) -> void:
	reeling = false
	if use_piton:
		_place_piton()
	if use_dynamite:
		_place_bomb()
	if reel and not cable_cut and not at_surface() and _reel_step():
		return
	if move == Vector2i.ZERO:
		return
	facing = move
	var target: Vector2i = cell + move
	if target.y < MineWorld.SURFACE_ROW or target.x < 1 or target.x > MineWorld.WIDTH - 2:
		return
	if world.is_solid(target.x, target.y):
		_dig(target)
	else:
		_walk(target)


func _walk(target: Vector2i) -> void:
	if rock_at(target):
		return
	var ticks_needed: int = gear.walk_ticks
	if cable_cut:
		ticks_needed = ceili(float(ticks_needed) * CUT_SLOWDOWN)
	else:
		var moved: CableRope = rope.duplicate_rope()
		moved.move_end(target)
		if moved.length() > gear.cable_length + 0.001 and moved.length() > rope.length():
			if ticks - _last_taut_tick >= TAUT_REPEAT_TICKS:
				_last_taut_tick = ticks
				emit(Ev.TAUT, cell)
			return
		rope = moved
	_start_move(target, ticks_needed)
	emit(Ev.STEP, target)


func _start_move(target: Vector2i, ticks_needed: int) -> void:
	prev_cell = cell
	cell = target
	move_total = maxi(ticks_needed, 1)
	move_left = move_total
	max_depth = maxi(max_depth, depth())
	light_dirty = true
	if cell.y >= 0:
		_was_below = true


func _arrive() -> void:
	_collect_drops()
	if not cable_cut and rope.take_piton_at_end():
		pitons_left = mini(pitons_left + 1, gear.pitons)
		emit(Ev.PITON_TAKEN, cell)
	if at_surface():
		_surface()
	var layer: int = MineWorld.layer_of(cell.y) if cell.y >= 0 else 0
	if layer > deepest_layer:
		deepest_layer = layer
		emit(Ev.LAYER, cell, layer)
	if cell.y >= MineWorld.LAYER3_ROW:
		_sell(Ev.SOLD)
		banked += WIN_BONUS
		state = State.WON
		emit(Ev.WIN, cell, WIN_BONUS)


func _surface() -> void:
	if cable_cut:
		cable_cut = false
		_restring()
		emit(Ev.CABLE_BACK, cell)
	var sold_before: int = banked
	_sell(Ev.SOLD)
	_restock()
	air = float(gear.air_ticks)
	if _was_below:
		_was_below = false
		dives += 1
		empty_dives = 0 if banked > sold_before else empty_dives + 1
		ore_streak = 0
		emit(Ev.SURFACE, cell, dives)


## A fresh cable from the winch along the surface to the miner.
func _restring() -> void:
	rope.reset(ANCHOR)
	var x: int = ANCHOR.x
	while x != cell.x:
		x += signi(cell.x - x)
		rope.move_end(Vector2i(x, MineWorld.SURFACE_ROW))


func _sell(kind: Ev) -> void:
	var value: int = cargo_value()
	if value <= 0:
		return
	banked += value
	emit(kind, cell, value)
	cargo.fill(0)


func _value_of(ores: PackedInt32Array) -> int:
	var total: float = 0.0
	for ore: int in Tiles.ORE_COUNT:
		total += float(ores[ore] * Tiles.ORE_VALUE[ore])
	return roundi(total * gear.value_multiplier)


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
			_add_drop(target, ore, 1)
			if by_miner:
				emit(Ev.BAG_FULL, target, ore)
	elif by_miner:
		ore_streak = 0
	if kind == Tiles.RELIC and by_miner:
		_grant_relic(target)
	if kind == Tiles.GAS:
		MineHazards.release_gas(self, target)
	if not cable_cut:
		rope.relax()
	loosen_above(target)


func _grant_relic(at: Vector2i) -> void:
	var missing: Array[int] = []
	for relic: int in RelicTable.COUNT:
		if not relics.has(relic):
			missing.append(relic)
	if missing.is_empty():
		return
	var relic: int = missing[rng.pick_index(missing.size())]
	relics.append(relic)
	var share: float = air_fraction()
	gear = Loadout.from_levels(levels, relics)
	air = share * float(gear.air_ticks)
	emit(Ev.RELIC, at, relic)


func _add_drop(at: Vector2i, ore: int, amount: int) -> void:
	var key: int = MineWorld.index(at.x, at.y)
	if not drops.has(key):
		var empty: PackedInt32Array = PackedInt32Array()
		empty.resize(Tiles.ORE_COUNT)
		drops[key] = empty
	drops[key][ore] += amount
	dirty_cells.append(at)


func _collect_drops() -> void:
	var key: int = MineWorld.index(cell.x, cell.y)
	if cell.y < 0 or not drops.has(key):
		return
	var pile: PackedInt32Array = drops[key]
	var taken: int = 0
	for ore: int in range(Tiles.ORE_COUNT - 1, -1, -1):
		var room: int = gear.bag_size - cargo_count()
		var amount: int = mini(pile[ore], room)
		pile[ore] -= amount
		cargo[ore] += amount
		taken += amount
	var rest: int = 0
	for amount: int in pile:
		rest += amount
	if rest == 0:
		drops.erase(key)
	else:
		drops[key] = pile
	if taken > 0:
		dirty_cells.append(cell)
		emit(Ev.PICKUP, cell, taken)


func _place_piton() -> void:
	if pitons_left <= 0 or at_surface() or cable_cut:
		return
	if rope.place_piton():
		pitons_left -= 1
		emit(Ev.PITON_SET, cell)


func _place_bomb() -> void:
	if dynamite_left <= 0 or at_surface():
		return
	for bomb: Vector3i in bombs:
		if bomb.x == cell.x and bomb.y == cell.y:
			return
	dynamite_left -= 1
	bombs.append(Vector3i(cell.x, cell.y, FUSE_TICKS))
	emit(Ev.BOMB_SET, cell)


## One cell back along the cable: the open neighbor that shortens the rope the most.
func _reel_step() -> bool:
	var best_length: float = rope.length() - 0.0001
	if best_length <= 0.0:
		return false
	var best: CableRope = null
	var best_dir: Vector2i = Vector2i.ZERO
	for dir: Vector2i in DIRS:
		var target: Vector2i = cell + dir
		if target.y < MineWorld.SURFACE_ROW or world.is_solid(target.x, target.y):
			continue
		if rock_at(target):
			continue
		var moved: CableRope = rope.duplicate_rope()
		moved.move_end(target)
		var length: float = moved.length()
		if length < best_length:
			best_length = length
			best = moved
			best_dir = dir
	if best == null:
		return false
	var ticks_needed: int = gear.reel_ticks(rope.corner_count())
	rope = best
	facing = best_dir
	reeling = true
	_start_move(cell + best_dir, ticks_needed)
	emit(Ev.REEL, cell)
	return true


func loosen_above(opened: Vector2i) -> void:
	var above: Vector2i = opened + Vector2i.UP
	if not Tiles.falls(world.tile(above.x, above.y)) or above.y < 0:
		return
	for wobble: Vector3i in wobbles:
		if wobble.x == above.x and wobble.y == above.y:
			return
	wobbles.append(Vector3i(above.x, above.y, WOBBLE_TICKS))
	emit(Ev.WOBBLE, above)


## Returns false when the sheath took the hit and the cable holds.
func cut_cable(at: Vector2i) -> bool:
	if sheath_left > 0:
		sheath_left -= 1
		emit(Ev.SHEATH, at)
		return false
	cable_cut = true
	reeling = false
	rope.reset(ANCHOR)
	emit(Ev.CUT, at)
	if cargo_count() > 0 and cell.y >= 0:
		for ore: int in Tiles.ORE_COUNT:
			if cargo[ore] > 0:
				_add_drop(cell, ore, cargo[ore])
		cargo.fill(0)
		emit(Ev.STRANDED, cell)
	return true
