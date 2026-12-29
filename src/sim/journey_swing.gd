class_name JourneySwing
extends Journey
## The mine of the Swinging heart. Who hangs free on a long piece of cable swings: left and right in
## time make it wider, and what no drill bites breaks under the weight of the miner. In the last
## hall he is the pendulum of a clock. See docs/journeys.md.

## Tiles of cable under the last bend from which on he swings.
const LEAST: float = 1.5
## How hard the cable pulls him back under its last bend, in tiles a second and second, what the
## air takes, what he adds by leaning into it, and what a beat of the mine does to who hangs still.
const PULL: float = 35.0
const DRAG: float = 0.14
const PUSH: float = 2.2
const SWAY: float = 1.9
const SWAY_TICKS: int = 150
const LENGTHS: Vector2 = Vector2(5.0, 12.0)
## Tiles a second that crack a wall, those that ring a gong, and what is left after each, and at
## the ledge over a hole.
const HARD: float = 4.0
const SOFT: float = 3.0
const THROUGH: float = 0.55
const BOUNCE: float = 0.4
const RING: float = 0.72
const LEDGE: float = 0.85
const HITS: int = 3
## Cracked walls of every gulf, three rows each.
const WALLS: PackedInt32Array = [6, 6, 4]
## The clock has three pairs of gongs, the high ones first. Strokes for each pair, what every gulf
## that is open takes off them, and the ticks until it forgets one.
const PAIRS: int = 3
const STROKES: int = 9
const WEIGHT: int = 1
const GONG_ROWS: PackedInt32Array = [6, 11, 15]
const FORGET: int = 720
## The great pendulum once it is loose: ticks of a swing, tiles to each side, how long it is,
## what it does to the heart and to the air of who is in its way, and ticks until it hits again.
const PERIOD: int = 640
const WIDE: float = 5.4
const BALL_LINE: float = 9.0
const BALL: Vector2 = Vector2(1.7, 1.0)
const JERK: float = 0.34
const BREATH: float = 0.08
const AGAIN: int = 150
## What each gulf and the Clock ask for once their walls are broken and their gongs have struck.
const SECONDS: PackedInt32Array = [
	JourneySecond.Kind.LAMPS,
	JourneySecond.Kind.IN_STEP,
	JourneySecond.Kind.CALM,
	JourneySecond.Kind.ONE_SIDE
]

var swings: bool = false
var at: float = 0.0
var speed: float = 0.0
## Pairs of gongs that have struck, see need().
var pair: int = 0
## Hits every cracked wall still takes, by tile index.
var cracks: Dictionary[int, int] = {}
var strokes: int = 0
## Side of the last stroke, and when it was.
var side: int = 0
var last: int = 0
## Ticks the great pendulum swings, -1 while it hangs still.
var ball: int = -1

## What is different in the second and in the third gulf.
var bells: JourneyBells = JourneyBells.new()
var bob: JourneyBob = JourneyBob.new()

var _hit: int = -AGAIN


func kind() -> int:
	return NatureTable.HOLLOW


func rooms() -> PackedInt32Array:
	return [RoomTable.GULF, RoomTable.BELLS, RoomTable.PIT, RoomTable.CLOCK]


func lay(sim: MineSim) -> void:
	super(sim)
	for number: int in ROWS.size():
		for cell: Vector2i in marked(number, "c"):
			cracks[MineWorld.index(cell.x, cell.y)] = HITS


func after(number: int) -> int:
	return SECONDS[number]


func update(sim: MineSim) -> void:
	_come_back(sim)
	bells.update()
	if not is_done(JourneyBob.PLACE):
		_swing_bob(sim)
	if strokes > 0 and not is_done(ROWS.size()) and sim.ticks - last > FORGET:
		strokes -= 1
		last = sim.ticks
	swing_on(sim)


## He may leave a gulf in the middle of what it asks for and come back to it.
func _come_back(sim: MineSim) -> void:
	var number: int = place_at(sim.cell)
	if number < 0 or is_done(number) or sim.cable_cut:
		return
	if pair < PAIRS if is_hall(number) else _walls_of(number) > 0:
		return
	second = null
	solve(sim, number)


## The swing itself.
func swing_on(sim: MineSim) -> void:
	_swing_ball(sim)
	if not _hangs(sim):
		swings = false
		speed = 0.0
		return
	if not swings:
		swings = true
		at = float(sim.cell.x) + 0.5
		speed = 0.0
	_move(sim)
	if absf(speed) > HARD * 0.5 or wish.x != 0:
		sim.count(OWN)


## Free under the last bend in one of the gulfs, with nothing under his feet.
func _hangs(sim: MineSim) -> bool:
	# The winch pulls him up straight: his swing is over.
	if sim.cable_cut or sim.carries_heart or sim.reeling or not _pulls_at(sim.cell):
		return false
	# The cable may catch on an edge close over him: he swings all the same, see length_at().
	if HeartSwinging.hangs_free(sim) <= LEAST:
		return false
	if sim.world.is_solid(sim.cell.x, sim.cell.y + 1):
		return false
	var walls: int = HeartClinging.walls(sim)
	return walls == 0 or (swings and walls < 2)


## In a gulf it swings where a cracked wall still stands, in the last hall until its floor is open:
## after that he goes where he wants to.
func _pulls_at(cell: Vector2i) -> bool:
	var number: int = place_at(cell)
	if number < 0 or is_done(number):
		return false
	if is_hall(number) or _asks_more(number):
		return true
	var row: int = cell.y - places[number].y
	if number == JourneyBob.PLACE and bob.is_level(row):
		return true
	for key: int in cracks:
		var wall: int = MineWorld.cell_of(key).y
		if absi(wall - cell.y) <= 1:
			return true
		if number == JourneyBells.PLACE and area(number).has_point(MineWorld.cell_of(key)):
			# From the gong down to the walls it lays open.
			var half: int = JourneyBells.half_of(row)
			if (
				JourneyBells.half_of(wall - places[number].y) == half
				and row >= JourneyBells.GONGS[half]
			):
				return true
	return false


## Its walls are gone, and there is something else to do in it.
func _asks_more(number: int) -> bool:
	return second != null and second.number == number


## The side of the wall the iron ball is to break next.
func bob_side() -> int:
	for cell: Vector2i in marked(JourneyBob.PLACE, "c"):
		if (
			cracks.has(MineWorld.index(cell.x, cell.y))
			and bob.is_level(cell.y - places[JourneyBob.PLACE].y)
		):
			return signi(cell.x - SHAFT)
	return 1


## Tiles of cable he swings on: from the mouth of the place, whatever edge of it the cable touches.
func length_at(cell: Vector2i) -> float:
	var number: int = maxi(place_at(cell), 0)
	return clampf(float(cell.y - places[number].y), LENGTHS.x, LENGTHS.y)


func _move(sim: MineSim) -> void:
	var second: float = 1.0 / float(Loadout.TICKS_PER_SECOND)
	speed -= PULL / length_at(sim.cell) * (at - float(SHAFT) - 0.5) * second
	speed += PUSH * float(wish.x) * second
	if second == null and sim.ticks % SWAY_TICKS == 0 and absf(speed) < SWAY:
		speed += SWAY * (1.0 if speed > 0.0 or (speed == 0.0 and sim.ticks % 2 == 0) else -1.0)
	speed *= 1.0 - DRAG * second
	_meet_bob(sim)
	at += speed * second
	var middle: float = float(sim.cell.x) + 0.5
	if absf(at - middle) < 0.5:
		return
	if sim.move_left > 0:
		at = clampf(at, middle - 1.2, middle + 1.2)
		return
	var next: Vector2i = sim.cell + Vector2i(1 if at > middle else -1, 0)
	if not _glides(sim, next):
		at = clampf(at, middle - 0.49, middle + 0.49)


## The iron ball of the third gulf hangs in there whether he is in it or not.
func _swing_bob(sim: MineSim) -> void:
	var side: int = bob.update()
	if side == 0:
		return
	var column: int = 3 if side < 0 else area(JourneyBob.PLACE).size.x - 4
	var wall: Vector2i = places[JourneyBob.PLACE] + Vector2i(column, roundi(bob.row))
	if not cracks.has(MineWorld.index(wall.x, wall.y)):
		return
	_crack(sim, wall, 0.0)
	if bob.level == 0 and _walls_of(JourneyBob.PLACE) <= WALLS[JourneyBob.PLACE] / 2 * 3:
		bob.sink()


func _meet_bob(sim: MineSim) -> void:
	if (
		place_at(sim.cell) != JourneyBob.PLACE
		or not bob.is_level(sim.cell.y - places[JourneyBob.PLACE].y)
	):
		return
	var on: float = bob.meet(at - float(SHAFT) - 0.5, speed)
	speed = on
	if bob.knocks:
		tell(sim, sim.cell, Sign.BOB, clampi(roundi(absf(bob.speed)), 0, 20))


## One cell on, or against what is there.
func _glides(sim: MineSim, next: Vector2i) -> bool:
	if not sim.world.is_solid(next.x, next.y) and _is_hole(next):
		# A hole he has made: the cable catches on the ledge over it.
		speed *= -LEDGE
		return false
	if sim.world.is_solid(next.x, next.y):
		_strike(sim, next)
		return false
	var moved: CableRope = sim.rope.duplicate_rope()
	moved.move_end(next)
	if sim.rock_at(next) or MineCable.used(sim, moved) > MineCable.reach(sim):
		speed *= -BOUNCE
		return false
	sim.rope = moved
	sim.glide_to(next, clampi(roundi(60.0 / maxf(absf(speed), 1.0)), 2, 12))
	return true


func _strike(sim: MineSim, wall: Vector2i) -> void:
	var hard: float = absf(speed)
	var key: int = MineWorld.index(wall.x, wall.y)
	var number: int = place_at(wall)
	if _asks_more(number):
		if hard >= SOFT and mark_at(number, wall) == "g":
			(second as SecondSwing).strikes(sim, 1 if speed > 0.0 else -1, wall)
			tell(sim, wall, Sign.GONG)
			speed *= -RING
			return
	if cracks.has(key):
		if number == JourneyBells.PLACE and bells.is_shut(wall.y - places[number].y):
			tell(sim, wall, Sign.PLATE)
		elif number != JourneyBob.PLACE and hard >= HARD:
			_crack(sim, wall, BOUNCE)
			return
	elif number == JourneyBells.PLACE and hard >= SOFT and mark_at(number, wall) == "g":
		bells.strike(wall.y - places[number].y)
		tell(sim, wall, Sign.GONG)
		speed *= -RING
		return
	elif gong_at(wall) == pair and hard >= SOFT:
		_ring(sim, 1 if speed > 0.0 else -1, wall)
		speed *= -RING
		return
	if hard > SOFT:
		tell(sim, wall, Sign.BOUNCE)
	speed *= -BOUNCE


## True where a cracked wall stood.
func _is_hole(cell: Vector2i) -> bool:
	var number: int = place_at(cell)
	if number < 0 or is_hall(number):
		return false
	if mark_at(number, cell) != "c":
		return false
	# With a second wall behind the first he swings on through it.
	return not cracks.has(MineWorld.index(cell.x + signi(cell.x - SHAFT), cell.y))


## The pair of gongs one of which hangs here, from the top, -1 for none.
func gong_at(cell: Vector2i) -> int:
	if places.is_empty() or not area(ROWS.size()).has_point(cell):
		return -1
	if mark_at(ROWS.size(), cell) != "g":
		return -1
	var row: int = cell.y - places[ROWS.size()].y
	return GONG_ROWS.find(row - 1 if GONG_ROWS.has(row - 1) else row)


## The whole wall takes the hit. back: what is left of his own swing.
func _crack(sim: MineSim, wall: Vector2i, back: float) -> void:
	var cells: Array[Vector2i] = []
	for step: int in range(-3, 4):
		var cell: Vector2i = wall + Vector2i(0, step)
		if cracks.has(MineWorld.index(cell.x, cell.y)):
			cells.append(cell)
	var left: int = cracks[MineWorld.index(wall.x, wall.y)] - 1
	for cell: Vector2i in cells:
		cracks[MineWorld.index(cell.x, cell.y)] = left
	if left > HITS - eased(sim, HITS):
		tell(sim, wall, Sign.CRACK)
		speed *= -back if back > 0.0 else 1.0
		return
	for cell: Vector2i in cells:
		cracks.erase(MineWorld.index(cell.x, cell.y))
		JourneyGround.open(sim, cell)
	JourneyGround.settle(sim, cells)
	sim.count("walls_smashed")
	tell(sim, wall, Sign.SMASH)
	speed *= THROUGH if back > 0.0 else 1.0
	var number: int = place_at(wall)
	if number >= 0 and _walls_of(number) == 0:
		solve(sim, number)


func _walls_of(number: int) -> int:
	var many: int = 0
	for key: int in cracks:
		many += 1 if area(number).has_point(MineWorld.cell_of(key)) else 0
	return many


func need(sim: MineSim) -> int:
	return eased(sim, STROKES - WEIGHT * done.slice(0, ROWS.size()).count(1))


## Left and right in turn: the same side again is no stroke.
func _ring(sim: MineSim, on: int, wall: Vector2i) -> void:
	if is_done(ROWS.size()) or on == side:
		tell(sim, wall, Sign.BOUNCE)
		return
	side = on
	last = sim.ticks
	strokes += 1
	tell(sim, wall, Sign.GONG, strokes)
	if strokes < need(sim):
		return
	strokes = 0
	side = 0
	pair += 1
	if pair < PAIRS:
		tell(sim, wall, Sign.PAIR, pair)
		return
	solve(sim, ROWS.size())


func let_through(sim: MineSim, number: int) -> void:
	if is_hall(number):
		var doors: Array[Vector2i] = marked(number, "d")
		for cell: Vector2i in doors:
			JourneyGround.open(sim, cell)
		JourneyGround.settle(sim, doors)
		if ball < 0:
			ball = PERIOD * 3 / 4
	finish(sim, number)


## Where the great pendulum is, in tiles.
func ball_at() -> Vector2:
	var turn: float = -1.0 if ball < 0 else sin(TAU * float(ball) / float(PERIOD))
	var top: Vector2 = Vector2(float(SHAFT) + 0.5, float(places[ROWS.size()].y))
	return top + Vector2(WIDE * turn, sqrt(BALL_LINE * BALL_LINE - WIDE * WIDE * turn * turn))


func _swing_ball(sim: MineSim) -> void:
	if ball < 0:
		return
	ball += 1
	var gap: Vector2 = Vector2(sim.cell) + Vector2(0.5, 0.5) - ball_at()
	if absf(gap.x) > BALL.x or absf(gap.y) > BALL.y or sim.ticks - _hit < AGAIN:
		return
	_hit = sim.ticks
	sim.count("ball_hits")
	tell(sim, sim.cell, Sign.KNOCK)
	speed += 6.0 * (1.0 if gap.x >= 0.0 else -1.0)
	if sim.carries_heart:
		MineHeart.jerk(sim, JERK)
	else:
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * BREATH, 1.0)


## The great pendulum is still over him, or he is in its way.
func ball_waits(sim: MineSim) -> bool:
	return ball >= 0 and area(ROWS.size()).has_point(sim.cell) and _over_ball(sim) > -BALL.y


## Right over him it goes by before he would be past it.
func ball_is_near(sim: MineSim) -> bool:
	var over: float = _over_ball(sim)
	if ball < 0 or over < BALL.y or over > BALL.y + 1.5:
		return false
	var takes: int = roundi((BALL.y * 2.0 + 2.0) * float(MineCable.reel_ticks(sim)))
	for ahead: int in range(0, takes, 8):
		var off: float = WIDE * sin(TAU * float(ball + ahead) / float(PERIOD))
		if absf(off + float(SHAFT - sim.cell.x)) <= BALL.x:
			return true
	return false


## Rows from the lowest point of the great pendulum down to him.
func _over_ball(sim: MineSim) -> float:
	return float(sim.cell.y) + 0.5 - float(places[ROWS.size()].y) - BALL_LINE


## He is moved by the swing and not by his feet.
func leads(sim: MineSim, reel: bool) -> bool:
	return swings and not reel and wish.y == 0 and not sim.carries_heart


func goal(sim: MineSim) -> Vector2i:
	var number: int = next_place(sim)
	if number < 0:
		return Vector2i(-1, -1)
	if is_hall(number):
		return Vector2i(SHAFT, places[number].y + GONG_ROWS[mini(pair, PAIRS - 1)] + 1)
	for key: int in cracks:
		# The first of a wall is its top.
		var cell: Vector2i = MineWorld.cell_of(key)
		if area(number).has_point(cell):
			var row: int = cell.y + 1 - places[number].y
			if number == JourneyBells.PLACE:
				row = bells.goal(row)
			elif number == JourneyBob.PLACE:
				row = bob.stand(at - float(SHAFT) - 0.5, bob_side())
			return Vector2i(SHAFT, places[number].y + row)
	return Vector2i(-1, -1)


func press(_sim: MineSim) -> Vector2i:
	return Vector2i.RIGHT


func progress(sim: MineSim) -> Vector2i:
	var number: int = place_at(sim.cell)
	if number < 0 or is_done(number):
		return Vector2i.ZERO
	if is_hall(number):
		return Vector2i(pair * need(sim) + strokes, PAIRS * need(sim))
	return Vector2i(WALLS[number] - ceili(float(_walls_of(number)) / 3.0), WALLS[number])


func save() -> Dictionary:
	var data: Dictionary = super()
	var walls: Array = []
	for key: int in cracks:
		walls.append([key, cracks[key]])
	data.merge({"cracks": walls, "strokes": strokes, "pair": pair, "side": side, "ball": ball})
	data.merge({"bells": bells.save(), "bob": bob.save()})
	return data


func restore(data: Dictionary) -> void:
	for raw: Variant in Loose.list(data.get("cracks", [])):
		var pair: Vector2i = Loose.pair(raw)
		if pair.x > 0:
			cracks[pair.x] = clampi(pair.y, 1, HITS)
	bells.restore(data.get("bells", []))
	bob.restore(data.get("bob", []))
	strokes = clampi(Loose.whole(data.get("strokes", 0)), 0, STROKES)
	pair = clampi(Loose.whole(data.get("pair", 0)), 0, PAIRS)
	side = clampi(Loose.whole(data.get("side", 0)), -1, 1)
	ball = maxi(Loose.whole(data.get("ball", -1)), -1)
