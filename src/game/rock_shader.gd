class_name RockShader
extends RefCounted
## The shader that lights the rock and the wall behind it, and the small textures it reads.
## What a tile is worth to the eye comes from its cell in the role texture: plain rock is
## calm far from a tunnel and shows its structure only at the edge, ore and danger keep
## their full contrast, the wall behind the tunnels is cool, dark and falls away in depth.

## Role of an atlas cell, kept in the alpha of the role texture.
const CALM: float = 0.35
const BACK: float = 0.65
## Danger that shines by itself: it must not outshine the ore.
const LOUD: float = 0.88
const FEATURE: float = 1.0
## The skin round the chamber of the heart, a feature that is dyed in the color of the mine.
const HIDE: float = 0.97
## Side of the picture of caves behind the wall, in art pixels.
const CAVE_SIDE: int = 192

const CODE: String = """
shader_type canvas_item;
// The light of the hour above ground, see SkyHour.
uniform vec3 sky_tint = vec3(0.52, 0.40, 0.56);
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform sampler2D open_tex : filter_linear, repeat_disable;
uniform sampler2D normal_tex : filter_nearest, repeat_disable;
uniform sampler2D role_tex : filter_nearest, repeat_disable;
// The beds, see MineBeds: the left third has the color of the wall, the middle the dye of the
// rock, the right one says in red which tiles take it and in green where there is a bed.
uniform sampler2D bed_tex : filter_linear, repeat_disable;
uniform sampler2D cave_tex : filter_nearest, repeat_enable;
uniform vec2 grid_size = vec2(31.0, 68.0);
uniform vec2 lamp_pos = vec2(0.0);
uniform vec2 lamp_dir = vec2(0.0, 1.0);
uniform vec2 look = vec2(0.0);
uniform float clock = 0.0;
uniform float glow_boost = 1.0;
uniform float art = 1.75;
uniform float lamp_reach = 64.0;
uniform float lamp_power = 1.0;
uniform float unseen_boost = 1.0;
uniform float beat = 0.0;
uniform float dust = 1.0;
uniform bool simple = false;
// The Kiln, the Vault and the Living Rock in the columns, see DeepLook.
uniform mat3 deep_rock;
uniform mat3 deep_wall;
uniform mat3 deep_rim;
uniform mat3 deep_shade;
uniform vec3 rock_takes = vec3(0.0);
uniform vec3 rock_light = vec3(1.0);
uniform vec3 wall_takes = vec3(0.0);
uniform vec3 far_light = vec3(1.0);
// The topsoil and the shale: how much lighter their rock, their hollow and the unseen rock are.
uniform vec2 upper_rock = vec2(1.0);
uniform vec2 upper_wall = vec2(1.0);
uniform vec2 upper_shade = vec2(1.0);
uniform vec3 skin = vec3(1.0, 0.24, 0.30);
// A wave of light that runs through the rock, see MineMoments.
uniform vec2 wave_at = vec2(0.0);
uniform float wave_radius = 0.0;
uniform vec3 wave_color = vec3(1.0);
uniform float wave_power = 0.0;
// How far the wall behind the rock is moved against the mine, see BackWall. Its tiles are drawn
// with BackWall.MARK in red: a value of its own for every layer would take a place for every chunk.
uniform vec2 moved_by = vec2(0.0);
varying vec2 world_px;

void vertex() {
	world_px = VERTEX;
	if (COLOR.r > 1.5) {
		COLOR.r = 1.0;
		world_px += moved_by;
	}
}

// The caves behind the wall: x is 1 where the wall is broken open, y its lit lower lip.
vec2 cave(vec2 at, float scale) {
	float here = texture(cave_tex, at * scale).r;
	float above = texture(cave_tex, at * scale - vec2(0.0, 1.5 / 192.0)).r;
	float hole = step(0.60, here);
	return vec2(hole, (1.0 - hole) * step(0.60, above));
}

void fragment() {
	vec2 px = (floor(world_px * art) + 0.5) / art;
	vec2 tile = px / 16.0;
	vec4 light = texture(light_tex, tile / grid_size);
	vec4 albedo = COLOR;
	vec4 shape = texture(normal_tex, UV);
	vec4 role = texture(role_tex, UV);
	float is_calm = step(0.2, role.a) * step(role.a, 0.5);
	float is_back = step(0.5, role.a) * step(role.a, 0.8);
	// Danger under the second layer glows by itself: held back, so the ore is what shines.
	float is_loud = step(0.8, role.a) * step(role.a, 0.95) * step(56.0, tile.y);
	float is_ore = is_calm * step(0.05, shape.a);
	// 1 in the middle of an open cell, half at its border, 0 a tile inside the rock.
	float open = texture(open_tex, tile / grid_size).r;
	float edge = smoothstep(0.02, 0.46, open);

	// Which layer of the mine this is.
	float deep = step(41.0, tile.y);
	float living = smoothstep(166.0, 172.0, tile.y);
	float vault = smoothstep(114.0, 120.0, tile.y) * (1.0 - living);
	float kiln = smoothstep(58.0, 64.0, tile.y) * (1.0 - vault) * (1.0 - living);
	vec3 zone = vec3(kiln, vault, living);
	float upper = 1.0 - kiln - vault - living;
	vec2 top_two = vec2(upper, 0.0);
	top_two = mix(top_two, vec2(0.0, upper), smoothstep(26.0, 31.0, tile.y));

	// Wavy beds run through the whole mine, a tone lighter or darker than their neighbours.
	float bed = tile.y + sin(tile.x * 0.5) * 0.9 + sin(tile.x * 0.19 + 1.3) * 1.4;
	float bed_tone = floor((sin(bed * 1.7) + sin(bed * 0.61)) * 1.5 + 0.5) / 3.0;
	float detail = mix(0.34, 1.0, edge);
	detail = max(detail, step(0.05, shape.a));
	vec3 rock = mix(role.rgb, albedo.rgb, detail) * (1.0 + 0.11 * bed_tone);
	// Broad patches of lighter and darker ground, so calm rock is not one flat color.
	float patch_tone = texture(cave_tex, floor(px * art / 3.0) * 3.0 / 520.0).r;
	rock *= mix(0.80, 1.14, edge) * (0.84 + 0.32 * patch_tone);
	// The last pixels before a tunnel are the lightest: that is where the way ends.
	rock *= 1.0 + 0.30 * smoothstep(0.30, 0.48, open);
	vec3 dyed = deep_rock * zone * dot(rock, vec3(0.3, 0.5, 0.2)) * 1.6;
	rock = mix(rock, dyed, dot(rock_takes, zone)) * (dot(upper_rock, top_two) + dot(rock_light, zone));
	albedo.rgb = mix(albedo.rgb, rock, is_calm * (1.0 - is_ore));

	// The skin of the chamber, and its teeth in the rock round it.
	float is_skin = step(0.96, role.a) * step(role.a, 0.985);
	albedo.rgb = mix(albedo.rgb, skin * dot(albedo.rgb, vec3(0.3, 0.5, 0.2)) * 2.1, 0.88 * is_skin);

	// Every bed has a color of its own: its rock, its wall and its air.
	vec3 tone = vec3(1.0);
	vec3 far_wall = role.rgb;
	vec3 blood_color = vec3(1.0, 0.24, 0.20);
	ivec2 mask = ivec2(int(tile.x + grid_size.x * 2.0), int(clamp(tile.y, 0.0, grid_size.y - 1.0)));
	vec4 bedded = texelFetch(bed_tex, mask, 0);
	if (bedded.g > 0.5) {
		vec2 at = tile / vec2(grid_size.x * 3.0, grid_size.y);
		// The border of two beds runs over pixels, not along the edge of a tile.
		vec2 grain = floor(tile * 28.0 / 3.0);
		vec2 loose = fract(sin(grain * mat2(vec2(12.99, 78.23), vec2(39.3, 11.1))) * 43758.5) - 0.5;
		at += loose * 0.8 / vec2(grid_size.x * 3.0, grid_size.y);
		vec3 bed_wall = texture(bed_tex, at).rgb;
		vec4 dye = texture(bed_tex, at + vec2(1.0 / 3.0, 0.0));
		blood_color = dye.rgb;
		float takes = bedded.r;
		// Gas is no calm rock and takes a part of the dye all the same.
		dye.a *= takes * max(is_calm, 1.0 - step(0.9, takes)) * (1.0 - is_ore);
		float rock_luma = dot(albedo.rgb, vec3(0.3, 0.5, 0.2));
		albedo.rgb = mix(albedo.rgb, dye.rgb * rock_luma * 1.9, dye.a);
		// The wall is one dark, quiet plane: little of its own pattern, so it is never taken for rock.
		float depth_of_wall = mix(2.9, 4.0, living);
		float plain = dot(role.rgb, vec3(0.3, 0.5, 0.2));
		albedo.rgb = mix(albedo.rgb, bed_wall * mix(plain, rock_luma, 0.55) * depth_of_wall, is_back);
		far_wall = mix(role.rgb, bed_wall * plain * depth_of_wall, is_back);
		tone = mix(vec3(1.0), bed_wall / max(dot(bed_wall, vec3(0.34)), 0.01), 0.55);
	}

	float hollow_light = mix(1.0, dot(upper_wall, top_two) + 1.0 - upper, is_back);
	albedo.rgb *= hollow_light;
	far_wall *= hollow_light;
	// Under the shale the hollow has the hue the rock there does not have.
	float grain_of_wall = dot(albedo.rgb, vec3(0.3, 0.5, 0.2));
	grain_of_wall /= max(dot(far_wall, vec3(0.3, 0.5, 0.2)), 0.01);
	float hollow = is_back * dot(wall_takes, zone);
	albedo.rgb = mix(albedo.rgb, deep_wall * zone * mix(1.0, grain_of_wall, 0.6), hollow);
	far_wall = mix(far_wall, deep_wall * zone, hollow);

	// The wall behind the tunnels: broken open to a cave, and in it the shapes of another.
	vec2 near_cave = vec2(0.0);
	vec2 far_cave = vec2(0.0);
	if (!simple && is_back > 0.5) {
		near_cave = cave(px * art - look * art * 0.22, 1.0 / 192.0);
		far_cave = cave(px * art - look * art * 0.45 + vec2(61.0, 97.0), 1.7 / 192.0);
	}
	vec3 wall = albedo.rgb * (1.0 + 0.55 * near_cave.y);
	vec3 haze = far_wall * mix(0.46, 0.68 * (upper + dot(far_light, zone)), far_cave.x);
	wall = mix(wall, haze, near_cave.x);
	albedo.rgb = mix(albedo.rgb, wall, is_back);

	vec3 normal = normalize(vec3((shape.rg * 2.0 - 1.0) * mix(1.0, detail, is_calm), 0.55));
	normal = mix(normal, vec3(0.0, 0.0, 1.0), is_back * near_cave.x);
	vec2 to_lamp = lamp_pos - px;
	float reach = length(to_lamp);
	vec3 lamp_ray = normalize(vec3(to_lamp / 16.0, 1.1));
	float facing = clamp(dot(normal, lamp_ray), 0.0, 1.0);
	float ahead = dot(normalize(-to_lamp + vec2(0.001)), lamp_dir);
	float cone = mix(0.55, 1.0, smoothstep(-0.35, 0.75, ahead));
	float near = smoothstep(40.0, 4.0, reach);
	float lamp = light.r * max(cone, near) * lamp_power;
	// Soft spill past what the lamp sees directly, so the pool of light has no hard edge.
	float spill = smoothstep(lamp_reach * 2.1, 0.0, reach);
	spill = spill * spill * 0.42 * lamp_power;
	float open_sky = clamp(1.0 - tile.y / 2.6, 0.0, 1.0) * 0.55;
	float sky = max(open_sky, light.a);
	float seen = max(light.g, open_sky);
	// Rock nobody has seen yet: a cool, dim silhouette, darker the farther the lamp is.
	float luma = dot(albedo.rgb, vec3(0.3, 0.5, 0.2));
	vec3 unseen = mix(vec3(luma), albedo.rgb, 0.55);
	unseen *= (vec3(0.34, 0.37, 0.52) * dot(upper_shade, top_two) + deep_shade * zone) * unseen_boost;
	unseen *= mix(0.68, 1.0, smoothstep(lamp_reach * 3.6, lamp_reach * 1.1, reach));
	unseen *= mix(0.45, 1.0, lamp_power);
	vec3 air = mix(vec3(0.44, 0.44, 0.54), vec3(0.56, 0.42, 0.40), kiln);
	air = mix(air, vec3(0.40, 0.47, 0.62), vault);
	air = mix(air, vec3(0.52, 0.43, 0.52), living);
	air *= tone * mix(0.4, 1.0, lamp_power);
	// Every beat of the heart runs through the rock as a warm glow.
	air += vec3(0.08, 0.012, 0.024) * living * beat;
	vec3 heat = vec3(1.25, 0.50, 0.20) * (0.85 + 0.15 * sin(clock * 2.3 + px.x * 0.05));
	// In the Vault the same channel is the field around magnet rock.
	vec3 field = vec3(0.42, 0.34, 1.15) * (0.8 + 0.2 * sin(clock * 1.4 + px.y * 0.09));
	heat = mix(heat, field, vault);
	// And in the Living Rock the light of glands and buds.
	heat = mix(heat, vec3(0.62, 0.72, 0.24), living);
	// Hot rock shines on the rock beside it; the hollow stays dark, so the cable shows in it.
	heat *= 1.0 - 0.55 * is_back * kiln;
	vec3 ambient = air * seen + mix(sky_tint, heat, deep) * sky;
	vec3 warm = vec3(1.0, 0.80, 0.52);
	float lit_rock = lamp * (0.75 + 1.75 * facing) + spill * (0.5 + 1.0 * facing);
	// Behind the tunnels the lamp shows less: the way is a dark shape between lit rock.
	vec3 lit = warm * lit_rock * mix(1.0, mix(0.74, 0.50, near_cave.x), is_back);
	vec3 color = unseen * (1.0 - 0.6 * seen) + albedo.rgb * (ambient + lit);
	// The lip of the rock beside a hollow is what one follows with the eye, lamp or no lamp.
	float lip = smoothstep(0.24, 0.44, open) * step(0.2, role.a) * (1.0 - is_back);
	color += deep_rim * zone * lip * dot(albedo.rgb, vec3(0.34)) * (0.22 + 0.5 * seen);
	// Dust in the beam of the headlamp, only in the open air.
	float beam = smoothstep(0.80, 0.985, ahead) * smoothstep(lamp_reach * 1.15, 6.0, reach);
	float drift = 0.5;
	if (!simple && is_back * beam > 0.0) {
		drift = texture(cave_tex, px * 0.006 + vec2(clock * 0.013, -clock * 0.009)).r;
	}
	color += warm * is_back * dust * light.r * lamp_power * beam * (0.05 + 0.20 * drift);

	float seed = dot(floor(world_px * art), vec2(12.9898, 78.233)) + floor(clock * 4.0) * 3.7;
	float spark = fract(sin(seed) * 43758.5453);
	float twinkle = 0.55 + 0.45 * sin(clock * 3.0 + px.x * 0.7 + px.y * 1.3);
	twinkle += step(0.9, spark) * 1.5;
	float reveal = max(seen, light.b);
	float shine = reveal * glow_boost * (0.30 + 0.5 * twinkle * (0.35 + lamp));
	// The lure: ore far outside the light still winks now and then.
	shine += (1.0 - reveal) * (0.16 + 0.55 * step(0.8, spark) + 0.12 * twinkle);
	shine *= mix(1.0, 0.45, is_loud);
	color = mix(color, vec3(dot(color, vec3(0.4, 0.4, 0.2))), 0.3 * is_loud);
	color *= mix(1.0, mix(0.50, 0.84, light.r), is_loud);
	color += albedo.rgb * shape.a * shine;
	// Ore keeps its color in the dark, more of it the deeper it lies.
	float lure = is_ore * mix(0.30, 0.62, smoothstep(26.0, 66.0, tile.y));
	color = max(color, albedo.rgb * lure * (1.0 + 0.45 * twinkle * shape.a));
	// Blood runs through the deepest rock: thin vessels that light up as the beat passes. They
	// stay inside the rock, so the way through it is never red.
	if (living > 0.0 && is_calm > 0.5) {
		float path = texture(cave_tex, px * art / 250.0 + vec2(0.31, 0.07)).r;
		float thin = texture(cave_tex, px * art / 97.0).r;
		float vessel = smoothstep(0.016, 0.004, abs(path - 0.5)) * step(0.46, thin);
		float wave = 0.5 + 0.5 * sin(path * 9.0 + tile.y * 0.55 + tile.x * 0.3 - clock * 5.2);
		float blood = 0.16 + 0.26 * wave * wave + 0.35 * beat * wave;
		vec3 red = blood_color * mix(0.62, 1.0, wave * beat);
		color = mix(color, red * (0.35 + 0.65 * reveal), vessel * blood * living * (1.0 - 0.6 * light.r));
	}
	if (wave_power > 0.0) {
		// A bright front with a long tail behind it.
		float behind = wave_radius - length(px - wave_at);
		float front = smoothstep(-10.0, 4.0, behind) * smoothstep(150.0, 0.0, behind);
		color += (albedo.rgb * 1.7 + vec3(0.03)) * wave_color * front * wave_power;
	}
	// Bright rock keeps its color instead of burning out to white.
	float peak = max(color.r, max(color.g, color.b));
	float soft = peak < 0.62 ? peak : 0.62 + 0.36 * (1.0 - exp((0.62 - peak) * 1.5));
	color *= soft / max(peak, 0.001);
	COLOR = vec4(color, albedo.a);
}
"""

static var _shader: Shader
static var _caves: ImageTexture


## Parsed once per launch, not with every new mine.
static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	return _shader


## A seamless field of soft hollows, read at two depths and as drifting dust.
static func caves() -> ImageTexture:
	if _caves != null:
		return _caves
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 71
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 2
	var image: Image = noise.get_seamless_image(CAVE_SIDE, CAVE_SIDE)
	_caves = ImageTexture.create_from_image(image)
	return _caves


## The colors of the beds of a mine for the shader. Only some rock is dyed, and ore that lies in it.
static func bed_picture(beds: PackedInt32Array, world: MineWorld, hosts: PackedByteArray) -> Image:
	var wide: int = MineWorld.WIDTH
	var image: Image = Image.create_empty(wide * 3, MineBeds.ROWS, false, Image.FORMAT_RGBA8)
	for at: int in beds.size():
		var cell: Vector2i = MineWorld.cell_of(at)
		var bed: int = beds[at]
		if bed == BedTable.NONE:
			continue
		image.set_pixel(cell.x, cell.y, BedTable.WALLS[bed])
		image.set_pixel(wide + cell.x, cell.y, BedTable.dye_of(bed, world.seed_value))
		var takes: float = 0.0
		if BedTable.takes_dye(hosts[at]) or BedTable.takes_dye(MineChunk.material(world.tiles[at])):
			takes = 1.0
		elif world.tiles[at] == Tiles.GAS:
			# Its pale threads stay what one sees first.
			takes = 0.6
		image.set_pixel(wide * 2 + cell.x, cell.y, Color(takes, 1.0, 0.0))
	# The rows beside the beds have their color too, so no border fades to black.
	for edge: Vector2i in [
		Vector2i(MineBeds.UPPER_ROWS - 1, MineBeds.UPPER_ROWS),
		Vector2i(MineWorld.LAYER5_ROW, MineWorld.LAYER5_ROW - 1)
	]:
		for x: int in wide * 2:
			image.set_pixel(x, edge.y, image.get_pixel(x, edge.x))
	return image


## Role of every kind of tile: what a player looks for or fears stays loud.
static func role_of(kind: int) -> float:
	match kind:
		Tiles.BOULDER, Tiles.GRAVEL, Tiles.GAS, Tiles.RELIC, Tiles.EMBER, Tiles.SEAL:
			return FEATURE
		Tiles.VENT, Tiles.TIMBER, Tiles.GATE, Tiles.PULSE, Tiles.LOCK:
			return FEATURE
		Tiles.CAUL:
			return HIDE
		Tiles.GLAND, Tiles.NEST, Tiles.BEDROCK, Tiles.SKIN:
			return FEATURE
		Tiles.AIRSAC, Tiles.KNOT, Tiles.RESIN:
			return FEATURE
		Tiles.HOTROCK, Tiles.MAGMA, Tiles.CRYSTAL, Tiles.MAGNET, Tiles.SPARK:
			return LOUD
	return CALM


## One pixel per cell of the atlas: its mean color and its role.
static func roles(color_image: Image) -> ImageTexture:
	var image: Image = Image.create_empty(
		TileAtlas.COLUMNS, TileAtlas.ROWS, false, Image.FORMAT_RGBA8
	)
	for cell: int in TileAtlas.EDGE_FIRST:
		var kind: int = cell / TileAtlas.VARIANTS
		var role: float = BACK
		var source: int = cell
		if cell < TileAtlas.BACK_FIRST:
			if kind == Tiles.EMPTY:
				continue
			role = role_of(kind)
			# Ore lies in its host rock: the ground round it is as calm as the rock beside it.
			source = MineChunk.material(kind) * TileAtlas.VARIANTS
		else:
			source = cell - cell % TileAtlas.VARIANTS
		var mean: Color = _mean(color_image, source)
		mean.a = role
		image.set_pixel(cell % TileAtlas.COLUMNS, cell / TileAtlas.COLUMNS, mean)
	# Ore and chests without their rock are lit like those that have one.
	for cell: int in range(TileAtlas.GEM_FIRST, TileAtlas.SAC_CELL + 1):
		var mean: Color = _mean(color_image, Tiles.HUMUS * TileAtlas.VARIANTS)
		mean.a = FEATURE if cell >= TileAtlas.CHEST_CELL else CALM
		image.set_pixel(cell % TileAtlas.COLUMNS, cell / TileAtlas.COLUMNS, mean)
	for piece: int in GrownTiles.COUNT:
		var cell: int = TileAtlas.GROWN_FIRST + piece
		var kind: int = Tiles.HOTROCK if piece < GrownTiles.EMBER_CELLS else Tiles.NERVE
		kind = Tiles.EMBER if piece >= GrownTiles.COALS_FIRST else kind
		var mean: Color = _mean(color_image, kind * TileAtlas.VARIANTS)
		mean.a = role_of(kind)
		image.set_pixel(cell % TileAtlas.COLUMNS, cell / TileAtlas.COLUMNS, mean)
	return ImageTexture.create_from_image(image)


static func _mean(color_image: Image, cell: int) -> Color:
	var part: Image = color_image.get_region(Rect2i(TileAtlas.region(cell)))
	part.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	return part.get_pixel(0, 0)
