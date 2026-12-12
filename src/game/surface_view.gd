class_name SurfaceView
extends Node2D
## The world above ground: dusk sky, far hills, the winch derrick with its turning spool
## and the shop hut with a lantern. Drawn in art pixels behind the tiles.

const CELL: float = 16.0
const SKY_TOP: Color = Color("0d1024")
const SKY_MID: Color = Color("3a2244")
const SKY_LOW: Color = Color("c9583a")
const HILL_FAR: Color = Color("2a1a36")
const HILL_NEAR: Color = Color("1a1222")
const WOOD: Color = Color("5a3a24")
const WOOD_DARK: Color = Color("33201a")
const METAL: Color = Color("9aa5b1")

var sim: MineSim
var clock: float = 0.0

var _stars: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for star: int in 90:
		_stars.append(Vector2(rng.randf_range(-320.0, 820.0), rng.randf_range(-330.0, -70.0)))


func _draw() -> void:
	var left: float = -400.0
	var width: float = 1300.0
	var bands: int = 22
	for band: int in bands:
		var t: float = float(band) / float(bands - 1)
		var color: Color = SKY_TOP.lerp(SKY_MID, clampf(t * 1.6, 0.0, 1.0))
		color = color.lerp(SKY_LOW, clampf((t - 0.55) / 0.45, 0.0, 1.0) ** 1.6)
		draw_rect(Rect2(left, -340.0 + float(band) * 16.0, width, 16.0), color)
	for index: int in _stars.size():
		var blink: float = 0.5 + 0.5 * sin(clock * (0.6 + float(index % 5) * 0.3) + float(index))
		var fade: float = clampf((-90.0 - _stars[index].y) / 120.0, 0.0, 1.0)
		draw_rect(Rect2(_stars[index].floor(), Vector2.ONE), Color(1.0, 0.95, 0.85, blink * fade))
	draw_circle(Vector2(410.0, -150.0), 15.0, Color("ffe9c2"))
	draw_circle(Vector2(404.0, -154.0), 13.0, SKY_MID.lerp(SKY_TOP, 0.4))
	_hills(HILL_FAR, -46.0, 30.0, 0.011, 1.3)
	_hills(HILL_NEAR, -22.0, 20.0, 0.019, 4.1)
	_draw_hut()
	_draw_yard()
	_draw_derrick()
	# Grass tufts along the top of the ground.
	for x: int in range(-8, MineWorld.WIDTH + 8):
		var tuft: int = absi(x * 7919) % 5
		var base: Vector2 = Vector2(float(x) * CELL + float(tuft) * 2.0, 0.0)
		draw_rect(Rect2(base + Vector2(0.0, -2.0), Vector2(1.0, 2.0)), Color("3d5a3a"))
		draw_rect(Rect2(base + Vector2(4.0, -3.0), Vector2(1.0, 3.0)), Color("2c4430"))
		draw_rect(Rect2(base + Vector2(9.0, -1.0), Vector2(1.0, 1.0)), Color("4d6e42"))


func _hills(color: Color, base: float, height: float, frequency: float, phase: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	points.append(Vector2(-400.0, 0.0))
	for step: int in 66:
		var x: float = -400.0 + float(step) * 20.0
		var ridge: float = (
			sin(x * frequency + phase) * 0.6 + sin(x * frequency * 2.7 + phase * 2.0) * 0.4
		)
		points.append(Vector2(x, base - (ridge * 0.5 + 0.5) * height))
	points.append(Vector2(900.0, 0.0))
	draw_colored_polygon(points, color)


func _draw_derrick() -> void:
	var x: float = (float(MineWorld.SHAFT_X) + 0.5) * CELL
	var top: Vector2 = Vector2(x, -46.0)
	draw_line(Vector2(x - 17.0, 0.0), top, WOOD_DARK, 3.0)
	draw_line(Vector2(x + 17.0, 0.0), top, WOOD_DARK, 3.0)
	draw_line(Vector2(x - 17.0, 0.0), top, WOOD, 1.5)
	draw_line(Vector2(x + 17.0, 0.0), top, WOOD, 1.5)
	draw_line(Vector2(x - 11.0, -16.0), Vector2(x + 11.0, -16.0), WOOD, 1.5)
	draw_line(Vector2(x - 11.0, -16.0), Vector2(x + 6.0, -30.0), WOOD_DARK, 1.0)
	draw_line(Vector2(x + 11.0, -16.0), Vector2(x - 6.0, -30.0), WOOD_DARK, 1.0)
	# Spool: turns with the length of cable that is out.
	var used: float = sim.cable_used() if sim != null else 0.0
	var hub: Vector2 = Vector2(x, -38.0)
	draw_circle(hub, 6.5, WOOD_DARK)
	draw_circle(hub, 5.0, Color("7fbfb0"))
	draw_circle(hub, 2.0, METAL)
	for spoke: int in 4:
		var angle: float = used * 1.4 + float(spoke) * PI * 0.5
		draw_line(hub, hub + Vector2.RIGHT.rotated(angle) * 5.0, WOOD_DARK, 1.0)
	draw_rect(Rect2(x - 2.0, -49.0, 4.0, 3.0), METAL)
	if sim != null and not sim.cable_cut:
		draw_line(hub, Vector2(x, -8.0), Color("9be8d6", 0.7), 1.0)
	# Lantern on the frame.
	var glow: float = 0.75 + 0.25 * sin(clock * 5.0 + sin(clock * 13.0))
	draw_circle(Vector2(x + 13.0, -20.0), 26.0, Color(1.0, 0.72, 0.3, 0.05 * glow))
	draw_circle(Vector2(x + 13.0, -20.0), 14.0, Color(1.0, 0.72, 0.3, 0.09 * glow))
	draw_circle(Vector2(x + 13.0, -20.0), 7.0, Color(1.0, 0.78, 0.4, 0.16 * glow))
	draw_line(Vector2(x + 13.5, -27.0), Vector2(x + 13.5, -22.0), WOOD_DARK, 1.0)
	draw_rect(Rect2(x + 12.0, -22.0, 3.0, 4.0), Color(1.0, 0.82, 0.45, glow))


func _draw_hut() -> void:
	var x: float = (float(MineWorld.SHAFT_X) + 2.6) * CELL
	draw_rect(Rect2(x, -26.0, 44.0, 26.0), WOOD_DARK)
	draw_rect(Rect2(x + 2.0, -24.0, 40.0, 24.0), WOOD)
	for plank: int in 5:
		draw_rect(Rect2(x + 2.0 + float(plank) * 8.0, -24.0, 1.0, 24.0), WOOD_DARK)
	var roof: PackedVector2Array = PackedVector2Array(
		[Vector2(x - 5.0, -26.0), Vector2(x + 22.0, -42.0), Vector2(x + 49.0, -26.0)]
	)
	draw_colored_polygon(roof, Color("7a2f2a"))
	draw_line(roof[0], roof[1], Color("a8443c"), 1.5)
	var glow: float = 0.8 + 0.2 * sin(clock * 4.0)
	draw_rect(Rect2(x + 8.0, -18.0, 10.0, 9.0), Color(1.0, 0.78, 0.36, glow))
	draw_rect(Rect2(x + 12.5, -18.0, 1.0, 9.0), WOOD_DARK)
	draw_rect(Rect2(x + 26.0, -17.0, 11.0, 17.0), WOOD_DARK)
	draw_circle(Vector2(x + 13.0, -13.0), 30.0, Color(1.0, 0.72, 0.3, 0.05 * glow))
	draw_circle(Vector2(x + 13.0, -13.0), 16.0, Color(1.0, 0.72, 0.3, 0.09 * glow))
	# Light from the window and the open door lies on the ground.
	var pool: PackedVector2Array = PackedVector2Array(
		[
			Vector2(x + 6.0, 0.0),
			Vector2(x + 20.0, 0.0),
			Vector2(x + 30.0, 3.0),
			Vector2(x - 2.0, 3.0)
		]
	)
	draw_colored_polygon(pool, Color(1.0, 0.75, 0.35, 0.16 * glow))
	draw_rect(Rect2(x + 28.0, -15.0, 7.0, 15.0), Color(1.0, 0.7, 0.32, 0.55 * glow))
	draw_rect(Rect2(x + 30.0, -9.0, 3.0, 9.0), WOOD_DARK)
	# Chimney with smoke that drifts off.
	draw_rect(Rect2(x + 34.0, -44.0, 5.0, 12.0), Color("4a3a3a"))
	draw_rect(Rect2(x + 33.0, -45.0, 7.0, 2.0), Color("2e2428"))
	for puff: int in 5:
		var age: float = fmod(clock * 0.22 + float(puff) * 0.2, 1.0)
		var at: Vector2 = Vector2(x + 36.5 + age * 14.0 + sin(age * 6.0 + float(puff)) * 2.0, -47.0)
		at.y -= age * 26.0
		draw_circle(at, 2.0 + age * 4.0, Color(0.78, 0.7, 0.8, 0.22 * (1.0 - age)))
	# Sign with a coin.
	draw_rect(Rect2(x + 25.0, -36.0, 14.0, 9.0), Color("d9b25a"))
	draw_circle(Vector2(x + 32.0, -31.5), 2.6, Color("7a4b2a"))


## Things around the shaft that make the surface a place: crates of ore, a cart, a fence.
func _draw_yard() -> void:
	var x: float = (float(MineWorld.SHAFT_X) - 3.4) * CELL
	for crate: int in 3:
		var at: Vector2 = Vector2(x + float(crate % 2) * 9.0 + float(crate / 2) * 4.0, -8.0)
		at.y -= float(crate / 2) * 8.0
		draw_rect(Rect2(at, Vector2(8.0, 8.0)), WOOD_DARK)
		draw_rect(Rect2(at + Vector2(1.0, 1.0), Vector2(6.0, 6.0)), WOOD)
		draw_line(at + Vector2(1.0, 1.0), at + Vector2(7.0, 7.0), WOOD_DARK, 1.0)
	draw_rect(Rect2(x + 1.0, -10.0, 2.0, 2.0), Color("f0a25a"))
	draw_rect(Rect2(x + 4.0, -11.0, 2.0, 3.0), Color("f7d14a"))
	var fence: float = (float(MineWorld.SHAFT_X) - 9.5) * CELL
	for post: int in 7:
		var at: float = fence + float(post) * 12.0
		draw_rect(Rect2(at, -9.0, 2.0, 9.0), WOOD_DARK)
		draw_rect(Rect2(at, -9.0, 1.0, 9.0), WOOD)
	draw_rect(Rect2(fence, -7.0, 74.0, 1.0), WOOD)
	draw_rect(Rect2(fence, -4.0, 74.0, 1.0), WOOD_DARK)
	# A warm ring of light at the mouth of the shaft.
	var mouth: float = (float(MineWorld.SHAFT_X) + 0.5) * CELL
	var glow: float = 0.8 + 0.2 * sin(clock * 5.0 + sin(clock * 13.0))
	var lit: PackedVector2Array = PackedVector2Array(
		[
			Vector2(mouth - 20.0, 0.0),
			Vector2(mouth + 30.0, 0.0),
			Vector2(mouth + 40.0, 3.0),
			Vector2(mouth - 28.0, 3.0)
		]
	)
	draw_colored_polygon(lit, Color(1.0, 0.75, 0.35, 0.12 * glow))
