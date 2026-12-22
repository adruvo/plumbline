class_name EndPicture
extends Control
## The picture over the results: how this descent ended. The miner who lies in the dark
## beside his lamp, the heart on its way up into the light, or the ride home with a full bag.

enum Scene { FALLEN, HEART, HOME }

const CELL: float = 16.0
const HEIGHT: float = 210.0
## Where a list of attempts needs the room.
const HEIGHT_LOW: float = 130.0
## World units shown from top to bottom.
const TALL: float = 50.0
const TALL_FALLEN: float = 34.0
## Rows and columns of rock around the shaft.
const FLOOR: float = 28.0
## Steps of a worn edge along one tile.
const EDGE_DOTS: int = 14

var scene: Scene = Scene.HOME
var cable: int = CableTable.LINE

var _clock: float = 0.0
var _miner: MinerPainter = MinerPainter.new()


static func create(what: Scene) -> EndPicture:
	var made: EndPicture = EndPicture.new()
	made.scene = what
	made.custom_minimum_size = Vector2(0.0, HEIGHT)
	made.clip_contents = true
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return made


func _process(delta: float) -> void:
	if not Juice.reduced_motion:
		_clock += delta
	queue_redraw()


func _draw() -> void:
	var tall: float = TALL_FALLEN if scene == Scene.FALLEN else TALL
	var zoom: float = size.y / tall
	var area: Vector2 = Vector2(size.x / zoom, tall)
	var middle: float = roundf(area.x * 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(zoom, zoom))
	_draw_rock(area, middle)
	match scene:
		Scene.FALLEN:
			_draw_fallen(middle, zoom)
		Scene.HEART:
			_draw_heart(middle, zoom)
		_:
			_draw_home(middle, zoom)
	draw_set_transform(Vector2.ZERO)
	draw_style_box(_rim(), Rect2(Vector2.ZERO, size))


static func _rim() -> StyleBoxFlat:
	var rim: StyleBoxFlat = StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = Color("0d0a09")
	rim.set_border_width_all(6)
	rim.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	return rim


## Rock on both sides of the shaft and the back wall in it, lit from where the light is.
func _draw_rock(area: Vector2, middle: float) -> void:
	var atlas: Texture2D = MineView.atlas_texture()
	var kind: int = Tiles.SHALE
	var back: int = 1
	var light: Vector2 = Vector2(middle, 0.0)
	var warm: Color = Color(1.0, 0.86, 0.68)
	if scene == Scene.FALLEN:
		kind = Tiles.STONE
		back = 0
		light = Vector2(middle + 9.0, FLOOR - 4.0)
	elif scene == Scene.HEART:
		kind = Tiles.SINEW
		back = 5
		light = Vector2(middle, 24.0)
		warm = Color(1.0, 0.7, 0.62)
	var reach: float = 62.0 if scene == Scene.FALLEN else 105.0
	var from: float = fposmod(middle - CELL * 1.5, CELL) - CELL
	var holes: PackedVector2Array = PackedVector2Array()
	for y: int in ceili(area.y / CELL) + 1:
		for x: int in ceili(area.x / CELL) + 2:
			var at: Vector2 = Vector2(from + float(x) * CELL, float(y) * CELL - 4.0)
			var open: bool = _is_open(at, middle)
			var variant: int = TileAtlas.variant_at(x, y)
			var cell: int = kind * TileAtlas.VARIANTS + variant
			var share: float = 1.0
			if open:
				cell = TileAtlas.BACK_FIRST + back * TileAtlas.VARIANTS + variant
				share = 0.55
			var corners: PackedVector2Array = PackedVector2Array()
			var tones: PackedColorArray = PackedColorArray()
			var places: PackedVector2Array = PackedVector2Array()
			var source: Rect2 = TileAtlas.region(cell)
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var spot: Vector2 = at + corner * CELL
				var near: float = 1.1 - spot.distance_to(light) / reach
				near = clampf(near, 0.05, 1.0) * share
				corners.append(spot)
				tones.append(Color(warm.r * near, warm.g * near, warm.b * near))
				places.append((source.position + corner * source.size) / atlas.get_size())
			draw_polygon(corners, tones, places, atlas)
			if open:
				holes.append(at)
	for hole: Vector2 in holes:
		_draw_edges(hole, middle, light, reach, warm)


## Whether the tile with this corner is dug out.
func _is_open(at: Vector2, middle: float) -> bool:
	var off: float = absf(at.x + CELL * 0.5 - middle)
	if scene != Scene.FALLEN:
		return off < CELL * 1.6 or at.y < 0.0
	return at.y < FLOOR - 1.0 and off < CELL * 3.6 and (at.y > 8.0 or off < CELL * 0.6)


## The edge of the rock round an open tile, worn like in the mine: a dark line in steps and a
## lit one behind it.
func _draw_edges(at: Vector2, middle: float, light: Vector2, reach: float, warm: Color) -> void:
	var dot: float = CELL / float(EDGE_DOTS)
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		if _is_open(at + way * CELL, middle):
			continue
		var along: Vector2 = way.orthogonal().abs()
		var start: Vector2 = at + Vector2(maxf(way.x, 0.0), maxf(way.y, 0.0)) * CELL
		for step: int in EDGE_DOTS:
			var spot: Vector2 = start + along * dot * float(step)
			var seed_at: int = absi(roundi(spot.x * 7.0) * 73 + roundi(spot.y * 7.0) * 151)
			var bite: float = dot * float(1 + (seed_at / 3) % 3)
			var near: float = clampf(1.25 - spot.distance_to(light) / reach, 0.05, 1.0)
			# The rock is bitten one to three dots deep, so no edge reads as a ruler.
			_draw_dot(spot, way, -dot, dot + bite, dot, Color("0d0a10"))
			_draw_dot(spot, way, bite, dot, dot, Color(warm * near * 0.5, 1.0))


## A strip one dot wide that begins from away from the edge and is long that far into the rock.
func _draw_dot(
	at: Vector2, way: Vector2, from: float, long: float, dot: float, tone: Color
) -> void:
	var begin: Vector2 = at + way * from
	var across: Vector2 = way.orthogonal().abs() * dot
	draw_rect(Rect2(begin, way * long + across).abs(), tone)


func _paint_miner(at: Vector2, zoom: float) -> void:
	_miner.clock = _clock
	_miner.rim = 0.8
	_miner.paint(self, at, zoom)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(zoom, zoom))


func _draw_rope(from: Vector2, to: Vector2, bow: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	for step: int in 17:
		var share: float = float(step) / 16.0
		points.append(from.lerp(to, share) + Vector2(sin(share * PI) * bow, 0.0))
		colors.append(MineActors.cable_color(cable))
	RopePainter.paint(self, cable, points, colors)


## His lamp has rolled out of reach and flickers.
func _draw_fallen(middle: float, zoom: float) -> void:
	var weak: float = 0.75 + 0.25 * sin(_clock * 2.1)
	if not Juice.fewer_flashes and fmod(_clock, 3.7) > 3.5:
		weak = 0.2
	var lamp: Vector2 = Vector2(middle + 13.0, FLOOR - 1.6)
	LampGlow.draw(self, lamp, 40.0, Color(1.0, 0.78, 0.5, 0.34 * weak))
	_draw_rope(Vector2(middle, -4.0), Vector2(middle - 6.0, FLOOR - 2.6), 5.0)
	_miner.pose = MinerPainter.Pose.BLACKOUT
	_miner.lamp_on = false
	_paint_miner(Vector2(middle - 4.0, FLOOR - 7.4), zoom)
	draw_rect(Rect2(lamp.x - 1.6, lamp.y - 1.1, 3.4, 2.6), Color("120b14"))
	draw_rect(
		Rect2(lamp.x - 1.0, lamp.y - 0.6, 2.2, 1.6), Color("fff3c4") * Color(weak, weak, weak)
	)


func _draw_heart(middle: float, zoom: float) -> void:
	var beat: float = maxf(sin(_clock * 3.4), 0.0)
	var sway: float = sin(_clock * 0.8) * 1.2
	var at: Vector2 = Vector2(middle + sway, 32.0)
	LampGlow.draw(self, at, 52.0 + beat * 6.0, Color(1.0, 0.36, 0.3, 0.42 + 0.14 * beat))
	_draw_rope(Vector2(middle, -4.0), at - Vector2(0.0, 12.0), 0.0)
	var picture: ImageTexture = HeartArt.picture(HeartArt.Size.LARGE, beat)
	var wide: Vector2 = picture.get_size() * MinerPainter.ART * 0.72
	draw_texture_rect(picture, Rect2(at - wide * 0.5, wide), false)
	_miner.pose = MinerPainter.Pose.HANG
	_miner.swing = sway * 0.05
	_miner.flip = 1.0
	_miner.face = MinerRig.Face.JOY
	var beside: Vector2 = Vector2(middle - 17.0 + sway, 26.0)
	_draw_rope(Vector2(middle - 17.0, -4.0), beside + _miner.hook(), 0.0)
	_paint_miner(beside, zoom)
	for mote: int in 14:
		var rise: float = fposmod(_clock * 5.0 + float(mote * 37 % 60), 60.0)
		var spot: Vector2 = Vector2(middle + float(mote * 29 % 48) - 24.0, TALL - rise)
		draw_rect(Rect2(spot, Vector2(0.6, 0.6)), Color(1.0, 0.6, 0.45, 0.7))


func _draw_home(middle: float, zoom: float) -> void:
	LampGlow.draw(self, Vector2(middle, -4.0), 62.0, Color(1.0, 0.72, 0.42, 0.5))
	var sway: float = sin(_clock * 1.1) * 1.5
	var at: Vector2 = Vector2(middle + sway, 30.0 + sin(_clock * 0.9) * 1.2)
	_miner.pose = MinerPainter.Pose.REEL
	_miner.face = MinerRig.Face.JOY
	_miner.load_share = 0.9
	_miner.swing = sway * 0.04
	_draw_rope(Vector2(middle, -4.0), at + _miner.hook(), 0.0)
	_paint_miner(at, zoom)
