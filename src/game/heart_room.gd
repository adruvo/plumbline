class_name HeartRoom
extends Node2D
## The chamber of the heart, drawn behind the miner: a ribcage of old bone, the vessels that
## tie the heart to the mine, and the broken cables of everybody who came before. It is dark
## until somebody looks in, then the light runs out from the heart to the walls. When the heart
## is gone the room dies. Changes no rule: the walls and the floor are those of DeepGenerator.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const REACH: int = 15
## The room in tiles, and the row over the floor the middle of the heart hangs at, in pixels.
const SIZE: Vector2i = Vector2i(9, 6)
const SECONDS_TO_LIGHT: float = 1.6
## Light of the room between two beats, and when nothing beats in it.
const CALM: float = 0.74
const DEAD: Color = Color(0.36, 0.38, 0.46)
const PULSES: int = 3
const LAMP: Color = Color(1.0, 0.83, 0.5)

var sim: MineSim
var view: MineView
var clock: float = 0.0
var beat: float = 0.0
## 0 while nobody has looked in .. 1 with all its light.
var shown: float = 0.0

var _life: float = 1.0
var _last_clock: float = 0.0
var _is_new: bool = false


func _exit_tree() -> void:
	HeartRoomArt.finish()


## True once, in the frame the room is seen for the first time.
func take_first_look() -> bool:
	var fresh: bool = _is_new
	_is_new = false
	return fresh


## A new mine: nobody has seen this one.
func reset() -> void:
	shown = 1.0 if sim.light.is_explored(sim.heart_home.x, sim.heart_home.y) else 0.0
	_life = 1.0 if is_alive() else 0.0
	_is_new = false


## True while the heart lies in here.
func is_alive() -> bool:
	var key: int = MineWorld.index(sim.heart_home.x, sim.heart_home.y)
	return sim.items.get(key, -1) == RoomTable.Item.HEART


## True while somebody who has seen the heart is in or beside its chamber.
func is_near() -> bool:
	return visible and shown > 0.0 and is_alive()


## Where the middle of the heart is, in the world.
func heart_spot() -> Vector2:
	return _corner() + HeartRoomArt.HEART * ART


func advance(now: float, pulse: float) -> void:
	var delta: float = clampf(now - _last_clock, 0.0, 0.1)
	_last_clock = now
	clock = now
	beat = pulse
	if sim.cell.y < MineWorld.LAYER5_ROW:
		visible = false
		return
	HeartRoomArt.prepare(MineHeart.kind(sim), sim.world.nature)
	var near: bool = absf(view.camera.y / CELL - float(sim.heart_home.y)) < REACH
	visible = near and not EndlessRules.runs(sim) and HeartRoomArt.is_ready()
	if not visible:
		return
	if shown <= 0.0:
		if not _looks_in():
			return
		_is_new = true
	shown = minf(shown + delta / SECONDS_TO_LIGHT, 1.0)
	_life = move_toward(_life, 1.0 if is_alive() else 0.0, delta * 0.8)
	queue_redraw()


func _corner() -> Vector2:
	return Vector2(sim.heart_home - Vector2i(SIZE.x / 2, SIZE.y - 1)) * CELL


func _looks_in() -> bool:
	var first: Vector2i = sim.heart_home - Vector2i(SIZE.x / 2, SIZE.y - 1)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			if sim.light.light_at(first.x + x, first.y + y) > 0:
				if not sim.world.is_solid(first.x + x, first.y + y):
					return true
	return false


func _draw() -> void:
	# The first frame of a scene draws before anything was prepared.
	if sim == null or view == null or shown <= 0.0 or not HeartRoomArt.is_ready():
		return
	_draw_walls()
	if _life > 0.02:
		_draw_pulses()
	_draw_lamps()
	if is_alive():
		_draw_heart()


## Tile by tile: the light comes out of the heart, and closed cells hide the picture.
func _draw_walls() -> void:
	var picture: Texture2D = HeartRoomArt.room()
	var corner: Vector2 = _corner()
	var first: Vector2i = sim.heart_home - Vector2i(SIZE.x / 2, SIZE.y - 1)
	var side: float = CELL / ART
	var glow: float = lerpf(CALM, 1.0, beat)
	var tone: Color = DEAD.lerp(Color(glow, glow, glow), _life)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			if sim.world.is_solid(first.x + x, first.y + y):
				continue
			var gap: float = (Vector2(x, y) - Vector2(4.0, 4.0)).length() / 6.0
			var light: float = clampf(shown * 2.0 - gap, 0.0, 1.0)
			if light <= 0.0:
				continue
			draw_texture_rect_region(
				picture,
				Rect2(corner + Vector2(x, y) * CELL, Vector2(CELL, CELL)),
				Rect2(Vector2(x, y) * side, Vector2(side, side)),
				Color(tone, light)
			)


## Light that runs along the vessels to the heart and swells them, one wave for every beat.
func _draw_pulses() -> void:
	var corner: Vector2 = _corner()
	var age: float = fposmod(clock * 0.42, 1.0) if not Juice.reduced_motion else 0.5
	var glow: Color = ChamberLook.PULSES[sim.world.nature]
	for vessel: PackedVector2Array in HeartRoomArt.vessels_of(sim.world.nature):
		for number: int in PULSES:
			var t: float = fposmod(age + float(number) / float(PULSES), 1.0)
			var spot: Vector2 = corner + HeartRoomArt.along(vessel, 1.0 - t) * ART
			var strength: float = sin(t * PI) * shown * _life
			LampGlow.draw(self, spot, 9.0, Color(glow, 0.5 * strength))
			LampGlow.draw(self, spot, 3.4, Color(glow.lightened(0.6), 0.75 * strength))


## Some of the lamps down there still burn.
func _draw_lamps() -> void:
	var corner: Vector2 = _corner()
	for number: int in HeartRoomArt.LAMPS.size():
		var spot: Vector2 = corner + (HeartRoomArt.LAMPS[number] + Vector2(0.5, 0.5)) * ART
		var weak: float = 0.7 + 0.3 * sin(clock * (2.1 + float(number)) + float(number) * 2.0)
		LampGlow.draw(self, spot, 13.0, Color(LAMP, 0.42 * weak * shown))
		LampGlow.draw(self, spot, 4.0, Color(LAMP, 0.8 * weak * shown))


func _draw_heart() -> void:
	var at: Vector2 = heart_spot()
	var heart: int = MineHeart.kind(sim)
	var tone: Color = Color(1.0, 0.2, 0.18) if heart == 0 else HeartTable.COLORS[heart]
	LampGlow.draw(self, at, 104.0, Color(tone, (0.2 + 0.34 * beat) * shown))
	LampGlow.draw(self, at, 52.0, Color(tone.lightened(0.35), (0.16 + 0.36 * beat) * shown))
	var picture: Texture2D = HeartRoomArt.heart(beat)
	var place: Vector2 = ((at / ART) - picture.get_size() * 0.5).round() * ART
	var dim: float = lerpf(0.25, 1.0, shown)
	draw_texture_rect(
		picture,
		Rect2(place, picture.get_size() * ART),
		false,
		Color(dim, dim, dim, minf(shown * 4.0, 1.0))
	)
