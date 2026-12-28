class_name JourneyThings
extends Node2D
## What moves in the places of a journey: cracked walls, gongs, the hands of the clock and its
## pendulum, scales, the great beam and the halves of the heart on it. Drawn in front of the rock
## and behind the miner, see JourneyView.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const BRASS: Color = Color(1.0, 0.8, 0.4)
const COLD: Color = Color(0.6, 0.8, 1.0)
## Seconds a gong glows, and those the beam of the scales takes to follow.
const RINGS: float = 1.6
const FOLLOWS: float = 3.0
## How far the small beam leans, and rows the rubble falls through before it lands.
const TIPS: float = 0.2
const FALLS: float = 7.0
const HAND_ROOT: Vector2 = Vector2(12, 146)

var place: JourneyView

var _clock: float = 0.0
## Glow of the gongs by (pair, side), and the angle of the hands.
var _glow: Dictionary[Vector2i, float] = {}
var _hand: float = 0.0
## How far the wheels have turned, by cell.
var _turns: Dictionary[Vector2i, float] = {}
var _lean: float = 0.0
var _jolt: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func reset() -> void:
	_glow.clear()
	_lean = 0.0
	_hand = 0.0


func is_moving() -> bool:
	var scales: JourneyScales = place.sim.journey as JourneyScales
	return scales != null and scales.rides


func ring(pair: int, side: int) -> void:
	_glow[Vector2i(pair, side)] = 1.0


func glow_of(pair: int, side: int) -> float:
	return _glow.get(Vector2i(pair, side), 0.0)


func clock() -> float:
	return _clock


## A wheel turns on under his hands.
func spin(cell: Vector2i, angle: float) -> void:
	_turns[cell] = turn_of(cell) + angle


func turn_of(cell: Vector2i) -> float:
	return _turns.get(cell, 0.0)


## The beam jumps when something falls onto it.
func jolt() -> void:
	_jolt = 1.0


func advance(delta: float) -> void:
	_clock += delta
	for key: Vector2i in _glow:
		_glow[key] = maxf(_glow[key] - delta / RINGS, 0.0)
	_jolt = move_toward(_jolt, 0.0, delta * 3.0)
	var swing: JourneySwing = place.sim.journey as JourneySwing
	if swing != null:
		var struck: int = swing.pair * JourneySwing.STROKES + swing.strokes
		_hand = lerpf(_hand, float(struck) * TAU / 12.0, minf(delta * 5.0, 1.0))
	queue_redraw()


func _draw() -> void:
	if place == null or place.sim == null or not JourneyArt.is_ready():
		return
	var way: Journey = place.sim.journey
	for number: int in way.count():
		if not place.is_near(number) or place.shown[number] <= 0.0:
			continue
		if way is JourneySwing:
			_draw_swing(way as JourneySwing, number)
		elif way is JourneyScales:
			_draw_scales(way as JourneyScales, number)
		elif way is JourneyLocks:
			JourneyLocksPlay.draw(self, way as JourneyLocks, number)
		elif way is JourneyPoles:
			JourneyPolesPlay.draw(self, way as JourneyPoles, number)
		elif way is JourneyForge:
			JourneyForgePlay.draw(self, way as JourneyForge, number)
		elif way is JourneyEar:
			JourneyEarPlay.draw(self, way as JourneyEar, number)
		if way.second != null and way.second.number == number:
			JourneySecondPlay.draw(self, way.second, place.light_of(number))
	if way is JourneyScales:
		_draw_halves(way as JourneyScales)


func picture(piece: int, spot: Vector2, tint: Color, from_foot: bool = false) -> void:
	var texture: ImageTexture = JourneyArt.picture(piece)
	var size: Vector2 = texture.get_size() * ART
	var corner: Vector2 = spot - Vector2(size.x * 0.5, size.y * (1.0 if from_foot else 0.5))
	draw_texture_rect(texture, Rect2(corner, size), false, tint)


func middle(cell: Vector2) -> Vector2:
	return (cell + Vector2(0.5, 0.5)) * CELL


func draw_door(number: int, piece: int, tint: Color) -> void:
	var area: Rect2i = place.sim.journey.area(number)
	var row: int = area.end.y - 1
	if not place.sim.world.is_solid(Journey.SHAFT, row):
		return
	var spot: Vector2 = middle(Vector2(Journey.SHAFT, row))
	var wide: bool = place.sim.journey.is_hall(number)
	var size: Vector2 = Vector2(CELL * (3.0 if wide else 1.0), CELL)
	draw_texture_rect(JourneyArt.picture(piece), Rect2(spot - size * 0.5, size), false, tint)


func _draw_swing(way: JourneySwing, number: int) -> void:
	var tint: Color = place.light_of(number)
	var area: Rect2i = way.area(number)
	if not way.is_hall(number):
		for key: int in way.cracks:
			if way.cracks.has(key - MineWorld.WIDTH):
				continue
			var cell: Vector2i = MineWorld.cell_of(key)
			if area.has_point(cell):
				var stage: int = clampi(JourneySwing.HITS - way.cracks[key], 0, 2)
				var spot: Vector2 = middle(Vector2(cell) + Vector2(0.0, 1.0))
				picture(JourneySwingArt.WALL_1 + stage, spot, tint)
				if number == JourneyBells.PLACE:
					_draw_plate(way, cell.y - area.position.y, spot, tint)
		if number == JourneyBells.PLACE:
			_draw_bells(way, tint)
		elif number == JourneyBob.PLACE:
			_draw_bob(way, area, tint)
		return
	draw_door(number, JourneySwingArt.HATCH, tint)
	_draw_hands(area, tint)
	for pair: int in JourneySwing.PAIRS:
		for side: int in [-1, 1]:
			_draw_gong(way, area, pair, side, tint)
	_draw_ball(way, area, tint)


## Iron over a wall, pulled up while the gong over it sounds.
func _draw_plate(way: JourneySwing, row: int, spot: Vector2, tint: Color) -> void:
	var left: float = float(way.bells.open[JourneyBells.half_of(row)])
	var up: float = smoothstep(0.0, 60.0, left)
	if up >= 1.0:
		return
	var texture: ImageTexture = JourneyArt.picture(JourneySwingArt.PLATE)
	var size: Vector2 = texture.get_size() * Vector2(ART, ART * (1.0 - up))
	var part: Rect2 = Rect2(Vector2.ZERO, texture.get_size() * Vector2(1.0, 1.0 - up))
	var corner: Vector2 = spot - Vector2(size.x * 0.5, CELL * 1.5)
	draw_texture_rect_region(texture, Rect2(corner, size), part, tint)


func _draw_bells(way: JourneySwing, tint: Color) -> void:
	for cell: Vector2i in way.marked(JourneyBells.PLACE, "g"):
		var row: int = cell.y - way.places[JourneyBells.PLACE].y
		if not JourneyBells.GONGS.has(row):
			continue
		var spot: Vector2 = middle(Vector2(cell) + Vector2(0.0, 0.5))
		var left: float = float(way.bells.open[JourneyBells.half_of(row)])
		var share: float = left / float(JourneyBells.SOUNDS)
		LampGlow.draw(self, spot, 30.0 + 26.0 * share, Color(BRASS, 0.4))
		if left > 0.0:
			# How long it still sounds.
			PixelSign.ring(self, spot, 17.0, share, BRASS)
		picture(JourneySwingArt.GONG, spot, tint)


func _draw_bob(way: JourneySwing, area: Rect2i, tint: Color) -> void:
	var hook: Vector2 = Vector2(float(Journey.SHAFT) + 0.5, float(area.position.y)) * CELL
	var spot: Vector2 = hook + Vector2(way.bob.at, way.bob.row + 0.5) * CELL
	draw_line(hook, spot, PixelCanvas.OUTLINE, 4.6)
	draw_dashed_line(hook, spot, Color(HeartLandmarkArt.IRON[4] * tint, 1.0), 2.6, 5.0)
	picture(JourneySwingArt.BOB, spot, tint)


func _draw_hands(area: Rect2i, tint: Color) -> void:
	var hub: Vector2 = Vector2(area.position) * CELL + JourneySwingArt.FACE * ART
	var texture: ImageTexture = JourneyArt.picture(JourneySwingArt.HAND)
	for hand: Vector2 in [Vector2(_hand / 12.0 + 0.4, 0.66), Vector2(_hand, 1.0)]:
		draw_set_transform(hub, hand.x, Vector2(ART, ART) * Vector2(1.0, hand.y))
		draw_texture(texture, -HAND_ROOT, tint)
	draw_set_transform(Vector2.ZERO)
	draw_circle(hub, 6.0, PixelCanvas.OUTLINE)
	draw_circle(hub, 4.6, Color(HeartLandmarkArt.BRASS[3] * tint, 1.0))


func _draw_gong(way: JourneySwing, area: Rect2i, pair: int, side: int, tint: Color) -> void:
	var row: int = JourneySwing.GONG_ROWS[pair]
	var off: int = 0
	while off < area.size.x / 2 and way.gong_at(area.position + Vector2i(off, row)) != pair:
		off += 1
	var x: float = float(off if side < 0 else area.size.x - 1 - off)
	var spot: Vector2 = middle(Vector2(area.position) + Vector2(x, float(row) + 0.5))
	var glow: float = _glow.get(Vector2i(pair, side), 0.0)
	var next: bool = pair == way.pair and side != way.side
	if next and not way.is_done(way.count() - 1):
		LampGlow.draw(self, spot, 34.0, Color(BRASS, 0.42))
	if glow > 0.0:
		LampGlow.draw(self, spot, 60.0, Color(BRASS, 0.7 * glow))
		for circle: int in 2:
			var wide: float = 15.0 + (1.0 - glow) * (34.0 + 18.0 * float(circle))
			PixelSign.wave(self, spot, wide, Color(BRASS, glow * 0.6))
	var past: bool = pair < way.pair
	picture(JourneySwingArt.GONG, spot, tint.darkened(0.45) if past else tint)


func _draw_ball(way: JourneySwing, area: Rect2i, tint: Color) -> void:
	var spot: Vector2 = way.ball_at() * CELL
	var hook: Vector2 = Vector2(float(Journey.SHAFT) + 0.5, float(area.position.y)) * CELL
	var texture: ImageTexture = JourneyArt.picture(JourneySwingArt.BALL)
	var angle: float = hook.angle_to_point(spot) - PI * 0.5
	draw_line(hook, spot, PixelCanvas.OUTLINE, 4.0)
	draw_line(hook, spot, Color(HeartLandmarkArt.IRON[3] * tint, 1.0), 2.0)
	if way.ball < 0:
		# A bolt in the wall holds it until the clock has struck.
		LampGlow.draw(self, spot, 40.0, Color(COLD, 0.2))
	draw_set_transform(spot, angle, Vector2(ART, ART))
	draw_texture(texture, Vector2(-48.0, -40.0), tint)
	draw_set_transform(Vector2.ZERO)


## A stone and the points on it, as many as it weighs.
func draw_stone(spot: Vector2, weight: int, tint: Color, glows: bool) -> void:
	if glows:
		LampGlow.draw(self, spot, 20.0, Color(BRASS, 0.5))
	picture(JourneyScalesArt.STONE, spot, tint)
	for point: int in weight:
		var row: int = point / 3
		var many: int = mini(weight - row * 3, 3)
		var off: Vector2 = Vector2(
			(float(point % 3) - float(many - 1) * 0.5) * 4.0,
			(float(row) - float((weight - 1) / 3) * 0.5) * 4.0
		)
		draw_circle(spot + off, 1.7, PixelCanvas.OUTLINE)
		draw_circle(spot + off, 1.0, Color(HeartLandmarkArt.BRASS[4] * tint, 1.0))


func _draw_stones(way: JourneyScales, tint: Color) -> void:
	var stones: JourneyStones = way.stones
	var corner: Vector2i = way.places[JourneyStones.PLACE]
	var guided: bool = OutfitRules.has(place.sim, OutfitTable.GUIDE)
	for spot: int in JourneyStones.SPOTS.size():
		if stones.lies[spot] > 0:
			var at: Vector2 = middle(Vector2(corner + JourneyStones.SPOTS[spot]))
			var glows: bool = guided and stones.answer().has(spot)
			draw_stone(at + Vector2(0.0, 1.0), stones.weights[spot], tint, glows)
	if stones.held >= 0:
		var hand: Vector2 = place.view.miner_position() * CELL + Vector2(0.0, 15.0)
		draw_stone(hand, stones.weights[stones.held], tint, false)


## Two rows of what he has laid into a pan.
func _draw_laid(stones: JourneyStones, pan: Vector2, tint: Color) -> void:
	for at: int in stones.laid.size():
		var off: Vector2 = Vector2(float(at % 3) - 1.0, -float(at / 3)) * Vector2(14.0, 13.0)
		draw_stone(pan + off - Vector2(0.0, 6.0), stones.weights[stones.laid[at]], tint, false)


func _draw_scales(way: JourneyScales, number: int) -> void:
	var tint: Color = place.light_of(number)
	var area: Rect2i = way.area(number)
	if way.is_hall(number):
		if not way.rides:
			var row: float = float(area.end.y) - 1.6
			_draw_great_beam(way, row, 0.0, tint)
		return
	draw_door(number, JourneyScalesArt.HATCH, tint)
	var apart: int = way.gap(place.sim, number)
	var wanted: float = clampf(float(apart) / float(JourneyScales.STONES), -1.0, 1.0)
	if number == way.place_at(place.sim.cell):
		_lean = lerpf(_lean, wanted, 1.0 / (1.0 + FOLLOWS * 8.0))
		wanted = _lean
	var foot: Vector2 = Vector2(float(Journey.SHAFT) + 0.5, float(area.end.y) - 1.0) * CELL
	picture(JourneyScalesArt.COLUMN, foot, tint, true)
	var pin: Vector2 = foot - Vector2(0.0, 78.0)
	# Positive is heavier on the left: that end goes down.
	draw_set_transform(pin, -wanted * TIPS)
	picture(JourneyScalesArt.BEAM, Vector2.ZERO, tint)
	draw_set_transform(Vector2.ZERO)
	for side: float in [-1.0, 1.0]:
		var end: Vector2 = pin + Vector2(side * 94.0, 0.0).rotated(-wanted * TIPS)
		var pan: Vector2 = Vector2(end.x, float(area.end.y) * CELL - CELL - 9.0 + end.y - pin.y)
		pan.x = middle(Vector2(Journey.SHAFT + int(side) * 6, 0)).x
		for edge: float in [-1.0, 1.0]:
			var line: Color = Color(HeartLandmarkArt.IRON[3] * tint, 1.0)
			draw_line(end, pan + Vector2(edge * 22.0, 4.0), PixelCanvas.OUTLINE, 2.4)
			draw_line(end, pan + Vector2(edge * 22.0, 4.0), line, 1.2)
		var weight: int = way.pans[number].x if side < 0.0 else way.pans[number].y
		if number == JourneyStones.PLACE and int(side) == way.stone_side(place.sim):
			if way.second == null and not way.is_done(number):
				_draw_laid(way.stones, pan, tint)
		elif weight > 0:
			var many: float = clampf(0.55 + float(weight) / 40.0, 0.55, 1.0)
			var heap: ImageTexture = JourneyArt.picture(JourneyScalesArt.STONES)
			var size: Vector2 = heap.get_size() * ART * many
			var corner: Vector2 = pan + Vector2(-size.x * 0.5, 5.0 - size.y)
			draw_texture_rect(heap, Rect2(corner, size), false, tint)
		picture(JourneyScalesArt.PAN, pan + Vector2(0.0, 9.0), tint)
	if number == JourneyStones.PLACE and not way.is_done(number) and way.second == null:
		_draw_stones(way, tint)


## Both halves lie in their pans at its ends. row: where his feet are.
func _draw_great_beam(way: JourneyScales, row: float, tilt: float, tint: Color) -> void:
	var pin: Vector2 = Vector2((float(Journey.SHAFT) + 0.5) * CELL, row * CELL)
	var angle: float = tilt * JourneyView.LEAN + _jolt * 0.012 * sin(_clock * 40.0)
	draw_set_transform(pin, angle)
	picture(JourneyScalesArt.GREAT_BEAM, Vector2(0.0, 5.0), tint)
	for side: int in [-1, 1]:
		var spot: Vector2 = Vector2(float(side) * CELL * 8.0, 0.0)
		if (way.halves.x if side < 0 else way.halves.y) > 0:
			HeartPlay.draw_half(self, spot - Vector2(0.0, 5.0), side < 0)
		picture(JourneyScalesArt.GREAT_PAN, spot + Vector2(0.0, 6.0), tint)
	for piece: Vector3 in way.rubble:
		var high: float = minf(piece.z / float(JourneyScales.RUBBLE_WARN), 0.0) * FALLS * CELL
		var size: Vector2 = Vector2(40, 30) * ART * (0.7 + 0.5 * piece.y)
		var spot: Vector2 = Vector2(piece.x * CELL, high)
		if high < 0.0:
			# The place it is going to hit.
			LampGlow.draw(self, Vector2(spot.x, 0.0), 22.0, Color(1.0, 0.5, 0.3, 0.5))
		var texture: ImageTexture = JourneyArt.picture(JourneyScalesArt.RUBBLE)
		draw_texture_rect(
			texture, Rect2(spot - Vector2(size.x * 0.5, size.y), size), false, Color.WHITE
		)
	draw_set_transform(Vector2.ZERO)


func _draw_halves(way: JourneyScales) -> void:
	var sim: MineSim = place.sim
	if way.rides:
		var miner: Vector2 = place.view.miner_position() - place.offset()
		var pin: Vector2 = Vector2((float(Journey.SHAFT) + 0.5) * CELL, (miner.y + 0.5) * CELL)
		for side: float in [-1.0, 1.0]:
			var end: Vector2 = pin + Vector2(side * CELL * 8.6, 0.0)
			draw_line(end, end - Vector2(0.0, CELL * 16.0), PixelCanvas.OUTLINE, 3.6)
			draw_line(end, end - Vector2(0.0, CELL * 16.0), HeartLandmarkArt.IRON[3], 1.8)
		_draw_great_beam(way, miner.y + 0.5, way.tilt, Color.WHITE)
		return
	var middle: Vector2i = sim.heart_home
	for dx: int in range(-4, 5):
		for dy: int in range(-3, 1):
			var cell: Vector2i = middle + Vector2i(dx, dy)
			var key: int = MineWorld.index(cell.x, cell.y)
			if sim.items.get(key, -1) == RoomTable.Item.HALF:
				HeartPlay.draw_half(self, middle(Vector2(cell)), dx < 0)
	if sim.haul.item == RoomTable.Item.HALF:
		var spot: Vector2 = place.view.miner_position() * CELL + Vector2(0.0, 13.0)
		HeartPlay.draw_half(self, spot, way.halves.x == 0)
