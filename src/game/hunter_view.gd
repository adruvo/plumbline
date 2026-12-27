class_name HunterView
extends Node2D
## The beasts that hear the drill, see MineHunter and HunterPack. The rock is dark, so each is told
## by its light, by the crumbs it pushes out of its way and by a sign of its own, see HunterMarks.
## When it gets ready it stands still, opens up and a mark stands over it; then it is seen at the
## cable, doing what it does.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const REACH: float = 18.0
## Seconds the crumbs of its burrow lie in the picture, and how many a tile leaves.
const TRAIL_SECONDS: float = 1.5
const CRUMBS: int = 5
const MARK: Color = Color("ffe38a")
## Tiles from the open shaft at which the mole is given away by dust.
const DUST_REACH: int = 4
## Seconds between two sounds of what holds on, and until a stitch is drawn tight.
const WORK_SECONDS: float = 1.5
const TIGHT_SECONDS: float = 0.7
## Tiles the cable stays warm behind the salamander.
const WARM: int = 7
## Tiles over the miner from which the camera looks up to it, and how far it does.
const RAISE_FROM: float = 1.8
const RAISE_MOST: float = 3.0
## Its middle over the bend that it holds.
const CLAWS: Vector2 = Vector2(0.0, -7.0)


## What the picture remembers of one of them.
class Trace:
	extends RefCounted

	var beast: MineHunter
	## Crumbs as (x, y, age).
	var crumbs: Array[Vector3] = []
	var warm: Array[Vector2i] = []
	var last: Vector2i = Vector2i(-9, -9)
	var flip: float = 1.0
	var worked: float = 0.0


var sim: MineSim
var view: MineView
var clock: float = 0.0

var _traces: Array[Trace] = [Trace.new(), Trace.new()]
var _tight: Dictionary[int, float] = {}
var _was_drawn: bool = false


func _exit_tree() -> void:
	HunterArt.finish()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Call for every event HUNTER and STITCH, after the feedback has had it.
func handle(event: Vector4i, feedback: MineFeedback) -> void:
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * CELL
	if event.x == MineSim.Ev.STITCH:
		_sound(&"stitch_torn", center, randf_range(0.92, 1.08), 0.0)
		view.fx.burst(center, HunterMarks.THREAD, 12, 60.0, 0.5, 0.6)
		return
	var kind: int = clampi(MineHunter.kind_of(event.w), 1, HunterArt.COUNT)
	var id: String = HunterTable.id_of(kind)
	var glow: Color = HunterArt.GLOW[kind - 1]
	match MineHunter.sign_of(event.w):
		MineHunter.Sign.WAKE:
			_sound(StringName("wake_%s" % id), center, 1.0, 0.0)
			if RigPrey.is_after_a_line(sim, kind):
				feedback.tip.call("TIP_HUNTER_LINE", &"")
			else:
				feedback.say(center, "GAME_HEARD", glow)
				feedback.tip.call("TIP_%s" % id.to_upper(), &"")
			view.moments.wave(center, glow, 0.5, 1.1)
		MineHunter.Sign.CALM:
			feedback.say(center, "GAME_LOST_YOU", Palette.ACCENT_BRIGHT)
		MineHunter.Sign.LUNGE:
			_sound(&"hunter_ready", center, 1.2 - 0.08 * float(kind), 0.0)
		MineHunter.Sign.BITE:
			_sound(&"hunter_bite", center, 1.0, 2.0)
			_sound(StringName("work_%s" % id), center, 1.0, 1.0)
			feedback.say(center, "GAME_HELD_%s" % id.to_upper(), Palette.negative())
			view.actors.pluck(1.0)
			view.fx.burst(center, MineActors.cable_color(sim.cable), 14, 70.0, 0.6, 0.6)
		MineHunter.Sign.STIR:
			_sound(StringName("work_%s" % id), center, randf_range(0.92, 1.08), -2.0)
			view.actors.pluck(0.35)
		MineHunter.Sign.GONE:
			feedback.say(center, "GAME_LET_GO", Palette.ACCENT_BRIGHT)
		MineHunter.Sign.FENDED:
			_sound(&"hunter_hurt", center, 1.15, 0.0)
			feedback.say(center, "GAME_FENDED", Palette.ACCENT_BRIGHT)
			view.actors.bite()
			view.fx.burst(center, glow, 18, 95.0, 0.4, 0.5)
		MineHunter.Sign.SLAIN:
			_sound(&"hunter_hurt", center, 0.75, 2.0)
			feedback.say(center, "GAME_SLAIN", Palette.gold())
			view.fx.burst(center, glow, 34, 120.0, 0.5, 0.9)
			view.moments.wave(center, glow, 0.8, 1.4)


func _sound(sound: StringName, center: Vector2, pitch: float, volume_db: float) -> void:
	var away: float = center.distance_to(view.miner_position() * CELL) / CELL
	Audio.play_sfx_pitched(sound, pitch, volume_db - away * 0.8)


func advance(now: float) -> void:
	var delta: float = clampf(now - clock, 0.0, 0.1)
	clock = now
	_traces[0].beast = sim.tales.hunter
	_traces[1].beast = sim.tales.rival
	var draws: bool = _tighten(delta)
	for trace: Trace in _traces:
		for at: int in range(trace.crumbs.size() - 1, -1, -1):
			trace.crumbs[at].z += delta
			if trace.crumbs[at].z > TRAIL_SECONDS:
				trace.crumbs.remove_at(at)
		var about: bool = trace.beast.is_about()
		if about and trace.beast.at != trace.last:
			_step(trace)
		if trace.beast.mood != MineHunter.Mood.HOLD:
			trace.warm.clear()
		elif trace.beast.kind != HunterTable.Kind.EEL:
			_work(trace, delta)
		draws = draws or trace.beast.hunts()
		draws = draws or ((about or not trace.crumbs.is_empty()) and _is_near(trace.beast.at))
	view.raise = _raise()
	if draws or _was_drawn:
		queue_redraw()
	_was_drawn = draws


## Tiles the picture has to rise so that what holds the cable a little over it comes into view.
func _raise() -> float:
	var most: float = 0.0
	for trace: Trace in _traces:
		if trace.beast.mood in [MineHunter.Mood.LUNGE, MineHunter.Mood.HOLD]:
			var over: float = view.miner_position().y - float(trace.beast.at.y)
			if over > RAISE_FROM and over < RAISE_FROM + RAISE_MOST * 2.0:
				most = clampf(over - RAISE_FROM, most, RAISE_MOST)
	return most


func _is_near(cell: Vector2i) -> bool:
	return Vector2(cell).distance_to(view.camera / CELL) <= REACH


## The stitches that are there, and how tight each is by now. True when there are any.
func _tighten(delta: float) -> bool:
	var there: Dictionary[int, bool] = sim.tales.stitches
	if there.is_empty():
		_tight.clear()
		return false
	for key: int in there:
		var before: float = _tight.get(key, 0.0)
		_tight[key] = minf(before + delta / TIGHT_SECONDS, 1.0)
	return true


## What holds on is heard now and then, whatever the camera shows.
func _work(trace: Trace, delta: float) -> void:
	trace.worked += delta
	if trace.worked < WORK_SECONDS or trace.beast.kind == HunterTable.Kind.WARDEN:
		return
	trace.worked = 0.0
	var center: Vector2 = trace.beast.place(0.0) * CELL
	var id: String = HunterTable.id_of(trace.beast.kind)
	_sound(StringName("work_%s" % id), center, randf_range(0.92, 1.08), -5.0)


## It pushed into the next tile: crumbs fly, and it can be heard.
func _step(trace: Trace) -> void:
	var beast: MineHunter = trace.beast
	var way: Vector2i = beast.at - trace.last
	trace.last = beast.at
	if way.x != 0 and absi(way.x) < 3:
		trace.flip = float(signi(way.x))
	if beast.mood == MineHunter.Mood.SLEEP:
		return
	if beast.mood == MineHunter.Mood.HOLD:
		trace.warm.push_front(beast.at)
		if trace.warm.size() > WARM:
			trace.warm.pop_back()
		return
	if beast.kind == HunterTable.Kind.EEL:
		return
	var middle: Vector2 = (Vector2(beast.from) + Vector2(0.5, 0.5)) * CELL
	if beast.kind == HunterTable.Kind.MOLE or sim.world.is_solid(beast.at.x, beast.at.y):
		_sound(&"hunter_dig", middle, randf_range(0.85, 1.15), -9.0)
	for crumb: int in CRUMBS:
		var spot: Vector2 = middle + Vector2(randf_range(-7.0, 7.0), randf_range(-6.0, 7.0))
		trace.crumbs.append(Vector3(spot.x, spot.y, randf_range(0.0, 0.3)))


func _draw() -> void:
	if sim == null or not _was_drawn:
		return
	for key: int in sim.tales.stitches:
		var cell: Vector2i = MineWorld.cell_of(key)
		if _is_near(cell):
			var tight: float = _tight.get(key, 1.0)
			HunterMarks.stitch(self, cell, tight, HunterArt.GLOW[HunterTable.Kind.WARDEN - 1])
	var stands: PackedVector2Array = PackedVector2Array()
	for trace: Trace in _traces:
		if trace.beast == null:
			continue
		for crumb: Vector3 in trace.crumbs:
			var share: float = crumb.z / TRAIL_SECONDS
			var tone: Color = Color(0.72, 0.62, 0.54, 0.75 * (1.0 - share))
			var side: float = 2.0 if crumb.z < 0.6 else 1.0
			var spot: Vector2 = Vector2(crumb.x, crumb.y + share * share * 3.0)
			HunterMarks.block(self, spot, Vector2(side, side), tone)
		if trace.beast.is_about() and _is_near(trace.beast.at):
			_draw_it(trace)
		if trace.beast.hunts():
			var place: Vector2 = trace.beast.place(view.alpha) * CELL
			var stand: Vector2 = HunterBadge.stand(view.fx, place, _others(trace, stands))
			stands.append(stand)
			if stand != place:
				HunterBadge.draw(self, stand, trace.beast, place)


## What the plate of this one may not cover: the miner, the hitches of his lines, the
## other beasts and their plates.
func _others(own: Trace, stands: PackedVector2Array) -> PackedVector2Array:
	var places: PackedVector2Array = stands.duplicate()
	places.append((view.miner_position() + Vector2(0.5, 0.5)) * CELL)
	for trace: Trace in _traces:
		if trace != own and trace.beast != null and trace.beast.is_about():
			places.append(trace.beast.place(view.alpha) * CELL)
	for line: FixedLine in sim.rigging.lines:
		if _is_near(line.hitch()):
			places.append((Vector2(line.hitch()) + Vector2(0.5, 0.5)) * CELL)
	return places


func _draw_it(trace: Trace) -> void:
	var beast: MineHunter = trace.beast
	var glow: Color = HunterArt.GLOW[beast.kind - 1]
	var place: Vector2 = beast.place(view.alpha) * CELL
	var lit: float = float(sim.light.light_at(beast.at.x, beast.at.y)) / 255.0
	if beast.kind == HunterTable.Kind.EEL:
		_draw_rings(beast, place, trace.flip, glow)
	match beast.mood:
		MineHunter.Mood.SLEEP:
			# Asleep in its den: a faint breath of light, and the body where the lamp falls on it.
			var breath: float = 0.5 + 0.5 * sin(clock * 1.6)
			LampGlow.draw(self, place, 24.0, Color(glow, 0.16 + 0.08 * breath))
			if lit > 0.05:
				var shows: float = clampf(lit * 1.6, 0.0, 1.0)
				_stamp(trace, 0, place, Color(Color.WHITE.darkened(0.3), shows))
		MineHunter.Mood.LUNGE:
			LampGlow.draw(self, place, 46.0, Color(glow, 0.46))
			_draw_ready(trace, place, lit)
		MineHunter.Mood.HOLD:
			_draw_hold(trace, place, glow)
		_:
			if beast.kind == HunterTable.Kind.MOLE:
				_draw_dust(beast)
			LampGlow.draw(self, place, 38.0, Color(glow, 0.36))
			var walk: int = int(clock * 7.0) % HunterArt.WALKS
			_stamp(trace, walk, place, Color.WHITE.darkened(0.1 * (1.0 - lit)))


func _draw_ready(trace: Trace, place: Vector2, lit: float) -> void:
	var beast: MineHunter = trace.beast
	var goal: Vector2i = beast.habit.goal(sim, beast)
	if goal != MineHunter.NOWHERE and beast.gap_to(goal) <= 2:
		if goal.x != beast.at.x:
			trace.flip = float(signi(goal.x - beast.at.x))
		# It creeps up a little until it takes hold.
		var push: float = 1.0 - float(beast.left) / float(maxi(beast.total, 1))
		place += Vector2(goal - beast.at) * CELL * (0.32 * push * push - 0.06)
	_stamp(trace, HunterArt.STRIKE, place, Color.WHITE.darkened(0.1 * (1.0 - lit)))
	var top: Vector2 = place + Vector2(0.0, -23.0)
	HunterMarks.block(self, top + Vector2(-1.5, -1.0) * ART, Vector2(5, 11), PixelCanvas.OUTLINE)
	HunterMarks.block(self, top + Vector2(-0.5, 0.0) * ART, Vector2(3, 5), MARK)
	HunterMarks.block(self, top + Vector2(-0.5, 6.5) * ART, Vector2(3, 3), MARK)


## At the cable, doing what it does.
func _draw_hold(trace: Trace, place: Vector2, glow: Color) -> void:
	var beast: MineHunter = trace.beast
	var frame: int = HunterArt.HOLD + int(clock * 3.0) % HunterArt.HOLDS
	if beast.kind == HunterTable.Kind.SALAMANDER:
		HunterMarks.embers(self, trace.warm, clock)
	LampGlow.draw(self, place, 44.0, Color(glow, 0.44))
	match beast.kind:
		HunterTable.Kind.MOLE:
			# It leans back into its tunnel and pulls.
			var pull: Vector2 = Vector2(-trace.flip * sin(clock * 3.0) * 1.2, 0.0)
			_stamp(trace, frame, place + pull, Color.WHITE)
		HunterTable.Kind.EEL:
			_stamp(trace, frame, place, Color.WHITE)
			var tone: Color = MineActors.cable_color(sim.cable)
			HunterMarks.coils(self, place, (beast.habit as HuntEel).taken, tone)
		HunterTable.Kind.CRAB:
			place = _at_the_bend(place)
			_stamp(trace, frame, place, Color.WHITE)
			if (beast.habit as HuntCrab).sewn:
				HunterMarks.stitch(self, beast.at, 1.0, HunterArt.GLOW[HunterTable.Kind.WARDEN - 1])
			else:
				HunterMarks.sparks(self, place, clock, glow)
		HunterTable.Kind.SALAMANDER:
			# Head first along the cable, in right angles: its pixels stay on their grid.
			var way: Vector2i = beast.at - beast.from
			var turn: float = 0.0
			if way.y != 0:
				turn = PI * 0.5 * float(signi(way.y))
			elif way.x != 0:
				trace.flip = float(signi(way.x))
			_stamp(trace, int(clock * 9.0) % HunterArt.WALKS, place, Color.WHITE, turn)
		_:
			_stamp(trace, frame, place, Color.WHITE)


## The crab stands with its claws on the bend, not beside it.
func _at_the_bend(place: Vector2) -> Vector2:
	var held: int = CableHold.held(sim.rope)
	if held < 0:
		return place
	var bend: Vector2 = Vector2(sim.rope.points[held]) / CableRope.UNIT * CELL
	return bend + CLAWS if bend.distance_to(place) < CELL * 2.0 else place


## Dust falls where the mole will come through: at the open wall between it and what it is after.
func _draw_dust(beast: MineHunter) -> void:
	for side: int in [-1, 1]:
		for far: int in range(1, DUST_REACH + 1):
			var cell: Vector2i = beast.at + Vector2i(side * far, 0)
			if sim.world.is_solid(cell.x, cell.y):
				continue
			var edge: float = (float(cell.x) + (0.0 if side > 0 else 1.0)) * CELL
			HunterMarks.dust(self, Vector2(edge, (float(cell.y) + 0.5) * CELL), float(side), clock)
			break


## The water over the eel tells where it is.
func _draw_rings(beast: MineHunter, place: Vector2, flip: float, glow: Color) -> void:
	var top: Vector2i = beast.at
	for up: int in 6:
		if not sim.water.has(MineWorld.index(top.x, top.y - 1)):
			break
		top.y -= 1
	if not sim.water.has(MineWorld.index(top.x, top.y)):
		return
	var half: float = 0.0
	for far: int in range(1, 6):
		if not sim.water.has(MineWorld.index(top.x + far, top.y)):
			break
		half = float(far) * CELL
	var at: Vector2 = Vector2(place.x, float(top.y) * CELL + 4.0)
	HunterMarks.rings(self, at, half + 6.0, clock)
	if beast.hunts():
		HunterMarks.fin(self, at, flip, glow)


func _stamp(trace: Trace, frame: int, place: Vector2, tint: Color, turn: float = 0.0) -> void:
	var flip: float = trace.flip if turn == 0.0 else 1.0
	draw_set_transform((place / ART).round() * ART, turn, Vector2(ART * flip, ART))
	draw_texture(HunterArt.picture(trace.beast.kind, frame), -HunterArt.MIDDLE, tint)
	draw_set_transform(Vector2.ZERO)
