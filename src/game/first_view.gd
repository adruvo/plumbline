class_name FirstView
extends Node2D
## What the first trips of a new player bring, see TripDealer: the lamp beside the map, the man
## behind the rock, the vein that beats, and the heavy finds that hang on the cable. Each of
## them can be told from far away, through the rock: by its light, by knocking or by its beat.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const REACH: float = 17.0
const LAMP: Color = Color(1.0, 0.78, 0.42)
const KNOCK: Color = Color("ffe0a0")
const GLINT: Color = Color(0.66, 0.84, 1.0)
const VEIN: PackedColorArray = [Color("4a0d24"), Color("8e1c36"), Color("d8283f"), Color("ff8a78")]
## Seconds between two beats of the vein, and how long the rings of a knock run.
const BEAT_SECONDS: float = 1.7
const RING_SECONDS: float = 1.1
const DUST_FALLS: int = 5

var sim: MineSim
var view: MineView
var clock: float = 0.0

var _beat: float = 0.0
var _next_beat: float = 0.0
var _ring_at: Vector2 = Vector2.ZERO
var _ring_age: float = 9.0
var _hang: Vector2 = Vector2(0.0, 20.0)
var _was_drawn: bool = false
var _yard_due: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Call for every event of the sim, after the feedback has had it.
func handle(event: Vector4i, feedback: MineFeedback) -> void:
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * CELL
	match event.x:
		MineSim.Ev.KNOCK:
			_ring_at = center
			_ring_age = 0.0
			var away: float = center.distance_to(view.miner_position() * CELL) / CELL
			Audio.play_sfx_pitched(&"knock", 1.0, -3.0 - away * 0.9)
			view.moments.wave(center, KNOCK, 0.55, RING_SECONDS)
			feedback.voice.tip("TIP_KNOCK")
		MineSim.Ev.QUAKE_WARN:
			if event.w == GroundRules.TREMOR:
				feedback.voice.tip("TIP_TREMOR")
		MineSim.Ev.QUAKE:
			if event.w == GroundRules.TREMOR:
				Audio.play_sfx(&"rift")
		MineSim.Ev.RIFT:
			view.debris.shatter(center, Tiles.STONE, 7, Vector2.ZERO, 7.0, 60.0)
			view.debris.dust(center, 5, MineActors.DUST, Vector2.UP * 10.0, 9.0)
			view.moments.wave(center, KNOCK, 0.8, RING_SECONDS)
		MineSim.Ev.HAUL:
			_hang = Vector2.ZERO
			Audio.play_sfx(&"sheath")
			var item: int = event.w
			feedback.say(center, RoomTable.item_key(item), Palette.lamp())
			var tips: Dictionary[int, String] = {
				RoomTable.Item.CHEST: "TIP_CHEST",
				RoomTable.Item.BELL: "TIP_BELL",
				RoomTable.Item.MAN: "TIP_MAN"
			}
			if tips.has(item):
				feedback.voice.tip(tips[item], &"action_primary")
			view.actors.cheer(0.9)
		MineSim.Ev.HAUL_HOME:
			_yard_due = true
			Audio.play_sfx(&"station")
			var man: bool = event.w == RoomTable.Item.MAN
			if event.w == RoomTable.Item.BELL:
				return
			feedback.voice.banner(
				tr("GAME_MAN_HOME" if man else "GAME_CHEST_HOME"),
				tr("GAME_MAN_HOME_SUB" if man else "GAME_CHEST_HOME_SUB"),
				Palette.lamp(),
				MineVoice.Rank.PRAISE
			)
		MineSim.Ev.ITEM:
			if event.w == RoomTable.Item.MAP:
				view.moments.wave(center, LAMP, 1.3, 1.5)
				feedback.voice.tip("TIP_MAP")
			elif event.w == RoomTable.Item.VEIN:
				_beat = 1.0
				Audio.play_sfx(&"torn")
				view.fx.burst(center, VEIN[2], 46, 120.0, 0.9, 1.1)
				view.moments.wave(center, VEIN[2], 1.5, 1.6)
				feedback.voice.tip("TIP_ROUSED")


func advance(now: float) -> void:
	var delta: float = clampf(now - clock, 0.0, 0.1)
	clock = now
	if _yard_due and sim.at_surface():
		_yard_due = false
		view.show_yard()
	_ring_age += delta
	_beat = move_toward(_beat, 0.0, delta * 1.5)
	if sim.tales.tremor > 0:
		_let_dust_fall(delta)
	var draws: bool = _has_something()
	if draws or _was_drawn:
		queue_redraw()
	_was_drawn = draws


## Dust runs out of the ceilings while the ground trembles. The picture itself stands still.
func _let_dust_fall(delta: float) -> void:
	if randf() > delta * float(DUST_FALLS) * 4.0:
		return
	var x: int = sim.cell.x + randi_range(-10, 10)
	for y: int in range(sim.cell.y - 6, sim.cell.y + 6):
		if sim.world.is_solid(x, y) and not sim.world.is_solid(x, y + 1):
			view.fx.burst(
				Vector2(x * CELL + 8.0, y * CELL + 17.0), Color("a0948a"), 5, 14.0, 1.3, 1.0
			)


func _has_something() -> bool:
	if sim.haul.item > 0 or _ring_age < RING_SECONDS:
		return true
	for item: int in range(RoomTable.Item.MAP, RoomTable.Item.VEIN + 1):
		if sim.items.find_key(item) != null:
			return true
	return sim.tales.roused > 0


func _draw() -> void:
	if sim == null or view == null:
		return
	for key: int in sim.items:
		var item: int = sim.items[key]
		if item < RoomTable.Item.MAP:
			continue
		var cell: Vector2i = MineWorld.cell_of(key)
		if (Vector2(cell) + Vector2(0.5, 0.5)).distance_to(view.camera / CELL) > REACH:
			continue
		match item:
			RoomTable.Item.MAP:
				_draw_lamp(cell)
			RoomTable.Item.CHEST:
				_draw_glint(cell)
			RoomTable.Item.MAN:
				_draw_man(cell)
			RoomTable.Item.VEIN:
				_draw_vein(cell)
	if _ring_age < RING_SECONDS:
		_draw_rings()
	if sim.haul.item > 0:
		_draw_haul(view.miner_position() * CELL)


func _seen(cell: Vector2i) -> float:
	var lit: float = float(sim.light.light_at(cell.x, cell.y)) / 255.0
	return clampf(lit + (0.45 if sim.light.is_explored(cell.x, cell.y) else 0.0), 0.0, 1.0)


## A lamp somebody forgot to put out. It shines through the rock a little.
func _draw_lamp(cell: Vector2i) -> void:
	var foot: Vector2 = Vector2(cell) * CELL + Vector2(1.0, 15.0)
	var spot: Vector2 = foot - Vector2(0.0, 5.0)
	var flicker: float = 0.85 + 0.15 * sin(clock * 7.0) * sin(clock * 3.1)
	LampGlow.draw(self, spot, 66.0, Color(LAMP, 0.42 * flicker))
	LampGlow.draw(self, spot, 22.0, Color(LAMP, 0.6 * flicker))
	var corner: Vector2 = foot - Vector2(0.0, 11.0) * ART
	_block(corner + Vector2(2.0, 0.0) * ART, Vector2(4.0, 1.0), Color("8a6a46"))
	_block(corner + Vector2(1.0, 1.0) * ART, Vector2(1.0, 2.0), Color("8a6a46"))
	_block(corner + Vector2(6.0, 1.0) * ART, Vector2(1.0, 2.0), Color("8a6a46"))
	_block(corner + Vector2(0.0, 3.0) * ART, Vector2(8.0, 8.0), PixelCanvas.OUTLINE)
	_block(corner + Vector2(1.0, 3.0) * ART, Vector2(6.0, 1.0), Color("b98a4c"))
	_block(corner + Vector2(1.0, 4.0) * ART, Vector2(6.0, 5.0), Color("ffc862"))
	_block(corner + Vector2(2.0, 5.0) * ART, Vector2(4.0, 4.0), Color("fff0c0"))
	_block(corner + Vector2(1.0, 9.0) * ART, Vector2(6.0, 1.0), Color("b98a4c"))
	# The map leans against it.
	_block(corner + Vector2(8.0, 6.0) * ART, Vector2(8.0, 5.0), PixelCanvas.OUTLINE)
	_block(corner + Vector2(9.0, 7.0) * ART, Vector2(6.0, 3.0), Color("ead9ae"))
	_block(corner + Vector2(10.0, 8.0) * ART, Vector2(2.0, 1.0), Color("b0523a"))


## Iron that catches a light from somewhere: a cold star in the dark, now and then.
func _draw_glint(cell: Vector2i) -> void:
	var middle: Vector2 = Vector2(cell) * CELL + Vector2(8.0, 9.0)
	LampGlow.draw(self, middle, 26.0, Color(GLINT, 0.26))
	var age: float = fposmod(clock, 2.2) / 0.5
	if age >= 1.0:
		return
	var long: float = roundf(sin(age * PI) * 5.0)
	var tone: Color = Color(1.0, 1.0, 1.0, sin(age * PI))
	_block(middle - Vector2(long, 0.0) * ART, Vector2(long * 2.0 + 1.0, 1.0), tone)
	_block(middle - Vector2(0.0, long) * ART, Vector2(1.0, long * 2.0 + 1.0), tone)


func _draw_man(cell: Vector2i) -> void:
	var foot: Vector2 = Vector2(cell) * CELL + Vector2(8.0, 16.0)
	var seen: float = _seen(cell)
	LampGlow.draw(self, foot - Vector2(0.0, 9.0), 21.0, Color(LAMP, 0.26 + 0.2 * seen))
	if seen < 0.05:
		return
	var near: bool = (cell - sim.cell).abs().x + (cell - sim.cell).abs().y < 5
	var pose: FolkArt.Pose = FolkArt.Pose.WAVE if near else FolkArt.Pose.SIT
	var side: float = -1.0 if sim.cell.x < cell.x else 1.0
	_person(foot, pose, side, Color.WHITE.darkened(0.18 * (1.0 - seen)))


func _person(foot: Vector2, pose: FolkArt.Pose, side: float, tint: Color) -> void:
	var step: int = 0 if Juice.reduced_motion else int(clock * 5.0)
	var picture: Texture2D = FolkArt.person(FolkArt.Who.PORTER, pose, step)
	draw_set_transform((foot / ART).round() * ART, 0.0, Vector2(ART * side, ART))
	draw_texture(picture, Vector2(-float(FolkArt.MIDDLE), -float(FolkArt.FEET)), tint)
	draw_set_transform(Vector2.ZERO)


## A vessel from the ceiling to the floor. It beats for itself, and its glow comes through
## the rock before anybody has seen it.
func _draw_vein(cell: Vector2i) -> void:
	var middle: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
	if clock >= _next_beat or _next_beat > clock + BEAT_SECONDS:
		_next_beat = clock + BEAT_SECONDS
		_beat = 1.0
		var away: float = middle.distance_to(view.miner_position() * CELL) / CELL
		if sim.cell.y >= 0 and away < 12.0:
			Audio.play_sfx_pitched(&"heartbeat", 0.9, -4.0 - away * 1.3)
	LampGlow.draw(self, middle, 62.0, Color(1.0, 0.18, 0.16, 0.12 + 0.34 * _beat))
	var seen: float = _seen(cell)
	if seen < 0.05:
		return
	var dark: float = 0.55 * (1.0 - seen)
	var tall: int = roundi(CELL * 3.0 / ART)
	var top: Vector2 = middle - Vector2(0.0, CELL * 1.5)
	# Roots that hold it in the rock, above and below.
	for root: int in 6:
		var side: float = -1.0 if root % 2 == 0 else 1.0
		var under: bool = root > 2
		var far: float = 9.0 + float(root % 3) * 5.0
		for step: int in 9:
			var t: float = float(step) / 8.0
			var row: float = float(root % 3) * 1.5 + t * t * 7.0
			var spot: Vector2 = Vector2(side * (3.0 + (1.0 - t * 0.2) * far * t), row)
			if under:
				spot.y = float(tall) - 1.0 - row * (1.2 - t * 0.7)
			else:
				spot.y = maxf(row * (1.2 - t * 1.2), 0.0)
			var thick: float = roundf(lerpf(4.0, 1.0, t))
			_block(top + spot * ART, Vector2(thick + 1.0, thick + 1.0), VEIN[0])
			_block(top + spot * ART, Vector2(thick, thick), VEIN[1].darkened(dark))
	# The wave of the beat runs down through it and swells it where it passes.
	var wave: float = (1.0 - _beat) * 1.3 - 0.15
	for row: int in tall:
		var t: float = float(row) / float(tall - 1)
		var sway: float = roundf(sin(t * 6.0 + clock * 0.8) * 1.6)
		var swell: float = maxf(1.0 - absf(t - wave) * 5.0, 0.0) if _beat > 0.0 else 0.0
		var ends: float = pow(absf(t - 0.5) * 2.0, 3.0) * 4.0
		var lump: float = sin(float(row) * 0.9) * 0.7
		var half: float = roundf(4.0 + ends + lump + swell * 3.0)
		var at: Vector2 = top + Vector2(sway, float(row)) * ART
		_block(at - Vector2(half + 1.0, 0.0) * ART, Vector2(half * 2.0 + 3.0, 1.0), VEIN[0])
		_block(
			at - Vector2(half, 0.0) * ART, Vector2(half * 2.0 + 1.0, 1.0), VEIN[1].darkened(dark)
		)
		var lit: Color = VEIN[2].lerp(VEIN[3], swell * 0.7).darkened(dark)
		_block(at - Vector2(half - 1.0, 0.0) * ART, Vector2(half + 1.0, 1.0), lit)
		var fiber: float = roundf(sin(float(row) * 0.55 + 1.0) * 2.0)
		_block(at + Vector2(fiber + 1.0, 0.0) * ART, Vector2(1.0, 1.0), VEIN[1].darkened(dark))
		if row % 5 < 3:
			var shine: Color = VEIN[3].darkened(dark + 0.2 * (1.0 - swell))
			_block(at - Vector2(half - 2.0, 0.0) * ART, Vector2(1.0, 1.0), shine)
	LampGlow.draw(self, middle, 24.0, Color(1.0, 0.4, 0.3, (0.12 + 0.4 * _beat) * seen))


func _draw_rings() -> void:
	for ring: int in 3:
		var age: float = _ring_age / RING_SECONDS - float(ring) * 0.16
		if age <= 0.0 or age >= 0.7:
			continue
		var radius: float = 8.0 + age * 74.0
		draw_arc(_ring_at, radius, 0.0, TAU, 40, Color(KNOCK, 0.75 * (0.7 - age)), 1.6)


## The find hangs under him, with rock under his boots it stands at his side.
func _draw_haul(at: Vector2) -> void:
	var stands: bool = sim.world.is_solid(sim.cell.x, sim.cell.y + 1)
	var is_box: bool = sim.haul.item != RoomTable.Item.MAN
	var wanted: Vector2 = Vector2(-13.0 * view.actors.miner.flip, 8.0)
	if not stands:
		wanted = Vector2(0.0, 24.0 if is_box else 29.0)
	_hang = _hang.lerp(wanted, 0.14)
	var foot: Vector2 = at + _hang
	var top: Vector2 = foot - Vector2(0.0, 9.0 if is_box else 15.0)
	var cord: Color = MineActors.cable_color(sim.cable)
	var steps: int = maxi(int(at.distance_to(top) / ART), 1)
	for step: int in steps:
		var spot: Vector2 = (at + Vector2(0.0, 3.0)).lerp(top, float(step) / float(steps))
		_block(spot - Vector2(ART, 0.0), Vector2(3.0, 1.0), PixelCanvas.OUTLINE)
		_block(spot, Vector2(1.0, 1.0), cord if step % 3 > 0 else cord.darkened(0.35))
	if sim.haul.item == RoomTable.Item.MAN:
		var pose: FolkArt.Pose = FolkArt.Pose.STAND if stands else FolkArt.Pose.WAVE
		_person(foot, pose, view.actors.miner.flip, Color.WHITE)
		return
	var box: Texture2D = FindArt.shared().strongbox
	if sim.haul.item == RoomTable.Item.BELL:
		box = JobArt.bell()
	var size: Vector2 = box.get_size() * ART
	var corner: Vector2 = ((foot - Vector2(size.x * 0.5, size.y)) / ART).round() * ART
	draw_texture_rect(box, Rect2(corner, size), false)


## A block of art pixels, on their grid.
func _block(at: Vector2, block: Vector2, color: Color) -> void:
	draw_rect(Rect2((at / ART).round() * ART, block * ART), color)
