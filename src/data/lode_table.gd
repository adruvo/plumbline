class_name LodeTable
extends RefCounted
## The lodes of the layers 2 to 5: places where the ore of the rock around has run together, see
## RigLodes and docs/rigging.md. A lump is one piece too heavy for any miner: only a fixed line
## brings it up. A seam is a gallery with more good ore than a bag holds.

const FIRST_LAYER: int = 2
## Room of the lump by layer, and the cell of the room it lies in.
const LUMP_ROOMS: PackedInt32Array = [
	-1, RoomTable.SUMP, RoomTable.FURNACE_NEST, RoomTable.COIL_PIT, RoomTable.GULLET
]
const LUMP_AT: Array[Vector2i] = [
	Vector2i.ZERO, Vector2i(3, 5), Vector2i(2, 5), Vector2i(2, 5), Vector2i(3, 5)
]
## Pieces of ore a lump swallowed, by layer.
const PIECES: PackedInt32Array = [0, 14, 18, 22, 26]
## Lumps behind the first one: the next lies ready on the trip after, and the line is there.
const MORE: int = 2
## Pieces of the small lump on the old line.
const SMALL: int = 8
## How far around it the ore has run together: columns and rows.
const GATHERS: Vector2i = Vector2i(24, 16)
## Columns on both sides of the way down that it leaves alone.
const LEAVES: int = 4
## Tiles of cable a line needs from the door of a room to the lump, with some to spare.
const WAY_IN: int = 17
## Free columns between the way down and the room, at least and at most.
const GAPS: Vector2i = Vector2i(2, 7)
## Rooms that may be built over while nobody has seen them, and what that costs a place, in tiles.
const GIVES_WAY: PackedInt32Array = [
	RoomTable.CAMP,
	RoomTable.LOST,
	RoomTable.FLOODED,
	RoomTable.WINCH,
	RoomTable.ROCKFALL,
	RoomTable.CRYSTAL,
	RoomTable.FURNACE,
	RoomTable.COILS,
	RoomTable.CAGE,
	RoomTable.DEPOT,
	RoomTable.RIBCAGE,
	RoomTable.VALVES,
	RoomTable.SHAFT,
	RoomTable.PINS,
	RoomTable.REPAIR,
	RoomTable.CHIMNEY,
	RoomTable.BASIN,
	RoomTable.SLALOM,
	RoomTable.LIFT,
	RoomTable.GARDEN,
	RoomTable.THROAT
]
const ROOM_COST: int = 5
## Lodes that wait below one winch at a time, trips without a new one after one was emptied, and
## how many of them one mine has for a winch.
const MOST: int = 2
const REST: int = 2
## Rows below the top of a layer where the first lodes of a new mine lie: both in the shale, where
## the way from the surface is long, the first one below a hall.
const FIRST_DEPTHS: PackedInt32Array = [12, 24]
const PER_WINCH: int = 3
## Trips after which a lode he leaves alone does not count as waiting any more.
const PATIENCE: int = 2
## Share of the speed of the winch at which a lump climbs.
const SPEED: float = 0.3


## The room of a lump in this layer, -1 for none.
static func lump_room(layer: int) -> int:
	return LUMP_ROOMS[clampi(layer, 1, LUMP_ROOMS.size()) - 1]


static func is_lump_room(kind: int) -> bool:
	return kind >= 0 and LUMP_ROOMS.has(kind)


static func is_lode_room(kind: int) -> bool:
	return kind == RoomTable.SEAM or is_lump_room(kind)
