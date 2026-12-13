class_name MineSnapshot
extends RefCounted
## Turns a running MineSim into plain data for the save file and back, so a descent can
## be continued exactly where it stopped.

const FORMAT: int = 2
## Rows a mine had in format 1, before the Kiln was dug under it.
const V1_ROWS: int = 68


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
		"station": sim.station_open,
		"heat": sim.heat,
		"spare_cable": sim.spare_cable,
		"splice_loss": sim.splice_loss,
		"stump": sim.stump.to_array() if sim.stump != null else [],
		"strongbox": sim.carries_strongbox,
		"bell_used": sim.bell_used,
		"tally": sim.tally.duplicate(),
		"rooms": rooms,
		"items": _pairs(sim.items),
		"water": sim.water.keys(),
		"lava": _pairs(sim.lava),
		"lava_volume": sim.lava_volume,
		"seed": str(sim.world.seed_value),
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


## A format 1 descent with the Kiln dug under it: the old rows stay as the player left
## them, the rows below come from the same seed. Rooms only appear in the new rows.
static func upgrade_v1(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var world_seed: int = str(data.get("seed", "0")).to_int()
	var fresh: MineWorld = MineWorld.generate(world_seed)
	for part: String in ["tiles", "explored"]:
		var old: PackedByteArray = Marshalls.base64_to_raw(str(data.get(part, "")))
		if old.size() != MineWorld.WIDTH * V1_ROWS:
			return {}
		var grown: PackedByteArray = PackedByteArray()
		grown.resize(MineWorld.WIDTH * MineWorld.HEIGHT)
		if part == "tiles":
			grown = fresh.tiles.duplicate()
		for at: int in MineWorld.WIDTH * MineWorld.LAYER3_ROW:
			grown[at] = old[at]
		result[part] = Marshalls.raw_to_base64(grown)
	var low: int = MineWorld.index(0, MineWorld.LAYER3_ROW)
	var rooms: Array = []
	for room: Vector4i in fresh.rooms:
		if room.z >= MineWorld.LAYER3_ROW:
			rooms.append([room.x, room.y, room.z, 0])
	var drops: Array = _list(result.get("drops", []))
	for key: int in fresh.loot:
		if key >= low:
			var row: Array = [key]
			row.append_array(Array(fresh.loot[key]))
			drops.append(row)
	result["rooms"] = rooms
	result["drops"] = drops
	result["items"] = _pairs(fresh.items).filter(func(pair: Array) -> bool: return pair[0] >= low)
	result["water"] = Array(fresh.water).filter(func(key: int) -> bool: return key >= low)
	result["format"] = 2
	return result


## Rebuilds the sim, or returns null when the data is not a usable snapshot.
static func restore(source: Dictionary) -> MineSim:
	var data: Dictionary = source
	if _whole(data.get("format", 0)) == 1:
		data = upgrade_v1(source)
	if _whole(data.get("format", 0)) != FORMAT:
		return null
	var tiles: PackedByteArray = Marshalls.base64_to_raw(str(data.get("tiles", "")))
	var explored: PackedByteArray = Marshalls.base64_to_raw(str(data.get("explored", "")))
	var size: int = MineWorld.WIDTH * MineWorld.HEIGHT
	if tiles.size() != size or explored.size() != size:
		return null
	var world: MineWorld = MineWorld.new()
	world.tiles = tiles
	world.seed_value = str(data.get("seed", "0")).to_int()
	var cable: int = maxi(CableTable.IDS.find(str(data.get("cable", "line"))), 0)
	var sim: MineSim = MineSim.new(world.seed_value, _dict(data.get("levels", {})), world, cable)
	for relic: Variant in _list(data.get("relics", [])):
		sim.relics.append(clampi(_whole(relic), 0, RelicTable.COUNT - 1))
	sim.gear = Loadout.from_levels(sim.levels, sim.relics, cable)
	sim.rng.set_state(str(data.get("rng", "0")).to_int())
	sim.light.explored = explored
	sim.state = clampi(_whole(data.get("state", 0)), 0, 2) as MineSim.State
	sim.ticks = _whole(data.get("ticks", 0))
	sim.cell = _cell(data.get("cell", []), MineSim.ANCHOR)
	sim.prev_cell = sim.cell
	sim.facing = _cell(data.get("facing", []), Vector2i.DOWN)
	sim.air = clampf(_number(data.get("air", 0.0)), 0.0, float(sim.gear.air_ticks))
	var cargo: Array = _list(data.get("cargo", []))
	for ore: int in mini(cargo.size(), Tiles.ORE_COUNT):
		sim.cargo[ore] = maxi(_whole(cargo[ore]), 0)
	sim.pitons_left = _whole(data.get("pitons", 0))
	sim.dynamite_left = _whole(data.get("dynamite", 0))
	sim.sheath_left = _whole(data.get("sheath", 0))
	sim.cable_cut = data.get("cut", false) == true
	sim.banked = _whole(data.get("banked", 0))
	sim.max_depth = _whole(data.get("max_depth", 0))
	sim.dives = _whole(data.get("dives", 0))
	sim.empty_dives = _whole(data.get("empty_dives", 0))
	sim.deepest_layer = _whole(data.get("layer", 0))
	_restore_cable(sim, data)
	if not sim.rope.from_array(_list(data.get("rope", []))):
		return null
	if sim.cell.y < MineWorld.SURFACE_ROW or sim.world.is_solid(sim.cell.x, sim.cell.y):
		return null
	_restore_lists(sim, data)
	sim.light.update(sim.world, sim.cell, sim.gear.lamp_radius)
	return sim


static func _restore_cable(sim: MineSim, data: Dictionary) -> void:
	sim.goal_layer = clampi(_whole(data.get("goal_layer", 4)), 3, 5)
	sim.anchor = _cell(data.get("anchor", []), MineSim.ANCHOR)
	sim.station_open = data.get("station", false) == true
	sim.heat = clampf(_number(data.get("heat", 0.0)), 0.0, 0.99)
	sim.spare_cable = _number(data.get("spare_cable", 0.0))
	sim.splice_loss = _number(data.get("splice_loss", 0.0))
	sim.carries_strongbox = data.get("strongbox", false) == true
	sim.bell_used = data.get("bell_used", false) == true
	sim.lava_volume = _whole(data.get("lava_volume", 0))
	var tally: Dictionary = _dict(data.get("tally", {}))
	for key: Variant in tally:
		sim.tally[str(key)] = _whole(tally[key])
	var stump: CableRope = CableRope.new(sim.world, sim.anchor)
	if stump.from_array(_list(data.get("stump", []))):
		sim.stump = stump


static func _restore_pairs(target: Dictionary[int, int], source: Variant) -> void:
	for raw: Variant in _list(source):
		var row: Array = _list(raw)
		if row.size() >= 2:
			target[_whole(row[0])] = _whole(row[1])


static func _restore_lists(sim: MineSim, data: Dictionary) -> void:
	_restore_pairs(sim.damage, data.get("damage", []))
	_restore_pairs(sim.gas, data.get("gas", []))
	_restore_pairs(sim.items, data.get("items", []))
	_restore_pairs(sim.lava, data.get("lava", []))
	for key: Variant in _list(data.get("water", [])):
		sim.water[_whole(key)] = 1
	for raw: Variant in _list(data.get("rooms", [])):
		var row: Array = _list(raw)
		if row.size() >= 4:
			var kind: int = clampi(_whole(row[0]), 0, RoomTable.COUNT - 1)
			sim.rooms.append(Vector4i(kind, _whole(row[1]), _whole(row[2]), _whole(row[3])))
	for raw: Variant in _list(data.get("drops", [])):
		var row: Array = _list(raw)
		if row.size() < 2:
			continue
		var pile: PackedInt32Array = PackedInt32Array()
		for ore: int in Tiles.ORE_COUNT:
			pile.append(maxi(_whole(row[ore + 1]), 0) if ore + 1 < row.size() else 0)
		sim.drops[_whole(row[0])] = pile
	for raw: Variant in _list(data.get("bombs", [])):
		var row: Array = _list(raw)
		if row.size() >= 3:
			sim.bombs.append(Vector3i(_whole(row[0]), _whole(row[1]), _whole(row[2])))
	for raw: Variant in _list(data.get("wobbles", [])):
		var row: Array = _list(raw)
		if row.size() >= 3:
			sim.wobbles.append(Vector3i(_whole(row[0]), _whole(row[1]), _whole(row[2])))
	for raw: Variant in _list(data.get("rocks", [])):
		var row: Array = _list(raw)
		if row.size() >= 4:
			var rock: Vector4i = Vector4i(
				_whole(row[0]), _whole(row[1]), _whole(row[2]), _whole(row[3])
			)
			sim.rocks.append(rock)


static func _cell(value: Variant, fallback: Vector2i) -> Vector2i:
	var row: Array = _list(value)
	if row.size() < 2:
		return fallback
	return Vector2i(_whole(row[0]), _whole(row[1]))


static func _list(value: Variant) -> Array:
	if value is Array:
		var list: Array = value
		return list
	return []


static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		var dict: Dictionary = value
		return dict
	return {}


static func _number(value: Variant) -> float:
	if value is int or value is float:
		var number: float = value
		return number
	return 0.0


static func _whole(value: Variant) -> int:
	return roundi(_number(value))
