class_name RigLodeView
extends Node2D
## The lumps of RigLodes: where one lies, the vein in it shines through the rock so that it is seen
## from the shaft. On a line it hangs under the ring and climbs, slowly, with crumbs falling off.

const CELL: float = RigView.CELL
const SIZE: Vector2i = Vector2i(32, 28)
const REACH: float = 24.0
const ROCK: PackedColorArray = [
	Color("241d2c"), Color("3c3345"), Color("57495e"), Color("7a6a7c"), Color("a39399")
]
## Seconds between two glints on a lump.
const GLINT: float = 2.6

static var _pictures: Dictionary[int, ImageTexture] = {}

var sim: MineSim
var clock: float = 0.0
var _was_drawn: bool = false


func advance(now: float, camera: Vector2) -> void:
	clock = now
	var draws: bool = false
	for lump: RigLodes.Lump in sim.rigging.lodes.lumps:
		draws = draws or Vector2(lump.cell).distance_to(camera / CELL) < REACH
	for bag: RigLoads.Load in sim.rigging.loads.all:
		draws = draws or bag.heavy
	if draws or _was_drawn:
		queue_redraw()
	_was_drawn = draws


func _draw() -> void:
	if sim == null:
		return
	for lump: RigLodes.Lump in sim.rigging.lodes.lumps:
		_draw_waiting(lump)
	for cell: Vector2i in sim.rigging.lodes.veins:
		# The vein goes on in the rock behind it.
		var breath: float = 0.5 + 0.5 * sin(clock * 1.3 + float(cell.x))
		LampGlow.draw(
			self, RigView.middle(cell), 30.0, Color(RigView.BRASS[2], 0.16 + 0.1 * breath)
		)
	for bag: RigLoads.Load in sim.rigging.loads.all:
		if bag.heavy:
			_draw_climbing(bag)


func _draw_waiting(lump: RigLodes.Lump) -> void:
	var middle: Vector2 = RigView.middle(lump.cell)
	if lump.prize == HeartTable.HALF:
		HeartPlay.draw_half(self, middle, lump.cell.x < sim.heart_home.x)
		return
	var ore: int = main_ore(lump.ores)
	var color: Color = TileAtlas.ore_color(ore)
	var breath: float = 0.5 + 0.5 * sin(clock * 1.3 + float(lump.cell.x))
	LampGlow.draw(self, middle, 54.0, Color(color, 0.26 + 0.1 * breath))
	LampGlow.draw(self, middle, 24.0, Color(color.lightened(0.3), 0.3))
	var wide: Vector2 = Vector2(SIZE) * MinerPainter.ART
	var foot: Vector2 = middle + Vector2(0.0, CELL * 0.5)
	draw_texture_rect(
		picture(ore), Rect2(foot - Vector2(wide.x * 0.5, wide.y), wide), false, Color.WHITE
	)
	_draw_glint(foot - Vector2(0.0, wide.y * 0.5), wide, float(lump.cell.x))


func _draw_climbing(bag: RigLoads.Load) -> void:
	var at: Vector2 = RigLoads.place(bag) * CELL
	var ore: int = main_ore(bag.ores)
	var far: float = 0.03 if Juice.reduced_motion else 0.09
	var wide: Vector2 = Vector2(SIZE) * MinerPainter.ART
	LampGlow.draw(self, at + Vector2(0.0, 8.0), 34.0, Color(TileAtlas.ore_color(ore), 0.32))
	draw_set_transform(at, sin(clock * 2.1) * far)
	for side: float in [-1.0, 1.0]:
		var ear: Vector2 = Vector2(wide.x * 0.3 * side, 7.0)
		draw_line(Vector2.ZERO, ear, RigLineView.COAT, 2.6)
		draw_line(Vector2.ZERO, ear, RigLineView.TWINE, 1.1)
	if bag.prize == HeartTable.HALF:
		HeartPlay.draw_half(self, Vector2(0.0, 16.0), at.x < (float(sim.heart_home.x) + 0.5) * CELL)
	else:
		draw_texture_rect(picture(ore), Rect2(Vector2(-wide.x * 0.5, 3.0), wide), false)
	draw_arc(Vector2.ZERO, 2.6, 0.0, TAU, 12, RigView.BRASS[1], 1.4, true)
	draw_set_transform(Vector2.ZERO)


## A small star that runs over the vein now and then.
func _draw_glint(middle: Vector2, wide: Vector2, shift: float) -> void:
	var share: float = fposmod(clock + shift, GLINT) / 0.5
	if share > 1.0:
		return
	var at: Vector2 = middle + Vector2(lerpf(-0.3, 0.3, share) * wide.x, -share * 3.0)
	var arm: float = 4.5 * sin(share * PI)
	draw_line(at - Vector2(arm, 0.0), at + Vector2(arm, 0.0), Color(1.0, 1.0, 1.0, 0.9), 1.0)
	draw_line(at - Vector2(0.0, arm), at + Vector2(0.0, arm), Color(1.0, 1.0, 1.0, 0.9), 1.0)


## The ore there is most of by worth.
static func main_ore(ores: PackedInt32Array) -> int:
	var best: int = 0
	for ore: int in ores.size():
		if ores[ore] * Tiles.ORE_VALUE[ore] > ores[best] * Tiles.ORE_VALUE[best]:
			best = ore
	return best


static func prepare() -> void:
	for ore: int in Tiles.ORE_COUNT:
		picture(ore)


## A boulder of rock with a thick vein of ore through it.
static func picture(ore: int) -> ImageTexture:
	if _pictures.has(ore):
		return _pictures[ore]
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y, 401 + ore)
	var middle: Vector2 = Vector2(SIZE) * 0.5
	var color: Color = TileAtlas.ore_color(ore)
	var vein: PackedColorArray = [
		color.darkened(0.55), color.darkened(0.2), color, color.lightened(0.35), Color.WHITE
	]
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var gap: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5) - middle) / (middle - Vector2.ONE)
			# Corners cut off: a broken piece, not a ball.
			var edge: float = maxf(gap.length(), (absf(gap.x) + absf(gap.y)) * 0.76)
			edge += 0.05 * sin(gap.angle() * 7.0 + float(ore))
			if edge > 0.98:
				continue
			var lit: float = clampf(0.62 - gap.x * 0.28 - gap.y * 0.42 - edge * 0.12, 0.0, 1.0)
			var run: float = absf(gap.y * 0.8 + gap.x * 0.45 + 0.16 * sin(gap.x * 6.0))
			var in_vein: bool = run < 0.27 or (gap - Vector2(0.45, -0.42)).length() < 0.2
			var ramp: PackedColorArray = vein if in_vein else ROCK
			canvas.dot(x, y, PixelCanvas.blend(ramp, lit, x, y))
	canvas.outline()
	_pictures[ore] = canvas.texture()
	return _pictures[ore]
