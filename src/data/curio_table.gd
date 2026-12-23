class_name CurioTable
extends RefCounted
## Small old things that stick in the ground of the upper layers: worth a few coins, and one
## more for the shelf at home. Each lies only in its own bed, so new ground means new finds.

const COUNT: int = 16
const IDS: PackedStringArray = [
	"horseshoe",
	"marble",
	"pipe",
	"jug",
	"bottle",
	"shell",
	"ammonite",
	"tooth",
	"fern",
	"tag",
	"amber",
	"key",
	"trilobite",
	"lodestone",
	"ring",
	"tear"
]
const BED: PackedInt32Array = [
	BedTable.Bed.HUMUS,
	BedTable.Bed.HUMUS,
	BedTable.Bed.CLAY,
	BedTable.Bed.CLAY,
	BedTable.Bed.SAND,
	BedTable.Bed.SAND,
	BedTable.Bed.CHALK,
	BedTable.Bed.CHALK,
	BedTable.Bed.COAL,
	BedTable.Bed.COAL,
	BedTable.Bed.MOSS,
	BedTable.Bed.MOSS,
	BedTable.Bed.SLATE,
	BedTable.Bed.IRON,
	BedTable.Bed.VERDIGRIS,
	BedTable.Bed.AMETHYST
]
## Paid for one at the winch.
const VALUE: PackedInt32Array = [8, 6, 10, 12, 14, 10, 12, 18, 10, 14, 24, 16, 24, 28, 36, 44]
## Counter of a descent for every one of them that came up, see MineSim.tally.
const TALLY: String = "curio_"


static func is_valid(curio: int) -> bool:
	return curio >= 0 and curio < COUNT


static func name_key(curio: int) -> String:
	return "CURIO_%s" % IDS[curio].to_upper()


static func text_key(curio: int) -> String:
	return "CURIO_%s_TEXT" % IDS[curio].to_upper()


## What lies at a place of a bed: always the same for the same mine. -1 for a bed without any.
static func at(world_seed: int, bed: int, cell: Vector2i) -> int:
	var choice: PackedInt32Array = PackedInt32Array()
	for curio: int in COUNT:
		if BED[curio] == bed:
			choice.append(curio)
	if choice.is_empty():
		return -1
	var roll: int = absi((world_seed * 31) ^ (cell.x * 73856093) ^ (cell.y * 19349663))
	return choice[(roll / 7) % choice.size()]


## The profile keeps one of every kind that came up in this mine.
static func note(profile: Profile, tally: Dictionary[String, int]) -> void:
	for curio: int in COUNT:
		if tally.has(TALLY + IDS[curio]) and not profile.curios.has(curio):
			profile.curios.append(curio)


## Saved by name, so the table may grow.
static func ids_of(curios: PackedInt32Array) -> Array[String]:
	var ids: Array[String] = []
	for curio: int in curios:
		ids.append(IDS[curio])
	return ids


static func numbers_of(source: Variant) -> PackedInt32Array:
	var curios: PackedInt32Array = PackedInt32Array()
	if source is Array:
		var ids: Array = source
		for id: Variant in ids:
			var curio: int = IDS.find(str(id))
			if curio >= 0 and not curios.has(curio):
				curios.append(curio)
	return curios
