class_name JourneyPoles
extends Journey
## The mine of the Clinging heart. He is a magnet himself: a lane whose plates are like him throws
## him down, one that is unlike draws him up, and an anvil turns his pole. What he passes on the way
## knocks clamps open. In the last hall he works a crane. See docs/journeys.md.

const LANES: String = "ijl"
## Pole of the plates of every lane, by place.
const PLATES: Array[Array] = [[1, -1], [1, -1, 1], [1, -1]]
## Ticks for a row in a lane, and ticks until the lanes of the third place change poles.
const CARRY: int = 5
const TURNS: int = 420
const STRIKE: int = 24

## His pole: 1 or -1.
var pole: int = 1
## The clamps that are open, as cells of the grid.
var struck: PackedInt32Array = PackedInt32Array()
## Ticks the lanes of the third place have had their poles, and whether they have changed.
var turn: int = 0
var turned: bool = false
## The way a lane takes him right now, 0 for none.
var carried: int = 0
var crane: JourneyCrane = JourneyCrane.new()

var _hammer: int = 0
## He has reeled himself out of a lane.
var _let_go: bool = false


func kind() -> int:
	return NatureTable.IRON


func rooms() -> PackedInt32Array:
	return [RoomTable.LANES, RoomTable.LANES_THREE, RoomTable.LANES_TURN, RoomTable.CRANE]


func update(sim: MineSim) -> void:
	carried = 0
	var number: int = place_at(sim.cell)
	if number == 2 and not is_done(number):
		pulse(sim, TURNS)
	if is_hall(number) or crane.load == JourneyCrane.Load.HEART:
		_work_crane(sim)


func pulse(sim: MineSim, every: int) -> void:
	turn += 1
	if turn >= every:
		turn = 0
		turned = not turned
		tell(sim, sim.cell, Sign.SWAP)


## The lane this cell is in, -1 for none.
func lane_at(number: int, cell: Vector2i) -> int:
	return LANES.find(mark_at(number, cell)) if number >= 0 and number < ROWS.size() else -1


func plate(number: int, lane: int) -> int:
	var painted: int = PLATES[number][lane]
	return painted * (-1 if number == 2 and turned else 1)


## The mouth of a lane that would take him down now, from over the lanes of a place.
func way_down(number: int) -> Vector2i:
	for lane: int in (PLATES[number] as Array).size():
		if way_of(number, lane) == 1:
			return marked(number, LANES[lane])[1] + Vector2i.UP
	return Vector2i(-1, -1)


## Where a lane takes him: 1 down, -1 up.
func way_of(number: int, lane: int) -> int:
	return 1 if plate(number, lane) == pole else -1


func leads(sim: MineSim, reel: bool) -> bool:
	if sim.cable_cut or sim.move_left > 0:
		return false
	if sim.carries_heart:
		sim.count(OWN)
		var heart: HeartLeaning = sim.heart as HeartLeaning
		return heart != null and heart.lean(wish.x)
	var number: int = place_at(sim.cell)
	if is_hall(number):
		if reel or crane.is_idle() or not crane.is_worked(sim, self):
			return false
		# The levers have left, right and down: up is the way out of the cabin.
		return wish.y >= 0 or slide(sim, sim.cell + Vector2i.RIGHT, CARRY * 2)
	if number < 0 or is_done(number):
		return false
	var next: Vector2i = sim.cell + wish
	if wish.y != 0 and mark_at(number, next) == "k":
		if sim.ticks >= _hammer:
			_hammer = sim.ticks + STRIKE
			pole = -pole
			sim.count(OWN, STRIKE)
			tell(sim, next, Sign.POLE, 1 if pole > 0 else 0)
		return true
	var lane: int = lane_at(number, sim.cell)
	# Who reels is let go, until he wants something of the lanes again.
	_let_go = lane >= 0 and wish == Vector2i.ZERO and (reel or _let_go)
	if lane < 0 or reel or _let_go:
		return false
	return _carry(sim, number, lane)


func _carry(sim: MineSim, number: int, lane: int) -> bool:
	carried = way_of(number, lane)
	sim.count(OWN, CARRY)
	_knock(sim, number)
	return slide(sim, sim.cell + Vector2i(0, carried), CARRY)


## A clamp beside the lane opens for who comes by in the right way, wherever in the lane he is.
func _knock(sim: MineSim, number: int) -> void:
	var lane: int = lane_at(number, sim.cell)
	for side: int in range(-3, 4):
		var cell: Vector2i = sim.cell + Vector2i(side, 0)
		var key: int = MineWorld.index(cell.x, cell.y)
		if mark_at(number, cell) != ("o" if carried > 0 else "u") or struck.has(key):
			continue
		if lane_at(number, cell - Vector2i(signi(side), 0)) != lane:
			continue
		struck.append(key)
		tell(sim, cell, Sign.CLAMP, open_in(number))
		if left(number).is_empty():
			solve(sim, number)


func after(number: int) -> int:
	var kinds: PackedInt32Array = [
		JourneySecond.Kind.CANNON,
		JourneySecond.Kind.LURE,
		JourneySecond.Kind.PULSE,
		JourneySecond.Kind.INGOTS
	]
	return kinds[number] if number < kinds.size() else JourneySecond.Kind.NONE


func let_through(sim: MineSim, number: int) -> void:
	var cells: Array[Vector2i] = marked(number, "d")
	for cell: Vector2i in cells:
		JourneyGround.open(sim, cell)
	JourneyGround.settle(sim, cells)
	finish(sim, number)


func clamps(number: int) -> Array[Vector2i]:
	var all: Array[Vector2i] = marked(number, "u").duplicate()
	all.append_array(marked(number, "o"))
	return all


## The clamps that are still shut.
func left(number: int) -> Array[Vector2i]:
	return clamps(number).filter(
		func(cell: Vector2i) -> bool: return not struck.has(MineWorld.index(cell.x, cell.y))
	)


func open_in(number: int) -> int:
	return clamps(number).size() - left(number).size()


func _work_crane(sim: MineSim) -> void:
	if crane.update(sim, self) and not is_done(ROWS.size()):
		solve(sim, ROWS.size())


func goal(sim: MineSim) -> Vector2i:
	if sim.carries_heart:
		return Vector2i(-1, -1)
	if crane.load == JourneyCrane.Load.HEART:
		return marked(3, "q")[0]
	if crane.gave_back and sim.items.has(MineWorld.index(crane.rest.x, crane.rest.y)):
		return crane.rest
	var number: int = next_place(sim)
	if number < 0:
		return Vector2i(-1, -1)
	if is_hall(number):
		return marked(3, "q")[0]
	return JourneyLanes.goal(self, sim, number)


func press(sim: MineSim) -> Vector2i:
	var number: int = place_at(sim.cell)
	if is_hall(number):
		return crane.press()
	for way: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
		if mark_at(number, sim.cell + way) == "k":
			return way
	return Vector2i.ZERO


func progress(sim: MineSim) -> Vector2i:
	var number: int = place_at(sim.cell)
	if is_hall(number) and crane.load != JourneyCrane.Load.HEART and not is_done(number):
		return Vector2i(JourneyCrane.PLATES - crane.left, JourneyCrane.PLATES)
	if number < 0 or is_done(number) or is_hall(number):
		return Vector2i.ZERO
	return Vector2i(open_in(number), clamps(number).size())


func save() -> Dictionary:
	var data: Dictionary = super()
	(
		data
		. merge(
			{
				"pole": pole,
				"struck": Array(struck),
				"turn": turn,
				"turned": turned,
				"crane": crane.save(),
			}
		)
	)
	return data


func restore(data: Dictionary) -> void:
	pole = -1 if Loose.whole(data.get("pole", 1)) < 0 else 1
	struck = Loose.numbers(data.get("struck", []), MineWorld.WIDTH * MineWorld.HEIGHT)
	turn = clampi(Loose.whole(data.get("turn", 0)), 0, TURNS)
	turned = data.get("turned", false) == true
	crane.restore(Loose.dict(data.get("crane", {})))
