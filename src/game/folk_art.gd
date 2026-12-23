class_name FolkArt
extends RefCounted
## The people and animals of the yard, painted once in code. People are put together from a
## look (who it is) and a pose (what they do), with big heads like the miner's, so they belong
## to him. Animals are small stamps. All of them look to the right.

## STOKER and HERMIT live below and never come up into the yard.
enum Who { KEEPER, SMITH, PORTER, SCHOLAR, GIRL, BOY, STOKER, HERMIT }
enum Pose { STAND, WALK, WAVE, WORK, SIT, READ, NAP }
enum Pet { DOG_WALK, DOG_SIT, DOG_NAP, HEN, HEN_PECK, CAT, CAT_NAP, CROW, CROW_FLY }

const SIZE: Vector2i = Vector2i(26, 34)
## The row the boots stand on, and the column of the middle.
const FEET: int = 32
const MIDDLE: int = 11
const FRAMES: Dictionary[Pose, int] = {
	Pose.STAND: 2, Pose.WALK: 4, Pose.WAVE: 2, Pose.WORK: 3, Pose.SIT: 2, Pose.READ: 2, Pose.NAP: 2
}
const SKIN: PackedColorArray = [Color("b8704e"), Color("e8a878"), Color("ffd0a4")]
const LOOKS: Dictionary[Who, Dictionary] = {
	Who.KEEPER:
	{
		"coat": Color("5a4a78"),
		"front": Color("8a5a3a"),
		"legs": Color("3b3344"),
		"hair": Color("e6e2da"),
		"hat": Color("6b4a34"),
		"beard": true
	},
	Who.SMITH:
	{
		"coat": Color("8f3b34"),
		"front": Color("4a3428"),
		"legs": Color("33303e"),
		"hair": Color("9a4a22"),
		"beard": true
	},
	Who.PORTER:
	{
		"coat": Color("d9b36a"),
		"front": Color("3f6fa8"),
		"legs": Color("2f5484"),
		"hair": Color("4a3222"),
		"hat": Color("d8b25c")
	},
	Who.SCHOLAR:
	{
		"coat": Color("2f7a70"),
		"front": Color("f0e2c0"),
		"legs": Color("3a2c48"),
		"hair": Color("7a4a8a"),
		"glasses": true,
		"skirt": true
	},
	Who.GIRL:
	{
		"coat": Color("e0705e"),
		"front": Color("f4d58a"),
		"legs": Color("e0705e"),
		"hair": Color("f0b64a"),
		"skirt": true,
		"small": true
	},
	Who.BOY:
	{
		"coat": Color("56a06a"),
		"front": Color("7a5236"),
		"legs": Color("5a4030"),
		"hair": Color("6a3a20"),
		"small": true
	},
	Who.STOKER:
	{
		"coat": Color("6e7486"),
		"front": Color("c8562e"),
		"legs": Color("2a2632"),
		"hair": Color("2c2430"),
		"hat": Color("8a3a2c")
	},
	Who.HERMIT:
	{
		"coat": Color("7a6a9a"),
		"front": Color("c9c2b0"),
		"legs": Color("4c4658"),
		"hair": Color("f2efe6"),
		"beard": true,
		"glasses": true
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
	for who: Who in LOOKS:
		for pose: Pose in FRAMES:
			for step: int in FRAMES[pose]:
				_people[_key(who, pose, step)] = _person(who, pose, step)
	for pet: Pet in _rows:
		for step: int in 2:
			_pets[pet * 8 + step] = _pet(pet, step)


static func person(who: Who, pose: Pose, step: int) -> ImageTexture:
	return _people[_key(who, pose, posmod(step, FRAMES[pose]))]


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


static func _person(who: Who, pose: Pose, step: int) -> ImageTexture:
	var look: Dictionary = LOOKS[who]
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y)
	var small: bool = look.has("small")
	var legs: int = 4 if small else 7
	var body: int = 6 if small else 9
	var sits: bool = pose == Pose.SIT or pose == Pose.NAP
	var dip: int = step % 2 if pose == Pose.STAND or pose == Pose.WALK or sits else 0
	var hip: int = FEET - legs
	if sits:
		hip = FEET - 8
	var coat: Color = look["coat"]
	var front: Color = look["front"]
	var trousers: Color = look["legs"]
	_legs(canvas, hip, pose, step, trousers, look.has("skirt"))
	var top: int = hip - body + (1 if dip == 1 and pose != Pose.WALK else 0)
	if pose == Pose.WALK:
		top -= dip
	if pose == Pose.WORK and step == 2:
		top += 1
	# The arm behind the body first.
	_arm(canvas, top, false, pose, step, coat.darkened(0.3))
	canvas.rect(MIDDLE - 4, top, 9, hip - top, coat)
	canvas.rect(MIDDLE - 4, top, 2, hip - top, coat.lightened(0.18))
	canvas.rect(MIDDLE + 3, top, 2, hip - top, coat.darkened(0.22))
	canvas.rect(MIDDLE - 1, top + 2, 5, hip - top - 2, front)
	canvas.rect(MIDDLE - 1, top + 2, 1, hip - top - 2, front.lightened(0.2))
	if look.has("skirt"):
		canvas.rect(MIDDLE - 5, hip - 2, 11, 4 if small else 6, coat.darkened(0.1))
		canvas.rect(MIDDLE - 5, hip - 2, 2, 4 if small else 6, coat.lightened(0.15))
	else:
		canvas.rect(MIDDLE - 4, hip - 1, 9, 1, trousers.darkened(0.3))
	_head(canvas, look, top, pose, step)
	_arm(canvas, top, true, pose, step, coat)
	canvas.outline()
	return canvas.texture()


static func _legs(
	canvas: PixelCanvas, hip: int, pose: Pose, step: int, tone: Color, skirt: bool
) -> void:
	var boot: Color = Color("33222a")
	if pose == Pose.SIT or pose == Pose.NAP:
		# Thighs forward over the bench, shins down.
		canvas.rect(MIDDLE - 3, hip - 1, 11, 3, tone)
		canvas.rect(MIDDLE + 5, hip + 2, 3, 4, tone.darkened(0.15))
		canvas.rect(MIDDLE + 5, FEET - 2, 5, 2, boot)
		return
	var long: int = FEET - hip
	var spread: Vector2i = Vector2i(-3, 1)
	var lift: Vector2i = Vector2i.ZERO
	if pose == Pose.WALK:
		spread = [Vector2i(-5, 3), Vector2i(-2, 0), Vector2i(3, -5), Vector2i(0, -2)][step]
		lift = [Vector2i.ZERO, Vector2i(0, 1), Vector2i.ZERO, Vector2i(1, 0)][step]
	elif pose == Pose.WORK:
		spread = Vector2i(-4, 2)
	for leg: int in 2:
		var x: int = MIDDLE + spread[leg]
		var up: int = lift[leg]
		var shade: Color = tone if leg == 0 else tone.darkened(0.2)
		if skirt:
			shade = SKIN[1] if leg == 0 else SKIN[0]
		canvas.rect(x + (0 if spread[leg] < -3 else 0), hip, 3, long - 2 - up, shade)
		canvas.rect(x, FEET - 2 - up, 4, 2, boot)


static func _head(canvas: PixelCanvas, look: Dictionary, top: int, pose: Pose, step: int) -> void:
	var hair: Color = look["hair"]
	var small: bool = look.has("small")
	var high: int = 8 if small else 9
	var x: int = MIDDLE - 5
	var y: int = top - high
	if pose == Pose.NAP:
		y += 2
		x += 1
	canvas.rect(x + 1, y, 9, high, SKIN[1])
	canvas.rect(x + 4, y + 2, 6, 3, SKIN[2])
	canvas.rect(x + 1, y + high - 1, 9, 1, SKIN[0])
	canvas.rect(x + 10, y + 5, 1, 2, SKIN[1])
	# Hair at the back and on top.
	canvas.rect(x, y, 4, high - 2, hair)
	canvas.rect(x, y, 1, high - 2, hair.lightened(0.2))
	canvas.rect(x + 1, y - 1, 8, 3, hair)
	canvas.rect(x + 2, y - 1, 5, 1, hair.lightened(0.25))
	if look.has("skirt"):
		canvas.rect(x - 2, y + 3, 3, 5 if small else 3, hair)
		canvas.rect(x - 2, y + 3, 1, 3, hair.lightened(0.2))
	var asleep: bool = pose == Pose.NAP
	for eye: int in [x + 5, x + 8]:
		if asleep or (pose == Pose.READ and step == 1):
			canvas.rect(eye, y + 5, 2, 1, SKIN[0])
		else:
			canvas.rect(eye, y + 4, 1, 2, Color("1c1420"))
			canvas.dot(eye - 1, y + 4, Color.WHITE)
	if look.has("glasses"):
		canvas.rect(x + 4, y + 3, 3, 1, Color("ffd980"))
		canvas.rect(x + 8, y + 3, 3, 1, Color("ffd980"))
		canvas.rect(x + 4, y + 6, 3, 1, Color("c08a34"))
		canvas.rect(x + 8, y + 6, 3, 1, Color("c08a34"))
	if look.has("beard"):
		canvas.rect(x + 3, y + 7, 8, 4, hair)
		canvas.rect(x + 4, y + 11, 5, 1, hair.darkened(0.15))
		canvas.rect(x + 3, y + 7, 3, 1, hair.lightened(0.2))
		canvas.rect(x + 7, y + 7, 2, 1, SKIN[0])
	elif pose == Pose.WAVE:
		canvas.rect(x + 6, y + 7, 3, 1, Color("8a2a34"))
	if look.has("hat"):
		var hat: Color = look["hat"]
		canvas.rect(x + 1, y - 3, 8, 3, hat)
		canvas.rect(x + 2, y - 3, 5, 1, hat.lightened(0.3))
		canvas.rect(x - 1, y, 13, 1, hat.darkened(0.2))
	if look.has("beard") and look.has("hat"):
		# The pipe of the old keeper.
		canvas.rect(x + 10, y + 7, 3, 1, Color("3a2018"))
		canvas.rect(x + 13, y + 5, 2, 3, Color("6b3a22"))


static func _arm(
	canvas: PixelCanvas, top: int, near: bool, pose: Pose, step: int, tone: Color
) -> void:
	var from: Vector2i = Vector2i(MIDDLE - 3 if near else MIDDLE + 3, top + 1)
	var hand: Vector2i = from + Vector2i(0, 7)
	match pose:
		Pose.WALK:
			var swing: int = [3, 0, -3, 0][step]
			hand = from + Vector2i(swing if near else -swing, 6)
		Pose.WAVE:
			if not near:
				hand = from + Vector2i(3 + step * 2, -9)
		Pose.WORK:
			# The hammer goes up over the shoulder and comes down on the anvil.
			hand = from + [Vector2i(1, -7), Vector2i(6, -3), Vector2i(8, 5)][step]
			if near:
				hand.x += 5
		Pose.SIT, Pose.NAP:
			hand = from + Vector2i(6 if near else 4, 5)
		Pose.READ:
			hand = from + Vector2i(8 if near else 4, 4)
	var steps: int = maxi(maxi(absi(hand.x - from.x), absi(hand.y - from.y)), 1)
	for at: int in steps + 1:
		var spot: Vector2i = Vector2i(
			Vector2(from).lerp(Vector2(hand), float(at) / float(steps)).round()
		)
		canvas.rect(spot.x, spot.y, 3, 2, tone.lightened(0.1) if near else tone)
	canvas.rect(hand.x, hand.y, 3, 3, SKIN[1])
	canvas.rect(hand.x, hand.y, 2, 1, SKIN[2])
	if near and pose == Pose.WORK:
		_hammer(canvas, hand, step)
	elif near and pose == Pose.READ:
		canvas.rect(hand.x - 1, hand.y - 3, 7, 6, Color("8a3434"))
		canvas.rect(hand.x, hand.y - 3, 5, 5, Color("f3e3c0"))
		canvas.rect(hand.x + 1, hand.y - 1, 3, 1, Color("a89272"))


static func _hammer(canvas: PixelCanvas, hand: Vector2i, step: int) -> void:
	var way: Vector2i = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 0)][step]
	for at: int in 6:
		canvas.rect(hand.x + 1 + way.x * at, hand.y + 1 + way.y * at, 1, 1, Color("a8754a"))
	var head: Vector2i = hand + Vector2i.ONE + way * 6
	canvas.rect(head.x - 2, head.y - 2, 4, 5, Color("66707e"))
	canvas.rect(head.x - 2, head.y - 2, 4, 1, Color("a9b4bf"))
