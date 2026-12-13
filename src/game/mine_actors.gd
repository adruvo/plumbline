class_name MineActors
extends Node2D
## Everything that moves in the mine, drawn every frame: the cable, pitons, the miner,
## falling rock, dynamite, gas and the small gauges around the miner.

const CELL: float = 16.0
const ROPE_SLACK: Color = Color("9be8d6")
const ROPE_COLORS: Array[Color] = [Color("9be8d6"), Color("c8b0ff"), Color("c9d3dc")]
const ROPE_HOT: Color = Color("ff7a1e")
const ROPE_WARM: Color = Color("ffc45e")
const ROPE_TAUT: Color = Color("ff5340")
const SUIT: Color = Color("2f9c8c")
const SUIT_DARK: Color = Color("1d6b62")
const HELMET: Color = Color("f2b33d")
const HELMET_DARK: Color = Color("b87a1e")
const VISOR: Color = Color("14161c")
const LAMP: Color = Color("fff3c4")
const METAL: Color = Color("c3ccd6")
const METAL_DARK: Color = Color("6f7a86")
const BAG: Color = Color("8a5730")
const BAG_DARK: Color = Color("5a3620")
const SUIT_LIGHT: Color = Color("4fc4b0")
const SKIN: Color = Color("f0bf94")
const SKIN_DARK: Color = Color("c48f6a")
const BOOT: Color = Color("3a2a22")
const BELT: Color = Color("1f2a30")
const HARNESS: Color = Color("f08a3c")
## World units per art pixel: the miner is painted on the same 28 px grid as the tiles.
const ART: float = 16.0 / 28.0

var sim: MineSim
var view: MineView
var clock: float = 0.0
## 0..1, set by the game while the drill is biting.
var dig_shake: float = 0.0
## Set by the game: blinks the cable when it was just pulled taut.
var taut_flash: float = 0.0
var show_gauges: bool = true

var _rope_points: PackedVector2Array = PackedVector2Array()
var _rope_colors: PackedColorArray = PackedColorArray()
var _walk_phase: float = 0.0
var _last_miner: Vector2 = Vector2.ZERO
var _flip: float = 1.0


func _draw() -> void:
	if sim == null or view == null:
		return
	var miner: Vector2 = view.miner_position() * CELL
	_walk_phase += miner.distance_to(_last_miner) * 0.4
	_last_miner = miner
	_draw_gas()
	_draw_bombs()
	if not sim.cable_cut:
		_draw_rope(miner)
	_draw_rocks()
	_draw_miner(miner)
	if show_gauges and not sim.at_base():
		_draw_gauges(miner)


## 0 slack .. 1 at the very end of the cable.
func tension() -> float:
	if sim == null or sim.cable_cut:
		return 0.0
	return clampf(sim.cable_used() / maxf(MineCable.reach(sim), 1.0), 0.0, 1.0)


static func cable_color(cable: int) -> Color:
	return ROPE_COLORS[clampi(cable, 0, ROPE_COLORS.size() - 1)]


func rope_color() -> Color:
	var pull: float = tension()
	var slack: Color = cable_color(sim.cable)
	if pull < 0.7:
		return slack.lerp(ROPE_WARM, pull / 0.7 * 0.6)
	return slack.lerp(ROPE_WARM, 0.6).lerp(ROPE_TAUT, (pull - 0.7) / 0.3)


func _draw_rope(miner: Vector2) -> void:
	var line: PackedVector2Array = sim.rope.polyline()
	var count: int = line.size()
	_rope_points.clear()
	_rope_colors.clear()
	var slack: float = 1.0 - tension()
	var base: Color = rope_color()
	if taut_flash > 0.0:
		base = base.lerp(Color.WHITE, taut_flash * (0.5 + 0.5 * sin(clock * 50.0)))
	var hook: Vector2 = hook_point(miner)
	var hot: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in sim.hot_cells:
		hot[cell] = true
	base = base.lerp(ROPE_HOT, sim.heat * 0.55)
	for at: int in count - 1:
		var from: Vector2 = line[at] * CELL
		var to: Vector2 = hook if at == count - 2 else line[at + 1] * CELL
		var length: float = from.distance_to(to)
		var steps: int = clampi(int(length / 6.0), 1, 24)
		var side: Vector2 = (to - from).orthogonal().normalized()
		for step: int in range(0 if at == 0 else 1, steps + 1):
			var t: float = float(step) / float(steps)
			var point: Vector2 = from.lerp(to, t)
			var belly: float = sin(t * PI)
			# A slack cable hangs and sways a little, a taut one is a straight line.
			point += Vector2(0.0, belly * slack * minf(length * 0.035, 2.6))
			point += side * belly * slack * sin(clock * 2.2 + float(at) * 1.7 + t * 3.0) * 0.9
			_rope_points.append(point)
			var cell: Vector2i = Vector2i(floori(point.x / CELL), floori(point.y / CELL))
			var lit: float = (
				1.0 if cell.y < 1 else float(sim.light.light_at(cell.x, cell.y)) / 255.0
			)
			var shade: Color = base.darkened(0.32 * (1.0 - lit))
			if hot.has(cell):
				var pulse: float = 0.75 + 0.25 * sin(clock * 8.0 + float(_rope_points.size()))
				shade = shade.lerp(ROPE_HOT.lerp(LAMP, sim.heat), (0.35 + 0.65 * sim.heat) * pulse)
			_rope_colors.append(shade)
	if _rope_points.size() < 2:
		return
	# A faint glow along the whole line: the way home is always readable.
	draw_polyline(_rope_points, Color(base, 0.07), 5.0, true)
	if sim.heat > 0.3:
		draw_polyline(_rope_points, Color(ROPE_HOT, 0.16 * sim.heat), 7.0, true)
	RopePainter.paint(
		self, sim.cable, _rope_points, _rope_colors, MineCable.strain(sim, sim.cable_used())
	)
	for at: int in range(1, count - 1):
		var point: Vector2 = line[at] * CELL
		if sim.rope.kinds[at] == CableRope.PITON:
			_draw_piton(point)
		else:
			draw_circle(point, 1.3, Color(0.02, 0.02, 0.03, 0.85))
			draw_circle(point, 0.75, base.lightened(0.5))


func _draw_piton(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-1.0, -5.0), Vector2(2.0, 7.0)), METAL_DARK)
	draw_rect(Rect2(at + Vector2(-1.0, -5.0), Vector2(1.0, 7.0)), METAL)
	draw_arc(at, 2.6, 0.0, TAU, 12, Color("ffd66b"), 1.0, true)


func _draw_rocks() -> void:
	var atlas: Texture2D = MineView.atlas_texture()
	for rock: Vector4i in sim.rocks:
		var fall: float = 1.0 - float(rock.w) / float(MineSim.FALL_TICKS)
		var at: Vector2 = Vector2(rock.x, float(rock.y) + clampf(fall, 0.0, 1.0) - 1.0) * CELL
		if rock.w <= 1 and fall <= 0.0:
			at.y += CELL
		var lit: float = 0.35 + 0.65 * float(sim.light.light_at(rock.x, rock.y)) / 255.0
		var tint: Color = Color(lit, lit * 0.92, lit * 0.8)
		draw_texture_rect_region(
			atlas,
			Rect2(at, Vector2(CELL, CELL)),
			TileAtlas.region(rock.z * TileAtlas.VARIANTS),
			tint
		)
	for wobble: Vector3i in sim.wobbles:
		var at: Vector2 = Vector2(wobble.x, wobble.y) * CELL
		var jitter: float = sin(clock * 60.0) * 0.8
		draw_rect(Rect2(at + Vector2(jitter, 0.0), Vector2(CELL, 1.0)), Color(1.0, 0.85, 0.5, 0.5))
		draw_rect(
			Rect2(at + Vector2(-jitter, CELL - 1.0), Vector2(CELL, 1.0)), Color(1, 0.4, 0.3, 0.6)
		)


func _draw_bombs() -> void:
	for bomb: Vector3i in sim.bombs:
		var at: Vector2 = (Vector2(bomb.x, bomb.y) + Vector2(0.5, 0.72)) * CELL
		var urgency: float = 1.0 - float(bomb.z) / float(MineSim.FUSE_TICKS)
		var blink: bool = fmod(clock * (3.0 + urgency * 14.0), 1.0) < 0.5
		draw_rect(Rect2(at + Vector2(-3.0, -2.0), Vector2(6.0, 5.0)), Color("a8262b"))
		draw_rect(Rect2(at + Vector2(-3.0, -2.0), Vector2(6.0, 1.0)), Color("e0484c"))
		draw_rect(Rect2(at + Vector2(-0.5, -5.0), Vector2(1.0, 3.0)), Color("d9c9a3"))
		draw_circle(at + Vector2(0.0, -5.5), 1.4 if blink else 0.8, Color("ffe38a"))
		if blink:
			draw_circle(at + Vector2(0.0, -5.5), 4.0, Color(1.0, 0.7, 0.2, 0.25))


func _draw_gas() -> void:
	for key: int in sim.gas:
		var x: int = key % MineWorld.WIDTH
		var y: int = key / MineWorld.WIDTH
		var life: float = clampf(float(sim.gas[key]) / 120.0, 0.0, 1.0)
		var center: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
		for puff: int in 3:
			var phase: float = (
				clock * (0.7 + float(puff) * 0.23) + float(key % 17) + float(puff) * 2.1
			)
			var offset: Vector2 = Vector2(sin(phase) * 4.0, cos(phase * 0.8) * 4.0)
			var color: Color = Color(0.66, 0.85, 0.25, 0.16 * life)
			draw_circle(center + offset, 6.5 + sin(phase * 1.3) * 1.5, color)


func _draw_miner(at: Vector2) -> void:
	var facing: Vector2i = sim.facing
	if facing.x != 0:
		_flip = -1.0 if facing.x < 0 else 1.0
	var moving: bool = sim.move_left > 0 and not sim.reeling
	var digging: bool = dig_shake > 0.05
	var swing: float = sin(_walk_phase) * 2.0 if moving else 0.0
	if sim.reeling:
		swing = sin(clock * 5.0)
	var breath: float = roundf(sin(clock * 2.4) * 0.6)
	var recoil: Vector2 = Vector2(sin(clock * 90.0), cos(clock * 70.0)) * dig_shake * 0.5
	var origin: Vector2 = at + recoil - Vector2(facing) * (0.6 if digging else 0.0)
	origin = (origin / ART).round() * ART
	# Warm pool of lamp light so he never disappears in the dark.
	LampGlow.draw(self, origin + Vector2(4.0 * _flip, -6.0), 18.0, Color(1.0, 0.83, 0.52, 0.2))
	draw_set_transform(origin, 0.0, Vector2(ART * _flip, ART))
	var load_share: float = float(sim.cargo_count()) / float(maxi(sim.gear.bag_size, 1))
	var bag: float = 7.0 + roundf(load_share * 3.0)
	_px(-10.0, 6.0 - bag, 5.0, bag, BAG)
	_px(-10.0, 6.0 - bag, 1.0, bag, BAG_DARK)
	_px(-10.0, 6.0 - bag, 5.0, 2.0, BAG_DARK)
	_px(-8.0, 9.0 - bag, 2.0, 1.0, HARNESS)
	if load_share > 0.0:
		_px(-9.0, 5.0 - bag, 3.0, 1.0, Color("f0a25a"))
		_px(-8.0, 4.0 - bag, 1.0, 1.0, Color("ffd9a8"))
	var step_a: float = roundf(maxf(swing, 0.0))
	var step_b: float = roundf(maxf(-swing, 0.0))
	_px(-4.0, 7.0, 3.0, 4.0 - step_a, SUIT_DARK)
	_px(-4.0, 11.0 - step_a, 5.0, 2.0, BOOT)
	_px(1.0, 7.0, 3.0, 4.0 - step_b, SUIT_DARK)
	_px(1.0, 11.0 - step_b, 5.0, 2.0, BOOT)
	_px(-5.0, -3.0 + breath, 10.0, 10.0 - breath, SUIT)
	_px(-5.0, -3.0 + breath, 2.0, 10.0 - breath, SUIT_DARK)
	_px(2.0, -2.0 + breath, 2.0, 5.0, SUIT_LIGHT)
	_px(-5.0, 5.0, 10.0, 2.0, BELT)
	_px(0.0, 5.0, 2.0, 2.0, HARNESS)
	# Harness: a strap over the shoulder to the ring the cable is clipped to.
	_px(-3.0, -3.0 + breath, 2.0, 8.0 - breath, HARNESS)
	_px(-6.0, -4.0 + breath, 3.0, 2.0, HARNESS)
	if not sim.cable_cut:
		_px(-8.0, -7.0 + breath, 3.0, 3.0, Color("ffd66b"))
		_px(-7.0, -6.0 + breath, 1.0, 1.0, VISOR)
	_px(-3.0, -8.0 + breath, 8.0, 5.0, SKIN)
	_px(-3.0, -4.0 + breath, 8.0, 1.0, SKIN_DARK)
	_px(-3.0, -7.0 + breath, 4.0, 1.0, VISOR)
	_px(1.0, -8.0 + breath, 5.0, 3.0, VISOR)
	_px(4.0, -8.0 + breath, 1.0, 1.0, Color("6fd3ff"))
	_px(2.0, -7.0 + breath, 1.0, 1.0, Color("3a6c8a"))
	_px(-4.0, -13.0 + breath, 10.0, 5.0, HELMET)
	_px(-3.0, -14.0 + breath, 8.0, 1.0, HELMET)
	_px(-4.0, -12.0 + breath, 2.0, 4.0, HELMET_DARK)
	_px(-1.0, -13.0 + breath, 3.0, 1.0, Color("ffe08a"))
	_px(-5.0, -9.0 + breath, 12.0, 1.0, HELMET_DARK)
	_px(5.0, -13.0 + breath, 2.0, 3.0, METAL_DARK)
	var flicker: float = 0.85 + 0.15 * sin(clock * 17.0)
	_px(7.0, -13.0 + breath, 2.0, 3.0, Color(LAMP, flicker))
	_draw_drill(facing, digging, breath)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The drill arm points where he faces. The bit shows two frames while it bites.
func _draw_drill(facing: Vector2i, digging: bool, breath: float) -> void:
	var aim: Vector2 = Vector2(1.0, 0.0) if facing.x != 0 else Vector2(0.0, float(facing.y))
	if facing.y < 0 and not digging:
		# Carried level while he climbs or stands: a drill held overhead hides the face.
		aim = Vector2(1.0, 0.0)
	var shoulder: Vector2 = Vector2(1.0, -1.0 + breath)
	if sim.reeling:
		# A hand on the cable while the winch pulls.
		_px(-6.0, -9.0 + breath, 2.0, 6.0, SUIT_LIGHT)
		_px(-6.0, -10.0 + breath, 2.0, 2.0, SKIN)
		aim = Vector2(0.0, 1.0)
	var frame: int = int(clock * 24.0) % 2 if digging else 0
	var jitter: float = float(frame) if digging else 0.0
	_box(shoulder + aim * 2.0, 3.0, SUIT_LIGHT)
	_box(shoulder + aim * 5.0, 3.0, SUIT_LIGHT)
	_box(shoulder + aim * 6.0, 2.0, SKIN)
	_box(shoulder + aim * 9.0, 6.0, METAL_DARK)
	_box(shoulder + aim * 9.0 + Vector2(-1.0, -1.0), 2.0, HARNESS)
	_box(shoulder + aim * (13.0 + jitter), 4.0, METAL)
	var stripe: Vector2 = Vector2(aim.y, aim.x) * (1.0 if frame == 0 else -1.0)
	_box(shoulder + aim * (13.0 + jitter) + stripe, 2.0, METAL_DARK)
	_box(shoulder + aim * (16.0 + jitter), 2.0, LAMP if digging and frame == 1 else METAL)


## A rectangle in art pixels, in the miner's own space.
func _px(x: float, y: float, width: float, height: float, color: Color) -> void:
	if width > 0.0 and height > 0.0:
		draw_rect(Rect2(x, y, width, height), color)


func _box(center: Vector2, size: float, color: Color) -> void:
	var corner: Vector2 = (center - Vector2(size, size) * 0.5).round()
	draw_rect(Rect2(corner, Vector2(size, size)), color)


## Where the cable is clipped to the harness, in world units.
func hook_point(miner: Vector2) -> Vector2:
	return miner + Vector2(-6.5 * _flip, -5.5) * ART


## Two small arcs around the miner: air on the left, cable left on the right.
func _draw_gauges(at: Vector2) -> void:
	var air: float = sim.air_fraction()
	var cable: float = 1.0 - tension()
	var air_alarm: float = clampf((0.4 - air) / 0.4, 0.0, 1.0)
	var cable_alarm: float = clampf((0.3 - cable) / 0.3, 0.0, 1.0)
	var pulse: float = 0.6 + 0.4 * sin(clock * 9.0)
	var radius: float = 12.5
	var center: Vector2 = at + Vector2(0.0, -0.5)
	var back: Color = Color(0.0, 0.0, 0.0, 0.55)
	draw_arc(center, radius, PI * 0.72, PI * 1.28, 16, back, 2.0, true)
	draw_arc(center, radius, -PI * 0.28, PI * 0.28, 16, back, 2.0, true)
	var air_color: Color = Color("6fd3ff").lerp(Color("ff5340"), air_alarm)
	air_color.a = 0.65 + 0.35 * maxf(air_alarm * pulse, 0.3)
	var air_end: float = PI * (1.28 - 0.56 * air)
	draw_arc(center, radius, air_end, PI * 1.28, 16, air_color, 1.2, true)
	draw_circle(center + Vector2.RIGHT.rotated(air_end) * radius, 1.0, air_color)
	var cable_color: Color = rope_color()
	cable_color.a = 0.65 + 0.35 * maxf(cable_alarm * pulse, 0.3)
	if not sim.cable_cut:
		var cable_end: float = PI * (0.28 - 0.56 * cable)
		draw_arc(center, radius, cable_end, PI * 0.28, 16, cable_color, 1.2, true)
		draw_circle(center + Vector2.RIGHT.rotated(cable_end) * radius, 1.0, cable_color)
