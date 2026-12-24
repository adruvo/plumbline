class_name BackDecor
extends RefCounted
## Things on the rock behind the tunnels, three per layer: props and lanterns near the
## surface, fossils in the shale, glowing cracks in the hot layers, plates and runes in the
## Vault, veins in the living rock. Painted into the tile atlas; MineChunk puts one on some
## open cells. Static functions on a TileAtlas.

## Where a picture may hang: anywhere, under rock, on rock, or between rock above and below.
enum Rest { FREE, CEILING, FLOOR, BOTH }

const KINDS: int = 3
## The first set of LivingDecor.
const LIVING_SET: int = 14
## One set of pictures per layer and one per bed, see set_of.
const SETS: int = 18
## Layer by layer (TileAtlas.BACKS), what each of the three pictures needs around it.
const RESTS: PackedInt32Array = [
	Rest.BOTH,
	Rest.CEILING,
	Rest.CEILING,
	Rest.FREE,
	Rest.CEILING,
	Rest.BOTH,
	Rest.FREE,
	Rest.CEILING,
	Rest.BOTH,
	Rest.FREE,
	Rest.CEILING,
	Rest.FLOOR,
	Rest.FREE,
	Rest.FREE,
	Rest.FLOOR,
	Rest.FREE,
	Rest.FREE,
	Rest.CEILING,
	Rest.FREE,
	Rest.CEILING,
	Rest.FLOOR,
	Rest.FREE,
	Rest.CEILING,
	Rest.FLOOR,
	Rest.FREE,
	Rest.FREE,
	Rest.CEILING,
	Rest.FREE,
	Rest.CEILING,
	Rest.FLOOR,
	Rest.FLOOR,
	Rest.CEILING,
	Rest.FLOOR,
	Rest.FREE,
	Rest.CEILING,
	Rest.FLOOR,
	Rest.FREE,
	Rest.CEILING,
	Rest.FLOOR,
	Rest.FLOOR,
	Rest.CEILING,
	Rest.FREE,
	Rest.FREE,
	Rest.FLOOR,
	Rest.CEILING,
	Rest.FLOOR,
	Rest.FLOOR,
	Rest.FREE,
	Rest.FLOOR,
	Rest.CEILING,
	Rest.FREE,
	Rest.FREE,
	Rest.CEILING,
	Rest.FLOOR,
]
## One open cell in this many gets a picture, if it fits there.
const EVERY: int = 5
## The same in the beds, where most of the picture is a wall.
const EVERY_IN_BED: int = 3

const WOOD: Array[Color] = [Color("2c1c12"), Color("4a3020"), Color("664330"), Color("80573a")]
const SOOT: Array[Color] = [Color("1a1412"), Color("2c2220"), Color("3f302a"), Color("553f33")]
const GREY_WOOD: Array[Color] = [Color("1e1c1c"), Color("34302c"), Color("4b453e"), Color("615950")]


## The set of pictures for a layer of the wall (TileAtlas.BACKS) or, near the surface, its bed.
static func set_of(layer: int, bed: int) -> int:
	if [BedTable.NONE, BedTable.Bed.HUMUS, BedTable.Bed.SLATE, BedTable.Bed.MUSCLE].has(bed):
		return clampi(layer, 0, TileAtlas.BACK_LAYERS - 1)
	var number: int = bed - 1 if bed < BedTable.Bed.SLATE else bed - 2
	if bed > BedTable.Bed.MUSCLE:
		number -= 1
	return TileAtlas.BACK_LAYERS + number


## Cell of the picture for an open cell, or -1. above and below: rock over and under it.
static func pick(wall_set: int, x: int, y: int, above: bool, below: bool) -> int:
	var roll: int = absi((x * 92837111) ^ (y * 689287499) ^ 0x5bd1e995)
	var every: int = EVERY if wall_set >= 1 and wall_set < TileAtlas.BACK_LAYERS else EVERY_IN_BED
	if roll % every != 0:
		return -1
	var kind: int = (roll / every) % KINDS
	var needs: int = RESTS[clampi(wall_set, 0, SETS - 1) * KINDS + kind]
	if (needs == Rest.CEILING or needs == Rest.BOTH) and not above:
		return -1
	if (needs == Rest.FLOOR or needs == Rest.BOTH) and not below:
		return -1
	return TileAtlas.DECOR_FIRST + wall_set * KINDS + kind


static func paint(atlas: TileAtlas) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1789
	var first: int = TileAtlas.DECOR_FIRST
	_post(atlas, first + 0, WOOD, false)
	roots(atlas, first + 1, rng, Color("3c2a1c"), Color("5c4128"))
	lantern(atlas, first + 2)
	_fossil(atlas, first + 3)
	drips(atlas, first + 4, rng, Color("4a5a5c"), Color("7d9496"), 0.0)
	_post(atlas, first + 5, GREY_WOOD, false)
	cracks(atlas, first + 6, rng, Color("ff7a2a"), 4, 0.9)
	lantern(atlas, first + 7)
	_post(atlas, first + 8, SOOT, true)
	cracks(atlas, first + 9, rng, Color("ff9a3d"), 3, 1.0)
	drips(atlas, first + 10, rng, Color("120e14"), Color("4a3a5a"), 0.15)
	_stumps(atlas, first + 11)
	_plate(atlas, first + 12)
	_rune(atlas, first + 13)
	_filings(atlas, first + 14, rng)
	_veins(atlas, first + 15, rng)
	_pores(atlas, first + 16, rng)
	_tendrils(atlas, first + 17, rng)
	SoilDecor.paint(atlas, first + TileAtlas.BACK_LAYERS * KINDS, rng)
	LivingDecor.paint(atlas, first + LIVING_SET * KINDS, rng)


## A mine prop: a cap beam under the ceiling on two posts. charred: burnt black in spots.
static func _post(atlas: TileAtlas, cell: int, ramp: Array[Color], charred: bool) -> void:
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var cap: bool = y < 5
			var post: bool = (x >= 2 and x <= 5) or (x >= 22 and x <= 25)
			if not cap and not post:
				continue
			var shade: int = 2
			if cap:
				shade = 3 if y == 0 else (0 if y == 4 else 2)
				if (x + 3) % 9 == 0:
					shade = 1
			else:
				var edge: int = x - (2 if x <= 5 else 22)
				shade = 3 if edge == 0 else (0 if edge == 3 else 2 - int((y * 7 + x) % 11 == 0))
				if y == 5:
					shade = 0
			if charred and (x * 5 + y * 3) % 13 < 3:
				shade = 0
			atlas.put_glow(cell, Vector2i(x, y), ramp[clampi(shade, 0, 3)], 0.0)
	# Wedges where the cap sits on the posts, and a bolt in each.
	for at: Vector2i in [Vector2i(6, 5), Vector2i(21, 5), Vector2i(6, 6), Vector2i(21, 6)]:
		atlas.put_glow(cell, at, ramp[1], 0.0)
	for at: Vector2i in [Vector2i(3, 2), Vector2i(23, 2)]:
		atlas.put_glow(cell, at, Color("8a8f96"), 0.05)


## Roots that hang from the ceiling, with short side hairs.
static func roots(
	atlas: TileAtlas, cell: int, rng: RandomNumberGenerator, dark: Color, light: Color
) -> void:
	for root: int in 4:
		var x: int = 3 + root * 6 + rng.randi_range(-1, 2)
		var reach: int = rng.randi_range(7, 18)
		for y: int in reach:
			atlas.put_glow(cell, Vector2i(x, y), light if y % 4 != 3 else dark, 0.0)
			atlas.put_glow(cell, Vector2i(x + 1, y), dark, 0.0)
			if y > 2 and rng.randf() < 0.18:
				atlas.put_glow(cell, Vector2i(x - 1, y + 1), dark, 0.0)
			if rng.randf() < 0.3:
				x += rng.randi_range(-1, 1)


## A miner's lamp on a hook: the glass glows and twinkles in the shader.
static func lantern(atlas: TileAtlas, cell: int) -> void:
	var metal: Color = Color("24242a")
	for y: int in 6:
		atlas.put_glow(cell, Vector2i(13, y), metal, 0.0)
	for y: int in range(6, 17):
		for x: int in range(10, 18):
			var frame: bool = x == 10 or x == 17 or y == 6 or y == 7 or y == 16
			if frame:
				atlas.put_glow(cell, Vector2i(x, y), metal, 0.0)
				continue
			var hot: bool = x >= 12 and x <= 15 and y >= 9 and y <= 13
			atlas.put_glow(
				cell,
				Vector2i(x, y),
				Color("fff1b8") if hot else Color("e8a33c"),
				1.0 if hot else 0.7
			)
	for x: int in range(11, 17):
		atlas.put_glow(cell, Vector2i(x, 5), metal, 0.0)


## A coiled shell in the stone.
static func _fossil(atlas: TileAtlas, cell: int) -> void:
	var center: Vector2 = Vector2(14.0, 15.0)
	for step: int in 150:
		var turn: float = float(step) * 0.11
		var radius: float = 1.0 + turn * 1.15
		if radius > 9.5:
			break
		var at: Vector2 = center + Vector2(cos(turn), sin(turn)) * radius
		var pixel: Vector2i = Vector2i(roundi(at.x), roundi(at.y))
		atlas.put_glow(cell, pixel, Color("8e8a78"), 0.0)
		atlas.put_glow(cell, pixel + Vector2i(1, 1), Color("3a3a36"), 0.0)
	for rib: int in 12:
		var turn: float = float(rib) * 0.9 + 3.0
		var radius: float = 1.0 + turn * 1.15
		if radius > 9.5:
			break
		var at: Vector2 = center + Vector2(cos(turn), sin(turn)) * (radius - 1.5)
		atlas.put_glow(cell, Vector2i(roundi(at.x), roundi(at.y)), Color("b0a990"), 0.0)


## Stains run down from the ceiling and end in small stalactites. glow: for a glossy rock.
static func drips(
	atlas: TileAtlas, cell: int, rng: RandomNumberGenerator, dark: Color, light: Color, glow: float
) -> void:
	for drip: int in 5:
		var x: int = 2 + drip * 5 + rng.randi_range(0, 2)
		var reach: int = rng.randi_range(4, 12)
		var wide: int = 3 if drip % 2 == 0 else 2
		for y: int in reach:
			var narrow: int = wide - int(float(y) / float(reach) * float(wide))
			for dx: int in maxi(narrow, 1):
				var color: Color = light if dx == 0 else dark
				atlas.put_glow(cell, Vector2i(x + dx, y), color, glow if dx == 0 else 0.0)
		atlas.put_glow(cell, Vector2i(x, reach), light, glow + 0.2)


## Glowing cracks in hot rock.
static func cracks(
	atlas: TileAtlas, cell: int, rng: RandomNumberGenerator, color: Color, count: int, glow: float
) -> void:
	for crack: int in count:
		var x: int = rng.randi_range(4, 23)
		var y: int = rng.randi_range(2, 10)
		for step: int in rng.randi_range(9, 16):
			atlas.put_glow(cell, Vector2i(x, y), color, glow)
			atlas.put_glow(cell, Vector2i(x + 1, y), color.darkened(0.5), glow * 0.4)
			y += 1
			x += rng.randi_range(-1, 1)
			if rng.randf() < 0.15:
				atlas.put_glow(cell, Vector2i(x + 2, y), color.darkened(0.3), glow * 0.6)


## Broken basalt columns on the floor, seen end on.
static func _stumps(atlas: TileAtlas, cell: int) -> void:
	var tops: PackedInt32Array = [20, 17, 22, 19]
	for column: int in 4:
		var left: int = 2 + column * 6
		for y: int in range(tops[column], TileAtlas.CELL):
			for x: int in range(left, left + 5):
				var color: Color = Color("2a2024")
				if y == tops[column]:
					color = Color("5a4648")
				elif x == left:
					color = Color("3e3034")
				elif x == left + 4:
					color = Color("17111a")
				atlas.put_glow(cell, Vector2i(x, y), color, 0.0)


## A riveted iron plate bolted to the Vault wall.
static func _plate(atlas: TileAtlas, cell: int) -> void:
	for y: int in range(5, 23):
		for x: int in range(5, 23):
			var rim: bool = x == 5 or y == 5 or x == 22 or y == 22
			var color: Color = Color("1e2634") if rim else Color("2e3a4e")
			if not rim and (x + y) % 9 == 0:
				color = Color("36445a")
			atlas.put_glow(cell, Vector2i(x, y), color, 0.0)
	for at: Vector2i in [Vector2i(7, 7), Vector2i(20, 7), Vector2i(7, 20), Vector2i(20, 20)]:
		atlas.put_glow(cell, at, Color("8fa2c0"), 0.1)
		atlas.put_glow(cell, at + Vector2i(1, 1), Color("141a24"), 0.0)


## A ring of magnet script that glows blue.
static func _rune(atlas: TileAtlas, cell: int) -> void:
	for step: int in 64:
		var angle: float = float(step) / 64.0 * TAU
		if step % 8 == 7:
			continue
		var at: Vector2 = Vector2(13.5, 13.5) + Vector2(cos(angle), sin(angle)) * 8.0
		atlas.put_glow(cell, Vector2i(roundi(at.x), roundi(at.y)), Color("6f86ff"), 0.85)
	for tick: int in 4:
		var angle: float = float(tick) * TAU / 4.0 + 0.4
		for reach: int in range(3, 6):
			var at: Vector2 = Vector2(13.5, 13.5) + Vector2(cos(angle), sin(angle)) * float(reach)
			atlas.put_glow(cell, Vector2i(roundi(at.x), roundi(at.y)), Color("a9b8ff"), 0.6)


## Iron filings that stand up on the floor along the field.
static func _filings(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for bristle: int in 11:
		var x: int = 1 + bristle * 2 + rng.randi_range(0, 2)
		var tall: int = rng.randi_range(2, 7)
		var lean: int = rng.randi_range(-1, 1)
		for step: int in tall:
			var at: Vector2i = Vector2i(x + (lean if step > tall / 2 else 0), 27 - step)
			atlas.put_glow(cell, at, Color("5a6680") if step == tall - 1 else Color("232a38"), 0.0)


## Veins under the skin of the rock, with a faint glow.
static func _veins(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for vein: int in 3:
		var at: Vector2 = Vector2(rng.randf_range(2.0, 25.0), 0.0)
		var heading: float = PI * 0.5 + rng.randf_range(-0.5, 0.5)
		for step: int in 34:
			var pixel: Vector2i = Vector2i(roundi(at.x), roundi(at.y))
			atlas.put_glow(cell, pixel, Color("a8384a"), 0.45)
			atlas.put_glow(cell, pixel + Vector2i(1, 0), Color("4a1622"), 0.0)
			heading += rng.randf_range(-0.35, 0.35)
			at += Vector2(cos(heading), sin(heading))
			if at.y >= float(TileAtlas.CELL):
				break


## Breathing pores: dark holes with a soft rim.
static func _pores(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for pore: int in 5:
		var center: Vector2 = Vector2(rng.randf_range(5.0, 22.0), rng.randf_range(5.0, 22.0))
		var radius: float = rng.randf_range(1.6, 3.0)
		for y: int in range(int(center.y - radius) - 1, int(center.y + radius) + 2):
			for x: int in range(int(center.x - radius) - 1, int(center.x + radius) + 2):
				var reach: float = Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(center)
				if reach <= radius - 0.6:
					atlas.put_glow(cell, Vector2i(x, y), Color("1a080e"), 0.0)
				elif reach <= radius + 0.5:
					atlas.put_glow(cell, Vector2i(x, y), Color("7a3448"), 0.15)


## Soft strands that hang from the ceiling and end in a bud.
static func _tendrils(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for strand: int in 3:
		var x: float = 4.0 + float(strand) * 9.0 + rng.randf_range(-1.0, 1.0)
		var reach: int = rng.randi_range(9, 19)
		var phase: float = rng.randf() * TAU
		for y: int in reach:
			var pixel: Vector2i = Vector2i(roundi(x + sin(float(y) * 0.45 + phase) * 1.5), y)
			atlas.put_glow(cell, pixel, Color("8a3a50"), 0.0)
			atlas.put_glow(cell, pixel + Vector2i(1, 0), Color("4a1a2a"), 0.0)
		var tip: Vector2i = Vector2i(roundi(x + sin(float(reach) * 0.45 + phase) * 1.5), reach)
		for at: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			atlas.put_glow(cell, tip + at, Color("d9a24a"), 0.7)
