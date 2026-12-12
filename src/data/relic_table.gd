class_name RelicTable
extends RefCounted
## Relics found in chests underground. Each changes the rules of the current descent.

const LODESTONE: int = 0
const SPOOL: int = 1
const LUNG: int = 2
const BIT: int = 3
const CANARY: int = 4
const COUNT: int = 5

const IDS: PackedStringArray = ["lodestone", "spool", "lung", "bit", "canary"]

## Ore sells for this much more with the Lodestone.
const LODESTONE_VALUE: float = 1.25
## Corner friction is multiplied by this with the Feather Spool.
const SPOOL_FRICTION: float = 0.5
## Air capacity multiplier of the Deep Lung.
const LUNG_AIR: float = 1.3
## Molten Bit: extra drill power and the price in air.
const BIT_POWER: int = 2
const BIT_AIR_DRAIN: float = 1.2


static func name_key(relic: int) -> String:
	return "RELIC_%s" % IDS[relic].to_upper()


static func text_key(relic: int) -> String:
	return "RELIC_%s_TEXT" % IDS[relic].to_upper()
