class_name MinerRig
extends RefCounted
## Paints one frame of the miner on the 28 px grid of the tiles: limbs, boots and the drill are
## set by joints, the head is a hand made picture with a face laid over it. Everything looks to
## the right. MinerFrames says where the joints are in a pose, MinerPainter keeps the frames.
##
## A place is a pixel counted from the middle of his tile, so the ground is under row 13.

enum Face { CALM, SHUT, STRAIN, WORRY, FEAR, JOY, PAIN, OUT }

const WIDE: int = 64
const TALL: int = 64
## Where the middle of his tile lies in the picture.
const MIDDLE: Vector2i = Vector2i(32, 36)

## Dark, body, light and the line that parts a limb from what lies behind it.
const SUIT: Array[Color] = [Color("1b7a70"), Color("2fb09c"), Color("7ce6cc"), Color("0d3437")]
const SUIT_FAR: Array[Color] = [Color("125450"), Color("1e7a70"), Color("289688"), Color("0a282b")]
const LEATHER: Array[Color] = [Color("7d4a28"), Color("c07c3e"), Color("eab36c"), Color("3a2014")]
const LEATHER_FAR: Array[Color] = [
	Color("53301c"), Color("80502a"), Color("a56c3a"), Color("2c1810")
]
const BOOT: Array[Color] = [Color("2e1f1c"), Color("594036"), Color("8a6751"), Color("1a100f")]
const SCARF: Array[Color] = [Color("8e1f2c"), Color("dc3b3c"), Color("ff7d63"), Color("4a0f1c")]
const STEEL: Array[Color] = [Color("56616e"), Color("9eacb9"), Color("eaf2f6"), Color("20262e")]
const BRASS: Array[Color] = [Color("8d5a1c"), Color("d9982f"), Color("ffdf82"), Color("3c230c")]
const SKIN: Array[Color] = [Color("b9764e"), Color("f0b98a"), Color("ffdab0"), Color("5a2f22")]
const HARNESS: Color = Color("f58b36")
const HARNESS_DARK: Color = Color("a9501e")
const BELT: Color = Color("152428")
const INK: Color = Color("190f16")
const WHITE: Color = Color("fffaf0")
const OUTLINE: Color = Color("0b070d")
const RIM: Color = Color("ffe9bd")
const SWEAT: Color = Color("9be4ff")

const LAMP_LIT: Array[Color] = [Color("ffc85a"), Color("fff0b0"), Color("ffffff")]
const LAMP_OUT: Array[Color] = [Color("3b3a40"), Color("55555c"), Color("77777e")]

## The helmet and the head under it, without eyes and mouth. First pixel at HEAD_AT.
const HEAD_AT: Vector2i = Vector2i(-8, -14)
const HEAD: Array[String] = [
	"....yYYYYYy......",
	"..yYYLLLYYYyMM...",
	".yYYLWWLYYYYyabb.",
	".YYLWLYYYYYYybccb",
	"yYYLLYYYYYYYyabb.",
	"yYYYYYYYYYYyyMM..",
	"nBBBBBBBBBBBBBBn.",
	".nnnnnnnnnnnnnn..",
	".HHHHhSSSSSSs....",
	".HHHhSSSSSSSs....",
	".hHHhSSSSSSSSs...",
	"..hhsSSSSSSSs....",
	"...hsSSSSSSs.....",
]
## The same head from behind, for climbing.
const HEAD_BACK: Array[String] = [
	".....yYYYYYy.....",
	"...yYYLLLYYYy....",
	"..yYYLWWLYYYYy...",
	"..YYLWLYYYYYYy...",
	"..YYLLYYYYYYYy...",
	"..yYYYYYYYYYyy...",
	".nBBBBBBBBBBBBn..",
	"..nnnnnnnnnnnn...",
	"...HHHHHHHHHh....",
	"...HHHhHHHhHh....",
	"...hHHHhHHHhh....",
	"....hsSSSSsh.....",
	".....ssssss......",
]

static var _palette: Dictionary[String, int] = {}
static var _heads: Array[PackedInt32Array] = []
## What stands for the glass of the lamp in the pictures, from its rim to its middle.
static var _glass: PackedInt64Array = PackedInt64Array()

var _cells: PackedInt32Array = PackedInt32Array()
var _low: Vector2i = Vector2i(WIDE, TALL)
var _high: Vector2i = Vector2i.ZERO


## Reads the pictures once. Has to run before the first rig works on another thread.
static func prepare() -> void:
	if not _heads.is_empty():
		return
	for pair: Array in [
		["y", Color("b3701c")],
		["Y", Color("f0a92c")],
		["L", Color("ffd35e")],
		["W", Color("fff4c2")],
		["B", Color("dd8f24")],
		["n", Color("6e3f14")],
		["M", Color("7c8894")],
		["H", Color("7a3a22")],
		["h", Color("4c2218")],
		["S", SKIN[1]],
		["s", SKIN[0]],
		["a", Color("010101")],
		["b", Color("020202")],
		["c", Color("030303")]
	]:
		var letter: String = pair[0]
		var tone: Color = pair[1]
		_palette[letter] = tone.to_abgr32()
	_glass = [_palette["a"], _palette["b"], _palette["c"]]
	_heads = [_read(HEAD), _read(HEAD_BACK)]


static func _read(rows: Array[String]) -> PackedInt32Array:
	var cells: PackedInt32Array = PackedInt32Array()
	for row: String in rows:
		for column: int in row.length():
			var tone: int = _palette.get(row[column], 0)
			cells.append(tone)
	return cells


func _init() -> void:
	_cells.resize(WIDE * TALL)


## Lines everything with a dark edge, puts light on what faces up, and hands the frame over.
func finish(rim: bool, edge: Color = OUTLINE) -> Image:
	var line: int = edge.to_abgr32()
	var low: Vector2i = (_low - Vector2i.ONE).max(Vector2i.ONE)
	var high: Vector2i = (_high + Vector2i.ONE).min(Vector2i(WIDE - 2, TALL - 2))
	var out: PackedInt32Array = _cells.duplicate()
	for y: int in range(low.y, high.y + 1):
		for at: int in range(y * WIDE + low.x, y * WIDE + high.x + 1):
			if _cells[at] != 0:
				if rim and _cells[at - WIDE] == 0:
					var tone: Color = Color.hex(_swap(_cells[at] & 0xffffffff))
					out[at] = tone.lerp(RIM, 0.42).to_abgr32()
			elif (
				_cells[at - 1] != 0
				or _cells[at + 1] != 0
				or _cells[at - WIDE] != 0
				or _cells[at + WIDE] != 0
			):
				out[at] = line
	return Image.create_from_data(WIDE, TALL, false, Image.FORMAT_RGBA8, out.to_byte_array())


## The bytes of a color the other way round, for Color.hex.
static func _swap(tone: int) -> int:
	return (
		(tone & 0xff) << 24
		| (tone >> 8 & 0xff) << 16
		| (tone >> 16 & 0xff) << 8
		| (tone >> 24 & 0xff)
	)


func dot(x: int, y: int, tone: Color) -> void:
	_put(x + MIDDLE.x, y + MIDDLE.y, tone.to_abgr32())


func box(x: int, y: int, wide: int, tall: int, tone: Color) -> void:
	var value: int = tone.to_abgr32()
	for row: int in range(y + MIDDLE.y, y + MIDDLE.y + tall):
		for column: int in range(x + MIDDLE.x, x + MIDDLE.x + wide):
			_put(column, row, value)


## A rounded limb between two joints, lit from above, parted by a line from what it covers.
func limb(from: Vector2, to: Vector2, radius: float, ramp: Array[Color], end: float = -1.0) -> void:
	var last: float = radius if end < 0.0 else end
	var tones: PackedInt32Array = _tones(ramp)
	var a: Vector2 = from + Vector2(MIDDLE)
	var b: Vector2 = to + Vector2(MIDDLE)
	var way: Vector2 = b - a
	var long: float = maxf(way.length_squared(), 0.001)
	var reach: float = maxf(radius, last) + 1.0
	var low: Vector2i = Vector2i((a.min(b) - Vector2(reach, reach)).floor())
	var high: Vector2i = Vector2i((a.max(b) + Vector2(reach, reach)).ceil())
	low = low.max(Vector2i.ONE)
	high = high.min(Vector2i(WIDE - 2, TALL - 2))
	for y: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			var at: Vector2 = Vector2(x, y) - a
			var along: float = clampf(at.dot(way) / long, 0.0, 1.0)
			var off: Vector2 = at - way * along
			var wide: float = lerpf(radius, last, along)
			var far: float = off.length()
			if far <= wide:
				var lit: float = (off.x * 0.35 - off.y) / maxf(wide, 0.001)
				_put(x, y, tones[2] if lit > 0.5 else (tones[0] if lit < -0.45 else tones[1]))
			elif far <= wide + 1.0 and _cells[y * WIDE + x] != 0:
				_cells[y * WIDE + x] = tones[3]


## A boot under the ankle. tilt above 0 lifts the toe, below 0 the heel.
func boot(ankle: Vector2, tilt: float, far: bool) -> void:
	var x: int = roundi(ankle.x)
	var y: int = roundi(ankle.y)
	for column: int in range(-2, 5):
		var up: int = roundi(tilt * float(column - 1) / 3.0)
		for row: int in range(0, 4):
			if row == 0 and column > 1 or row == 1 and column > 3:
				continue
			var tone: Color = BOOT[1]
			if row == 3:
				tone = BOOT[3]
			elif row == 0 or column == 4 and row == 2:
				tone = BOOT[2]
			elif column == -2:
				tone = BOOT[0]
			dot(x + column, y + row - up, tone.darkened(0.3) if far else tone)


## The body from the collar to the belt, leaning. low: the row of the hips.
func torso(top: Vector2, hips: Vector2, back: bool = false) -> void:
	var first: int = roundi(top.y)
	var last: int = roundi(hips.y) + 1
	for y: int in range(first, last + 1):
		var share: float = float(y - first) / float(maxi(last - first, 1))
		var middle: int = roundi(lerpf(top.x, hips.x, share))
		var half: int = 4 if y == first else 5
		for x: int in range(-half, half + 1):
			var tone: Color = SUIT[1]
			if x <= -4:
				tone = SUIT[0]
			elif x >= 2 and x < half and share < 0.6:
				tone = SUIT[2]
			if y >= last - 1:
				tone = BELT
				if not back and x >= 1 and x <= 2:
					tone = BRASS[2]
			elif x == -2 or x == -1 or (back and (x == 2 or x == 1)):
				tone = HARNESS if x == -1 or x == 1 else HARNESS_DARK
			dot(middle + x, y, tone)


## The scarf round his neck and its loose end, which trails behind through the points.
func collar(neck: Vector2) -> void:
	limb(neck + Vector2(-3.5, 0.5), neck + Vector2(4.5, 0.5), 1.6, SCARF)


func tail(points: PackedVector2Array) -> void:
	for at: int in points.size() - 1:
		limb(points[at], points[at + 1], 1.5, SCARF, 1.5 if at < points.size() - 2 else 1.9)


## The head with its face. shift moves the head, nod pushes the helmet over the brow, look is
## where the eyes go. away: he looks over his shoulder.
func head(
	shift: Vector2i, face: Face, look: Vector2i, lit: bool, nod: int = 0, away: bool = false
) -> void:
	_stamp(0, shift, lit, nod, away)
	var side: int = -1 if away else 1
	var row: int = HEAD_AT.y + 8 + shift.y + nod
	for number: int in 2:
		eye(shift.x + side * (number * 4 - 2), row, side, number, face, look)
	mouth(shift.x + side * 0, row + 4, side, face)


## His head on its back on the ground, the face to the roof. at: where the neck lies.
func head_on_the_ground(at: Vector2i, lit: bool) -> void:
	var other: MinerRig = MinerRig.new()
	other.head(Vector2i.ZERO, Face.OUT, Vector2i.ZERO, lit)
	for y: int in range(HEAD_AT.y, 0):
		for x: int in range(-9, 10):
			var tone: int = other._cells[(y + MIDDLE.y) * WIDE + x + MIDDLE.x]
			if tone != 0:
				_put(at.x + y + 1 + MIDDLE.x, at.y - x + MIDDLE.y, tone)


func head_from_behind(shift: Vector2i) -> void:
	_stamp(1, shift, false, 0, false)


## Stamps the picture of the head. nod moves the face under the helmet down or up.
func _stamp(which: int, shift: Vector2i, lit: bool, nod: int, away: bool) -> void:
	var picture: PackedInt32Array = _heads[which]
	var wide: int = HEAD[0].length()
	var lamp: Array[Color] = LAMP_LIT if lit else LAMP_OUT
	for y: int in HEAD.size():
		var row: int = HEAD_AT.y + y + shift.y + MIDDLE.y + (nod if y > 7 else 0)
		for x: int in wide:
			var tone: int = picture[y * wide + x] & 0xffffffff
			if tone == 0:
				continue
			var part: int = _glass.find(tone)
			if part >= 0:
				tone = lamp[part].to_abgr32()
			var column: int = HEAD_AT.x + x
			_put((-column if away else column) + shift.x + MIDDLE.x, row, tone)


## One eye, three wide and three high, x is the pixel nearest to the nose bridge side.
func eye(x: int, y: int, side: int, number: int, face: Face, look: Vector2i) -> void:
	match face:
		Face.SHUT, Face.OUT:
			for column: int in 3:
				dot(x + column * side, y + 2 + (1 if column == 1 else 0), INK)
		Face.STRAIN:
			# Squeezed to a slit, the brow drawn down to the nose.
			for column: int in 3:
				dot(x + column * side, y + 2, INK)
				var slope: int = column if number == 0 else 2 - column
				dot(x + column * side, y + (1 if slope > 1 else 0), Color("7a3a22"))
		Face.PAIN:
			for row: int in 3:
				var column: int = int((row == 1) == (number == 1))
				dot(x + column * side, y + row, INK)
				dot(x + (column + 1) * side, y + row, INK)
		Face.JOY:
			dot(x, y + 2, INK)
			dot(x + side, y + 1, INK)
			dot(x + 2 * side, y + 2, INK)
			dot(x + side, y, INK)
		_:
			var tall: int = 4 if face == Face.FEAR else 3
			for column: int in 3:
				for row: int in tall:
					dot(x + column * side, y + row, WHITE)
			var pupil: Vector2i = Vector2i(1, 1) + Vector2i(look.x * side, look.y)
			if face == Face.FEAR:
				# Small pupils in wide eyes.
				dot(x + clampi(pupil.x, 0, 2) * side, y + clampi(pupil.y, 0, 3), INK)
				dot(x + clampi(pupil.x, 0, 2) * side, y + clampi(pupil.y, 0, 3) + 1, INK)
				return
			for column: int in 2:
				for row: int in 2:
					var spot: Vector2i = Vector2i(clampi(pupil.x, 0, 1), clampi(pupil.y, 0, 1))
					dot(x + (spot.x + column) * side, y + spot.y + row, INK)
			if face == Face.WORRY:
				dot(x + (0 if number == 1 else 2) * side, y - 1, Color("7a3a22"))


func mouth(x: int, y: int, side: int, face: Face) -> void:
	match face:
		Face.JOY:
			for column: int in 5:
				dot(x + column * side, y - 1, INK)
			for column: int in 3:
				dot(x + (column + 1) * side, y, Color("e0503f"))
		Face.FEAR, Face.PAIN:
			for column: int in 3:
				dot(x + (column + 1) * side, y, INK)
				dot(x + (column + 1) * side, y - (0 if column == 1 else 0), INK)
		Face.STRAIN:
			for column: int in 4:
				dot(x + column * side, y - 1, WHITE if column % 2 == 1 else INK)
		Face.WORRY, Face.OUT:
			dot(x + 2 * side, y - 1, SKIN[3])
			dot(x + side, y - 1, SKIN[3])
		_:
			dot(x + side, y - 1, SKIN[3])
			dot(x + 2 * side, y - 1, SKIN[3])
			dot(x + 3 * side, y - 2, SKIN[3])


## The drill: a brass motor behind a steel cone whose thread turns with spin. grip is where he
## holds it, way where it points.
func drill(grip: Vector2, way: Vector2, spin: int, hot: bool = false) -> void:
	limb(grip - way * 3.0, grip + way * 2.5, 2.7, BRASS)
	limb(grip + way * 3.6, grip + way * 4.4, 3.2, STEEL)
	var from: Vector2 = grip + way * 5.5
	limb(from, from + way * 7.0, 2.6, STEEL, 0.4)
	var side: Vector2 = way.orthogonal()
	for step: int in 8:
		if posmod(step - spin, 3) != 0:
			continue
		var half: float = lerpf(2.4, 0.4, float(step) / 7.0)
		for across: int in range(-2, 3):
			if absf(float(across)) > half:
				continue
			var spot: Vector2 = from + way * (float(step) + float(across) * 0.45)
			spot += side * float(across)
			var glow: Color = Color("ffb14a") if step > 4 else Color("d8742c")
			dot(roundi(spot.x), roundi(spot.y), glow if hot else STEEL[0])


func glove(at: Vector2, far: bool = false) -> void:
	limb(at, at, 1.9, LEATHER_FAR if far else LEATHER)


## An arm in two parts with its glove. bend: which way the elbow goes and how far.
func arm(shoulder: Vector2, hand: Vector2, bend: float, far: bool = false) -> void:
	var way: Vector2 = hand - shoulder
	var elbow: Vector2 = shoulder + way * 0.5 + way.orthogonal().normalized() * bend
	var ramp: Array[Color] = SUIT_FAR if far else SUIT
	limb(shoulder, elbow, 1.7, ramp)
	limb(elbow, hand, 1.5, ramp)
	glove(hand, far)


## A leg in two parts, the knee to the front when it is bent.
func leg(hip: Vector2, ankle: Vector2, tilt: float, far: bool = false) -> void:
	var way: Vector2 = ankle - hip
	var knee: Vector2 = hip + way * 0.5 + Vector2(maxf(5.4 - way.length(), 0.0) * 0.8 + 0.6, 0.0)
	var ramp: Array[Color] = SUIT_FAR if far else SUIT
	limb(hip, knee, 1.9, ramp)
	limb(knee, ankle, 1.7, ramp)
	boot(ankle, tilt, far)


## The sack: 0 is rolled up flat, 4 is taller than his back with ore heaped over its rim.
func bag(corner: Vector2i, fill: int, ore: Color) -> void:
	var wide: int = [6, 8, 10, 11, 12][fill]
	var tall: int = [8, 9, 11, 13, 15][fill]
	var left: int = corner.x - wide
	var top: int = corner.y - tall
	var tones: Array[Color] = [ore.darkened(0.4), ore, ore.lightened(0.45), ore.darkened(0.7)]
	var middle: float = float(left) + float(wide) * 0.5 - 0.5
	# The heap: nuggets from the edges to the middle, the last one on top.
	for lump: int in ([0, 2, 3, 5, 5] as Array[int])[fill]:
		var side: float = [-0.6, 0.6, 0.0, -0.3, 0.35][lump]
		var rise: float = [0.0, 0.0, 1.0, 2.5, 3.0][lump] * (0.6 if fill < 4 else 1.0)
		var spot: Vector2 = Vector2(middle + side * float(wide) * 0.5, float(top) - rise)
		limb(spot, spot, 2.3 if lump < 3 else 2.0, tones)
		dot(roundi(spot.x - 0.6), roundi(spot.y - 1.0), WHITE)
	for y: int in tall:
		# Tied in under the rim, wide at the belly, round at the foot.
		var inset: int = 0
		if y == 2 or y == tall - 1:
			inset = 1
		if y == 0 or y == tall - 1 and fill > 1:
			inset += 1
		for x: int in range(inset, wide - inset):
			var tone: Color = Color("a8683a")
			if x <= inset or y >= tall - 2:
				tone = LEATHER[0]
			elif x <= inset + 1 or y == tall - 3:
				tone = Color("925830")
			elif x > wide - 4 and y > 3 and y < tall - 4:
				tone = Color("c58248")
			if y < 2:
				tone = LEATHER[2] if y == 0 else LEATHER[1]
			elif y == 2:
				tone = HARNESS_DARK if x % 3 != 1 else HARNESS
			dot(left + x, top + y, tone)
	if fill > 1:
		# A patch, sewn on.
		box(left + 3, top + tall - 7, 3, 3, LEATHER[0])
		dot(left + 4, top + tall - 6, LEATHER[1])


func _tones(ramp: Array[Color]) -> PackedInt32Array:
	var tones: PackedInt32Array = PackedInt32Array()
	for tone: Color in ramp:
		tones.append(tone.to_abgr32())
	return tones


func _put(x: int, y: int, tone: int) -> void:
	if x < 1 or y < 1 or x > WIDE - 2 or y > TALL - 2:
		return
	_cells[y * WIDE + x] = tone
	_low = _low.min(Vector2i(x, y))
	_high = _high.max(Vector2i(x, y))
