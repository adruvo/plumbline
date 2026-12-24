class_name TaleRules
extends RefCounted
## People, rooms, tools and hunters of TaleTable in the mine: how they are laid out while the miner
## stands at the winch, and what they leave him with. What the ground does is in GroundRules.
## Static functions on a MineSim; the state is in MineSim.tales.

## Value of the event TALE.
enum Sign { MET, WARN, DONE, SING, STILL, DRIFT, GUIDE, BREATH }

## How much slower a cable in wet felt gets hot.
const FELT_HEAT: float = 0.3
## Share of the bag the crucible adds.
const MELT_SHARE: float = 0.5
const CANARY_STEP: int = 12
const CANARY_REACH: int = 5
const CANARY_KNOWS: PackedInt32Array = [Tiles.GAS, Tiles.MAGMA, Tiles.NEST, Tiles.GLAND]
const LETTER_ORE: int = 4
const HERMIT_CABLE: float = 8.0
## Ticks without breathing, and how far an orrery shows.
const HUSH_TICKS: int = 1500
const ORRERY_REACH: int = 12
## The rooms in which a tool lies, and the line of the shop it begins.
const TOOLS: Dictionary[int, StringName] = {
	TaleTable.Tale.RUNNER: UpgradeTable.RUNNER, TaleTable.Tale.FORK: UpgradeTable.FORK
}
## Where a tool may lie when there is no room near his way.
const FAR_GAPS: Vector2i = Vector2i(2, 10)
const FAR_END: int = 40


## Prepares a tale. False when the mine has no room for it.
static func lay_out(sim: MineSim, tale: int, layer: int, rng: SimRng) -> bool:
	var tales: MineTales = sim.tales
	var room: int = TaleTable.room_of(tale)
	if room >= 0:
		# A tool lies in every layer until he has it.
		var home: int = layer if TaleTable.FIRST.has(tale) else TaleTable.layer_of(tale)
		var rows: Vector2i = TaleTable.ROWS[home - 1]
		var at: Vector2i = LateRoom.spot(
			sim, RoomTable.size(room), rng, rows, TripDealer.GAPS, TripDealer.NEAR_END
		)
		if at.x < 0 and TaleTable.FIRST.has(tale):
			# He needs it: then farther from his way, and higher up.
			at = LateRoom.spot(sim, RoomTable.size(room), rng, rows, FAR_GAPS, FAR_END)
		if at.x < 0:
			return false
		LateRoom.build(sim, room, at, home)
		tales.spot = at + RoomTable.size(room) / 2
		return true
	if TaleTable.is_hunter(tale):
		# From the landing the digging begins in the shale: what lives over it comes after him.
		return tales.hunter.settle(sim, maxi(TaleTable.layer_of(tale), lowest(sim)), rng)
	return true


## The first layer of rock under the winch.
static func lowest(sim: MineSim) -> int:
	return MineWorld.layer_of(maxi(sim.anchor.y, 0))


static func update(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if not tales.open:
		return
	tales.hunter.update(sim)
	if tales.canary and sim.ticks % CANARY_STEP == 0 and sim.cell.y >= 0:
		if LateRoom.chart_around(sim, sim.cell, CANARY_REACH, CANARY_KNOWS) > 0:
			sim.emit(MineSim.Ev.TALE, sim.cell, Sign.SING)
	if sim.at_base():
		return
	tales.hush = maxi(tales.hush - 1, 0)
	# A hunter is met with the first sign of it.
	if tales.hunter.mood > MineHunter.Mood.SLEEP:
		var tale: int = TaleTable.hunter_of(tales.hunter.kind)
		if not tales.seen.has(tale):
			tales.meet(tale)


## He walked onto something of a tale.
static func use(sim: MineSim, item: int) -> void:
	var tales: MineTales = sim.tales
	match item:
		RoomTable.Item.CANARY:
			tales.canary = true
		RoomTable.Item.LETTER:
			_dig_up(sim)
		RoomTable.Item.STOKER:
			tales.felt = true
			sim.heat = 0.0
		RoomTable.Item.CRUCIBLE:
			tales.purse += roundi(float(sim.cargo_value()) * MELT_SHARE)
		RoomTable.Item.HERMIT:
			sim.spare_cable += HERMIT_CABLE
			sim.dynamite_left += 1
		RoomTable.Item.CLOCK:
			tales.hush = HUSH_TICKS
		RoomTable.Item.GARDENER:
			tales.calm = true
		RoomTable.Item.RUNNER, RoomTable.Item.FORK:
			_find_a_tool(sim, item)
	tales.meet(TaleTable.of_item(item))
	keep_found(sim)


## A tool he owns already is worth something to the keeper.
static func _find_a_tool(sim: MineSim, item: int) -> void:
	var id: StringName = TOOLS[TaleTable.of_item(item)]
	if Loadout.level_of(sim.levels, id) > 0:
		sim.tales.purse += UpgradeTable.cost(id, 0) / 2


## The tale of a tool may be told from this winch: he has not got it, and he could use it.
static func is_due(sim: MineSim, tale: int, layer: int) -> bool:
	if layer < TaleTable.layer_of(tale) or has_tool(sim, tale):
		return false
	if tale == TaleTable.Tale.FORK:
		if not has_tool(sim, TaleTable.Tale.RUNNER):
			return false
		# One thing at a time: first he sends a bag up.
		return layer > 2 or sim.tally.get("sent", 0) >= TaleTable.FORK_BAGS
	return layer > 2 or int(MineCable.limit(sim)) >= TaleTable.RUNNER_REACH


static func item_of(tale: int) -> int:
	return RoomTable.Item.RUNNER if tale == TaleTable.Tale.RUNNER else RoomTable.Item.FORK


static func has_tool(sim: MineSim, tale: int) -> bool:
	return Loadout.level_of(sim.levels, TOOLS[tale]) > 0


## Whoever has found a tool has it, whatever the shop says.
static func keep_found(sim: MineSim) -> void:
	for tale: int in TOOLS:
		var id: StringName = TOOLS[tale]
		if sim.tales.known.has(tale) and Loadout.level_of(sim.levels, id) == 0:
			sim.levels[String(id)] = 1
			sim.gear = Loadout.from_levels(sim.levels, sim.relics, sim.cable, sim.shift)


static func keep_tools(profile: Profile, sim: MineSim) -> void:
	for tale: int in TOOLS:
		if sim.tales.known.has(tale) and profile.level(TOOLS[tale]) == 0:
			profile.levels[String(TOOLS[tale])] = 1


## A room whose only secret is what stands in it.
static func enter(sim: MineSim, room: int) -> void:
	var tale: int = TaleTable.of_room(room)
	if tale < 0 or TaleTable.kind_of(tale) != TaleTable.Kind.ROOM or room == RoomTable.FOUNDRY:
		return
	if room == RoomTable.ORRERY:
		var layer: int = clampi(layer_here(sim), 1, 5) - 1
		var ores: PackedInt32Array = [RoomTable.GOOD_ORE[layer], RoomTable.BEST_ORE[layer]]
		LateRoom.chart_around(sim, sim.cell, ORRERY_REACH, ores)
	sim.tales.meet(tale)


static func layer_here(sim: MineSim) -> int:
	return MineWorld.layer_of(maxi(sim.cell.y, 0))


static func ore_tiles() -> PackedInt32Array:
	var tiles: PackedInt32Array = PackedInt32Array()
	for kind: int in Tiles.COUNT:
		if Tiles.ore_index(kind) >= 0:
			tiles.append(kind)
	return tiles


## What the letter speaks of lies buried three steps on.
static func _dig_up(sim: MineSim) -> void:
	var rows: Vector2i = Vector2i(1, MineWorld.HEIGHT - 3)
	for gap: Vector2i in [
		Vector2i(4, 1), Vector2i(-4, 1), Vector2i(4, 2), Vector2i(-4, 2), Vector2i(0, 3)
	]:
		var at: Vector2i = sim.cell + gap
		if not LateRoom.splits(sim, at, rows):
			continue
		sim.world.set_tile(at.x, at.y, Tiles.EMPTY)
		LateRoom.touch(sim, at)
		MineItems.add_drop(sim, at, Tiles.ore_index(Tiles.GOLD), LETTER_ORE)
		sim.light.chart(at.x, at.y)
		sim.tales.spot = at
		return


## Multiplier of the heat a cable takes, and of the time the winch needs.
static func heat_rate(sim: MineSim) -> float:
	return FELT_HEAT if sim.tales.felt else 1.0


static func slow(sim: MineSim) -> float:
	return MineHunter.CLAMP_SLOW if sim.tales.hunter.clamp_left > 0 else 1.0
