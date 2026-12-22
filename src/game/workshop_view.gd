class_name WorkshopView
extends Control
## The inside of the winch house: board walls, tools on pegs, the great drum with the cable
## on it, a lamp that sways, and the miner beside the bench on which the part he looks at
## lies. What he owns hangs on the wall. Without a stage it is only the room, for the pages
## that need a table or a wall behind them.

## Screen units per painted pixel of the room, and of the things in it.
const PIXEL: float = 4.0
const TILE: Vector2i = Vector2i(96, 80)
const DRUM: int = 84
const BENCH: Vector2i = Vector2i(120, 30)
const WALL: PackedColorArray = [Color("1a1210"), Color("35241b"), Color("4e3626")]
const TABLE: PackedColorArray = [Color("1d120d"), Color("452c1c"), Color("67452c")]
const LAMP_LIGHT: Color = Color(1.0, 0.74, 0.4)
const SHELF_COLUMNS: int = 5

static var _wall: ImageTexture
static var _table: ImageTexture
static var _wheel: ImageTexture
static var _windings: Array[ImageTexture] = []
static var _bench: ImageTexture

var profile: Profile
## The free part of the page in which the winch and the miner stand.
var stage: Control
## A table seen from above instead of a wall.
var is_table: bool = false
## How much of the light is left at the sides, 0..1.
var dim: float = 0.0

var _clock: float = 0.0
var _part: StringName = &""
var _part_age: float = 1.0
var _joy: float = 0.0
var _turn: float = 0.0
var _miner: MinerPainter = MinerPainter.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The part that lies on the bench.
func show_part(id: StringName) -> void:
	if id != _part:
		_part = id
		_part_age = 0.0


## A part was bought: the drum turns, the miner is glad.
func fit(id: StringName) -> void:
	show_part(id)
	_joy = 1.0


func shown_part() -> StringName:
	return _part


func _process(delta: float) -> void:
	_part_age += delta
	_joy = maxf(_joy - delta * 0.9, 0.0)
	if not Juice.reduced_motion:
		_clock += delta
		_turn += delta * _joy * 5.0
	queue_redraw()


func _draw() -> void:
	var tile: Vector2 = Vector2(TILE) * PIXEL
	var picture: ImageTexture = _table_picture() if is_table else _wall_picture()
	for y: int in ceili(size.y / tile.y):
		for x: int in ceili(size.x / tile.x):
			draw_texture_rect(picture, Rect2(Vector2(x, y) * tile, tile), false)
	var sway: float = sin(_clock * 0.9) * 0.045
	if stage == null:
		LampGlow.draw(self, size * Vector2(0.5, 0.42), size.x * 0.6, Color(LAMP_LIGHT, 0.2))
	_draw_shade()
	if stage != null:
		_draw_stage(sway)


## The corners of the room lie in the dark.
func _draw_shade() -> void:
	var dark: Color = Color(Palette.BACKGROUND_DEEP, 0.72 + dim * 0.2)
	var none: Color = Color(Palette.BACKGROUND_DEEP, 0.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.BACKGROUND_DEEP, dim * 0.55))
	var deep: float = size.y * 0.42
	_fade(Rect2(0.0, 0.0, size.x, deep), dark, dark, none, none)
	_fade(Rect2(0.0, size.y - deep, size.x, deep), none, none, dark, dark)
	var side: float = size.x * 0.2
	_fade(Rect2(0.0, 0.0, side, size.y), dark, none, none, dark)
	_fade(Rect2(size.x - side, 0.0, side, size.y), none, dark, dark, none)


func _fade(box: Rect2, a: Color, b: Color, c: Color, d: Color) -> void:
	draw_polygon(
		PackedVector2Array(
			[
				box.position,
				box.position + Vector2(box.size.x, 0.0),
				box.end,
				box.position + Vector2(0.0, box.size.y)
			]
		),
		PackedColorArray([a, b, c, d])
	)


func _draw_stage(sway: float) -> void:
	var to_here: Transform2D = (
		get_global_transform().affine_inverse() * stage.get_global_transform()
	)
	var box: Rect2 = to_here * Rect2(Vector2.ZERO, stage.size)
	var unit: float = clampf(floorf(box.size.y / 96.0 * 2.0) * 0.5, 2.0, 5.0)
	var ground: float = box.end.y - 2.0 * unit
	var middle: float = box.get_center().x
	# Planks of the floor, down to the edge of the screen.
	draw_rect(Rect2(0.0, ground, size.x, size.y - ground), Color("21150f"))
	draw_rect(Rect2(0.0, ground, size.x, unit), Color("6d4a30"))
	for row: int in 6:
		var y: float = ground + unit * (6.0 + float(row) * 9.0)
		draw_rect(Rect2(0.0, y, size.x, unit), Color("140c09"))
	# The drum, with as much cable on it as the miner has.
	var wound: int = profile.level(UpgradeTable.CABLE)
	var hub: Vector2 = Vector2(middle - 24.0 * unit, ground - 34.0 * unit)
	_draw_stand(hub, ground, unit)
	draw_set_transform(hub, floorf(_turn * 8.0) / 8.0, Vector2(unit, unit))
	var corner: Vector2 = -Vector2(DRUM, DRUM) * 0.5
	draw_texture(_wheel_picture(), corner)
	draw_texture(_winding_picture(wound), corner, MineActors.cable_color(profile.cable))
	draw_set_transform(Vector2.ZERO)
	var rope: Color = MineActors.cable_color(profile.cable)
	var top: float = box.position.y - 60.0 * unit
	draw_rect(Rect2(hub.x + 23.0 * unit, top, unit * 2.0, hub.y - top), rope.darkened(0.55))
	draw_rect(Rect2(hub.x + 23.0 * unit, top, unit, hub.y - top), rope.darkened(0.15))
	_draw_lamp(Vector2(middle + 14.0 * unit, 0.0), box.position.y + 6.0 * unit, sway, unit)
	_draw_owned(box, unit)
	_draw_bench(Vector2(middle + 6.0 * unit, ground), unit)
	_miner.clock = _clock
	_miner.lamp_on = true
	_miner.rim = 0.7
	_miner.load_share = float(profile.level(UpgradeTable.BAG)) / 6.0
	_miner.squash = -0.14 * absf(sin(_joy * PI * 3.0)) * _joy
	var hop: float = absf(sin(_joy * PI * 3.0)) * _joy * 9.0
	# He is painted on the grid of the room: ART world units are one painted pixel.
	var zoom: float = unit * 1.5 / MinerPainter.ART
	var feet: Vector2 = Vector2(middle - 2.0 * unit, ground - 13.0 * 1.5 * unit - hop * unit * 0.5)
	_miner.paint(self, feet / zoom, zoom)


## Everything he has bought hangs on the wall above the bench, the rest is a chalk outline.
func _draw_owned(box: Rect2, unit: float) -> void:
	var cell: float = box.size.x / float(SHELF_COLUMNS)
	var side: float = minf(26.0 * (2.5 if unit > 3.5 else 2.0), cell * 0.9)
	var number: int = 0
	for id: StringName in UpgradeTable.IDS:
		if not profile.sells(id):
			continue
		var column: int = number % SHELF_COLUMNS
		var row: int = number / SHELF_COLUMNS
		number += 1
		var at: Vector2 = box.position
		at += Vector2((float(column) + 0.5) * cell, side * 0.6 + float(row) * side * 1.12)
		if at.y + side * 0.5 > box.end.y - 62.0 * unit:
			continue
		var place: Rect2 = Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side))
		var owned: bool = profile.level(id) > 0
		var color: Color = Color(0.95, 0.9, 0.84) if owned else Color(0.0, 0.0, 0.0, 0.3)
		draw_rect(
			Rect2(at.x - unit * 0.5, place.position.y - unit, unit, unit * 2.0), Color("8b95a0")
		)
		draw_texture_rect(Emblem.part(id), place, false, color)


func _draw_stand(hub: Vector2, ground: float, unit: float) -> void:
	for side: float in [-1.0, 1.0]:
		var foot: float = hub.x + side * 26.0 * unit
		for step: int in 17:
			var share: float = float(step) / 16.0
			var x: float = lerpf(hub.x, foot, share)
			var y: float = lerpf(hub.y, ground - 2.0 * unit, share)
			draw_rect(Rect2(x - 3.0 * unit, y, 6.0 * unit, 3.0 * unit), Color("2c1c14"))
			draw_rect(Rect2(x - 2.0 * unit, y, 4.0 * unit, 3.0 * unit), Color("6e4630"))
	draw_rect(
		Rect2(hub.x - 32.0 * unit, ground - 4.0 * unit, 64.0 * unit, 4.0 * unit), Color("4c3024")
	)
	draw_rect(Rect2(hub.x - 32.0 * unit, ground - 4.0 * unit, 64.0 * unit, unit), Color("8a5f3f"))


func _draw_bench(at: Vector2, unit: float) -> void:
	var bench: ImageTexture = _bench_picture()
	var wide: Vector2 = Vector2(46.0, float(BENCH.y)) * unit
	var corner: Vector2 = at + Vector2(8.0 * unit, -wide.y)
	draw_texture_rect_region(bench, Rect2(corner, wide), Rect2(Vector2.ZERO, wide / unit))
	if _part == &"":
		return
	var pop: float = 1.0
	if not Juice.reduced_motion:
		var age: float = minf(_part_age / 0.22, 1.0)
		pop = 0.7 + 0.3 * age + 0.16 * sin(age * PI)
	var side: float = 26.0 * unit * 1.25 * pop
	var middle: Vector2 = corner + Vector2(wide.x * 0.5, -side * 0.5 + 1.0 * unit)
	LampGlow.draw(self, middle, side * (0.95 + _joy * 0.5), Color(LAMP_LIGHT, 0.42 + _joy * 0.3))
	var half: Vector2 = Vector2(side, side) * 0.5
	draw_texture_rect(Emblem.part(_part), Rect2(middle - half, half * 2.0), false)


func _draw_lamp(from: Vector2, low: float, sway: float, unit: float) -> void:
	var long: float = low - from.y
	draw_set_transform(from, sway)
	draw_rect(Rect2(-unit * 0.5, 0.0, unit, long), Color("0d0a09"))
	for row: int in 5:
		var half: float = (3.0 + float(row) * 1.6) * unit
		var tone: Color = Color("1f4b42") if row > 0 else Color("7d8791")
		draw_rect(Rect2(-half, long + float(row) * unit, half * 2.0, unit), tone)
	draw_rect(Rect2(-3.0 * unit, long + 5.0 * unit, 6.0 * unit, 3.0 * unit), Color("fff3c4"))
	draw_set_transform(Vector2.ZERO)
	var bulb: Vector2 = from + Vector2(0.0, long + 7.0 * unit).rotated(sway)
	LampGlow.draw(self, bulb, 110.0 * unit, Color(LAMP_LIGHT, 0.26))
	LampGlow.draw(self, bulb, 34.0 * unit, Color(LAMP_LIGHT, 0.4))


## The parts of the room that are the same for every miner.
static func paint_room() -> void:
	_wall_picture()
	_table_picture()
	_bench_picture()
	_wheel_picture()
	_winding_picture(0)


## Upright boards with nails, a rail with pegs, and a seam where the tile repeats.
static func _wall_picture() -> ImageTexture:
	UiArt.finish()
	if _wall == null:
		var canvas: PixelCanvas = PixelCanvas.new(TILE.x, TILE.y, 77)
		for plank: int in 8:
			canvas.post(plank * 12, 0, 12, TILE.y, WALL)
			for streak: int in 9:
				var x: int = plank * 12 + canvas.rng.randi_range(2, 9)
				var y: int = canvas.rng.randi_range(0, TILE.y - 14)
				var tone: Color = WALL[1].lerp(WALL[0], canvas.rng.randf_range(0.2, 0.6))
				canvas.rect(x, y, 1, canvas.rng.randi_range(4, 13), tone)
		canvas.rect(0, 70, TILE.x, 6, WALL[0])
		canvas.board(0, 69, TILE.x, 6, WALL)
		for nail: int in 8:
			canvas.rect(nail * 12 + 5, 71, 2, 2, Color("7d8791"))
			canvas.dot(nail * 12 + 6, 72, Color("22262c"))
		_wall = canvas.texture()
	return _wall


static func _table_picture() -> ImageTexture:
	UiArt.finish()
	if _table == null:
		var canvas: PixelCanvas = PixelCanvas.new(TILE.x, TILE.y, 78)
		for row: int in 5:
			canvas.board(0, row * 16, TILE.x, 16, TABLE)
			for streak: int in 14:
				var tone: Color = TABLE[1].lerp(TABLE[0], canvas.rng.randf_range(0.15, 0.5))
				var x: int = canvas.rng.randi_range(0, TILE.x - 26)
				canvas.rect(x, row * 16 + canvas.rng.randi_range(2, 13), 24, 1, tone)
			canvas.rect((row * 37 + 11) % TILE.x, row * 16, 1, 16, TABLE[0])
		_table = canvas.texture()
	return _table


static func _bench_picture() -> ImageTexture:
	UiArt.finish()
	if _bench == null:
		var canvas: PixelCanvas = PixelCanvas.new(46, BENCH.y, 79)
		canvas.board(0, 0, 46, 6, SurfaceArt.WOOD)
		canvas.post(4, 6, 5, BENCH.y - 6, SurfaceArt.WOOD_OLD)
		canvas.post(37, 6, 5, BENCH.y - 6, SurfaceArt.WOOD_OLD)
		canvas.board(9, 16, 28, 4, SurfaceArt.WOOD_OLD)
		canvas.rect(13, 9, 7, 7, SurfaceArt.IRON[0])
		canvas.rect(14, 10, 5, 5, SurfaceArt.WOOD_RED[1])
		canvas.rect(24, 11, 9, 5, SurfaceArt.IRON[1])
		_bench = canvas.texture()
	return _bench


## The drum from the side: an iron wheel with spokes, a hub and bolts.
static func _wheel_picture() -> ImageTexture:
	UiArt.finish()
	if _wheel == null:
		var canvas: PixelCanvas = PixelCanvas.new(DRUM, DRUM, 80)
		for y: int in DRUM:
			for x: int in DRUM:
				var off: Vector2 = _from_hub(x, y)
				var far: float = off.length()
				if far > 29.0:
					continue
				var lit: float = _lit(off)
				var tone: Color = SurfaceArt.IRON[0].darkened(0.5)
				if far > 26.0 or far < 5.0:
					tone = SurfaceArt.IRON[0].lerp(SurfaceArt.IRON[2], lit)
				elif absf(sin(off.angle() * 3.0)) * far < 5.0:
					tone = SurfaceArt.IRON[1].darkened(0.3 - lit * 0.3)
				canvas.dot(x, y, tone)
		for bolt: int in 6:
			var at: Vector2 = Vector2.from_angle(float(bolt) * TAU / 6.0 + 0.3) * 27.5
			canvas.dot(DRUM / 2 + int(at.x), DRUM / 2 + int(at.y), Color("dfe6ec"))
		canvas.outline()
		_wheel = canvas.texture()
	return _wheel


## The turns of cable on the drum, in grey: the cable gives them its color.
static func _winding_picture(level: int) -> ImageTexture:
	UiArt.finish()
	if _windings.is_empty():
		for wound: int in UpgradeTable.max_level(UpgradeTable.CABLE) + 1:
			var canvas: PixelCanvas = PixelCanvas.new(DRUM, DRUM, 80)
			for y: int in DRUM:
				for x: int in DRUM:
					var off: Vector2 = _from_hub(x, y)
					var far: float = off.length()
					if far < 5.0 or far > 15.0 + float(wound) * 2.0:
						continue
					var tone: float = 0.55 + _lit(off) * 0.4
					if int(far) % 3 == 0:
						tone = 0.3
					canvas.dot(x, y, Color(tone, tone, tone))
			_windings.append(canvas.texture())
	return _windings[clampi(level, 0, _windings.size() - 1)]


static func _from_hub(x: int, y: int) -> Vector2:
	return Vector2(float(x) + 0.5, float(y) + 0.5) - Vector2(DRUM, DRUM) * 0.5


## 0 in the shade .. 1 towards the lamp, up and to the left.
static func _lit(off: Vector2) -> float:
	return clampf(0.5 - off.normalized().dot(Vector2(0.6, 0.8)) * 0.5, 0.0, 1.0)
