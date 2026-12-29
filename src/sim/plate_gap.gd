class_name PlateGap
extends RefCounted
## The gap in a plate no drill bites. A room of the mine may lie over it or under it with walls of
## the same rock: this says whether somebody still gets through. Static functions.

const WAYS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

## Cells outside of all rooms he has to get to: a strip between two rooms leads nowhere either.
const FREE: int = 120


## True when one of the cells of this gap has a way on, up and down. thick: rows of the plate.
static func leads_on(world: MineWorld, gap: int, wide: int, row: int, thick: int = 1) -> bool:
	for x: int in range(gap, gap + wide):
		var is_open: bool = true
		for y: int in range(row, row + thick):
			is_open = is_open and not _is_wall(world, Vector2i(x, y))
		if not is_open or not leads_out(world, Vector2i(x, row - 1), 0, row - 1):
			continue
		if leads_out(world, Vector2i(x, row + thick), row + thick, MineWorld.HEIGHT - 1):
			return true
	return false


## Whether there is a way from here, between these rows, to enough rock that belongs to no room.
static func leads_out(world: MineWorld, from: Vector2i, top: int, bottom: int) -> bool:
	var waits: Array[Vector2i] = [from]
	var seen: Dictionary[Vector2i, bool] = {from: true}
	var free: int = 0
	while not waits.is_empty():
		var cell: Vector2i = waits.pop_back()
		if _is_wall(world, cell) or cell.y < top or cell.y > bottom:
			continue
		free += 0 if _is_in_a_room(world, cell) else 1
		if free >= FREE:
			return true
		for way: Vector2i in WAYS:
			if not seen.has(cell + way):
				seen[cell + way] = true
				waits.append(cell + way)
	return false


static func _is_wall(world: MineWorld, cell: Vector2i) -> bool:
	return world.is_solid(cell.x, cell.y) and Tiles.hp(world.tile(cell.x, cell.y)) <= 0


static func _is_in_a_room(world: MineWorld, cell: Vector2i) -> bool:
	for room: Vector4i in world.rooms:
		if Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x)).has_point(cell):
			return true
	return false
