class_name MineMotes
extends Node2D
## What floats in the air of the tunnels: dust that the lamp catches near the surface, embers
## that rise in the hot layers, sparks that drift along the field in the Vault, spores in the
## living rock. Two depths: near motes go with the rock, far ones move slower, smaller and
## dimmer. Under the meadow every layer adds a second kind of its own: falling grains, drips of
## the shale, fast embers, iron dust, spores. Only seen over open cells. One mesh for all of them
## and a shader that places every mote from the clock, so they cost the processor nothing.

const COUNT: int = 72
## The second kind, see the shader.
const GRAINS: int = 46
## Share of the motes that lie deeper, and how much slower those move with the camera.
const FAR_SHARE: float = 0.45
const FAR_DEPTH: float = 0.18
## World units per art pixel.
const ART: float = 16.0 / 28.0
## Per layer (MineChunk.back_of): color, drift in world units a second, size in art pixels.
const STYLES: Array[Dictionary] = [
	{"color": Color(1.0, 0.86, 0.62, 0.55), "drift": Vector2(1.5, 2.5), "size": 1.0, "lit": true},
	{"color": Color(0.78, 0.92, 0.9, 0.5), "drift": Vector2(-1.0, 3.0), "size": 1.0, "lit": true},
	{"color": Color(1.0, 0.62, 0.25, 0.85), "drift": Vector2(0.8, -7.0), "size": 1.0, "lit": false},
	{"color": Color(1.0, 0.55, 0.2, 0.9), "drift": Vector2(1.2, -10.0), "size": 1.0, "lit": false},
	{"color": Color(0.62, 0.7, 1.0, 0.85), "drift": Vector2(6.0, 0.0), "size": 1.0, "lit": false},
	{"color": Color(1.0, 0.62, 0.7, 0.6), "drift": Vector2(0.5, -1.5), "size": 2.0, "lit": true},
]

const CODE: String = """
shader_type canvas_item;
uniform sampler2D light_tex : filter_nearest, repeat_disable;
uniform sampler2D open_tex : filter_nearest, repeat_disable;
uniform vec2 grid_size = vec2(31.0, 68.0);
uniform vec2 camera = vec2(0.0);
uniform vec2 area = vec2(1.0);
uniform vec2 lamp = vec2(0.0);
uniform vec2 look = vec2(0.0, 1.0);
uniform float reach = 64.0;
uniform float clock = 0.0;
// How far the air has carried the motes so far, and how wide they sway.
uniform vec2 carried = vec2(0.0);
uniform float sway = 2.2;
uniform vec4 tint = vec4(1.0);
uniform bool lit = true;
uniform float pixels = 1.0;
uniform float far_count = 32.0;
uniform float near_count = 72.0;
uniform float every = 1.0;
// Layer of the grains, 0 for none.
uniform int layer = 0;
const float ART = 16.0 / 28.0;
const vec2 SPAN = vec2(300.0, 180.0);

float roll(float at, float salt) {
	return fract(sin(at * 12.9898 + salt * 78.233) * 43758.5453);
}

bool is_open(vec2 at) {
	vec2 cell = floor(at / 16.0);
	if (cell.x < 0.0 || cell.y < 0.0 || cell.x >= grid_size.x || cell.y >= grid_size.y) {
		return false;
	}
	return texelFetch(open_tex, ivec2(cell), 0).r > 0.5;
}

void vertex() {
	float mote = floor(UV.x * 0.5 + 0.1);
	vec2 corner = vec2(UV.x - mote * 2.0, UV.y);
	vec4 color = vec4(0.0);
	vec2 at = vec2(0.0);
	vec2 size = vec2(ART);
	if (mote < near_count) {
		float phase = roll(mote, 1.0) * TAU;
		float speed = 0.6 + 0.8 * roll(mote, 2.0);
		bool far = mote < far_count;
		vec2 gone = carried * speed - vec2(sway * cos(clock * 0.9 + phase), 0.0);
		// Near motes stay where they are in the world, far ones follow the camera a little.
		vec2 spot = VERTEX * area + gone * (far ? 0.6 : 1.0) - camera * (far ? 0.82 : 1.0);
		at = camera - area * 0.5 + mod(spot, area);
		if (mod(mote, every) < 0.5 && at.y >= 16.0 && is_open(at)) {
			color = tint;
			color.a *= 0.6 + 0.4 * sin(clock * 3.0 * speed + phase);
			if (lit) {
				// Dust is only seen where the lamp catches it.
				color.a *= 0.2 + 0.8 * smoothstep(reach * 1.3, reach * 0.2, distance(at, lamp));
				float ahead = dot(normalize(at - lamp + vec2(0.001)), look);
				color.a = min(color.a * (0.7 + 1.6 * smoothstep(0.75, 0.97, ahead)), 1.0);
			}
			color.a *= far ? 0.55 : 1.0;
		}
		at = floor(at / ART) * ART;
		size = vec2(far ? ART : pixels * ART);
	} else if (layer > 0) {
		float grain = mote - near_count;
		float speed = 0.6 + mod(grain, 5.0) * 0.25;
		vec2 drift = vec2(sin(clock * 0.4 * speed + grain) * 6.0, 0.0);
		if (layer == 1) {
			drift.y = clock * 2.0 * speed;
		} else if (layer == 2) {
			drift = vec2(0.0, clock * 95.0 * speed);
		} else if (layer == 3) {
			drift = vec2(drift.x * 2.0, -clock * 11.0 * speed);
		} else if (layer == 4) {
			// Iron dust on its way along the field.
			drift = vec2(clock * 9.0 * speed, sin(clock * 0.7 * speed + grain) * 9.0);
		} else {
			// Spores that float up and sway.
			drift = vec2(drift.x * 2.6, -clock * 5.0 * speed);
		}
		at = mod(VERTEX * SPAN + drift - camera, SPAN) + camera - SPAN * 0.5;
		if (is_open(at)) {
			vec4 light = texelFetch(light_tex, ivec2(floor(at / 16.0)), 0);
			float seen = min(light.r + 0.45 * light.g, 1.0);
			float pulse = 0.5 + 0.5 * sin(clock * speed * (layer == 5 ? 1.4 : 3.5) + grain * 1.3);
			size = vec2(1.0);
			if (layer == 1) {
				color = vec4(1.0, 0.85, 0.6, 0.28 * seen);
			} else if (layer == 2) {
				color = vec4(0.6, 0.9, 1.0, 0.4 * seen * step(mod(grain, 3.0), 0.5));
				size = vec2(1.0, 4.0);
			} else if (layer == 3) {
				color = vec4(1.0, 0.5 + 0.3 * pulse, 0.2, 0.25 + 0.5 * pulse);
			} else if (layer == 4) {
				color = vec4(0.62, 0.66, 1.0, 0.12 + 0.4 * pulse * seen);
				size = vec2(2.0, 1.0);
			} else {
				color = vec4(1.0, 0.66, 0.72, (0.12 + 0.3 * pulse) * seen);
				size = vec2(1.5);
			}
		}
		at = floor(at);
	}
	// What is not seen has no size either.
	VERTEX = at + corner * size * step(0.03, color.a);
	COLOR = color;
}

void fragment() {
}
"""

static var _shader: Shader

var sim: MineSim
## Where the headlamp points.
var look: Vector2 = Vector2.DOWN

var _clock: float = 0.0
var _carried: Vector2 = Vector2.ZERO
var _material: ShaderMaterial = ShaderMaterial.new()
var _spots: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_material.shader = _shader
	_material.set_shader_parameter("grid_size", Vector2(MineWorld.WIDTH, MineWorld.HEIGHT))
	_material.set_shader_parameter("far_count", float(COUNT) * FAR_SHARE)
	_material.set_shader_parameter("near_count", float(COUNT))
	material = _material
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2718
	for index: int in COUNT:
		_spots.append(Vector2(rng.randf(), rng.randf()))
	for grain: int in GRAINS:
		_spots.append(
			Vector2(float((grain * 7919) % 997) / 997.0, float((grain * 6007) % 991) / 991.0)
		)
	# It is painted once and lies all over the mine, wherever the camera is.
	RenderingServer.canvas_item_set_custom_rect(
		get_canvas_item(),
		true,
		Rect2(Vector2.ZERO, Vector2(MineWorld.WIDTH, MineWorld.HEIGHT) * 16.0)
	)


## The pictures of RockShader: what is lit and what is open.
func show_mine(light: Texture2D, open: Texture2D) -> void:
	_material.set_shader_parameter("light_tex", light)
	_material.set_shader_parameter("open_tex", open)


## Moves the motes on. camera and lamp in world units, size: the world on screen.
func advance(delta: float, camera: Vector2, size: Vector2, lamp: Vector2, reach: float) -> void:
	_clock += delta
	if sim == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var style: Dictionary = style_at(camera.y)
	var drift: Vector2 = style["drift"]
	var calm: float = 0.4 if Juice.reduced_motion else 1.0
	_carried += drift * calm * delta
	_material.set_shader_parameter("clock", _clock)
	_material.set_shader_parameter("camera", camera)
	_material.set_shader_parameter("area", size)
	_material.set_shader_parameter("lamp", lamp)
	_material.set_shader_parameter("look", look)
	_material.set_shader_parameter("reach", maxf(reach, 16.0))
	_material.set_shader_parameter("carried", _carried)
	_material.set_shader_parameter("sway", 2.2 * calm)
	_material.set_shader_parameter("every", 3.0 if Juice.simple_effects else 1.0)
	_material.set_shader_parameter("tint", style["color"])
	_material.set_shader_parameter("lit", style["lit"])
	_material.set_shader_parameter("pixels", style["size"])
	_material.set_shader_parameter("layer", 0 if Juice.reduced_motion else grain_at(sim.cell.y))


## How the air looks at a depth in world units.
static func style_at(world_y: float) -> Dictionary:
	var row: int = floori(world_y / MineView.CELL)
	return STYLES[MineChunk.back_of(maxi(row, 0))]


## Which grains are in the air at a row: those of its layer, none above ground.
static func grain_at(row: int) -> int:
	return MineWorld.layer_of(row) if row >= 0 else 0


func _draw() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var corners: PackedInt32Array = PackedInt32Array()
	for mote: int in _spots.size():
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			points.append(_spots[mote])
			uvs.append(Vector2(float(mote) * 2.0 + corner.x, corner.y))
			colors.append(Color.WHITE)
		var first: int = mote * 4
		corners.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), corners, points, colors, uvs)
