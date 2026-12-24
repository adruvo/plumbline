class_name HomePicture
extends Control
## One thing from HomeTable on its card, as it will stand in the yard, drawn in whole pixels.

var id: StringName = &""
var roof: int = 0:
	set(value):
		roof = value
		queue_redraw()


static func create(thing: StringName, height: float) -> HomePicture:
	var picture: HomePicture = HomePicture.new()
	picture.id = thing
	picture.custom_minimum_size = Vector2(0.0, height)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.clip_contents = true
	return picture


func _draw() -> void:
	var art: HomeArt = YardArt.shared().homes
	match id:
		HomeTable.FIRE:
			_place([art.log_seat, art.hearth, art.log_seat], [-28.0, 0.0, 28.0])
		HomeTable.PAINT:
			_paint_house()
		HomeTable.GARDEN:
			_place([art.beds[0][4], art.beds[1][4], art.beds[2][4]], [-36.0, 0.0, 36.0])
		HomeTable.ORCHARD:
			_place([art.trees[2], art.trees[3]], [-21.0, 21.0])
		HomeTable.MILL:
			_place([art.mill, art.sails[1]], [0.0, 0.0], [0.0, 26.0])
		HomeTable.CLOCK:
			_place([art.tower], [0.0])
		HomeTable.DOME:
			_place([art.dome], [0.0])
		HomeTable.BALLOON:
			_place([art.balloon], [0.0])


## How often a pixel is drawn, so that this much of a picture fits.
func _zoom(area: Vector2) -> float:
	return maxf(floorf(minf(size.x / area.x, size.y / area.y) * 2.0) * 0.5, 0.5)


## Pictures side by side on one ground, all at the same zoom. ups: how far each is off it.
func _place(
	pictures: Array[Texture2D], middles: PackedFloat32Array, ups: PackedFloat32Array = []
) -> void:
	var area: Vector2 = Vector2.ONE
	for at: int in pictures.size():
		var own: Vector2 = pictures[at].get_size()
		var up: float = ups[at] if at < ups.size() else 0.0
		area = area.max(Vector2(absf(middles[at]) * 2.0 + own.x, own.y + up))
	var zoom: float = _zoom(area)
	for at: int in pictures.size():
		var own: Vector2 = pictures[at].get_size() * zoom
		var up: float = ups[at] * zoom if at < ups.size() else 0.0
		var left: float = size.x * 0.5 + middles[at] * zoom - own.x * 0.5
		var corner: Vector2 = Vector2(left, size.y - own.y - up).round()
		draw_texture_rect(pictures[at], Rect2(corner, own), false)


func _paint_house() -> void:
	var house: HouseArt = YardArt.shared().house
	var zoom: float = _zoom(Vector2(HouseArt.SIZE))
	var own: Vector2 = Vector2(HouseArt.SIZE) * zoom
	var area: Rect2 = Rect2(Vector2((size.x - own.x) * 0.5, size.y - own.y).round(), own)
	for layer: Texture2D in [house.walls, house.trims[roof], house.roofs[roof]]:
		draw_texture_rect(layer, area, false)
