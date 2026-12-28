class_name HeartPlay
extends RefCounted
## What is seen of the rule of a heart while it hangs on the cable: how far it swings, that it wants
## up, what it sticks to, the lava behind it and when it beats next. Drawn by LivingView; changes
## no rule. Static functions on the node that draws.

const CELL: float = 16.0
const LAVA: PackedColorArray = [Color("fff3b0"), Color("ffb03c")]
const DEEP: int = 8
const WIDE: int = 14
## Seconds before a beat in which its ring closes.
const WARNING: float = 1.2


## Where it hangs, from the middle of the miner.
static func hang(sim: MineSim, clock: float, wanted: Vector2) -> Vector2:
	match MineHeart.kind(sim):
		NatureTable.HOLLOW:
			var over: float = HeartSwinging.hangs_free(sim) - HeartTable.CALM_LENGTH
			var far: float = clampf(over / 8.0, 0.0, 1.0) * (0.3 if Juice.reduced_motion else 1.0)
			return Vector2(sin(clock * 2.6) * 26.0 * far, 24.0 - 6.0 * far)
		NatureTable.DROWNED:
			return Vector2(sin(clock * 1.1) * 2.0, -24.0)
	return wanted


static func draw(on: Node2D, sim: MineSim, at: Vector2, clock: float) -> void:
	match MineHeart.kind(sim):
		NatureTable.HOLLOW:
			_draw_pendulum(on, sim, at)
		NatureTable.DROWNED:
			_draw_bubbles(on, at, clock)
		NatureTable.IRON:
			_draw_grip(on, sim, at)
		NatureTable.BURNING:
			_draw_lava(on, sim, clock)
			JourneyHeartPlay.draw_kiln(on, sim, at)
		NatureTable.LIVING:
			if sim.heart is HeartHearing:
				JourneyHeartPlay.draw_hearing(on, sim, at)
			else:
				_draw_next_beat(on, sim, at)


## A mark on the cable where it would hang still: brass while it does, red while he is past it.
static func _draw_pendulum(on: Node2D, sim: MineSim, at: Vector2) -> void:
	var over: bool = HeartSwinging.hangs_free(sim) > HeartTable.CALM_LENGTH
	var bend: Vector2 = Vector2(sim.rope.points[-1]) / float(CableRope.UNIT) * CELL
	var way: Vector2 = at - bend
	if way.length() < 4.0:
		return
	var spot: Vector2 = bend + way.limit_length(HeartTable.CALM_LENGTH * CELL)
	var tone: Color = Palette.negative() if over else Palette.gold()
	var across: Vector2 = way.normalized().orthogonal() * 6.0
	on.draw_line(spot - across, spot + across, PixelCanvas.OUTLINE, 4.0)
	on.draw_line(spot - across, spot + across, tone, 2.0)


static func _draw_bubbles(on: Node2D, at: Vector2, clock: float) -> void:
	for number: int in 7:
		var age: float = fposmod(clock * 0.45 + float(number) / 7.0, 1.0)
		var spot: Vector2 = at + Vector2(sin(float(number) * 2.4 + age * 4.0) * 11.0, -age * 44.0)
		on.draw_circle(spot, 1.0 + 1.6 * (1.0 - age), Color(0.72, 0.98, 0.96, 0.8 * (1.0 - age)))


## Lines that pull it to the rock on both sides.
static func _draw_grip(on: Node2D, sim: MineSim, at: Vector2) -> void:
	for side: int in [-1, 1]:
		if not sim.world.is_solid(sim.cell.x + side, sim.cell.y):
			continue
		var wall: float = (float(sim.cell.x) + (1.0 if side > 0 else 0.0)) * CELL
		var middle: float = (float(sim.cell.y) + 0.5) * CELL
		for line: int in 3:
			var from: Vector2 = Vector2(wall + float(side) * 3.0, middle + float(line - 1) * 6.0)
			var knee: Vector2 = from.lerp(at, 0.5) + Vector2(0.0, float(line - 1) * 5.0)
			var curve: PackedVector2Array = [from, from.lerp(knee, 0.6), knee.lerp(at, 0.4), at]
			on.draw_polyline(curve, Color(0.62, 0.55, 1.0, 0.85), 1.6)
		on.draw_rect(Rect2(wall - 2.0, middle - CELL * 0.5, 4.0, CELL), Color(0.72, 0.66, 1.0, 0.9))


## The lava that climbs after him, in every open place under its row.
static func _draw_lava(on: Node2D, sim: MineSim, clock: float) -> void:
	var row: float = sim.heart.lava_row()
	if row < 0.0 or row > float(sim.cell.y + DEEP + 6):
		return
	var first: int = floori(row)
	for y: int in range(first, first + DEEP):
		for x: int in range(sim.cell.x - WIDE, sim.cell.x + WIDE + 1):
			if not MineWorld.in_grid(x, y) or sim.world.is_solid(x, y):
				continue
			var high: float = clampf((row - float(y)) * CELL, 0.0, CELL)
			var place: Rect2 = Rect2(float(x) * CELL, float(y) * CELL + high, CELL, CELL - high)
			var share: float = high / CELL * float(LavaArt.SIDE)
			var part: Rect2 = Rect2(0.0, share, LavaArt.SIDE, float(LavaArt.SIDE) - share)
			on.draw_texture_rect_region(LavaArt.frame(clock, 0), place, part)
			if y != first:
				continue
			for step: int in 4:
				# Its skin moves up and down by a pixel or two.
				var wave: float = sin(float(x * 4 + step) * 0.9 + clock * 2.4) * 1.4
				var spot: Vector2 = place.position + Vector2(float(step) * 4.0, wave - 1.0)
				on.draw_rect(Rect2(spot, Vector2(4.0, 3.4)), LAVA[1])
				on.draw_rect(Rect2(spot, Vector2(4.0, 1.4)), LAVA[0])
			LampGlow.draw(on, place.position + Vector2(8.0, 0.0), 26.0, Color(1.0, 0.5, 0.15, 0.4))


## A ring that closes on the heart: when it is shut the heart beats, and he has to stand still.
static func _draw_next_beat(on: Node2D, sim: MineSim, at: Vector2) -> void:
	var left: float = float(HeartListening.next_beat(sim)) / float(Loadout.TICKS_PER_SECOND)
	if left > WARNING:
		return
	var near: float = 1.0 - left / WARNING
	var tone: Color = HeartTable.COLORS[NatureTable.LIVING].lerp(Palette.negative(), near * near)
	on.draw_arc(at, 15.0 + 26.0 * (1.0 - near), 0.0, TAU, 40, Color(PixelCanvas.OUTLINE, 0.7), 5.0)
	on.draw_arc(at, 15.0 + 26.0 * (1.0 - near), 0.0, TAU, 40, Color(tone, 0.35 + 0.65 * near), 2.6)


## One half of the broken heart, its torn side towards the middle.
static func draw_half(on: Node2D, middle: Vector2, is_left: bool) -> void:
	var picture: Texture2D = HeartArt.picture(HeartArt.Size.LARGE, 0.0)
	var size: Vector2 = picture.get_size()
	var part: Rect2 = Rect2(0.0 if is_left else size.x * 0.5, 0.0, size.x * 0.5, size.y)
	var wide: Vector2 = part.size * MinerPainter.ART
	LampGlow.draw(on, middle, 40.0, Color(HeartTable.COLORS[NatureTable.FAULTED], 0.4))
	on.draw_texture_rect_region(picture, Rect2(middle - wide * 0.5, wide), part)


## The whole heart where it hangs on something else than his hook.
static func draw_loose(on: Node2D, middle: Vector2) -> void:
	var picture: Texture2D = HeartArt.picture(HeartArt.Size.LARGE, 0.0)
	var wide: Vector2 = picture.get_size() * MinerPainter.ART
	LampGlow.draw(on, middle, 44.0, Color(Palette.negative(), 0.4))
	on.draw_texture_rect(picture, Rect2(middle - wide * 0.5, wide), false)
