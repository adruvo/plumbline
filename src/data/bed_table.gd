class_name BedTable
extends RefCounted
## The beds of ground a mine is laid down in, over the Kiln and in the Living Rock: what they are
## made of and the color of the wall behind them. MineBeds says which bed a place belongs to,
## TopsoilGenerator and LivingGenerator fill it in.

enum Bed {
	HUMUS,
	CLAY,
	SAND,
	CHALK,
	COAL,
	MOSS,
	SLATE,
	IRON,
	VERDIGRIS,
	AMETHYST,
	OSSUARY,
	MUSCLE,
	GILLS,
	NERVES,
	COMB,
	WINDING
}

const NONE: int = -1
const COUNT: int = 16
const IDS: PackedStringArray = [
	"humus",
	"clay",
	"sand",
	"chalk",
	"coal",
	"moss",
	"slate",
	"iron",
	"verdigris",
	"amethyst",
	"ossuary",
	"muscle",
	"gills",
	"nerves",
	"comb",
	"winding"
]
## The beds of the topsoil under the first one, and those of the shale: every mine has them in
## another order.
const TOPSOIL: PackedInt32Array = [Bed.CLAY, Bed.SAND, Bed.CHALK, Bed.COAL, Bed.MOSS]
const SHALE: PackedInt32Array = [Bed.SLATE, Bed.IRON, Bed.VERDIGRIS, Bed.AMETHYST]
## The beds of the Living Rock, three of them in a mine. The winding is the Old Drum alone.
const LIVING: PackedInt32Array = [Bed.OSSUARY, Bed.MUSCLE, Bed.GILLS, Bed.NERVES, Bed.COMB]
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
	Tiles.SHALE,
	Tiles.BONE,
	Tiles.FLESH,
	Tiles.GILL,
	Tiles.NERVE,
	Tiles.COMB,
	Tiles.WOUND
]
## The wall behind the tunnels: dark and almost grey in every bed, a little cool behind warm
## ground and a little warm behind cool ground. Open space is told from rock by how light it is,
## the color only says where he is.
const WALLS: PackedColorArray = [
	Color("26303a"),
	Color("20323a"),
	Color("2e2a3c"),
	Color("26304a"),
	Color("2b211b"),
	Color("2a2c3c"),
	Color("33293a"),
	Color("20323c"),
	Color("35292a"),
	Color("33282a"),
	Color("1e3036"),
	Color("262338"),
	Color("35222e"),
	Color("2e2a26"),
	Color("2a2038"),
	Color("1f2a33")
]
## The color the shale and the hard rock of a bed are dyed in, alpha says how much. In the Living
## Rock only sinew takes it, and it is the color that runs in the vessels.
const ROCK_DYE: PackedColorArray = [
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0, 0, 0, 0),
	Color(0.38, 0.58, 0.66, 0.70),
	Color(0.80, 0.42, 0.29, 0.82),
	Color(0.38, 0.63, 0.42, 0.80),
	Color(0.50, 0.46, 0.84, 0.78),
	Color(0.80, 0.16, 0.18, 0.45),
	Color(1.00, 0.30, 0.22, 0.45),
	Color(0.20, 0.86, 0.72, 0.45),
	Color(0.36, 0.56, 1.00, 0.45),
	Color(1.00, 0.66, 0.16, 0.45),
	Color(0.86, 0.70, 0.42, 0.45)
]

## The earth right under the yard is the first thing of every mine: not always the same brown.
const EARTH_DYE: PackedColorArray = [
	Color(0, 0, 0, 0),
	Color(0.84, 0.56, 0.18, 0.8),
	Color(0.86, 0.36, 0.27, 0.75),
	Color(0.50, 0.57, 0.68, 0.8),
	Color(0.54, 0.59, 0.36, 0.7),
]
## How much lighter than its own grey the dyed rock is, the same number as in RockShader.
const SHALE_LIGHT: float = 1.9


static func is_valid(bed: int) -> bool:
	return bed >= 0 and bed < COUNT


## The ground of a bed is one of the soft kinds of the topsoil.
static func is_soil(kind: int) -> bool:
	return kind >= Tiles.CLAY and kind <= Tiles.MOSS


static func is_living(bed: int) -> bool:
	return bed >= Bed.OSSUARY and bed < COUNT


## The ground ore can lie in at this depth: soil, shale or living rock.
static func is_ground(kind: int, row: int) -> bool:
	if row >= MineRows.LAYER5_ROW:
		var is_bed: bool = kind >= Tiles.FLESH and kind <= Tiles.COMB
		return kind == Tiles.BONE or kind == Tiles.WOUND or is_bed
	return kind == Tiles.SHALE if row >= MineRows.LAYER2_ROW else is_soil(kind)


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
	return [Tiles.SHALE, Tiles.HUMUS, Tiles.HARDROCK, Tiles.SINEW].has(kind)
