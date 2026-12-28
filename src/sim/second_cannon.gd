class_name SecondCannon
extends JourneySecond
## Iron, the lanes: each lane is a gun. Balls of iron roll in over the anvil. Only the other pole
## picks one up, and only the lane of the ball's own pole shoots it down onto the bolts of the
## floor.

const MANY: int = 11
## From this ball on they turn round in his hands, after so many ticks.
const RESTLESS: int = 5
const TURNS: int = 150
## Where the balls lie, and the row over the lanes he drops them in from.
const RACK: Vector2i = Vector2i(8, 1)
const MOUTH: int = 3
const FLIES: int = 26
const RESTS: int = 24

## The pole of the ball that is there, whether he has it, the lane it flies in and ticks of that.
var ball: int = 1
var held: bool = false
var lane: int = -1
var flies: int = 0
var shot: int = 0


func kind() -> int:
	return Kind.CANNON


func begin(sim: MineSim, _way: Journey) -> void:
	_deal(sim)


func _deal(sim: MineSim) -> void:
	held = false
	lane = -1
	# Not the same three times: he has to go to the anvil.
	ball = -ball if sim.rng.chance(0.7) else ball


func update(sim: MineSim, way: Journey) -> bool:
	var poles: JourneyPoles = way as JourneyPoles
	if lane >= 0:
		flies += 1
		if flies < FLIES:
			return false
		shot += 1
		_tell(sim, foot(way), Journey.Second.HIT, shot)
		_deal(sim)
		return shot >= Journey.eased(sim, MANY)
	var rack: Vector2i = way.places[number] + RACK
	if not held:
		if (sim.cell - rack).length_squared() <= 1 and sim.move_left == 0:
			if poles.pole == -ball:
				held = true
				_tell(sim, rack, Journey.Second.TAKES)
			elif sim.ticks % 40 == 0:
				_tell(sim, rack, Journey.Second.MISSES)
		return false
	if shot >= RESTLESS and sim.ticks % TURNS == 0:
		ball = -ball
		_tell(sim, sim.cell, Journey.Second.TURNS)
	if poles.pole == ball:
		# With its own pole he pushes it off: it rolls back.
		held = false
		_tell(sim, sim.cell, Journey.Second.LOST)
	return false


func foot(way: Journey) -> Vector2i:
	return way.marked(number, "d")[0]


func lane_under(way: Journey, cell: Vector2i) -> int:
	if cell.y != way.places[number].y + MOUTH:
		return -1
	return (way as JourneyPoles).lane_at(number, cell + Vector2i.DOWN)


func leads(sim: MineSim, way: Journey, reel: bool) -> bool:
	if not held or reel or way.wish.y <= 0 or sim.move_left > 0:
		return false
	var under: int = lane_under(way, sim.cell)
	if under < 0:
		return false
	if (way as JourneyPoles).plate(number, under) == ball:
		lane = under
		flies = 0
		held = false
		_tell(sim, sim.cell, Journey.Second.SHOOTS)
	elif sim.ticks % RESTS == 0:
		_tell(sim, sim.cell, Journey.Second.FAILS)
	return true


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	var poles: JourneyPoles = way as JourneyPoles
	if not held and poles.pole != -ball and lane < 0:
		return way.marked(number, "k")[0] + Vector2i.UP
	if held:
		var gun: int = 0 if poles.plate(number, 0) == ball else 1
		return way.places[number] + Vector2i(4 if gun == 0 else 12, MOUTH)
	return way.places[number] + RACK


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var strikes: bool = lane < 0 and not held and (way as JourneyPoles).pole != -ball
	return Vector2i.DOWN if held or strikes else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(shot, MANY)


func next() -> int:
	return Kind.ROLLING


func save() -> Dictionary:
	return {"ball": ball, "shot": shot}


func restore(data: Dictionary) -> void:
	ball = -1 if Loose.whole(data.get("ball", 1)) < 0 else 1
	shot = clampi(Loose.whole(data.get("shot", 0)), 0, MANY)
