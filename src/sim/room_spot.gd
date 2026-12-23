class_name RoomSpot
extends RefCounted
## Finds ground for a room in a mine that is finished already: clear of the other rooms, of the
## first shaft and of everything that must stay. Static functions on a MineWorld, used by the
## passes that come after the generators.

const TRIES: int = 160
## The way down from the winch stays free of rooms as far as this.
const SHAFT_ROWS: int = 8
const SHAFT_GAP: int = 3
## What a room never lies on.
const KEPT: PackedInt32Array = [
	Tiles.RELIC,
	Tiles.SEAL,
	Tiles.GATE,
	Tiles.LOCK,
	Tiles.NEST,
	Tiles.TIMBER,
	Tiles.VENT,
	Tiles.PULSE,
	Tiles.CAUL,
	Tiles.SKIN
]


## A corner in these rows for a room of this size, (-1, -1) when there is none.
static func find(world: MineWorld, rng: SimRng, size: Vector2i, rows: Vector2i) -> Vector2i:
	for attempt: int in TRIES:
		var at: Vector2i = Vector2i(
			rng.range_int(2, MineWorld.WIDTH - 2 - size.x),
			rng.range_int(rows.x, maxi(rows.y - size.y, rows.x))
		)
		if is_free(world, Rect2i(at, size)):
			return at
	return Vector2i(-1, -1)


static func is_free(world: MineWorld, area: Rect2i) -> bool:
	var near: bool = (
		area.end.x > MineWorld.SHAFT_X - SHAFT_GAP
		and area.position.x <= MineWorld.SHAFT_X + SHAFT_GAP
	)
	if near and area.position.y < SHAFT_ROWS:
		return false
	for room: Vector4i in world.rooms:
		var other: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
		if area.grow(1).intersects(other):
			return false
	for valve: Vector2i in world.valves:
		if area.has_point(valve):
			return false
	# Nothing loose may hang over it either.
	for y: int in range(area.position.y - 1, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var kind: int = world.tile(x, y)
			if KEPT.has(kind) or Tiles.falls(kind):
				return false
	return true
