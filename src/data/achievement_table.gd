class_name AchievementTable
extends RefCounted
## The achievements. The ids are the api names to create in Steamworks with the own app id
## (see docs/release.md); the name and the text are translation keys "<ID>" and "<ID>_TEXT".
## Who earns them is decided in AchievementRules.

const FIRST_SALE: String = "ACH_FIRST_SALE"
const LAYER_2: String = "ACH_LAYER_2"
const EMBER_HALL: String = "ACH_EMBER_HALL"
const IRON_HALL: String = "ACH_IRON_HALL"
const LIVING_HALL: String = "ACH_LIVING_HALL"
const HEART: String = "ACH_HEART"
const HEART_STRAIGHT: String = "ACH_HEART_STRAIGHT"
const HEART_NO_CUT: String = "ACH_HEART_NO_CUT"
const SHIFT_2: String = "ACH_SHIFT_2"
const SHIFT_4: String = "ACH_SHIFT_4"
const SHIFT_8: String = "ACH_SHIFT_8"
const CABLES_OWNED: String = "ACH_CABLES_OWNED"
const CABLE_HEARTS: String = "ACH_CABLE_HEARTS"
const CABLE_VETERAN: String = "ACH_CABLE_VETERAN"
const NATURES: String = "ACH_NATURES"
const ORDER: String = "ACH_ORDER"
const RELICS_OPEN: String = "ACH_RELICS_OPEN"
const RELICS_SEEN: String = "ACH_RELICS_SEEN"
const CONTRACT: String = "ACH_CONTRACT"
const CONTRACTS_HALF: String = "ACH_CONTRACTS_HALF"
const CONTRACTS_ALL: String = "ACH_CONTRACTS_ALL"
const ENDLESS: String = "ACH_ENDLESS"
const SEEDED: String = "ACH_SEEDED"
const ROOTS: String = "ACH_ROOTS"
const SPLICE: String = "ACH_SPLICE"
const SAW: String = "ACH_SAW"
const PLUMB: String = "ACH_PLUMB"
const STRONGBOX: String = "ACH_STRONGBOX"
const KNOTS: String = "ACH_KNOTS"
const RICH: String = "ACH_RICH"
const MAXED: String = "ACH_MAXED"

## In the order the achievement screen lists them.
const IDS: PackedStringArray = [
	FIRST_SALE,
	LAYER_2,
	EMBER_HALL,
	IRON_HALL,
	LIVING_HALL,
	HEART,
	HEART_STRAIGHT,
	HEART_NO_CUT,
	SHIFT_2,
	SHIFT_4,
	SHIFT_8,
	CABLES_OWNED,
	CABLE_HEARTS,
	CABLE_VETERAN,
	NATURES,
	ORDER,
	RELICS_OPEN,
	RELICS_SEEN,
	CONTRACT,
	CONTRACTS_HALF,
	CONTRACTS_ALL,
	ENDLESS,
	SEEDED,
	ROOTS,
	SPLICE,
	SAW,
	PLUMB,
	STRONGBOX,
	KNOTS,
	RICH,
	MAXED,
]

## Numbers the rules ask for.
const CABLE_VETERAN_SHIFT: int = 4
const CABLE_VETERAN_COUNT: int = 3
const SEEDED_COUNT: int = 5
const ROOTS_COUNT: int = 9
const SAWN_COUNT: int = 40
const PLUMB_METRES: int = 40
const KNOTS_COUNT: int = 3
const RICH_SOLD: int = 100000
## The endless depth counts: past the second heart, one full round below the first.
const ENDLESS_DEPTH: int = MineWorld.HEART_ROW * 2 - MineWorld.LAYER3_ROW


static func text_key(id: String) -> String:
	return "%s_TEXT" % id
