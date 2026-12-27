class_name Tiles
extends RefCounted
## Tile kinds of the mine and their fixed properties. Pure data, used by sim and view.

const EMPTY: int = 0
const DIRT: int = 1
const STONE: int = 2
const SHALE: int = 3
const HARDROCK: int = 4
const BEDROCK: int = 5
const BOULDER: int = 6
const GRAVEL: int = 7
const GAS: int = 8
const COPPER: int = 9
const SILVER: int = 10
const GOLD: int = 11
const AZURITE: int = 12
const STARGLASS: int = 13
const RELIC: int = 14
const EMBER: int = 15
const SEAL: int = 16
## Layer 3, the Kiln.
const BASALT: int = 17
const OBSIDIAN: int = 18
const HOTROCK: int = 19
const SLAG: int = 20
const VENT: int = 21
const OPAL: int = 22
const SUNSTONE: int = 23
## Set pieces and the gate at the bottom of the Kiln.
const TIMBER: int = 24
const GATE: int = 25
const CRYSTAL: int = 26
const MAGMA: int = 27
## Layer 4, the Magnet Vault.
const FERRITE: int = 28
const STEELROCK: int = 29
const RUST: int = 30
## Grips a cable that lies beside it.
const MAGNET: int = 31
## Sends a shock down a cable that lies beside it.
const SPARK: int = 32
## Drags the miner towards itself on a steady beat.
const PULSE: int = 33
const STARIRON: int = 34
const AURORITE: int = 35
## The lock over the core, the bottom of the Vault.
const LOCK: int = 36
## Layer 5, the Living Rock.
const BONE: int = 37
const SINEW: int = 38
const MARROW: int = 39
## Grows into a hole that the cable does not keep open. Soft.
const BUD: int = 40
## Swells while a cable touches it and burns the cable through when it bursts.
const GLAND: int = 41
const PEARL: int = 42
const ICHOR: int = 43
## The skin around the chamber of the heart.
const CAUL: int = 44
## Home of the grubs that gnaw at a cable lying still beside it.
const NEST: int = 45
## The beds of the topsoil, see BedTable: each has its own color, its own sound and its own
## finds in it. Coal and sand are easy to dig, chalk and mossy rock take a little longer.
const CLAY: int = 46
const CHALK: int = 47
const SAND: int = 48
const COAL: int = 49
const HUMUS: int = 50
const MOSS: int = 51
## Skin stretched over a hole in the Living Rock. No drill bites it, a struck cable opens it.
const SKIN: int = 52
## The beds of the Living Rock, see BedTable: muscle, gills, nerves and a comb. Bone is the fifth.
const FLESH: int = 53
const GILL: int = 54
const NERVE: int = 55
const COMB: int = 56
## What sits in them, see MineLiving.open_pocket: a sac full of air, a knot of nerves that lights up
## what is near, and a cell of resin that runs down the cable and lets it slide over its bends.
const AIRSAC: int = 57
const KNOT: int = 58
const RESIN: int = 59
## The Old Drum: cable wound on cable. Whoever cuts one turn has those beside it too.
const WOUND: int = 60
const COUNT: int = 61

const ORE_COUNT: int = 11

## Hits of drill power 1 needed to break the tile. 0 means it cannot be dug.
const HP: PackedInt32Array = [
	0,
	3,
	6,
	8,
	14,
	0,
	10,
	3,
	3,
	4,
	6,
	9,
	12,
	16,
	8,
	30,
	12,
	16,
	26,
	9,
	5,
	0,
	18,
	24,
	3,
	16,
	3,
	8,
	24,
	40,
	12,
	26,
	18,
	0,
	26,
	34,
	30,
	34,
	52,
	22,
	6,
	12,
	38,
	46,
	30,
	10,
	4,
	5,
	3,
	4,
	3,
	5,
	0,
	32,
	30,
	36,
	28,
	12,
	12,
	12,
	20
]
## Subtracted from the drill power on every hit. Power at or below armor does nothing.
const ARMOR: PackedInt32Array = [
	0,
	0,
	0,
	0,
	1,
	99,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	1,
	0,
	3,
	2,
	1,
	3,
	0,
	0,
	99,
	1,
	2,
	0,
	4,
	0,
	0,
	2,
	4,
	1,
	2,
	1,
	99,
	2,
	3,
	5,
	3,
	5,
	2,
	2,
	2,
	4,
	5,
	5,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	99,
	3,
	3,
	3,
	3,
	2,
	2,
	2,
	2
]
## What the Wire saw relic lets a cable cut besides ore.
const ANY_ROCK: PackedInt32Array = [
	DIRT,
	STONE,
	BASALT,
	HOTROCK,
	SLAG,
	TIMBER,
	HARDROCK,
	FERRITE,
	RUST,
	MAGNET,
	BONE,
	SINEW,
	MARROW,
	BUD,
	NEST,
	CLAY,
	CHALK,
	SAND,
	COAL,
	HUMUS,
	MOSS,
	FLESH,
	GILL,
	NERVE,
	COMB
]
## Sale value per ore index (COPPER is ore 0).
const ORE_VALUE: PackedInt32Array = [6, 14, 32, 60, 110, 120, 160, 170, 195, 200, 240]
const ORE_NAME_KEYS: PackedStringArray = [
	"ORE_COPPER",
	"ORE_SILVER",
	"ORE_GOLD",
	"ORE_AZURITE",
	"ORE_STARGLASS",
	"ORE_OPAL",
	"ORE_SUNSTONE",
	"ORE_STARIRON",
	"ORE_AURORITE",
	"ORE_PEARL",
	"ORE_ICHOR"
]


static func is_solid(kind: int) -> bool:
	return kind != EMPTY


## Loose tiles drop when the tile below them is opened.
static func falls(kind: int) -> bool:
	return kind == BOULDER or kind == GRAVEL


## Ore index 0..10, or -1 when the tile holds no ore.
static func ore_index(kind: int) -> int:
	if kind >= COPPER and kind <= STARGLASS:
		return kind - COPPER
	if kind == OPAL or kind == SUNSTONE:
		return kind - OPAL + 5
	if kind == STARIRON or kind == AURORITE:
		return kind - STARIRON + 7
	if kind == PEARL or kind == ICHOR:
		return kind - PEARL + 9
	return -1


## The plain rock of a layer, what is left when the ore is taken out of a tile.
static func host_rock(layer: int) -> int:
	match layer:
		2:
			return SHALE
		3:
			return BASALT
		4:
			return FERRITE
		5:
			return BONE
	return STONE


## Rock that heats a cable lying next to it.
static func is_hot(kind: int) -> bool:
	return kind == HOTROCK or kind == MAGMA


## What a cable saws through where it bends. In the Shale Deeps shale and the ore in it
## give way; with the Wire saw relic every ordinary rock does, in every layer.
static func sawable(kind: int, layer: int, any_rock: bool) -> bool:
	if kind == SHALE or kind == CRYSTAL:
		return true
	if ore_index(kind) >= 0 or kind == GAS:
		return layer == 2 or any_rock
	return any_rock and ANY_ROCK.has(kind)


static func hp(kind: int) -> int:
	return HP[kind] if kind >= 0 and kind < COUNT else 0


static func armor(kind: int) -> int:
	return ARMOR[kind] if kind >= 0 and kind < COUNT else 99


## Damage one hit of the given drill power does to a tile kind.
static func hit_damage(kind: int, power: int) -> int:
	return maxi(power - armor(kind), 0)
