class_name LightField
extends RefCounted
## What the headlamp reaches: light per tile with line of sight, and the tiles the miner
## has ever seen. The view draws darkness from it; the lamp upgrade widens it.

const SAMPLES_PER_TILE: float = 2.0
## Tiles beside a glass line that it lights, and how bright.
const GLASS_REACH: int = 2
const GLASS_LIGHT: int = 210

var lit: PackedByteArray = PackedByteArray()
var explored: PackedByteArray = PackedByteArray()
## Counts every time the light was worked out again, so the view reads it only then.
var version: int = 0


func _init() -> void:
	lit.resize(MineWorld.WIDTH * MineWorld.HEIGHT)
	explored.resize(MineWorld.WIDTH * MineWorld.HEIGHT)


func is_explored(x: int, y: int) -> bool:
	return MineWorld.in_grid(x, y) and explored[y * MineWorld.WIDTH + x] != 0


func light_at(x: int, y: int) -> int:
	return lit[y * MineWorld.WIDTH + x] if MineWorld.in_grid(x, y) else 0


## A cell that is known without a look at it, from a map.
func chart(x: int, y: int) -> void:
	explored[y * MineWorld.WIDTH + x] = 1
	version += 1


func explored_count() -> int:
	return explored.size() - explored.count(0)


## Recomputes the light around the miner. Solid tiles stop the light but are lit themselves.
func update(world: MineWorld, cell: Vector2i, radius: float) -> void:
	version += 1
	lit.fill(0)
	var reach: int = ceili(radius)
	var origin: Vector2 = Vector2(cell) + Vector2(0.5, 0.5)
	for y: int in range(maxi(cell.y - reach, 0), mini(cell.y + reach, MineWorld.HEIGHT - 1) + 1):
		for x: int in range(maxi(cell.x - reach, 0), mini(cell.x + reach, MineWorld.WIDTH - 1) + 1):
			var target: Vector2 = Vector2(x + 0.5, y + 0.5)
			var distance: float = origin.distance_to(target)
			if distance > radius + 0.5:
				continue
			if not _sees(world, origin, target, distance, Vector2i(x, y)):
				continue
			var at: int = y * MineWorld.WIDTH + x
			var strength: float = clampf(1.0 - distance / (radius + 0.5), 0.0, 1.0)
			lit[at] = clampi(int(sqrt(strength) * 255.0), 40, 255)
			explored[at] = 1


## Something that shines by itself: everything round it that is not behind rock.
func glow(cell: Vector2i, reach: int) -> void:
	version += 1
	for y: int in range(maxi(cell.y - reach, 0), mini(cell.y + reach, MineWorld.HEIGHT - 1) + 1):
		for x: int in range(maxi(cell.x - reach, 0), mini(cell.x + reach, MineWorld.WIDTH - 1) + 1):
			var far: float = Vector2(Vector2i(x, y) - cell).length() / (float(reach) + 0.5)
			if far >= 1.0:
				continue
			var at: int = y * MineWorld.WIDTH + x
			lit[at] = maxi(lit[at], int(sqrt(1.0 - far) * float(GLASS_LIGHT)))
			explored[at] = 1


## A cable of glass carries light: the cells it runs through and the rock beside them.
func shine(cells: Array[Vector2i]) -> void:
	version += 1
	for cell: Vector2i in cells:
		for dy: int in range(-GLASS_REACH, GLASS_REACH + 1):
			for dx: int in range(-GLASS_REACH, GLASS_REACH + 1):
				var x: int = cell.x + dx
				var y: int = cell.y + dy
				if not MineWorld.in_grid(x, y):
					continue
				var at: int = y * MineWorld.WIDTH + x
				var strength: int = GLASS_LIGHT / (1 + dx * dx + dy * dy)
				lit[at] = maxi(lit[at], strength)
				explored[at] = 1


func _sees(
	world: MineWorld, origin: Vector2, target: Vector2, distance: float, goal: Vector2i
) -> bool:
	var steps: int = ceili(distance * SAMPLES_PER_TILE)
	for step: int in range(1, steps):
		var point: Vector2 = origin.lerp(target, float(step) / float(steps))
		var cell: Vector2i = Vector2i(floori(point.x), floori(point.y))
		if cell != goal and world.is_solid(cell.x, cell.y):
			return false
	return true
