class_name HudDial
extends Control
## A round brass instrument of the HUD with a number plate under it. Every kind has its own
## face, so it is told by its shape before anything is read: a pressure gauge with a needle
## for the air, a drum that winds off for the cable, ore that piles up behind glass for the
## bag, a fire for the heat, strands that part for a worn cable. An alarm is shape and motion:
## the instrument grows, shakes on its mount and leaks steam or flames over its rim.

enum Face { AIR, DRUM, BAG, FIRE, STRANDS, STRAIN, BLANK }

## Screen units per painted pixel, as on the plates and planks of the menus.
const PIXEL: float = 3.0
## Side of the instrument, and of the picture around it that steam and flames may use.
const SIDE: float = 99.0
const QUAD: float = 46.0
const PLATE: Vector2 = Vector2(105.0, 38.0)
## How far the plate reaches up over the lower rim.
const OVERLAP: float = 9.0
## How much an instrument grows that has something to shout about.
const SHOUT: float = 0.2

const CODE: String = """
shader_type canvas_item;
uniform int face = 0;
uniform float value = 1.0;
uniform float mark = -1.0;
uniform float alarm = 0.0;
uniform float clock = 0.0;
uniform float turn = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
const float RIM = 16.5;
const float HOLE = 12.7;
const vec3 INK = vec3(0.09, 0.06, 0.06);

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 brass(float lit) {
	vec3 low = vec3(0.24, 0.13, 0.06);
	vec3 mid = vec3(0.60, 0.39, 0.15);
	vec3 high = vec3(0.95, 0.76, 0.36);
	lit = floor(clamp(lit, 0.0, 0.999) * 5.0) / 4.0;
	return lit < 0.5 ? mix(low, mid, lit * 2.0) : mix(mid, high, lit * 2.0 - 1.0);
}

// Place on the sweep of the scale: 0 low left, 1 low right, over the top.
float sweep(vec2 p) {
	float a = atan(p.x, -p.y);
	return a / 4.4 + 0.5;
}

float needle(vec2 p, float at, float from, float to) {
	float a = (at - 0.5) * 4.4;
	vec2 way = vec2(sin(a), -cos(a));
	float along = dot(p, way);
	float off = abs(p.x * way.y - p.y * way.x);
	return step(from, along) * step(along, to) * step(off, 0.95);
}

// White enamel with a scale: the needle, the part that is left, the red end.
vec3 gauge(vec2 p, float r, bool danger_high) {
	float at = sweep(p);
	vec3 color = vec3(0.90, 0.85, 0.72) - 0.10 * step(10.5, r) + 0.05 * step(p.x + p.y, -8.0);
	bool on = at > 0.0 && at < 1.0;
	float red = danger_high ? step(0.62, at) : step(at, 0.30);
	if (on && r > 9.4) {
		color = mix(vec3(0.42, 0.56, 0.60), vec3(0.80, 0.16, 0.12), red);
		if (abs(fract(at * 10.0) - 0.5) > 0.42) {
			color = INK;
		}
	}
	if (on && r <= 9.4 && at < value) {
		color = tint.rgb * (0.86 + 0.14 * step(p.x + p.y, 0.0));
	}
	if (mark > 0.0) {
		float wide = needle(p + vec2(0.0, 1.0), mark, 5.0, 14.0);
		wide = max(wide, needle(p - vec2(0.0, 1.0), mark, 5.0, 14.0));
		wide = max(wide, needle(p + vec2(1.0, 0.0), mark, 5.0, 14.0));
		wide = max(wide, needle(p - vec2(1.0, 0.0), mark, 5.0, 14.0));
		color = mix(color, INK, wide);
		color = mix(color, vec3(1.0), needle(p, mark, 5.0, 14.0));
	}
	color = mix(color, INK, needle(p, value, -3.0, 11.0));
	if (r < 2.4) {
		color = brass(0.55 - p.y * 0.2);
	}
	return color;
}

// The cable on its drum from the side: fewer turns, more bare iron.
vec3 drum(vec2 p, float r) {
	vec3 color = vec3(0.075, 0.085, 0.10);
	float a = atan(p.y, p.x) + turn;
	if (r > 10.6) {
		color = vec3(0.20, 0.22, 0.25);
	} else if (abs(sin(a * 2.0)) * r < 1.4) {
		color = vec3(0.17, 0.19, 0.22);
	}
	float wound = 3.4 + value * 7.6;
	if (value > 0.004 && r < wound) {
		float lit = 0.72 - 0.30 * (p.x + p.y) / 12.0;
		color = tint.rgb * lit;
		if (mod(floor(r), 2.0) < 1.0) {
			color *= 0.62;
		}
		if (mod(floor(a * 2.55 + floor(r) * 0.7), 4.0) < 1.0) {
			color *= 0.8;
		}
	}
	if (r < 3.4) {
		color = r < 1.4 ? INK : brass(0.6 - p.y * 0.12);
	}
	return color;
}

// Ore behind glass, heaped up from below.
vec3 bag(vec2 p, float r) {
	vec3 color = vec3(0.085, 0.075, 0.07) + 0.03 * step(0.0, -p.x - p.y - 6.0);
	float lump = 1.1 * sin(p.x * 0.9) + 0.7 * sin(p.x * 2.1 + 1.0);
	float top = HOLE - value * (HOLE * 2.0 + 1.0);
	top += value > 0.0 && value < 0.99 ? lump : 3.0 * step(value, 0.0) - 3.0 * step(0.99, value);
	if (p.y > top) {
		vec2 cell = floor(vec2(p.x + mod(floor(p.y / 4.0), 2.0) * 2.0, p.y) / 4.0);
		vec2 in_cell = mod(vec2(p.x + mod(floor(p.y / 4.0), 2.0) * 2.0, p.y), 4.0);
		float tone = 0.55 + 0.42 * hash(cell);
		tone += 0.22 * step(in_cell.x + in_cell.y, 2.0) - 0.30 * step(5.0, in_cell.x + in_cell.y);
		color = tint.rgb * tone;
	}
	return color;
}

float flame(vec2 p, float high) {
	// From the lower rim up, narrower and more restless towards the tip.
	float up = (11.0 - p.y) / max(high, 0.01);
	float lick = sin(p.y * 0.55 + clock * 9.0) * 1.6 + sin(p.y * 0.23 - clock * 6.0) * 1.3;
	float wide = 7.6 * sqrt(max(1.0 - up, 0.0)) * (0.7 + 0.5 * up);
	return up < 0.0 || up > 1.0 ? 0.0 : clamp((wide - abs(p.x + lick * up)) / 7.6 + 0.02, 0.0, 1.0);
}

vec3 fire_tone(float hot) {
	if (hot > 0.55) {
		return vec3(1.0, 0.95, 0.66);
	}
	return hot > 0.26 ? vec3(1.0, 0.66, 0.18) : vec3(0.88, 0.25, 0.09);
}

vec3 fire(vec2 p, float r) {
	vec3 color = vec3(0.08, 0.065, 0.075);
	// Coils of iron that take the color of the heat.
	if (abs(p.y - 8.0) < 1.0 || abs(p.y - 5.0) < 1.0) {
		color = mix(vec3(0.24, 0.23, 0.25), vec3(1.0, 0.45, 0.14), clamp(value * 1.6, 0.0, 1.0));
	}
	float hot = flame(p, value * 27.0);
	return hot > 0.0 ? fire_tone(hot) : color;
}

// Six strands of one cable: they part from the left as it wears.
vec3 strands(vec2 p, float r) {
	vec3 color = vec3(0.08, 0.075, 0.085);
	float at = floor((p.x + 11.0) / 3.7);
	float off = mod(p.x + 11.0, 3.7);
	if (at >= 0.0 && at < 6.0 && off < 2.8) {
		bool parted = value * 6.0 > at + 0.35;
		float gap = parted ? 3.5 + 2.0 * hash(vec2(at, 3.0)) : 0.0;
		if (abs(p.y + 3.0 * hash(vec2(at, 7.0)) - 1.5) >= gap) {
			color = tint.rgb * (off < 1.0 ? 1.0 : 0.68);
			color *= mod(floor(p.y + at * 2.0), 4.0) < 1.0 ? 0.7 : 1.0;
			if (parted) {
				color = mix(color, vec3(0.90, 0.22, 0.16), 0.45);
			}
		}
	}
	return color;
}

void fragment() {
	vec2 p = floor(UV * 46.0) + 0.5 - vec2(23.0, 27.0);
	float r = length(p);
	vec4 color = vec4(0.0);
	if (r < HOLE) {
		vec3 inside = vec3(0.07, 0.075, 0.085);
		if (face == 0) {
			inside = gauge(p, r, false);
		} else if (face == 1) {
			inside = drum(p, r);
		} else if (face == 2) {
			inside = bag(p, r);
		} else if (face == 3) {
			inside = fire(p, r);
		} else if (face == 4) {
			inside = strands(p, r);
		} else if (face == 5) {
			inside = gauge(p, r, true);
		} else {
			inside += 0.03 * step(p.x + p.y, -6.0);
		}
		// The rim throws a shadow on the face, the glass has a glint.
		inside *= r > HOLE - 1.2 ? 0.55 : 1.0;
		inside += 0.16 * step(abs(p.x + p.y + 13.0), 1.0) * step(abs(p.x - p.y), 6.0);
		color = vec4(inside, 1.0);
	} else if (r < RIM) {
		vec2 way = p / r;
		float lit = 0.5 - dot(way, normalize(vec2(0.55, 0.85))) * 0.42;
		lit += r > RIM - 1.6 ? 0.18 : 0.0;
		lit = r < HOLE + 1.0 ? 1.0 - lit : lit;
		vec3 metal = brass(lit);
		metal = mix(metal, vec3(0.92, 0.16, 0.10), 0.62 * alarm * step(HOLE + 1.0, r));
		// Four screws.
		vec2 bolt = abs(abs(p) - vec2(10.4));
		if (max(bolt.x, bolt.y) < 1.1) {
			metal = bolt.x + bolt.y < 1.0 ? vec3(0.98, 0.88, 0.58) : INK;
		}
		color = vec4(metal, 1.0);
	} else if (r < RIM + 1.0) {
		color = vec4(INK, 0.95);
	}
	if (alarm > 0.0 && face == 3) {
		// The fire comes out of its instrument.
		float hot = flame(p * vec2(0.72, 1.0) + vec2(0.0, 3.0), 26.0 + 12.0 * alarm);
		if (hot > 0.0 && (p.y < -7.0 || r > HOLE)) {
			color = vec4(fire_tone(hot), 1.0);
		}
	}
	if (alarm > 0.0 && (face == 0 || face == 5)) {
		// Steam from the valves on both shoulders.
		for (float side = -1.0; side < 2.0; side += 2.0) {
			for (float puff = 0.0; puff < 4.0; puff++) {
				float age = fract(clock * 1.5 + puff * 0.25 + side * 0.12);
				vec2 at = vec2(side * (11.0 + age * 10.0), -12.0 - age * 11.0);
				if (length(p - at) < 1.2 + age * 3.2 && hash(p + puff) > age * 0.9) {
					color = vec4(vec3(0.93, 0.95, 0.96) - 0.18 * step(at.y, p.y), 1.0);
				}
			}
		}
	}
	COLOR = vec4(color.rgb, color.a * COLOR.a);
}
"""

static var _shader: Shader

var face: Face = Face.AIR:
	set(new_face):
		if new_face != face:
			face = new_face
			_dirty = true
## 0 empty .. 1 full.
var value: float = 1.0:
	set(new_value):
		var clamped: float = clampf(new_value, 0.0, 1.0)
		if not is_equal_approx(clamped, value):
			value = clamped
			_dirty = true
var color: Color = Color.WHITE:
	set(new_color):
		if new_color != color:
			color = new_color
			_dirty = true
## A white hand on the scale, below zero for none.
var mark: float = -1.0:
	set(new_mark):
		if not is_equal_approx(new_mark, mark):
			mark = new_mark
			_dirty = true
## How far the drum has turned.
var turn: float = 0.0:
	set(new_turn):
		if not is_equal_approx(new_turn, turn):
			turn = new_turn
			_dirty = true
var alarm: bool = false
var number: Label
## The word under the number, for the first mine and when an instrument shows something else.
var word: Label

var _picture: ColorRect
var _plate: Panel
var _material: ShaderMaterial
var _dirty: bool = true
var _shown_alarm: float = 0.0
var _clock: float = 0.0
var _nudge: float = 0.0


static func create(of: Face, tint: Color, caption: String) -> HudDial:
	var dial: HudDial = HudDial.new()
	dial.face = of
	dial.color = tint
	dial.word.text = caption
	return dial


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(PLATE.x, SIDE + PLATE.y - OVERLAP)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_picture = ColorRect.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.material = _material
	_picture.size = Vector2(QUAD, QUAD) * PIXEL
	# The middle of the instrument lies a little below the middle of its picture.
	_picture.position = (
		Vector2(PLATE.x, SIDE) * 0.5 - Vector2(QUAD * 0.5, QUAD * 0.5 + 4.0) * PIXEL
	)
	add_child(_picture)
	_plate = Panel.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.theme_type_variation = &"DialPlate"
	_plate.position = Vector2(0.0, SIDE - OVERLAP)
	_plate.size = PLATE
	add_child(_plate)
	number = Label.new()
	number.theme_type_variation = &"DialNumber"
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(number)
	number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	word = Label.new()
	word.theme_type_variation = &"DialWord"
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.uppercase = true
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.position = Vector2(-20.0, SIDE + PLATE.y - OVERLAP + 1.0)
	word.size = Vector2(PLATE.x + 40.0, 30.0)
	word.visible = false
	add_child(word)
	pivot_offset = Vector2(PLATE.x, SIDE) * 0.5


## A short hop, for something that was just added or taken.
func nudge(strength: float = 1.0) -> void:
	_nudge = maxf(_nudge, strength)


## 0 calm .. 1 all out, for tests.
func shouting() -> float:
	return _shown_alarm


func _process(delta: float) -> void:
	_shown_alarm = move_toward(_shown_alarm, 1.0 if alarm else 0.0, delta * 5.0)
	_nudge = move_toward(_nudge, 0.0, delta * 5.0)
	var moves: bool = _shown_alarm > 0.0 or (face == Face.FIRE and value > 0.0)
	if moves and not Juice.reduced_motion:
		_clock += delta
		_dirty = true
	if not is_equal_approx(_plate.self_modulate.g, 1.0 - 0.62 * _shown_alarm):
		_plate.self_modulate = Color(1.0, 1.0 - 0.62 * _shown_alarm, 1.0 - 0.66 * _shown_alarm)
		_dirty = true
	# It grows for good, and beats and shakes on top of that where motion is welcome.
	var beat: float = maxf(sin(_clock * 8.5), 0.0) * 0.07 * _shown_alarm
	scale = Vector2.ONE * (1.0 + SHOUT * _shown_alarm + beat + 0.12 * _nudge)
	rotation = sin(_clock * 31.0) * 0.05 * _shown_alarm
	z_index = 1 if _shown_alarm > 0.0 else 0
	if _dirty:
		_dirty = false
		_send()


func _send() -> void:
	_material.set_shader_parameter("face", face)
	_material.set_shader_parameter("value", value)
	_material.set_shader_parameter("mark", mark)
	_material.set_shader_parameter("tint", color)
	_material.set_shader_parameter("turn", turn)
	_material.set_shader_parameter("alarm", _shown_alarm)
	_material.set_shader_parameter("clock", _clock)
