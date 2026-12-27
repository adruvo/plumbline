class_name JobArt
extends RefCounted
## Pictures of the jobs, painted in code: a small one for every slip, see Emblem for the recipes,
## the things that lie in the mine for them, and the board beside the winch.

const ICONS: PackedStringArray = [
	"l12,0,12,11,1c r9,10,7,3b t8,13,9,9s p10,14h r3,3,2,1c r3,8,2,1c r3,13,2,1c r3,18,2,1c",
	"r5,9,14,10i r7,7,10,14i l8,11,15,17,2h l15,11,8,17,2h l0,5,5,5,1b l5,5,12,3,1b l12,3,23,8,1b",
	"r11,1,3,3k o12,9,5b r7,9,11,7b r5,16,15,3g o12,20,2k r9,6,2,8h",
	"r1,14,22,9i o12,11,5c r7,4,11,4g r5,8,15,2g p10,11k p14,11k l2,2,5,5,1y l21,2,18,5,1y r10,5,3,2h",
	"r2,2,20,3i t2,5,5,7s t7,5,5,7s t12,5,5,7s t17,5,5,7s r1,19,22,3d o12,17,3r",
	"o12,11,10w o12,11,7x r11,1,3,20w r2,10,20,3w o12,11,2b r0,18,24,5u r3,17,5,1h r14,17,6,1h",
	"r6,9,11,12i r8,11,7,8k r5,7,13,2i r9,3,5,4i r5,20,13,2i l2,2,21,22,2r",
	"t4,8,17,9y l12,1,12,14,3y l6,20,12,13,3y l18,20,12,13,3y o12,12,3h l1,1,5,5,1o l1,6,4,8,1o",
	"r6,3,12,8s r4,11,16,3b t7,14,10,9i r9,5,3,3y l18,9,22,2,2w o22,2,1r",
	"r4,12,16,4s r6,16,12,2i r9,18,6,2i r6,20,12,3i l15,9,20,3,2w r12,1,7,4i r5,12,8,1h",
	(
		"r2,10,8,11y r2,8,8,2b r2,20,8,2b l6,3,6,8,1b r14,10,8,11y r14,8,8,2b r14,20,8,2b "
		+ "l18,3,18,8,1b r4,12,3,7h r16,12,3,7h"
	),
	"l12,0,12,9,2b r8,8,8,2i o12,16,7k o10,14,2y o15,18,2y r11,13,3,2h",
	"l12,0,12,23,2b r7,3,10,7k r9,5,3,2y r7,14,10,7k r12,16,3,2y r9,1,6,2i r9,12,6,2i"
]
const RATTLE: String = "r10,1,4,10w o12,14,7b o12,14,4d r5,20,14,3w p9,11h"
const LANTERN: String = (
	"r8,3,8,2b r6,8,12,2b r7,10,10,10y r9,12,5,7h r6,20,12,3b " + "l8,3,6,8,1b l16,3,18,8,1b"
)
const BOARD: Vector2i = Vector2i(40, 38)
const PAPER: PackedColorArray = [Color("a08a5c"), Color("d8c490"), Color("f4e8c0")]

static var _bell: ImageTexture
static var _wheel: Array[ImageTexture] = []
static var _board: Array[ImageTexture] = []


static func icon(kind: int) -> ImageTexture:
	return Emblem.painted(ICONS[kind])


static func rattle() -> ImageTexture:
	return Emblem.painted(RATTLE)


static func lantern() -> ImageTexture:
	return Emblem.painted(LANTERN)


## What stands in the rooms of the jobs. The things that move are drawn over it by JobView.
static func furnish(canvas: PixelCanvas, kind: int) -> void:
	var tile: int = TaleArt.TILE
	var size: Vector2i = RoomTable.size(kind) * tile
	match kind:
		RoomTable.TRAP:
			# Two posts, a beam over them and the bars that wait up there.
			canvas.board(tile, 0, size.x - tile * 2, 6, SurfaceArt.WOOD_OLD)
			for post: int in 2:
				canvas.post(
					tile + 2 + post * (size.x - tile * 2 - 10), 4, 6, tile * 2 - 5, SurfaceArt.WOOD
				)
			for bar: int in 9:
				var x: int = tile + 14 + bar * 12
				canvas.rect(x, 5, 3, 12, SurfaceArt.IRON[1])
				canvas.rect(x, 5, 1, 12, SurfaceArt.IRON[2])
				canvas.rect(x + 1, 17, 1, 3, SurfaceArt.IRON[2])
		RoomTable.WHEEL:
			# The trough that leads to the pit of the wheel, and a shaft into the rock.
			canvas.board(4, tile - 7, tile * 2 - 8, 5, SurfaceArt.WOOD_OLD)
			canvas.board(tile * 3 + 4, tile - 7, tile * 2 - 8, 5, SurfaceArt.WOOD_OLD)
			canvas.rect(tile * 2 + 8, tile * 2 + 12, tile * 2, 4, SurfaceArt.IRON[1])
			canvas.rect(tile * 2 + 8, tile * 2 + 12, tile * 2, 1, SurfaceArt.IRON[2])
		RoomTable.POOL:
			_pool(canvas, tile)
		RoomTable.TARN:
			_reeds(canvas, tile)
		RoomTable.PUDDLE:
			for reed: int in 7:
				_reed(canvas, Vector2i(tile + 6 + reed * 4 + reed / 4 * 62, tile * 2 + 2), 14)


## Pale reeds round the black water, and under its floor the cables of those who came before.
static func _pool(canvas: PixelCanvas, tile: int) -> void:
	_reeds(canvas, tile)
	var floor_at: int = tile * 6 - 2
	for coil: int in 2:
		var middle: Vector2i = Vector2i(tile * 3 + coil * 44, floor_at - 4)
		for turn: int in 4:
			canvas.rect(
				middle.x - 13 + turn, middle.y - turn * 3, 26 - turn * 2, 3, SurfaceArt.IRON[0]
			)
			canvas.rect(
				middle.x - 13 + turn, middle.y - turn * 3, 26 - turn * 2, 1, SurfaceArt.IRON[2]
			)
		canvas.beam(middle + Vector2i(11, -9), middle + Vector2i(24, 4), 2, SurfaceArt.IRON)
	for drip: int in 4:
		canvas.rect(tile * 2 + 5 + drip * 25, tile * 4, 1, 5 + (drip * 5) % 9, PAPER[2])


static func _reeds(canvas: PixelCanvas, tile: int) -> void:
	for reed: int in 10:
		var x: int = tile + 4 + reed * 5 if reed < 5 else tile * 6 - 4 - (reed - 5) * 5
		_reed(canvas, Vector2i(x, tile + 3), 15 + (reed * 7) % 11)


static func _reed(canvas: PixelCanvas, foot: Vector2i, tall: int) -> void:
	for step: int in tall:
		var bend: int = step * step / (tall * 3)
		var tone: Color = PAPER[0] if step < tall / 2 else PAPER[1]
		canvas.rect(foot.x + bend, foot.y - step, 1, 1, tone)
	canvas.rect(foot.x + tall / 3, foot.y - tall - 3, 2, 5, SurfaceArt.WOOD[1])


static func bell() -> ImageTexture:
	if _bell != null:
		return _bell
	var brass: PackedColorArray = YardArt.BRASS
	var canvas: PixelCanvas = PixelCanvas.new(26, 28, 83)
	canvas.rect(11, 1, 5, 4, SurfaceArt.IRON[1])
	for row: int in 18:
		var half: int = 5 + int(pow(float(row) / 17.0, 2.0) * 6.0) + mini(row, 2)
		for x: int in range(13 - half, 13 + half + 1):
			var light: float = 0.75 - float(x - 13 + half) / float(half * 2 + 1) * 0.7
			canvas.dot(x, 5 + row, PixelCanvas.blend(brass, light, x, row))
	canvas.rect(1, 21, 24, 3, brass[1])
	canvas.rect(1, 21, 24, 1, brass[2])
	canvas.rect(4, 12, 18, 1, brass[0])
	canvas.disc(Vector2(13.0, 25.0), 2.0, SurfaceArt.IRON[1])
	canvas.outline()
	_bell = canvas.texture()
	return _bell


## The mill wheel, turned by a part of the way to its next spoke.
static func wheel(step: int) -> ImageTexture:
	if _wheel.is_empty():
		for turn: int in 4:
			var canvas: PixelCanvas = PixelCanvas.new(38, 38, 84)
			var middle: Vector2 = Vector2(18.5, 18.5)
			for y: int in 38:
				for x: int in 38:
					var way: Vector2 = Vector2(x, y) - middle
					if way.length() > 13.0 and way.length() < 16.0:
						canvas.dot(x, y, SurfaceArt.WOOD[1 if way.y > way.x else 2])
			for spoke: int in 8:
				var angle: float = (float(spoke) + float(turn) / 4.0) * TAU / 8.0
				var end: Vector2 = middle + Vector2.from_angle(angle) * 15.0
				canvas.beam(Vector2i(middle), Vector2i(end), 2, SurfaceArt.WOOD)
				var blade: Vector2 = middle + Vector2.from_angle(angle) * 17.0
				canvas.disc(blade, 1.8, SurfaceArt.WOOD[2])
			canvas.disc(middle, 3.4, SurfaceArt.IRON[1])
			canvas.disc(middle - Vector2.ONE, 1.4, SurfaceArt.IRON[2])
			canvas.outline()
			_wheel.append(canvas.texture())
	return _wheel[posmod(step, _wheel.size())]


## The board on its two posts with so many slips on it.
static func board(slips: int) -> ImageTexture:
	if _board.is_empty():
		for many: int in 3:
			var canvas: PixelCanvas = PixelCanvas.new(BOARD.x, BOARD.y, 85)
			canvas.post(4, 4, 4, 33, SurfaceArt.WOOD_OLD)
			canvas.post(BOARD.x - 8, 4, 4, 33, SurfaceArt.WOOD_OLD)
			for plank: int in 3:
				canvas.board(2, 5 + plank * 6, BOARD.x - 4, 6, SurfaceArt.WOOD)
			canvas.board(0, 1, BOARD.x, 4, SurfaceArt.WOOD_OLD)
			for slip: int in many:
				var x: int = 5 + slip * 16
				canvas.rect(x, 7, 13, 14, PAPER[2])
				canvas.rect(x, 20, 13, 1, PAPER[0])
				canvas.rect(x + 12, 7, 1, 14, PAPER[1])
				canvas.rect(x + 3, 11, 6, 4, Color("7a5a3a"))
				canvas.rect(x + 2, 17, 8, 1, PAPER[0])
				canvas.disc(Vector2(x + 6.0, 7.0), 1.2, Color("d9463c"))
			canvas.outline()
			_board.append(canvas.texture())
	return _board[clampi(slips, 0, 2)]
