extends RefCounted
## The key picture of the shop, three ideas of it. Every shop size is painted anew at its own
## shape, never cut out of another one. tools/build_store_art.gd turns it into files.
##   corner  the cable runs over the name, bends round the corner of the rock and holds him
##   thread  the cable over him is down to its last strand, and something waits below
##   heart   he hauls a heart as large as himself, all of it on one line
## The one the shop gets is "haul": the corner, with the heart of the third idea under him. Then
## one look says all three: it bends, it holds him, and it has to bring this home.

const Canvas := preload("res://tools/store/store_canvas.gd")
const Title := preload("res://tools/store/store_title.gd")
const IDEAS: PackedStringArray = ["corner", "thread", "heart"]

const LAMP: Color = Color("ffd98a")
const EMBER: Color = Color("ff7a3a")
const ROSE: Color = Color("ff4f6e")
const TEAL: Color = Color("5fe0c0")
const GEM: PackedColorArray = [Color("1f5a6a"), Color("2f9aa0"), Color("7ff0d8"), Color("e6fff4")]
const AMBER: PackedColorArray = [Color("7a3412"), Color("d8741e"), Color("ffb84a"), Color("fff0b0")]
const AIR: float = 0.9


## The picture for a shop image of this size, one painted pixel being pixel screen pixels.
static func paint(
	idea: String, size: Vector2i, pixel: int, named: bool = true, beat: float = 0.6
) -> Image:
	MinerRig.prepare()
	var wide: int = ceili(float(size.x) / float(pixel))
	var tall: int = ceili(float(size.y) / float(pixel))
	var canvas: Canvas = Canvas.new(wide, tall, 7)
	match idea:
		"thread":
			_thread(canvas, named)
		"heart":
			_heart(canvas, named)
		"corner":
			_corner(canvas, named, false)
		_:
			_corner(canvas, named, true, beat)
	var image: Image = canvas.image
	image.resize(wide * pixel, tall * pixel, Image.INTERPOLATE_NEAREST)
	return image.get_region(Rect2i(Vector2i.ZERO, size))


## The letters alone on nothing, for the library.
static func logo(size: Vector2i, pixel: int) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(size.x / pixel, size.y / pixel)
	var cell: float = (float(size.x / pixel) - 10.0) / Title.width(AIR)
	var top: int = roundi((float(size.y / pixel) - cell * 14.0) * 0.5)
	Title.paint(canvas, Vector2i(5, top), Vector2(cell, cell * 1.15), AIR)
	canvas.image.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
	return canvas.image


static func _miner(pose: MinerPainter.Pose, face: MinerRig.Face, look: Vector2i) -> MinerFrames:
	var frame: MinerFrames = MinerFrames.new()
	frame.pose = pose
	frame.face = face
	frame.look = look
	frame.rim = true
	frame.reach = 6
	frame.settle()
	return frame


## Puts him down twice his size. Returns the scale his points have to be taken by.
static func _stand(canvas: Canvas, frame: MinerFrames, at: Vector2, times: int) -> void:
	var picture: Image = frame.paint()
	var scale: int = 1
	while scale < times:
		picture = Canvas.grown(picture)
		scale *= 2
	canvas.put(picture, Vector2i(at.round()) - MinerRig.MIDDLE * scale)


static func _corner(canvas: Canvas, named: bool, hauls: bool, beat: float = 0.6) -> void:
	var w: float = canvas.wide
	var h: float = canvas.tall
	var upright: bool = h > w
	var times: int = 2 if minf(w, h) > 95.0 else 1
	var edge: Vector2 = Vector2(w * (0.56 if upright else 0.725), h * (0.42 if upright else 0.24))
	var far: float = w
	var him: Vector2 = Vector2(edge.x + 15.0 * times, h * (0.74 if upright else 0.66))
	if hauls:
		var room: float = 21.0 * times
		edge = Vector2(
			w * 0.42 if upright else w - 2.2 * room - 9.0, h * (0.34 if upright else 0.12)
		)
		if w > h * 2.8:
			# The banner of the library: whatever the window cuts away, the middle stays.
			edge = Vector2(w * 0.5 - room, h * 0.22)
			far = edge.x + 3.0 * room
		him = edge + Vector2(room, 23.0 * times)
	# As large as the picture has room for under his boots.
	var swell: float = clampf((h - him.y - 13.0 * times) / (42.0 * times), 0.5, 1.25)
	var heart: Vector2 = him + Vector2(0, (12.0 + 23.0 * swell) * times)
	canvas.rock(
		PackedVector2Array(
			[
				Vector2(-9, edge.y - h * 0.03),
				Vector2(w * 0.2, edge.y - 1.0),
				Vector2(edge.x - 6.0, edge.y),
				Vector2(edge.x, edge.y + 5.0),
				Vector2(edge.x - 3.0, h * 0.8),
				Vector2(edge.x - w * 0.06, h + 9.0),
				Vector2(-9, h + 9.0)
			]
		)
	)
	canvas.rock(
		PackedVector2Array(
			[
				Vector2(-9, -9),
				Vector2(w + 9, -9),
				Vector2(w + 9, 5),
				Vector2(w * 0.5, 3),
				Vector2(-9, 6)
			]
		)
	)
	canvas.rock(
		PackedVector2Array(
			[
				Vector2(w + 9, 0),
				Vector2(far - 4.0, h * 0.2),
				Vector2(far - 9.0, h * 0.62),
				Vector2(far - 5.0, h + 9),
				Vector2(w + 9, h + 9)
			]
		)
	)
	if hauls:
		canvas.lamps.append(Canvas.Lamp.new(heart, h * 0.8, 0.8, ROSE))
	canvas.lamps.append(Canvas.Lamp.new(Vector2(w * 0.04, 0.0), w * 0.9, 1.0, LAMP))
	canvas.lamps.append(Canvas.Lamp.new(him + Vector2(4, -10), h * 0.75, 1.0, LAMP))
	canvas.lamps.append(Canvas.Lamp.new(edge, h * 0.35, 0.7, LAMP))
	canvas.lamps.append(Canvas.Lamp.new(Vector2(him.x, h * 1.1), h * 0.5, 1.0, ROSE))
	canvas.light_up()
	canvas.glow(Vector2(him.x, h * 1.12), h * 0.5, ROSE, 0.7)
	if hauls:
		_ores(canvas, edge)
		canvas.glow(heart, 44.0 * times, ROSE, 1.0)
	canvas.crystals(Vector2(edge.x - w * 0.045, h * 0.97), Vector2(0.55, -0.8), 9.0 * times, GEM)
	var frame: MinerFrames = _miner(MinerPainter.Pose.HANG, MinerRig.Face.WORRY, Vector2i(-1, 1))
	if hauls:
		frame = _miner(MinerPainter.Pose.HANG, MinerRig.Face.STRAIN, Vector2i(0, -1))
	frame.paint()
	var half: float = 1.4 * times
	var tied: Vector2 = him + frame.hook * float(times)
	var bend: Vector2 = edge + Vector2(half, -half)
	canvas.cable(
		PackedVector2Array(
			[
				Vector2(-4, edge.y * (0.72 if upright else 0.25)),
				bend + Vector2(-5, -1),
				bend + Vector2(-1, 0),
				bend + Vector2(1, 3),
				tied
			]
		),
		half
	)
	canvas.glow(bend, 13.0 * times, LAMP, 0.9)
	canvas.sparks(bend, Vector2(0.75, -0.65), 9 * times, 15.0 * times)
	if hauls:
		canvas.cable(PackedVector2Array([him + Vector2(-2, 6) * times, heart]), 1.0 * times)
		var flesh: Image = HeartArt.paint(swell * times, beat)
		canvas.put(flesh, Vector2i(heart) - flesh.get_size() / 2)
	else:
		canvas.beam_of_light(him + Vector2(6, -8) * times, Vector2(0.15, 1.0), 0.5, h * 0.4, 0.5)
	_stand(canvas, frame, him, times)
	if named:
		var room: Rect2 = Rect2(w * 0.035, edge.y + 8.0, edge.x - w * 0.075, h * 0.8 - edge.y)
		if hauls and upright:
			room = Rect2(w * 0.05, h * 0.05, w * 0.9, h * 0.15)
		_name(canvas, room)


## Nuggets in the rock round the name: gold above, crystals further down.
static func _ores(canvas: Canvas, edge: Vector2) -> void:
	canvas.rng.seed = 21
	var w: float = canvas.wide
	var h: float = canvas.tall
	for lump: int in roundi(w * h / 1500.0):
		var at: Vector2 = Vector2(
			canvas.rng.randf_range(0.0, w), canvas.rng.randf_range(edge.y + 4.0, h)
		)
		var ramp: PackedColorArray = AMBER if canvas.rng.randf() < 0.6 else GEM
		for grain: int in canvas.rng.randi_range(4, 7):
			var spot: Vector2i = (
				Vector2i(at)
				+ Vector2i(canvas.rng.randi_range(-4, 4), canvas.rng.randi_range(-3, 3))
			)
			if not canvas.is_solid(spot.x, spot.y) or not canvas.is_solid(spot.x + 1, spot.y + 1):
				continue
			canvas.rect(spot.x, spot.y, 3, 2, ramp[1])
			canvas.dot(spot.x, spot.y, ramp[2])
			if grain % 3 == 0:
				canvas.dot(spot.x, spot.y, ramp[3])


static func _thread(canvas: Canvas, named: bool) -> void:
	var w: float = canvas.wide
	var h: float = canvas.tall
	var times: int = 2 if minf(w, h) > 95.0 else 1
	var him: Vector2 = Vector2(w * 0.5, h * 0.43)
	for side: float in [-1.0, 1.0]:
		var wall: float = w * 0.5 + side * minf(w * 0.33, h * 0.62)
		var out: float = w * 0.5 + side * (w * 0.5 + 9.0)
		canvas.rock(
			PackedVector2Array(
				[
					Vector2(out, -9),
					Vector2(wall - side * 6.0, -9),
					Vector2(wall + side * 5.0, h * 0.3),
					Vector2(wall - side * 7.0, h * 0.52),
					Vector2(wall + side * 6.0, h * 0.75),
					Vector2(wall - side * 9.0, h + 9),
					Vector2(out, h + 9)
				]
			),
			3.0
		)
	canvas.lamps.append(Canvas.Lamp.new(him, h * 0.8, 1.0, LAMP))
	canvas.lamps.append(Canvas.Lamp.new(Vector2(w * 0.5, h * 1.1), h * 0.7, 1.2, EMBER))
	canvas.light_up()
	canvas.glow(Vector2(w * 0.5, h * 1.1), h * 0.6, EMBER, 0.8)
	var frame: MinerFrames = _miner(MinerPainter.Pose.HANG, MinerRig.Face.FEAR, Vector2i(0, -1))
	frame.paint()
	var tied: Vector2 = him + frame.hook * float(times)
	var worn: Vector2 = Vector2(tied.x, h * 0.13)
	var half: float = 1.7 * times
	canvas.cable(PackedVector2Array([Vector2(tied.x, -4), worn - Vector2(0, 5)]), half)
	canvas.cable(PackedVector2Array([worn + Vector2(0, 6), tied]), half)
	canvas.cable(PackedVector2Array([worn - Vector2(0, 7), worn + Vector2(0, 8)]), 0.5)
	for side: float in [-1.0, 1.0]:
		var loose: PackedVector2Array = PackedVector2Array(
			[worn - Vector2(0, 6), worn + Vector2(side * 4, -3), worn + Vector2(side * 9, -5)]
		)
		canvas.cable(loose, 0.5)
		loose = PackedVector2Array(
			[worn + Vector2(0, 7), worn + Vector2(side * 4, 4), worn + Vector2(side * 8, 8)]
		)
		canvas.cable(loose, 0.5)
	canvas.glow(worn, 14.0 * times, LAMP, 1.0)
	canvas.sparks(worn, Vector2(0, -1), 5 * times, 13.0 * times)
	canvas.sparks(worn, Vector2(0, 1), 5 * times, 13.0 * times)
	_stand(canvas, frame, him, times)
	if named:
		_name(canvas, Rect2(w * 0.05, h * 0.66, w * 0.9, h * 0.32))


static func _heart(canvas: Canvas, named: bool) -> void:
	var w: float = canvas.wide
	var h: float = canvas.tall
	var upright: bool = h > w
	var times: int = 2 if minf(w, h) > 95.0 else 1
	var deep: Vector2 = Vector2(w * (0.52 if upright else 0.8), h * (0.8 if upright else 0.72))
	var him: Vector2 = deep - Vector2(0, 36.0 * times)
	canvas.rock(
		PackedVector2Array(
			[
				Vector2(-9, h * (0.62 if upright else 0.3)),
				Vector2(deep.x - 34.0 * times, h * (0.6 if upright else 0.26)),
				Vector2(deep.x - 27.0 * times, h * (0.66 if upright else 0.4)),
				Vector2(deep.x - 31.0 * times, h + 9),
				Vector2(-9, h + 9)
			]
		)
	)
	canvas.rock(
		PackedVector2Array(
			[
				Vector2(w + 9, -9),
				Vector2(minf(deep.x + 26.0 * times, w - 3.0), h * 0.3),
				Vector2(minf(deep.x + 30.0 * times, w - 2.0), h + 9),
				Vector2(w + 9, h + 9)
			]
		)
	)
	canvas.lamps.append(Canvas.Lamp.new(deep, h * 0.9, 1.4, ROSE))
	canvas.lamps.append(Canvas.Lamp.new(him, h * 0.6, 0.7, LAMP))
	canvas.light_up()
	canvas.glow(deep, 40.0 * times, ROSE, 1.0)
	var frame: MinerFrames = _miner(MinerPainter.Pose.REEL, MinerRig.Face.STRAIN, Vector2i(0, -1))
	frame.paint()
	var tied: Vector2 = him + frame.hook * float(times)
	canvas.cable(PackedVector2Array([Vector2(tied.x, -4), tied]), 1.4 * times)
	canvas.cable(PackedVector2Array([him + Vector2(-2, 6) * times, deep]), 1.0 * times)
	var flesh: Image = HeartArt.paint(0.95 * times, 0.6)
	canvas.put(flesh, Vector2i(deep) - flesh.get_size() / 2)
	_stand(canvas, frame, him, times)
	if named:
		var room: Rect2 = Rect2(w * 0.035, h * 0.4, deep.x - 29.0 * times - w * 0.05, h * 0.45)
		if upright:
			room = Rect2(w * 0.05, h * 0.05, w * 0.9, h * 0.25)
		_name(canvas, room)


## The name as large as this room allows, a little taller than wide.
static func _name(canvas: Canvas, room: Rect2) -> void:
	var cell: float = room.size.x / Title.width(AIR)
	var high: float = minf(cell * 1.5, room.size.y / 13.4)
	var top: float = room.position.y + maxf((room.size.y - high * 13.0) * 0.5, 0.0)
	Title.paint(canvas, Vector2i(roundi(room.position.x), roundi(top)), Vector2(cell, high), AIR)
