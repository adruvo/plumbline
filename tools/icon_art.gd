extends RefCounted
## The picture on the app icon: a brass plumb bob on its line above a gem.
## tools/build_icon.gd turns it into files. Keep the subject inside the middle 60 percent
## of the layer: launchers cut the rest away.


func background(size: int) -> Node:
	var rect: TextureRect = TextureRect.new()
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color("5a3a26"))
	gradient.set_color(1, Color("120c09"))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.45)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 512
	texture.height = 512
	rect.texture = texture
	rect.size = Vector2(size, size)
	return rect


func foreground(size: int) -> Node:
	var art: Control = Control.new()
	art.size = Vector2(size, size)
	art.draw.connect(_draw_art.bind(art, float(size)))
	return art


static func _draw_art(art: Control, size: float) -> void:
	art.draw_set_transform(Vector2(size, size) * 0.5, 0.0, Vector2(size, size))
	var brass: Color = Color("f0b04a")
	art.draw_line(Vector2(0.0, -0.5), Vector2(0.0, -0.14), Palette.TEXT, 0.018)
	art.draw_rect(Rect2(-0.045, -0.2, 0.09, 0.07), brass.darkened(0.25))
	var body: PackedVector2Array = [
		Vector2(-0.085, -0.13),
		Vector2(0.085, -0.13),
		Vector2(0.135, -0.03),
		Vector2(0.0, 0.21),
		Vector2(-0.135, -0.03)
	]
	art.draw_colored_polygon(body, brass)
	var shade: PackedVector2Array = [
		Vector2(0.03, -0.13), Vector2(0.085, -0.13), Vector2(0.135, -0.03), Vector2(0.0, 0.21)
	]
	art.draw_colored_polygon(shade, brass.darkened(0.22))
	var light: PackedVector2Array = [
		Vector2(-0.07, -0.11), Vector2(-0.04, -0.11), Vector2(-0.07, -0.02), Vector2(-0.11, -0.03)
	]
	art.draw_colored_polygon(light, brass.lightened(0.5))
	for side: float in [-1.0, 1.0]:
		var gem: PackedVector2Array = [
			Vector2(side * 0.17, 0.11),
			Vector2(side * 0.225, 0.17),
			Vector2(side * 0.17, 0.25),
			Vector2(side * 0.115, 0.17)
		]
		art.draw_colored_polygon(gem, Palette.ACCENT if side < 0.0 else Palette.ACCENT_BRIGHT)
