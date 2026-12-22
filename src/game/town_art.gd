class_name TownArt
extends RefCounted
## The mining town behind the yard in five sizes: from a few poor huts to a town with a second
## row of houses, a chapel, water towers and tall stacks, as the player's ore pays for it. The
## lights are a picture of their own, so they burn as bright at night as at dusk.

## Wall, lit side, roof, rim. The row behind is a little paler.
const NEAR: PackedColorArray = [Color("3a3050"), Color("4f4268"), Color("4a2a42"), Color("74486a")]
const FAR: PackedColorArray = [Color("4a3a5c"), Color("5a4a70"), Color("5a3450"), Color("7a4e70")]
const GLASS: PackedColorArray = SurfaceArt.GLASS
const SIZE: Vector2i = Vector2i(640, 66)
const STEPS: int = 5
## From which step on each place of the row is built up, and what stands there.
const PLACES: Array[Dictionary] = [
	{"from": 0},
	{"from": 2},
	{"from": 1, "kind": "chapel"},
	{"from": 0},
	{"from": 1},
	{"from": 2},
	{"from": 0, "kind": "tower"},
	{"from": 3},
	{"from": 1},
	{"from": 0},
	{"from": 2, "kind": "stack"},
	{"from": 1},
	{"from": 0},
	{"from": 2},
	{"from": 3, "kind": "tower"},
	{"from": 1},
	{"from": 2},
	{"from": 0},
	{"from": 3},
	{"from": 1},
	{"from": 2}
]

var houses: ImageTexture
var lights: ImageTexture

var _body: PixelCanvas
var _light: PixelCanvas
var _tones: PackedColorArray = NEAR
var _step: int = 0


func _init(step: int) -> void:
	_step = step
	_body = PixelCanvas.new(SIZE.x, SIZE.y, 21)
	_light = PixelCanvas.new(SIZE.x, SIZE.y, 22)
	if step >= 3:
		_tones = FAR
		_row(97, 13, 12, step - 3)
	_tones = NEAR
	_row(21, 0, 4, step)
	houses = _body.texture()
	lights = _light.texture()


## One row of the town. up: how much higher it stands. grown: which places are built.
func _row(seed_value: int, up: int, start: int, grown: int) -> void:
	_body.rng.seed = seed_value
	var ground: int = SIZE.y
	var x: int = start
	for place: Dictionary in PLACES:
		if x > SIZE.x - 40:
			break
		var wide: int = _body.rng.randi_range(16, 28)
		var high: int = _body.rng.randi_range(12, 22) + up + mini(_step, 3) * 2
		var gap: int = _body.rng.randi_range(1, 7)
		var from: int = place["from"]
		if grown < from:
			_tree(x + wide / 2, ground - up)
		else:
			match str(place.get("kind", "house")):
				"chapel":
					_chapel(x, ground - up)
					wide = 22
				"tower":
					_water_tower(x, ground - up)
					wide = 18
				"stack":
					_house(x, ground, wide, high)
					_stack(x + wide - 8, ground)
				_:
					_house(x, ground, wide, high)
		x += wide + gap


func _tree(x: int, ground: int) -> void:
	for row: int in 12:
		var half: int = (row * 3 / 8 + row % 3) / 2 + 1
		_body.rect(x - half, ground - 14 + row, half * 2 + 1, 1, _tones[0].darkened(0.2))
	_body.rect(x, ground - 3, 1, 3, _tones[2])


func _house(x: int, ground: int, wide: int, high: int) -> void:
	var top: int = ground - high
	_body.rect(x, top, wide, high, _tones[0])
	_body.rect(x, top, 2, high, _tones[1])
	for row: int in (wide / 2 + 1) / 2 + 1:
		var inset: int = row * 2
		_body.rect(x - 1 + inset, top - 1 - row, wide + 2 - inset * 2, 1, _tones[2])
	_body.rect(x - 1, top - 1, wide + 2, 1, _tones[3])
	# The richer the town, the more of its windows burn.
	var burning: float = 0.24 + 0.09 * float(_step)
	for row: int in range(top + 3, ground - 5, 6):
		for column: int in range(x + 3, x + wide - 4, 5):
			if _light.rng.randf() < burning:
				_window(column, row, 2, 3)
			else:
				_body.rect(column, row, 2, 3, _tones[0].darkened(0.3))


func _window(x: int, y: int, wide: int, high: int) -> void:
	_light.rect(x, y, wide, high, GLASS[0])
	_light.rect(x, y + high / 3, maxi(wide / 2, 1), maxi(high / 3, 1), GLASS[1])


func _chapel(x: int, ground: int) -> void:
	var top: int = ground - 16
	_body.rect(x, top, 22, 16, _tones[0])
	_body.rect(x, top, 2, 16, _tones[1])
	for row: int in 6:
		_body.rect(x - 1 + row * 2, top - 1 - row, 24 - row * 4, 1, _tones[2])
	_body.rect(x + 7, top - 22, 8, 16, _tones[0])
	_body.rect(x + 7, top - 22, 1, 16, _tones[1])
	for row: int in 8:
		_body.rect(x + 7 + row / 2, top - 23 - row, 8 - (row / 2) * 2, 1, _tones[2])
	_body.rect(x + 10, top - 34, 2, 4, _tones[3])
	_body.rect(x + 9, top - 33, 4, 1, _tones[3])
	# The bell is lit from inside.
	_window(x + 9, top - 18, 4, 4)
	_window(x + 9, top + 6, 4, 6)


func _water_tower(x: int, ground: int) -> void:
	var bottom: int = ground - 20
	for leg: int in [1, 6, 11, 16]:
		_body.rect(x + leg, bottom, 1, 20, _tones[1])
	_body.beam(Vector2i(x + 1, bottom + 2), Vector2i(x + 16, bottom + 12), 1, _tones)
	_body.beam(Vector2i(x + 16, bottom + 2), Vector2i(x + 1, bottom + 12), 1, _tones)
	_body.rect(x, bottom - 12, 18, 12, _tones[0])
	_body.rect(x, bottom - 12, 3, 12, _tones[1])
	for band: int in [bottom - 10, bottom - 4]:
		_body.rect(x, band, 18, 1, _tones[3])
	for row: int in 6:
		_body.rect(x - 1 + row * 2, bottom - 13 - row, 20 - row * 4, 1, _tones[2])


func _stack(x: int, ground: int) -> void:
	var tall: int = 40 + _step * 4
	_body.rect(x, ground - tall, 5, tall - 12, _tones[0])
	_body.rect(x, ground - tall, 1, tall - 12, _tones[1])
	_body.rect(x - 1, ground - tall - 1, 7, 2, _tones[3])
	_light.rect(x + 1, ground - tall - 1, 3, 1, Color("ff6a4a"))
