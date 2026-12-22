class_name LampGlow
extends RefCounted
## A soft round glow for lamps and windows. One small gradient texture, stretched.

const SIZE: int = 64

static var _texture: GradientTexture2D


static func draw(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	var half: Vector2 = Vector2(radius, radius)
	draw_wide(on, Rect2(at - half, half * 2.0), color)


## The same glow pulled into any shape: a bank of mist, a pool of light.
static func draw_wide(on: CanvasItem, area: Rect2, color: Color) -> void:
	if _texture == null:
		_texture = _build()
	on.draw_texture_rect(_texture, area, false, color)


static func _build() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	gradient.colors = PackedColorArray(
		[
			Color.WHITE,
			Color(1.0, 1.0, 1.0, 0.45),
			Color(1.0, 1.0, 1.0, 0.12),
			Color(1.0, 1.0, 1.0, 0.0)
		]
	)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = SIZE
	texture.height = SIZE
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
