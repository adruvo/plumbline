class_name MineSnapshot
extends RefCounted
## Turns a running MineSim into plain data for the save file and back, so a descent can
## be continued exactly where it stopped.

const FORMAT: int = 1


static func save(sim: MineSim) -> Dictionary:
	var pairs_damage: Array = []
	for key: int in sim.damage:
		pairs_damage.append([key, sim.damage[key]])
	var pairs_gas: Array = []
	for key: int in sim.gas:
		pairs_gas.append([key, sim.gas[key]])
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
	return {
		"format": FORMAT,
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
		"damage": pairs_damage,
		"gas": pairs_gas,
		"drops": piles,
		"bombs": bombs,
		"wobbles": wobbles,
		"rocks": rocks,
	}


## Rebuilds the sim, or returns null when the data is not a usable snapshot.
static func restore(data: Dictionary) -> MineSim:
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
	var sim: MineSim = MineSim.new(world.seed_value, _dict(data.get("levels", {})), world)
	for relic: Variant in _list(data.get("relics", [])):
		sim.relics.append(clampi(_whole(relic), 0, RelicTable.COUNT - 1))
	sim.gear = Loadout.from_levels(sim.levels, sim.relics)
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
	if not sim.rope.from_array(_list(data.get("rope", []))):
		return null
	if sim.cell.y < MineWorld.SURFACE_ROW or sim.world.is_solid(sim.cell.x, sim.cell.y):
		return null
	_restore_lists(sim, data)
	sim.light.update(sim.world, sim.cell, sim.gear.lamp_radius)
	return sim


static func _restore_lists(sim: MineSim, data: Dictionary) -> void:
	for raw: Variant in _list(data.get("damage", [])):
		var row: Array = _list(raw)
		if row.size() >= 2:
			sim.damage[_whole(row[0])] = _whole(row[1])
	for raw: Variant in _list(data.get("gas", [])):
		var row: Array = _list(raw)
		if row.size() >= 2:
			sim.gas[_whole(row[0])] = _whole(row[1])
	for raw: Variant in _list(data.get("drops", [])):
		var row: Array = _list(raw)
		if row.size() < 1 + Tiles.ORE_COUNT:
			continue
		var pile: PackedInt32Array = PackedInt32Array()
		for ore: int in Tiles.ORE_COUNT:
			pile.append(maxi(_whole(row[ore + 1]), 0))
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
