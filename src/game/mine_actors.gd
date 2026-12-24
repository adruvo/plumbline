class_name MineActors
extends Node2D
## Everything that moves in the mine, drawn every frame: the cable, pitons, the miner,
## falling rock, dynamite, gas and the small gauges around the miner.

const CELL: float = 16.0
const ROPE_SLACK: Color = Color("9be8d6")
const ROPE_COLORS: Array[Color] = [
	Color("9be8d6"),
	Color("c8b0ff"),
	Color("c9d3dc"),
	Color("dfb574"),
	Color("8fc65a"),
	Color("a6ecff")
]
const ROPE_HOT: Color = Color("ff7a1e")
const ROPE_WARM: Color = Color("ffc45e")
const ROPE_TAUT: Color = Color("ff5340")
const LAMP: Color = Color("fff3c4")
## A bend that slows the winch.
const BEND: Color = Color("ffb347")
const METAL: Color = Color("c3ccd6")
const METAL_DARK: Color = Color("6f7a86")
## World units per art pixel: the miner is painted on the same 28 px grid as the tiles.
const ART: float = MinerPainter.ART
const KNOCK_SECONDS: float = 0.3
## Seconds the hurt pose stays after a hit.
const HURT_SECONDS: float = 0.45
## A drill that rests this long is put away, and a last bite is seen for this long on the way on.
const BITE_REST: float = 0.27
const LUNGE_SECONDS: float = 0.09
## Below this much danger he only worries, above it he gasps.
const FEAR: float = 0.4
## How far the miner swings on the cable, in radians.
const MAX_SWING: float = 0.28
const PUFFS: int = 3
## The arcs around him move in steps of this share, far less than a pixel of the picture.
const GAUGE_STEP: float = 0.004
const DUST: Color = Color(0.72, 0.62, 0.52, 0.6)
## From where the line of the sim begins to the drum of a lower winch.
const DRUM: Vector2 = Vector2(0.0, -25.0)

static var _gas_puffs: Array[ImageTexture] = []

var sim: MineSim
var view: MineView
var clock: float = 0.0
## Set by the game: blinks the cable when it was just pulled taut.
var taut_flash: float = 0.0
var show_gauges: bool = true
## Seconds left of the hurt pose, set by the feedback.
var hurt_left: float = 0.0
## What was in the bag when he was last drawn: a sale empties it before it is shown.
var carried: PackedInt32Array = PackedInt32Array()
var miner: MinerPainter = MinerPainter.new()

var _rope_points: PackedVector2Array = PackedVector2Array()
var _rope_colors: PackedColorArray = PackedColorArray()
var _last_miner: Vector2 = Vector2.ZERO
var _last_clock: float = 0.0
var _swing_speed: float = 0.0
## The cable was plucked: it hums and comes to rest. 0..1.
var _pluck: float = 0.0
var _squash_speed: float = 0.0
## World units he has fallen or gone down since he last stood, for the weight of the landing.
var _fallen: float = 0.0
var _trail: float = 0.0
## Seconds since the drill bit something, and left of a cheer.
var _bite_age: float = INF
var _bite_way: Vector2i = Vector2i.ZERO
var _joy: float = 0.0
var _knocks: float = 0.0
var _gauges: Node2D = Node2D.new()
var _gauges_show: Vector3 = Vector3.INF
var _gauges_cut: bool = false


func _init() -> void:
	add_child(_gauges)
	_gauges.draw.connect(_draw_gauges)


func _draw() -> void:
	if sim == null or view == null:
		return
	var at: Vector2 = view.miner_position() * CELL
	_pose_miner(at)
	_draw_gas()
	_draw_bombs()
	if not sim.cable_cut:
		_draw_rope(at)
	_draw_rocks()
	_draw_miner(at)
	_show_gauges(at)


## Sets the cable humming, as a blow, a landing or the jerk of the winch does.
func pluck(strength: float) -> void:
	if not Juice.reduced_motion:
		_pluck = clampf(maxf(_pluck, strength), 0.0, 1.0)


## The drill bit into something in front of him.
func bite() -> void:
	_bite_age = 0.0
	_bite_way = sim.facing


## He knocks at the cable over his head.
func knock() -> void:
	_bite_age = 0.0
	_bite_way = Vector2i.UP
	_knocks = KNOCK_SECONDS


## He is glad for a while.
func cheer(seconds: float) -> void:
	_joy = maxf(_joy, seconds)


## 0 slack .. 1 at the very end of the cable.
func tension() -> float:
	if sim == null or sim.cable_cut:
		return 0.0
	if sim.carries_heart:
		return sim.tension
	return clampf(sim.cable_used() / maxf(MineCable.reach(sim), 1.0), 0.0, 1.0)


static func cable_color(cable: int) -> Color:
	return ROPE_COLORS[clampi(cable, 0, ROPE_COLORS.size() - 1)]


func rope_color() -> Color:
	var pull: float = tension()
	var slack: Color = cable_color(sim.cable)
	if pull < 0.7:
		return slack.lerp(ROPE_WARM, pull / 0.7 * 0.6)
	return slack.lerp(ROPE_WARM, 0.6).lerp(ROPE_TAUT, (pull - 0.7) / 0.3)


## In a hall, level with the winch or above it, the cable comes straight off the drum.
static func runs_off_the_drum(mine: MineSim) -> bool:
	if MineRigging.ring(mine) != mine.anchor:
		return false
	return mine.anchor.y > 0 and mine.rope.points.size() == 1 and mine.cell.y <= mine.anchor.y


## The cable as it was drawn last, from the winch to the miner.
func last_line() -> PackedVector2Array:
	return _rope_points.duplicate()


func _draw_rope(at_miner: Vector2) -> void:
	var line: PackedVector2Array = sim.rope.polyline()
	var count: int = line.size()
	_rope_points.clear()
	_rope_colors.clear()
	var slack: float = 1.0 - tension()
	var base: Color = rope_color()
	if taut_flash > 0.0:
		base = base.lerp(Color.WHITE, taut_flash * (0.4 if Juice.fewer_flashes else 0.7))
	var hook: Vector2 = hook_point(at_miner)
	var hot: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in sim.hot_cells:
		hot[cell] = true
	base = base.lerp(ROPE_HOT, sim.heat * 0.55)
	for at: int in count - 1:
		var from: Vector2 = line[at] * CELL
		if at == 0 and sim.rigging.is_rail(MineRigging.ring(sim)) and not sim.at_base():
			from = view.rigging.ring_place()
		elif at == 0 and sim.anchor == MineSim.ANCHOR:
			# Up to the wheel of the headframe, straight over the shaft.
			from = SurfaceView.MOUTH + Vector2(0.0, SurfaceView.HUB.y * ART)
		elif at == 0 and runs_off_the_drum(sim):
			from += DRUM
		var to: Vector2 = hook if at == count - 2 else line[at + 1] * CELL
		var length: float = from.distance_to(to)
		var steps: int = clampi(int(length / 6.0), 1, 24)
		var side: Vector2 = (to - from).orthogonal().normalized()
		# A plucked cable swings in whole waves between its bends, faster the tighter it is.
		var waves: float = float(clampi(roundi(length / 60.0), 1, 4))
		var hum: float = sin(clock * lerpf(38.0, 70.0, tension())) * _pluck
		hum *= minf(length * 0.03, 1.7)
		for step: int in range(0 if at == 0 else 1, steps + 1):
			var t: float = float(step) / float(steps)
			var point: Vector2 = from.lerp(to, t)
			var belly: float = sin(t * PI)
			# A slack cable hangs and sways a little, a taut one is a straight line.
			point += Vector2(0.0, belly * slack * minf(length * 0.035, 2.6))
			point += side * belly * slack * sin(clock * 2.2 + float(at) * 1.7 + t * 3.0) * 0.9
			point += side * sin(t * PI * waves) * hum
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
	var state: float = maxf(sim.fray, sim.strand.stress)
	if sim.gear.fray <= 0.0 and sim.gear.brittle == 0:
		state = MineCable.strain(sim, sim.cable_used())
	var flow: float = sim.cable_used() * CELL / 6.0
	RopePainter.paint(self, sim.cable, _rope_points, _rope_colors, state, flow)
	# The bends under the last piton slow the winch: they are drawn as warm knuckles that
	# grind while the winch pulls. Bends above a piton no longer count and stay small.
	var first_counted: int = sim.rope.points.size() - sim.rope.corner_count()
	for at: int in range(1, count - 1):
		var point: Vector2 = line[at] * CELL
		if sim.rope.kinds[at] == CableRope.PITON:
			_draw_piton(point)
		elif at >= first_counted:
			_draw_bend(point, at)
		else:
			draw_circle(point, 1.3, Color(0.02, 0.02, 0.03, 0.85))
			draw_circle(point, 0.75, base.lightened(0.5))


## A bend that slows the winch; while the winch pulls, it grinds.
func _draw_bend(at: Vector2, index: int) -> void:
	draw_circle(at, 2.1, Color(0.02, 0.02, 0.03, 0.9))
	draw_circle(at, 1.3, BEND)
	if not sim.reeling:
		return
	var strength: float = 0.4 if Juice.fewer_flashes else 0.9
	for ray: int in 3:
		var turn: float = clock * 9.0 + float(index) * 2.1 + float(ray) * TAU / 3.0
		var reach: float = 3.0 + 1.2 * sin(clock * 23.0 + float(ray + index))
		var tip: Vector2 = at + Vector2.RIGHT.rotated(turn) * reach
		draw_line(at + Vector2.RIGHT.rotated(turn) * 2.0, tip, Color(LAMP, strength), 0.7)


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
			TileAtlas.region(
				TileAtlas.SCREE_CELL if rock.z == Tiles.GRAVEL else rock.z * TileAtlas.VARIANTS
			),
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
			var cloud: Texture2D = puffs()[(key + puff) % PUFFS]
			var size: Vector2 = cloud.get_size() * ART
			var corner: Vector2 = ((center + offset - size * 0.5) / ART).round() * ART
			draw_texture_rect(cloud, Rect2(corner, size), false, Color(1.0, 1.0, 1.0, life))


## Clouds of gas on the pixel grid, thick in the middle and thin at the rim.
static func puffs() -> Array[ImageTexture]:
	if not _gas_puffs.is_empty():
		return _gas_puffs
	var tones: PackedColorArray = [Color("3f5a1c"), Color("7d9a2a"), Color("b4cf45")]
	for shape: int in PUFFS:
		var side: int = 26 + shape * 3
		var canvas: PixelCanvas = PixelCanvas.new(side, side, 70 + shape)
		var middle: Vector2 = Vector2(side, side) * 0.5
		for y: int in side:
			for x: int in side:
				var off: Vector2 = Vector2(x, y) - middle
				var rim: float = float(side) * (0.42 + 0.05 * sin(off.angle() * 4.0 + float(shape)))
				var thick: float = 1.0 - off.length() / rim
				if thick <= 0.0 or thick * 1.6 < PixelCanvas.threshold(x, y):
					continue
				var light: float = 0.55 - off.y / rim * 0.4 - off.x / rim * 0.15
				canvas.dot(x, y, Color(PixelCanvas.blend(tones, light, x, y), 0.4))
		_gas_puffs.append(canvas.texture())
	return _gas_puffs


## Picks the pose and lets the body swing on the cable like a weight on a string.
func _pose_miner(at: Vector2) -> void:
	var delta: float = clampf(clock - _last_clock, 0.0, 0.05)
	_last_clock = clock
	var moved: Vector2 = at - _last_miner
	_last_miner = at
	if moved.length() > CELL * 2.0:
		moved = Vector2.ZERO
	hurt_left = maxf(hurt_left - delta, 0.0)
	_pluck = move_toward(_pluck, 0.0, delta * (0.6 + _pluck * 3.0))
	_feel_weight(at, moved, delta)
	miner.clock = clock
	miner.stride += moved.length() / CELL
	if sim.facing.x != 0 and not sim.reeling:
		miner.flip = signf(float(sim.facing.x))
	_bite_age += delta
	_joy = maxf(_joy - delta, 0.0)
	_take_pose(delta)
	miner.hooked = not sim.cable_cut
	miner.lamp_on = sim.state != MineSim.State.LOST
	miner.load_share = clampf(float(sim.cargo_count()) / float(maxi(sim.gear.bag_size, 1)), 0, 1)
	carried = sim.cargo.duplicate()
	for ore: int in Tiles.ORE_COUNT:
		if sim.cargo[ore] > 0:
			miner.ore = TileAtlas.ore_color(ore)
	var tie: Vector2i = sim.rope.points[sim.rope.points.size() - 1]
	var toward: Vector2 = Vector2(tie) / float(CableRope.UNIT) * CELL - at
	var pull: Vector2 = toward.normalized() if toward.length() > 2.0 else Vector2.UP
	miner.pull = miner.pull.lerp(pull, clampf(delta * 14.0, 0.0, 1.0)).normalized()
	if not MinerPainter.hangs(miner.pose):
		miner.swing = 0.0
		_swing_speed = 0.0
		return
	var stiff: float = 46.0 / maxf(sqrt(maxf(toward.length(), CELL) / CELL), 1.0)
	var calm: float = 0.35 if Juice.reduced_motion else 1.0
	_swing_speed += (-miner.swing * stiff - _swing_speed * 2.6) * delta
	_swing_speed -= moved.x * 0.22 * calm
	_swing_speed += sin(clock * 1.3) * 0.25 * delta * calm
	miner.swing = clampf(miner.swing + _swing_speed * delta, -MAX_SWING, MAX_SWING)


## The pose from the sim, and over it what he feels: the rules know nothing of that.
func _take_pose(delta: float) -> void:
	var before: MinerPainter.Pose = miner.pose
	var dread: float = view.moments.dread
	var danger: Vector2i = MinerSenses.danger(sim)
	var pose: MinerPainter.Pose = MinerPainter.pick(sim, _bite_age < BITE_REST, hurt_left > 0.0)
	if pose == MinerPainter.Pose.WALK or pose == MinerPainter.Pose.LOWER:
		if _bite_age < LUNGE_SECONDS and _bite_way == sim.facing:
			# Through soft ground in one bite: the thrust is still seen on the way in.
			pose = MinerPainter.dig_pose(_bite_way)
	_knocks = maxf(_knocks - delta, 0.0)
	if _knocks > 0.0:
		pose = MinerPainter.dig_pose(Vector2i.UP)
	miner.look = Vector2.ZERO
	miner.face = MinerRig.Face.CALM
	if danger != Vector2i.ZERO:
		miner.face = MinerRig.Face.WORRY
		miner.look = Vector2(danger).normalized()
	elif tension() > 0.93 or sim.heat > MineCable.WARM:
		# The cable is what kills him: he looks along it.
		miner.face = MinerRig.Face.WORRY
		miner.look = miner.pull
	if dread > FEAR:
		miner.face = MinerRig.Face.FEAR
	if _joy > 0.0:
		miner.face = MinerRig.Face.JOY
	if _joy > 0.0 and pose in [MinerPainter.Pose.IDLE, MinerPainter.Pose.HANG]:
		# On the cable too: the harness holds him.
		pose = MinerPainter.Pose.JOY
	elif pose == MinerPainter.Pose.IDLE:
		if MinerSenses.comes_down(sim):
			pose = MinerPainter.Pose.GUARD
		elif dread > FEAR:
			pose = MinerPainter.Pose.GASP
	miner.pose = pose
	miner.loose = not MinerPainter.stands(sim)
	miner.bite = clampf(_bite_age / MinerPainter.BITE_SECONDS, 0.0, 0.99)
	miner.age = 0.0 if pose != before else miner.age + delta


## A landing presses him down and throws up dust, the winch stretches him and whips dust off
## the walls he passes.
func _feel_weight(at: Vector2, moved: Vector2, delta: float) -> void:
	_squash_speed += (-miner.squash * 420.0 - _squash_speed * 24.0) * delta
	miner.squash = clampf(miner.squash + _squash_speed * delta, -0.05, 0.26)
	var calm: float = 0.35 if Juice.reduced_motion else 1.0
	if sim.reeling and sim.move_left > 0:
		_fallen = 0.0
		if miner.pose != MinerPainter.Pose.REEL:
			_squash_speed -= 2.6 * calm
			pluck(0.7)
		_pluck = maxf(_pluck, 0.22 * calm)
		_trail += moved.length()
		if _trail > 11.0:
			_trail = 0.0
			view.debris.dust(at - moved.normalized() * 5.0, 1, DUST, -moved * 6.0, 5.0)
		return
	if MinerPainter.stands(sim):
		if _fallen > CELL * 0.75:
			var weight: float = clampf(_fallen / (CELL * 3.0), 0.35, 1.0)
			_squash_speed += 6.0 * weight * calm
			pluck(0.55 * weight)
			view.debris.dust(
				at + Vector2(0.0, 7.0), 2 + int(4.0 * weight), DUST, Vector2.UP * 9.0, 6.0
			)
		_fallen = 0.0
	elif moved.y > 0.0:
		_fallen += moved.y
	elif moved.y < 0.0:
		_fallen = 0.0


func _draw_miner(at: Vector2) -> void:
	if miner.lamp_on:
		# Warm pool of lamp light so he never disappears in the dark.
		var lamp: Vector2 = at + Vector2(4.0 * miner.flip, -6.0)
		LampGlow.draw(self, lamp, 18.0, Color(1.0, 0.83, 0.52, 0.2))
	miner.rim = 0.0 if sim.cell.y < 0 else 0.8
	miner.paint(self, at)


## Where the cable is clipped to the miner, in world units.
func hook_point(at: Vector2) -> Vector2:
	return at + miner.hook()


## The gauges go with the miner and are painted again only when they show something else.
func _show_gauges(at: Vector2) -> void:
	_gauges.visible = show_gauges and not sim.at_base() and sim.state != MineSim.State.LOST
	if not _gauges.visible:
		return
	_gauges.position = at + Vector2(0.0, -0.5)
	var shown: Vector3 = Vector3(
		snappedf(sim.air_fraction(), GAUGE_STEP), snappedf(1.0 - tension(), GAUGE_STEP), sim.heat
	)
	var alarmed: bool = shown.x < 0.4 or shown.y < 0.3
	var burns: bool = sim.heat > MineCable.WARM
	if shown != _gauges_show or alarmed or burns or sim.cable_cut != _gauges_cut:
		_gauges_show = shown
		_gauges_cut = sim.cable_cut
		_gauges.queue_redraw()


## Two small arcs around the miner: air on the left, cable left on the right.
func _draw_gauges() -> void:
	if sim == null:
		return
	var air: float = sim.air_fraction()
	var cable: float = 1.0 - tension()
	var air_alarm: float = clampf((0.4 - air) / 0.4, 0.0, 1.0)
	var cable_alarm: float = clampf((0.3 - cable) / 0.3, 0.0, 1.0)
	var pulse: float = 0.6 + 0.4 * sin(clock * 9.0)
	var radius: float = 12.5
	var center: Vector2 = Vector2.ZERO
	var back: Color = Color(0.0, 0.0, 0.0, 0.55)
	_gauges.draw_arc(center, radius, PI * 0.72, PI * 1.28, 16, back, 2.0, true)
	_gauges.draw_arc(center, radius, -PI * 0.28, PI * 0.28, 16, back, 2.0, true)
	var air_color: Color = Color("6fd3ff").lerp(Color("ff5340"), air_alarm)
	air_color.a = 0.65 + 0.35 * maxf(air_alarm * pulse, 0.3)
	var air_end: float = PI * (1.28 - 0.56 * air)
	_gauges.draw_arc(center, radius, air_end, PI * 1.28, 16, air_color, 1.2 + 1.3 * air_alarm, true)
	_draw_call(center, radius, PI, air_alarm, air_color)
	_gauges.draw_circle(center + Vector2.RIGHT.rotated(air_end) * radius, 1.0, air_color)
	var cable_color: Color = rope_color()
	cable_color.a = 0.65 + 0.35 * maxf(cable_alarm * pulse, 0.3)
	if not sim.cable_cut:
		var cable_end: float = PI * (0.28 - 0.56 * cable)
		var thick: float = 1.2 + 0.8 * cable_alarm
		_gauges.draw_arc(center, radius, cable_end, PI * 0.28, 16, cable_color, thick, true)
		_gauges.draw_circle(center + Vector2.RIGHT.rotated(cable_end) * radius, 1.0, cable_color)
	if sim.heat > MineCable.WARM and not sim.cable_cut:
		_draw_flames(center + Vector2(0.0, -radius - 1.0), sim.heat)


## Arcs that run outward from a gauge near the miner while it is in danger, like a shout.
func _draw_call(
	center: Vector2, radius: float, toward: float, strength: float, color: Color
) -> void:
	if strength < 0.25 or Juice.reduced_motion:
		return
	for ring: int in 2:
		var age: float = fposmod(clock * 1.1 + float(ring) * 0.5, 1.0)
		var tone: Color = Color(color, (1.0 - age) * strength)
		var wide: float = PI * (0.24 - 0.08 * age)
		_gauges.draw_arc(
			center, radius + 2.0 + age * 9.0, toward - wide, toward + wide, 12, tone, 1.4, true
		)


## Fire over the head of the miner while his cable is hot enough to burn, higher with the heat.
func _draw_flames(foot: Vector2, heat: float) -> void:
	var strength: float = clampf((heat - MineCable.WARM) / (1.0 - MineCable.WARM), 0.0, 1.0)
	for tongue: int in 7:
		var lean: float = float(tongue) - 3.0
		var flicker: float = (
			0.0 if Juice.reduced_motion else sin(clock * 13.0 + float(tongue) * 2.3)
		)
		var high: float = (5.0 + 9.0 * strength) * (1.0 - absf(lean) * 0.2) + flicker * 1.8
		var base: Vector2 = foot + Vector2(lean * 1.8, absf(lean) * 0.9)
		for layer: int in 3:
			var tone: Color = [Color("d8401a"), Color("ff9a2e"), Color("fff2b0")][layer]
			var part: float = high * (1.0 - 0.32 * float(layer))
			var wide: float = 2.0 if layer < 2 else 1.0
			_block(base - Vector2(0.0, part), Vector2(wide, part / ART), tone)


## A block of art pixels on their grid, from its upper left corner.
func _block(at: Vector2, block: Vector2, color: Color) -> void:
	_gauges.draw_rect(Rect2((at / ART).round() * ART, block.round() * ART), color)
