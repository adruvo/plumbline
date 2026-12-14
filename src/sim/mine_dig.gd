class_name MineDig
extends RefCounted
## What the miner does with his hands: digging, rock that comes loose, pitons and
## dynamite. Static functions that work on a MineSim.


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
	var hit: int = Tiles.hit_damage(kind, sim.gear.drill_power + MineMagnets.shoe_power(sim))
	var last: bool = not sim.cable_cut and sim.cable_left() <= RelicTable.INCH_FROM
	return hit * 2 if last and sim.gear.has_relic(RelicTable.INCH) else hit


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
	match kind:
		Tiles.RELIC:
			if by_miner:
				MineItems.grant_relic(sim, target)
		Tiles.GAS:
			MineHazards.release_gas(sim, target)
		Tiles.MAGMA:
			MineFluids.release_lava(sim, target)
		Tiles.CRYSTAL:
			MineHazards.shatter_crystals(sim, target)
		Tiles.GLAND:
			MineLiving.open_gland(sim, target)
		Tiles.BUD:
			if sim.gear.has_relic(RelicTable.GREENLUNG):
				MineAir.gain(sim, RelicTable.BUD_AIR)
	MineLiving.wound(sim, target)
	if not sim.cable_cut:
		sim.rope.relax()
	loosen_above(sim, target)


static func place_piton(sim: MineSim) -> void:
	if sim.pitons_left <= 0 or sim.at_base() or sim.cable_cut:
		return
	if sim.rope.place_piton():
		sim.pitons_left -= 1
		sim.emit(MineSim.Ev.PITON_SET, sim.cell)


static func place_bomb(sim: MineSim) -> void:
	if sim.dynamite_left <= 0 or sim.at_base():
		return
	for bomb: Vector3i in sim.bombs:
		if bomb.x == sim.cell.x and bomb.y == sim.cell.y:
			return
	sim.dynamite_left -= 1
	sim.bombs.append(Vector3i(sim.cell.x, sim.cell.y, MineSim.FUSE_TICKS))
	sim.emit(MineSim.Ev.BOMB_SET, sim.cell)


static func loosen_above(sim: MineSim, opened: Vector2i) -> void:
	var above: Vector2i = opened + Vector2i.UP
	if not Tiles.falls(sim.world.tile(above.x, above.y)) or above.y < 0:
		return
	for wobble: Vector3i in sim.wobbles:
		if wobble.x == above.x and wobble.y == above.y:
			return
	sim.wobbles.append(Vector3i(above.x, above.y, MineShift.wobble_ticks(sim)))
	sim.emit(MineSim.Ev.WOBBLE, above)
