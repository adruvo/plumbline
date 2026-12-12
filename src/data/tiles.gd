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
const COUNT: int = 17

const ORE_COUNT: int = 5

## Hits of drill power 1 needed to break the tile. 0 means it cannot be dug.
const HP: PackedInt32Array = [0, 3, 6, 8, 14, 0, 10, 3, 3, 4, 6, 9, 12, 16, 8, 30, 12]
## Subtracted from the drill power on every hit. Power at or below armor does nothing.
const ARMOR: PackedInt32Array = [0, 0, 0, 0, 1, 99, 0, 0, 0, 0, 0, 0, 0, 1, 0, 3, 2]
## Sale value per ore index (COPPER is ore 0).
const ORE_VALUE: PackedInt32Array = [6, 14, 32, 60, 140]
const ORE_NAME_KEYS: PackedStringArray = [
	"ORE_COPPER", "ORE_SILVER", "ORE_GOLD", "ORE_AZURITE", "ORE_STARGLASS"
]


static func is_solid(kind: int) -> bool:
	return kind != EMPTY


## Loose tiles drop when the tile below them is opened.
static func falls(kind: int) -> bool:
	return kind == BOULDER or kind == GRAVEL


## Ore index 0..4, or -1 when the tile holds no ore.
static func ore_index(kind: int) -> int:
	if kind >= COPPER and kind <= STARGLASS:
		return kind - COPPER
	return -1


static func hp(kind: int) -> int:
	return HP[kind] if kind >= 0 and kind < COUNT else 0


static func armor(kind: int) -> int:
	return ARMOR[kind] if kind >= 0 and kind < COUNT else 99


## Damage one hit of the given drill power does to a tile kind.
static func hit_damage(kind: int, power: int) -> int:
	return maxi(power - armor(kind), 0)
