class_name TaleView
extends Node2D
## The trips after the first five as they are seen, see MineTales: rooms with somebody or
## something in them, the light that tells from far away where they are, the old machine at
## work, the canary on the shoulder and the warnings of the ground.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const REACH: float = 20.0
const WARM: Color = Color(1.0, 0.76, 0.42)
const COLD: Color = Color(0.62, 0.84, 1.0)
const ROSE: Color = Color(1.0, 0.62, 0.62)
const WATER: Color = Color("5fb8e0")
const HOT: Color = Color(1.0, 0.42, 0.12)
const MOSS: Color = Color(0.55, 1.0, 0.66)
const GEM: Color = Color(0.66, 0.6, 1.0)
const GLOW: Color = Color(0.45, 1.0, 0.92)
const DAY: Color = Color(0.86, 0.93, 1.0)
## The light of every room from SMITHY on.
const LIGHTS: PackedColorArray = [
	WARM,
	WARM,
	COLD,
	WARM,
	WARM,
	COLD,
	WARM,
	WARM,
	WARM,
	COLD,
	HOT,
	HOT,
	WARM,
	ROSE,
	WARM,
	COLD,
	MOSS,
	ROSE,
	COLD,
	WARM,
	GEM,
	GLOW,
	DAY,
	WARM,
	GLOW,
	COLD,
	WARM,
	ROSE,
	WARM,
	ROSE,
	WARM,
	WARM,
	COLD,
	HOT,
	GEM,
	ROSE,
	WARM,
]
## Who stands in a room, and what he does before and after the miner came: FolkArt.
const FOLK: Dictionary[int, Array] = {
	RoomTable.SMITHY: [FolkArt.Who.SMITH, FolkArt.Pose.WORK, FolkArt.Pose.STAND],
	RoomTable.STUDY: [FolkArt.Who.SCHOLAR, FolkArt.Pose.READ, FolkArt.Pose.WAVE],
	RoomTable.STOKEHOLE: [FolkArt.Who.STOKER, FolkArt.Pose.WORK, FolkArt.Pose.STAND],
	RoomTable.HERMITAGE: [FolkArt.Who.HERMIT, FolkArt.Pose.SIT, FolkArt.Pose.WAVE],
	RoomTable.CLOCKWORK: [FolkArt.Who.CLOCKMAKER, FolkArt.Pose.STAND, FolkArt.Pose.WAVE],
	RoomTable.ARBOR: [FolkArt.Who.GARDENER, FolkArt.Pose.STAND, FolkArt.Pose.WAVE],
}
const SOUNDS: Dictionary[int, StringName] = {
	RoomTable.Item.SMITH: &"anvil",
	RoomTable.Item.CANARY: &"canary",
	RoomTable.Item.STAR: &"star",
	RoomTable.Item.SCHOLAR: &"order",
	RoomTable.Item.ENGINE: &"machine",
	RoomTable.Item.LETTER: &"order",
	RoomTable.Item.STOKER: &"hiss",
	RoomTable.Item.CRUCIBLE: &"melt",
	RoomTable.Item.HERMIT: &"splice",
	RoomTable.Item.CLOCK: &"clock",
	RoomTable.Item.GARDENER: &"order",
	RoomTable.Item.RUNNER: &"runner_home",
	RoomTable.Item.FORK: &"strike",
}
## What the ground does on its own, in the order of TaleRules.Sign from STILL on.
const CHANGES: PackedStringArray = ["STILL", "DRIFT", "GUIDE", "BREATH"]
const CHANGE_TONES: PackedColorArray = [COLD, Color("c4b4ff"), ROSE, MOSS]
const SMALL_LIGHTS: int = 14
const LIGHTS_SECONDS: float = 16.0

var sim: MineSim
var view: MineView
var clock: float = 0.0

var _was_drawn: bool = false
var _song: float = 0.0
var _machine_row: int = -1
## Small lights: where each goes to, and since when they fly.
var _lights: PackedVector2Array = PackedVector2Array()
var _lights_from: Vector2 = Vector2.ZERO
var _lights_age: float = INF


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Call for every event of the sim, after the feedback has had it.
func handle(event: Vector4i, feedback: MineFeedback) -> void:
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * CELL
	match event.x:
		MineSim.Ev.ITEM:
			_on_item(event.w, center, feedback)
		MineSim.Ev.TALE:
			_on_tale(event.w, center, feedback)


func _on_item(item: int, center: Vector2, feedback: MineFeedback) -> void:
	if not SOUNDS.has(item):
		return
	Audio.play_sfx(SOUNDS[item])
	view.actors.cheer(0.9)
	match item:
		RoomTable.Item.CANARY:
			_song = 1.0
			feedback.tip.call("TIP_CANARY", &"")
		RoomTable.Item.ENGINE:
			feedback.tip.call("TIP_ENGINE", &"")
		RoomTable.Item.CLOCK:
			feedback.tip.call("TIP_CLOCK", &"")
			view.moments.wave(center, WARM, 1.0, 1.4)
		RoomTable.Item.GARDENER:
			feedback.tip.call("TIP_GARDENER", &"")
			view.moments.wave(center, MOSS, 1.0, 1.4)
		RoomTable.Item.STAR:
			view.moments.wave(center, COLD, 1.0, 1.4)
			_pays(center)
		RoomTable.Item.CRUCIBLE:
			view.moments.wave(center, HOT, 0.8, 1.4)
			_pays(center)
		RoomTable.Item.SCHOLAR, RoomTable.Item.LETTER:
			var spot: Vector2 = (Vector2(sim.tales.spot) + Vector2(0.5, 0.5)) * CELL
			view.moments.wave(spot, WARM, 1.0, 1.8)


## What waits for him at the winch.
func _pays(center: Vector2) -> void:
	var words: String = "+%d" % sim.tales.purse
	view.fx.float_text(center - Vector2(0.0, 26.0), words, Palette.gold())


func _on_tale(sign: int, center: Vector2, feedback: MineFeedback) -> void:
	var tale: int = sim.tales.now
	match sign:
		TaleRules.Sign.SING:
			_song = 1.0
			Audio.play_sfx_pitched(&"canary", randf_range(0.94, 1.08), -5.0)
		TaleRules.Sign.LOST:
			feedback.say(center, "GAME_BET_LOST", Palette.negative())
		TaleRules.Sign.WARN:
			var flood: bool = tale == TaleTable.Tale.FLOOD
			Audio.play_sfx(&"rumble")
			_announce(feedback, "GAME_FLOOD" if flood else "GAME_ERUPTION", WATER if flood else HOT)
			feedback.tip.call("TIP_FLOOD" if flood else "TIP_ERUPTION", &"")
		TaleRules.Sign.STILL, TaleRules.Sign.DRIFT, TaleRules.Sign.GUIDE, TaleRules.Sign.BREATH:
			var at: int = sign - TaleRules.Sign.STILL
			Audio.play_sfx(&"breath" if sign == TaleRules.Sign.BREATH else &"lights")
			_announce(feedback, "GAME_%s" % CHANGES[at], CHANGE_TONES[at])
			feedback.tip.call("TIP_%s" % CHANGES[at], &"")
			if sign == TaleRules.Sign.GUIDE:
				_send_lights(center)
			else:
				view.moments.wave(center, CHANGE_TONES[at], 1.2, 1.8)
		TaleRules.Sign.DONE:
			if TaleTable.is_bet(tale):
				Audio.play_sfx(&"order")
				_announce(feedback, "GAME_BET_WON", Palette.gold())
			elif tale == TaleTable.Tale.FLOOD:
				Audio.play_sfx(&"water_break")
			elif tale == TaleTable.Tale.ERUPTION:
				Audio.play_sfx(&"rift")


func _announce(feedback: MineFeedback, key: String, color: Color) -> void:
	feedback.hud.show_banner(tr(key), "", color)


## The small lights fly to the pearls they know.
func _send_lights(from: Vector2) -> void:
	_lights = PackedVector2Array()
	_lights_from = from
	_lights_age = 0.0
	var reach: int = TaleRules.GUIDE_REACH
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var kind: int = sim.world.tile(sim.cell.x + dx, sim.cell.y + dy)
			if (kind == Tiles.PEARL or kind == Tiles.ICHOR) and _lights.size() < SMALL_LIGHTS:
				_lights.append(from + Vector2(dx, dy) * CELL)


func advance(now: float) -> void:
	var delta: float = clampf(now - clock, 0.0, 0.1)
	clock = now
	_song = move_toward(_song, 0.0, delta * 1.4)
	_lights_age += delta
	var tales: MineTales = sim.tales
	if tales.left > 0 and tales.met:
		_warn(delta)
	if tales.engine.z > 0 and tales.engine.y != _machine_row:
		_machine_row = tales.engine.y
		_grind()
	var draws: bool = tales.canary or tales.engine.x >= 0 or _lights_age < LIGHTS_SECONDS
	draws = draws or not tales.cracks.is_empty()
	for room: Vector4i in sim.rooms:
		draws = draws or (room.x >= RoomTable.SMITHY and _is_near(room))
	if draws or _was_drawn:
		queue_redraw()
	_was_drawn = draws


func _is_near(room: Vector4i) -> bool:
	return Vector2(room.y, room.z).distance_to(view.camera / CELL) < REACH


## The machine bites into the next row.
func _grind() -> void:
	var spot: Vector2 = (Vector2(sim.tales.engine.x, sim.tales.engine.y) + Vector2(0.5, 1.0)) * CELL
	var away: float = spot.distance_to(view.miner_position() * CELL) / CELL
	Audio.play_sfx_pitched(&"machine", randf_range(0.9, 1.1), -2.0 - away * 0.7)
	view.debris.dust(spot, 5, MineActors.DUST, Vector2.UP * 14.0, 9.0)
	view.debris.sparks(spot, 5, Vector2.UP, Color("ffd98a"))


## Drops out of the ceiling before the water comes. Glowing rock is drawn, see _draw.
func _warn(delta: float) -> void:
	if sim.tales.now != TaleTable.Tale.FLOOD or randf() > delta * 26.0:
		return
	var x: int = sim.cell.x + randi_range(-4, 4)
	for y: int in range(sim.cell.y - 8, sim.cell.y + 3):
		if sim.world.is_solid(x, y) and not sim.world.is_solid(x, y + 1):
			var spot: Vector2 = Vector2(float(x) * CELL + randf_range(2.0, 14.0), y * CELL + 17.0)
			view.fx.burst(spot, WATER, 2, 10.0, 1.6, 0.9)


func _draw() -> void:
	if sim == null or view == null or not _was_drawn:
		return
	for room: Vector4i in sim.rooms:
		if room.x >= RoomTable.SMITHY and _is_near(room):
			_draw_room(room)
	var tales: MineTales = sim.tales
	for crack: Vector2i in tales.cracks:
		var share: float = 1.0 - float(tales.left) / float(TaleRules.WARN_TICKS)
		var spot: Vector2 = (Vector2(crack) + Vector2(0.5, 1.0)) * CELL
		LampGlow.draw(self, spot, 16.0 + 14.0 * share, Color(HOT, 0.25 + 0.6 * share))
		_draw_crack(spot, share)
	if tales.engine.x >= 0:
		_draw_machine(tales.engine)
	if tales.canary:
		_draw_canary()
	if _lights_age < LIGHTS_SECONDS:
		_draw_lights()


func _seen(cell: Vector2i) -> float:
	var lit: float = float(sim.light.light_at(cell.x, cell.y)) / 255.0
	return clampf(lit + (0.45 if sim.light.is_explored(cell.x, cell.y) else 0.0), 0.0, 1.0)


## The cell of the thing in a room, the middle of the room when it holds none.
static func heart_of(room: Vector4i) -> Vector2i:
	var size: Vector2i = RoomTable.size(room.x)
	for y: int in size.y:
		for x: int in size.x:
			if RoomTable.mark(room.x, x, y) == "x":
				return Vector2i(room.y + x, room.z + y)
	return Vector2i(room.y, room.z) + size / 2


func _draw_room(room: Vector4i) -> void:
	var cell: Vector2i = heart_of(room)
	var middle: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
	var light: Color = LIGHTS[room.x - RoomTable.SMITHY]
	if room.w == 0:
		# Nobody has been here: its light comes through the rock.
		LampGlow.draw(self, middle, 70.0, Color(light, 0.34))
		LampGlow.draw(self, middle, 28.0, Color(light, 0.3))
	var seen: float = _seen(cell)
	if seen < 0.05:
		return
	var tint: Color = Color.WHITE.darkened(0.6 * (1.0 - seen))
	var corner: Vector2 = Vector2(room.y, room.z) * CELL
	var size: Vector2 = Vector2(RoomTable.size(room.x)) * CELL
	draw_texture_rect(TaleArt.room(room.x), Rect2(corner, size), false, tint)
	var waits: bool = sim.items.has(MineWorld.index(cell.x, cell.y))
	var floor_at: Vector2 = Vector2(middle.x, (float(cell.y) + 1.0) * CELL)
	if FOLK.has(room.x):
		_draw_person(room.x, floor_at, waits, tint)
	match room.x:
		RoomTable.SMITHY, RoomTable.STOKEHOLE, RoomTable.HERMITAGE:
			var fire: Vector2 = corner + Vector2(66.0, 39.0)
			var flicker: float = 0.9 + 0.1 * sin(clock * 3.1)
			LampGlow.draw(self, fire, 34.0, Color(HOT, 0.42 * flicker * seen))
		RoomTable.LAMPROOM:
			if waits:
				_draw_cage(Vector2(middle.x, corner.y + 27.0), tint)
		RoomTable.CRATER:
			if waits:
				_draw_star(floor_at)
		RoomTable.STUDY:
			LampGlow.draw(self, corner + Vector2(59.0, 35.0), 20.0, Color(WARM, 0.55 * seen))
		RoomTable.FOUNDRY:
			LampGlow.draw(self, corner + Vector2(56.0, 34.0), 44.0, Color(HOT, 0.5 * seen))
		RoomTable.SHED:
			if waits:
				_stand(TaleArt.machine(), floor_at, tint)
		RoomTable.GRAVE:
			LampGlow.draw(self, middle, 22.0, Color(WARM, 0.4 * seen))
			if waits:
				_block(floor_at + Vector2(-3.0, -4.0), Vector2(9.0, 7.0), PixelCanvas.OUTLINE)
				_block(floor_at + Vector2(-2.4, -3.4), Vector2(7.0, 5.0), Color("f4e8c0"))
		RoomTable.CLOCKWORK:
			_draw_clock(corner + Vector2(76.0, 27.0), tint)
		RoomTable.ORRERY:
			_draw_orrery(middle, seen)
			_draw_motes(middle, size, light, seen)
		RoomTable.ARBOR:
			LampGlow.draw(self, corner + Vector2(66.0, 36.0), 26.0, Color(MOSS, 0.4 * seen))
			_draw_motes(middle, size, light, seen)
		RoomTable.CHOIR, RoomTable.CYST, RoomTable.SKULL, RoomTable.GALLERY:
			_draw_motes(middle, size, light, seen)
		RoomTable.HEADING:
			LampGlow.draw(self, corner + Vector2(28.0, 25.0), 40.0, Color(WARM, 0.5 * seen))
			_draw_motes(middle, size, light, seen)
		RoomTable.LAST_LAMP:
			# The lamp still burns, whoever left it here.
			LampGlow.draw(self, corner + Vector2(56.0, 38.0), 46.0, Color(WARM, 0.6 * seen))
			_draw_motes(middle, size, light, seen)
		RoomTable.HULL:
			LampGlow.draw(self, corner + Vector2(85.0, 9.0), 42.0, Color(WARM, 0.5 * seen))
		RoomTable.WELL:
			# The day comes down from far above, and lies on the water.
			LampGlow.draw_wide(
				self,
				Rect2(corner + Vector2(12.0, -30.0), Vector2(56.0, 130.0)),
				Color(DAY, 0.42 * seen)
			)
			_draw_motes(middle, size, light, seen)
		RoomTable.GLOWWORMS:
			_draw_worms(corner, seen)
		RoomTable.SPRING, RoomTable.GEODE, RoomTable.MUSHROOMS, RoomTable.WHALE, RoomTable.DRUM:
			LampGlow.draw(self, middle, size.x * 0.42, Color(light, 0.2 * seen))
			_draw_motes(middle, size, light, seen)


## A sky of small lights over the lake. Each breathes slowly on its own.
func _draw_worms(corner: Vector2, seen: float) -> void:
	for thread: Vector3i in GroundArt.worm_threads():
		var at: Vector2 = corner + Vector2(thread.x, thread.z) * ART
		var breath: float = 0.75 + 0.25 * sin(clock * 0.8 + float(thread.x))
		LampGlow.draw(self, at, 9.0, Color(GLOW, 0.5 * breath * seen))
		_block(at, Vector2(2.0, 2.0), Color(0.85, 1.0, 0.97, seen))


func _draw_person(room: int, floor_at: Vector2, waits: bool, tint: Color) -> void:
	var folk: Array = FOLK[room]
	var who: FolkArt.Who = folk[0]
	var pose: FolkArt.Pose = folk[1] if waits else folk[2]
	var step: int = 0 if Juice.reduced_motion else int(clock * 4.0)
	# He makes room for the miner, and looks at him.
	var place: Vector2 = floor_at + Vector2(0.0 if waits else 11.0, 0.0)
	var side: float = 1.0 if waits or view.miner_position().x * CELL > place.x else -1.0
	# Somebody who lives down here has a light of his own: his face is never lost in the dark.
	var own: Color = tint.lerp(Color.WHITE, 0.7)
	LampGlow.draw(self, place - Vector2(0.0, 9.0), 19.0, Color(WARM, 0.34 * own.v))
	draw_set_transform((place / ART).round() * ART, 0.0, Vector2(ART * side, ART))
	draw_texture(
		FolkArt.person(who, pose, step), Vector2(-float(FolkArt.MIDDLE), -float(FolkArt.FEET)), own
	)
	draw_set_transform(Vector2.ZERO)


## The hands of the great clock. They stand still for as long as he need not breathe.
func _draw_clock(middle: Vector2, tint: Color) -> void:
	var time: float = 0.0 if sim.tales.hush > 0 else floorf(clock * 2.0) * 0.5
	for hand: int in 2:
		var way: Vector2 = Vector2.UP.rotated(time * (TAU / 60.0 if hand == 0 else TAU / 720.0))
		for step: int in 11 if hand == 0 else 7:
			_block(middle + way * float(step) * ART, Vector2.ONE, Color("3a2018") * tint)
	_block(middle - Vector2.ONE * ART, Vector2(2.0, 2.0), Color("ffdf82") * tint)


## Brass worlds on slow rings around a lamp.
func _draw_orrery(middle: Vector2, seen: float) -> void:
	LampGlow.draw(self, middle, 20.0, Color(WARM, 0.7 * seen))
	_block(
		middle - Vector2(2.0, 2.0) * ART, Vector2(5.0, 5.0), Color("ffe9a8").darkened(1.0 - seen)
	)
	for world: int in 4:
		var far: Vector2 = Vector2(13.0 + 9.0 * float(world), 5.0 + 5.0 * float(world))
		draw_set_transform(middle, 0.0, Vector2(1.0, far.y / far.x))
		draw_arc(Vector2.ZERO, far.x, 0.0, TAU, 48, Color("d9982f", 0.4 * seen), ART)
		draw_set_transform(Vector2.ZERO)
		var turn: float = clock * (0.5 - 0.09 * float(world)) + float(world) * 1.9
		var at: Vector2 = middle + Vector2(cos(turn), sin(turn)) * far
		var side: float = [3.0, 5.0, 4.0, 6.0][world]
		var tone: Color = [Color("ff9a5c"), Color("8fc4ff"), Color("ffdf82"), Color("c4b4ff")][world]
		_block(
			at - Vector2(side + 2.0, side + 2.0) * 0.5 * ART,
			Vector2(side + 2.0, side + 2.0),
			PixelCanvas.OUTLINE
		)
		_block(
			at - Vector2(side, side) * 0.5 * ART,
			Vector2(side, side),
			tone.darkened(0.7 * (1.0 - seen))
		)
		_block(at - Vector2(side, side) * 0.5 * ART, Vector2(2.0, 2.0), Color(1.0, 1.0, 1.0, seen))


func _draw_cage(at: Vector2, tint: Color) -> void:
	LampGlow.draw(self, at, 16.0, Color(1.0, 0.9, 0.5, 0.35))
	var step: int = 1 if fposmod(clock, 2.4) < 0.5 else 0
	_stand(TaleArt.bird(step), at + Vector2(0.0, 5.0), tint.lerp(Color.WHITE, 0.7))
	for bar: int in 6:
		_block(at + Vector2(-5.0 + float(bar) * 2.0, -5.0), Vector2(1.0, 19.0), Color("c08a34"))
	_block(at + Vector2(-5.6, -5.6), Vector2(21.0, 1.0), Color("ffd980"))
	_block(at + Vector2(-5.6, 5.6), Vector2(21.0, 2.0), Color("ffd980"))


## White at first, then gold, then red, and in the end a stone.
func _draw_star(floor_at: Vector2) -> void:
	var share: float = float(sim.tales.left) / float(TaleRules.STAR_TICKS)
	var heat: int = ceili(share * 3.0)
	var middle: Vector2 = floor_at - Vector2(0.0, 6.0)
	var tone: Color = HOT.lerp(COLD, smoothstep(0.4, 1.0, share))
	LampGlow.draw(self, middle, 22.0 + 40.0 * share, Color(tone, 0.2 + 0.5 * share))
	_stand(TaleArt.star(heat), floor_at + Vector2(0.0, 0.6), Color.WHITE)
	for spark: int in ceili(share * 5.0):
		var age: float = fposmod(clock * 0.4 + float(spark) * 0.23, 1.0)
		var way: float = sin(float(spark) * 2.7) * 9.0
		_block(middle + Vector2(way, 2.0 - age * 22.0), Vector2.ONE, Color(tone, 1.0 - age))


func _draw_machine(engine: Vector3i) -> void:
	var foot: Vector2 = (Vector2(engine.x, engine.y) + Vector2(0.5, 1.0)) * CELL
	var runs: bool = engine.z > 0
	var beat: float = float(sim.ticks % TaleRules.ENGINE_TICKS) / float(TaleRules.ENGINE_TICKS)
	if runs:
		foot.y += roundf(beat * CELL / ART) * ART
		LampGlow.draw(self, foot - Vector2(0.0, 16.0), 34.0, Color(WARM, 0.5))
	var tint: Color = Color.WHITE if runs else Color.WHITE.darkened(0.35)
	_stand(TaleArt.machine(), foot + Vector2(0.0, 5.0), tint)


## On his shoulder, looking to where it smells of gas.
func _draw_canary() -> void:
	var flip: float = view.actors.miner.flip
	var at: Vector2 = view.miner_position() * CELL + Vector2(-5.0 * flip, -6.0)
	var step: int = 1 if _song > 0.0 and fposmod(_song * 4.0, 1.0) > 0.5 else 0
	draw_set_transform((at / ART).round() * ART, 0.0, Vector2(ART * flip, ART))
	draw_texture(TaleArt.bird(step), Vector2(-8.0, -12.0))
	draw_set_transform(Vector2.ZERO)
	if _song <= 0.0:
		return
	for note: int in 2:
		var rise: float = (1.0 - _song) * 9.0 + float(note) * 4.0
		var spot: Vector2 = at + Vector2(flip * (4.0 + float(note) * 4.0), -7.0 - rise)
		_block(spot, Vector2(2.0, 2.0), Color(1.0, 0.92, 0.6, _song))
		_block(spot + Vector2(ART, -2.0), Vector2(1.0, 4.0), Color(1.0, 0.92, 0.6, _song))


func _draw_lights() -> void:
	var fade: float = clampf(LIGHTS_SECONDS - _lights_age, 0.0, 1.0)
	for at: int in _lights.size():
		var fly: float = smoothstep(0.0, 2.4 + 0.15 * float(at), _lights_age)
		var sway: Vector2 = Vector2(
			sin(clock * 1.3 + float(at) * 2.0), cos(clock * 1.1 + float(at) * 1.7)
		)
		var spot: Vector2 = _lights_from.lerp(_lights[at], fly) + sway * (3.0 + 7.0 * (1.0 - fly))
		LampGlow.draw(self, spot, 9.0, Color(ROSE, 0.55 * fade))
		_block(spot, Vector2(2.0, 2.0), Color(1.0, 0.95, 0.9, fade))


## Dust that hangs in the light of a hollow.
func _draw_motes(middle: Vector2, size: Vector2, light: Color, seen: float) -> void:
	LampGlow.draw(self, middle, size.x * 0.5, Color(light, 0.22 * seen))
	for mote: int in 8:
		var age: float = fposmod(clock * 0.16 + float(mote) * 0.37, 1.0)
		var x: float = sin(float(mote) * 4.1) * size.x * 0.32
		var spot: Vector2 = middle + Vector2(x, size.y * (0.3 - 0.6 * age))
		_block(spot, Vector2.ONE, Color(light.lightened(0.4), sin(age * PI) * 0.8 * seen))


## Bright lines run out from where the rock will open.
func _draw_crack(at: Vector2, share: float) -> void:
	for ray: int in 7:
		var way: Vector2 = Vector2.from_angle(float(ray) * 0.92 + at.x)
		var steps: int = roundi((3.0 + float(ray % 3) * 2.0) * (0.4 + share))
		for step: int in steps:
			var bend: Vector2 = way.orthogonal() * (1.0 if (step + ray) % 3 == 0 else 0.0)
			var tone: Color = Color(1.0, 0.8, 0.4, 0.35 + 0.65 * share)
			_block(at + way * float(step) * 1.5 + bend, Vector2.ONE, tone)


## A picture on the floor, at is the middle of its lower edge.
func _stand(picture: Texture2D, at: Vector2, tint: Color) -> void:
	var wide: Vector2 = picture.get_size() * ART
	var corner: Vector2 = ((at - Vector2(wide.x * 0.5, wide.y)) / ART).round() * ART
	draw_texture_rect(picture, Rect2(corner, wide), false, tint)


## A block of art pixels, on their grid.
func _block(at: Vector2, block: Vector2, color: Color) -> void:
	draw_rect(Rect2((at / ART).round() * ART, block * ART), color)
