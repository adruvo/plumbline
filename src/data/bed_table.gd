class_name BedTable
extends RefCounted
## The beds of ground a mine is laid down in over the Kiln: what they are made of, the color of
## the wall behind them, and the small old things that lie in each. MineBeds says which bed a
## place belongs to, TopsoilGenerator fills it in.

enum Bed { HUMUS, CLAY, SAND, CHALK, COAL, MOSS, SLATE, IRON, VERDIGRIS, AMETHYST }

const NONE: int = -1
const COUNT: int = 10
const IDS: PackedStringArray = [
	"humus", "clay", "sand", "chalk", "coal", "moss", "slate", "iron", "verdigris", "amethyst"
]
## The beds of the topsoil under the first one, and those of the shale: every mine has them in
## another order.
const TOPSOIL: PackedInt32Array = [Bed.CLAY, Bed.SAND, Bed.CHALK, Bed.COAL, Bed.MOSS]
const SHALE: PackedInt32Array = [Bed.SLATE, Bed.IRON, Bed.VERDIGRIS, Bed.AMETHYST]
## The ground of a bed. The shale stays shale, so a cable saws all of it alike: only its color
## is another one, see ROCK_DYE.
const GROUND: PackedInt32Array = [
	Tiles.HUMUS,
	Tiles.CLAY,
	Tiles.SAND,
	Tiles.CHALK,
	Tiles.COAL,
	Tiles.MOSS,
	Tiles.SHALE,
	Tiles.SHALE,
	Tiles.SHALE,
	Tiles.SHALE
]
## The wall behind the tunnels: cool behind warm ground, warm behind cool ground.
const WALLS: PackedColorArray = [
	Color("3a4a5c"),
	Color("24505a"),
	Color("4a3560"),
	Color("2f4a78"),
	Color("6a4526"),
	Color("1e5a58"),
	Color("4a3a5c"),
	Color("1f4d5c"),
	Color("5c3f33"),
	Color("27406e")
]
## The color the shale of a bed is dyed in, alpha says how much.
const ROCK_DYE: PackedColorArray = [
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0.44, 0.46, 0.60, 0),
	Color(0.86, 0.36, 0.24, 0.86),
	Color(0.30, 0.68, 0.36, 0.86),
	Color(0.42, 0.40, 0.92, 0.80)
]

## The earth right under the yard is the first thing of every mine: not always the same brown.
const EARTH_DYE: PackedColorArray = [
	Color(0, 0, 0, 0),
	Color(0.84, 0.56, 0.18, 0.8),
	Color(0.86, 0.36, 0.27, 0.75),
	Color(0.50, 0.57, 0.68, 0.8),
	Color(0.54, 0.59, 0.36, 0.7),
]
## How much lighter than its own grey the dyed shale is.
const SHALE_LIGHT: float = 1.9


static func is_valid(bed: int) -> bool:
	return bed >= 0 and bed < COUNT


## The ground of a bed is one of the soft kinds of the topsoil.
static func is_soil(kind: int) -> bool:
	return kind >= Tiles.CLAY and kind <= Tiles.MOSS


## A color of shale the way the rock of this bed has it, the same as RockShader does it.
static func dyed(color: Color, bed: int, world_seed: int) -> Color:
	var dye: Color = dye_of(bed, world_seed)
	if dye.a <= 0.0:
		return color
	var tone: float = (color.r * 0.3 + color.g * 0.5 + color.b * 0.2) * SHALE_LIGHT
	var mixed: Color = color.lerp(Color(dye.r * tone, dye.g * tone, dye.b * tone), dye.a)
	return Color(mixed, color.a)


static func dye_of(bed: int, world_seed: int) -> Color:
	if bed == Bed.HUMUS:
		return EARTH_DYE[posmod(world_seed, EARTH_DYE.size())]
	return ROCK_DYE[bed] if is_valid(bed) else EARTH_DYE[0]


## The ground a dye is for: the rest has a color of its own.
static func takes_dye(kind: int) -> bool:
	return kind == Tiles.SHALE or kind == Tiles.HUMUS
