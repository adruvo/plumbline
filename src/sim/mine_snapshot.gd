class_name MineSnapshot
extends RefCounted
## Turns a running MineSim into plain data for the save file and back, so a descent can
## be continued exactly where it stopped.

const FORMAT: int = 4
## Rows a mine had in format 1, before the Kiln was dug under it.
const V1_ROWS: int = 68
## Rows in format 2, before the Magnet Vault.
const V2_ROWS: int = 124
## Rows in format 3, before the Living Rock.
const V3_ROWS: int = 176
## A goal layer nobody reaches: the descent has no end of its own.
const NO_GOAL: int = 9


static func save(sim: MineSim) -> Dictionary:
	var piles: Array = []
	for key: int in sim.drops:
		var row: Array = [key]
		row.append_array(Array(sim.drops[key]))
		piles.append(row)
	var bombs: Array = []
	for bomb: Vector3i in sim.bombs:
		bombs.append([bomb.x, bomb.y, bomb.z])
	var wobbles: Array = []
	for wobble: Vector3i in sim.wobbles:
		wobbles.append([wobble.x, wobble.y, wobble.z])
	var rocks: Array = []
	for rock: Vector4i in sim.rocks:
		rocks.append([rock.x, rock.y, rock.z, rock.w])
	var rooms: Array = []
	for room: Vector4i in sim.rooms:
		rooms.append([room.x, room.y, room.z, room.w])
	return {
		"format": FORMAT,
		"cable": CableTable.IDS[sim.cable],
		"goal_layer": sim.goal_layer,
		"anchor": [sim.anchor.x, sim.anchor.y],
		"stations": sim.stations,
		"has_landing": sim.world.has_landing,
		"landing": sim.landing,
		"has_rib": sim.world.has_rib,
		"shift": sim.shift,
		"nature": NatureTable.IDS[sim.world.nature],
		"order": OrderTable.id_of(sim.order) if sim.order >= 0 else "",
		"relics_open": Array(sim.relics_open),
		"prize": sim.prize,
		"offer": Array(sim.offer),
		"strand": sim.strand.save(),
		"runner": sim.runner.save(),
		"fork": sim.fork.save(),
		"rigging": sim.rigging.save(),
		"fray": sim.fray,
		"cut_loss": sim.cut_loss,
		"heat": sim.heat,
		"spare_cable": sim.spare_cable,
		"splice_loss": sim.splice_loss,
		"stump": sim.stump.to_array() if sim.stump != null else [],
		"strongbox": sim.carries_strongbox,
		"bell_used": sim.bell_used,
		"haul": sim.haul.item,
		"board": sim.board.save(),
		"tales": sim.tales.save(),
		"log": sim.log.save(),
		"tally": sim.tally.duplicate(),
		"drum_loss": sim.drum_loss,
		"depth_offset": sim.depth_offset,
		"round": sim.round_number,
		"carries_heart": sim.carries_heart,
		"tension": sim.tension,
		"heart_rule": sim.heart.save(),
		"journey": sim.journey.save(),
		"gifts": Array(sim.gifts),
		"heart": [sim.heart_home.x, sim.heart_home.y],
		"scars": _pairs(sim.scars),
		"swell": _pairs(sim.swell),
		"valves": _indices(sim.valves),
		"rooms": rooms,
		"items": _pairs(sim.items),
		"water": sim.water.keys(),
		"lava": _pairs(sim.lava),
		"lava_volume": sim.lava_volume,
		"seed": str(sim.world.seed_value),
		"beds": int(sim.world.bed_plan),
		"tiles": Marshalls.raw_to_base64(sim.world.tiles),
		"explored": Marshalls.raw_to_base64(sim.light.explored),
		"levels": sim.levels.duplicate(),
		"relics": Array(sim.relics),
		"rng": str(sim.rng.get_state()),
		"state": int(sim.state),
		"ticks": sim.ticks,
		"cell": [sim.cell.x, sim.cell.y],
		"facing": [sim.facing.x, sim.facing.y],
		"air": sim.air,
		"cargo": Array(sim.cargo),
		"pitons": sim.pitons_left,
		"dynamite": sim.dynamite_left,
		"sheath": sim.sheath_left,
		"cut": sim.cable_cut,
		"banked": sim.banked,
		"max_depth": sim.max_depth,
		"dives": sim.dives,
		"empty_dives": sim.empty_dives,
		"layer": sim.deepest_layer,
		"rope": sim.rope.to_array(),
		"damage": _pairs(sim.damage),
		"gas": _pairs(sim.gas),
		"drops": piles,
		"bombs": bombs,
		"wobbles": wobbles,
		"rocks": rocks,
	}


static func _pairs(source: Dictionary[int, int]) -> Array:
	var pairs: Array = []
	for key: int in source:
		pairs.append([key, source[key]])
	return pairs


static func _indices(cells: Array[Vector2i]) -> Array:
	var found: Array = []
	for cell: Vector2i in cells:
		found.append(MineWorld.index(cell.x, cell.y))
	return found


## An older descent with new layers dug under it: the rows above keep_rows stay as the
## player left them, the rows below come from the same seed. Empty when the data is broken.
static func dig_deeper(data: Dictionary, old_rows: int, keep_rows: int) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var world_seed: int = str(data.get("seed", "0")).to_int()
	var fresh: MineWorld = MineWorld.generate(world_seed)
	for part: String in ["tiles", "explored"]:
		var old: PackedByteArray = Marshalls.base64_to_raw(str(data.get(part, "")))
		if old.size() != MineWorld.WIDTH * old_rows:
			return {}
		var grown: PackedByteArray = PackedByteArray()
		grown.resize(MineWorld.WIDTH * MineWorld.HEIGHT)
		if part == "tiles":
			grown = fresh.tiles.duplicate()
		for at: int in MineWorld.WIDTH * keep_rows:
			grown[at] = old[at]
		result[part] = Marshalls.raw_to_base64(grown)
	var low: int = MineWorld.index(0, keep_rows)
	var rooms: Array = Loose.list(result.get("rooms", []))
	for room: Vector4i in fresh.rooms:
		if room.z >= keep_rows:
			rooms.append([room.x, room.y, room.z, 0])
	var drops: Array = Loose.list(result.get("drops", []))
	for key: int in fresh.loot:
		if key >= low:
			var row: Array = [key]
			row.append_array(Array(fresh.loot[key]))
			drops.append(row)
	var items: Array = Loose.list(result.get("items", []))
	for key: int in fresh.items:
		if key >= low:
			items.append([key, fresh.items[key]])
	var water: Array = Loose.list(result.get("water", []))
	for key: int in fresh.water:
		if key >= low:
			water.append(key)
	result["rooms"] = rooms
	result["drops"] = drops
	result["items"] = items
	result["water"] = water
	if old_rows < V3_ROWS:
		result["stations"] = 1 if data.get("station", false) == true else 0
	# 5 meant that no layer ends the descent, then the layer that ends it. Now the heart
	# under layer 5 does.
	if Loose.whole(data.get("goal_layer", 4)) == 5:
		result["goal_layer"] = DemoRules.LAST_LAYER if old_rows == V3_ROWS else NO_GOAL
	result["heart"] = [fresh.heart.x, fresh.heart.y]
	result["valves"] = _indices(fresh.valves)
	result["format"] = FORMAT
	return result


## Rebuilds the sim, or returns null when the data is not a usable snapshot.
static func restore(source: Dictionary) -> MineSim:
	var data: Dictionary = source
	match Loose.whole(source.get("format", 0)):
		1:
			data = dig_deeper(source, V1_ROWS, MineWorld.LAYER3_ROW)
		2:
			data = dig_deeper(source, V2_ROWS, MineWorld.LAYER4_ROW)
		3:
			data = dig_deeper(source, V3_ROWS, MineWorld.LAYER5_ROW)
	if Loose.whole(data.get("format", 0)) != FORMAT:
		return null
	var tiles: PackedByteArray = Marshalls.base64_to_raw(str(data.get("tiles", "")))
	var explored: PackedByteArray = Marshalls.base64_to_raw(str(data.get("explored", "")))
	var size: int = MineWorld.WIDTH * MineWorld.HEIGHT
	if tiles.size() != size or explored.size() != size:
		return null
	var world: MineWorld = MineWorld.new()
	world.tiles = tiles
	world.seed_value = str(data.get("seed", "0")).to_int()
	world.has_skin = tiles.has(Tiles.SKIN)
	world.has_landing = data.get("has_landing", false) == true
	world.has_rib = data.get("has_rib", false) == true
	# A descent from before there were two plans has the first one.
	var plan: int = clampi(Loose.whole(data.get("beds", 0)), 0, MineBeds.Plan.DRUM)
	world.bed_plan = plan as MineBeds.Plan
	world.nature = maxi(NatureTable.IDS.find(str(data.get("nature", "plain"))), 0)
	var cable: int = maxi(CableTable.IDS.find(str(data.get("cable", "line"))), 0)
	var shift: int = clampi(Loose.whole(data.get("shift", 0)), 0, ShiftTable.LAST)
	var levels: Dictionary = Loose.dict(data.get("levels", {}))
	var sim: MineSim = MineSim.new(world.seed_value, levels, world, cable, shift)
	for relic: Variant in Loose.list(data.get("relics", [])):
		if RelicTable.is_valid(Loose.whole(relic)):
			sim.relics.append(Loose.whole(relic))
	sim.gear = Loadout.from_levels(sim.levels, sim.relics, cable, shift)
	sim.rng.set_state(str(data.get("rng", "0")).to_int())
	sim.light.explored = explored
	sim.state = clampi(Loose.whole(data.get("state", 0)), 0, 2) as MineSim.State
	sim.ticks = Loose.whole(data.get("ticks", 0))
	sim.cell = Loose.cell(data.get("cell", []), MineSim.ANCHOR)
	sim.prev_cell = sim.cell
	sim.facing = Loose.cell(data.get("facing", []), Vector2i.DOWN)
	sim.air = clampf(Loose.number(data.get("air", 0.0)), 0.0, float(sim.gear.air_ticks))
	var cargo: Array = Loose.list(data.get("cargo", []))
	for ore: int in mini(cargo.size(), Tiles.ORE_COUNT):
		sim.cargo[ore] = maxi(Loose.whole(cargo[ore]), 0)
	sim.pitons_left = Loose.whole(data.get("pitons", 0))
	sim.dynamite_left = Loose.whole(data.get("dynamite", 0))
	sim.sheath_left = Loose.whole(data.get("sheath", 0))
	sim.cable_cut = data.get("cut", false) == true
	sim.banked = Loose.whole(data.get("banked", 0))
	sim.max_depth = Loose.whole(data.get("max_depth", 0))
	sim.dives = Loose.whole(data.get("dives", 0))
	sim.empty_dives = Loose.whole(data.get("empty_dives", 0))
	sim.deepest_layer = Loose.whole(data.get("layer", 0))
	_restore_cable(sim, data)
	_restore_chart(sim, data)
	if not sim.rope.from_array(Loose.list(data.get("rope", []))):
		return null
	# Whatever held the cable begins anew when he is back.
	CableHold.release(sim)
	if sim.cell.y < MineWorld.SURFACE_ROW or sim.world.is_solid(sim.cell.x, sim.cell.y):
		return null
	sim.rigging.restore(sim, Loose.dict(data.get("rigging", {})))
	_restore_lists(sim, data)
	sim.light.update(sim.world, sim.cell, sim.gear.lamp_radius)
	return sim


static func _restore_cable(sim: MineSim, data: Dictionary) -> void:
	sim.goal_layer = clampi(Loose.whole(data.get("goal_layer", 4)), 3, NO_GOAL)
	sim.anchor = Loose.cell(data.get("anchor", []), MineSim.ANCHOR)
	sim.stations = clampi(Loose.whole(data.get("stations", 0)), 0, MineWorld.STATIONS.size())
	sim.landing = sim.world.has_landing and data.get("landing", false) == true
	sim.fray = clampf(Loose.number(data.get("fray", 0.0)), 0.0, 0.99)
	sim.cut_loss = Loose.number(data.get("cut_loss", 0.0))
	sim.drum_loss = Loose.number(data.get("drum_loss", 0.0))
	sim.depth_offset = maxi(Loose.whole(data.get("depth_offset", 0)), 0)
	sim.round_number = maxi(Loose.whole(data.get("round", 0)), 0)
	sim.carries_heart = data.get("carries_heart", false) == true and not sim.cable_cut
	sim.tension = clampf(Loose.number(data.get("tension", 0.0)), 0.0, 0.99)
	sim.gifts = Loose.numbers(data.get("gifts", []), HeartTable.COUNT)
	sim.journey = Journey.restored(Loose.dict(data.get("journey", {})))
	JourneyGround.open_ways(sim, sim.journey)
	sim.heart = HeartRule.of(sim)
	var rule: Variant = data.get("heart_rule", [])
	if rule is Array:
		var kept: Array = rule
		sim.heart.restore(kept)
	sim.heart_home = Loose.cell(data.get("heart", []), sim.heart_home)
	sim.heat = clampf(Loose.number(data.get("heat", 0.0)), 0.0, 0.99)
	sim.spare_cable = Loose.number(data.get("spare_cable", 0.0))
	sim.splice_loss = Loose.number(data.get("splice_loss", 0.0))
	sim.carries_strongbox = data.get("strongbox", false) == true
	sim.bell_used = data.get("bell_used", false) == true
	sim.lava_volume = Loose.whole(data.get("lava_volume", 0))
	var tales: Dictionary = Loose.dict(data.get("tales", {}))
	# Until 0.20.0 the first trips had a drawer of their own.
	var first: Dictionary = Loose.dict(data.get("first", {}))
	sim.tales.restore(tales, first)
	sim.haul.restore(data.get("haul", first.get("haul", 0)))
	sim.board.restore(Loose.dict(data.get("board", {})), tales)
	sim.log.restore(Loose.dict(data.get("log", {})))
	var tally: Dictionary = Loose.dict(data.get("tally", {}))
	for key: Variant in tally:
		sim.tally[str(key)] = Loose.whole(tally[key])
	var stump: CableRope = CableRope.new(sim.world, sim.anchor)
	if stump.from_array(Loose.list(data.get("stump", []))):
		sim.stump = stump


static func _restore_chart(sim: MineSim, data: Dictionary) -> void:
	for order: int in OrderTable.COUNT:
		if OrderTable.id_of(order) == str(data.get("order", "")):
			sim.order = order
	var open: Variant = data.get("relics_open", 0)
	if open is Array:
		sim.relics_open.clear()
		for relic: Variant in Loose.list(open):
			if RelicTable.closed().has(Loose.whole(relic)):
				sim.relics_open.append(Loose.whole(relic))
	else:
		# Until 0.23.0 it was how many of the row.
		var count: int = clampi(Loose.whole(open), 0, sim.relics_open.size())
		sim.relics_open = sim.relics_open.slice(0, count)
	sim.prize = Loose.whole(data.get("prize", -1))
	for relic: Variant in Loose.list(data.get("offer", [])):
		if RelicTable.is_valid(Loose.whole(relic)):
			sim.offer.append(Loose.whole(relic))
	sim.strand.restore(Loose.dict(data.get("strand", {})))
	sim.runner.restore(Loose.dict(data.get("runner", {})))
	sim.fork.restore(Loose.dict(data.get("fork", {})))


static func _restore_pairs(target: Dictionary[int, int], source: Variant) -> void:
	for raw: Variant in Loose.list(source):
		var row: Array = Loose.list(raw)
		if row.size() >= 2:
			target[Loose.whole(row[0])] = Loose.whole(row[1])


static func _restore_lists(sim: MineSim, data: Dictionary) -> void:
	_restore_pairs(sim.damage, data.get("damage", []))
	_restore_pairs(sim.scars, data.get("scars", []))
	_restore_pairs(sim.swell, data.get("swell", []))
	for key: Variant in Loose.list(data.get("valves", [])):
		sim.valves.append(
			MineWorld.cell_of(clampi(Loose.whole(key), 0, sim.world.tiles.size() - 1))
		)
	_restore_pairs(sim.gas, data.get("gas", []))
	_restore_pairs(sim.items, data.get("items", []))
	_restore_pairs(sim.lava, data.get("lava", []))
	for key: Variant in Loose.list(data.get("water", [])):
		sim.water[Loose.whole(key)] = 1
	for raw: Variant in Loose.list(data.get("rooms", [])):
		var row: Array = Loose.list(raw)
		if row.size() >= 4:
			var kind: int = clampi(Loose.whole(row[0]), 0, RoomTable.COUNT - 1)
			sim.rooms.append(
				Vector4i(kind, Loose.whole(row[1]), Loose.whole(row[2]), Loose.whole(row[3]))
			)
	for raw: Variant in Loose.list(data.get("drops", [])):
		var row: Array = Loose.list(raw)
		if row.size() < 2:
			continue
		var pile: PackedInt32Array = PackedInt32Array()
		for ore: int in Tiles.ORE_COUNT:
			pile.append(maxi(Loose.whole(row[ore + 1]), 0) if ore + 1 < row.size() else 0)
		sim.drops[Loose.whole(row[0])] = pile
	for raw: Variant in Loose.list(data.get("bombs", [])):
		var row: Array = Loose.list(raw)
		if row.size() >= 3:
			sim.bombs.append(
				Vector3i(Loose.whole(row[0]), Loose.whole(row[1]), Loose.whole(row[2]))
			)
	for raw: Variant in Loose.list(data.get("wobbles", [])):
		var row: Array = Loose.list(raw)
		if row.size() >= 3:
			sim.wobbles.append(
				Vector3i(Loose.whole(row[0]), Loose.whole(row[1]), Loose.whole(row[2]))
			)
	for raw: Variant in Loose.list(data.get("rocks", [])):
		var row: Array = Loose.list(raw)
		if row.size() >= 4:
			var rock: Vector4i = Vector4i(
				Loose.whole(row[0]), Loose.whole(row[1]), Loose.whole(row[2]), Loose.whole(row[3])
			)
			sim.rocks.append(rock)
