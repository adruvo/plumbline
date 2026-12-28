class_name JourneyBob
extends RefCounted
## The third gulf of the Hollow mine: its walls are too thick for a miner, but a ball of iron hangs
## between them. He swings against it, and it takes his swing: a few times in step, and the ball
## breaks the wall. After the upper walls its chain runs out to the lower ones. See JourneySwing.

const PLACE: int = 2
## Rows it hangs in, how long its chain is for the swing, how wide it is and how near he comes.
const ROWS: PackedInt32Array = [6, 12]
const LINE: float = 18.0
const RADIUS: float = 1.4
const NEAR: float = 1.5
const WALL: float = 6.5
## Tiles a second it needs at the wall, what a knock and a wall leave of its swing, and the hits
## every wall takes from it.
const HARD: float = 2.0
const KEEPS: float = 0.98
const BOUNCE: float = 0.45
const HITS: int = 3
## Under this they lean on each other, and rows over it in which he is out of its way.
const LEANS: float = 1.0
const OVER: int = 2
const FALL: float = 0.05

## Tiles from the middle, tiles a second, and the walls it hangs between: 0 the upper ones.
var at: float = 0.0
var speed: float = 0.0
var level: int = 0
## The last time he met it was a knock.
var knocks: bool = false
## Where its chain has run out to, in rows.
var row: float = float(ROWS[0])


## Returns the side of a wall it has hit hard enough, 0 for none.
func update(number_of_ticks: int = 1) -> int:
	var second: float = float(number_of_ticks) / float(Loadout.TICKS_PER_SECOND)
	row = minf(row + FALL, float(ROWS[level]))
	speed -= JourneySwing.PULL / LINE * at * second
	speed *= 1.0 - JourneySwing.DRAG * second
	at += speed * second
	var end: float = WALL - RADIUS
	if absf(at) < end:
		return 0
	var side: int = signi(int(signf(at)))
	var hard: float = absf(speed)
	at = end * float(side)
	speed *= -BOUNCE
	return side if hard >= HARD else 0


## He swings against it, at this place and as fast: returns how fast he goes on. The two of them are
## alike heavy, so each takes the swing of the other.
func meet(his_at: float, his_speed: float) -> float:
	var gap: float = at - his_at
	knocks = false
	if absf(gap) > NEAR or (his_speed - speed) * gap <= 0.0:
		return his_speed
	if absf(his_speed - speed) < LEANS:
		speed = (his_speed + speed) * 0.5
		return speed
	knocks = true
	var given: float = his_speed * KEEPS
	his_speed = speed * KEEPS
	speed = given
	return his_speed


func is_level(cell_row: int) -> bool:
	return absf(float(cell_row) - row) <= 1.0


## The walls it hung between are gone.
func sink() -> void:
	level = mini(level + 1, ROWS.size() - 1)


## What he presses to give it more: with his swing, and from a stand away from the wall he wants.
func lean(his_speed: float, side: int) -> int:
	if absf(his_speed) < 0.1:
		return -side
	return 1 if his_speed > 0.0 else -1


## Where he hangs to break the wall on this side: beside the ball, or over it until he has swung to
## the other side of it.
func stand(his_at: float, side: int) -> int:
	return ROWS[level] if (at - his_at) * float(side) > 0.0 else ROWS[level] - OVER


func save() -> Array:
	return [at, speed, level]


func restore(data: Variant) -> void:
	var parts: Array = Loose.list(data)
	if parts.size() != 3:
		return
	at = clampf(Loose.number(parts[0]), -WALL, WALL)
	speed = clampf(Loose.number(parts[1]), -20.0, 20.0)
	level = clampi(Loose.whole(parts[2]), 0, ROWS.size() - 1)
	row = float(ROWS[level])
