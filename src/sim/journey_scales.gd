class_name JourneyScales
extends Journey
## The mine of the Broken heart. He weighs ore against stones until a beam is level, and in the last
## hall he is the weight himself: the beam carries both halves of the heart up through the rock, and
## he keeps it level. See docs/journeys.md.

## What the stones weigh more than the empty pan in the first pair of scales, and in each after it.
const STONES: int = 14
const STONES_MORE: int = 4
## Ticks until the next piece is in the pan, the difference that is level, and ticks it has to be.
const PIECE_TICKS: int = 24
const LEVEL: int = 1
const LEVEL_TICKS: int = 40
## In the second pair the lighter pan has a hole: ticks until a piece is gone from it.
const LEAKS: PackedInt32Array = [0, 240, 0]
## Rows of the split under a pair of scales.
const SPLIT: int = 20
## The good ore under the third pair.
const PRIZE: int = 16
## The beam: tiles to each side, ticks for a row, ticks he takes for a step on it, and how far from
## the middle he can go.
const HALF_BEAM: int = 9
const ROW_TICKS: int = 84
const STEP_TICKS: int = 8
const WALK: int = 7
const MAN: float = 1.4
## How fast it tips, how fast it swings back by itself, the tilt it bears, and the strain after it.
const TIPS: float = 0.042
const RIGHTS: float = 0.12
const BEARS: float = 0.55
const STRAIN: float = 2.4
const EASE: float = 0.4
## Rubble: ticks between two, ticks of warning and ticks it lies there, and what it weighs. Every
## pair of scales that was level takes a share off it.
const RUBBLE_EVERY: int = 210
const RUBBLE_WARN: int = 70
const RUBBLE_LIES: int = 300
const RUBBLE_WEIGHT: Vector2 = Vector2(0.7, 1.3)
const RUBBLE_LESS: float = 0.1

## Left and right pan of every pair of scales, and the ore he laid into them.
var pans: Array[Vector2i] = []
var laid: PackedInt32Array = PackedInt32Array()
## The halves that lie in their pans, left and right.
var halves: Vector2i = Vector2i.ZERO
var rides: bool = false
## The false weight is gone, and the great beam hangs straight.
var is_balanced: bool = false
## -1 all the way down on the left, 1 on the right.
var tilt: float = 0.0
## Rubble on the beam as (tiles from the middle, weight, ticks: below 0 it is still falling).
var rubble: Array[Vector3] = []

## The stones of the third pair.
var stones: JourneyStones = JourneyStones.new()

var _level: int = 0
var _clock: int = 0


func _init() -> void:
	laid.resize(Tiles.ORE_COUNT)


func kind() -> int:
	return NatureTable.FAULTED


func rooms() -> PackedInt32Array:
	return [RoomTable.SCALES, RoomTable.SCALES, RoomTable.STONES, RoomTable.BALANCE]


func lay(sim: MineSim) -> void:
	super(sim)
	for number: int in ROWS.size():
		var heap: int = STONES + STONES_MORE * number
		var left: bool = (sim.world.seed_value + number) % 2 == 0
		pans.append(Vector2i(heap, 0) if left else Vector2i(0, heap))
	_deal(sim, JourneyStones.RIGHT)


func _deal(sim: MineSim, many: int) -> void:
	stones.deal(sim.world.seed_value, many)
	var left: bool = pans[JourneyStones.PLACE].x > 0
	pans[JourneyStones.PLACE] = Vector2i(stones.need, 0) if left else Vector2i(0, stones.need)


func update(sim: MineSim) -> void:
	if rides:
		_ride(sim)
		return
	if sim.haul.item == RoomTable.Item.HALF:
		sim.count(OWN)
		_lay_half(sim)
	elif halves == Vector2i.ONE and is_hall(place_at(sim.cell)) and not is_balanced:
		solve(sim, ROWS.size())
	elif halves == Vector2i.ONE and _is_in_the_middle(sim):
		_begin_ride(sim)
	var number: int = place_at(sim.cell)
	if number != JourneyStones.PLACE:
		stones.let_go()
	if number < 0 or is_hall(number) or is_done(number):
		return
	if number == JourneyStones.PLACE:
		_carry(sim)
	_weigh(sim, number)


## -1 on the left pan of this place, 1 on the right one, 0 on none.
func pan_at(number: int, cell: Vector2i) -> int:
	return signi(cell.x - SHAFT) if mark_at(number, cell) == "p" else 0


## Pieces of the better ore of a layer weigh two.
static func weight_of(ore: int) -> int:
	return 1 + ore % 2


## How much heavier the left pan is, without what his guide knows how to take off.
func gap(sim: MineSim, number: int) -> int:
	var both: Vector2i = pans[number]
	if number == JourneyStones.PLACE:
		return both.x - both.y
	var heap: int = STONES + STONES_MORE * number
	var off: int = heap - eased(sim, heap)
	var left: bool = (sim.world.seed_value + number) % 2 == 0
	return both.x - both.y - (off if left else -off)


## He lifts a stone, lays it into the lighter pan, or takes one out of there.
func _carry(sim: MineSim) -> void:
	var number: int = JourneyStones.PLACE
	if sim.ticks == 0 or sim.cable_cut:
		stones.let_go()
		return
	var light: int = stone_side(sim)
	var on_pan: bool = pan_at(number, sim.cell) == light
	var stands: bool = sim.move_left == 0 and wish == Vector2i.ZERO and not sim.reeling
	var sign: int = stones.update(sim.cell - places[number], on_pan, stands)
	if stones.held >= 0 or on_pan:
		sim.count(OWN)
	if sign < 0:
		return
	if light < 0:
		pans[number].x = stones.has()
	else:
		pans[number].y = stones.has()
	tell(sim, sim.cell, sign as Sign, absi(gap(sim, number)))


## Only what he laid in runs out again, and only while he is there.
func _leak(sim: MineSim, number: int) -> void:
	if LEAKS[number] == 0 or sim.ticks % LEAKS[number] != 0:
		return
	var left: bool = (sim.world.seed_value + number) % 2 == 0
	var laid_in: int = pans[number].y if left else pans[number].x
	if laid_in <= 0:
		return
	if left:
		pans[number].y -= 1
	else:
		pans[number].x -= 1
	tell(sim, sim.cell, Sign.LEAK, absi(gap(sim, number)))


func _weigh(sim: MineSim, number: int) -> void:
	_leak(sim, number)
	var side: int = pan_at(number, sim.cell)
	if side == 0:
		var level: bool = absi(gap(sim, number)) <= (0 if number == JourneyStones.PLACE else LEVEL)
		_level = _level + 1 if level else 0
		if _level >= LEVEL_TICKS:
			_level = 0
			solve(sim, number)
		return
	_level = 0
	if sim.move_left > 0 or sim.cargo_count() == 0 or number == JourneyStones.PLACE:
		return
	sim.count(OWN)
	if sim.ticks % PIECE_TICKS != 0:
		return
	for ore: int in Tiles.ORE_COUNT:
		if sim.cargo[ore] == 0:
			continue
		sim.cargo[ore] -= 1
		laid[ore] += 1
		if side < 0:
			pans[number].x += weight_of(ore)
		else:
			pans[number].y += weight_of(ore)
		var now: int = absi(gap(sim, number))
		tell(sim, sim.cell, Sign.LEVEL if now <= LEVEL else Sign.PIECE, now)
		return


func after(number: int) -> int:
	if is_hall(number):
		return JourneySecond.Kind.NONE if is_balanced else JourneySecond.Kind.ODD_ONE
	match number:
		0:
			return JourneySecond.Kind.THIEVES
		1:
			return JourneySecond.Kind.HOLES
		JourneyStones.PLACE:
			var shares: bool = not SecondSmallPans.half_of(stones.weights, stones.laid).is_empty()
			return JourneySecond.Kind.SMALL_PANS if shares else JourneySecond.Kind.NONE
	return JourneySecond.Kind.NONE


## In the second half of a place only the lighter pan takes something.
func weigh_in(sim: MineSim, number: int) -> void:
	var side: int = pan_at(number, sim.cell)
	var apart: int = gap(sim, number)
	if side == 0 or absi(apart) <= LEVEL or signi(apart) == -side:
		return
	_weigh(sim, number)


## Something is taken off a pan or put back.
func pile(number: int, side: int, many: int) -> void:
	if side < 0:
		pans[number].x = maxi(pans[number].x + many, 0)
	else:
		pans[number].y = maxi(pans[number].y + many, 0)


func show_pans(number: int, both: Vector2i) -> void:
	pans[number] = both


## The lighter pan, from the middle of the beam.
func pan_goal(sim: MineSim, number: int) -> Vector2i:
	return Vector2i(SHAFT + (7 if gap(sim, number) > 0 else -7), area(number).end.y - 2)


## Where the stones he found went: 1 for the pan on the right.
func stone_side(sim: MineSim) -> int:
	return 1 if (sim.world.seed_value + JourneyStones.PLACE) % 2 == 0 else -1


## The beam is level: the rock opens under it, and the ore of the pans lies at the bottom.
func let_through(sim: MineSim, number: int) -> void:
	if is_hall(number):
		is_balanced = true
		return
	_level = 0
	var cells: Array[Vector2i] = []
	var top: int = area(number).end.y - 1
	for row: int in range(top, top + SPLIT):
		var kind: int = sim.world.tile(SHAFT, row)
		if row > top and (kind == Tiles.SEAL or MineWorld.range_below(sim.anchor).y <= row + 1):
			break
		var cell: Vector2i = Vector2i(SHAFT, row)
		JourneyGround.open(sim, cell)
		cells.append(cell)
	JourneyGround.settle(sim, cells)
	for ore: int in Tiles.ORE_COUNT:
		MineItems.add_drop(sim, cells[-1], ore, laid[ore])
	laid.fill(0)
	if number == JourneyStones.PLACE:
		# What the stones have weighed against all the time.
		var best: int = Tiles.ore_index(RoomTable.BEST_ORE[MineWorld.layer_of(cells[-1].y) - 1])
		MineItems.add_drop(sim, cells[-1], best, PRIZE)
	finish(sim, number)


func _lay_half(sim: MineSim) -> void:
	var side: int = pan_at(ROWS.size(), sim.cell)
	if side == 0 or (halves.x if side < 0 else halves.y) > 0:
		return
	sim.haul.item = 0
	if side < 0:
		halves.x = 1
	else:
		halves.y = 1
	tell(sim, sim.cell, Sign.HALF, halves.x + halves.y)


func _is_in_the_middle(sim: MineSim) -> bool:
	var row: int = area(ROWS.size()).end.y - 2
	return absi(sim.cell.x - SHAFT) <= 1 and absi(sim.cell.y - row) <= 1 and not sim.cable_cut


func _begin_ride(sim: MineSim) -> void:
	rides = true
	tilt = 0.0
	rubble.clear()
	_clock = 0
	sim.carries_heart = true
	sim.tension = 0.0
	sim.heart = HeartWeighed.new()
	RigHands.gather(sim)
	HunterPack.hook(sim)
	if not is_done(ROWS.size()):
		finish(sim, ROWS.size())
	tell(sim, sim.cell, Sign.RIDE)
	sim.emit(MineSim.Ev.HEART_TAKEN, sim.cell)


## What presses the beam down: below 0 on the left.
func moment(sim: MineSim) -> float:
	var total: float = MAN * float(sim.cell.x - SHAFT)
	for piece: Vector3 in rubble:
		if piece.z >= 0.0:
			total += piece.x * piece.y
	return total


func _ride(sim: MineSim) -> void:
	if not sim.carries_heart:
		# It slid off, and both halves are the heart again, down where they lay.
		rides = false
		halves = Vector2i.ZERO
		rubble.clear()
		return
	sim.count(OWN)
	_clock += 1
	_drop_rubble(sim)
	var second: float = 1.0 / float(Loadout.TICKS_PER_SECOND)
	tilt += (moment(sim) * TIPS - tilt * RIGHTS) * second
	tilt = clampf(tilt, -1.0, 1.0)
	var over: float = absf(tilt) - BEARS
	MineHeart.jerk(sim, (over * STRAIN if over > 0.0 else -EASE) * second)
	if not sim.carries_heart or sim.move_left > 0:
		return
	if _clock >= ROW_TICKS:
		_clock = 0
		_climb(sim)
	elif wish.x != 0 and absi(sim.cell.x + wish.x - SHAFT) <= WALK:
		_shift(sim, sim.cell + Vector2i(wish.x, 0), STEP_TICKS)


func _drop_rubble(sim: MineSim) -> void:
	for at: int in range(rubble.size() - 1, -1, -1):
		rubble[at].z += 1.0
		if is_zero_approx(rubble[at].z):
			var where: Vector2i = Vector2i(SHAFT + int(rubble[at].x), sim.cell.y)
			tell(sim, where, Sign.RUBBLE, 1)
		elif rubble[at].z > float(RUBBLE_LIES):
			rubble.remove_at(at)
	if sim.ticks % RUBBLE_EVERY != 0:
		return
	var side: int = -1 if sim.rng.chance(0.5) else 1
	var weight: float = sim.rng.range_float(RUBBLE_WEIGHT.x, RUBBLE_WEIGHT.y)
	weight *= 1.0 - RUBBLE_LESS * float(done.slice(0, ROWS.size()).count(1))
	var off: int = side * sim.rng.range_int(3, WALK)
	rubble.append(Vector3(float(off), weight, -float(RUBBLE_WARN)))
	tell(sim, Vector2i(SHAFT + off, sim.cell.y - 4), Sign.RUBBLE)


## One row up through the rock, or into the hall of the winch.
func _climb(sim: MineSim) -> void:
	var row: int = sim.cell.y - 1
	if row <= MineWorld.LIVING_ROW:
		rides = false
		MineHeart.deliver(sim)
		return
	var cells: Array[Vector2i] = []
	for x: int in range(SHAFT - HALF_BEAM, SHAFT + HALF_BEAM + 1):
		var cell: Vector2i = Vector2i(x, row)
		if sim.world.is_solid(x, row):
			JourneyGround.open(sim, cell)
			cells.append(cell)
	sim.glands.assign(sim.glands.filter(func(cell: Vector2i) -> bool: return cell.y != row))
	sim.valves.assign(sim.valves.filter(func(cell: Vector2i) -> bool: return cell.y != row))
	if not sim.cable_cut:
		sim.rope.relax()
	_shift(sim, Vector2i(sim.cell.x, row), STEP_TICKS * 2)


func _shift(sim: MineSim, target: Vector2i, ticks: int) -> void:
	var moved: CableRope = sim.rope.duplicate_rope()
	moved.move_end(target)
	sim.rope = moved
	sim.glide_to(target, ticks)


func leads(_sim: MineSim, _reel: bool) -> bool:
	return rides


func bears_the_heart() -> bool:
	return rides


func goal(sim: MineSim) -> Vector2i:
	if sim.haul.item == RoomTable.Item.HALF:
		var row: int = area(ROWS.size()).end.y - 2
		return Vector2i(SHAFT + (HALF_BEAM - 1) * (-1 if halves.x == 0 else 1), row)
	if halves == Vector2i.ONE:
		return Vector2i(SHAFT, area(ROWS.size()).end.y - 2)
	var number: int = next_place(sim)
	if number < 0 or is_hall(number):
		return Vector2i(-1, -1)
	var off: int = gap(sim, number)
	if number == JourneyStones.PLACE and off != 0:
		var spot: int = stones.next()
		if spot >= 0:
			return places[number] + JourneyStones.SPOTS[spot]
	elif absi(off) <= LEVEL:
		return Vector2i(SHAFT, area(number).end.y - 3)
	return pan_goal(sim, number)


func progress(sim: MineSim) -> Vector2i:
	if rides:
		return Vector2i.ZERO
	var number: int = place_at(sim.cell)
	if is_hall(number) or sim.haul.item == RoomTable.Item.HALF:
		return Vector2i(halves.x + halves.y, 2)
	if number < 0 or is_done(number):
		return Vector2i.ZERO
	if number == JourneyStones.PLACE:
		return Vector2i(stones.has(), stones.need)
	var heap: int = eased(sim, STONES + STONES_MORE * number)
	return Vector2i(heap - mini(absi(gap(sim, number)), heap), heap)


func save() -> Dictionary:
	var data: Dictionary = super()
	var plates: Array = []
	for pair: Vector2i in pans:
		plates.append([pair.x, pair.y])
	var pieces: Array = []
	for piece: Vector3 in rubble:
		pieces.append([piece.x, piece.y, piece.z])
	(
		data
		. merge(
			{
				"pans": plates,
				"laid": Array(laid),
				"stones": stones.save(),
				"halves": [halves.x, halves.y],
				"rides": rides,
				"balanced": is_balanced,
				"tilt": tilt,
				"rubble": pieces,
			}
		)
	)
	return data


func restore(data: Dictionary) -> void:
	for raw: Variant in Loose.list(data.get("pans", [])):
		pans.append(Loose.pair(raw))
	pans.resize(ROWS.size())
	laid = Loose.amounts(data.get("laid", []), Tiles.ORE_COUNT)
	stones.restore(data.get("stones", {}))
	halves = Loose.pair(data.get("halves", [])).min(Vector2i.ONE)
	rides = data.get("rides", false) == true
	is_balanced = data.get("balanced", rides) == true
	tilt = clampf(Loose.number(data.get("tilt", 0.0)), -1.0, 1.0)
	for raw: Variant in Loose.list(data.get("rubble", [])):
		var piece: Array = Loose.list(raw)
		if piece.size() == 3:
			rubble.append(
				Vector3(Loose.number(piece[0]), Loose.number(piece[1]), Loose.number(piece[2]))
			)
