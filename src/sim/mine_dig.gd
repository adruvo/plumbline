class_name MineDig
extends RefCounted
## What the miner does with his hands: digging, rock that comes loose, pitons and
## dynamite. Static functions that work on a MineSim.


## He pushes towards a cell beside him: drives off what is about to strike there, digs or walks.
static func push(sim: MineSim, target: Vector2i) -> void:
	if HunterPack.fend(sim, target):
		return
	if sim.world.is_solid(target.x, target.y):
		dig(sim, target)
	else:
		sim.walk(target)


static func dig(sim: MineSim, target: Vector2i) -> void:
	if sim.dig_cooldown > 0:
		return
	sim.dig_cooldown = MineSim.HIT_TICKS
	var kind: int = sim.world.tile(target.x, target.y)
	var hit: int = strength(sim, kind)
	if hit <= 0 or Tiles.hp(kind) <= 0:
		sim.emit(MineSim.Ev.DIG_BLOCKED, target, kind)
		return
	var at: int = MineWorld.index(target.x, target.y)
	var left: int = sim.damage.get(at, Tiles.hp(kind)) - hit
	if left > 0:
		sim.damage[at] = left
		sim.dirty_cells.append(target)
		sim.emit(MineSim.Ev.DIG_HIT, target, kind)
		return
	sim.break_tile(target, true)


## Damage the next hit does to this kind of tile.
static func strength(sim: MineSim, kind: int) -> int:
	var power: int = sim.gear.drill_power + PerkRules.power(sim) + JobRules.edge(sim, kind)
	return PerkRules.hit(sim, Tiles.hit_damage(kind, power))


static func break_tile(sim: MineSim, target: Vector2i, by_miner: bool) -> void:
	var kind: int = sim.world.tile(target.x, target.y)
	sim.world.set_tile(target.x, target.y, Tiles.EMPTY)
	sim.damage.erase(MineWorld.index(target.x, target.y))
	sim.dirty_cells.append(target)
	sim.light_dirty = true
	sim.emit(MineSim.Ev.BREAK, target, kind)
	var ore: int = Tiles.ore_index(kind)
	if ore >= 0:
		if by_miner and sim.cargo_count() < sim.gear.bag_size:
			sim.cargo[ore] += 1
			sim.ore_streak += 1
			sim.emit(MineSim.Ev.ORE, target, ore)
		else:
			MineItems.add_drop(sim, target, ore, 1)
			if by_miner:
				sim.emit(MineSim.Ev.BAG_FULL, target, ore)
	elif by_miner:
		sim.ore_streak = 0
	if by_miner:
		JobRules.broke(sim, kind)
		_hook_beside(sim, target)
	match kind:
		Tiles.RELIC:
			if by_miner:
				MineItems.open_chest(sim, target)
		Tiles.GAS:
			MineHazards.release_gas(sim, target)
		Tiles.MAGMA:
			MineFluids.release_lava(sim, target)
		Tiles.CRYSTAL:
			MineHazards.shatter_crystals(sim, target)
		Tiles.GLAND:
			MineLiving.open_gland(sim, target)
		Tiles.AIRSAC, Tiles.KNOT, Tiles.RESIN:
			MineLiving.open_pocket(sim, target, kind)
		Tiles.BUD:
			PerkRules.bud(sim)
		Tiles.WOUND:
			if by_miner:
				DrumRules.unwind(sim, target)
	MineLiving.wound(sim, target)
	if not sim.cable_cut:
		sim.rope.relax()
	sim.rigging.settle(sim)
	loosen_above(sim, target)


## The Drag hook: ore right and left of the broken tile, across the way the drill went, comes
## out of the rock into the bag. The rock stays, so a plumb shaft reaps three columns.
static func _hook_beside(sim: MineSim, target: Vector2i) -> void:
	if not PerkRules.reaps_beside(sim):
		return
	var way: Vector2i = target - sim.cell
	var across: Vector2i = Vector2i(way.y, way.x).abs()
	if across == Vector2i.ZERO:
		return
	for side: Vector2i in [across, -across]:
		var at: Vector2i = target + side
		var ore: int = Tiles.ore_index(sim.world.tile(at.x, at.y))
		if ore < 0 or sim.cargo_count() >= sim.gear.bag_size:
			continue
		sim.world.set_tile(at.x, at.y, Tiles.host_rock(MineWorld.layer_of(at.y)))
		sim.damage.erase(MineWorld.index(at.x, at.y))
		sim.dirty_cells.append(at)
		sim.cargo[ore] += 1
		sim.count("hook_ore")
		sim.emit(MineSim.Ev.ORE, at, ore)


## True when the Splicing knife can knot a piton from the cable right now.
static func can_knot(sim: MineSim) -> bool:
	if not PerkRules.ties_pitons(sim) or sim.cable_cut:
		return false
	return sim.cable_left() > RelicTable.KNIFE_KNOT + 1.0


static func place_piton(sim: MineSim) -> void:
	if RigHands.press(sim):
		return
	if sim.at_base() or sim.cable_cut:
		return
	var knot: bool = sim.pitons_left <= 0
	if knot and not can_knot(sim):
		return
	if sim.rope.place_piton():
		if knot:
			sim.splice_loss += RelicTable.KNIFE_KNOT
			sim.count("knots")
		else:
			sim.pitons_left -= 1
		sim.count("pitons")
		if sim.carries_heart:
			sim.heart.nail(sim)
		sim.emit(MineSim.Ev.PITON_SET, sim.cell)


## Picks up the piton the miner stands on, so reeling in right after setting one works too.
## Returns true when there was one.
static func take_piton(sim: MineSim) -> bool:
	if not sim.rope.take_piton_at_end():
		return false
	sim.pitons_left = mini(sim.pitons_left + 1, sim.gear.pitons)
	sim.emit(MineSim.Ev.PITON_TAKEN, sim.cell)
	return true


static func place_bomb(sim: MineSim) -> void:
	if sim.dynamite_left <= 0 or sim.at_base():
		return
	var cells: Array[Vector2i] = PerkRules.charges(sim)
	for bomb: Vector3i in sim.bombs:
		if cells.has(Vector2i(bomb.x, bomb.y)):
			return
	sim.dynamite_left -= 1
	for at: int in cells.size():
		var wait: int = MineSim.FUSE_TICKS + at * PatentTable.STAGGER
		sim.bombs.append(Vector3i(cells[at].x, cells[at].y, wait))
		sim.emit(MineSim.Ev.BOMB_SET, cells[at])


static func loosen_above(sim: MineSim, opened: Vector2i) -> void:
	var above: Vector2i = opened + Vector2i.UP
	if not Tiles.falls(sim.world.tile(above.x, above.y)) or above.y < 0:
		return
	for wobble: Vector3i in sim.wobbles:
		if wobble.x == above.x and wobble.y == above.y:
			return
	sim.wobbles.append(Vector3i(above.x, above.y, MineShift.wobble_ticks(sim)))
	sim.emit(MineSim.Ev.WOBBLE, above)
