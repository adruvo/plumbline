class_name RigFinds
extends RefCounted
## How the miner comes by the pieces of the rigging: the old line of an earlier miner, laid into
## the mine like the rooms of MineTales, and what stands at the winches of the halls. Only in the
## mines of a career. Static functions on a MineSim.

const SALT: int = 0x51D3
## Trips past the old line, or in a mine that has no room for it, after which the irons lie at the
## winch.
const PATIENCE: int = 3
## Cells of the way through the room of the old line, from its hole to the irons.
const WAY: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, 1),
	Vector2i(2, 1),
	Vector2i(3, 1),
	Vector2i(3, 2),
	Vector2i(3, 3),
	Vector2i(2, 3),
	Vector2i(1, 3),
	Vector2i(1, 4)
]
## Free columns between the way down from the winch and the room, at least and at most.
const GAPS: Vector2i = Vector2i(2, 12)


## He is due for it: he has the hammer, and he has been in the shale, or his winch stands below it.
static func is_due(sim: MineSim) -> bool:
	if not sim.tales.open or sim.rigging.closed or sim.gear.rig > 0:
		return false
	# One thing at a time: first he can strike the cable with the hammer.
	if sim.gear.fork <= 0.0:
		return false
	if sim.anchor != MineSim.ANCHOR:
		return true
	return sim.max_depth > MineWorld.LAYER2_ROW + 2 or sim.gear.runner > 0


## The miner is back from a trip.
static func next(sim: MineSim) -> void:
	RigLodes.next(sim)
	if not is_due(sim):
		return
	if _hangs_already(sim):
		sim.rigging.waited += 1
		if sim.rigging.waited >= PATIENCE:
			give(sim, RigTable.HITCH)
		return
	lay_out(sim)


## It is in reach of this winch, touched or not, and he has not got the irons.
static func _hangs_already(sim: MineSim) -> bool:
	if sim.rigging.old != null and sim.rigging.old.root == sim.anchor:
		return true
	return sim.rigging.net().any(func(line: FixedLine) -> bool: return line.old)


## Hangs the old line near the end of his cable. False when the mine has no room for it.
static func lay_out(sim: MineSim) -> bool:
	var size: Vector2i = RoomTable.size(RoomTable.OLD_LINE)
	var at: Vector2i = LateRoom.nearest(sim, size, GAPS)
	if at.x < 0:
		sim.count("rig_nofit")
		sim.rigging.waited += 1
		if sim.rigging.waited >= PATIENCE:
			give(sim, RigTable.HITCH)
		return false
	LateRoom.build(sim, RoomTable.OLD_LINE, at, MineWorld.layer_of(at.y))
	sim.count("rig_laid")
	var line: FixedLine = FixedLine.new(sim.world, sim.anchor)
	for cell: Vector2i in WAY:
		line.way.append(at + cell)
	line.irons.append(line.way[-1])
	line.old = true
	line.lent = 1
	line.lay([])
	sim.rigging.old = line
	# A small lump lies right before the irons: it goes up by itself, and he sees how that works.
	var pile: PackedInt32Array = RigLodes.gather(sim, at + size / 2, LodeTable.SMALL)
	sim.rigging.lodes.put(line.way[-2], pile)
	# Its end shows through the rock, like the light of the rooms.
	for y: int in size.y:
		for x: int in size.x:
			sim.light.chart(at.x + x, at.y + y)
	return true


## He has come upon it: his cable is tied to it where he stands, with an iron that is there. From
## here on it belongs to his net.
static func join(sim: MineSim) -> void:
	var rig: MineRigging = sim.rigging
	var line: FixedLine = rig.old
	var step: int = line.way.find(sim.cell)
	if step >= line.way.size() - 1 or line.root != sim.anchor or sim.carries_heart:
		return
	rig.old = null
	if line.way.any(func(cell: Vector2i) -> bool: return sim.world.is_solid(cell.x, cell.y)):
		return
	if sim.rope.length() >= 1.0:
		var first: FixedLine = RigHands.tie(sim)
		if first == null:
			return
		first.lent = 1
	line.way = line.way.slice(step)
	line.parent = rig.line_at(sim.cell)
	rig.lines.append(line)
	line.lay([])
	rig.renew(sim)
	sim.count("rig_old")
	sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.JOINED)


## Every lump that came up is worth the next piece, and the keepers of the halls have what he has
## not got by then: the hoist in the Ember Hall, the weight in the Iron Hall. near: number of the
## winch, -1 for the surface.
static func at_winch(sim: MineSim, near: int) -> void:
	if not sim.tales.open or sim.rigging.closed:
		return
	if near >= 0:
		give(sim, mini(RigTable.HOIST + near, RigTable.LAST))
	if sim.rigging.lodes.owed:
		sim.rigging.lodes.owed = false
		give(sim, mini(sim.gear.rig + 1, RigTable.LAST))


static func give(sim: MineSim, piece: int) -> void:
	if sim.gear.rig >= piece:
		return
	var before: int = sim.gear.rig
	sim.rigging.found = piece
	keep_found(sim)
	sim.pitons_left += RigTable.IRONS[piece] - RigTable.IRONS[before]
	sim.count("rig_found_%d" % piece)
	sim.emit(MineSim.Ev.RIG_FOUND, sim.cell, piece)


## Whoever has found a piece has it, whatever the shop says.
static func keep_found(sim: MineSim) -> void:
	if RigTable.level_of(sim.levels) >= sim.rigging.found:
		return
	sim.levels[String(RigTable.ID)] = sim.rigging.found
	sim.gear = Loadout.from_levels(sim.levels, sim.relics, sim.cable, sim.shift)


static func keep(profile: Profile, sim: MineSim) -> void:
	if RigTable.level_of(profile.levels) < sim.rigging.found:
		profile.levels[String(RigTable.ID)] = sim.rigging.found
