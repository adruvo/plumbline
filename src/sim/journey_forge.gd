class_name JourneyForge
extends Journey
## The mine of the Waking heart. A pot of lava hangs in every place, and he leads what runs out of
## it into a mould: he digs the channel, then he pulls the lever. When a place is cast, the clay is
## burnt away and the lava asks for something else. See docs/journeys.md.

const HALL: int = 3
const CHAIN: int = 2
## Drops for a mould, drops of one pour, and how far one of them runs, by place.
const NEEDS: int = 18
const POURS: PackedInt32Array = [12, 12, 1, 24]
const HEATS: PackedInt32Array = [60, 30, 60, 44]
const LEVER: int = 20
const SPARES: int = 160
## The chain of the third place: cells between two moulds, ticks for a cell, moulds to cast.
const LINK: int = 5
const ROLLS: int = 13
const WIDE: float = 0.95
const CASTS: int = 15
## The lava that comes up once a place is open: ticks, rows, and the lumps of ore it leaves.
const RISES: int = 260
const ROWS_UP: float = 4.0
const LUMPS: int = 5
const SOFT: String = ":+*%&"

var flow: LavaFlow = LavaFlow.new()
## Drops in the first and in the second mould of every place.
var filled: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0]
## Ticks the chain has run, and the moulds on it that are cast.
var rolled: int = 0
var cast: PackedInt32Array = PackedInt32Array()
## Moulds of the chain that count; one that was missed takes one away.
var good: int = 0
## Ticks since the lava came up under a place, -1 for not, and the place.
var rising: int = -1
var under: int = 0
## The tick he pulled the lever in, for the picture.
var pulled: int = -LEVER

var _was_pressed: bool = false


func kind() -> int:
	return NatureTable.BURNING


func rooms() -> PackedInt32Array:
	return [RoomTable.MOULD, RoomTable.COLD, RoomTable.CHAIN, RoomTable.SMELTER]


func update(sim: MineSim) -> void:
	_rise(sim)
	var number: int = place_at(sim.cell)
	if number < 0 or is_done(number) or sim.cable_cut:
		return
	if second != null:
		return
	if number == CHAIN:
		rolled += 1
	_stays_open(sim, number)
	var works: bool = not flow.is_idle()
	flow.tick(sim, self, number)
	if works or number == CHAIN or _digs(sim, number):
		sim.count(OWN)


## He is at a piece of a channel.
func _digs(sim: MineSim, number: int) -> bool:
	var ahead: Vector2i = sim.cell + wish
	return wish != Vector2i.ZERO and SOFT.contains(mark_at(number, ahead))


## Lava may run in here though he may not: a mould that is not full, the shaft of the chain.
func is_wanted(number: int, cell: Vector2i) -> bool:
	match mark_at(number, cell):
		"m":
			return filled[number * 2] < NEEDS
		"n":
			return filled[number * 2 + 1] < NEEDS
		"h":
			return true
	return false


## What he digs in a place stays open: hot rock does not heal, or his channel would be gone before
## the lava comes.
func _stays_open(sim: MineSim, number: int) -> void:
	for key: int in sim.scars.keys():
		var cell: Vector2i = MineWorld.cell_of(key)
		if place_at(cell) == number:
			sim.scars.erase(key)
			sim.dirty_cells.append(cell)


## A drop comes into this cell. True when it stays there.
func takes(sim: MineSim, number: int, cell: Vector2i) -> bool:
	var mould: int = "mn".find(mark_at(number, cell))
	if mark_at(number, cell) == "h":
		_lands(sim, cell)
		return true
	if mould < 0:
		return false
	var at: int = number * 2 + mould
	filled[at] += 1
	if filled[at] % 3 == 0:
		tell(sim, cell, Sign.FILLS, filled[at])
	if filled[at] == NEEDS:
		tell(sim, cell, Sign.CASTS, mould)
		if left(number) == 0:
			solve(sim, number)
	return true


## Moulds of a place that are not full.
func left(number: int) -> int:
	var many: int = 0 if marked(number, "m").is_empty() or filled[number * 2] >= NEEDS else 1
	return many + (0 if marked(number, "n").is_empty() or filled[number * 2 + 1] >= NEEDS else 1)


## Where a mould of the chain is, in cells from the left wall of the place.
func mould_at(which: int) -> float:
	return float(rolled) / float(ROLLS) - float(which * LINK) + 6.0


## The mould that is nearest to this column of the place.
func nearest(column: float) -> int:
	return roundi((float(rolled) / float(ROLLS) + 6.0 - column) / float(LINK))


## Two of five are cracked: what he pours into them runs out again.
static func is_cracked(which: int) -> bool:
	return posmod(which * 3 + floori(float(which) / 5.0), 5) < 2


func _lands(sim: MineSim, cell: Vector2i) -> void:
	var column: float = float(cell.x - places[CHAIN].x)
	var which: int = nearest(column)
	if absf(mould_at(which) - column) > WIDE or cast.has(which) or is_cracked(which):
		good = maxi(good - 1, 0)
		tell(sim, cell, Sign.SPILLS)
		return
	cast.append(which)
	good += 1
	tell(sim, cell, Sign.CASTS, good)
	if good >= eased(sim, CASTS):
		solve(sim, CHAIN)


func leads(sim: MineSim, _reel: bool) -> bool:
	if sim.carries_heart:
		sim.count(OWN)
		var heart: HeartKiln = sim.heart as HeartKiln
		return heart != null and not sim.cable_cut and heart.push(sim, wish.x)
	var number: int = place_at(sim.cell)
	if number < 0 or is_done(number) or sim.cable_cut or second != null:
		return false
	return pulls(sim, number) != 0


## 2: he pulls the lever in this tick, 1: he has his hand on it, 0: he does not.
func pulls(sim: MineSim, number: int) -> int:
	if wish == Vector2i.ZERO or mark_at(number, sim.cell + wish) != "=":
		_was_pressed = false
		return 0
	var again: bool = _was_pressed
	_was_pressed = true
	if again:
		return 1
	pulled = sim.ticks
	if second == null and flow.is_idle():
		flow.pour(POURS[number], HEATS[number])
		tell(sim, sim.cell + wish, Sign.POURS)
	return 2


func is_held() -> bool:
	return _was_pressed


## What he presses at the lever.
func lever_way(number: int) -> Vector2i:
	return Vector2i(signi(marked(number, "=")[0].x - stand(number).x), 0)


## The clay is burnt away: the place is a hall now.
func solve(sim: MineSim, number: int) -> void:
	if second != null:
		return
	flow.stop()
	var cells: Array[Vector2i] = []
	for y: int in range(area(number).position.y, area(number).end.y):
		for x: int in range(area(number).position.x, area(number).end.x):
			var cell: Vector2i = Vector2i(x, y)
			var soft: bool = SOFT.contains(mark_at(number, cell))
			if sim.world.is_solid(x, y) and (soft or sim.world.tile(x, y) == Tiles.SLAG):
				sim.world.set_tile(x, y, Tiles.EMPTY)
				sim.damage.erase(MineWorld.index(x, y))
				sim.dirty_cells.append(cell)
				cells.append(cell)
	sim.light_dirty = true
	JourneyGround.settle(sim, cells)
	super(sim, number)


func after(number: int) -> int:
	var kinds: PackedInt32Array = [
		JourneySecond.Kind.SLAG,
		JourneySecond.Kind.BELLOWS,
		JourneySecond.Kind.ANVIL,
		JourneySecond.Kind.LIFT
	]
	return kinds[number] if number < kinds.size() else JourneySecond.Kind.NONE


func let_through(sim: MineSim, number: int) -> void:
	var cells: Array[Vector2i] = marked(number, "d")
	for cell: Vector2i in cells:
		JourneyGround.open(sim, cell)
	JourneyGround.settle(sim, cells)
	finish(sim, number)
	if number != HALL:
		rising = 0
		under = number


## The lowest row of a place he can stand in.
func floor_of(number: int) -> int:
	var row: int = area(number).end.y - 2
	while mark_at(number, Vector2i(SHAFT - 1, row)) in ["h", "B"]:
		row -= 1
	return row


## Rows the lava stands over the floor of the place that has just been opened.
func height() -> float:
	if rising < 0:
		return 0.0
	return sin(float(rising) / float(RISES) * PI) * ROWS_UP


## It comes up once, and what it leaves is new ore.
func _rise(sim: MineSim) -> void:
	if rising < 0:
		return
	rising += 1
	var row: float = float(floor_of(under)) + 1.0 - height()
	if place_at(sim.cell) == under and float(sim.cell.y) > row and rising % 40 == 0:
		LavaFlow.burn(sim)
	if rising < RISES:
		return
	rising = -1
	var ore: int = Tiles.ore_index(RoomTable.GOOD_ORE[under + 1])
	for lump: int in LUMPS:
		var at: Vector2i = Vector2i(SHAFT - LUMPS + 1 + lump * 2, floor_of(under))
		if not sim.world.is_solid(at.x, at.y):
			MineItems.add_drop(sim, at, ore, 2)


func goal(sim: MineSim) -> Vector2i:
	var number: int = next_place(sim)
	if number < 0 or sim.carries_heart:
		return Vector2i(-1, -1)
	var lever: Vector2i = stand(number)
	if not flow.is_idle():
		return lever
	return JourneyChannel.next_cell(self, sim, number, lever)


## Whoever knows where the channel belongs leaves the clay beside it alone.
func toll(cell: Vector2i) -> int:
	var number: int = place_at(cell)
	return SPARES if number >= 0 and not is_done(number) and mark_at(number, cell) == ":" else 0


## Where he stands to pull the lever.
func stand(number: int) -> Vector2i:
	var lever: Vector2i = marked(number, "=")[0]
	return lever + Vector2i(signi(SHAFT - lever.x), 0)


func press(sim: MineSim) -> Vector2i:
	var number: int = place_at(sim.cell)
	if number < 0 or sim.cell != stand(number) or _was_pressed or not flow.is_idle():
		return Vector2i.ZERO
	if number == CHAIN and not JourneyChannel.is_time(self):
		return Vector2i.ZERO
	return Vector2i(signi(marked(number, "=")[0].x - sim.cell.x), 0)


func progress(sim: MineSim) -> Vector2i:
	var number: int = place_at(sim.cell)
	if number < 0 or is_done(number):
		return Vector2i.ZERO
	if number == CHAIN:
		return Vector2i(good, eased(sim, CASTS))
	var many: int = 1 if marked(number, "n").is_empty() else 2
	return Vector2i(filled[number * 2] + filled[number * 2 + 1], NEEDS * many)


func save() -> Dictionary:
	var data: Dictionary = super()
	(
		data
		. merge(
			{
				"flow": flow.save(),
				"filled": Array(filled),
				"rolled": rolled,
				"cast": Array(cast),
				"good": good,
				"rising": [rising, under],
			}
		)
	)
	return data


func restore(data: Dictionary) -> void:
	flow.restore(Loose.dict(data.get("flow", {})))
	filled = Loose.amounts(data.get("filled", []), 8)
	filled.resize(8)
	for at: int in filled.size():
		filled[at] = clampi(filled[at], 0, NEEDS)
	rolled = maxi(Loose.whole(data.get("rolled", 0)), 0)
	cast = Loose.numbers(data.get("cast", []), 1 << 20)
	good = clampi(Loose.whole(data.get("good", 0)), 0, CASTS)
	var up: Array = Loose.list(data.get("rising", []))
	if up.size() == 2:
		rising = clampi(Loose.whole(up[0]), -1, RISES - 1)
		under = clampi(Loose.whole(up[1]), 0, HALL - 1)
