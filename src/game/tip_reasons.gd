class_name TipReasons
extends RefCounted
## Whether the reason of a tip is still there. A tip may wait for its turn, and by then he is
## home, the chest is off his cable or the tank is full again: MineVoice asks here before it says
## one, and while it stands on the screen. Static functions on a MineSim.

## Share of the air under which it is running low, see GameMood.
const LOW_AIR: float = 0.3
## Share of the cable that is out when the end is near.
const LONG_OUT: float = 0.8
## What comes once and would not come again: it waits for a winch or a quiet moment.
const KEEPS: Array[String] = [
	"TIP_RIG_HITCH",
	"TIP_RUNNER",
	"TIP_FORK",
	"TIP_MAP",
	"TIP_LANDING",
	"TIP_STATION",
	"TIP_CURIO",
	"TIP_CANARY",
	"TIP_CLOCK",
	"TIP_GARDENER",
	"TIP_ORDER"
]
## What only somebody at a winch can do something about.
const AT_THE_WINCH: Array[String] = ["TIP_SHOP", "TIP_BOARD", "TIP_EMPTY"]
## What is asked for below and still true when he is home.
const ANYWHERE: Array[String] = ["TIP_HEART_LOST", "TIP_TOO_LIGHT", "TIP_WEEKLY", "TIP_DAILY"]


## below: it was asked for under the winch.
static func still_there(id: String, sim: MineSim, below: bool) -> bool:
	if AT_THE_WINCH.has(id):
		return sim.at_base()
	if below and sim.at_base() and not (ANYWHERE.has(id) or KEEPS.has(id)):
		return false
	if id.begins_with("TIP_JOB_"):
		return sim.board.job() != null
	match id:
		"TIP_AIR":
			return sim.air_fraction() < LOW_AIR and not sim.at_base()
		"TIP_CHEST":
			return sim.haul.item == RoomTable.Item.CHEST
		"TIP_BELL":
			return sim.haul.item == RoomTable.Item.BELL
		"TIP_MAN":
			return sim.haul.item == RoomTable.Item.MAN
		"TIP_HEART", "TIP_HEART_HELD", "TIP_HEART_HELD_PULL":
			return sim.carries_heart
		"TIP_HEART_LOST":
			return not sim.carries_heart
		"TIP_CUT":
			return sim.cable_cut
		"TIP_CUT_SPLICE":
			return sim.cable_cut and sim.stump != null
		"TIP_BAG":
			return sim.cargo_count() >= sim.gear.bag_size
		"TIP_ORE":
			return sim.cargo_count() > 0
		"TIP_CABLE":
			return sim.cable_used() >= MineCable.limit(sim) * LONG_OUT
		"TIP_CORNER", "TIP_PITON":
			return sim.rope.corner_count() >= 2
		"TIP_GAS":
			return not sim.gas.is_empty()
	return true
