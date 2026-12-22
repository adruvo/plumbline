class_name MineMoments
extends Node2D
## The few seconds a player remembers, staged in the mine itself: a wave of light through the
## rock at a new layer, the two ends of a cut cable that whip apart, the light out of a chest,
## the vessels that tear off the heart, the breath of a miner who runs out of air. Reads the
## events of the sim and changes nothing in it. With reduced motion the camera stays where it
## is and nothing whips; with fewer flashes the light is faint.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
## Seconds a wave of light travels, and how far it gets, in world units.
const WAVE_SECONDS: float = 2.4
const WAVE_REACH: float = 460.0
## The cut cable: seconds until the upper end is gone and the lower one has faded.
const WHIP_SECONDS: float = 1.1
const LIMP_SECONDS: float = 2.4
const LIMP_STEP: float = 4.0
const LIMP_LINKS: int = 26
## How long the light of a chest plays before its card comes up.
const CHEST_SECONDS: float = 1.0
const RAYS: int = 9
## How near the camera comes, as a share of the zoom.
const NEAR_CHEST: float = 0.22
const NEAR_CUT: float = 0.12
const NEAR_DREAD: float = 0.16
const NEAR_LOST: float = 0.4
const NEAR_START: float = 0.5
const WIDE_LAYER: float = -0.1
## Name, first and last row, layer and tip of the layers that lie behind a hall.
const HALLS: Array[Array] = [
	["GAME_KILN", MineWorld.KILN_ROW, MineWorld.GATE_ROW, 3, "TIP_HEAT"],
	["GAME_VAULT", MineWorld.VAULT_ROW, MineWorld.LOCK_ROW, 4, "TIP_MAGNET"],
	["GAME_LIVING", MineWorld.LIVING_ROW, MineWorld.HEIGHT, 5, "TIP_LIVING"]
]

var sim: MineSim
var view: MineView
## 0 calm .. 1 the last breath, set by the mood.
var dread: float = 0.0
## The lamp is out for good.
var lost: bool = false

var _clock: float = 0.0
var _base_zoom: float = 0.0
var _near: float = 0.0
## A blow to the camera that dies down by itself, and how fast.
var _jolt: float = 0.0
var _jolt_fade: float = 1.0

var _wave_at: Vector2 = Vector2.ZERO
var _wave_color: Color = Color.WHITE
var _wave_power: float = 0.0
var _wave_age: float = INF
var _wave_seconds: float = WAVE_SECONDS

var _whips: Array[Whip] = []
var _limp: PackedVector2Array = PackedVector2Array()
var _limp_before: PackedVector2Array = PackedVector2Array()
var _limp_age: float = INF
var _spark_at: Vector2 = Vector2.ZERO
var _spark_age: float = INF

var _chest_at: Vector2 = Vector2.ZERO
var _chest_age: float = INF
var _chest_holds: PackedInt32Array = PackedInt32Array()

var _breath: float = 0.0
var _puffs: Array[Vector3] = []
var _topsoil: bool = false
var _halls_shown: Array[String] = []


## What tears: a line whose free end runs back to where it is still held.
class Whip:
	extends RefCounted
	var line: PackedVector2Array
	var length: float = 0.0
	var color: Color
	var wide: float = 1.2
	var age: float = 0.0
	## Springs back and comes to rest where it was, instead of being pulled away.
	var stays: bool = false

	func _init(points: PackedVector2Array, tone: Color, width: float) -> void:
		line = points
		color = tone
		wide = width
		for at: int in points.size() - 1:
			length += points[at].distance_to(points[at + 1])


## The first look at the first mine: close on him over the hatch, then the yard opens up.
func open_yard() -> void:
	_push_camera(NEAR_START, 0.42)
	_topsoil = true


## Call for every event of the sim, after the feedback has had it.
func handle(event: Vector4i, feedback: MineFeedback) -> void:
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * CELL
	match event.x:
		MineSim.Ev.CUT:
			cut(center)
			feedback.shake.add_trauma(0.35)
			Audio.play_sfx(&"whip")
		MineSim.Ev.STEP:
			if _topsoil and event.z == 1:
				_topsoil = false
				feedback.arrive(1)
			_enter_hall(event.z, feedback)
		MineSim.Ev.RELIC, MineSim.Ev.OFFER:
			if _chest_age > CHEST_SECONDS:
				var holds: PackedInt32Array = PackedInt32Array([event.w])
				chest(center, holds if event.x == MineSim.Ev.RELIC else sim.offer)
		MineSim.Ev.HEART_TAKEN:
			tear_heart(center)
			Audio.play_sfx(&"torn")
		MineSim.Ev.BEAT:
			if sim.carries_heart:
				wave(view.miner_position() * CELL, LivingView.HEART, 0.5 + 0.5 * sim.tension, 1.0)
		MineSim.Ev.STATION:
			wave(center, Palette.lamp(), 0.9)
		MineSim.Ev.WIN:
			wave(center, Color("ffb866"), 1.3)
			_push_camera(NEAR_CHEST, 0.5)


## The layers behind a hall say their name when he leaves the hall.
func _enter_hall(row: int, feedback: MineFeedback) -> void:
	for hall: Array in HALLS:
		var title: String = hall[0]
		var from: int = hall[1]
		var to: int = hall[2]
		if row <= from or row >= to or _halls_shown.has(title):
			continue
		_halls_shown.append(title)
		var layer: int = hall[3]
		var hint: String = hall[4]
		feedback.arrive(layer, title)
		feedback.tip.call(hint, &"")


## Light that runs through the rock from a point and shows what lies there as it passes.
func wave(at: Vector2, color: Color, power: float, seconds: float = WAVE_SECONDS) -> void:
	if Juice.fewer_flashes:
		power *= 0.3
	_wave_at = at
	_wave_color = color
	_wave_power = power
	_wave_seconds = seconds
	_wave_age = 0.0


## A new layer: its light goes out from him and the camera takes in more of it.
func arrive(color: Color) -> void:
	wave(view.miner_position() * CELL, color, 1.25)
	_push_camera(WIDE_LAYER, 0.5)
	Audio.play_sfx(&"arrival")


## The cable of the last frame parts at a point: the upper end whips back to the winch, the
## lower one falls down around him.
func cut(at: Vector2) -> void:
	_spark_at = at
	_spark_age = 0.0
	_push_camera(NEAR_CUT, 0.9)
	var line: PackedVector2Array = view.actors.last_line()
	if line.size() < 2:
		return
	var parted: int = 0
	for point: int in line.size():
		if line[point].distance_squared_to(at) < line[parted].distance_squared_to(at):
			parted = point
	_spark_at = line[parted]
	var color: Color = MineActors.cable_color(sim.cable)
	if parted > 0:
		var upper: Whip = Whip.new(line.slice(0, parted + 1), color, 1.3)
		upper.stays = sim.stump != null
		_whips.append(upper)
	_limp.clear()
	_lay_limp(line.slice(parted))
	_limp_before = _limp.duplicate()
	_limp_age = 0.0


## The loose end in links of one length, from the cut down to him.
func _lay_limp(line: PackedVector2Array) -> void:
	var left: float = 0.0
	for at: int in range(line.size() - 1, 0, -1):
		var long: float = line[at].distance_to(line[at - 1])
		while left < long and _limp.size() < LIMP_LINKS:
			_limp.append(line[at].lerp(line[at - 1], left / maxf(long, 0.001)))
			left += LIMP_STEP
		left -= long


## A chest opens: a shaft of light, and what was in it rises out of it.
func chest(at: Vector2, relics: PackedInt32Array) -> void:
	_chest_at = at
	_chest_age = 0.0
	_chest_holds = relics.duplicate()
	view.actors.cheer(2.6)
	wave(at, Palette.lamp(), 1.0)
	_push_camera(NEAR_CHEST, 0.55)
	Audio.play_sfx(&"chest")


## Seconds the card of a chest should wait for its light. None when nothing may move.
static func chest_wait() -> float:
	return 0.0 if Juice.reduced_motion or DevTools.force_automated else CHEST_SECONDS


## The vessels of the chamber let go of the heart.
func tear_heart(at: Vector2) -> void:
	for vessel: int in 6:
		var lean: float = float(vessel) - 2.5
		var line: PackedVector2Array = PackedVector2Array()
		for step: int in 13:
			var t: float = 1.0 - float(step) / 12.0
			line.append(at + Vector2(lean * lerpf(2.4, 19.0, t), lerpf(-14.0, -84.0, t)))
		_whips.append(Whip.new(line, LivingView.HEART_BODY, 3.4))
	view.actors.cheer(1.3)
	wave(at, LivingView.HEART, 1.5, 1.6)
	_push_camera(NEAR_CHEST, 0.5)


func _push_camera(amount: float, seconds_share: float) -> void:
	if Juice.reduced_motion:
		return
	_jolt = amount
	_jolt_fade = seconds_share


## True while the broken end still lashes about: it is drawn here until it hangs still.
func holds_stump() -> bool:
	return not _whips.is_empty() and _whips[0].stays


func is_quiet() -> bool:
	return _whips.is_empty() and _limp_age > LIMP_SECONDS and _wave_age > _wave_seconds


## Moves everything on. Called by the view before it places the camera.
func advance(delta: float) -> void:
	_clock += delta
	if _base_zoom <= 0.0:
		_base_zoom = view.zoom
	var wanted: float = NEAR_LOST if lost else NEAR_DREAD * dread
	if Juice.reduced_motion:
		wanted = 0.0
	_near = lerpf(_near, wanted, clampf(delta * (1.6 if lost else 1.0), 0.0, 1.0))
	_jolt = move_toward(_jolt, 0.0, delta * maxf(absf(_jolt), 0.02) * 2.6 * _jolt_fade)
	view.zoom = _base_zoom * (1.0 + _near + _jolt)
	_advance_wave(delta)
	_spark_age += delta
	_chest_age += delta
	for at: int in range(_whips.size() - 1, -1, -1):
		_whips[at].age += delta
		if _whips[at].age > WHIP_SECONDS:
			_whips.remove_at(at)
	_limp_age += delta
	if _limp_age < LIMP_SECONDS and not Juice.reduced_motion:
		_fall_limp(minf(delta, 0.03))
	_breathe(delta)
	queue_redraw()


func _advance_wave(delta: float) -> void:
	_wave_age += delta
	var share: float = clampf(_wave_age / _wave_seconds, 0.0, 1.0)
	var power: float = _wave_power * (1.0 - share) * (1.0 - share)
	if Juice.reduced_motion:
		# The rock lights up as a whole and goes dark again.
		share = 1.0
		power *= 0.4
	var out: float = 1.0 - (1.0 - share) * (1.0 - share)
	view.show_wave(_wave_at, out * WAVE_REACH, _wave_color, power)


## A chain of links that falls, bends and comes to rest on the rock.
func _fall_limp(delta: float) -> void:
	for at: int in range(1, _limp.size()):
		var now: Vector2 = _limp[at]
		var next: Vector2 = (
			now + (now - _limp_before[at]) * 0.97 + Vector2(0.0, 340.0 * delta * delta)
		)
		_limp_before[at] = now
		_limp[at] = now if _in_rock(next) else next
	if _limp.is_empty():
		return
	_limp[0] = view.actors.hook_point(view.miner_position() * CELL)
	for pass_number: int in 3:
		for at: int in range(1, _limp.size()):
			var way: Vector2 = _limp[at] - _limp[at - 1]
			var long: float = maxf(way.length(), 0.001)
			var pulled: Vector2 = _limp[at - 1] + way / long * minf(long, LIMP_STEP)
			if not _in_rock(pulled):
				_limp[at] = pulled
	# A link that hangs on a corner comes loose and jumps to its neighbour: the line may
	# neither stretch nor cross the rock.
	for at: int in range(1, _limp.size()):
		var link: Vector2 = _limp[at] - _limp[at - 1]
		if link.length() > LIMP_STEP * 1.6 or _in_rock(_limp[at - 1] + link * 0.5):
			_limp[at] = _limp[at - 1] + Vector2(0.4 if at % 2 == 0 else -0.4, 0.2)
			_limp_before[at] = _limp[at]


func _in_rock(at: Vector2) -> bool:
	return sim.world.is_solid(floori(at.x / CELL), floori(at.y / CELL))


## Short of air he pants: a white puff with every breath, faster the less there is.
func _breathe(delta: float) -> void:
	for at: int in range(_puffs.size() - 1, -1, -1):
		_puffs[at].z += delta
		if _puffs[at].z > 0.9:
			_puffs.remove_at(at)
	if dread < 0.15 or lost:
		return
	_breath -= delta
	if _breath <= 0.0:
		_breath = lerpf(1.3, 0.5, dread)
		var mouth: Vector2 = view.miner_position() * CELL
		var way: float = view.actors.miner.flip
		for puff: int in 3:
			_puffs.append(Vector3(mouth.x + way * (4.0 + float(puff)), mouth.y - 3.0, -0.07 * puff))


func _draw() -> void:
	if sim == null or view == null:
		return
	for whip: Whip in _whips:
		_draw_whip(whip)
	_draw_limp()
	_draw_spark()
	_draw_chest()
	var way: float = view.actors.miner.flip
	for puff: Vector3 in _puffs:
		if puff.z < 0.0:
			continue
		var side: float = roundf(1.0 + puff.z * 4.0)
		var spot: Vector2 = Vector2(puff.x + way * puff.z * 9.0, puff.y - puff.z * 7.0)
		_block(spot, side, Color(0.86, 0.93, 1.0, 0.6 * (1.0 - puff.z / 0.9)))


## The free end runs home along its own path and lashes about on the way.
func _draw_whip(whip: Whip) -> void:
	var share: float = whip.age / WHIP_SECONDS
	var left: float = whip.length * (1.0 - share * share * 0.96)
	var fade: float = 1.0 - smoothstep(0.75, 1.0, share)
	if whip.stays:
		# It jumps back up its path and swings down again, less every time.
		var spring: float = (
			absf(cos(share * PI * 3.5)) * exp(-share * 3.2) * minf(share * 18.0, 1.0)
		)
		left = whip.length - minf(whip.length * 0.8, 95.0) * spring
		fade = 1.0
	if Juice.reduced_motion:
		left = whip.length
		fade = 1.0 - share
	var points: PackedVector2Array = PackedVector2Array()
	var gone: float = 0.0
	for at: int in whip.line.size() - 1:
		var from: Vector2 = whip.line[at]
		var to: Vector2 = whip.line[at + 1]
		var long: float = from.distance_to(to)
		var side: Vector2 = (to - from).orthogonal().normalized()
		var steps: int = maxi(int(long / 4.0), 1)
		for step: int in steps:
			var along: float = gone + long * float(step) / float(steps)
			if along > left:
				break
			# The lash is widest at the free end and runs up the line.
			var loose: float = clampf(1.0 - (left - along) / 90.0, 0.0, 1.0)
			var swing: float = sin(along * 0.12 + whip.age * 34.0) * loose * loose * 11.0
			swing *= 0.0 if Juice.reduced_motion else minf(share * 6.0, 1.0)
			swing *= 1.0 - share if whip.stays else 1.0
			points.append(from.lerp(to, float(step) / float(steps)) + side * swing)
		gone += long
	if points.size() < 2:
		return
	draw_polyline(points, Color(0.02, 0.02, 0.03, 0.85 * fade), whip.wide + 1.4)
	draw_polyline(points, Color(whip.color, fade), whip.wide)
	var hot: Color = Color(1.0, 0.95, 0.8, fade * (1.0 - share))
	_block(points[points.size() - 1], 2.0, hot)


func _draw_limp() -> void:
	if _limp_age > LIMP_SECONDS or _limp.size() < 2:
		return
	var fade: float = 1.0 - smoothstep(LIMP_SECONDS * 0.6, LIMP_SECONDS, _limp_age)
	var color: Color = MineActors.cable_color(sim.cable)
	# The middles of the links: a rope has no spikes where two links fold.
	var soft: PackedVector2Array = PackedVector2Array([_limp[0]])
	for at: int in _limp.size() - 1:
		soft.append(_limp[at].lerp(_limp[at + 1], 0.25))
		soft.append(_limp[at].lerp(_limp[at + 1], 0.75))
	draw_polyline(soft, Color(0.02, 0.02, 0.03, 0.85 * fade), 2.6)
	draw_polyline(soft, Color(color, fade), 1.2)


## Where the cable parted: a white star that is gone in a blink.
func _draw_spark() -> void:
	if _spark_age > 0.32:
		return
	var share: float = _spark_age / 0.32
	var power: float = 0.35 if Juice.fewer_flashes else 1.0
	LampGlow.draw(self, _spark_at, 60.0 * (1.0 - share), Color(1.0, 0.75, 0.5, 0.8 * power))
	for ray: int in 8:
		var way: Vector2 = Vector2.from_angle(float(ray) * PI / 4.0 + 0.2)
		var far: float = (26.0 if ray % 2 == 0 else 14.0) * (0.4 + share)
		var from: Vector2 = _spark_at + way * far * share
		draw_line(from, _spark_at + way * far, Color(1.0, 0.95, 0.8, (1.0 - share) * power), 1.6)


## Rays that turn slowly out of the chest, a column of light and what rises in it.
func _draw_chest() -> void:
	var span: float = CHEST_SECONDS + 0.5
	if _chest_age > span or _chest_holds.is_empty():
		return
	var open: float = smoothstep(0.0, 0.35, _chest_age)
	var fade: float = 1.0 - smoothstep(CHEST_SECONDS, span, _chest_age)
	var gold: Color = Palette.lamp()
	var dim: float = 0.4 if Juice.fewer_flashes else 1.0
	for ray: int in RAYS:
		var angle: float = TAU * float(ray) / float(RAYS)
		angle += 0.0 if Juice.reduced_motion else _clock * 0.5
		var far: float = (74.0 if ray % 2 == 0 else 52.0) * open
		var left: Vector2 = _chest_at + Vector2.from_angle(angle - 0.11) * far
		var right: Vector2 = _chest_at + Vector2.from_angle(angle + 0.11) * far
		if far < 1.0:
			break
		var clear: Color = Color(gold, 0.0)
		draw_polygon(
			PackedVector2Array([_chest_at, left, right]),
			PackedColorArray([Color(gold, 0.5 * fade * dim), clear, clear])
		)
	LampGlow.draw(self, _chest_at, 58.0 * open, Color(gold, 0.55 * fade * dim))
	var rise: float = 1.0 - pow(1.0 - clampf((_chest_age - 0.12) / 0.6, 0.0, 1.0), 3.0)
	for at: int in _chest_holds.size():
		var apart: float = (float(at) - float(_chest_holds.size() - 1) * 0.5) * 26.0 * rise
		var picture: Texture2D = Emblem.relic(_chest_holds[at])
		var side: float = lerpf(5.0, 21.0, rise)
		var middle: Vector2 = _chest_at + Vector2(apart, -38.0 * rise)
		LampGlow.draw(self, middle, 18.0 * rise, Color(1.0, 0.95, 0.75, 0.6 * fade * dim))
		var box: Rect2 = Rect2(middle - Vector2(side, side) * 0.5, Vector2(side, side))
		draw_texture_rect(picture, box, false, Color(1.0, 1.0, 1.0, fade))


func _block(at: Vector2, side: float, color: Color) -> void:
	var corner: Vector2 = (at / ART - Vector2(side, side) * 0.5).round() * ART
	draw_rect(Rect2(corner, Vector2(side, side) * ART), color)
