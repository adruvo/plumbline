class_name JourneyFourthPlay
extends RefCounted
## What moves in the last thing the first two places of a mine ask for: the toad, the beam with
## hooks, shells and bubbles, the ring of light, volleys and towers. Static functions that draw on
## JourneyThings.

const CELL: float = 16.0
const LINE: Color = JourneySecondPlay.LINE
const DANGER: Color = JourneySecondPlay.DANGER
const AIR: Color = JourneySecondPlay.AIR


static func draw(on: JourneyThings, second: JourneySecond, tint: Color) -> void:
	var way: Journey = on.place.sim.journey
	match second.kind():
		JourneySecond.Kind.TOAD:
			_draw_toad(on, second as SecondToad, way, tint)
		JourneySecond.Kind.LEVER:
			_draw_lever(on, second as SecondLever, way, tint)
		JourneySecond.Kind.PEARLS:
			_draw_pearls(on, second as SecondPearls, way, tint)
		JourneySecond.Kind.MARK:
			_draw_mark(on, second as SecondMark, way as JourneyLocks)
		JourneySecond.Kind.CRATES:
			_draw_crate(on, second as SecondCrates, way as JourneyLocks, tint)
		JourneySecond.Kind.VOLLEY:
			_draw_volley(on, second as SecondVolley, way)
		JourneySecond.Kind.TOWERS:
			_draw_towers(on, second as SecondTowers, way, tint)


static func _miner(on: JourneyThings) -> Vector2:
	return on.place.view.miner_position() * CELL


## It turns to where it is going to leap, and leaps in the last ticks before it lands.
static func _draw_toad(on: JourneyThings, second: SecondToad, way: Journey, tint: Color) -> void:
	var from: Vector2 = on.middle(Vector2(second.at_cell(way, second.side))) + Vector2(0, 4)
	var to: Vector2 = on.middle(Vector2(second.at_cell(way, second.wants))) + Vector2(0, 4)
	var left: int = second.leaps_after() - second.clock
	var flies: float = clampf(1.0 - float(left) / 22.0, 0.0, 1.0)
	var spot: Vector2 = from.lerp(to, flies)
	spot.y -= sin(flies * PI) * (46.0 if second.wants != second.side else 16.0)
	var looks: float = float(second.wants) if second.is_crouching() else float(-second.side)
	var low: float = 0.8 if second.is_crouching() and flies <= 0.0 else 1.0
	if second.is_crouching():
		var free: Vector2 = on.middle(Vector2(second.at_cell(way, -second.wants)))
		LampGlow.draw(on, to, 30.0, Color(DANGER, 0.5))
		LampGlow.draw(on, free, 30.0, Color(LINE, 0.45))
		var share: float = float(left) / float(SecondToad.CROUCHES)
		JourneySecondPlay.ring(on, to - Vector2(0, 4), 15.0, share, DANGER)
	on.draw_set_transform(spot + Vector2(0, (1.0 - low) * 10.0), 0.0, Vector2(looks, low))
	JourneySecondPlay.thing(on, JourneySecondArt.Piece.TOAD, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)


static func _weight(on: JourneyThings, spot: Vector2, much: int, tint: Color) -> void:
	on.draw_set_transform(spot, 0.0, Vector2.ONE * (0.7 + 0.12 * float(much)))
	JourneySecondPlay.thing(on, JourneySecondArt.Piece.WEIGHT, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)
	for dot: int in much:
		var off: float = (float(dot) - float(much - 1) * 0.5) * 3.0
		on.draw_rect(Rect2(spot + Vector2(off - 0.9, 2.0), Vector2(1.8, 1.8)), PixelCanvas.OUTLINE)


static func _draw_lever(on: JourneyThings, second: SecondLever, way: Journey, tint: Color) -> void:
	var pin: Vector2 = on.middle(Vector2(way.places[second.number] + Vector2i(8, 3)))
	var lean: float = clampf(float(second.apart()) * 0.035, -0.2, 0.2)
	var reach: float = CELL * float(SecondLever.FIRST + SecondLever.HOOKS)
	var arm: Vector2 = Vector2(reach, 0.0).rotated(-lean)
	on.draw_line(pin - arm, pin + arm, PixelCanvas.OUTLINE, 6.4)
	on.draw_line(pin - arm, pin + arm, HeartLandmarkArt.BRASS[3] * tint, 3.8)
	on.draw_circle(pin, 5.0, PixelCanvas.OUTLINE)
	on.draw_circle(pin, 3.6, HeartLandmarkArt.BRASS[4])
	var weighs: Vector2i = second.load_now()
	for hook: int in SecondLever.HOOKS:
		for side: int in [-1, 1]:
			var cell: Vector2 = on.middle(
				Vector2(SecondLever.hook_at(way, second.number, side, hook))
			)
			var top: Vector2 = Vector2(cell.x, pin.y - (cell.x - pin.x) * tan(lean))
			on.draw_line(top, top + Vector2(0, 7), HeartLandmarkArt.IRON[4], 1.6)
			on.draw_circle(top, 2.0, PixelCanvas.OUTLINE)
			var hangs: int = second.hung[hook] if side > 0 else 0
			if side < 0 and weighs.y == hook + 1:
				hangs = weighs.x
			if hangs > 0:
				_weight(on, top + Vector2(0, 14), hangs, tint)
			elif side > 0 and second.held > 0:
				LampGlow.draw(on, cell, 13.0, Color(LINE, 0.5))
	for rack: int in SecondLever.RACKS.size():
		var spot: Vector2 = on.middle(Vector2(way.places[second.number] + SecondLever.RACKS[rack]))
		if second.held == 0:
			LampGlow.draw(on, spot, 18.0, Color(LINE, 0.4))
		_weight(on, spot, rack + 1, tint)
	if second.held > 0:
		_weight(on, _miner(on) + Vector2(0, 14), second.held, Color.WHITE)


static func _draw_pearls(
	on: JourneyThings, second: SecondPearls, way: Journey, tint: Color
) -> void:
	var corner: Vector2 = Vector2(way.places[second.number])
	var line: float = JourneyLocksPlay.water_line(way as JourneyLocks, 0)
	for puff: int in 9:
		var x: float = (corner.x + 4.0 + fposmod(float(puff) * 1.37 + on.clock() * 0.2, 9.0)) * CELL
		var high: float = 5.0 + 3.0 * sin(on.clock() * 0.8 + float(puff) * 2.0)
		on.draw_circle(Vector2(x, line - high), 7.0, Color(0.72, 0.82, 0.3, 0.16))
	var shell: Vector2 = on.middle(corner + Vector2(second.shell))
	LampGlow.draw(on, shell, 30.0, Color(1.0, 0.86, 0.9, 0.6))
	JourneySecondPlay.thing(on, JourneySecondArt.Piece.SHELL, shell, tint.lightened(0.3))
	for bubble: Vector2 in second.bubbles:
		var spot: Vector2 = on.middle(corner + bubble)
		spot.x += sin(on.clock() * 3.0 + bubble.x) * 2.0
		PixelSign.disc(on, spot, 6.4, Color(AIR, 0.4))
		PixelSign.ring(on, spot, 6.4, 1.0, AIR)
	var left: float = float(second.breath) / float(SecondPearls.BREATH)
	var tone: Color = AIR.lerp(DANGER, clampf(1.4 - left * 2.4, 0.0, 1.0))
	JourneySecondPlay.ring(on, _miner(on), 13.0, left, tone)


static func _draw_mark(on: JourneyThings, second: SecondMark, way: JourneyLocks) -> void:
	var left: float = float(way.places[second.number].x + 2) * CELL
	var line: float = JourneyLocksPlay.water_line(way, 1)
	var spot: float = line - second.off(way) * CELL
	var good: bool = absf(second.off(way)) <= SecondMark.NEAR
	var tone: Color = LINE if good else DANGER
	var high: float = SecondMark.NEAR * CELL
	var box: Rect2 = Rect2(Vector2(left, spot - high), Vector2(CELL * 5.0, high * 2.0))
	on.draw_rect(box, Color(tone, 0.16 if good else 0.1))
	PixelSign.frame(on, box, tone)
	var share: float = float(second.held) / float(SecondMark.HOLDS)
	JourneySecondPlay.ring(on, box.get_center(), 9.0, share, tone)
	if absf(second.off(way)) <= 0.2:
		return
	# Which way the water has to go.
	var way_up: float = -signf(second.off(way))
	var tip: Vector2 = Vector2(left + CELL * 5.0 + 8.0, spot)
	var goes: PixelSign.Way = PixelSign.Way.DOWN if way_up > 0.0 else PixelSign.Way.UP
	PixelSign.arrow(on, tip, goes, 10, tone)


static func _draw_crate(
	on: JourneyThings, second: SecondCrates, way: JourneyLocks, tint: Color
) -> void:
	var corner: Vector2 = Vector2(way.places[second.number])
	for hole: int in SecondCrates.HOLES.size():
		var spot: Vector2 = on.middle(corner + Vector2(SecondCrates.HOLES[hole]))
		var frame: Rect2 = Rect2(spot - Vector2(11, 10), Vector2(22, 20))
		on.draw_rect(frame, PixelCanvas.OUTLINE)
		var wanted: bool = hole == second.hole
		if wanted:
			LampGlow.draw(on, spot, 34.0, Color(LINE, 0.8 if second.is_right(way) else 0.4))
		PixelSign.frame(on, frame, LINE if wanted else HeartLandmarkArt.IRON[3])
	var line: float = JourneyLocksPlay.water_line(way, 3)
	var bob: float = sin(on.clock() * 2.0) * 1.2
	var crate: Vector2 = Vector2((corner.x + second.at + 0.5) * CELL, line - 2.0 + bob)
	JourneySecondPlay.thing(on, JourneySecondArt.Piece.CRATE, crate, tint)


static func _draw_volley(on: JourneyThings, second: SecondVolley, way: Journey) -> void:
	var share: float = float(second.clock) / float(second.every())
	var miner: Vector2 = _miner(on)
	var area: Rect2i = way.area(second.number)
	var fits: bool = (way as JourneyPoles).pole == second.pole
	for side: float in [-1.0, 1.0]:
		var wall: float = float(area.position.x + 3 if side < 0.0 else area.end.x - 3) * CELL
		for shard: int in 3:
			var from: Vector2 = Vector2(wall, miner.y + float(shard - 1) * 9.0)
			var flown: float = ease(clampf(share * 1.15 - 0.15, 0.0, 1.0), 2.4)
			var spot: Vector2 = from.lerp(miner + Vector2(0, float(shard - 1) * 7.0), flown)
			var piece: int = JourneySecondArt.Piece.BALL_RED
			if second.pole > 0:
				piece = JourneySecondArt.Piece.BALL_BLUE
			on.draw_set_transform(spot, 0.0, Vector2.ONE * 0.52)
			JourneySecondPlay.thing(on, piece, Vector2.ZERO, Color.WHITE)
			on.draw_set_transform(Vector2.ZERO)
	JourneySecondPlay.ring(on, miner, 15.0, 1.0 - share, LINE if fits else DANGER)
	var next: int = JourneySecondArt.Piece.BALL_RED
	if second.after_it > 0:
		next = JourneySecondArt.Piece.BALL_BLUE
	on.draw_set_transform(miner + Vector2(0.0, 26.0), 0.0, Vector2.ONE * 0.42)
	JourneySecondPlay.thing(on, next, Vector2.ZERO, Color(1.0, 1.0, 1.0, 0.7))
	on.draw_set_transform(Vector2.ZERO)


static func _slab(on: JourneyThings, pole: int, spot: Vector2, tint: Color) -> void:
	var piece: int = JourneySecondArt.Piece.PLATE_BLUE
	if pole < 0:
		piece = JourneySecondArt.Piece.PLATE_RED
	JourneySecondPlay.thing(on, piece, spot, tint)


static func _draw_towers(
	on: JourneyThings, second: SecondTowers, way: Journey, tint: Color
) -> void:
	var corner: Vector2 = Vector2(way.places[second.number])
	var floor_line: float = (corner.y + 15.8) * CELL
	for tower: int in SecondTowers.TOWERS.size():
		var x: float = (corner.x + float(SecondTowers.TOWERS[tower]) + 0.5) * CELL
		var many: int = second.towers[tower].size()
		var thick: float = minf(8.0, 40.0 / float(many))
		for at: int in many:
			_slab(on, second.towers[tower][at], Vector2(x, floor_line - thick * float(at)), tint)
		if second.held != 0:
			var fits: bool = second.top(tower) != second.held
			var spot: Vector2 = Vector2(x, floor_line - thick * float(many))
			LampGlow.draw(on, spot, 24.0, Color(LINE if fits else DANGER, 0.45))
	for pile: int in SecondTowers.PILES.size():
		var spot: Vector2 = Vector2(
			(corner.x + float(SecondTowers.PILES[pile]) + 0.5) * CELL, floor_line
		)
		if second.held == 0:
			LampGlow.draw(on, spot, 22.0, Color(LINE, 0.4))
		on.draw_set_transform(spot, 0.0, Vector2.ONE * 0.8)
		_slab(on, second.ready_ones[pile], Vector2.ZERO, tint)
		on.draw_set_transform(Vector2.ZERO)
	if second.held != 0:
		_slab(on, second.held, _miner(on) + Vector2(0.0, 14.0), Color.WHITE)
