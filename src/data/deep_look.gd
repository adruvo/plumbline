class_name DeepLook
extends RefCounted
## What the three deep layers look like: rock, the hollow behind the tunnels and the edge between
## them each have a color of their own in every layer, so one glance says what is solid, what is
## open and how deep he is. Pure data; RockShader mixes it in, and it goes soft from layer to layer.
##
## The Kiln is grey ash round a hollow that is red from far below: hot seams are the only orange
## there. The Vault is blue steel round dull brass, the Living Rock has the colors of its beds round
## the blue of a vein.

const LAYERS: int = 3
## The color calm rock is dyed in, and how much of it that takes. Ore and danger keep their own.
const ROCK: PackedColorArray = [Color("b4a2a6"), Color("8ea4d4"), Color("d8a8a8")]
const ROCK_TAKES: Vector3 = Vector3(0.66, 0.5, 0.0)
const ROCK_LIGHT: Vector3 = Vector3(1.5, 1.75, 1.35)
## The hollow, darker than the rock and of another hue.
const WALL: PackedColorArray = [Color("421a1c"), Color("4a3d1e"), Color("2c2a5e")]
const WALL_TAKES: Vector3 = Vector3(0.92, 0.92, 0.7)
## How much lighter the caves behind the wall are than the wall: something burns down there.
const FAR_LIGHT: Vector3 = Vector3(1.5, 1.2, 1.1)
## The lip of the rock beside an open cell.
const RIM: PackedColorArray = [Color("ffe0cc"), Color("cfe0ff"), Color("ffdcd0")]
## Rock nobody has seen yet.
const SHADE: PackedColorArray = [Color("988a9a"), Color("7c8cb8"), Color("a08aa0")]
## The topsoil and the shale have the colors of their tiles: how much lighter than those their rock,
## their hollow and the rock nobody has seen yet are.
const UPPER_ROCK: Vector2 = Vector2(1.22, 1.25)
const UPPER_WALL: Vector2 = Vector2(1.45, 1.45)
const UPPER_SHADE: Vector2 = Vector2(1.45, 1.4)
## A mine of another nature leans to colors of its own: the hollow to that of its Kiln, the rock
## less and to that of its heart.
const LEANS: Vector2 = Vector2(0.5, 0.34)

## The hollow of the Kiln in the mine of every nature, in the order of NatureTable: mixed with the
## red of the common one most of them would turn grey, the one hue the ash has. Never the blue
## green of water, least of all in the Drowned mine: a dry way and a lake must not look alike.
const KILN_WALLS: PackedColorArray = [
	Color("421a1c"),
	Color("2a2456"),
	Color("42300f"),
	Color("4c1c34"),
	Color("40194c"),
	Color("5c1806"),
	Color("20380f"),
]


static func apply(material: ShaderMaterial, nature: int) -> void:
	material.set_shader_parameter("deep_rock", columns(rock_of(nature)))
	material.set_shader_parameter("deep_wall", columns(wall_of(nature)))
	material.set_shader_parameter("deep_rim", columns(RIM))
	material.set_shader_parameter("deep_shade", columns(SHADE))
	material.set_shader_parameter("rock_takes", ROCK_TAKES)
	material.set_shader_parameter("rock_light", ROCK_LIGHT)
	material.set_shader_parameter("wall_takes", WALL_TAKES)
	material.set_shader_parameter("far_light", FAR_LIGHT)
	material.set_shader_parameter("upper_rock", UPPER_ROCK)
	material.set_shader_parameter("upper_wall", UPPER_WALL)
	material.set_shader_parameter("upper_shade", UPPER_SHADE)
	var skin: Color = ChamberLook.SKINS[nature]
	material.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))


static func rock_of(nature: int) -> PackedColorArray:
	return _leaning(ROCK, nature, ChamberLook.SKINS[nature], LEANS.y)


static func wall_of(nature: int) -> PackedColorArray:
	var walls: PackedColorArray = _leaning(WALL, nature, KILN_WALLS[nature], LEANS.x)
	walls[0] = KILN_WALLS[nature]
	return walls


## How light a color is for the eye.
static func light_of(color: Color) -> float:
	return color.r * 0.3 + color.g * 0.59 + color.b * 0.11


## Another hue, but as light as before: the hollow stays darker than the rock in every mine.
static func _leaning(
	colors: PackedColorArray, nature: int, toward: Color, share: float
) -> PackedColorArray:
	if nature == NatureTable.PLAIN:
		return colors
	var made: PackedColorArray = PackedColorArray()
	for color: Color in colors:
		var tint: Color = toward * (light_of(color) / light_of(toward))
		made.append(Color(color.lerp(tint, share), 1.0))
	return made


## Three colors as the matrix the shader multiplies with the weights of the layers.
static func columns(colors: PackedColorArray) -> Basis:
	var made: Basis = Basis()
	for layer: int in LAYERS:
		made[layer] = Vector3(colors[layer].r, colors[layer].g, colors[layer].b)
	return made
