class_name TaleTable
extends RefCounted
## What the trips after the first five bring, one thing each: somebody who lives down there, a
## hunter that follows the noise of the drill, a room nobody has seen, something the ground does
## or a bet with the keeper. Every tale belongs to a layer and is told once before any comes
## again. MineTales deals them out and holds their rules.

enum Tale {
	SMITH,
	MOLE,
	BET_FAST,
	CANARY,
	STAR,
	EEL,
	SCHOLAR,
	FLOOD,
	RAILS,
	BET_BAG,
	SKULL,
	ENGINE,
	LETTER,
	BET_PLUMB,
	CELLAR,
	CHOIR,
	SALAMANDER,
	STOKER,
	ERUPTION,
	FOUNDRY,
	CRAB,
	STILL,
	HERMIT,
	WARDEN,
	GUIDE,
	CYST,
	CLOCK,
	ORRERY,
	DRIFT,
	GARDENER,
	MURAL,
	BREATH,
	RUNNER,
	FORK,
}
enum Kind { PERSON, HUNTER, ROOM, EVENT, BET }

const COUNT: int = 34
const NONE: int = -1
const IDS: PackedStringArray = [
	"smith",
	"mole",
	"bet_fast",
	"canary",
	"star",
	"eel",
	"scholar",
	"flood",
	"rails",
	"bet_bag",
	"skull",
	"engine",
	"letter",
	"bet_plumb",
	"cellar",
	"choir",
	"salamander",
	"stoker",
	"eruption",
	"foundry",
	"crab",
	"still",
	"hermit",
	"warden",
	"guide",
	"cyst",
	"clock",
	"orrery",
	"drift",
	"gardener",
	"mural",
	"breath",
	"runner",
	"fork",
]
## The layer a tale belongs to.
const LAYER: PackedInt32Array = [
	1,
	1,
	1,
	1,
	1,
	2,
	2,
	2,
	2,
	2,
	2,
	2,
	2,
	2,
	2,
	2,
	3,
	3,
	3,
	3,
	4,
	4,
	4,
	5,
	5,
	5,
	4,
	4,
	4,
	5,
	5,
	5,
	2,
	2
]
const KIND: PackedInt32Array = [
	Kind.PERSON,
	Kind.HUNTER,
	Kind.BET,
	Kind.PERSON,
	Kind.EVENT,
	Kind.HUNTER,
	Kind.PERSON,
	Kind.EVENT,
	Kind.ROOM,
	Kind.BET,
	Kind.ROOM,
	Kind.EVENT,
	Kind.PERSON,
	Kind.BET,
	Kind.ROOM,
	Kind.ROOM,
	Kind.HUNTER,
	Kind.PERSON,
	Kind.EVENT,
	Kind.ROOM,
	Kind.HUNTER,
	Kind.EVENT,
	Kind.PERSON,
	Kind.HUNTER,
	Kind.EVENT,
	Kind.ROOM,
	Kind.PERSON,
	Kind.ROOM,
	Kind.EVENT,
	Kind.PERSON,
	Kind.ROOM,
	Kind.EVENT,
	Kind.ROOM,
	Kind.ROOM,
]
## The room it brings along, -1 for none.
const ROOM: PackedInt32Array = [
	RoomTable.SMITHY,
	-1,
	-1,
	RoomTable.LAMPROOM,
	RoomTable.CRATER,
	-1,
	RoomTable.STUDY,
	-1,
	RoomTable.RAILS,
	-1,
	RoomTable.SKULL,
	RoomTable.SHED,
	RoomTable.GRAVE,
	-1,
	RoomTable.CELLAR,
	RoomTable.CHOIR,
	-1,
	RoomTable.STOKEHOLE,
	-1,
	RoomTable.FOUNDRY,
	-1,
	-1,
	RoomTable.HERMITAGE,
	-1,
	-1,
	RoomTable.CYST,
	RoomTable.CLOCKWORK,
	RoomTable.ORRERY,
	-1,
	RoomTable.ARBOR,
	RoomTable.GALLERY,
	-1,
	RoomTable.HOIST,
	RoomTable.BELFRY,
]
## What may come again once everything of a layer was told.
const AGAIN: PackedInt32Array = [
	Tale.MOLE,
	Tale.BET_FAST,
	Tale.STAR,
	Tale.EEL,
	Tale.FLOOD,
	Tale.BET_BAG,
	Tale.BET_PLUMB,
	Tale.SALAMANDER,
	Tale.ERUPTION,
	Tale.CRAB,
	Tale.STILL,
	Tale.WARDEN,
	Tale.GUIDE,
	Tale.DRIFT,
	Tale.BREATH,
]
## Told before anything else, in their layer and in every one below it, until he has them: a tool
## lies there that changes how he digs. The runner waits for a cable that is worth it, and the
## hammer until a bag went up on it.
const FIRST: PackedInt32Array = [Tale.RUNNER, Tale.FORK]
const RUNNER_REACH: int = 54
const FORK_BAGS: int = 1
## Trips he looks for a tool. Then the keeper has found it himself.
const PATIENCE: int = 2
## What a trip brings besides its own tale, by layer: nobody goes down there often, so there is
## more on the way.
const MORE: PackedInt32Array = [0, 1, 1, 2, 2]
## Rows a room of a layer may lie in.
const ROWS: Array[Vector2i] = [
	Vector2i(7, 26),
	Vector2i(30, MineWorld.SEAL_ROW - 3),
	Vector2i(MineWorld.KILN_ROW + 4, MineWorld.GATE_ROW - 3),
	Vector2i(MineWorld.VAULT_ROW + 4, MineWorld.LOCK_ROW - 3),
	Vector2i(MineWorld.LIVING_ROW + 4, MineWorld.HEART_ROW - 5),
]
## What a won bet pays, by layer.
const BET_PAY: PackedInt32Array = [50, 110, 380, 800, 1300]


static func is_valid(tale: int) -> bool:
	return tale >= 0 and tale < COUNT


## The tale a room or a thing in a room belongs to, NONE for the others.
static func of_room(room: int) -> int:
	return ROOM.find(room) if room >= RoomTable.SMITHY else NONE


static func of_item(item: int) -> int:
	if item < RoomTable.Item.SMITH:
		return NONE
	for tale: int in COUNT:
		if ROOM[tale] >= 0 and RoomTable.ITEMS[ROOM[tale]].x == item:
			return tale
	return NONE


static func is_bet(tale: int) -> bool:
	return is_valid(tale) and KIND[tale] == Kind.BET


## Somebody who lives down there, or a room: something that lies in one place.
static func is_place(tale: int) -> bool:
	return is_valid(tale) and (KIND[tale] == Kind.PERSON or KIND[tale] == Kind.ROOM)


static func is_hunter(tale: int) -> bool:
	return is_valid(tale) and KIND[tale] == Kind.HUNTER


## The hunter of a layer, 1 to 5.
static func hunter_of(layer: int) -> int:
	return [Tale.MOLE, Tale.EEL, Tale.SALAMANDER, Tale.CRAB, Tale.WARDEN][clampi(layer, 1, 5) - 1]


## What he says when it is still down there and nobody has been to see it.
static func again_key(tale: int) -> String:
	match KIND[tale]:
		Kind.PERSON:
			return "KEEPER_AGAIN_PERSON"
		Kind.ROOM:
			return "KEEPER_AGAIN_ROOM"
	return before_key(tale)


## In the mine without a bottom he knows no names any more.
static func deeper_key(tale: int) -> String:
	match KIND[tale]:
		Kind.PERSON:
			return "KEEPER_DEEPER_PERSON"
		Kind.ROOM:
			return "KEEPER_DEEPER_ROOM"
	return before_key(tale)


## What the keeper says before the trip, and when the miner is back from it.
static func before_key(tale: int) -> String:
	return "KEEPER_%s" % IDS[tale].to_upper()


static func gift_key(tale: int) -> String:
	return "KEEPER_%s_GIFT" % IDS[tale].to_upper()


static func after_key(tale: int, won: bool = true) -> String:
	if not won:
		return "KEEPER_BET_LOST"
	return "KEEPER_%s_AFTER" % IDS[tale].to_upper()


static func tip_key(tale: int) -> String:
	return "TIP_%s" % IDS[tale].to_upper()
