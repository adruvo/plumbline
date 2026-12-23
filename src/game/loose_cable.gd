class_name LooseCable
extends RefCounted
## A length of cable that nothing holds tight any more: links on a string that whip, fall, bend
## over the rock and come to rest. Only for the eye, the sim knows nothing of it. The first link
## is tied to something (a bend of the rock, the harness of the miner), the last one is free or
## finds back to the place where it can be spliced. Runs in fixed steps, so it moves the same at
## every frame rate, and rests when nothing moves.

const CELL: float = 16.0
## World units between two links, and how much looser than taut the cable is.
const LINK: float = 4.0
const SLACK: float = 1.05
const REACH_SQUARED: float = LINK * SLACK * LINK * SLACK
const STEP: float = 1.0 / 60.0
const GRAVITY: float = 430.0
const DRAG: float = 0.982
const PASSES: int = 5
## More links than this are not moved: what lies further up stays as it was.
const MOST: int = 52
## Steps until the pull on the free end is at its strongest.
const PULL_STEPS: float = 40.0
const CALM_STEPS: int = 24

var links: PackedVector2Array = PackedVector2Array()
var world: MineWorld
## Where somebody pulls the free end to, INF as long as it may lie where it fell.
var home: Vector2 = Vector2.INF
## Counts every step it took: a picture of it is good until then.
var moves: int = 0

var _before: PackedVector2Array = PackedVector2Array()
var _time: float = 0.0
var _quiet: int = 0
var _pulled: int = 0
var _changes: int = -1
## The rock around the links when the mine last changed, see _bed().
var _lies_on: int = 0


## line runs from what holds the cable to its free end.
func _init(line: PackedVector2Array, mine: MineWorld) -> void:
	world = mine
	links = in_links(line, MOST)
	for at: int in links.size():
		links[at] = _beside_rock(links[at])
	_before = links.duplicate()


## The last links of a line, from its end backwards, all LINK apart.
static func in_links(line: PackedVector2Array, most: int) -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	var left: float = 0.0
	for at: int in range(line.size() - 1, 0, -1):
		var long: float = line[at].distance_to(line[at - 1])
		while left < long and found.size() < most:
			found.append(line[at].lerp(line[at - 1], left / maxf(long, 0.001)))
			left += LINK
		left -= long
	if found.size() < most and not line.is_empty():
		found.append(line[0])
	found.reverse()
	return found


## The pull is gone from one moment to the next: the free end jumps back along the line and
## throws waves.
func lash(speed: float) -> void:
	var last: int = links.size() - 1
	for at: int in range(1, last + 1):
		var near: float = exp(-float(last - at) / 12.0)
		var back: Vector2 = (links[at - 1] - links[at]).normalized()
		var side: Vector2 = back.orthogonal() * sin(float(last - at) * 0.55)
		var push: Vector2 = (back * 0.9 + side * 0.7) * speed * near
		_before[at] = links[at] - push * STEP
	_quiet = 0


func is_calm() -> bool:
	return _quiet >= CALM_STEPS


## Something under it changed.
func wake() -> void:
	_quiet = 0


## Somebody takes the free end and draws it to a place.
func pull_to(at: Vector2) -> void:
	if home != at:
		home = at
		_pulled = 0
		wake()


## Moves on. root: where the first link is tied now.
func advance(delta: float, root: Vector2) -> void:
	if links.is_empty():
		return
	if links[0].distance_squared_to(root) > 0.01:
		# He walked on.
		wake()
	if _changes != world.changes:
		# Somewhere in the mine. Only rock it lies on wakes it.
		_changes = world.changes
		var bed: int = _bed()
		if bed != _lies_on:
			_lies_on = bed
			wake()
	if is_calm():
		return
	_time = minf(_time + delta, STEP * 4.0)
	while _time >= STEP:
		_time -= STEP
		_step(root)


## The free end is taken in, down to this many links.
func take_in(keep: int) -> void:
	if links.size() > maxi(keep, 2):
		moves += 1
		links.resize(links.size() - 1)
		_before.resize(links.size())


## The line to draw, without the spikes of two links that fold.
func line() -> PackedVector2Array:
	if links.size() < 3:
		return links.duplicate()
	var soft: PackedVector2Array = PackedVector2Array([links[0]])
	for at: int in range(1, links.size() - 1):
		soft.append(links[at] * 0.5 + (links[at - 1] + links[at + 1]) * 0.25)
	soft.append(links[links.size() - 1])
	return soft


func _step(root: Vector2) -> void:
	moves += 1
	var last: int = links.size() - 1
	var moved: float = 0.0
	for at: int in range(1, last + 1):
		var now: Vector2 = links[at]
		if _in_rock(now):
			# Only the pull of its neighbours brings it out again.
			_before[at] = now
			continue
		var way: Vector2 = ((now - _before[at]) * DRAG).limit_length(9.0)
		way.y += GRAVITY * STEP * STEP
		var next: Vector2 = _slide(now, way)
		_before[at] = now
		if not is_equal_approx(next.y, now.y + way.y):
			# On the ground it drags.
			_before[at].x = lerpf(now.x, next.x, 0.55)
		links[at] = next
	links[0] = root
	for number: int in PASSES:
		# To and fro, so neither end is stiffer than the other.
		if number % 2 == 0:
			for at: int in range(1, last + 1):
				if links[at].distance_squared_to(links[at - 1]) > REACH_SQUARED:
					_tie(at)
		else:
			for at: int in range(last, 0, -1):
				if links[at].distance_squared_to(links[at - 1]) > REACH_SQUARED:
					_tie(at)
	if home != Vector2.INF:
		_pulled += 1
		links[last] = links[last].lerp(home, minf(float(_pulled) / PULL_STEPS, 1.0) * 0.2)
	for at: int in range(1, last + 1):
		moved = maxf(moved, links[at].distance_squared_to(_before[at]))
	_quiet = _quiet + 1 if moved < 0.012 else 0
	if _quiet == CALM_STEPS:
		_lies_on = _bed()


## One number for the rock and the air around every link.
func _bed() -> int:
	var found: PackedByteArray = PackedByteArray()
	for at: Vector2 in links:
		for side: Vector2 in [Vector2(0.0, 3.0), Vector2(-3.0, 0.0), Vector2(3.0, 0.0)]:
			found.append(1 if _in_rock(at + side) else 0)
	return hash(found)


## Two links may not be further apart than the cable between them.
func _tie(at: int) -> void:
	var way: Vector2 = links[at] - links[at - 1]
	var long: float = way.length()
	var pull: Vector2 = way / long * (long - LINK * SLACK)
	if at > 1 and long <= LINK * 3.0:
		# Nearly always both have air where they are pulled to.
		var one: Vector2 = links[at] - pull * 0.5
		var other: Vector2 = links[at - 1] + pull * 0.5
		if not _in_rock(one) and not _in_rock(other):
			links[at] = one
			links[at - 1] = other
			return
	# Caught on both sides of a rock: it comes loose rather than stretch.
	var torn: bool = long > LINK * 3.0
	if at == 1:
		links[at] = links[at] - pull if torn else _slide(links[at], -pull)
		return
	links[at] = links[at] - pull * 0.5 if torn else _slide(links[at], -pull * 0.5)
	links[at - 1] = links[at - 1] + pull * 0.5 if torn else _slide(links[at - 1], pull * 0.5)


## As far as the rock lets a link go: the whole way, or along the wall.
func _slide(from: Vector2, way: Vector2) -> Vector2:
	var to: Vector2 = from + way
	if not _in_rock(to) or _in_rock(from):
		return to
	if not _in_rock(Vector2(to.x, from.y)):
		return Vector2(to.x, from.y)
	if not _in_rock(Vector2(from.x, to.y)):
		return Vector2(from.x, to.y)
	return from


## A taut cable lies on the edge of the rock: half a step out of it, it can fall.
func _beside_rock(at: Vector2) -> Vector2:
	if not _in_rock(at):
		return at
	for way: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		if not _in_rock(at + way * 1.2):
			return at + way * 1.2
	for way: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		if not _in_rock(at + way * 1.2):
			return at + way * 1.2
	return at


## Asked hundreds of times a frame while a cable falls, so it reads the tiles itself.
func _in_rock(at: Vector2) -> bool:
	var x: int = floori(at.x / CELL)
	var y: int = floori(at.y / CELL)
	if x < 0 or x >= MineWorld.WIDTH or y >= MineWorld.HEIGHT:
		return true
	return y >= 0 and world.tiles[y * MineWorld.WIDTH + x] != Tiles.EMPTY
