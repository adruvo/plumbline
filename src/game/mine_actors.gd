class_name MineActors
extends Node2D
## Everything that moves in the mine, drawn every frame: the cable, pitons, the miner,
## falling rock, dynamite, gas and the small gauges around the miner.

const CELL: float = 16.0
const ROPE_SLACK: Color = Color("9be8d6")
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
const BAG: Color = Color("7a4b2a")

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
	if show_gauges and not sim.at_surface():
		_draw_gauges(miner)


## 0 slack .. 1 at the very end of the cable.
func tension() -> float:
	if sim == null or sim.cable_cut:
		return 0.0
	return clampf(sim.cable_used() / maxf(sim.gear.cable_length, 1.0), 0.0, 1.0)


func rope_color() -> Color:
	var pull: float = tension()
	if pull < 0.7:
		return ROPE_SLACK.lerp(ROPE_WARM, pull / 0.7 * 0.6)
	return ROPE_SLACK.lerp(ROPE_WARM, 0.6).lerp(ROPE_TAUT, (pull - 0.7) / 0.3)


func _draw_rope(miner: Vector2) -> void:
	var line: PackedVector2Array = sim.rope.polyline()
	var count: int = line.size()
	_rope_points.clear()
	_rope_colors.clear()
	var slack: float = 1.0 - tension()
	var base: Color = rope_color()
	if taut_flash > 0.0:
		base = base.lerp(Color.WHITE, taut_flash * (0.5 + 0.5 * sin(clock * 50.0)))
	var hook: Vector2 = miner + Vector2(0.0, -5.0)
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
			_rope_colors.append(base.darkened(0.5 * (1.0 - lit)))
	if _rope_points.size() < 2:
		return
	draw_polyline(_rope_points, Color(0.02, 0.02, 0.03, 0.75), 3.4, true)
	draw_polyline_colors(_rope_points, _rope_colors, 1.7, true)
	# Twist marks so it reads as rope, not as a laser.
	for at: int in range(1, _rope_points.size() - 1, 2):
		var mark: Color = _rope_colors[at].lightened(0.35)
		mark.a = 0.55
		draw_circle(_rope_points[at], 0.55, mark)
	for at: int in range(1, count - 1):
		var point: Vector2 = line[at] * CELL
		if sim.rope.kinds[at] == CableRope.PITON:
			_draw_piton(point)
		else:
			draw_circle(point, 1.5, Color(0.02, 0.02, 0.03, 0.8))
			draw_circle(point, 0.9, base.lightened(0.5))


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
	var flip: float = -1.0 if facing.x < 0 else 1.0
	var bob: float = 0.0
	var moving: bool = sim.move_left > 0 and not sim.reeling
	if moving:
		bob = absf(sin(_walk_phase)) * -1.0
	var shake: Vector2 = Vector2(sin(clock * 90.0), cos(clock * 70.0)) * dig_shake * 0.6
	var origin: Vector2 = (at + Vector2(0.0, bob) + shake).round()
	# Soft glow of the lamp on the miner so he never disappears in the dark.
	draw_circle(origin + Vector2(0.0, -2.0), 13.0, Color(1.0, 0.8, 0.5, 0.07))
	var load_share: float = float(sim.cargo_count()) / float(maxi(sim.gear.bag_size, 1))
	var bag_height: float = 5.0 + roundf(load_share * 3.0)
	_part(origin, flip, Rect2(-6.0, 1.0 - bag_height + 3.0, 3.0, bag_height), BAG)
	if load_share > 0.0:
		_part(origin, flip, Rect2(-6.0, 1.0 - bag_height + 3.0, 3.0, 1.0), Color("f0a25a"))
	var swing: float = sin(_walk_phase) * 1.5 if moving else 0.0
	if sim.reeling:
		swing = sin(clock * 5.0) * 0.8
	_part(origin, flip, Rect2(-3.0, 4.0 + maxf(swing, 0.0) * 0.5, 2.0, 3.0), SUIT_DARK)
	_part(origin, flip, Rect2(1.0, 4.0 + maxf(-swing, 0.0) * 0.5, 2.0, 3.0), SUIT_DARK)
	_part(origin, flip, Rect2(-3.0, -2.0, 6.0, 6.0), SUIT)
	_part(origin, flip, Rect2(-3.0, 2.0, 6.0, 2.0), SUIT_DARK)
	_part(origin, flip, Rect2(-3.0, -8.0, 6.0, 6.0), HELMET)
	_part(origin, flip, Rect2(-3.0, -3.0, 6.0, 1.0), HELMET_DARK)
	_part(origin, flip, Rect2(-1.0, -6.0, 4.0, 2.0), VISOR)
	_part(origin, flip, Rect2(1.0, -6.0, 1.0, 1.0), Color("6fd3ff"))
	_part(origin, flip, Rect2(1.0, -9.0, 2.0, 2.0), LAMP)
	# Drill arm toward where he faces.
	var arm: Vector2 = Vector2(facing) * 4.0 + Vector2(0.0, 1.0)
	var spin: float = sin(clock * 80.0) * dig_shake
	draw_rect(
		Rect2((origin + arm * 0.5 - Vector2(1.5, 1.5)).round(), Vector2(3.0, 3.0)), METAL_DARK
	)
	var tip: Vector2 = origin + arm + Vector2(facing) * (1.5 + spin)
	draw_rect(Rect2((tip - Vector2(1.5, 1.5)).round(), Vector2(3.0, 3.0)), METAL)
	draw_rect(
		Rect2((tip + Vector2(facing) * 2.0 - Vector2(0.5, 0.5)).round(), Vector2(1.0, 1.0)), LAMP
	)
	# Clip that holds the cable.
	if not sim.cable_cut:
		draw_rect(Rect2(origin + Vector2(-1.0, -6.0), Vector2(2.0, 2.0)), Color("ffd66b"))


func _part(origin: Vector2, flip: float, rect: Rect2, color: Color) -> void:
	var x: float = rect.position.x if flip > 0.0 else -rect.position.x - rect.size.x
	draw_rect(Rect2(origin + Vector2(x, rect.position.y), rect.size), color)


## Two small arcs around the miner: air on the left, cable left on the right.
func _draw_gauges(at: Vector2) -> void:
	var air: float = sim.air_fraction()
	var cable: float = 1.0 - tension()
	var air_alarm: float = clampf((0.4 - air) / 0.4, 0.0, 1.0)
	var cable_alarm: float = clampf((0.3 - cable) / 0.3, 0.0, 1.0)
	var pulse: float = 0.6 + 0.4 * sin(clock * 9.0)
	var radius: float = 13.5
	var center: Vector2 = at + Vector2(0.0, -1.0)
	var back: Color = Color(0.0, 0.0, 0.0, 0.35)
	draw_arc(center, radius, PI * 0.72, PI * 1.28, 14, back, 2.4, true)
	draw_arc(center, radius, -PI * 0.28, PI * 0.28, 14, back, 2.4, true)
	var air_color: Color = Color("6fd3ff").lerp(Color("ff5340"), air_alarm)
	air_color.a = 0.5 + 0.5 * maxf(air_alarm * pulse, 0.25)
	draw_arc(center, radius, PI * (1.28 - 0.56 * air), PI * 1.28, 14, air_color, 1.4, true)
	var cable_color: Color = rope_color()
	cable_color.a = 0.5 + 0.5 * maxf(cable_alarm * pulse, 0.25)
	if not sim.cable_cut:
		draw_arc(center, radius, PI * (0.28 - 0.56 * cable), PI * 0.28, 14, cable_color, 1.4, true)
