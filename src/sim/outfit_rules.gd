class_name OutfitRules
extends RefCounted
## The outfit for one mine: bought before the first step, gone with the mine. Static functions on a
## MineSim; what was bought is in its counters, so the save knows it.

const USED: String = "outfit_line_used"
## Rows of the shaft the digger leaves under a winch, and how far the lamps of the crew reach.
const SHAFT_ROWS: int = 18
const LIT: int = 9


## Only a mine with a heart of its own is worth an outfit, and only before anybody was in it.
static func is_offered(sim: MineSim) -> bool:
	return sim.ticks == 0 and sim.tally.has(Journey.EXPEDITION)


## A guide knows the places of a journey, and a mine without them needs none.
static func sells(sim: MineSim, piece: int) -> bool:
	return piece != OutfitTable.GUIDE or sim.journey.count() > 0


static func has(sim: MineSim, piece: int) -> bool:
	return sim.tally.has(OutfitTable.tally(piece))


static func price(sim: MineSim, piece: int) -> int:
	return OutfitTable.price(piece, sim.gifts.size())


static func can_buy(sim: MineSim, profile: Profile, piece: int) -> bool:
	if not is_offered(sim) or not sells(sim, piece) or has(sim, piece):
		return false
	return profile.money >= price(sim, piece)


static func buy(sim: MineSim, profile: Profile, piece: int) -> bool:
	if not can_buy(sim, profile, piece) or not profile.pay(price(sim, piece)):
		return false
	sim.count(OutfitTable.tally(piece))
	match piece:
		OutfitTable.LAMPS:
			_light(sim)
		OutfitTable.DIGGER:
			_dig(sim)
		OutfitTable.GUIDE:
			for number: int in sim.journey.count():
				_chart(sim, sim.journey.area(number))
	return true


## The second line takes the load when the first one parts: once in the mine.
static func holds(sim: MineSim) -> bool:
	if not has(sim, OutfitTable.LINE) or sim.tally.has(USED):
		return false
	sim.count(USED)
	return true


static func _chart(sim: MineSim, area: Rect2i) -> void:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			sim.light.chart(x, y)
	sim.light_dirty = true


## Every room, every chest, and the best ore in the reach of the shaft.
static func _light(sim: MineSim) -> void:
	for room: Vector4i in sim.rooms:
		if room.z >= MineWorld.LAYER2_ROW:
			_chart(sim, Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x)))
	for y: int in range(MineWorld.LAYER2_ROW, MineWorld.HEART_ROW):
		var best: int = RoomTable.BEST_ORE[MineWorld.layer_of(y) - 1]
		for x: int in range(1, MineWorld.WIDTH - 1):
			var kind: int = sim.world.tile(x, y)
			var near: bool = absi(x - MineWorld.SHAFT_X) <= LIT
			if kind == Tiles.RELIC or (kind == best and near):
				sim.light.chart(x, y)


static func _dig(sim: MineSim) -> void:
	var winches: Array[Vector2i] = [MineWorld.LANDING]
	winches.append_array(MineWorld.STATIONS)
	for winch: Vector2i in winches:
		var top: int = MineHalls.base_end(winch)
		for y: int in range(top, top + SHAFT_ROWS):
			var kind: int = sim.world.tile(MineWorld.SHAFT_X, y)
			if kind != Tiles.EMPTY and Tiles.hp(kind) <= 0:
				break
			if kind != Tiles.RELIC:
				sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
