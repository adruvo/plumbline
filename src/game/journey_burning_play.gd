class_name JourneyBurningPlay
extends RefCounted
## What moves in the second halves of the places of the Burning mine: slag, ladle, bellows, the
## flood, the anvil, the trough and the plug. Static functions that draw on JourneyThings.

const CELL: float = 16.0
const FIRE: Color = JourneyForgePlay.FIRE
const LINE: Color = JourneyForgePlay.LINE
const DANGER: Color = Color(1.0, 0.36, 0.26)
const GOOD: Color = Color(0.62, 1.0, 0.6)
const COLD: Color = Color(0.62, 0.66, 0.78)
## Colors of iron as it cools, the hottest last.
const HEAT: PackedColorArray = [
	Color("3c3440"),
	Color("6c2430"),
	Color("b8341c"),
	Color("f07818"),
	Color("ffc440"),
	Color("fff8d0")
]


static func draw(on: JourneyThings, second: JourneySecond, tint: Color) -> void:
	var way: JourneyForge = on.place.sim.journey as JourneyForge
	match second.kind():
		JourneySecond.Kind.SLAG:
			_draw_slag(on, second as SecondSlag, way, tint)
		JourneySecond.Kind.LADLE:
			_draw_ladle(on, second as SecondLadle, way)
		JourneySecond.Kind.BELLOWS:
			_draw_bellows(on, second as SecondBellows, way, tint)
		JourneySecond.Kind.EBB:
			_draw_ebb(on, second as SecondEbb, way)
		JourneySecond.Kind.ANVIL:
			_draw_anvil(on, second as SecondAnvil, way, tint)
		JourneySecond.Kind.QUENCH:
			_draw_quench(on, second as SecondQuench, way, tint)
		JourneySecond.Kind.LIFT:
			_draw_lift(on, second as SecondLift, way, tint)
		JourneySecond.Kind.PLUG:
			_draw_plug(on, second as SecondPlug, way)


static func heat_color(heat: float) -> Color:
	var at: float = clampf(heat, 0.0, 1.0) * float(HEAT.size() - 1)
	var low: int = mini(int(at), HEAT.size() - 2)
	return HEAT[low].lerp(HEAT[low + 1], at - float(low))


static func _draw_slag(
	on: JourneyThings, second: SecondSlag, way: JourneyForge, tint: Color
) -> void:
	var spout: Vector2 = JourneyForgePlay.spot(way.marked(second.number, "s")[0])
	var plate: Vector2 = spout + Vector2(0.0, 58.0)
	var share: float = float(second.clock) / float(second.falls())
	# Where each side leads: a glow for the mould, a heap for the slag.
	var mould: Vector2 = plate + Vector2(44.0, 40.0)
	var heap: Vector2 = plate + Vector2(-34.0, 40.0)
	LampGlow.draw(on, mould, 26.0, Color(FIRE, 0.7))
	on.picture(JourneyForgeArt.CAST_FORM, mould, tint)
	for lump: int in 5:
		var off: Vector2 = Vector2(float(lump % 3) * 10.0 - 10.0, -7.0 * float(lump / 3) + 4.0)
		on.picture(JourneyForgeArt.DARK, heap + off, tint)
	on.draw_set_transform(plate, 0.0, Vector2(float(second.tongue), 1.0))
	on.picture(JourneyForgeArt.TONGUE, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)
	var at: Vector2 = spout.lerp(plate - Vector2(0.0, 10.0), minf(share / 0.72, 1.0))
	if share > 0.72:
		var on_it: float = (share - 0.72) / 0.28
		at = plate - Vector2(0.0, 10.0)
		at += Vector2(float(second.tongue) * 38.0, 30.0) * on_it
	if second.bright:
		LampGlow.draw(on, at, 26.0, Color(FIRE, 0.8))
	on.picture(
		JourneyForgeArt.BRIGHT if second.bright else JourneyForgeArt.DARK,
		PixelSign.snapped_to(at),
		Color.WHITE
	)
	# The one after it looks out of the pot already.
	var next: Vector2 = spout + Vector2(0.0, -34.0)
	on.picture(JourneyForgeArt.BRIGHT if second.then else JourneyForgeArt.DARK, next, Color.WHITE)


static func _draw_ladle(on: JourneyThings, second: SecondLadle, way: JourneyForge) -> void:
	for drop: Vector2i in second.drops:
		var top: Vector2 = Vector2(way.places[second.number] + Vector2i(drop.x, 1)) * CELL
		var at: Vector2 = top + Vector2(8.0, 4.0 + float(drop.y) / float(SecondLadle.FALL) * CELL)
		at = PixelSign.snapped_to(at)
		LampGlow.draw(on, at, 24.0, Color(FIRE, 0.7))
		on.draw_rect(Rect2(at + Vector2(-1.7, -14.0), Vector2(3.4, 12.0)), Color(FIRE, 0.5))
		on.picture(JourneyForgeArt.BRIGHT, at, Color.WHITE)
	var he: Vector2 = on.place.view.miner_position() * CELL + Vector2(0.0, -15.0)
	if second.held > 0:
		LampGlow.draw(on, he, 12.0 + 8.0 * float(second.held), Color(FIRE, 0.7))
	on.picture(JourneyForgeArt.LADLE, he, Color.WHITE)
	for drop: int in second.held:
		PixelSign.disc(on, he + Vector2(float(drop) * 5.0 - 5.0, -4.0), 2.6, HEAT[4])
	if second.held >= SecondLadle.HOLDS:
		var tip: Vector2 = JourneyForgePlay.spot(second.tip(way))
		LampGlow.draw(on, tip, 30.0, Color(LINE, 0.6))
		PixelSign.arrow(on, tip + Vector2(6.0, 0.0), PixelSign.Way.RIGHT, 8, LINE)


## A column of fire beside the pot: the mark is a frame on it, and it has to stay in there.
static func _draw_bellows(
	on: JourneyThings, second: SecondBellows, way: JourneyForge, tint: Color
) -> void:
	var spout: Vector2 = JourneyForgePlay.spot(way.marked(second.number, "s")[0])
	var foot: Vector2 = spout + Vector2(-58.0, 92.0)
	var long: float = 104.0
	var wide: float = 20.0
	var box: Rect2 = Rect2(foot - Vector2(wide * 0.5, long), Vector2(wide, long))
	on.draw_rect(box.grow(2.3), PixelCanvas.OUTLINE)
	on.draw_rect(box, Color("1c1418"))
	var steps: int = roundi(second.fire * 40.0)
	for step: int in steps:
		var tone: Color = heat_color(0.25 + 0.75 * float(step) / 40.0)
		var row: float = foot.y - float(step + 1) * long / 40.0
		on.draw_rect(Rect2(box.position.x, row, wide, long / 40.0 + 0.2), tone)
	var high: float = foot.y - second.mark() * long
	var half: float = SecondBellows.WIDE * long
	var good: bool = second.is_good()
	LampGlow.draw(on, Vector2(foot.x, high), 36.0, Color(GOOD if good else LINE, 0.4))
	PixelSign.frame(
		on, Rect2(box.position.x - 4.0, high - half, wide + 8.0, half * 2.0), GOOD if good else LINE
	)
	if not good:
		var up: bool = second.fire < second.mark()
		var tip: Vector2 = Vector2(foot.x + 22.0, high)
		tip.y += half if up else -half
		PixelSign.arrow(on, tip, PixelSign.Way.UP if up else PixelSign.Way.DOWN, 6, LINE)
	var blows: bool = on.place.sim.ticks - way.pulled < 14
	var lever: Vector2 = JourneyForgePlay.spot(way.stand(second.number)) + Vector2(-8.0, 22.0)
	on.draw_set_transform(lever, 0.0, Vector2(1.0, 0.7 if blows else 1.0))
	on.picture(JourneyForgeArt.BELLOWS, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)
	LampGlow.draw(
		on, spout - Vector2(0.0, 30.0), 24.0 + 40.0 * second.fire, Color(FIRE, second.fire)
	)


static func _draw_ebb(on: JourneyThings, second: SecondEbb, way: JourneyForge) -> void:
	for lump: Vector2i in second.lumps:
		var at: Vector2 = JourneyForgePlay.spot(way.places[second.number] + lump)
		LampGlow.draw(on, at, 22.0, Color(LINE, 0.6))
		on.picture(JourneyForgeArt.LUMP, at, Color.WHITE)
	var foot: float = float(way.floor_of(second.number)) + 1.0
	var area: Rect2i = way.area(second.number)
	if second.height() > 0.0:
		JourneyForgePlay.pool(on, area, second.surface(way), foot)
	var left: int = SecondEbb.PERIOD - second.clock
	if second.clock < SecondEbb.FLOOD or left > 170:
		return
	# It glows from below before it comes.
	var near: float = 1.0 - float(left) / 170.0
	for x: int in range(area.position.x + 3, area.end.x - 3, 2):
		var at: Vector2 = Vector2(float(x) + 1.0, foot) * CELL
		LampGlow.draw(on, at, 20.0 + 34.0 * near, Color(DANGER, 0.25 + 0.5 * near))


static func _draw_anvil(
	on: JourneyThings, second: SecondAnvil, way: JourneyForge, tint: Color
) -> void:
	var row: float = float(way.floor_of(second.number)) + 1.0
	var middle: float = (float(Journey.SHAFT) + 0.5) * CELL
	on.picture(JourneyForgeArt.ANVIL, Vector2(middle, row * CELL + 2.0), tint)
	for which: int in SecondAnvil.SPOTS.size():
		var at: Vector2 = JourneyForgePlay.spot(second.cell_of(way, which)) + Vector2(0.0, 7.0)
		if which != second.spot:
			on.draw_rect(Rect2(at - Vector2(6.0, 1.1), Vector2(12.0, 2.3)), HEAT[1] * tint)
			continue
		var heat: float = 1.0 - float(second.clock) / float(second.glows_for())
		LampGlow.draw(on, at, 16.0 + 24.0 * heat, Color(FIRE, 0.3 + 0.7 * heat))
		on.draw_rect(
			Rect2(at - Vector2(7.4, 1.7), Vector2(14.8, 3.4)), heat_color(0.3 + heat * 0.7)
		)
		PixelSign.ring(on, at + Vector2(0.0, -26.0), 6.0, heat, LINE)
		PixelSign.arrow(on, at + Vector2(0.0, -8.0), PixelSign.Way.DOWN, 5, LINE)


## The piece on the chain, the one on the wall it has to look like, and the scale beside them.
static func _draw_quench(
	on: JourneyThings, second: SecondQuench, way: JourneyForge, tint: Color
) -> void:
	var corner: Vector2 = Vector2(way.places[second.number]) * CELL
	var water: Vector2 = corner + Vector2(8.5, 9.4) * CELL
	on.picture(JourneyForgeArt.TROUGH, water, tint)
	var hook: Vector2 = corner + Vector2(8.5, 5.6) * CELL
	PixelSign.dashes(on, corner + Vector2(8.5, 1.0) * CELL, hook, Color("8c94ac"))
	if second.clock >= 0:
		LampGlow.draw(on, hook, 14.0 + 28.0 * second.heat(), Color(FIRE, second.heat()))
		on.picture(JourneyForgeArt.INGOT, hook, heat_color(second.heat()))
	var wall: Vector2 = corner + Vector2(11.7, 5.6) * CELL
	PixelSign.frame(on, Rect2(wall - Vector2(16.0, 11.0), Vector2(32.0, 22.0)), LINE)
	on.picture(JourneyForgeArt.INGOT, wall, heat_color(second.want))
	# The same as a scale, for who does not tell the colors apart.
	var from: Vector2 = corner + Vector2(4.6, 7.4) * CELL
	var long: float = 7.8 * CELL
	on.draw_rect(Rect2(from, Vector2(long, 6.0)).grow(1.7), PixelCanvas.OUTLINE)
	for step: int in 26:
		var share: float = float(step) / 25.0
		var at: Vector2 = from + Vector2(float(step) * long / 26.0, 0.0)
		on.draw_rect(Rect2(at, Vector2(long / 26.0 + 0.2, 6.0)), heat_color(1.0 - share))
	var half: float = SecondQuench.WIDE * long
	var mark: float = from.x + (1.0 - second.want) * long
	PixelSign.frame(on, Rect2(mark - half, from.y - 3.0, half * 2.0, 12.0), LINE)
	if second.clock >= 0:
		var tip: Vector2 = Vector2(from.x + (1.0 - second.heat()) * long, from.y - 2.0)
		PixelSign.arrow(on, tip, PixelSign.Way.DOWN, 3, Color.WHITE, PixelSign.SMALL + 1)


## The piece slides out of its mould on a chain towards him. It glows when he must not pull.
static func _draw_lift(
	on: JourneyThings, second: SecondLift, way: JourneyForge, tint: Color
) -> void:
	for piece: int in SecondLift.PIECES:
		var is_key: bool = piece == 0
		var mould: Vector2 = JourneyForgePlay.spot(way.marked(second.number, "mn"[piece])[4])
		var inwards: float = 1.0 if is_key else -1.0
		var share: float = 1.0 if piece < second.out else 0.0
		var now: bool = piece == second.out
		if now:
			share = second.share()
		var at: Vector2 = PixelSign.snapped_to(mould + Vector2(inwards * share * 3.2 * CELL, 0.0))
		var heat: float = 0.0
		if now and second.glows():
			heat = 0.85
		elif now and second.is_warning():
			heat = 0.85 * (1.0 - float(second.left) / float(SecondLift.WARNS))
		var kind: int = JourneyForgeArt.KEY if is_key else JourneyForgeArt.BRIDGE
		if now:
			var hand: Vector2 = JourneyForgePlay.spot(second.stand(way))
			PixelSign.dashes(
				on, at + Vector2(inwards * 18.0, 0.0), Vector2(hand.x, at.y), HEAT[1].lightened(0.5)
			)
			LampGlow.draw(on, at, 24.0 + 30.0 * heat, Color(FIRE, 0.25 + 0.7 * heat))
		on.picture(kind, at, COLD.lerp(heat_color(heat), minf(heat * 2.0, 1.0)) * tint)
		if not now:
			continue
		# On the chain: over the piece the dials would hide it.
		var sign_at: Vector2 = at + Vector2(inwards * 32.0, -13.0)
		if second.glows():
			PixelSign.small(on, PixelSign.Kind.PAUSE, sign_at, DANGER)
		elif second.is_warning():
			PixelSign.ring(on, sign_at, 6.0, float(second.left) / float(SecondLift.WARNS), LINE)
		else:
			var side: PixelSign.Way = PixelSign.Way.RIGHT if is_key else PixelSign.Way.LEFT
			PixelSign.arrow(on, sign_at + Vector2(inwards * 6.0, 0.0), side, 8, LINE)


static func _draw_plug(on: JourneyThings, second: SecondPlug, way: JourneyForge) -> void:
	var area: Rect2i = way.area(second.number)
	var foot: float = float(way.floor_of(second.number)) + 1.0
	var share: float = float(second.climb) / float(SecondPlug.CLIMB)
	var top: float = float(second.plug(way).y) + 0.45
	if second.up == 0:
		top = foot - 0.55 - share * 0.2
	JourneyForgePlay.pool(on, area, top, foot)
	var at: Vector2 = Vector2(
		float(Journey.SHAFT) + 0.5 + second.at, float(second.plug(way).y) + 0.5
	)
	LampGlow.draw(on, at * CELL + Vector2(0.0, 6.0), 48.0, Color(FIRE, 0.5))
	on.picture(JourneyForgeArt.PLUG, PixelSign.snapped_to(at * CELL), Color.WHITE)
	if not second.rides(on.place.sim, way):
		PixelSign.arrow(on, at * CELL - Vector2(0.0, 12.0), PixelSign.Way.DOWN, 10, LINE)
	var x: float = (float(Journey.SHAFT) + 0.5 + second.spout) * CELL
	var roof: float = float(area.position.y + 1) * CELL
	if second.runs():
		var half: float = 11.0
		for step: int in ceili(top - float(area.position.y) - 1.0):
			var box: Rect2 = Rect2(x - half, roof + float(step) * CELL, half * 2.0, CELL)
			var part: Rect2 = Rect2(0.0, 0.0, LavaArt.SIDE, LavaArt.SIDE)
			on.draw_texture_rect_region(LavaArt.frame(on.clock() * 3.0, step), box, part)
			LampGlow.draw(on, box.get_center(), 30.0, Color(FIRE, 0.35))
	elif second.is_warning():
		var left: float = float(SecondPlug.EVERY - second.clock) / float(SecondPlug.WARNS)
		LampGlow.draw(on, Vector2(x, roof), 40.0, Color(DANGER, 1.0 - left * 0.5))
		PixelSign.dashes(on, Vector2(x, roof), Vector2(x, top * CELL - 8.0), DANGER)
		PixelSign.ring(on, Vector2(x, roof + 10.0), 8.0, left, DANGER)
