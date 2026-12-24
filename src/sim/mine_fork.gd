class_name MineFork
extends RefCounted
## The tuning hammer: the miner strikes the cable and the tone runs up it. A straight cable
## carries it far, every bend swallows a good part. What lies beside the cable answers: ore and
## chests ring back, skin stretched over a hole tears open for a while, buds burst, glands,
## valves and grubs hold still, magnets let go, and what hunts there runs off. But it wakes what
## sleeps, and glass cracks from it. MineSim.fork holds the state.

## Value of the event FORK.
enum Sign { STRUCK, OPENED, CLOSED, REFUSED, FADED, ANSWER }

## Ticks until the hammer can strike again.
const COOLDOWN: int = 420
## Tiles of tone a bend or a piton swallows, and cells it runs through in a tick.
const BEND_COST: float = 8.0
const PACE: int = 2
## Tiles beside the cable that hear it, and those a hunter hears it from.
const REACH: int = 2
const HUNTER_REACH: float = 5.0
const LEAST: float = 3.0
## Ticks a skin stays open, and glands, valves and grubs hold still.
const OPEN_TICKS: int = 900
const CALM_TICKS: int = 600
## Ticks in which magnets let go of a cable that rings.
const FREE_TICKS: int = 900
const GLASS_STRESS: float = 0.14
## Ticks after a strike in which the cable takes a beat of the heart without a jerk.
const STEADY_TICKS: int = 130

var rest: int = 0
var calm_left: int = 0
var steady: int = 0
var magnets_off: int = 0
## Ticks every torn skin still stays open, by tile index.
var open: Dictionary[int, int] = {}
## The cells the tone has yet to run through, from the miner up.
var way: Array[Vector2i] = []
## Pieces of ore that answered this strike.
var answers: int = 0

var _heard: bool = false


static func refusal(sim: MineSim) -> String:
	if sim.gear.fork <= 0.0:
		return "GAME_FORK_NONE"
	if sim.cable_cut:
		return "GAME_FORK_CUT"
	if sim.fork.rest > 0:
		return "GAME_FORK_REST"
	var out: float = sim.rope.length() + float(sim.rigging.steps_home(MineRigging.ring(sim)))
	return "GAME_FORK_NEAR" if sim.at_base() or out < LEAST else ""


func strike(sim: MineSim) -> bool:
	if not refusal(sim).is_empty():
		sim.emit(MineSim.Ev.FORK, sim.cell, Sign.REFUSED)
		return false
	rest = COOLDOWN
	answers = 0
	_heard = false
	way = carried(sim.rope, sim.gear.fork)
	if way.has(MineRigging.ring(sim)):
		way.append_array(RigRules.tone(sim))
	if sim.carries_heart:
		steady = STEADY_TICKS
	sim.count("strikes")
	sim.emit(MineSim.Ev.FORK, sim.cell, Sign.STRUCK)
	if sim.gear.cable == CableTable.GLASS:
		sim.strand.add_stress(sim, GLASS_STRESS)
	return true


## The cells a tone of this strength runs through, from the miner up the cable.
static func carried(rope: CableRope, strength: float) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var left: float = strength
	var from: Vector2 = Vector2(rope.end)
	for at: int in range(rope.points.size() - 1, -1, -1):
		var to: Vector2 = Vector2(rope.points[at])
		var steps: int = maxi(ceili(from.distance_to(to) / 2.0), 1)
		for step: int in steps + 1:
			var cell: Vector2i = rope.open_cell(from.lerp(to, float(step) / float(steps)))
			if cell.x >= 0 and (cells.is_empty() or cells[-1] != cell):
				cells.append(cell)
				left -= 1.0
			if left <= 0.0:
				return cells
		left -= BEND_COST
		from = to
	return cells


func update(sim: MineSim) -> void:
	rest = maxi(rest - 1, 0)
	if calm_left > 1 or not _would_pinch(sim):
		calm_left = maxi(calm_left - 1, 0)
	steady = maxi(steady - 1, 0)
	magnets_off = maxi(magnets_off - 1, 0)
	if not open.is_empty():
		_close_skins(sim)
	if way.is_empty():
		return
	for step: int in PACE:
		if way.is_empty() or sim.cable_cut:
			break
		var cell: Vector2i = way.pop_front()
		_ring(sim, cell)
	if way.is_empty() or sim.cable_cut:
		way.clear()
		sim.emit(MineSim.Ev.FORK, sim.cell, Sign.FADED)


## Valves do not start again in the middle of a beat, without a warning.
func _would_pinch(sim: MineSim) -> bool:
	if calm_left == 0:
		return false
	for valve: Vector2i in sim.valves:
		if MineLiving.beat_phase(sim, valve) > 0:
			return true
	return false


## Everything beside one cell of the cable hears the tone.
func _ring(sim: MineSim, cell: Vector2i) -> void:
	if cell.y < 0:
		return
	for dy: int in range(-REACH, REACH + 1):
		for dx: int in range(-REACH, REACH + 1):
			var near: Vector2i = cell + Vector2i(dx, dy)
			if not MineWorld.in_grid(near.x, near.y):
				continue
			var kind: int = sim.world.tile(near.x, near.y)
			var key: int = MineWorld.index(near.x, near.y)
			if sim.valves.has(near):
				calm_left = CALM_TICKS
			if Tiles.ore_index(kind) >= 0 or kind == Tiles.RELIC or sim.items.has(key):
				if not sim.light.is_explored(near.x, near.y):
					answers += 1
					sim.emit(MineSim.Ev.FORK, near, Sign.ANSWER)
				sim.light.chart(near.x, near.y)
			match kind:
				Tiles.SKIN:
					_tear(sim, near)
				Tiles.BUD:
					if absi(dx) + absi(dy) <= 1:
						sim.break_tile(near, false)
				Tiles.GLAND:
					sim.swell.erase(key)
					calm_left = CALM_TICKS
				Tiles.MAGNET:
					magnets_off = FREE_TICKS
				Tiles.NEST:
					sim.strand.gnaw.clear()
					calm_left = CALM_TICKS
	_heard = _heard or sim.tales.hunter.hear(sim, cell, HUNTER_REACH)
	sim.light_dirty = true


## A skin tears open with all of it that hangs together.
func _tear(sim: MineSim, first: Vector2i) -> void:
	var waiting: Array[Vector2i] = [first]
	while not waiting.is_empty():
		var at: Vector2i = waiting.pop_back()
		if sim.world.tile(at.x, at.y) != Tiles.SKIN:
			continue
		sim.world.set_tile(at.x, at.y, Tiles.EMPTY)
		sim.dirty_cells.append(at)
		open[MineWorld.index(at.x, at.y)] = OPEN_TICKS
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				waiting.append(at + Vector2i(dx, dy))
	sim.rope.relax()
	sim.rigging.settle(sim)
	sim.count("skins")
	sim.emit(MineSim.Ev.FORK, first, Sign.OPENED)


## It grows together again, but never through the cable or the miner.
func _close_skins(sim: MineSim) -> void:
	var held: Dictionary[int, bool] = {}
	var asked: bool = false
	for key: int in open.keys():
		open[key] -= 1
		if open[key] > 0:
			continue
		if not asked:
			asked = true
			held = MineLiving.held_open(sim)
		var cell: Vector2i = MineWorld.cell_of(key)
		var stays: bool = held.has(key) or sim.drops.has(key) or sim.items.has(key)
		if stays or sim.rock_at(cell) or sim.water.has(key):
			open[key] = 30
			continue
		open.erase(key)
		if not sim.world.is_solid(cell.x, cell.y):
			sim.world.set_tile(cell.x, cell.y, Tiles.SKIN)
			sim.dirty_cells.append(cell)
			sim.light_dirty = true
			sim.emit(MineSim.Ev.FORK, cell, Sign.CLOSED)


## A beat of the heart comes: true when a fresh tone takes it off the cable.
func takes_the_beat() -> bool:
	if steady <= 0:
		return false
	steady = 0
	return true


func save() -> Dictionary:
	var torn: Array = []
	for key: int in open:
		torn.append([key, open[key]])
	return {"rest": rest, "calm": calm_left, "free": magnets_off, "open": torn}


func restore(data: Dictionary) -> void:
	rest = clampi(Loose.whole(data.get("rest", 0)), 0, COOLDOWN)
	calm_left = clampi(Loose.whole(data.get("calm", 0)), 0, CALM_TICKS)
	magnets_off = clampi(Loose.whole(data.get("free", 0)), 0, FREE_TICKS)
	open.clear()
	var raw: Variant = data.get("open", [])
	if not raw is Array:
		return
	var torn: Array = raw
	for entry: Variant in torn:
		if entry is Array:
			var pair: Array = entry
			if pair.size() == 2:
				var key: int = Loose.whole(pair[0])
				if key >= 0 and key < MineWorld.WIDTH * MineWorld.HEIGHT:
					open[key] = clampi(Loose.whole(pair[1]), 1, OPEN_TICKS)
