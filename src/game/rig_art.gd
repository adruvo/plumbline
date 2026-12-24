class_name RigArt
extends RefCounted
## Pictures of the rigging, painted once in the grid of the miner.

const CLOTH: PackedColorArray = [
	Color("4a3018"), Color("6e4c2a"), Color("8f683c"), Color("b58e5c"), Color("d2b07c")
]
const SIZE: Vector2i = Vector2i(24, 26)

static var _sack: ImageTexture


## A sack of ore, tied at the neck: light from the upper left, a patch, folds under the cord.
static func sack() -> ImageTexture:
	if _sack != null:
		return _sack
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y, 341)
	canvas.disc(Vector2(11.5, 17.0), 8.4, CLOTH[1])
	canvas.disc(Vector2(10.5, 16.0), 7.0, CLOTH[2])
	canvas.disc(Vector2(8.5, 14.0), 4.2, CLOTH[3])
	canvas.disc(Vector2(7.5, 13.0), 1.8, CLOTH[4])
	canvas.rect(6, 23, 12, 2, CLOTH[0])
	# The neck and the ears of the cloth over it.
	canvas.rect(9, 6, 6, 4, CLOTH[2])
	canvas.rect(8, 7, 8, 2, RigLineView.TWINE)
	canvas.rect(7, 3, 3, 4, CLOTH[3])
	canvas.rect(13, 2, 3, 5, CLOTH[1])
	canvas.rect(10, 4, 3, 3, CLOTH[2])
	for fold: int in 3:
		canvas.rect(8 + fold * 3, 10, 1, 3 + fold % 2, CLOTH[1])
	canvas.rect(13, 16, 5, 5, CLOTH[3])
	for stitch: int in 3:
		canvas.dot(13 + stitch * 2, 15, CLOTH[0])
		canvas.dot(12, 16 + stitch * 2, CLOTH[0])
	canvas.outline()
	_sack = canvas.texture()
	return _sack
