class_name TaleTable
extends RefCounted
## What a trip brings by itself: the five openings of a new player, one after the other, and then
## somebody who lives down there, a hunter that follows the noise of the drill, a room nobody has
## seen, or something the ground does. One row of DATA is all a tale is; TripDealer deals them, and
## TaleRules and GroundRules have what they do. What he is asked to do is a job, see JobTable.

enum Tale {
	MAP,
	CHEST,
	TREMOR,
	KNOCK,
	VEIN,
	MOLE,
	CANARY,
	EEL,
	FLOOD,
	RAILS,
	SKULL,
	LETTER,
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
enum Kind { OPENING, PERSON, HUNTER, ROOM, EVENT, TOOL }
enum Field { ID, LAYER, KIND, ROOM, AGAIN }

const COUNT: int = 32
const NONE: int = -1
## Tales of the first trips, in their order: Tale.MAP to Tale.VEIN.
const OPENINGS: int = 5
## Name in saves and texts, layer it belongs to, kind, room it brings (-1 for none), and whether it
## may come again once everything of its layer was told.
const DATA: Array[Array] = [
	["map", 1, Kind.OPENING, RoomTable.KEEPSAKE, false],
	["chest", 1, Kind.OPENING, RoomTable.HEAVY, false],
	["tremor", 1, Kind.OPENING, -1, false],
	["knock", 1, Kind.OPENING, RoomTable.TRAPPED, false],
	["vein", 1, Kind.OPENING, RoomTable.VEIN, false],
	["mole", 1, Kind.HUNTER, -1, true],
	["canary", 1, Kind.PERSON, RoomTable.LAMPROOM, false],
	["eel", 2, Kind.HUNTER, -1, true],
	["flood", 2, Kind.EVENT, -1, true],
	["rails", 2, Kind.ROOM, RoomTable.RAILS, false],
	["skull", 2, Kind.ROOM, RoomTable.SKULL, false],
	["letter", 2, Kind.PERSON, RoomTable.GRAVE, false],
	["cellar", 2, Kind.ROOM, RoomTable.CELLAR, false],
	["choir", 2, Kind.ROOM, RoomTable.CHOIR, false],
	["salamander", 3, Kind.HUNTER, -1, true],
	["stoker", 3, Kind.PERSON, RoomTable.STOKEHOLE, false],
	["eruption", 3, Kind.EVENT, -1, true],
	["foundry", 3, Kind.ROOM, RoomTable.FOUNDRY, false],
	["crab", 4, Kind.HUNTER, -1, true],
	["still", 4, Kind.EVENT, -1, true],
	["hermit", 4, Kind.PERSON, RoomTable.HERMITAGE, false],
	["warden", 5, Kind.HUNTER, -1, true],
	["guide", 5, Kind.EVENT, -1, true],
	["cyst", 5, Kind.ROOM, RoomTable.CYST, false],
	["clock", 4, Kind.PERSON, RoomTable.CLOCKWORK, false],
	["orrery", 4, Kind.ROOM, RoomTable.ORRERY, false],
	["drift", 4, Kind.EVENT, -1, true],
	["gardener", 5, Kind.PERSON, RoomTable.ARBOR, false],
	["mural", 5, Kind.ROOM, RoomTable.GALLERY, false],
	["breath", 5, Kind.EVENT, -1, true],
	["runner", 2, Kind.TOOL, RoomTable.HOIST, false],
	["fork", 2, Kind.TOOL, RoomTable.BELFRY, false],
]
## Told before anything else, in their layer and in every one below it, until he has them: a tool
## lies there that changes how he digs. The runner waits for a cable that is worth it, and the
## hammer until a bag went up on it.
const FIRST: PackedInt32Array = [Tale.RUNNER, Tale.FORK]
## Tiles under the winch the cable has to reach for it.
const RUNNER_REACH: int = 27
const FORK_BAGS: int = 1
## Trips he looks for a tool. Then the keeper has found it himself.
const PATIENCE: int = 2
## What a trip brings besides its own tale, by layer: nobody goes down there often, so there is
## more on the way.
const MORE: PackedInt32Array = [0, 1, 1, 2, 2]
## Rows a room of a layer may lie in.
const ROWS: Array[Vector2i] = [
	Vector2i(7, 26),
	Vector2i(32, MineRows.SEAL_ROW - 3),
	Vector2i(MineRows.KILN_ROW + 4, MineRows.GATE_ROW - 3),
	Vector2i(MineRows.VAULT_ROW + 4, MineRows.LOCK_ROW - 3),
	Vector2i(MineRows.LIVING_ROW + 4, MineRows.HEART_ROW - 5),
]
## Counter of a mine that an opening has shown what it had.
const MET: String = "first_"


static func is_valid(tale: int) -> bool:
	return tale >= 0 and tale < COUNT


static func id_of(tale: int) -> String:
	return str(DATA[tale][Field.ID]) if is_valid(tale) else ""


## The tale with this name, NONE for one nobody tells any more.
static func find(id: String) -> int:
	for tale: int in COUNT:
		if id_of(tale) == id:
			return tale
	return NONE


static func layer_of(tale: int) -> int:
	var layer: int = DATA[tale][Field.LAYER]
	return layer


static func kind_of(tale: int) -> int:
	var kind: int = DATA[tale][Field.KIND]
	return kind


static func room_of(tale: int) -> int:
	var room: int = DATA[tale][Field.ROOM]
	return room


static func comes_again(tale: int) -> bool:
	return DATA[tale][Field.AGAIN] == true


static func met_key(tale: int) -> String:
	return MET + id_of(tale)


## The tale a room or a thing in a room belongs to, NONE for the others.
static func of_room(room: int) -> int:
	if room < RoomTable.SMITHY:
		return NONE
	for tale: int in COUNT:
		if room_of(tale) == room:
			return tale
	return NONE


static func of_item(item: int) -> int:
	if item < RoomTable.Item.SMITH:
		return NONE
	for tale: int in COUNT:
		if room_of(tale) >= 0 and RoomTable.ITEMS[room_of(tale)].x == item:
			return tale
	return NONE


## Somebody who lives down there, or a room: something that lies in one place.
static func is_place(tale: int) -> bool:
	return is_valid(tale) and [Kind.PERSON, Kind.ROOM, Kind.TOOL].has(kind_of(tale))


static func is_hunter(tale: int) -> bool:
	return is_valid(tale) and kind_of(tale) == Kind.HUNTER


## The hunter of a layer, 1 to 5.
static func hunter_of(layer: int) -> int:
	return [Tale.MOLE, Tale.EEL, Tale.SALAMANDER, Tale.CRAB, Tale.WARDEN][clampi(layer, 1, 5) - 1]


## What he says when it is still down there and nobody has been to see it.
static func again_key(tale: int) -> String:
	if not is_place(tale):
		return before_key(tale)
	return "KEEPER_AGAIN_PERSON" if kind_of(tale) == Kind.PERSON else "KEEPER_AGAIN_ROOM"


## In the mine without a bottom he knows no names any more.
static func deeper_key(tale: int) -> String:
	if not is_place(tale):
		return before_key(tale)
	return "KEEPER_DEEPER_PERSON" if kind_of(tale) == Kind.PERSON else "KEEPER_DEEPER_ROOM"


## What the keeper says before the trip, and when the miner is back from it.
static func before_key(tale: int) -> String:
	return "KEEPER_%s" % id_of(tale).to_upper()


static func gift_key(tale: int) -> String:
	return "KEEPER_%s_GIFT" % id_of(tale).to_upper()


static func after_key(tale: int) -> String:
	return "KEEPER_%s_AFTER" % id_of(tale).to_upper()


static func tip_key(tale: int) -> String:
	return "TIP_%s" % id_of(tale).to_upper()
