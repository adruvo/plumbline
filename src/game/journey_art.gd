class_name JourneyArt
extends RefCounted
## The pictures of the places of a journey, see JourneyView: painted once for the mine that is open,
## in the background. What they share is here; what stands in them is in JourneySwingArt and
## JourneyScalesArt.

enum Piece { PLACE_1, PLACE_2, PLACE_3, HALL, FIRST }

## Pixels of a tile.
const TILE: int = 28
const TIMBER: PackedColorArray = [Color("241a18"), Color("4c382c"), Color("7c5c40")]
const CHALK: Color = Color("e8e4d0")

static var _nature: int = -1
static var _painted: Array[Image] = []
static var _textures: Array[ImageTexture] = []
static var _task: int = -1


static func prepare(nature: int) -> void:
	if nature == _nature:
		return
	finish()
	_nature = nature
	_painted.clear()
	_textures.clear()
	if nature == NatureTable.PLAIN:
		return
	_task = WorkerThreadPool.add_task(func() -> void: _painted = paint(nature))


static func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## The three places, HALL, and from FIRST on the things that move.
static func paint(nature: int) -> Array[Image]:
	var painted: Array[Image] = _paint_places(nature)
	if not painted.is_empty():
		painted.append_array(JourneySecondArt.paint())
	return painted


static func _paint_places(nature: int) -> Array[Image]:
	match nature:
		NatureTable.HOLLOW:
			return JourneySwingArt.paint()
		NatureTable.FAULTED:
			return JourneyScalesArt.paint()
		NatureTable.DROWNED:
			return JourneyLocksArt.paint()
		NatureTable.IRON:
			return JourneyPolesArt.paint()
		NatureTable.BURNING:
			return JourneyForgeArt.paint()
		NatureTable.LIVING:
			return JourneyEarArt.paint()
	return []


## All of them are on the graphics card, see upload().
static func is_ready() -> bool:
	return not _textures.is_empty() and _textures.size() == _painted.size()


## One picture a frame goes to the graphics card once they are painted: all at once were a hitch.
static func upload() -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		finish()
	if _task < 0 and _textures.size() < _painted.size():
		_textures.append(ImageTexture.create_from_image(_painted[_textures.size()]))


static func picture(piece: int) -> ImageTexture:
	return _textures[piece]


## One of JourneySecondArt: they lie behind those of the place, whatever mine it is.
static func second_piece(piece: int) -> int:
	return _textures.size() - JourneySecondArt.Piece.size() + piece


## A wall of great blocks, lit from the middle.
static func wall(
	canvas: PixelCanvas, ramp: PackedColorArray, block: Vector2i, bright: float
) -> void:
	var size: Vector2 = Vector2(canvas.image.get_size())
	for y: int in int(size.y):
		var row: int = y / block.y
		var down: float = (float(y) / size.y - 0.5) * 1.5
		for x: int in int(size.x):
			var along: int = x + (row % 2) * block.x / 2 + (row * 37) % 11
			var number: int = along / block.x
			var side: float = (float(x) / size.x - 0.5) * 1.7
			var tone: float = bright - (side * side + down * down) * 0.5
			tone += float((number * 53 + row * 97) % 7) * 0.018
			var edge: Vector2i = Vector2i(posmod(along, block.x), posmod(y, block.y))
			if edge.x == 0 or edge.y == 0:
				tone -= 0.22
			elif edge.x == 1 or edge.y == 1:
				tone += 0.1
			canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))


## A wheel with teeth, lit from the upper left.
static func gear(
	canvas: PixelCanvas, middle: Vector2, radius: float, teeth: int, ramp: PackedColorArray
) -> void:
	var out: int = ceili(radius) + 7
	for y: int in range(-out, out + 1):
		for x: int in range(-out, out + 1):
			var off: Vector2 = Vector2(x, y)
			var far: float = off.length()
			var tooth: float = 5.0 if sin(off.angle() * float(teeth)) > 0.0 else 0.0
			if far > radius + tooth + 1.5:
				continue
			var at: Vector2i = Vector2i(middle) + Vector2i(x, y)
			var spoke: bool = absf(sin(off.angle() * 2.5)) * far < 5.0
			if far > radius + tooth or (far < radius - 13.0 and far > radius - 14.5):
				canvas.dot(at.x, at.y, PixelCanvas.OUTLINE)
			elif far > radius - 13.0 or far < radius * 0.22 or spoke:
				var tone: float = 0.55 - off.dot(Vector2(0.5, 0.62)) / radius * 0.4
				if absf(far - radius + 6.0) < 1.0:
					tone -= 0.2
				canvas.dot(at.x, at.y, PixelCanvas.blend(ramp, tone, at.x, at.y))


static func ball(
	canvas: PixelCanvas, middle: Vector2, half: Vector2, ramp: PackedColorArray
) -> void:
	for y: int in range(floori(middle.y - half.y) - 1, ceili(middle.y + half.y) + 2):
		for x: int in range(floori(middle.x - half.x) - 1, ceili(middle.x + half.x) + 2):
			var off: Vector2 = (Vector2(x, y) - middle) / half
			var far: float = off.length()
			if far > 1.0 + 1.4 / half.x:
				continue
			var tone: float = 0.62 - off.dot(Vector2(0.42, 0.5)) - far * far * 0.18
			var color: Color = PixelCanvas.blend(ramp, tone, x, y)
			canvas.dot(x, y, PixelCanvas.OUTLINE if far > 1.0 else color)


## Links from one place to another.
static func chain(canvas: PixelCanvas, from: Vector2, to: Vector2, ramp: PackedColorArray) -> void:
	var links: int = maxi(roundi(from.distance_to(to) / 6.0), 1)
	for link: int in links + 1:
		var at: Vector2 = from.lerp(to, float(link) / float(links))
		canvas.disc(at, 3.2, PixelCanvas.OUTLINE)
		canvas.disc(at, 2.2, ramp[3] if link % 2 == 0 else ramp[2])
		if link % 2 == 0:
			canvas.dot(int(at.x), int(at.y), PixelCanvas.OUTLINE)


## A standing pillar with a foot and a head.
static func pillar(canvas: PixelCanvas, area: Rect2i, ramp: PackedColorArray) -> void:
	for x: int in range(area.position.x - 1, area.end.x + 1):
		var side: float = float(x - area.position.x) / float(area.size.x)
		for y: int in range(area.position.y, area.end.y):
			var tone: float = 0.8 - absf(side - 0.32) * 0.95
			if posmod(y - area.position.y, 42) < 2:
				tone -= 0.25
			var rim: bool = x < area.position.x or x >= area.end.x
			var color: Color = PixelCanvas.blend(ramp, tone, x, y)
			canvas.dot(x, y, PixelCanvas.OUTLINE if rim else color)
	for cap: int in [area.position.y, area.end.y - 10]:
		var wide: Rect2i = Rect2i(area.position.x - 5, cap, area.size.x + 10, 10)
		canvas.rect(wide.position.x, wide.position.y, wide.size.x, wide.size.y, PixelCanvas.OUTLINE)
		canvas.rect(wide.position.x + 1, cap + 1, wide.size.x - 2, 8, ramp[2])
		canvas.rect(wide.position.x + 1, cap + 1, wide.size.x - 2, 2, ramp[4])


## Somebody drew this on the wall before he went on: a broken line of chalk.
static func chalk(canvas: PixelCanvas, points: PackedVector2Array, strength: float = 0.7) -> void:
	for at: int in points.size() - 1:
		var steps: int = maxi(roundi(points[at].distance_to(points[at + 1])), 1)
		for step: int in steps:
			var spot: Vector2 = points[at].lerp(points[at + 1], float(step) / float(steps))
			for side: int in 2:
				if canvas.rng.randf() > 0.2:
					var x: int = int(spot.x) + side
					var y: int = int(spot.y)
					if canvas.filled(x, y):
						var under: Color = canvas.image.get_pixel(x, y)
						canvas.dot(x, y, under.lerp(CHALK, strength))


## The head of an arrow of chalk, rubbed full: both sides alike and closed at the point.
static func chalk_head(canvas: PixelCanvas, tip: Vector2, along: Vector2, long: int = 12) -> void:
	var across: Vector2 = along.orthogonal()
	for y: int in range(int(tip.y) - long - 1, int(tip.y) + long + 2):
		for x: int in range(int(tip.x) - long - 1, int(tip.x) + long + 2):
			var off: Vector2 = Vector2(float(x), float(y)) - tip
			var back: float = -off.dot(along)
			if back < -0.5 or back > float(long) or absf(off.dot(across)) > back * 0.6 + 0.5:
				continue
			if canvas.filled(x, y):
				var under: Color = canvas.image.get_pixel(x, y)
				var grain: float = 0.62 + 0.2 * PixelCanvas.threshold(x, y)
				canvas.dot(x, y, under.lerp(CHALK, grain))


## An arrow of chalk that goes both ways along an arc.
static func chalk_arc(canvas: PixelCanvas, pin: Vector2, long: float, wide: float) -> void:
	var line: PackedVector2Array = PackedVector2Array()
	for step: int in 25:
		var angle: float = lerpf(-wide, wide, float(step) / 24.0)
		line.append(pin + Vector2(sin(angle), cos(angle)) * long)
	chalk(canvas, line)
	for side: float in [-1.0, 1.0]:
		var tip: Vector2 = line[0] if side < 0.0 else line[24]
		var before: Vector2 = line[1] if side < 0.0 else line[23]
		chalk_head(canvas, tip, (tip - before).normalized())


## The door of a place: two wings of iron with a lock in the middle.
static func hatch() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(84, 28, 5)
	canvas.rect(0, 0, 84, 28, PixelCanvas.OUTLINE)
	for side: int in 2:
		var x: int = 1 + side * 42
		canvas.board(
			x,
			1,
			40,
			26,
			[HeartLandmarkArt.IRON[1], HeartLandmarkArt.IRON[2], HeartLandmarkArt.IRON[3]]
		)
		canvas.rect(x + 4, 4, 32, 2, HeartLandmarkArt.BRASS[3])
		canvas.rect(x + 4, 22, 32, 2, HeartLandmarkArt.BRASS[2])
		for rivet: int in 4:
			canvas.rect(x + 5 + rivet * 9, 12, 3, 3, HeartLandmarkArt.BRASS[4])
	canvas.disc(Vector2(42, 14), 8.0, PixelCanvas.OUTLINE)
	canvas.disc(Vector2(42, 14), 6.5, HeartLandmarkArt.BRASS[3])
	canvas.disc(Vector2(42, 14), 3.0, PixelCanvas.OUTLINE)
	return canvas.image
