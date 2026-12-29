class_name JourneyGround
extends RefCounted
## Builds the places of a journey into a mine nobody was in yet: whatever lay there before is gone,
## and the chamber of the heart is walled in under its last hall. Static functions on a MineSim.

const SHAFT: int = MineWorld.SHAFT_X
const HALF: int = DeepGenerator.CHAMBER_HALF
const LOOT: int = 4
const WAY: int = 5
## Armor of what no drill bites.
const HARD: int = 99
const HARSH: PackedInt32Array = [Tiles.HOTROCK, Tiles.MAGMA, Tiles.VENT, Tiles.PULSE]


## The chamber lies under the middle of the last hall, in rock no drill bites. Its throat is open
## as far as the floor of the hall.
static func seal(sim: MineSim) -> void:
	var top: int = MineWorld.HEART_ROW
	var rows: int = DeepGenerator.CHAMBER_ROWS
	sim.items.erase(MineWorld.index(sim.heart_home.x, sim.heart_home.y))
	clear(sim, Rect2i(1, top - 2, MineWorld.WIDTH - 2, MineWorld.HEIGHT - top + 1))
	for y: int in range(top - 2, MineWorld.HEIGHT - 1):
		for x: int in range(1, MineWorld.WIDTH - 1):
			var dx: int = absi(x - SHAFT)
			var corner: bool = dx >= HALF and (y <= top or y >= top + rows - 1)
			var inside: bool = y >= top and y < top + rows and dx <= HALF and not corner
			var skin: bool = y >= top - 1 and y <= top + rows and dx <= HALF + 1
			var kind: int = Tiles.CAUL if skin else Tiles.BEDROCK
			if inside or (y < top and dx <= 1):
				kind = Tiles.EMPTY
			sim.world.set_tile(x, y, kind)
	sim.heart_home = Vector2i(SHAFT, top + rows - 1)
	sim.world.heart = sim.heart_home
	sim.items[MineWorld.index(sim.heart_home.x, sim.heart_home.y)] = RoomTable.Item.HEART


## Puts a room of RoomTable here. layer: 2 to 5.
static func stamp(sim: MineSim, room: int, corner: Vector2i, layer: int) -> void:
	var size: Vector2i = RoomTable.size(room)
	clear(sim, Rect2i(corner, size))
	for dy: int in size.y:
		for dx: int in size.x:
			var at: Vector2i = corner + Vector2i(dx, dy)
			var mark: String = RoomTable.mark(room, dx, dy)
			match mark:
				"#":
					if not sim.world.is_solid(at.x, at.y):
						sim.world.set_tile(at.x, at.y, MineGenerator.plain(layer - 1))
				"a":
					sim.world.set_tile(at.x, at.y, RoomTable.GOOD_ORE[layer - 1])
				"b":
					sim.world.set_tile(at.x, at.y, RoomTable.BEST_ORE[layer - 1])
				":", "+", "*":
					sim.world.set_tile(at.x, at.y, Tiles.CLAY)
				"%":
					sim.world.set_tile(at.x, at.y, Tiles.STONE)
				"&", "=", "m", "n", "h", "8":
					sim.world.set_tile(at.x, at.y, Tiles.BEDROCK)
				"c", "d", "g", "1", "2", "3", "4", "5", "6", "7", "k", "u", "o":
					sim.world.set_tile(at.x, at.y, Tiles.BEDROCK)
				_:
					var kind: int = RoomTable.MARKS.get(mark, Tiles.EMPTY)
					sim.world.set_tile(at.x, at.y, kind)
			if mark == "L":
				var ore: int = Tiles.ore_index(RoomTable.GOOD_ORE[layer - 1])
				MineItems.add_drop(sim, at, ore, LOOT)
			elif mark == "x" and RoomTable.items(room).x >= 0:
				sim.items[MineWorld.index(at.x, at.y)] = RoomTable.items(room).x
	sim.rooms.append(Vector4i(room, corner.x, corner.y, 0))


## Nothing burns or holds the cable of who goes down to this row from the winch over it: the mine is
## to be about its own heart, and not about a hot stone beside the way.
static func calm(sim: MineSim, row: int) -> void:
	for y: int in range(row - 1, MineWorld.LAYER2_ROW, -1):
		if sim.world.tile(SHAFT, y) == Tiles.SEAL:
			return
		for x: int in range(SHAFT - WAY, SHAFT + WAY + 1):
			if HARSH.has(sim.world.tile(x, y)):
				sim.world.set_tile(x, y, MineGenerator.plain(MineWorld.layer_of(y) - 1))
	sim.vents.assign(sim.world.cells_of(Tiles.VENT))
	sim.pulses.assign(sim.world.cells_of(Tiles.PULSE))


## The cells of a room with this mark.
static func marked(room: int, corner: Vector2i, wanted: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var size: Vector2i = RoomTable.size(room)
	for dy: int in size.y:
		for dx: int in size.x:
			if RoomTable.mark(room, dx, dy) == wanted:
				cells.append(corner + Vector2i(dx, dy))
	return cells


## Nothing of the old mine is left in here.
static func clear(sim: MineSim, area: Rect2i) -> void:
	var kept: Array[Vector4i] = []
	for room: Vector4i in sim.rooms:
		var place: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
		if not area.intersects(place):
			kept.append(room)
	sim.rooms = kept
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var key: int = MineWorld.index(x, y)
			sim.items.erase(key)
			sim.drops.erase(key)
			sim.water.erase(key)
	var outside: Callable = func(cell: Vector2i) -> bool: return not area.has_point(cell)
	sim.vents.assign(sim.vents.filter(outside))
	sim.pulses.assign(sim.pulses.filter(outside))
	sim.glands.assign(sim.glands.filter(outside))
	sim.valves.assign(sim.valves.filter(outside))


## A tile is gone without a wound the living rock would close.
static func open(sim: MineSim, cell: Vector2i) -> void:
	var kind: int = sim.world.tile(cell.x, cell.y)
	if kind == Tiles.EMPTY or not MineWorld.in_grid(cell.x, cell.y):
		return
	sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	sim.damage.erase(MineWorld.index(cell.x, cell.y))
	sim.dirty_cells.append(cell)
	sim.light_dirty = true
	sim.emit(MineSim.Ev.BREAK, cell, kind)


## After some of them: the cable falls into place, loose rock comes down.
static func settle(sim: MineSim, cells: Array[Vector2i]) -> void:
	if not sim.cable_cut:
		sim.rope.relax()
	sim.rigging.settle(sim)
	for cell: Vector2i in cells:
		MineDig.loosen_above(sim, cell)


## A room of the mine may have its walls right over a place, or together with a broken plate close
## the way on under it: nobody would ever get through. Under every winch there is a way straight
## down to the place that a drill can take, and under the place one to the next winch.
static func open_ways(sim: MineSim, way: Journey) -> void:
	for number: int in way.count():
		var area: Rect2i = way.area(number)
		if not way.is_done(number):
			var top: int = MineWorld.LANDING.y if number == 0 else MineWorld.STATIONS[number - 1].y
			_soften(sim, top + 1, area.position.y)
		if number < MineWorld.STATIONS.size():
			var winch: Vector2i = MineWorld.STATIONS[number]
			if winch.y > sim.anchor.y and not _leads_up(sim, winch, way, number):
				_soften(sim, area.end.y, winch.y)


## What no drill bites becomes plain rock in the middle of these rows.
static func _soften(sim: MineSim, from: int, to: int) -> void:
	for y: int in range(from, to):
		for x: int in range(SHAFT - 1, SHAFT + 2):
			var cell: Vector2i = Vector2i(x, y)
			if not _drills(sim, cell):
				sim.vents.erase(cell)
				sim.pulses.erase(cell)
				sim.world.set_tile(x, y, MineGenerator.plain(MineWorld.layer_of(y) - 1))


static func _drills(sim: MineSim, cell: Vector2i) -> bool:
	return Tiles.armor(sim.world.tile(cell.x, cell.y)) < HARD


## Whether one can dig from the winch up to the floor of the place over it.
static func _leads_up(sim: MineSim, winch: Vector2i, way: Journey, number: int) -> bool:
	var area: Rect2i = way.area(number)
	var doors: Array[Vector2i] = way.marked(number, "d")
	var under: Dictionary[int, bool] = {}
	for door: Vector2i in doors:
		under[door.x] = true
	if doors.is_empty():
		under[SHAFT] = true
	var seen: Dictionary[Vector2i, bool] = {winch: true}
	var open_ones: Array[Vector2i] = [winch]
	while not open_ones.is_empty():
		var cell: Vector2i = open_ones.pop_back()
		if cell.y == area.end.y and under.has(cell.x):
			return true
		for step: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
			var next: Vector2i = cell + step
			if seen.has(next) or next.y < area.end.y or next.y > winch.y:
				continue
			seen[next] = true
			if MineWorld.in_grid(next.x, next.y) and _drills(sim, next):
				open_ones.append(next)
	return false
