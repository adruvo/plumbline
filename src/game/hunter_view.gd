class_name HunterView
extends Node2D
## The creature that hears the drill, see MineHunter. The rock is dark, so it is told by its
## light and by the crumbs it pushes out of its way; when it gets ready to strike it stands
## still, opens up and a mark stands over it.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const REACH: float = 18.0
## Seconds the crumbs of its burrow lie in the picture, and how many a tile leaves.
const TRAIL_SECONDS: float = 1.5
const CRUMBS: int = 5
const MARK: Color = Color("ffe38a")
const BITE_KEYS: PackedStringArray = [
	"GAME_BIT_ORE", "GAME_BIT_CABLE", "GAME_BIT_HEAT", "GAME_BIT_CLAMP", "GAME_BIT_AIR"
]

var sim: MineSim
var view: MineView
var clock: float = 0.0

## Crumbs as (x, y, age).
var _trail: Array[Vector3] = []
var _last: Vector2i = Vector2i(-9, -9)
var _flip: float = 1.0
var _was_drawn: bool = false


func _exit_tree() -> void:
	HunterArt.finish()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Call for every event HUNTER, after the feedback has had it.
func handle(event: Vector4i, feedback: MineFeedback) -> void:
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * CELL
	var hunter: MineHunter = sim.tales.hunter
	var glow: Color = HunterArt.GLOW[clampi(hunter.kind, 1, HunterArt.COUNT) - 1]
	match event.w:
		MineHunter.Sign.WAKE:
			_sound(&"hunter_wake", center, 1.25 - 0.1 * float(hunter.kind), -2.0)
			if hunter.prey == RigPrey.NOWHERE:
				feedback.say(center, "GAME_HEARD", glow)
				feedback.tip.call("TIP_HUNTER", &"")
			else:
				feedback.tip.call("TIP_HUNTER_LINE", &"")
			view.moments.wave(center, glow, 0.5, 1.1)
		MineHunter.Sign.CALM:
			feedback.say(center, "GAME_LOST_YOU", Palette.ACCENT_BRIGHT)
		MineHunter.Sign.LUNGE:
			_sound(&"hunter_ready", center, 1.2 - 0.08 * float(hunter.kind), 0.0)
			feedback.tip.call("TIP_LUNGE_CABLE" if hunter.bites_cable() else "TIP_LUNGE", &"")
		MineHunter.Sign.BITE:
			_sound(&"hunter_bite", center, 1.0, 2.0)
			feedback.say(center, BITE_KEYS[hunter.bite()], Palette.negative())
			view.actors.pluck(1.0)
			if not hunter.bites_cable():
				view.actors.hurt_left = MineActors.HURT_SECONDS
				view.fx.burst(center, Palette.negative(), 12, 70.0, 0.4, 0.5)
			else:
				view.fx.burst(center, MineActors.cable_color(sim.cable), 14, 70.0, 0.6, 0.6)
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
	var hunter: MineHunter = sim.tales.hunter
	var about: bool = hunter.mood != MineHunter.Mood.NONE
	for at: int in range(_trail.size() - 1, -1, -1):
		_trail[at].z += delta
		if _trail[at].z > TRAIL_SECONDS:
			_trail.remove_at(at)
	if about and hunter.at != _last:
		_step(hunter)
	var draws: bool = about or not _trail.is_empty()
	if draws and Vector2(hunter.at).distance_to(view.camera / CELL) > REACH:
		draws = false
	if draws or _was_drawn:
		queue_redraw()
	_was_drawn = draws


## It pushed into the next tile: crumbs fly, and it can be heard.
func _step(hunter: MineHunter) -> void:
	var way: Vector2i = hunter.at - _last
	_last = hunter.at
	if way.x != 0 and absi(way.x) < 3:
		_flip = float(signi(way.x))
	if hunter.mood == MineHunter.Mood.SLEEP:
		return
	var middle: Vector2 = (Vector2(hunter.from) + Vector2(0.5, 0.5)) * CELL
	if sim.world.is_solid(hunter.at.x, hunter.at.y):
		_sound(&"hunter_dig", middle, randf_range(0.85, 1.15), -9.0)
	for crumb: int in CRUMBS:
		var spot: Vector2 = middle + Vector2(randf_range(-7.0, 7.0), randf_range(-6.0, 7.0))
		_trail.append(Vector3(spot.x, spot.y, randf_range(0.0, 0.3)))


func _draw() -> void:
	if sim == null or not _was_drawn:
		return
	var hunter: MineHunter = sim.tales.hunter
	for crumb: Vector3 in _trail:
		var share: float = crumb.z / TRAIL_SECONDS
		var tone: Color = Color(0.72, 0.62, 0.54, 0.75 * (1.0 - share))
		var side: float = 2.0 if crumb.z < 0.6 else 1.0
		_block(Vector2(crumb.x, crumb.y + share * share * 3.0), Vector2(side, side), tone)
	if hunter.mood != MineHunter.Mood.NONE:
		_draw_it(hunter)


func _draw_it(hunter: MineHunter) -> void:
	var glow: Color = HunterArt.GLOW[hunter.kind - 1]
	var place: Vector2 = hunter.place(view.alpha) * CELL
	var cell: Vector2i = hunter.at
	var lit: float = float(sim.light.light_at(cell.x, cell.y)) / 255.0
	if hunter.mood == MineHunter.Mood.SLEEP:
		# Asleep in its den: a faint breath of light, and the body where the lamp falls on it.
		var breath: float = 0.5 + 0.5 * sin(clock * 1.6)
		LampGlow.draw(self, place, 24.0, Color(glow, 0.16 + 0.08 * breath))
		if lit > 0.05:
			_stamp(
				hunter.kind, 0, place, Color(Color.WHITE.darkened(0.3), clampf(lit * 1.6, 0.0, 1.0))
			)
		return
	var ready: bool = hunter.mood == MineHunter.Mood.LUNGE
	LampGlow.draw(self, place, 46.0 if ready else 38.0, Color(glow, 0.46 if ready else 0.36))
	if ready:
		var prey: Vector2i = hunter.target(sim) if hunter.bites_cable() else sim.cell
		if prey.x != cell.x:
			_flip = float(signi(prey.x - cell.x))
		# It creeps up a little until it strikes.
		var push: float = 1.0 - float(hunter.left) / float(maxi(hunter.total, 1))
		place += (Vector2(prey) - Vector2(cell)) * CELL * (0.32 * push * push - 0.06)
	var frame: int = HunterArt.STRIKE if ready else int(clock * 7.0) % HunterArt.WALKS
	var shade: float = 0.1 * (1.0 - lit)
	_stamp(hunter.kind, frame, place, Color.WHITE.darkened(shade))
	if ready:
		var top: Vector2 = place + Vector2(0.0, -23.0)
		_block(top + Vector2(-1.5, -1.0) * ART, Vector2(5.0, 11.0), PixelCanvas.OUTLINE)
		_block(top + Vector2(-0.5, 0.0) * ART, Vector2(3.0, 5.0), MARK)
		_block(top + Vector2(-0.5, 6.5) * ART, Vector2(3.0, 3.0), MARK)


func _stamp(kind: int, frame: int, place: Vector2, tint: Color) -> void:
	draw_set_transform((place / ART).round() * ART, 0.0, Vector2(ART * _flip, ART))
	draw_texture(HunterArt.picture(kind, frame), -HunterArt.MIDDLE, tint)
	draw_set_transform(Vector2.ZERO)


## A block of art pixels, on their grid.
func _block(at: Vector2, block: Vector2, color: Color) -> void:
	draw_rect(Rect2((at / ART).round() * ART, block * ART), color)
