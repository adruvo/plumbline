class_name FirstDives
extends RefCounted
## The first five trips of a new player. Each of them brings one thing nobody has met before:
## a map to find, a chest to decide about, a tremor to be afraid of, a man who knocks behind
## the rock, and a vein that beats. A thing is laid out while the miner stands at the winch, in
## ground nobody has seen, as deep as his cable goes. From the sixth trip on a mine is only
## what its seed made. MineSim.first holds the state, the rules are static functions on a MineSim.

enum Beat { MAP, CHEST, TREMOR, KNOCK, VEIN }

const COUNT: int = 5
## The opening of every mine that brings none of this.
const OVER: int = 6
const SEED_SALT: int = 0x51F1
## The room of every trip, -1 for the tremor.
const ROOMS: PackedInt32Array = [
	RoomTable.KEEPSAKE, RoomTable.HEAVY, -1, RoomTable.TRAPPED, RoomTable.VEIN
]
## Counters that say that a trip has shown what it had.
const MET: PackedStringArray = [
	"first_map", "first_chest", "first_tremor", "first_knock", "first_vein"
]
const TRIES: int = 240
## Free tiles between the shaft and a room, and the rows a room may lie in.
const GAP: Vector2i = Vector2i(2, 5)
const ROWS: Vector2i = Vector2i(7, 40)
## A room lies at most this many rows over the end of the cable.
const NEAR_END: int = 6
const SPARE: int = 3
## Tiles around the miner in which a map shows the ore.
const MAP_REACH: int = 11
## Paid at the winch for what hung on the cable.
const CHEST_PAY: int = 70
const MAN_PAY: int = 60
## How much longer the winch takes with it, and how much more air two people breathe.
const CHEST_SLOW: float = 1.8
const MAN_SLOW: float = 1.35
const MAN_DRAIN: float = 1.35
## Depth from which the ground may shake, how long it warns, and the pieces that fall.
const TREMOR_ROW: int = 8
const TREMOR_TICKS: int = 150
## Value of its two events: a tremor to be heard and seen that does not move the picture.
const TREMOR: int = 1
const TREMOR_FALLS: int = 2
const RIFT_CELLS: int = 9
const RIFT_ORE: PackedInt32Array = [Tiles.SILVER, Tiles.GOLD, Tiles.SILVER]
const KNOCK_TICKS: int = 170
const KNOCK_REACH: int = 14
## After the cut the rock closes the tunnels around the miner for this long, beat by beat.
const ROUSED_TICKS: int = 720
const ROUSED_BEAT: int = 120
const ROUSED_REACH: Vector2i = Vector2i(9, 9)

## First trips laid out so far.
var opening: int = OVER
## The heavy find that hangs on the cable, a RoomTable.Item, 0 for none.
var haul: int = 0
## Ticks until the rock splits, and ticks a cut vein still beats.
var tremor: int = 0
var roused: int = 0


func save() -> Dictionary:
	return {"opening": opening, "haul": haul, "tremor": tremor, "roused": roused}


## A descent from before the first trips had anything in them goes on without.
func restore(data: Dictionary) -> void:
	opening = clampi(Loose.whole(data.get("opening", OVER)), 0, OVER)
	haul = Loose.whole(data.get("haul", 0))
	if not is_heavy(haul):
		haul = 0
	tremor = clampi(Loose.whole(data.get("tremor", 0)), 0, TREMOR_TICKS)
	roused = clampi(Loose.whole(data.get("roused", 0)), 0, ROUSED_TICKS)


## A new mine for somebody who has made this many first trips. Nothing for anybody else.
static func begin(sim: MineSim, made: int) -> void:
	sim.first.opening = maxi(made, 0) if made < COUNT else OVER
	next(sim)


## Lays out what the next trip brings. Called at the surface.
static func next(sim: MineSim) -> void:
	if sim.first.opening >= COUNT:
		return
	var kind: int = ROOMS[sim.first.opening]
	if kind >= 0:
		var at: Vector2i = _spot(sim, RoomTable.size(kind))
		if at.x >= 0:
			_build(sim, kind, at)
	sim.first.opening += 1


## First trips made so far, for the profile: one that has not shown its thing comes again.
static func made(sim: MineSim) -> int:
	if sim.first.opening <= 0 or sim.first.opening > COUNT:
		return 0
	var last: int = sim.first.opening - 1
	return sim.first.opening if sim.tally.has(MET[last]) else last


## The profile keeps how many are made, and that the man behind the rock is up.
static func note(profile: Profile, sim: MineSim) -> void:
	profile.first_dives = maxi(profile.first_dives, made(sim))
	profile.rescued = profile.rescued or sim.tally.has("rescued")


## True on the trip that brings this, until it was met.
static func waits(sim: MineSim, beat: Beat) -> bool:
	return sim.first.opening == int(beat) + 1 and not sim.tally.has(MET[beat])


static func update(sim: MineSim) -> void:
	if sim.first.roused > 0:
		_close_in(sim)
	if sim.first.tremor > 0:
		sim.first.tremor -= 1
		if sim.first.tremor == 0:
			_tear_open(sim)
	elif waits(sim, Beat.TREMOR) and sim.cell.y >= TREMOR_ROW and not sim.cable_cut:
		_shake(sim)
	if sim.ticks % KNOCK_TICKS == 0 and sim.first.haul == 0 and sim.cell.y >= 0:
		var man: int = man_at(sim)
		if man >= 0:
			var gap: Vector2i = (MineWorld.cell_of(man) - sim.cell).abs()
			if maxi(gap.x, gap.y) <= KNOCK_REACH:
				sim.emit(MineSim.Ev.KNOCK, MineWorld.cell_of(man))


## Tile index of the man behind the rock, -1 when there is none.
static func man_at(sim: MineSim) -> int:
	var found: Variant = sim.items.find_key(RoomTable.Item.MAN)
	return -1 if found == null else Loose.whole(found)


static func is_heavy(item: int) -> bool:
	return item == RoomTable.Item.CHEST or item == RoomTable.Item.MAN


## Hangs a heavy find on the cable. False when there is no cable, or something on it.
static func hook(sim: MineSim, item: int) -> bool:
	if sim.cable_cut or sim.first.haul > 0 or sim.carries_heart:
		return false
	sim.first.haul = item
	sim.count(MET[Beat.CHEST if item == RoomTable.Item.CHEST else Beat.KNOCK])
	sim.emit(MineSim.Ev.HAUL, sim.cell, item)
	return true


## The cable is gone: what hung on it stays where the miner stands.
static func drop(sim: MineSim) -> void:
	if sim.first.haul == 0:
		return
	var cell: Vector2i = sim.cell
	for dir: Vector2i in [Vector2i.ZERO, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var near: Vector2i = sim.cell + dir
		var key: int = MineWorld.index(near.x, near.y)
		if near.y >= 0 and not sim.world.is_solid(near.x, near.y) and not sim.items.has(key):
			cell = near
			break
	if cell.y >= 0:
		sim.items[MineWorld.index(cell.x, cell.y)] = sim.first.haul
	sim.first.haul = 0


## At a winch: what hung on the cable is off it. Returns what it pays.
static func deliver(sim: MineSim) -> int:
	if sim.first.haul == 0:
		return 0
	var item: int = sim.first.haul
	sim.first.haul = 0
	sim.count("rescued" if item == RoomTable.Item.MAN else "chests")
	sim.emit(MineSim.Ev.HAUL_HOME, sim.cell, item)
	return MAN_PAY if item == RoomTable.Item.MAN else CHEST_PAY


## Multiplier of the ticks the winch and the way on foot take.
static func slow(sim: MineSim) -> float:
	match sim.first.haul:
		RoomTable.Item.CHEST:
			return CHEST_SLOW
		RoomTable.Item.MAN:
			return MAN_SLOW
	return 1.0


## The map of the miner before: every vein around him shows through the rock.
static func read_map(sim: MineSim) -> void:
	sim.count(MET[Beat.MAP])
	for dy: int in range(-MAP_REACH, MAP_REACH + 1):
		for dx: int in range(-MAP_REACH, MAP_REACH + 1):
			var x: int = sim.cell.x + dx
			var y: int = sim.cell.y + dy
			if not MineWorld.in_grid(x, y):
				continue
			var kind: int = sim.world.tile(x, y)
			if Tiles.ore_index(kind) >= 0 or kind == Tiles.RELIC:
				sim.light.chart(x, y)


## The vein is cut: a drop of ichor for the bag, and the mine wakes up.
static func cut_vein(sim: MineSim) -> void:
	sim.count(MET[Beat.VEIN])
	var ore: int = Tiles.ore_index(Tiles.ICHOR)
	if sim.cargo_count() < sim.gear.bag_size:
		sim.cargo[ore] += 1
		sim.emit(MineSim.Ev.ORE, sim.cell, ore)
	else:
		MineItems.add_drop(sim, sim.cell, ore, 1)
	sim.first.roused = ROUSED_TICKS
	for dy: int in range(-ROUSED_REACH.y, ROUSED_REACH.y + 1):
		for dx: int in range(-ROUSED_REACH.x, ROUSED_REACH.x + 1):
			var at: Vector2i = sim.cell + Vector2i(dx, dy)
			if MineWorld.in_grid(at.x, at.y) and not sim.world.is_solid(at.x, at.y):
				MineLiving.wound(sim, at)


## Beats of the vein while it still bleeds. The way along the cable stays open, see
## MineLiving.held_open; everything else grows shut.
static func _close_in(sim: MineSim) -> void:
	sim.first.roused -= 1
	if sim.first.roused % ROUSED_BEAT == 0:
		sim.emit(MineSim.Ev.BEAT, sim.cell)
		MineLiving.heal(sim)
	if sim.first.roused > 0:
		return
	for key: int in sim.scars.keys():
		var cell: Vector2i = MineWorld.cell_of(key)
		if MineLiving.beats_open(sim, cell.y) == 0:
			sim.scars.erase(key)
			sim.dirty_cells.append(cell)


static func _shake(sim: MineSim) -> void:
	sim.first.tremor = TREMOR_TICKS
	sim.count(MET[Beat.TREMOR])
	sim.emit(MineSim.Ev.QUAKE_WARN, sim.cell, TREMOR)
	MineShift.crack_ceilings(sim, TREMOR_FALLS, TREMOR_TICKS)


## The rock beside the miner splits open, and there is ore in the walls of the split.
static func _tear_open(sim: MineSim) -> void:
	sim.emit(MineSim.Ev.QUAKE, sim.cell, TREMOR)
	var side: int = 1 if sim.rng.chance(0.5) else -1
	if sim.cell.x + side * 7 < 2 or sim.cell.x + side * 7 > MineWorld.WIDTH - 3:
		side = -side
	var at: Vector2i = sim.cell + Vector2i(side * 3, -2)
	var ore: int = 0
	for step: int in RIFT_CELLS:
		if _splits(sim, at):
			sim.world.set_tile(at.x, at.y, Tiles.EMPTY)
			_touch(sim, at)
			sim.emit(MineSim.Ev.RIFT, at)
			var wall: Vector2i = at + Vector2i(side, 0)
			if step % 2 == 1 and ore < RIFT_ORE.size() and _splits(sim, wall):
				sim.world.set_tile(wall.x, wall.y, RIFT_ORE[ore])
				_touch(sim, wall)
				ore += 1
		at += Vector2i(0, 1) if step % 3 != 2 else Vector2i(side, 0)
	sim.light_dirty = true


## Plain rock that nothing hangs over: a boulder must not come down into the split.
static func _splits(sim: MineSim, at: Vector2i) -> bool:
	if at.x < 1 or at.x > MineWorld.WIDTH - 2 or at.y < 1 or at.y > ROWS.y:
		return false
	var kind: int = sim.world.tile(at.x, at.y)
	var plain: bool = kind == Tiles.DIRT or kind == Tiles.STONE or kind == Tiles.SHALE
	return plain and not Tiles.falls(sim.world.tile(at.x, at.y - 1))


static func _touch(sim: MineSim, at: Vector2i) -> void:
	sim.damage.erase(MineWorld.index(at.x, at.y))
	sim.dirty_cells.append(at)


## A corner for a room of this size near the end of the cable, beside the way straight down,
## in ground that nobody has seen, whole if there is any. (-1, -1) when there is none.
static func _spot(sim: MineSim, size: Vector2i) -> Vector2i:
	var rng: SimRng = SimRng.new(sim.world.seed_value ^ (SEED_SALT * (sim.first.opening + 1)))
	var cable: int = int(MineCable.limit(sim))
	for attempt: int in TRIES:
		var gap: int = rng.range_int(GAP.x, GAP.y)
		var right: bool = rng.chance(0.5)
		var x: int = MineWorld.SHAFT_X + gap + 1
		if not right:
			x = MineWorld.SHAFT_X - gap - size.x
		var low: int = mini(cable - gap - size.x / 2 - SPARE, ROWS.y) - size.y
		low = maxi(low, ROWS.x)
		var y: int = rng.range_int(maxi(low - NEAR_END, ROWS.x), low)
		# The second half of the tries takes ground with a cave or a boulder in it as well.
		if _is_free(sim, Rect2i(x, y, size.x, size.y), attempt * 2 < TRIES):
			return Vector2i(x, y)
	return Vector2i(-1, -1)


static func _is_free(sim: MineSim, area: Rect2i, whole: bool) -> bool:
	for room: Vector4i in sim.rooms:
		var other: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
		if area.grow(1).intersects(other):
			return false
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var kind: int = sim.world.tile(x, y)
			var plain: bool = Tiles.hp(kind) > 0 and kind != Tiles.RELIC and kind != Tiles.SEAL
			if whole and not plain or sim.light.is_explored(x, y):
				return false
	return true


static func _build(sim: MineSim, kind: int, corner: Vector2i) -> void:
	var size: Vector2i = RoomTable.size(kind)
	for dy: int in size.y:
		for dx: int in size.x:
			var at: Vector2i = corner + Vector2i(dx, dy)
			var mark: String = RoomTable.mark(kind, dx, dy)
			if mark == "#":
				continue
			var tile: int = RoomTable.MARKS.get(mark, Tiles.EMPTY)
			if mark == "a":
				tile = RoomTable.GOOD_ORE[0]
			sim.world.set_tile(at.x, at.y, tile)
			_touch(sim, at)
			if mark == "x":
				sim.items[MineWorld.index(at.x, at.y)] = RoomTable.ITEMS[kind].x
	sim.rooms.append(Vector4i(kind, corner.x, corner.y, 0))
	sim.light_dirty = true
