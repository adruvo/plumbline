class_name MineCable
extends RefCounted
## What the cable does beside being long and bent: the winch, sawing through the rock it is
## wrapped around, stretching, weight, heat, and the broken end that can be spliced.
## Static functions that work on a MineSim.

## Ticks between two looks at the heat.
const HEAT_STEP: int = 6
## Cells of hot rock a cable can touch without getting hotter.
const HEAT_FREE: float = 2.0
## Ticks until one hot cell more than HEAT_FREE burns the cable through.
const HEAT_TICKS: float = 10500.0
const COOL_TICKS: float = 1500.0
const VENT_HEAT: float = 10.0
const WARM: float = 0.55
## Heat left when a sheath took the burn.
const HEAT_AFTER_SHEATH: float = 0.45
const RECOIL_TICKS: int = 34
const STRETCH_SLOWDOWN: float = 8.0
const SNAP_SPEED: float = 1.9
## Share of its time the winch loses to a full bag.
const LOAD_SLOW: float = 0.4
## A spring line stretched further than this shakes the bag when it snaps back.
const WHIP_STRAIN: float = 0.5
const WHIP_SHARE: float = 0.2
const FRAY_WARN: float = 0.6
## A full bag frays a hemp rope this much faster.
const FRAY_LOAD: float = 1.0
## Share of its time the winch loses to a cable that is about to burn: hot strands stick.
const HEAT_SLOW: float = 1.5
## Wear left when a sheath held the last threads together.
const FRAY_AFTER_SHEATH: float = 0.5


## What he does with the cable while he does everything else: sends the bag up, strikes it. At a
## winch the same two hands take the left or the right slip off the board.
static func handle(sim: MineSim) -> void:
	# Not on the last step home: what hangs there is over as soon as he is in.
	if sim.at_base() and sim.away == 0 and not sim.board.slips.is_empty():
		var index: int = 0 if sim.send_now else 1
		if (sim.send_now or sim.strike_now) and sim.board.choose(index):
			var sign: int = JobRules.Sign.BACK if sim.board.taken < 0 else JobRules.Sign.TAKEN
			sim.emit(MineSim.Ev.JOB, sim.cell, sign)
	else:
		if sim.send_now and not sim.rigging.loads.hoist(sim):
			sim.runner.send(sim)
		if sim.strike_now:
			sim.fork.strike(sim)
	sim.send_now = false
	sim.strike_now = false


## Tiles of cable the miner has with him on this trip.
static func limit(sim: MineSim) -> float:
	var lost: float = sim.splice_loss + sim.cut_loss + sim.drum_loss + HunterPack.keeps(sim)
	var more: float = sim.spare_cable + sim.strand.extra_length(sim)
	if sim.gear.has_relic(RelicTable.KNIFE):
		# Every piton in the cable holds a spliced-in spare length.
		more += RelicTable.KNIFE_SPARE * float(sim.rope.piton_count())
	return maxf(sim.gear.cable_length + more - lost, 8.0)


## The same with the stretch of a spring line.
static func reach(sim: MineSim) -> float:
	return limit(sim) * (1.0 + sim.gear.stretch)


## Tiles of cable in use: the live part, what magnet rock holds on to and what is tied off.
static func used(sim: MineSim, rope: CableRope, grip: float = -1.0) -> float:
	var held: float = grip if grip >= 0.0 else MineMagnets.grip(sim, rope)
	return rope.length() + held + sim.rigging.tied()


## 0 up to the normal length, 1 when stretched as far as it goes.
static func strain(sim: MineSim, length: float) -> float:
	if sim.gear.stretch <= 0.0:
		return 0.0
	var normal: float = limit(sim)
	return clampf((length - normal) / (normal * sim.gear.stretch), 0.0, 1.0)


## Extra ticks of one step with this much cable in use, and this much of it hanging on him: all of
## it unless some is tied off.
static func drag(sim: MineSim, length: float, move: Vector2i, live: float = -1.0) -> int:
	var extra: float = strain(sim, length) * STRETCH_SLOWDOWN
	if sim.gear.weight > 0.0:
		# Heavy links pull down: the way down is easy, every other way is not.
		extra += (
			-1.0 if move == Vector2i.DOWN else sim.gear.weight * (live if live >= 0.0 else length)
		)
	return roundi(extra)


## Ticks the winch needs for the next tile.
static func reel_ticks(sim: MineSim) -> int:
	var ticks: float = float(sim.gear.reel_ticks(sim.strand.braking(sim.rope.corner_count())))
	ticks += sim.gear.lift * sim.rope.length()
	ticks *= 1.0 + sim.grip * MineMagnets.GRIP_SLOW
	if strain(sim, sim.cable_used()) > 0.0:
		ticks /= SNAP_SPEED
	var felt: float = load_share(sim)
	if sim.gear.has_relic(RelicTable.TROLLEY):
		felt *= RelicTable.TROLLEY_WEIGHT
	if sim.gear.has_relic(RelicTable.BALLAST):
		ticks /= 1.0 + felt * RelicTable.BALLAST_LIFT
	else:
		ticks *= 1.0 + felt * LOAD_SLOW
	if sim.gear.has_relic(RelicTable.COIL):
		ticks /= 1.0 + sim.heat
	else:
		ticks *= 1.0 + sim.heat * HEAT_SLOW
	if sim.carries_heart:
		ticks *= MineHeart.SLOW * (PaidHelp.HARNESS_SLOW if sim.tally.has("harness") else 1.0)
	ticks *= sim.haul.slow() * HunterPack.slow(sim)
	return maxi(ceili(ticks), 2)


## 0 empty bag .. 1 full bag, and more with ore on the cable.
static func load_share(sim: MineSim) -> float:
	if sim.tales.light:
		return 0.0
	var load: int = sim.cargo_count() + sim.strand.trolley_count()
	return float(load) / float(maxi(sim.gear.bag_size, 1))


## One cell back along the cable. The cable runs over every bend and saws at it.
static func reel_step(sim: MineSim) -> bool:
	if sim.pinched:
		refuse(sim, MineSim.Ev.PINCHED)
		return false
	if sim.rigging.rides(sim):
		return sim.rigging.ride_up(sim)
	var ticks_needed: int = reel_ticks(sim)
	var shorter: CableRope = pulled(sim, sim.rope)
	if shorter == null and (MineDig.take_piton(sim) or HunterPack.lets_by(sim)):
		shorter = pulled(sim, sim.rope)
	if shorter == null:
		return false
	whip(sim)
	sim.rope = shorter
	ticks_needed += sim.strand.uproot(sim) + HuntWarden.tear(sim, shorter.end_cell())
	sim.grip = MineMagnets.grip(sim, sim.rope)
	sim.pull_to(shorter.end_cell(), ticks_needed)
	JobRules.reeled(sim)
	saw(sim)
	wear(sim)
	return true


## Says that the cable does not let him, not in every tick.
static func refuse(sim: MineSim, why: MineSim.Ev) -> void:
	if sim.ticks - sim.last_taut_tick >= MineSim.TAUT_REPEAT_TICKS:
		sim.last_taut_tick = sim.ticks
		sim.emit(why, sim.cell)


## A stretched spring line pulls the miner back when he stops pushing.
static func hang(sim: MineSim) -> void:
	if sim.cable_cut or strain(sim, sim.cable_used()) <= 0.0:
		sim.hang_ticks = 0
		return
	sim.hang_ticks += 1
	if sim.hang_ticks >= RECOIL_TICKS:
		sim.emit(MineSim.Ev.RECOIL, sim.cell)
		reel_step(sim)


## The rope one cell shorter: its end in the open neighbor that shortens it the most.
## Null when there is no way back.
static func pulled(sim: MineSim, rope: CableRope) -> CableRope:
	var best: CableRope = null
	var best_length: float = rope.length() - 0.0001
	if best_length <= 0.0:
		return null
	var from: Vector2i = rope.end_cell()
	for dir: Vector2i in MineSim.DIRS:
		var target: Vector2i = from + dir
		if target.y < MineWorld.SURFACE_ROW or sim.world.is_solid(target.x, target.y):
			continue
		if sim.rock_at(target):
			continue
		var moved: CableRope = rope.duplicate_rope()
		moved.move_end(target)
		var length: float = moved.length()
		if length < best_length:
			best_length = length
			best = moved
	return best


## One tile of cable ran over every bend: the Shale Deeps rule. Soft rock wears away under
## the cable until the bend falls out of it.
static func saw(sim: MineSim) -> void:
	for at: int in range(sim.rope.points.size() - 1, 0, -1):
		if at < sim.rope.points.size():
			saw_at(sim, at)
		if sim.cable_cut:
			return


## The same at one bend, by its point in the rope.
static func saw_at(sim: MineSim, at: int) -> void:
	var glows: bool = sim.gear.has_relic(RelicTable.HOTWIRE) and sim.heat >= RelicTable.HOTWIRE_FROM
	var any_rock: bool = sim.gear.saws_any_rock or sim.carries_heart or glows
	var reaps: bool = sim.gear.has_relic(RelicTable.HARVEST)
	if sim.gear.saw_power <= 0 and not any_rock and not reaps:
		return
	var tile: Vector2i = sim.rope.corner_tile(at)
	if not MineWorld.in_grid(tile.x, tile.y):
		return
	var kind: int = sim.world.tile(tile.x, tile.y)
	var is_ore: bool = Tiles.ore_index(kind) >= 0
	if not Tiles.sawable(kind, MineWorld.layer_of(tile.y), any_rock) and not (reaps and is_ore):
		return
	var bite: int = maxi(sim.gear.saw_power, 1) + (MineHeart.SAW if sim.carries_heart else 0)
	bite += RelicTable.HOTWIRE_BITE if glows else 0
	var key: int = MineWorld.index(tile.x, tile.y)
	var left: int = sim.damage.get(key, Tiles.hp(kind)) - bite
	if left > 0:
		sim.damage[key] = left
		sim.dirty_cells.append(tile)
		sim.emit(MineSim.Ev.SAW, tile, kind)
		return
	sim.count("sawn")
	sim.emit(MineSim.Ev.SAWN, tile, kind)
	sim.break_tile(tile, reaps and is_ore)


## One tile of rope ran over every bend. A hemp rope loses threads on each of them and
## parts at the last one when none are left.
static func wear(sim: MineSim) -> void:
	chafe(sim, float(sim.rope.corner_count()) * (1.0 + load_share(sim) * FRAY_LOAD))


## Threads lost at this many bends.
static func chafe(sim: MineSim, bends: float) -> void:
	if sim.gear.fray <= 0.0 or sim.cable_cut:
		return
	var before: float = sim.fray
	sim.fray += sim.gear.fray * bends
	sim.peak("fray_peak", int(minf(sim.fray, 1.0) * 100.0))
	if before < FRAY_WARN and sim.fray >= FRAY_WARN:
		sim.emit(MineSim.Ev.FRAY_WARN, sim.cell)
	if sim.fray < 1.0:
		return
	var at: Vector2i = sim.cell
	for point: int in range(sim.rope.points.size() - 1, 0, -1):
		if sim.rope.kinds[point] == CableRope.CORNER:
			at = sim.rope.points[point] / CableRope.UNIT
			break
	sim.emit(MineSim.Ev.FRAYED, at)
	sim.fray = 0.0 if cut(sim, at) else FRAY_AFTER_SHEATH


## Something cuts the cable here. Returns false when the sheath took the hit and it holds.
static func cut(sim: MineSim, at: Vector2i) -> bool:
	if sim.sheath_left > 0:
		sim.sheath_left -= 1
		sim.emit(MineSim.Ev.SHEATH, at)
		return false
	if sim.gear.has_relic(RelicTable.SHEARPIN) and sim.rope.tear_piton():
		sim.emit(MineSim.Ev.PIN_TORN, at)
		return false
	sim.count("cuts")
	if sim.shift >= ShiftTable.SHORT_CABLE:
		sim.cut_loss = minf(sim.cut_loss + ShiftTable.CUT_LOSS, ShiftTable.CUT_LOSS_MOST)
	MineHeart.drop(sim)
	sim.haul.drop(sim)
	sim.runner.drop(sim)
	keep_stump(sim, at)
	sim.cable_cut = true
	sim.reeling = false
	sim.strand.drop_trolley(sim)
	sim.rope.reset(sim.anchor)
	sim.emit(MineSim.Ev.CUT, at)
	if sim.cargo_count() > 0 and sim.cell.y >= 0 and not sim.gear.has_relic(RelicTable.KNIFE):
		for ore: int in Tiles.ORE_COUNT:
			if sim.cargo[ore] > 0:
				MineItems.add_drop(sim, sim.cell, ore, sim.cargo[ore])
		sim.cargo.fill(0)
		sim.emit(MineSim.Ev.STRANDED, sim.cell)
	return true


## A spring line that was stretched far snaps back: ore jumps out of the bag.
static func whip(sim: MineSim) -> void:
	var cargo: int = sim.cargo_count()
	if cargo == 0 or sim.whipped or strain(sim, sim.cable_used()) < WHIP_STRAIN:
		return
	sim.whipped = true
	var lost: int = ceili(float(cargo) * WHIP_SHARE)
	sim.emit(MineSim.Ev.SPILL, sim.cell, lost)
	sim.count("spilled", lost)
	# The best pieces lie on top.
	for ore: int in range(Tiles.ORE_COUNT - 1, -1, -1):
		var amount: int = mini(sim.cargo[ore], lost)
		if amount > 0:
			sim.cargo[ore] -= amount
			lost -= amount
			MineItems.add_drop(sim, sim.cell, ore, amount)


## The Kiln rule: cable that lies beside hot rock heats up, and at full heat it burns
## through at the hottest place.
static func update_heat(sim: MineSim) -> void:
	if sim.ticks % HEAT_STEP != 0:
		return
	sim.hot_cells.clear()
	if strain(sim, sim.cable_used()) <= 0.0:
		sim.whipped = false
	var load_sum: float = 0.0
	if not sim.cable_cut and not sim.at_base():
		for cell: Vector2i in sim.rope.cells():
			var key: int = MineWorld.index(cell.x, cell.y)
			if cell.y >= 0 and sim.water.has(key):
				load_sum -= 1.0
			elif cell.y >= MineWorld.LAYER2_ROW and is_hot(sim, cell):
				load_sum += 1.0
				sim.hot_cells.append(cell)
			if sim.jets.has(key):
				load_sum += VENT_HEAT
	var before: float = sim.heat
	if load_sum > HEAT_FREE:
		var rate: float = sim.gear.heat_rate * TaleRules.heat_rate(sim)
		sim.heat += (load_sum - HEAT_FREE) / HEAT_TICKS * rate * float(HEAT_STEP)
	else:
		sim.heat = maxf(sim.heat - float(HEAT_STEP) / COOL_TICKS, 0.0)
	if sim.at_base():
		sim.heat = 0.0
	if before < WARM and sim.heat >= WARM:
		sim.emit(MineSim.Ev.HEAT_WARN, sim.cell)
	sim.peak("heat_peak", int(minf(sim.heat, 1.0) * 100.0))
	if sim.heat >= 1.0:
		var at: Vector2i = sim.cell
		if not sim.hot_cells.is_empty():
			at = sim.hot_cells[sim.hot_cells.size() / 2]
		sim.emit(MineSim.Ev.BURN, at)
		sim.heat = 0.0 if sim.cut_cable(at) else HEAT_AFTER_SHEATH


static func is_hot(sim: MineSim, cell: Vector2i) -> bool:
	if sim.world.beside_hot(cell.x, cell.y):
		return true
	for dir: Vector2i in MineSim.DIRS:
		if sim.lava.has(MineWorld.index(cell.x + dir.x, cell.y + dir.y)):
			return true
	return false


## Remembers the part of the cable between the winch and the cut, for a splice.
static func keep_stump(sim: MineSim, at: Vector2i) -> void:
	sim.stump = null
	if not sim.gear.can_splice:
		return
	var rope: CableRope = sim.rope.duplicate_rope()
	for step: int in 200:
		if rope == null or rope.length() < 1.0:
			return
		if not rope.crosses_cell(at) and rope.end_cell() != at:
			sim.stump = rope
			return
		rope = pulled(sim, rope)


## Ties the broken end to the harness when the miner stands at it. The knot costs cable.
static func try_splice(sim: MineSim) -> void:
	if not sim.cable_cut or sim.stump == null:
		return
	var gap: Vector2i = (sim.cell - sim.stump.end_cell()).abs()
	if gap.x + gap.y > 1:
		return
	for cell: Vector2i in sim.stump.cells():
		if sim.lava.has(MineWorld.index(cell.x, cell.y)):
			# In lava it would burn through again at once, three times a second.
			return
		for dir: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var near: Vector2i = cell + dir
			if sim.world.is_solid(near.x, near.y) and sim.stump.crosses_cell(near):
				# Rock came down on the loose end: nothing left to tie.
				sim.stump = null
				return
	sim.stump.move_end(sim.cell)
	sim.rope = sim.stump
	sim.stump = null
	sim.cable_cut = false
	sim.splice_loss += CableTable.SPLICE_LOSS
	sim.count("splices")
	sim.emit(MineSim.Ev.SPLICE, sim.cell)


## A fresh cable from a winch to the miner, who stands on the surface with it or somewhere
## in the same open hall.
static func restring(sim: MineSim, winch: Vector2i) -> void:
	sim.anchor = winch
	sim.stump = null
	sim.splice_loss = 0.0
	sim.heat = 0.0
	sim.fray = 0.0
	sim.grip = 0.0
	sim.rope.reset(winch)
	sim.rigging.renew(sim)
	var corners: Array[Vector2i] = [sim.cell]
	if winch != MineSim.ANCHOR:
		# Along the ceiling of the hall, over the stumps of rock on its floor.
		corners = [
			Vector2i(winch.x, MineWorld.range_below(winch).x),
			Vector2i(sim.cell.x, MineWorld.range_below(winch).x),
			sim.cell,
		]
	var at: Vector2i = winch
	for corner: Vector2i in corners:
		while at != corner:
			at += (corner - at).sign()
			sim.rope.move_end(at)
