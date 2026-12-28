class_name JourneyForgePlay
extends RefCounted
## What moves in the places of the Burning mine: the lava in its channel, the moulds that fill, the
## chain. Static functions that draw on JourneyThings.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const FIRE: Color = Color(1.0, 0.55, 0.16)
const LINE: Color = Color(1.0, 0.88, 0.55)
## Seconds a hand stays on the lever.
const HAND: float = 0.35


static func draw(on: JourneyThings, way: JourneyForge, number: int) -> void:
	var tint: Color = on.place.light_of(number)
	var works: bool = not way.is_done(number)
	if number == JourneyForge.CHAIN:
		_draw_chain(on, way, tint)
	else:
		_draw_mould(on, way, number, "m", tint)
		_draw_mould(on, way, number, "n", tint)
	if works and way.second == null:
		_draw_channel(on, way, number)
	if works:
		_draw_flow(on, way, number)
	_draw_pot(on, way, number, tint)
	on.draw_door(number, JourneyForgeArt.HATCH, tint)
	if way.under == number and way.rising >= 0:
		var area: Rect2i = way.area(number)
		var top: float = float(way.floor_of(number)) + 1.0 - way.height()
		pool(on, area, top, float(way.floor_of(number)) + 1.0)


static func spot(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


## Lava from this row down to that one, in every open cell of a place.
static func pool(on: JourneyThings, area: Rect2i, top: float, foot: float) -> void:
	var world: MineWorld = way_world(on)
	for y: int in range(floori(top), ceili(foot)):
		for x: int in range(area.position.x + 1, area.end.x - 1):
			if world.is_solid(x, y):
				continue
			var high: float = clampf(top - float(y), 0.0, 1.0)
			_lava(on, Rect2(float(x), float(y) + high, 1.0, 1.0 - high), 0)
			if y == floori(top):
				_skin(on, x, top)
				LampGlow.draw(on, Vector2(float(x) + 0.5, top) * CELL, 30.0, Color(FIRE, 0.3))


static func way_world(on: JourneyThings) -> MineWorld:
	return on.place.sim.world


static func _skin(on: JourneyThings, x: int, top: float) -> void:
	for step: int in 4:
		var wave: float = roundf(sin(float(x * 4 + step) * 0.9 + on.clock() * 2.4) * 1.6) * ART
		var at: Vector2 = Vector2(
			float(x) * CELL + float(step) * 4.0, roundf(top * CELL / ART) * ART + wave
		)
		on.draw_rect(Rect2(at, Vector2(4.0, 3.4)), HeartPlay.LAVA[1])
		on.draw_rect(Rect2(at, Vector2(4.0, 1.4)), HeartPlay.LAVA[0])


## A piece of flowing lava, in tiles.
static func _lava(on: JourneyThings, box: Rect2, shift: int) -> void:
	var side: float = float(LavaArt.SIDE)
	var from: Vector2 = Vector2(fposmod(box.position.x, 1.0), fposmod(box.position.y, 1.0))
	var part: Rect2 = Rect2(from * side, box.size.min(Vector2.ONE - from) * side)
	on.draw_texture_rect_region(
		LavaArt.frame(on.clock(), shift), Rect2(box.position * CELL, part.size / side * CELL), part
	)


## The way somebody marked with chalk: dots on the clay he still has to dig.
static func _draw_channel(on: JourneyThings, way: JourneyForge, number: int) -> void:
	for cell: Vector2i in JourneyChannel.cells(way, number):
		var shut: bool = way_world(on).is_solid(cell.x, cell.y)
		var color: Color = LINE if shut else Color(LINE, 0.25)
		PixelSign.disc(on, spot(cell), 2.4, color)


static func _draw_flow(on: JourneyThings, way: JourneyForge, number: int) -> void:
	var flow: LavaFlow = way.flow
	if number != way.place_at(on.place.sim.cell):
		return
	for cell: Vector2i in flow.glows:
		var age: float = float(on.place.sim.ticks - flow.glows[cell]) / float(LavaFlow.GLOW)
		if age >= 1.0 or way.is_wanted(number, cell):
			continue
		var wide: float = lerpf(0.5, 0.14, age)
		_lava(on, Rect2(float(cell.x) + 0.5 - wide, float(cell.y), wide * 2.0, 1.0), cell.y)
		LampGlow.draw(on, spot(cell), 20.0, Color(FIRE, 0.4 * (1.0 - age)))
	for drop: Vector3i in flow.drops:
		var cold: float = 1.0 - clampf(float(drop.z) / 14.0, 0.0, 1.0)
		var at: Vector2 = spot(Vector2i(drop.x, drop.y))
		var piece: int = JourneyForgeArt.BRIGHT if cold < 0.7 else JourneyForgeArt.DARK
		on.picture(piece, PixelSign.snapped_to(at), Color.WHITE)
		LampGlow.draw(on, at, 26.0, Color(FIRE, 0.55 * (1.0 - cold * 0.7)))


## It fills from its foot, and the lava shows in the hollow only.
static func _draw_mould(
	on: JourneyThings, way: JourneyForge, number: int, mark: String, tint: Color
) -> void:
	var cells: Array[Vector2i] = way.marked(number, mark)
	if cells.is_empty():
		return
	var middle: Vector2 = spot(cells[4])
	var is_key: bool = mark == "m"
	var share: float = (
		float(way.filled[number * 2 + (0 if is_key else 1)]) / float(JourneyForge.NEEDS)
	)
	var corner: Vector2 = Vector2(cells[0])
	if way.is_hall(number) and (way.second != null or way.is_done(number)):
		# The pieces are drawn on their own now, see SecondLift.
		share = 0.0
	on.draw_rect(Rect2(corner * CELL, Vector2(48, 48)), Color("1a1012"))
	var top: float = 2.75 - 2.5 * share
	for y: int in 3:
		for x: int in 3:
			var high: float = clampf(top - float(y), 0.0, 1.0)
			if high < 1.0 and share > 0.0:
				_lava(on, Rect2(corner.x + x, corner.y + y + high, 1.0, 1.0 - high), 0)
	var glow: float = 0.2 + share * 0.5
	on.picture(JourneyForgeArt.MOULD_KEY if is_key else JourneyForgeArt.MOULD_BRIDGE, middle, tint)
	LampGlow.draw(on, middle, 34.0, Color(FIRE, glow * share))


static func _draw_pot(on: JourneyThings, way: JourneyForge, number: int, tint: Color) -> void:
	var from: Vector2 = spot(way.marked(number, "s")[0]) + Vector2(0.0, -20.0)
	LampGlow.draw(on, from + Vector2(0.0, -10.0), 40.0, Color(FIRE, 0.5))
	on.picture(JourneyForgeArt.POT, from, tint)
	var lever: Vector2i = way.marked(number, "=")[0]
	var side: float = float(signi(Journey.SHAFT - lever.x))
	var age: float = float(on.place.sim.ticks - way.pulled) / 60.0
	var down: float = 0.7 if age < HAND else -0.5
	var root: Vector2 = spot(lever) + Vector2(side * 2.0, 4.0)
	if not way.is_done(number) and way.flow.is_idle():
		LampGlow.draw(on, root, 28.0, Color(LINE, 0.55))
	on.draw_set_transform(root, down * side, Vector2(side, 1.0))
	on.picture(JourneyForgeArt.LEVER, Vector2(9.0, 0.0), tint)
	on.draw_set_transform(Vector2.ZERO)
	PixelSign.disc(on, root, 3.4, Color("8c94ac") * tint)


## The chain with its moulds, and in front of it the hole where it falls in.
static func _draw_chain(on: JourneyThings, way: JourneyForge, tint: Color) -> void:
	var corner: Vector2 = Vector2(way.places[JourneyForge.CHAIN])
	var row: float = corner.y + 11.5
	for link: int in 46:
		var x: float = fposmod(
			float(link) / 3.0 + float(way.rolled) / float(JourneyForge.ROLLS), 15.0
		)
		var at: Vector2 = Vector2(corner.x + 1.0 + x, row - 0.95) * CELL
		on.draw_rect(Rect2(PixelSign.snapped_to(at), Vector2(3.4, 2.3)), Color("8c94ac") * tint)
	if way.is_done(JourneyForge.CHAIN):
		return
	var first: int = way.nearest(15.0)
	for which: int in range(first, first + 4):
		var column: float = way.mould_at(which)
		if column < 1.6 or column > 14.4:
			continue
		var at: Vector2 = Vector2(corner.x + column + 0.5, row) * CELL
		var full: bool = way.cast.has(which)
		if full:
			LampGlow.draw(on, at, 26.0, Color(FIRE, 0.5))
		var piece: int = JourneyForgeArt.CAST_FORM if full else JourneyForgeArt.FORM
		if JourneyForge.is_cracked(which):
			piece = JourneyForgeArt.CRACKED
		on.picture(piece, PixelSign.snapped_to(at), tint)
	if way.second == null:
		var hole: Vector2 = Vector2(corner.x + 6.5, corner.y + 10.0) * CELL
		PixelSign.arrow(on, hole + Vector2(0.0, 7.0), PixelSign.Way.DOWN, 6, LINE, PixelSign.SMALL)
