class_name JourneyLocks
extends Journey
## The mine of the Floating heart. He cannot carry what lies here, but water can: wheels let it in
## and out of a tub, a buoy of iron swims on it, and at the right height he pushes the buoy into its
## seat. In the last hall a barge goes down through three locks. See docs/journeys.md.

enum Part { PLACE, TOP, FOOT, FROM, TO }

## The tubs: place, row of the water when it is full, row when it is empty, first and last column.
## The last three are the locks, from top to bottom.
const TUBS: Array[Array] = [
	[0, 5, 15, 4, 12],
	[1, 5, 15, 2, 6],
	[1, 5, 15, 10, 14],
	[2, 5, 15, 4, 12],
	[3, 3, 7, 4, 16],
	[3, 9, 13, 4, 16],
	[3, 15, 19, 4, 16],
]
const LOCKS: int = 4
const BEGINS: PackedFloat32Array = [1.0, 5.0, 5.0, 5.0, 4.0, 2.0, 3.0]
## Rows a wheel moves the water in a second, and how much faster for every place that is done.
const RATE: float = 1.2
const FASTER: float = 0.2
## Ticks he takes to push a buoy one tile, and how near the water has to be to the row of a seat.
const PUSH_TICKS: int = 18
const EVEN: float = 0.45
## The tide of the third tub: ticks from flood to flood, how far it goes from the middle, and how
## long the brake holds it.
const TIDE: int = 1300
const TIDE_ROWS: float = 5.0
const HOLDS: int = 420
## Ticks until the water moves whoever rests in it by a row, and the share of a full bag under which
## it lifts him and over which he sinks.
const DRIFT_TICKS: int = 34
const LIGHT: float = 0.34
const HEAVY: float = 0.67
const TELLS: int = 24

## Rows of water over the lowest one, for every tub.
var levels: PackedFloat32Array = BEGINS.duplicate()
## Column of the buoy in each of the first four, from the left edge of the place.
var buoys: PackedInt32Array = PackedInt32Array([8, 4, 12, 8])
## The seats that have their buoy, as cells of the grid.
var filled: PackedInt32Array = PackedInt32Array()
## The lock the barge is in, 3 once it is through.
var barge: int = 0
## Where the tide stands, and ticks the brake still holds it.
var tide: int = 0
var brake: int = 0


func kind() -> int:
	return NatureTable.DROWNED


func rooms() -> PackedInt32Array:
	return [RoomTable.TUB, RoomTable.TWINS, RoomTable.TIDE, RoomTable.LOCKS]


func update(sim: MineSim) -> void:
	brake = maxi(brake - 1, 0)
	var number: int = place_at(sim.cell)
	if number == 2 and not is_done(number) and brake == 0:
		turn_tide(TIDE)
	if is_hall(number) and barge < 3:
		_pass_gate(sim)


func turn_tide(every: int) -> void:
	tide = (tide + 1) % every
	levels[3] = full(3) * 0.5 - TIDE_ROWS * cos(TAU * float(tide) / float(every))


static func part(tub: int, which: Part) -> int:
	var value: int = TUBS[tub][which]
	return value


## Rows of water a tub holds.
static func full(tub: int) -> float:
	return float(part(tub, Part.FOOT) - part(tub, Part.TOP))


## The row of the grid the water of this tub stands in.
func surface(tub: int) -> int:
	return places[part(tub, Part.PLACE)].y + part(tub, Part.FOOT) - roundi(levels[tub])


## The tub this cell belongs to, -1 for none.
func tub_at(cell: Vector2i) -> int:
	for tub: int in TUBS.size():
		var off: Vector2i = cell - places[part(tub, Part.PLACE)]
		var inside: bool = off.x >= part(tub, Part.FROM) and off.x <= part(tub, Part.TO)
		if inside and off.y >= part(tub, Part.TOP) and off.y <= part(tub, Part.FOOT):
			return tub
	return -1


func buoy_at(tub: int) -> Vector2i:
	return Vector2i(places[part(tub, Part.PLACE)].x + buoys[tub], surface(tub))


func leads(sim: MineSim, reel: bool) -> bool:
	if sim.cable_cut or sim.move_left > 0:
		return false
	if sim.carries_heart:
		return _tow(sim)
	if reel:
		return false
	var number: int = place_at(sim.cell)
	if number < 0 or is_done(number):
		return false
	if wish == Vector2i.ZERO:
		return not is_hall(number) and _drifts(sim)
	var wall: Vector2i = sim.cell + wish
	var sign: String = mark_at(number, wall)
	if wish.x != 0 and (sign == "1" or sign == "2"):
		sim.count(OWN)
		_turn(sim, number, wall, sign == "1")
		return true
	return not is_hall(number) and wish.x != 0 and _pushes(sim, number)


## The heart is on its way up and takes him along, unless he holds it or steps aside.
func _tow(sim: MineSim) -> bool:
	var heart: HeartTowing = sim.heart as HeartTowing
	if heart == null:
		return false
	sim.count(OWN)
	if heart.tow(sim, wish.y > 0):
		return true
	return wish.x == 0 and MineCable.reel_step(sim)


## He leans on a wheel.
func _turn(sim: MineSim, number: int, wheel: Vector2i, lets_in: bool) -> void:
	var step: float = RATE * (1.0 + FASTER * float(done.count(1))) / float(Loadout.TICKS_PER_SECOND)
	step *= 1.5 if OutfitRules.has(sim, OutfitTable.GUIDE) else 1.0
	var moved: bool = false
	match number:
		0:
			moved = _pour(0, step if lets_in else -step)
		1:
			# What leaves one of them is in the other.
			var from: int = 2 if lets_in else 1
			moved = _pour(from, -step)
			levels[3 - from] = full(1) - levels[from]
		2:
			moved = true
			if brake < HOLDS - TELLS:
				tell(sim, wheel, Sign.BRAKE)
			brake = HOLDS
		3:
			moved = _turn_lock(wheel, lets_in, step)
	if sim.ticks % TELLS == 0 and number != 2:
		tell(sim, wheel, Sign.WHEEL if moved else Sign.JAM)


func _pour(tub: int, step: float) -> bool:
	var before: float = levels[tub]
	levels[tub] = clampf(before + step, 0.0, full(tub))
	return not is_equal_approx(before, levels[tub])


## What leaves a lock runs into the one under it: a full one takes nothing.
func _turn_lock(wheel: Vector2i, lets_in: bool, step: float) -> bool:
	if lets_in:
		return _pour(LOCKS, step)
	var tub: int = _lock_of(wheel.y)
	var under: float = full(tub) - levels[tub + 1] if tub < TUBS.size() - 1 else step
	var runs: float = minf(minf(step, under), levels[tub])
	if runs <= 0.0:
		return false
	levels[tub] -= runs
	if tub < TUBS.size() - 1:
		levels[tub + 1] += runs
	return true


func _lock_of(row: int) -> int:
	for tub: int in range(TUBS.size() - 1, LOCKS, -1):
		if row - places[3].y >= part(tub, Part.TOP):
			return tub
	return LOCKS


## The barge lies on the gate, and the water under it stands as high as the gate: it opens.
func _pass_gate(sim: MineSim) -> void:
	var tub: int = LOCKS + barge
	if levels[tub] > 0.05:
		return
	if barge == 2:
		barge = 3
		solve(sim, 3)
		return
	if levels[tub + 1] < full(tub + 1) - 0.05:
		return
	levels[tub] = 0.0
	levels[tub + 1] = full(tub + 1)
	barge += 1
	_open(sim, 3, str(4 + barge))
	tell(sim, Vector2i(SHAFT, places[3].y + part(tub, Part.FOOT) + 1), Sign.GATE, barge)


func _open(sim: MineSim, number: int, wanted: String) -> void:
	var cells: Array[Vector2i] = marked(number, wanted)
	for cell: Vector2i in cells:
		JourneyGround.open(sim, cell)
	JourneyGround.settle(sim, cells)


## He is in the way of a buoy, or pushes it: true when nothing else may move him.
func _pushes(sim: MineSim, number: int) -> bool:
	var tub: int = tub_at(sim.cell)
	if tub < 0 or sim.cell + wish != buoy_at(tub):
		return false
	sim.count(OWN)
	var next: Vector2i = sim.cell + wish * 2
	if absi(buoys[tub] + wish.x - _middle(tub)) > _reach(tub, next + wish):
		return true
	if slide(sim, sim.cell + wish, PUSH_TICKS):
		buoys[tub] += wish.x
		tell(sim, next, Sign.PUSH)
		if _is_seat(number, next + wish):
			_seat(sim, number, tub, next + wish)
	return true


static func _middle(tub: int) -> int:
	return (part(tub, Part.FROM) + part(tub, Part.TO)) / 2


func _is_seat(number: int, cell: Vector2i) -> bool:
	return mark_at(number, cell) == "3" and not filled.has(MineWorld.index(cell.x, cell.y))


## A buoy keeps one tile off a wall without a seat for it, or nobody could push it back.
func _reach(tub: int, wall: Vector2i) -> int:
	var half: int = (part(tub, Part.TO) - part(tub, Part.FROM)) / 2
	return half if _is_seat(part(tub, Part.PLACE), wall) else half - 1


## The seats of a tub that are still empty, the one he can get to first at the front.
func seats(tub: int) -> Array[Vector2i]:
	var number: int = part(tub, Part.PLACE)
	var half: int = (part(tub, Part.TO) - part(tub, Part.FROM)) / 2
	var free: Array[Vector2i] = []
	for seat: Vector2i in marked(number, "3"):
		var near: bool = absi(seat.x - places[number].x - _middle(tub)) <= half + 1
		if near and not filled.has(MineWorld.index(seat.x, seat.y)):
			free.append(seat)
	return free


func _seat(sim: MineSim, number: int, tub: int, seat: Vector2i) -> void:
	filled.append(MineWorld.index(seat.x, seat.y))
	var opened: Array[Vector2i] = []
	for up: int in range(-2, 3):
		var cell: Vector2i = seat + Vector2i(0, up)
		if mark_at(number, cell) == "4":
			JourneyGround.open(sim, cell)
			opened.append(cell)
	JourneyGround.settle(sim, opened)
	buoys[tub] = _middle(tub)
	tell(sim, seat, Sign.SEAT, progress(sim).x)
	if filled_in(number) == marked(number, "3").size():
		solve(sim, number)


func after(number: int) -> int:
	var kinds: PackedInt32Array = [
		JourneySecond.Kind.DIVE,
		JourneySecond.Kind.EEL,
		JourneySecond.Kind.TIDE_BELLS,
		JourneySecond.Kind.FLOOD
	]
	return kinds[number] if number < kinds.size() else JourneySecond.Kind.NONE


func let_through(sim: MineSim, number: int) -> void:
	_open(sim, number, "d")
	if is_hall(number):
		_open(sim, number, "7")
	finish(sim, number)


func filled_in(number: int) -> int:
	var many: int = 0
	for seat: Vector2i in marked(number, "3"):
		many += 1 if filled.has(MineWorld.index(seat.x, seat.y)) else 0
	return many


## With an empty bag the water lifts whoever rests in it, with a full one he sinks.
func _drifts(sim: MineSim) -> bool:
	var tub: int = tub_at(sim.cell)
	if tub < 0 or sim.reeling or sim.ticks % DRIFT_TICKS != 0:
		return false
	var share: float = float(sim.cargo_count()) / float(maxi(sim.gear.bag_size, 1))
	var way: int = 1 if share >= HEAVY else (-1 if share <= LIGHT else 0)
	var next: Vector2i = sim.cell + Vector2i(0, way)
	if way == 0 or next.y < surface(tub) or sim.world.is_solid(next.x, next.y):
		return false
	return slide(sim, next, DRIFT_TICKS / 2)


func goal(sim: MineSim) -> Vector2i:
	var number: int = next_place(sim)
	if number < 0:
		return Vector2i(-1, -1)
	if is_hall(number):
		return _lock_goal()
	var tub: int = _tub_to_do(number)
	var free: Array[Vector2i] = seats(tub)
	if free.is_empty():
		return Vector2i(-1, -1)
	var wanted: float = float(places[number].y + part(tub, Part.FOOT) - free[0].y)
	if (
		absf(levels[tub] - wanted) > (EVEN if number == 2 else 0.2)
		and not _is_held(number, tub, free[0])
	):
		return _over_the_buoy(sim, _wheel_goal(number, tub, wanted))
	if number == 2 and brake < 60 and sim.cell.y != surface(tub):
		return _over_the_buoy(sim, _wheel_goal(number, tub, wanted))
	if tub_at(sim.cell) >= 0 and tub_at(sim.cell) != tub:
		return _over_the_buoy(sim, _buoy_goal(sim, buoy_at(tub), signi(free[0].x - buoy_at(tub).x)))
	return _buoy_goal(sim, buoy_at(tub), signi(free[0].x - buoy_at(tub).x))


## Behind the buoy, seen from where it has to go.
func _buoy_goal(sim: MineSim, buoy: Vector2i, way: int) -> Vector2i:
	if (sim.cell.x - buoy.x) * way < 0:
		return buoy - Vector2i(way, 0)
	# On the wrong side of it: over it, not through it.
	if sim.cell.y >= buoy.y - 1:
		return Vector2i(sim.cell.x, buoy.y - 2)
	return buoy - Vector2i(way, 2)


## He would only push the buoy ahead of him: first up and out of its row.
func _over_the_buoy(sim: MineSim, wanted: Vector2i) -> Vector2i:
	var here: int = tub_at(sim.cell)
	if here < 0 or here >= LOCKS or sim.cell.y != surface(here):
		return wanted
	return sim.cell + Vector2i(0, -2)


## The tide is not to be turned: he waits at the brake until it stands right.
func _is_held(number: int, tub: int, seat: Vector2i) -> bool:
	return number == 2 and brake > 0 and surface(tub) == seat.y


func _tub_to_do(number: int) -> int:
	if number == 1:
		return 1 if seats(2).is_empty() or seats(1).size() > seats(2).size() else 2
	return 0 if number == 0 else 3


func _wheel_goal(number: int, tub: int, wanted: float) -> Vector2i:
	var lets_in: bool = levels[tub] < wanted
	if tub == 2:
		lets_in = not lets_in
	var wheels: Array[Vector2i] = marked(number, "1" if lets_in and number != 2 else "2")
	return wheels[0] + Vector2i(-signi(wheels[0].x - SHAFT), 0)


## The wheel that is next for the barge.
func _lock_goal() -> Vector2i:
	var tub: int = LOCKS + mini(barge, 2)
	while tub < TUBS.size() - 1:
		var over: float = levels[tub] + levels[tub + 1] - full(tub)
		if over < -0.05:
			# Too little water in both: more of it from above.
			if tub == LOCKS or levels[tub - 1] <= 0.0:
				return marked(3, "1")[0] + Vector2i.LEFT
			tub -= 1
			break
		if over <= 0.05:
			break
		tub += 1
	return Vector2i(places[3].x + 1, places[3].y + part(tub, Part.TOP))


## What he presses once he is where goal() wants him.
func press(sim: MineSim) -> Vector2i:
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		var sign: String = mark_at(place_at(sim.cell), sim.cell + way)
		if sign == "1" or sign == "2":
			if place_at(sim.cell) == 2 and not _is_time(sim):
				return Vector2i.ZERO
			return way
	var tub: int = tub_at(sim.cell)
	if tub < 0 or tub >= LOCKS:
		return Vector2i.ZERO
	return Vector2i(signi(buoy_at(tub).x - sim.cell.x), 0)


## The tide stands at the row of the next seat.
func _is_time(_sim: MineSim) -> bool:
	var free: Array[Vector2i] = seats(3)
	return not free.is_empty() and surface(3) == free[0].y


func progress(sim: MineSim) -> Vector2i:
	var number: int = place_at(sim.cell)
	if number < 0 or is_done(number):
		return Vector2i.ZERO
	if is_hall(number):
		return Vector2i(barge, 3)
	return Vector2i(filled_in(number), marked(number, "3").size())


func save() -> Dictionary:
	var data: Dictionary = super()
	(
		data
		. merge(
			{
				"levels": Array(levels),
				"buoys": Array(buoys),
				"filled": Array(filled),
				"barge": barge,
				"tide": tide,
			}
		)
	)
	return data


func restore(data: Dictionary) -> void:
	var stood: Array = Loose.list(data.get("levels", []))
	var swam: PackedInt32Array = Loose.amounts(data.get("buoys", []), buoys.size())
	for tub: int in mini(stood.size(), TUBS.size()):
		levels[tub] = clampf(Loose.number(stood[tub]), 0.0, full(tub))
	for tub: int in buoys.size():
		buoys[tub] = clampi(swam[tub], part(tub, Part.FROM), part(tub, Part.TO))
	filled = Loose.numbers(data.get("filled", []), MineWorld.WIDTH * MineWorld.HEIGHT)
	barge = clampi(Loose.whole(data.get("barge", 0)), 0, 3)
	tide = posmod(Loose.whole(data.get("tide", 0)), TIDE)
