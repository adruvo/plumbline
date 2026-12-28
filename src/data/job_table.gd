class_name JobTable
extends RefCounted
## The jobs on the slips at the winch, see docs/board.md: each of them asks the miner to go down in
## another way. One row of DATA is a kind of job, JobRules has the one rule it brings.

enum Kind { PLUMB, BELL, KNOCK, TRAP, WHEEL, DARK, STAR, DIGGER, BIT, LAMPS, LUMP }
enum Field { ID, WHO, FROM, TO, ROOM, NEED, PAY }
## Who asks, see FolkArt.
enum Who { KEEPER, SMITH, SCHOLAR, STOKER, HERMIT, CLOCKMAKER }

const COUNT: int = 11
const NONE: int = -1
const SLIPS: int = 2
## Name in saves and texts, who asks, first and last layer it is dealt in, the room it needs (-1 for
## none), how much of it he has to do, and its pay as a share of PAY.
const DATA: Array[Array] = [
	["plumb", Who.KEEPER, 1, 5, -1, 1, 1.1],
	["bell", Who.KEEPER, 1, 5, RoomTable.HEAVY, 1, 1.05],
	["knock", Who.KEEPER, 1, 5, RoomTable.TRAPPED, 1, 1.0],
	["trap", Who.HERMIT, 1, 5, RoomTable.TRAP, 1, 1.6],
	["wheel", Who.STOKER, 1, 4, RoomTable.WHEEL, 1, 1.6],
	["dark", Who.CLOCKMAKER, 2, 5, -1, 1, 0.2],
	["star", Who.SCHOLAR, 1, 5, RoomTable.CRATER, 1, 1.3],
	["digger", Who.SMITH, 2, 5, RoomTable.SHED, 14, 1.2],
	["bit", Who.SMITH, 1, 5, RoomTable.SMITHY, 6, 1.5],
	["lamps", Who.SCHOLAR, 1, 5, RoomTable.STUDY, 2, 1.4],
	["lump", Who.SMITH, 2, 5, -1, 1, 1.6],
]
## Kinds that are kept for later: how many hearts hang in the Great Winch before they are dealt. The
## first hour has enough that is new without them.
const HEARTS: Dictionary[int, int] = {Kind.STAR: 1, Kind.LAMPS: 2, Kind.WHEEL: 3}
## Who is still in his first mines after so many trips of one gets these all the same: he has met
## everything else.
const TRIPS: Dictionary[int, int] = {Kind.STAR: 20, Kind.LAMPS: 28}
## And kinds that wait for a layer: the first minutes bring the tools, these come after them.
const LAYERS: Dictionary[int, int] = {Kind.BIT: 4, Kind.TRAP: 4, Kind.DARK: 5}
## Coins by layer, and what every metre under the winch adds, as a share of them.
const PAY: PackedInt32Array = [40, 160, 620, 1350, 2100]
const PAY_METRE: float = 0.01
## The rock nobody digs by choice, by layer: what the bit of the smith is for.
const HARD: PackedInt32Array = [
	Tiles.STONE, Tiles.HARDROCK, Tiles.OBSIDIAN, Tiles.STEELROCK, Tiles.MARROW
]


static func is_valid(kind: int) -> bool:
	return kind >= 0 and kind < COUNT


static func id_of(kind: int) -> String:
	return str(DATA[kind][Field.ID]) if is_valid(kind) else ""


static func find(id: String) -> int:
	for kind: int in COUNT:
		if id_of(kind) == id:
			return kind
	return NONE


static func who(kind: int) -> int:
	var asks: int = DATA[kind][Field.WHO]
	return asks


static func fits(kind: int, layer: int) -> bool:
	var from: int = DATA[kind][Field.FROM]
	var to: int = DATA[kind][Field.TO]
	return layer >= from and layer <= to


static func room_of(kind: int) -> int:
	var room: int = DATA[kind][Field.ROOM]
	return room


static func need(kind: int) -> int:
	var much: int = DATA[kind][Field.NEED]
	return much


## Coins for a job of this kind in this layer, so many metres under the winch.
static func pay(kind: int, layer: int, metres: int) -> int:
	var share: float = DATA[kind][Field.PAY]
	share *= 1.0 + PAY_METRE * float(metres)
	return roundi(share * float(PAY[clampi(layer, 1, PAY.size()) - 1]) / 5.0) * 5


## The words of a slip, of the panel on the way, and of the keeper when it is over.
static func name_key(kind: int) -> String:
	return "JOB_%s" % id_of(kind).to_upper()


static func goal_key(kind: int) -> String:
	return "JOB_%s_GOAL" % id_of(kind).to_upper()


static func tip_key(kind: int) -> String:
	return "TIP_JOB_%s" % id_of(kind).to_upper()
