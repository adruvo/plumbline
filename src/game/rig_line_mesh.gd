class_name RigLineMesh
extends RefCounted
## Builds the picture of a fixed line once, as one mesh: a dark coat, the cable in the manner of its
## type and whippings of white twine. A line at rest costs one draw call and no script. The light
## of the mine, the heat and the swing come from the shader.

const CODE: String = """
shader_type canvas_item;
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform vec2 grid_size = vec2(1.0);
uniform float swing = 0.0;
uniform float heat = 0.0;
varying vec2 place;

void vertex() {
	place = VERTEX;
	VERTEX += UV * sin(TIME * 24.0 + (VERTEX.x + VERTEX.y) * 0.15) * swing;
}

void fragment() {
	float lit = place.y < 16.0 ? 1.0 : texture(light_tex, place / 16.0 / grid_size).r;
	vec3 tone = COLOR.rgb * mix(0.5, 1.0, lit);
	float bright = max(max(tone.r, tone.g), tone.b);
	COLOR = vec4(mix(tone, vec3(1.0, 0.45, 0.2) * (0.35 + bright), heat * 0.75), COLOR.a);
}
"""
## Width of the soft edge of a strip, in pixels of the mine.
const SOFT: float = 0.45
const INK: Color = Color(0.02, 0.02, 0.03, 0.85)

static var _look: ShaderMaterial

var _points: PackedVector2Array = PackedVector2Array()
var _sides: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()
var _order: PackedInt32Array = PackedInt32Array()


## The same for all lines at rest. One that swings or glows takes a copy of it.
static func look(light: Texture2D) -> ShaderMaterial:
	if _look == null:
		var shader: Shader = Shader.new()
		shader.code = CODE
		_look = ShaderMaterial.new()
		_look.shader = shader
		_look.set_shader_parameter("grid_size", Vector2(MineWorld.WIDTH, MineWorld.HEIGHT))
	if _look.get_shader_parameter("light_tex") != light:
		_look.set_shader_parameter("light_tex", light)
	return _look


## run: points along the line, a few pixels apart. every: points between two whippings.
static func build(
	cable: int, run: PackedVector2Array, color: Color, wear: float, every: int
) -> ArrayMesh:
	var maker: RigLineMesh = RigLineMesh.new()
	maker._strip(run, 4.4, RigLineView.COAT)
	maker._cable(cable, run, color, wear)
	for at: int in range(every / 2, run.size() - 1, every):
		var along: Vector2 = (run[at + 1] - run[at]).normalized()
		for turn: float in [-1.2, 1.2]:
			var across: Vector2 = along.orthogonal() * 2.1
			var middle: Vector2 = run[at] + along * turn
			maker._stroke(middle - across, middle + across, 1.0, RigLineView.TWINE)
	return maker._mesh()


func _cable(cable: int, run: PackedVector2Array, color: Color, wear: float) -> void:
	match cable:
		CableTable.SPRING:
			_strip(run, 2.6, INK)
			_strip(_waves(run, 1.5), 1.1, color)
		CableTable.CHAIN:
			_strip(run, 3.4, INK)
			_strip(run, 1.0, color.darkened(0.45))
			for at: int in run.size() - 1:
				for half: int in 2:
					var from: Vector2 = run[at].lerp(run[at + 1], (float(half) + 0.12) * 0.5)
					var to: Vector2 = run[at].lerp(run[at + 1], (float(half) + 0.88) * 0.5)
					var wide: bool = half == 0
					_stroke(from, to, 2.3 if wide else 1.1, color.lightened(0.0 if wide else 0.25))
		CableTable.ROOT:
			_strip(run, 3.0, INK)
			_strip(_waves(run, -0.85), 1.1, color.darkened(0.5).lerp(Color("6b4a26"), 0.5))
			_strip(_waves(run, 0.85), 1.1, color)
			for at: int in range(1, run.size() - 1, 3):
				var side: Vector2 = (run[at + 1] - run[at]).orthogonal().normalized()
				var tip: Vector2 = run[at] + side * (3.0 if at % 2 == 0 else -3.0)
				_stroke(run[at], tip, 0.8, color.darkened(0.2))
				_stroke(tip - side * 0.8, tip + side * 0.8, 1.6, color.lightened(0.2))
		CableTable.GLASS:
			_strip(run, 7.0, Color(color, 0.16))
			_strip(run, 2.7, Color(0.03, 0.06, 0.1, 0.75))
			_strip(run, 1.7, color)
			_strip(run, 0.5, Color(1.0, 1.0, 1.0, 0.75))
		CableTable.HEMP:
			_strip(run, 3.3, INK)
			_strip(run, lerpf(2.1, 1.3, wear), color)
			_twist(run, 1.0, color, 3)
		_:
			_strip(run, 2.3, INK)
			_strip(run, 1.15, color)
			_twist(run, 0.6, color, 1)


## Slanted strands of the lay, light and dark in turn.
func _twist(run: PackedVector2Array, wide: float, color: Color, strands: int) -> void:
	for at: int in run.size() - 1:
		var along: Vector2 = run[at + 1] - run[at]
		var lean: Vector2 = (along.normalized() + along.orthogonal().normalized()) * wide
		for strand: int in strands * 2:
			var spot: Vector2 = run[at] + along * (float(strand) / float(strands * 2))
			var tone: Color = color.lightened(0.45) if strand % 2 == 0 else color.darkened(0.45)
			_stroke(spot - lean, spot + lean, 0.6, tone)


static func _waves(run: PackedVector2Array, far: float) -> PackedVector2Array:
	var waves: PackedVector2Array = PackedVector2Array()
	for at: int in run.size() - 1:
		var side: Vector2 = (run[at + 1] - run[at]).orthogonal().normalized() * far
		for half: int in 2:
			var flip: float = 1.0 if (at * 2 + half) % 2 == 0 else -1.0
			waves.append(run[at].lerp(run[at + 1], float(half) * 0.5) + side * flip)
	waves.append(run[-1])
	return waves


func _stroke(from: Vector2, to: Vector2, wide: float, color: Color) -> void:
	_strip(PackedVector2Array([from, to]), wide, color)


## One band of a color along points, with soft edges.
func _strip(run: PackedVector2Array, wide: float, color: Color) -> void:
	var clear: Color = Color(color, 0.0)
	var last: int = run.size() - 1
	for at: int in run.size():
		var side: Vector2 = (run[mini(at + 1, last)] - run[maxi(at - 1, 0)]).orthogonal()
		side = side.normalized()
		var first: int = _points.size()
		# The ends of a line hold still, a short stroke swings with what it lies on.
		var loose: float = 1.0 if last == 1 or (at > 0 and at < last) else 0.0
		for edge: float in [-1.0, -0.999, 0.999, 1.0]:
			var outer: bool = absf(edge) == 1.0
			_points.append(run[at] + side * edge * (wide * 0.5 + (SOFT if outer else -SOFT * 0.5)))
			_sides.append(side * 0.9 * loose)
			_colors.append(clear if outer else color)
		if at == last:
			continue
		for lane: int in 3:
			var from: int = first + lane
			_order.append_array([from, from + 1, from + 4, from + 1, from + 5, from + 4])


func _mesh() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_TEX_UV] = _sides
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _order
	var mesh: ArrayMesh = ArrayMesh.new()
	if _points.size() > 3:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
