class_name LavaFlow
extends RefCounted
## Lava that runs through the channels of a place, drop by drop: down where it can, else aside to
## the nearest way down. What has nowhere to go, or has run too far, is stone again. So a wrong hole
## fills up by itself and nothing is ever ruined. See JourneyForge.

## Ticks for a cell, ticks between two drops of a pour, and how far a drop looks for a way down.
const STEP: int = 5
const APART: int = 9
const SEES: int = 22
## Share of the tank a drop costs who stands in its way.
const BURN: float = 0.05
## Ticks a cell still glows after a drop went through.
const GLOW: int = 70

## x, y and the cells a drop can still run, and those that are still in the pot.
var drops: Array[Vector3i] = []
var left: int = 0
var heat: int = 0
## Cells a drop went through, and in which tick. Only for the picture.
var glows: Dictionary[Vector2i, int] = {}

var _clock: int = 0
var _side: int = 1


func is_idle() -> bool:
	return left == 0 and drops.is_empty()


func pour(many: int, cells: int) -> void:
	left = many
	heat = cells
	_clock = 0


func stop() -> void:
	left = 0
	drops.clear()


## Share of the way to the next cell, for the picture.
func share() -> float:
	return float(_clock % STEP) / float(STEP)


func tick(sim: MineSim, way: JourneyForge, number: int) -> void:
	if is_idle():
		return
	if left > 0 and _clock % APART == 0:
		left -= 1
		var spout: Vector2i = way.marked(number, "s")[0]
		drops.append(Vector3i(spout.x, spout.y, heat))
	_clock += 1
	if _clock % STEP != 0:
		return
	var still: Array[Vector3i] = []
	for drop: Vector3i in drops:
		var next: Vector3i = _run(sim, way, number, drop)
		if next.z > 0:
			still.append(next)
	drops = still
	for cell: Vector2i in glows.keys():
		if sim.ticks - glows[cell] > GLOW:
			glows.erase(cell)


## Where a drop is after one step; z 0: it is gone.
func _run(sim: MineSim, way: JourneyForge, number: int, drop: Vector3i) -> Vector3i:
	var gone: Vector3i = Vector3i.ZERO
	var cell: Vector2i = Vector2i(drop.x, drop.y)
	var next: Vector2i = cell + Vector2i.DOWN
	if not _lets_in(sim, way, number, next):
		var aside: int = _aside(sim, way, number, cell)
		next = cell + Vector2i(aside, 0)
		if aside == 0:
			_cool(sim, way, number, cell)
			return gone
	if next == sim.cell:
		burn(sim)
		return gone
	glows[next] = sim.ticks
	if way.takes(sim, number, next):
		return gone
	if drop.z <= 1:
		_cool(sim, way, number, next)
		return gone
	return Vector3i(next.x, next.y, drop.z - 1)


func _lets_in(sim: MineSim, way: JourneyForge, number: int, cell: Vector2i) -> bool:
	return not sim.world.is_solid(cell.x, cell.y) or way.is_wanted(number, cell)


## The side with the nearer way down, 0 for none. Two that are alike have it in turn.
func _aside(sim: MineSim, way: JourneyForge, number: int, cell: Vector2i) -> int:
	var best: int = SEES + 1
	var side: int = 0
	_side = -_side
	for turn: int in [_side, -_side]:
		for far: int in range(1, SEES):
			var next: Vector2i = cell + Vector2i(turn * far, 0)
			if far >= best or not _lets_in(sim, way, number, next):
				break
			if way.is_wanted(number, next) or _lets_in(sim, way, number, next + Vector2i.DOWN):
				best = far
				side = turn
				break
	return side


func _cool(sim: MineSim, way: JourneyForge, number: int, cell: Vector2i) -> void:
	if cell == sim.cell or way.mark_at(number, cell) == "s":
		return
	sim.world.set_tile(cell.x, cell.y, Tiles.SLAG)
	sim.damage.erase(MineWorld.index(cell.x, cell.y))
	sim.dirty_cells.append(cell)
	sim.light_dirty = true
	Journey.tell(sim, cell, Journey.Sign.COOLS)


static func burn(sim: MineSim) -> void:
	var full: float = float(sim.gear.air_ticks)
	sim.air = maxf(sim.air - full * BURN, minf(sim.air, full * BURN))
	sim.count("burned")
	Journey.tell(sim, sim.cell, Journey.Sign.BURNS)


func save() -> Dictionary:
	var all: Array = []
	for drop: Vector3i in drops:
		all.append([drop.x, drop.y, drop.z])
	return {"drops": all, "left": left, "heat": heat, "clock": _clock}


func restore(data: Dictionary) -> void:
	drops.clear()
	for one: Variant in Loose.list(data.get("drops", [])):
		var row: Array = Loose.list(one)
		if row.size() == 3:
			var at: Vector2i = Loose.cell(row, Vector2i.ZERO)
			if MineWorld.in_grid(at.x, at.y):
				drops.append(Vector3i(at.x, at.y, clampi(Loose.whole(row[2]), 1, 99)))
	left = clampi(Loose.whole(data.get("left", 0)), 0, 99)
	heat = clampi(Loose.whole(data.get("heat", 0)), 0, 99)
	_clock = maxi(Loose.whole(data.get("clock", 0)), 0)
