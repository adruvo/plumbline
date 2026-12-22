class_name MinerSenses
extends RefCounted
## What the miner notices around him, so his eyes can warn the player. Reads the sim, says
## nothing about rules. Static.

## Tiles from which he sees something coming.
const SIGHT: int = 4
const NEAR: int = 2


## The way to the nearest thing that can hurt him, in tiles. Zero when all is calm.
static func danger(sim: MineSim) -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	for rock: Vector4i in sim.rocks:
		best = _nearer(sim, best, Vector2i(rock.x, rock.y), SIGHT)
	for wobble: Vector3i in sim.wobbles:
		best = _nearer(sim, best, Vector2i(wobble.x, wobble.y), SIGHT)
	for bomb: Vector3i in sim.bombs:
		best = _nearer(sim, best, Vector2i(bomb.x, bomb.y), SIGHT)
	for source: Dictionary[int, int] in [sim.gas, sim.jets, sim.swell, sim.lava]:
		if source.is_empty():
			continue
		for y: int in range(-NEAR, NEAR + 1):
			for x: int in range(-NEAR, NEAR + 1):
				var at: Vector2i = sim.cell + Vector2i(x, y)
				if MineWorld.in_grid(at.x, at.y) and source.has(MineWorld.index(at.x, at.y)):
					best = _nearer(sim, best, at, NEAR)
	return best


## True when rock over or beside him is about to fall, or a fuse burns next to him.
static func comes_down(sim: MineSim) -> bool:
	for wobble: Vector3i in sim.wobbles:
		var way: Vector2i = Vector2i(wobble.x, wobble.y) - sim.cell
		if absi(way.x) < 2 and way.y <= 0 and way.y >= -SIGHT:
			return true
	for rock: Vector4i in sim.rocks:
		var way: Vector2i = Vector2i(rock.x, rock.y) - sim.cell
		if absi(way.x) < 2 and way.y <= 0 and way.y >= -SIGHT:
			return true
	for bomb: Vector3i in sim.bombs:
		if (Vector2i(bomb.x, bomb.y) - sim.cell).length_squared() <= NEAR * NEAR:
			return true
	return false


static func _nearer(sim: MineSim, best: Vector2i, at: Vector2i, reach: int) -> Vector2i:
	var way: Vector2i = at - sim.cell
	if way == Vector2i.ZERO:
		# On top of him: down is where it lies.
		way = Vector2i.DOWN
	if maxi(absi(way.x), absi(way.y)) > reach:
		return best
	if best == Vector2i.ZERO or way.length_squared() < best.length_squared():
		return way
	return best
