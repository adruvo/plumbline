class_name FolkArt
extends RefCounted
## The people and animals of the yard, painted once in code. People are put together by FolkRig
## from a look (who it is) and a pose (what they do). Animals are small stamps. All of them
## look to the right.

## From STOKER on they live below, until he has met them and they come up to stay.
enum Who { KEEPER, SMITH, PORTER, SCHOLAR, GIRL, BOY, STOKER, HERMIT, CLOCKMAKER, GARDENER }
enum Pose { STAND, WALK, WAVE, WORK, SIT, READ, NAP }
enum Pet { DOG_WALK, DOG_SIT, DOG_NAP, HEN, HEN_PECK, CAT, CAT_NAP, CROW, CROW_FLY }

const SIZE: Vector2i = Vector2i(MinerRig.WIDE, MinerRig.TALL)
## The row the boots stand on, and the column of the middle.
const FEET: int = 50
const MIDDLE: int = 32
const FRAMES: Dictionary[Pose, int] = {
	Pose.STAND: 2, Pose.WALK: 4, Pose.WAVE: 2, Pose.WORK: 3, Pose.SIT: 2, Pose.READ: 2, Pose.NAP: 2
}
## What each of them does: only these pictures are painted ahead.
const POSES: Dictionary[Who, Array] = {
	Who.KEEPER: [Pose.SIT, Pose.NAP, Pose.WAVE],
	Who.SMITH: [Pose.WORK, Pose.STAND, Pose.WAVE],
	Who.PORTER: [Pose.WALK, Pose.STAND, Pose.SIT, Pose.WAVE],
	Who.SCHOLAR: [Pose.WALK, Pose.READ, Pose.WAVE],
	Who.GIRL: [Pose.WALK, Pose.STAND, Pose.WAVE],
	Who.BOY: [Pose.WALK, Pose.STAND, Pose.WAVE],
	Who.STOKER: [Pose.WORK, Pose.STAND, Pose.WAVE],
	Who.HERMIT: [Pose.SIT, Pose.WAVE],
	Who.CLOCKMAKER: [Pose.STAND, Pose.WAVE],
	Who.GARDENER: [Pose.WALK, Pose.STAND, Pose.WAVE]
}
## beard: how many rows it hangs under the chin. wide: half of the shoulders.
const LOOKS: Dictionary[Who, Dictionary] = {
	Who.KEEPER:
	{
		"coat": Color("7a5aa8"),
		"front": Color("d9a24e"),
		"legs": Color("5a5070"),
		"hair": Color("f4f0e6"),
		"hat": Color("6a4a8e"),
		"beard": 5,
		"wide": 6,
		"long": true
	},
	Who.SMITH:
	{
		"coat": Color("c04a38"),
		"front": Color("8a5a34"),
		"legs": Color("4c5a70"),
		"hair": Color("e8702a"),
		"beard": 6,
		"wide": 7
	},
	Who.PORTER:
	{
		"coat": Color("f0c04e"),
		"front": Color("3f7fc8"),
		"legs": Color("3a70b0"),
		"hair": Color("6a4226"),
		"hat": Color("f0cc6a"),
		"wide": 5
	},
	Who.SCHOLAR:
	{
		"coat": Color("2fa090"),
		"front": Color("f6e8c6"),
		"legs": Color("3a2c48"),
		"hair": Color("a05ab8"),
		"glasses": true,
		"skirt": true,
		"wide": 4
	},
	Who.GIRL:
	{
		"coat": Color("f07a5e"),
		"front": Color("ffe49a"),
		"legs": Color("e0705e"),
		"hair": Color("ffca52"),
		"skirt": true,
		"small": true,
		"wide": 4
	},
	Who.BOY:
	{
		"coat": Color("62c07a"),
		"front": Color("a06a40"),
		"legs": Color("8a6244"),
		"hair": Color("8a4a26"),
		"small": true,
		"wide": 4
	},
	Who.STOKER:
	{
		"coat": Color("9aa4b8"),
		"front": Color("e0703a"),
		"legs": Color("56506a"),
		"hair": Color("4a3a48"),
		"wide": 6
	},
	Who.HERMIT:
	{
		"coat": Color("9a80c8"),
		"front": Color("b8a4dc"),
		"legs": Color("6a6080"),
		"hair": Color("fffaf0"),
		"beard": 11,
		"glasses": true,
		"wide": 6,
		"long": true
	},
	Who.CLOCKMAKER:
	{
		"coat": Color("d0507a"),
		"front": Color("ffe0b0"),
		"legs": Color("5a3048"),
		"hair": Color("dfe4ee"),
		"skirt": true,
		"wide": 5
	},
	Who.GARDENER:
	{
		"coat": Color("6ab060"),
		"front": Color("d8b070"),
		"legs": Color("6a5a44"),
		"hair": Color("3f7a4c"),
		"beard": 4,
		"small": true,
		"wide": 6
	}
}
const FUR: Dictionary[String, Color] = {
	"b": Color("b5753c"),
	"d": Color("6e4022"),
	"l": Color("f0d4a4"),
	"k": Color("1d1518"),
	"r": Color("d9463c"),
	"y": Color("ffb53c"),
	"w": Color("f4efe6"),
	"g": Color("c6bccb"),
	"o": Color("4c4656"),
	"p": Color("77708a"),
	"e": Color("ffe38a"),
}

static var _dog_walk: Array[PackedStringArray] = [
	PackedStringArray(
		[
			"............dd....",
			"...........dbbb...",
			"b..........dbbkb..",
			"bb.........dbbbbbk",
			".bb........dbblll.",
			"..bbbbbbbbbrrbl...",
			"..bbbbbbbbbbrr....",
			"..bbbbbbbbbbbl....",
			"..blllbbbblllb....",
			"..bb.bd..bb.bd....",
			"..b...d..b...d....",
			"..l...l..l...l...."
		]
	),
	PackedStringArray(
		[
			"............dd....",
			"...........dbbb...",
			"...........dbbkb..",
			"bbb........dbbbbbk",
			"..bb.......dbblll.",
			"..bbbbbbbbbrrbl...",
			"..bbbbbbbbbbrr....",
			"..bbbbbbbbbbbl....",
			"..blllbbbblllb....",
			"...bbd....bbd.....",
			"...dbb....dbb.....",
			"...l.l....l.l....."
		]
	)
]
static var _dog_sit: Array[PackedStringArray] = [
	PackedStringArray(
		[
			".......dd.....",
			"......dbbb....",
			"......dbbkb...",
			"......dbbbbbk.",
			"......dbblll..",
			"......rrrb....",
			".....bbbll....",
			"....bbbbll....",
			"...bbbbbbl....",
			"...bbbbb.bb...",
			"b.bbbbbb.bb...",
			"bbbbbbbb.ll..."
		]
	),
	PackedStringArray(
		[
			".......dd.....",
			"......dbbb....",
			"......dbbkb...",
			"......dbbbbbk.",
			"......dbblll..",
			"......rrrbr...",
			".....bbbll....",
			"b...bbbbll....",
			"bb.bbbbbbl....",
			".bbbbbbb.bb...",
			"..bbbbbb.bb...",
			"..bbbbbb.ll..."
		]
	)
]
static var _dog_nap: Array[PackedStringArray] = [
	PackedStringArray(
		[
			"...........dd.....",
			"...bbbbbb.dbbb....",
			"..bbbbbbbbdbbkb...",
			".bbbbbbbbrrbbbbk..",
			"bbllbbbbllbblll..."
		]
	),
	PackedStringArray(
		[
			"...bbbbbb..dd.....",
			"..bbbbbbbbdbbb....",
			"..bbbbbbbbdbbkb...",
			".bbbbbbbbrrbbbbk..",
			"bbllbbbbllbblll..."
		]
	)
]
static var _hen: Array[PackedStringArray] = [
	PackedStringArray(
		[
			"......r..",
			".....ww..",
			"g....wky.",
			"gw..www..",
			".wwwwww..",
			".gwwwww..",
			"..gggw...",
			"...y.y..."
		]
	),
	PackedStringArray(
		[
			"......r..",
			".....ww..",
			"g....wky.",
			"gw..www..",
			".wwwwww..",
			".gwwwww..",
			"..gggw...",
			"....y...."
		]
	)
]
static var _hen_peck: Array[PackedStringArray] = [
	PackedStringArray(
		["g........", "gw.......", ".wwwww...", ".wwwwww..", ".gwwwwwr.", "..ggg.wky", "...y.y..y"]
	),
	PackedStringArray(
		["g........", "gw....r..", ".wwwwwww.", ".wwwwwky.", ".gwwww...", "..ggg....", "...y.y..."]
	)
]
static var _cat: Array[PackedStringArray] = [
	PackedStringArray(
		[
			"o..o......",
			"oooo......",
			"oeoe......",
			"oopo......",
			".ooo...oo.",
			"ooooo...o.",
			"oooooo..o.",
			"opoooo.oo.",
			"op.ooooo.."
		]
	),
	PackedStringArray(
		[
			"o..o......",
			"oooo......",
			"oeoe......",
			"oopo....o.",
			".ooo...oo.",
			"ooooo..o..",
			"oooooo.o..",
			"opoooo.oo.",
			"op.ooooo.."
		]
	)
]
static var _cat_nap: Array[PackedStringArray] = [
	PackedStringArray(["...oooo....", "o.oooooo...", "ooooooooo..", "oopooooooo.", "oooo.pppoo."]),
	PackedStringArray(["...ooooo...", "o.oooooooo.", "ooooooooo..", "oopooooooo.", "oooo.pppoo."])
]
static var _crow: Array[PackedStringArray] = [
	PackedStringArray(["...oo..", "...oky.", "o.ooo..", ".oooo..", "..oo...", "...y..."]),
	PackedStringArray(["..oo...", "..oky..", "o.ooo..", ".oooo..", "..oo...", "...y..."])
]
static var _crow_fly: Array[PackedStringArray] = [
	PackedStringArray(["..o......", "..oo..oo.", "oooooooky", "..ooo....", "........."]),
	PackedStringArray([".........", "......oo.", "oooooooky", "..ooo....", "..oo....."])
]
static var _rows: Dictionary[Pet, Array] = {
	Pet.DOG_WALK: _dog_walk,
	Pet.DOG_SIT: _dog_sit,
	Pet.DOG_NAP: _dog_nap,
	Pet.HEN: _hen,
	Pet.HEN_PECK: _hen_peck,
	Pet.CAT: _cat,
	Pet.CAT_NAP: _cat_nap,
	Pet.CROW: _crow,
	Pet.CROW_FLY: _crow_fly
}
static var _people: Dictionary[int, ImageTexture] = {}
static var _pets: Dictionary[int, ImageTexture] = {}


## Paints everybody ahead. Called by the painter of YardArt, on its thread.
static func paint_all() -> void:
	MinerRig.prepare()
	for who: Who in POSES:
		for pose: Pose in POSES[who]:
			for step: int in FRAMES[pose]:
				_people[_key(who, pose, step)] = FolkRig.paint(who, pose, step)
	for pet: Pet in _rows:
		for step: int in 2:
			_pets[pet * 8 + step] = _pet(pet, step)


static func person(who: Who, pose: Pose, step: int) -> ImageTexture:
	var frame: int = posmod(step, FRAMES[pose])
	var key: int = _key(who, pose, frame)
	if not _people.has(key):
		_people[key] = FolkRig.paint(who, pose, frame)
	return _people[key]


static func pet(which: Pet, step: int) -> ImageTexture:
	return _pets[which * 8 + posmod(step, 2)]


static func _key(who: Who, pose: Pose, step: int) -> int:
	return who * 100 + pose * 10 + step


static func _pet(which: Pet, step: int) -> ImageTexture:
	var rows: PackedStringArray = _rows[which][step]
	var canvas: PixelCanvas = PixelCanvas.new(rows[0].length() + 2, rows.size() + 2)
	YardArt.stamp(canvas, rows, FUR, Vector2i.ONE)
	canvas.outline()
	return canvas.texture()
