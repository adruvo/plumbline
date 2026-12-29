class_name MineItems
extends RefCounted
## Things that change hands underground: ore piles, the items and set-piece rooms, relics,
## and what is sold at a winch. Static functions that work on a MineSim.

## What is left for him of the ore of an expedition: the rest is the pay of the crew.
const CREW: float = 0.5


static func value_of(sim: MineSim, ores: PackedInt32Array) -> int:
	var total: float = 0.0
	for ore: int in Tiles.ORE_COUNT:
		total += float(ores[ore] * Tiles.ORE_VALUE[ore])
	if sim.tally.has(Journey.EXPEDITION):
		total *= CREW
	return roundi(total * sim.gear.value_multiplier * sim.strand.pay(sim))


## Sells a share of the bag and empties it.
static func sell(sim: MineSim, share: float = 1.0) -> void:
	var value: int = roundi(float(sim.cargo_value()) * share)
	if share >= 1.0:
		value += value_of(sim, sim.strand.trolley) + sim.haul.deliver(sim) + sim.tales.deliver()
	value = RigHands.after_the_bill(sim, value)
	if value > 0:
		sim.banked += value
		sim.count("sold", value)
		sim.emit(MineSim.Ev.SOLD, sim.cell, value)
	if share >= 1.0:
		for ore: int in Tiles.ORE_COUNT:
			var amount: int = sim.cargo[ore] + sim.strand.trolley[ore]
			if amount > 0:
				sim.count("ore_%d" % ore, amount)
		sim.strand.trolley.fill(0)
	sim.cargo.fill(0)


## Ore that came up without the miner is paid like his own.
static func pay(sim: MineSim, ores: PackedInt32Array, at: Vector2i) -> void:
	var value: int = value_of(sim, ores)
	JobRules.note_sent(sim, ores, value)
	value = RigHands.after_the_bill(sim, value)
	sim.banked += value
	sim.count("sold", value)
	for ore: int in Tiles.ORE_COUNT:
		if ores[ore] > 0:
			sim.count("ore_%d" % ore, ores[ore])
	if value > 0:
		sim.emit(MineSim.Ev.SOLD, at, value)


static func add_drop(sim: MineSim, at: Vector2i, ore: int, amount: int) -> void:
	if amount <= 0:
		return
	var key: int = MineWorld.index(at.x, at.y)
	if not sim.drops.has(key):
		var empty: PackedInt32Array = PackedInt32Array()
		empty.resize(Tiles.ORE_COUNT)
		sim.drops[key] = empty
	sim.drops[key][ore] += amount
	sim.dirty_cells.append(at)
	_hook(sim)


## The Drag hook pulls the ore lying around the miner into the bag, the best first.
static func _hook(sim: MineSim) -> void:
	if not PerkRules.reaps_beside(sim) or sim.cell.y < 0:
		return
	var taken: int = 0
	for key: int in sim.drops.keys():
		var gap: Vector2i = (MineWorld.cell_of(key) - sim.cell).abs()
		if maxi(gap.x, gap.y) > RelicTable.HOOK_REACH:
			continue
		var pile: PackedInt32Array = sim.drops[key]
		for ore: int in range(Tiles.ORE_COUNT - 1, -1, -1):
			var amount: int = mini(pile[ore], sim.gear.bag_size - sim.cargo_count())
			pile[ore] -= amount
			sim.cargo[ore] += amount
			taken += amount
		if pile.count(0) == pile.size():
			sim.drops.erase(key)
		else:
			sim.drops[key] = pile
		sim.dirty_cells.append(MineWorld.cell_of(key))
	if taken > 0:
		sim.emit(MineSim.Ev.PICKUP, sim.cell, taken)


## Everything the miner does by just being in a cell: ore, items, rooms.
static func arrive(sim: MineSim) -> void:
	if sim.cell.y < 0:
		return
	collect_drops(sim)
	_hook(sim)
	var key: int = MineWorld.index(sim.cell.x, sim.cell.y)
	if sim.items.has(key):
		var item: int = sim.items[key]
		if MineHaul.is_heavy(item):
			if sim.haul.hook(sim, item):
				sim.items.erase(key)
		elif item == RoomTable.Item.CRUCIBLE and sim.cargo_count() == 0:
			# Nothing to melt: it waits for him.
			pass
		elif item != RoomTable.Item.HEART:
			sim.items.erase(key)
			_use(sim, item)
		elif MineHeart.take(sim):
			sim.items.erase(key)
	for at: int in sim.rooms.size():
		var room: Vector4i = sim.rooms[at]
		if room.w != 0:
			continue
		var area: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
		if area.has_point(sim.cell):
			room.w = 1
			sim.rooms[at] = room
			sim.count("rooms")
			PerkRules.found_room(sim)
			sim.emit(MineSim.Ev.ROOM, sim.cell, room.x)
			TaleRules.enter(sim, room.x)


static func collect_drops(sim: MineSim) -> void:
	var key: int = MineWorld.index(sim.cell.x, sim.cell.y)
	if not sim.drops.has(key):
		return
	var pile: PackedInt32Array = sim.drops[key]
	var taken: int = 0
	var rest: int = 0
	for ore: int in range(Tiles.ORE_COUNT - 1, -1, -1):
		var amount: int = mini(pile[ore], sim.gear.bag_size - sim.cargo_count())
		pile[ore] -= amount
		sim.cargo[ore] += amount
		taken += amount
		rest += pile[ore]
	var hooked: int = sim.strand.hook(sim, pile)
	taken += hooked
	if rest == hooked:
		sim.drops.erase(key)
	else:
		sim.drops[key] = pile
	if taken > 0:
		sim.dirty_cells.append(sim.cell)
		sim.emit(MineSim.Ev.PICKUP, sim.cell, taken)


static func _use(sim: MineSim, item: int) -> void:
	match item:
		RoomTable.Item.AIR:
			sim.air = float(sim.gear.air_ticks)
		RoomTable.Item.SPARE_CABLE:
			sim.spare_cable += RoomTable.SPARE_CABLE
		RoomTable.Item.DYNAMITE:
			sim.dynamite_left += 2
		RoomTable.Item.PITONS:
			sim.pitons_left += 2
		RoomTable.Item.PATCH:
			sim.cut_loss = 0.0
			sim.drum_loss = 0.0
			sim.splice_loss = 0.0
			sim.sheath_left += 1
		RoomTable.Item.STRONGBOX:
			sim.carries_strongbox = true
		RoomTable.Item.MAP:
			GroundRules.read_map(sim)
		RoomTable.Item.VEIN:
			GroundRules.cut_vein(sim)
		RoomTable.Item.CURIO:
			_keep_curio(sim)
		RoomTable.Item.IRONS:
			RigFinds.give(sim, RigTable.HITCH)
			return
		RoomTable.Item.PACK:
			sim.tales.purse += sim.tally.get(EndlessRules.PACK, 0)
			sim.count(EndlessRules.PACK_FOUND)
		_:
			if JobRules.is_mine(item):
				JobRules.use(sim, item)
			else:
				TaleRules.use(sim, item)
	sim.emit(MineSim.Ev.ITEM, sim.cell, item)


## A small find: paid at the winch, and counted by its name for the shelf at home.
static func _keep_curio(sim: MineSim) -> void:
	var curio: int = curio_at(sim, sim.cell)
	if curio >= 0:
		sim.tales.purse += CurioTable.VALUE[curio]
		sim.count(CurioTable.TALLY + CurioTable.IDS[curio])


static func curio_at(sim: MineSim, cell: Vector2i) -> int:
	return CurioTable.at(sim.world.seed_value, sim.world.beds().at(cell.x, cell.y), cell)


## Relics still to be found in a chest of this layer.
static func relics_on_offer(sim: MineSim, layer: int) -> Array[int]:
	var missing: Array[int] = []
	for relic: int in RelicTable.dealt():
		if sim.relics.has(relic):
			continue
		if relic >= RelicTable.FIRST_CLOSED and not sim.relics_open.has(relic):
			continue
		if RelicTable.is_useful(relic, layer, sim.gear.cable, sim.world.nature):
			missing.append(relic)
	return missing


## A chest is open: two relics lie in it, and the miner can take one. He gets the only one
## there is at once.
static func open_chest(sim: MineSim, at: Vector2i) -> void:
	lay_out_relics(sim, at, relics_on_offer(sim, MineWorld.layer_of(at.y)))


static func lay_out_relics(sim: MineSim, at: Vector2i, missing: Array[int]) -> void:
	if missing.is_empty():
		return
	sim.rng.shuffle(missing)
	if missing.size() == 1:
		grant_relic(sim, missing[0])
		return
	sim.offer = PackedInt32Array([missing[0], missing[1]])
	sim.emit(MineSim.Ev.OFFER, at, missing[0])


## The miner takes one of the two relics of an open chest, or both when he paid for that, see
## MineSim.offer_pick.
static func take_offer(sim: MineSim, pick: int) -> void:
	if sim.offer.is_empty():
		return
	var taken: PackedInt32Array = sim.offer.duplicate()
	if pick != PaidHelp.BOTH:
		taken = PackedInt32Array([sim.offer[clampi(pick, 0, sim.offer.size() - 1)]])
	sim.offer.clear()
	sim.offer_pick = 0
	for relic: int in taken:
		if TwistTable.is_valid(relic):
			TwistRules.take(sim, relic)
		elif PatentTable.is_valid(relic):
			PatentRules.take(sim, relic)
			if PatentTable.hall_of(relic) != PatentRules.hall_at(sim.cell):
				PatentRules.lay_out_skipped(sim)
		else:
			grant_relic(sim, relic)
			if sim.dives == 0 and sim.at_base():
				# An heirloom came first: the patents of the halls the lift went past.
				PatentRules.lay_out_skipped(sim)


## The kit after something was added or taken away: what is in the tank keeps its share.
static func refit(sim: MineSim) -> void:
	var before: Loadout = sim.gear
	var share: float = sim.air_fraction()
	sim.gear = Loadout.from_levels(sim.levels, sim.relics, sim.cable, sim.shift)
	sim.air = share * float(sim.gear.air_ticks)
	sim.pitons_left = maxi(sim.pitons_left + sim.gear.pitons - before.pitons, 0)
	sim.dynamite_left = maxi(sim.dynamite_left + sim.gear.dynamite - before.dynamite, 0)


static func grant_relic(sim: MineSim, relic: int) -> void:
	sim.relics.append(relic)
	refit(sim)
	sim.count("relics")
	sim.emit(MineSim.Ev.RELIC, sim.cell, relic)


## Marks a room as seen, so the view draws it before he is there.
static func chart_room(sim: MineSim, room: Vector4i) -> void:
	var size: Vector2i = RoomTable.size(room.x)
	for y: int in range(room.z, room.z + size.y):
		for x: int in range(room.y, room.y + size.x):
			sim.light.chart(x, y)
	sim.light_dirty = true
