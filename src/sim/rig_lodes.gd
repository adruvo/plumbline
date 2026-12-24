class_name RigLodes
extends RefCounted
## The lodes of a mine, see LodeTable: where they lie, which lumps still wait, and how one gets
## onto a line. Its ore is taken out of the rock around, so a mine holds no more than before.
## One per MineRigging.


## A lump that lies in the mine and waits for a line.
class Lump:
	extends RefCounted
	var cell: Vector2i = Vector2i.ZERO
	var ores: PackedInt32Array = PackedInt32Array()
	## How many more the vein behind it has.
	var more: int = 0


var lumps: Array[Lump] = []
## Places a lump was taken from, with the number of lumps still in the rock there: the next one
## lies ready when he comes back.
var veins: Dictionary[Vector2i, int] = {}
## Trips every lode has waited for him, by a cell of it: one that he leaves alone does not keep the
## next one from coming.
var waits: Dictionary[Vector2i, int] = {}
## Lodes laid below each winch, by its row.
var laid: Dictionary[int, int] = {}
## Lumps that came up, and trips until the next lode.
var home: int = 0
var rest: int = 0
## A lump came up: the keeper has the next piece of the rigging for it.
var owed: bool = false


## The lump that lies in a cell, null for none.
func lump_at(cell: Vector2i) -> Lump:
	for lump: Lump in lumps:
		if lump.cell == cell:
			return lump
	return null


func put(cell: Vector2i, ores: PackedInt32Array, more: int = 0) -> void:
	var lump: Lump = Lump.new()
	lump.more = more
	lump.cell = cell
	lump.ores = ores
	lumps.append(lump)


## A mine is opened, or he begins at a lower winch. Who has the irons and knows the layer from
## another mine sees the first lode glow on his first way down.
static func open(sim: MineSim, known: int) -> void:
	var closed: bool = not sim.tales.open or sim.rigging.closed or sim.gear.rig < RigTable.HITCH
	if closed or sim.rigging.lodes.laid.has(sim.anchor.y):
		return
	if known < LodeTable.FIRST_LAYER and sim.anchor == MineSim.ANCHOR:
		return
	var on_top: bool = sim.anchor == MineSim.ANCHOR
	var top: int = MineWorld.LAYER2_ROW if on_top else sim.anchor.y
	for number: int in LodeTable.FIRST_DEPTHS.size() if on_top else 1:
		if lay_out(sim, false, top + LodeTable.FIRST_DEPTHS[number]):
			var count: int = sim.rigging.lodes.laid.get(sim.anchor.y, 0)
			sim.rigging.lodes.laid[sim.anchor.y] = count + 1


## The miner is back from a trip into the shale or deeper.
static func next(sim: MineSim) -> void:
	var lodes: RigLodes = sim.rigging.lodes
	if not sim.tales.open or sim.rigging.closed:
		return
	lodes._run_on(sim)
	for cell: Vector2i in lodes.waits:
		lodes.waits[cell] += 1
	if _layer(sim, sim.max_depth) < LodeTable.FIRST_LAYER:
		return
	if lodes.rest > 0:
		lodes.rest -= 1
		return
	var count: int = lodes.laid.get(sim.anchor.y, 0)
	if count >= LodeTable.PER_WINCH or _waiting(sim) >= LodeTable.MOST:
		return
	# Without the hoist a seam is only a gallery.
	var is_seam: bool = count % 3 == 1 and sim.gear.rig >= RigTable.HOIST
	if lay_out(sim, is_seam, sim.max_depth) or lay_out(sim, not is_seam, sim.max_depth):
		lodes.laid[sim.anchor.y] = count + 1
	else:
		lodes.rest = 2


## The next lump of every vein of this winch has come loose.
func _run_on(sim: MineSim) -> void:
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	for cell: Vector2i in veins.keys():
		if cell.y < rows.x or cell.y >= rows.y or lump_at(cell) != null:
			continue
		var pieces: int = LodeTable.PIECES[MineWorld.layer_of(cell.y) - 1]
		put(cell, gather(sim, cell, pieces), veins[cell] - 1)
		veins.erase(cell)


## The layer that this depth below this winch lies in.
static func _layer(sim: MineSim, depth: int) -> int:
	return MineWorld.layer_of(maxi(mini(depth, _low(sim)) - 3, 0))


static func _low(sim: MineSim) -> int:
	return MineWorld.range_below(sim.anchor).y


## Lodes below this winch that nobody has emptied and that he has not left alone for long.
static func _waiting(sim: MineSim) -> int:
	var lodes: RigLodes = sim.rigging.lodes
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	var count: int = 0
	for cell: Vector2i in lodes.waits:
		if cell.y < rows.x or cell.y >= rows.y or lodes.waits[cell] > LodeTable.PATIENCE:
			continue
		var full: bool = lodes.lump_at(cell) != null or lodes.veins.has(cell)
		for room: Vector4i in sim.rooms:
			full = full or (room.x == RoomTable.SEAM and room.w == 0 and _corner(room) == cell)
		count += 1 if full else 0
	return count


static func _corner(room: Vector4i) -> Vector2i:
	return Vector2i(room.y, room.z)


## Lays one beside the way down, about as deep as he goes. False when the mine has no room.
static func lay_out(sim: MineSim, is_seam: bool, depth: int) -> bool:
	var layer: int = _layer(sim, depth)
	var kind: int = RoomTable.SEAM if is_seam else LodeTable.lump_room(layer)
	var size: Vector2i = RoomTable.size(kind)
	var at: Vector2i = _place(sim, size, layer, depth)
	if at.x < 0:
		return false
	_clear(sim, Rect2i(at, size), layer)
	LateRoom.build(sim, kind, at, layer)
	var middle: Vector2i = at + size / 2
	if is_seam:
		gather(sim, middle, _pieces_in(kind))
		sim.rigging.lodes.waits[at] = 0
	else:
		var pile: PackedInt32Array = gather(sim, middle, LodeTable.PIECES[layer - 1])
		var cell: Vector2i = at + LodeTable.LUMP_AT[layer - 1]
		sim.rigging.lodes.put(cell, pile, LodeTable.MORE)
		sim.rigging.lodes.waits[cell] = 0
		_wake(sim, kind, at)
	for y: int in size.y:
		for x: int in size.x:
			sim.light.chart(at.x + x, at.y + y)
	sim.count("rig_seams_laid" if is_seam else "rig_lumps_laid")
	return true


## The best place for a room in this layer: near the way down and about as deep as he goes, but so
## that a line comes to the end of the way in it. A mine is full of small rooms, so one that nobody
## has seen may give way. (-1, -1) for none.
static func _place(sim: MineSim, size: Vector2i, layer: int, depth: int) -> Vector2i:
	var reach: int = maxi(sim.anchor.y, 0) + int(MineCable.limit(sim)) - LodeTable.WAY_IN
	var kept: Array[Rect2i] = []
	var loose: Array[Rect2i] = []
	for room: Vector4i in sim.rooms:
		var area: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x)).grow(1)
		if room.w == 0 and LodeTable.GIVES_WAY.has(room.x):
			loose.append(area)
		else:
			kept.append(area)
	var deep: int = depth - size.y
	var best: Vector2i = Vector2i(-1, -1)
	var least: int = 1 << 20
	for gap: int in range(LodeTable.GAPS.x, LodeTable.GAPS.y + 1):
		for right: bool in [true, false]:
			var x: int = sim.anchor.x + gap + 1 if right else sim.anchor.x - gap - size.x
			for y: int in range(maxi(sim.anchor.y, 0) + LateRoom.SKY, reach - gap + 1):
				if MineWorld.layer_of(y) != layer or MineWorld.layer_of(y + size.y - 1) != layer:
					continue
				var area: Rect2i = Rect2i(Vector2i(x, y), size)
				var far: int = gap * 2 + absi(y - deep)
				for room: Rect2i in loose:
					far += LodeTable.ROOM_COST if area.intersects(room) else 0
				if far < least and LateRoom.is_open(sim, area, kept):
					least = far
					best = area.position
	return best


## The rooms that give way are plain rock again, with nothing left in them.
static func _clear(sim: MineSim, area: Rect2i, layer: int) -> void:
	for at: int in range(sim.rooms.size() - 1, -1, -1):
		var room: Vector4i = sim.rooms[at]
		var old: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
		if not old.grow(1).intersects(area):
			continue
		sim.rooms.remove_at(at)
		for y: int in range(old.position.y, old.end.y):
			for x: int in range(old.position.x, old.end.x):
				var cell: Vector2i = Vector2i(x, y)
				var key: int = MineWorld.index(x, y)
				sim.world.set_tile(x, y, Tiles.host_rock(layer))
				LateRoom.touch(sim, cell)
				sim.items.erase(key)
				sim.drops.erase(key)
				sim.water.erase(key)
				sim.vents.erase(cell)
				sim.pulses.erase(cell)
				sim.glands.erase(cell)
				sim.valves.erase(cell)


static func _pieces_in(kind: int) -> int:
	var count: int = 0
	for row: String in RoomTable.SHAPES[kind]:
		count += row.count("a") + row.count("b")
	return count


## The valve and the glands of a room that was not there when the mine was opened.
static func _wake(sim: MineSim, kind: int, corner: Vector2i) -> void:
	var size: Vector2i = RoomTable.size(kind)
	for y: int in size.y:
		for x: int in size.x:
			match RoomTable.mark(kind, x, y):
				"v":
					sim.valves.append(corner + Vector2i(x, y))
				"G":
					sim.glands.append(corner + Vector2i(x, y))


## The nearest ore nobody has seen is taken out of the rock around a place, but not what lies along
## the way down: who leaves the lodes alone still has that. What is missing in a poor mine is good
## ore of the layer.
static func gather(sim: MineSim, middle: Vector2i, pieces: int) -> PackedInt32Array:
	var layer: int = MineWorld.layer_of(middle.y)
	var found: Array[Vector3i] = []
	for y: int in range(middle.y - LodeTable.GATHERS.y, middle.y + LodeTable.GATHERS.y + 1):
		if y < 0 or MineWorld.layer_of(y) != layer:
			continue
		for x: int in range(middle.x - LodeTable.GATHERS.x, middle.x + LodeTable.GATHERS.x + 1):
			if not MineWorld.in_grid(x, y) or Tiles.ore_index(sim.world.tile(x, y)) < 0:
				continue
			if absi(x - sim.anchor.x) <= LodeTable.LEAVES:
				continue
			if not sim.light.is_explored(x, y) and not _in_a_room(sim, Vector2i(x, y)):
				var gap: Vector2i = Vector2i(x, y) - middle
				found.append(Vector3i(gap.length_squared(), x, y))
	found.sort()
	var pile: PackedInt32Array = PackedInt32Array()
	pile.resize(Tiles.ORE_COUNT)
	for at: int in mini(pieces, found.size()):
		var cell: Vector2i = Vector2i(found[at].y, found[at].z)
		pile[Tiles.ore_index(sim.world.tile(cell.x, cell.y))] += 1
		sim.world.set_tile(cell.x, cell.y, Tiles.host_rock(layer))
		LateRoom.touch(sim, cell)
	var missing: int = maxi(pieces - found.size(), 0)
	pile[Tiles.ore_index(RoomTable.GOOD_ORE[layer - 1])] += missing
	return pile


static func _in_a_room(sim: MineSim, cell: Vector2i) -> bool:
	for room: Vector4i in sim.rooms:
		if Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x)).has_point(cell):
			return true
	return false


## He has come to a cell, or has tied his cable there. A lump in it hangs itself onto the line.
static func touch(sim: MineSim) -> void:
	var lodes: RigLodes = sim.rigging.lodes
	var lump: Lump = lodes.lump_at(sim.cell)
	if lump == null:
		return
	var line: FixedLine = sim.rigging.line_at(sim.cell)
	if line == null or sim.cable_cut or sim.rigging.step_at(sim.cell) <= 0:
		sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.TOO_HEAVY)
		return
	lodes.lumps.erase(lump)
	if lodes.waits.has(lump.cell):
		lodes.waits[lump.cell] = 0
	if lump.more > 0:
		lodes.veins[lump.cell] = lump.more
	lodes.rest = maxi(lodes.rest, LodeTable.REST)
	sim.rigging.loads.hang(line, sim.rigging.step_at(sim.cell), lump.ores)
	sim.count("rig_lumps")
	RigRules.note(sim, "line", "lump")
	RigPrey.stir(sim, line)
	sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.LUMP_UP)


## A lump has come to the winch. The small one of the old line shows how it is done, no more.
func delivered(ores: PackedInt32Array) -> void:
	var pieces: int = 0
	for amount: int in ores:
		pieces += amount
	if pieces > LodeTable.SMALL:
		home += 1
		owed = true


func save() -> Dictionary:
	var rows: Array = []
	for lump: Lump in lumps:
		rows.append([lump.cell.x, lump.cell.y, Array(lump.ores), lump.more])
	var counts: Array = []
	for row: int in laid:
		counts.append([row, laid[row]])
	return {
		"lumps": rows,
		"veins": _flat(veins),
		"waits": _flat(waits),
		"laid": counts,
		"home": home,
		"rest": rest,
		"owed": owed,
	}


func restore(data: Dictionary) -> void:
	lumps.clear()
	laid.clear()
	for entry: Variant in _list(data.get("lumps", [])):
		var row: Array = _list(entry)
		if row.size() != 4:
			continue
		var cell: Vector2i = Vector2i(Loose.whole(row[0]), Loose.whole(row[1]))
		if MineWorld.in_grid(cell.x, cell.y):
			put(cell, RigLoads.pieces(row[2]), clampi(Loose.whole(row[3]), 0, LodeTable.MORE))
	veins = _numbers(data.get("veins", []), 1, LodeTable.MORE)
	waits = _numbers(data.get("waits", []), 0, 1 << 20)
	for entry: Variant in _list(data.get("laid", [])):
		var pair: Array = _list(entry)
		if pair.size() == 2:
			laid[Loose.whole(pair[0])] = maxi(Loose.whole(pair[1]), 0)
	home = maxi(Loose.whole(data.get("home", 0)), 0)
	rest = maxi(Loose.whole(data.get("rest", 0)), 0)
	owed = data.get("owed", false) == true


## Numbers by cell as rows of three, and back.
static func _flat(numbers: Dictionary[Vector2i, int]) -> Array:
	var rows: Array = []
	for cell: Vector2i in numbers:
		rows.append([cell.x, cell.y, numbers[cell]])
	return rows


static func _numbers(raw: Variant, least: int, most: int) -> Dictionary[Vector2i, int]:
	var numbers: Dictionary[Vector2i, int] = {}
	for entry: Variant in _list(raw):
		var row: Array = _list(entry)
		if row.size() == 3 and MineWorld.in_grid(Loose.whole(row[0]), Loose.whole(row[1])):
			var cell: Vector2i = Vector2i(Loose.whole(row[0]), Loose.whole(row[1]))
			numbers[cell] = clampi(Loose.whole(row[2]), least, most)
	return numbers


static func _list(value: Variant) -> Array:
	if value is Array:
		var list: Array = value
		return list
	return []
