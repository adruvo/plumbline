class_name MineMoments
extends Node2D
## The few seconds a player remembers, staged in the mine itself: a wave of light through the
## rock at a new layer, the two ends of a cut cable that whip apart, the light out of a chest,
## the vessels that tear off the heart, the breath of a miner who runs out of air. Reads the
## events of the sim and changes nothing in it. With reduced motion the camera stays where it
## is and nothing whips; with fewer flashes the light is faint.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
## Share of a wave's light that is shown.
const CALM: float = 0.35
## Seconds a wave of light travels, and how far it gets, in world units.
const WAVE_SECONDS: float = 2.4
const WAVE_REACH: float = 460.0
## Seconds until a line that is pulled away is gone.
const WHIP_SECONDS: float = 1.1
## The cable that hangs from the miner after a cut: seconds until he takes it in, links he
## takes in per second, and links that stay and dangle from his harness.
const LIMP_SECONDS: float = 3.2
const LIMP_PACE: float = 26.0
const LIMP_KEEP: int = 7
## How hard the ends jump apart, in world units a second.
const LASH: float = 330.0
## Tiles from which he takes the broken end to tie it.
const TAKE_REACH: int = 3
## How long the light of a chest plays before its card comes up.
const CHEST_SECONDS: float = 1.0
const RAYS: int = 9
## How near the camera is, as a share of the zoom: when the lamp is out for good, and in the
## very first picture. While he plays it only follows him, see ScreenShake.
const NEAR_LOST: float = 0.4
const NEAR_START: float = 0.5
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
## What is left of the first look at the yard.
var _opening: float = 0.0

var _wave_at: Vector2 = Vector2.ZERO
var _wave_color: Color = Color.WHITE
var _wave_power: float = 0.0
var _wave_age: float = INF
var _wave_seconds: float = WAVE_SECONDS

var _whips: Array[Whip] = []
## What hangs from the miner after a cut, and what hangs from the winch when it can be spliced.
var _limp: LooseCable
var _limp_age: float = INF
var _limp_line: LooseLine = LooseLine.new()
var _was_drawing: bool = false
var _taken: float = 0.0
var _hanging: LooseCable
var _hanging_from: CableRope
## Where he was when it broke: only when he comes back for it does he take the end.
var _broke_at: Vector2i = Vector2i.ZERO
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

	func _init(points: PackedVector2Array, tone: Color, width: float) -> void:
		line = points
		color = tone
		wide = width
		for at: int in points.size() - 1:
			length += points[at].distance_to(points[at + 1])


func _init() -> void:
	add_child(_limp_line)


## The first look at the first mine: close on him over the hatch, then the yard opens up.
func open_yard() -> void:
	_opening = 0.0 if Juice.reduced_motion else NEAR_START
	_topsoil = true


## Call for every event of the sim, after the feedback has had it.
func handle(event: Vector4i, feedback: MineFeedback) -> void:
	view.first.handle(event, feedback)
	view.tales.handle(event, feedback)
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * CELL
	match event.x:
		MineSim.Ev.HUNTER, MineSim.Ev.STITCH:
			view.hunter.handle(event, feedback)
		MineSim.Ev.CUT:
			cut(center)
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
				wave(view.miner_position() * CELL, LivingView.HEART, 0.3 + 0.4 * sim.tension, 1.0)
		MineSim.Ev.SURFACE:
			if sim.log.was_narrow():
				_breathe_out(center, feedback)
		MineSim.Ev.STATION:
			wave(center, Palette.lamp(), 0.9)
		MineSim.Ev.WIN:
			wave(center, Color("ffb866"), 1.3)


## Home with the last of his air: he gets to know how near it was.
func _breathe_out(center: Vector2, feedback: MineFeedback) -> void:
	var seconds: int = ceili(
		sim.log.home_air * sim.gear.air_ticks / float(Loadout.TICKS_PER_SECOND)
	)
	var words: String = tr("GAME_CLOSE").format({"seconds": seconds})
	feedback.say(center - Vector2(0.0, 22.0), words, Palette.gold())
	Audio.play_sfx_pitched(&"splice", 1.2, -2.0)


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
	# Faint: it covers most of the picture on its way.
	power *= 0.15 if Juice.fewer_flashes else CALM
	_wave_at = at
	_wave_color = color
	_wave_power = power
	_wave_seconds = seconds
	_wave_age = 0.0


## A new layer: its light goes out from him.
func arrive(color: Color) -> void:
	wave(view.miner_position() * CELL, color, 1.25)
	Audio.play_sfx(&"arrival")


## The cable of the last frame parts at a point. The upper end runs home into the winch, or it
## stays and hangs down when it can be spliced; the lower one falls down around him.
func cut(at: Vector2) -> void:
	_spark_at = at
	_spark_age = 0.0
	var line: PackedVector2Array = view.actors.last_line()
	if line.size() < 2:
		return
	if sim.stump != null:
		# The sim knows where it broke: up to there it hangs from the winch.
		at = stump_end()
	var parted: int = 0
	for point: int in line.size():
		if line[point].distance_squared_to(at) <= line[parted].distance_squared_to(at):
			parted = point
	_spark_at = line[parted]
	if sim.stump == null and parted > 0:
		var color: Color = MineActors.cable_color(sim.cable)
		_whips.append(Whip.new(line.slice(0, parted + 1), color, 1.3))
	_hold_stump(LASH)
	_limp = null
	_limp_age = 0.0
	if parted < line.size() - 1:
		var lower: PackedVector2Array = line.slice(parted)
		lower.reverse()
		_limp = LooseCable.new(lower, sim.world)
		_limp.lash(LASH)


## The end that hangs from the winch, as long as the sim keeps one.
func _hold_stump(speed: float) -> void:
	if sim.stump == _hanging_from:
		return
	_hanging_from = sim.stump
	_hanging = null
	if sim.stump == null or Juice.reduced_motion:
		return
	var line: PackedVector2Array = sim.stump.polyline()
	for point: int in line.size():
		line[point] *= CELL
	_hanging = LooseCable.new(line, sim.world)
	_broke_at = sim.cell
	if speed > 0.0:
		_hanging.lash(speed)


## Where it can be tied: the rules want him there, wherever the loose end lies.
func stump_end() -> Vector2:
	return sim.stump.polyline()[-1] * CELL


## The broken end that hangs from the winch: taut down to the last bends, loose from there.
func stump_line() -> PackedVector2Array:
	var line: PackedVector2Array = sim.stump.polyline()
	for point: int in line.size():
		line[point] *= CELL
	if _hanging == null:
		return line
	var loose: PackedVector2Array = _hanging.line()
	var left: float = float(LooseCable.MOST) * LooseCable.LINK
	for point: int in range(line.size() - 1, 0, -1):
		left -= line[point].distance_to(line[point - 1])
		if left <= 0.0:
			var above: PackedVector2Array = line.slice(0, point)
			above.append_array(loose)
			return above
	return loose


## A chest opens: a shaft of light, and what was in it rises out of it.
func chest(at: Vector2, relics: PackedInt32Array) -> void:
	_chest_at = at
	_chest_age = 0.0
	_chest_holds = relics.duplicate()
	view.actors.cheer(2.6)
	wave(at, Palette.lamp(), 1.0)
	Audio.play_sfx(&"chest")


## Seconds the card of a chest should wait for its light. None when nothing may move.
static func chest_wait() -> float:
	return 0.0 if Juice.reduced_motion or DevTools.force_automated else CHEST_SECONDS


## The vessels of the chamber let go of the heart.
func tear_heart(at: Vector2) -> void:
	var corner: Vector2 = view.heart_room.heart_spot() - HeartRoomArt.HEART * HeartRoom.ART
	var nature: int = sim.world.nature
	var vein: Color = ChamberLook.ramp(ChamberLook.VESSELS[nature])[2]
	for vessel: PackedVector2Array in HeartRoomArt.vessels_of(nature):
		var line: PackedVector2Array = PackedVector2Array()
		for step: int in 13:
			var spot: Vector2 = HeartRoomArt.along(vessel, float(step) / 12.0)
			line.append(corner + spot * HeartRoom.ART)
		_whips.append(Whip.new(line, vein, 3.4))
	view.actors.cheer(1.3)
	wave(at, LivingView.HEART, 1.5, 1.6)


## True while anything of it is on screen.
func _is_drawing() -> bool:
	return (
		not _whips.is_empty()
		or not _puffs.is_empty()
		or _spark_age <= 0.32
		or _chest_age <= CHEST_SECONDS + 0.5
	)


## Counts how often the end on the winch moved, see LooseLine.
func stump_moves() -> int:
	return 0 if _hanging == null else _hanging.moves


func is_quiet() -> bool:
	return _whips.is_empty() and _limp_age > LIMP_SECONDS and _wave_age > _wave_seconds


## Moves everything on. Called by the view before it places the camera.
func advance(delta: float) -> void:
	_clock += delta
	if _base_zoom <= 0.0:
		_base_zoom = view.zoom
	var wanted: float = NEAR_LOST if lost and not Juice.reduced_motion else 0.0
	_near = lerpf(_near, wanted, clampf(delta * 1.6, 0.0, 1.0))
	_opening = move_toward(_opening, 0.0, delta * maxf(_opening, 0.02) * 1.1)
	view.zoom = _base_zoom * (1.0 + _near + _opening)
	_advance_wave(delta)
	_spark_age += delta
	_chest_age += delta
	for at: int in range(_whips.size() - 1, -1, -1):
		_whips[at].age += delta
		if _whips[at].age > WHIP_SECONDS:
			_whips.remove_at(at)
	_hold_stump(0.0)
	if _hanging != null:
		if sim.cell != _broke_at:
			_broke_at = Vector2i.MAX
			if (sim.cell - sim.stump.end_cell()).length_squared() <= TAKE_REACH * TAKE_REACH:
				_hanging.pull_to(stump_end())
		_hanging.advance(delta, _hanging.links[0])
	_advance_limp(delta)
	_breathe(delta)
	_limp_line.show_line(
		_limp,
		0 if _limp == null else _limp.moves,
		sim.cable,
		func() -> PackedVector2Array: return _limp.line()
	)
	var busy: bool = _is_drawing()
	if busy or _was_drawing:
		queue_redraw()
	_was_drawing = busy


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


## What hangs from him falls and settles, then he takes it in but for a short end.
func _advance_limp(delta: float) -> void:
	_limp_age += delta
	if _limp == null:
		return
	if not sim.cable_cut and _limp_age > LIMP_SECONDS or Juice.reduced_motion:
		_limp = null
		return
	if _limp_age > LIMP_SECONDS:
		_taken += delta * LIMP_PACE
		while _taken >= 1.0:
			_taken -= 1.0
			_limp.take_in(LIMP_KEEP)
	_limp.advance(delta, view.actors.hook_point(view.miner_position() * CELL))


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
			points.append(from.lerp(to, float(step) / float(steps)) + side * swing)
		gone += long
	if points.size() < 2:
		return
	draw_polyline(points, Color(0.02, 0.02, 0.03, 0.85 * fade), whip.wide + 1.4)
	draw_polyline(points, Color(whip.color, fade), whip.wide)
	var hot: Color = Color(1.0, 0.95, 0.8, fade * (1.0 - share))
	_block(points[points.size() - 1], 2.0, hot)


## A slack cable looks like the taut one, only without its pull. lit: 1 in full light.
static func draw_loose(on: CanvasItem, line: PackedVector2Array, cable: int, lit: float) -> void:
	if line.size() < 2:
		return
	var colors: PackedColorArray = PackedColorArray()
	colors.resize(line.size())
	colors.fill(MineActors.cable_color(cable).darkened(0.12 + 0.3 * (1.0 - lit)))
	RopePainter.paint(on, cable, line, colors)
	# Loose threads where it tore.
	var tip: Vector2 = line[-1]
	var way: Vector2 = (tip - line[-2]).normalized()
	for thread: int in 3:
		var lean: Vector2 = way.rotated((float(thread) - 1.0) * 0.6) * 3.0
		on.draw_line(tip, tip + lean, colors[0].lightened(0.25), 0.6)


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


## Rays that turn slowly out of the chest. Painted by what lies behind the miner: he stands in
## front of the light, and his face can be read.
func paint_chest_light(on: CanvasItem) -> void:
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
		on.draw_polygon(
			PackedVector2Array([_chest_at, left, right]),
			PackedColorArray([Color(gold, 0.5 * fade * dim), clear, clear])
		)
	LampGlow.draw(on, _chest_at, 58.0 * open, Color(gold, 0.55 * fade * dim))


## What was in it rises out of the light, over everything.
func _draw_chest() -> void:
	var span: float = CHEST_SECONDS + 0.5
	if _chest_age > span or _chest_holds.is_empty():
		return
	var fade: float = 1.0 - smoothstep(CHEST_SECONDS, span, _chest_age)
	var dim: float = 0.4 if Juice.fewer_flashes else 1.0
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
