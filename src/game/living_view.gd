class_name LivingView
extends Node2D
## What moves in the Living Rock, drawn over the tiles: holes that close, glands that swell,
## valves, and the heart on the cable. In its chamber it belongs to HeartRoom.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
## The ring of the sling over the middle of the heart, in art pixels.
const RING: float = -31.0
const REACH: Vector2i = Vector2i(16, 12)
const FLESH_DARK: Color = Color("5a1a2c")
const FLESH: Color = Color("b8465c")
const FLESH_LIGHT: Color = Color("f09a9c")
const ACID: Color = Color("cdf04a")
const HEART_BODY: Color = Color("8e1c36")
const HEART: Color = Color("d8283f")
const HEART_LIGHT: Color = Color("ff8a78")
## Seconds the heart takes to draw together, and its size in the chamber.
const LET_GO_SECONDS: float = 0.7
const HOME_SCALE: float = 3.4
const HEART_GLOW: Color = Color(1.0, 0.25, 0.22)

## One open cell in this many has a ceiling that bleeds.
const DRIP_ONE_IN: int = 6
## Seconds from one drop of a ceiling to the next.
const DRIP_SECONDS: float = 3.4
const BLOOD: Color = Color("c22338")

## The cable around the heart: down both sides to the tip, and a belt across.
static var _sling: Array[PackedVector2Array] = [
	PackedVector2Array(
		[Vector2(0, -31), Vector2(-13, -15), Vector2(-16, 0), Vector2(-9, 14), Vector2(3, 23)]
	),
	PackedVector2Array(
		[Vector2(0, -31), Vector2(14, -15), Vector2(16, 0), Vector2(12, 13), Vector2(3, 23)]
	),
	PackedVector2Array([Vector2(-16, -2), Vector2(-7, 3), Vector2(6, 4), Vector2(16, -1)])
]

var sim: MineSim
var view: MineView
var clock: float = 0.0
## 1 right after a beat, fades within the beat. The shader glows with it.
var beat: float = 0.0

var _last_clock: float = 0.0
## The heart that was just taken: 1 at the size of its chamber .. 0 on the cable.
var _let_go: float = 0.0
var _was_carried: bool = false
var _carried_at: float = 0.0
var _hang: Vector2 = Vector2(0.0, 4.0)
## Ceilings that drip near the miner: x and y of the open cell, z how many rows it falls.
var _drips: Array[Vector3i] = []
var _drips_at: float = -10.0


func _ready() -> void:
	HeartArt.prepare(0)


func _exit_tree() -> void:
	HeartArt.finish()


func _draw() -> void:
	if sim == null or view == null:
		return
	beat = move_toward(beat, 0.0, clampf(clock - _last_clock, 0.0, 0.1) * 1.7)
	_last_clock = clock
	var middle: Vector2i = Vector2i((view.camera / CELL).floor())
	if sim.cell.y >= MineWorld.LAYER5_ROW - REACH.y and not Juice.simple_effects:
		_draw_drips(middle)
	for key: int in sim.scars:
		if sim.scars[key] > 0 and _near(middle, MineWorld.cell_of(key)):
			_draw_scar(MineWorld.cell_of(key))
	for gland: Vector2i in sim.glands:
		if _near(middle, gland):
			_draw_gland(gland)
	for valve: Vector2i in sim.valves:
		if _near(middle, valve):
			_draw_valve(valve)
	if view.ride != MineView.NO_RIDE:
		_draw_ride(view.ride * CELL)
	elif sim.carries_heart and not sim.journey.bears_the_heart():
		_draw_carried(view.miner_position() * CELL)
	else:
		_was_carried = false


func _near(middle: Vector2i, cell: Vector2i) -> bool:
	return absi(cell.x - middle.x) <= REACH.x and absi(cell.y - middle.y) <= REACH.y


func _seen(cell: Vector2i) -> float:
	if not MineWorld.in_grid(cell.x, cell.y):
		return 0.0
	var lit: float = float(sim.light.light_at(cell.x, cell.y)) / 255.0
	return clampf(lit + (0.4 if sim.light.is_explored(cell.x, cell.y) else 0.0), 0.0, 1.0)


## Looks for bleeding ceilings now and then: walking the whole screen every frame is a waste.
func _find_drips(middle: Vector2i) -> void:
	_drips_at = clock
	_drips.clear()
	for y: int in range(maxi(middle.y - REACH.y, MineWorld.LIVING_ROW), middle.y + REACH.y):
		for x: int in range(middle.x - REACH.x, middle.x + REACH.x + 1):
			if absi((x * 92837111) ^ (y * 689287499)) % DRIP_ONE_IN > 0:
				continue
			if not MineWorld.in_grid(x, y) or sim.world.is_solid(x, y):
				continue
			if not sim.world.is_solid(x, y - 1):
				continue
			var rows: int = 1
			while rows < 9 and not sim.world.is_solid(x, y + rows):
				rows += 1
			_drips.append(Vector3i(x, y, rows))


## A drop swells on the ceiling, falls and breaks on the floor. It hangs still with reduced
## motion.
func _draw_drips(middle: Vector2i) -> void:
	if clock - _drips_at > 0.4 or clock < _drips_at:
		_find_drips(middle)
	for drip: Vector3i in _drips:
		var seen: float = _seen(Vector2i(drip.x, drip.y))
		if seen < 0.1:
			continue
		var offset: float = float(absi(drip.x * 37 + drip.y * 91) % 100) * 0.01
		var age: float = fposmod(clock + offset * DRIP_SECONDS, DRIP_SECONDS)
		if Juice.reduced_motion:
			age = 0.9
		var foot: Vector2 = Vector2(float(drip.x) * CELL + 3.0 + offset * 10.0, drip.y * CELL + 1.0)
		# What drips is what runs in the vessels of the bed: blood, nectar, light, honey.
		var bed: int = sim.world.beds().at(drip.x, drip.y)
		var blood: Color = Color(BedTable.dye_of(bed, 0), 1.0) if BedTable.is_living(bed) else BLOOD
		var bright: Color = blood.lightened(0.45)
		var tone: Color = blood.darkened(0.55 * (1.0 - seen))
		# The wet stain it comes from.
		_pixel(foot + Vector2(-2.0, 0.0) * ART, Vector2(5.0, 1.0), tone)
		_pixel(foot + Vector2(-1.0, 1.0) * ART, Vector2(3.0, 1.0), tone.darkened(0.15))
		var swell: float = clampf(age / 1.6, 0.0, 1.0)
		_pixel(foot + Vector2(0.0, 2.0) * ART, Vector2(1.0, 1.0 + roundf(swell * 3.0)), tone)
		var tall: float = float(drip.z) * CELL - 3.0
		var fall: float = maxf(age - 1.6, 0.0)
		var dropped: float = 120.0 * fall * fall
		if fall > 0.0 and dropped < tall:
			_pixel(foot + Vector2(0.0, dropped + 2.0), Vector2(1.0, 3.0), tone)
			_pixel(foot + Vector2(0.0, dropped + 2.0), Vector2(1.0, 1.0), bright)
		var since: float = fall - sqrt(tall / 120.0)
		if since > 0.0 and since < 0.35:
			var wide: float = 1.0 + since * 14.0
			for side: float in [-1.0, 1.0]:
				var spot: Vector2 = Vector2(side * wide, tall - sin(since / 0.35 * PI) * 3.0)
				_pixel(foot + spot, Vector2(1.0, 1.0), bright)
			_pixel(foot + Vector2(-2.0 * ART, tall + 1.0), Vector2(5.0, 1.0), tone)


## A block of art pixels, on their grid.
func _pixel(at: Vector2, block: Vector2, color: Color) -> void:
	draw_rect(Rect2((at / ART).round() * ART, block * ART), color)


## Flesh that creeps in from the walls of a hole, further with every beat.
func _draw_scar(cell: Vector2i) -> void:
	var seen: float = _seen(cell)
	if seen < 0.05:
		return
	var origin: Vector2 = Vector2(cell) * CELL
	var grown: float = MineLiving.closing(sim, cell.x, cell.y) * 8.5 + beat * 0.8
	var dark: Color = FLESH_DARK.darkened(0.4 * (1.0 - seen))
	var light: Color = FLESH.darkened(0.5 * (1.0 - seen))
	for side: int in 4:
		var dir: Vector2i = MineSim.DIRS[side]
		if not sim.world.is_solid(cell.x + dir.x, cell.y + dir.y):
			continue
		var along: Vector2 = Vector2(dir).orthogonal()
		var wall: Vector2 = origin + Vector2(8.0, 8.0) + Vector2(dir) * 8.0
		for lump: int in 4:
			var spot: float = -6.0 + float(lump) * 4.0
			var size: float = grown * (0.75 + 0.35 * sin(float(lump * 5 + cell.x * 3 + cell.y)))
			var tip: Vector2 = wall + along * spot - Vector2(dir) * size * 0.55
			draw_circle(tip, size * 0.5 + 1.2, dark)
			draw_circle(tip - Vector2(0.4, 0.4), size * 0.38 + 0.5, light)


## A gland that feels the cable swells, glows and shakes before it bursts.
func _draw_gland(gland: Vector2i) -> void:
	var felt: int = sim.swell.get(MineWorld.index(gland.x, gland.y), 0)
	var swollen: float = float(felt) / float(MineLiving.SWELL_FULL)
	var center: Vector2 = (Vector2(gland) + Vector2(0.5, 0.5)) * CELL
	var breath: float = 0.5 + 0.5 * sin(clock * (2.0 + swollen * 14.0) + float(gland.x))
	LampGlow.draw(self, center, 16.0 + 14.0 * swollen, Color(ACID, 0.14 + 0.4 * swollen * breath))
	if swollen <= 0.02:
		return
	if swollen > 0.5 and not Juice.reduced_motion:
		center += Vector2(sin(clock * 61.0), cos(clock * 53.0)) * (swollen - 0.4) * 1.4
	var radius: float = 6.5 + 5.0 * swollen + breath * 0.6
	draw_circle(center, radius + 1.0, Color("2f4210"))
	draw_circle(center, radius, Color("7a9a24").lerp(ACID, swollen))
	draw_circle(center - Vector2(radius, radius) * 0.28, radius * 0.34, Color("f6ffc4"))
	draw_arc(
		center, radius + 2.6, -PI * 0.5, -PI * 0.5 + TAU * swollen, 24, Color("ff5340"), 1.3, true
	)


## Two flaps of muscle. Open they lie at the wall, shut they meet in the middle.
func _draw_valve(valve: Vector2i) -> void:
	var seen: float = maxf(_seen(valve), 0.25)
	var phase: int = MineLiving.valve_phase(sim, valve)
	var shut: float = 0.28
	if phase == 1:
		shut = 0.36 + 0.07 * sin(clock * 22.0)
	elif phase == 2:
		shut = 1.0
	var origin: Vector2 = Vector2(valve) * CELL
	var dark: Color = FLESH_DARK.darkened(0.5 * (1.0 - seen))
	var body: Color = (FLESH if phase == 0 else HEART).darkened(0.45 * (1.0 - seen))
	var rim: Color = FLESH_LIGHT.darkened(0.4 * (1.0 - seen))
	for side: float in [-1.0, 1.0]:
		var wall: float = 0.0 if side < 0.0 else CELL
		var tip: Vector2 = origin + Vector2(wall - side * 8.4 * shut, 8.0 + 3.0 * (1.0 - shut))
		var flap: PackedVector2Array = PackedVector2Array(
			[
				origin + Vector2(wall, 1.0),
				origin + Vector2(wall - side * 5.0 * shut, 3.5),
				tip,
				origin + Vector2(wall - side * 4.0 * shut, 12.5),
				origin + Vector2(wall, 15.0)
			]
		)
		draw_colored_polygon(flap, body)
		flap.append(flap[0])
		draw_polyline(flap, dark, 1.2, true)
		draw_line(flap[1], tip, rim, 1.0, true)
	if phase > 0:
		var alarm: float = 0.35 if phase == 1 else 0.55
		LampGlow.draw(self, origin + Vector2(8.0, 8.0), 18.0, Color(1.0, 0.3, 0.3, alarm * seen))


## It hangs under him on a strand of its own. With rock under his boots it lies at his side.
func _draw_carried(at: Vector2) -> void:
	var below: bool = sim.world.is_solid(sim.cell.x, sim.cell.y + 1)
	var wanted: Vector2 = Vector2(-14.0 * view.actors.miner.flip, 1.0)
	var under: Vector2 = wanted if below else Vector2(0.0, 22.0)
	_hang = _hang.lerp(HeartPlay.hang(sim, clock, under), 0.12)
	var knot: Vector2 = Vector2(0.0, 2.0)
	if not _was_carried:
		_was_carried = true
		_let_go = 0.0 if Juice.reduced_motion else 1.0
	_let_go = move_toward(_let_go, 0.0, clampf(clock - _carried_at, 0.0, 0.1) / LET_GO_SECONDS)
	_carried_at = clock
	if _let_go > 0.0:
		# Out of its vessels it draws together to what one cable can hold.
		var size: float = lerpf(1.0, HOME_SCALE, _let_go * _let_go)
		draw_set_transform(at + _hang, 0.0, Vector2(size, size))
		_draw_heart(Vector2.ZERO, HeartArt.Size.SMALL, false, size)
		draw_set_transform(Vector2.ZERO)
		return
	HeartPlay.draw(self, sim, at + _hang, clock)
	var tie: Vector2 = Vector2(0.0, -15.0 if _hang.y > 0.0 else 13.0)
	_strand(at, [knot, _hang / ART + tie], MineActors.cable_color(sim.cable))
	_draw_heart(at + _hang, HeartArt.Size.SMALL, false)


## The heart on its way up the lift shaft, in a sling on the cable.
func _draw_ride(at: Vector2) -> void:
	var top: float = SurfaceView.MOUTH.y + SurfaceView.HUB.y * ART
	var points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var base: Color = MineActors.cable_color(sim.cable)
	var ring: float = at.y + RING * ART
	var from: float = maxf(top, ring - 190.0)
	var steps: int = maxi(int((ring - from) / 6.0), 1)
	for step: int in steps + 1:
		points.append(Vector2(at.x, lerpf(from, ring, float(step) / float(steps))))
		colors.append(base.lerp(HEART_LIGHT, 0.3 * float(step) / float(steps) + 0.2 * beat))
	if ring > from:
		RopePainter.paint(self, sim.cable, points, colors, 0.0)
	_draw_heart(at, HeartArt.Size.LARGE, true)


func _glow_tone() -> Color:
	var heart: int = MineHeart.kind(sim)
	return HEART_GLOW if heart == NatureTable.PLAIN else HeartTable.COLORS[heart]


func _draw_heart(at: Vector2, size: HeartArt.Size, slung: bool, zoom: float = 1.0) -> void:
	var reach: float = HeartArt.SCALES[size]
	LampGlow.draw(self, at, 56.0 * reach, Color(_glow_tone(), 0.28 + 0.35 * beat))
	LampGlow.draw(self, at, 22.0 * reach, Color(1.0, 0.6, 0.4, 0.2 + 0.4 * beat))
	var picture: Texture2D = HeartArt.picture(size, beat)
	var corner: Vector2 = ((at / ART) - picture.get_size() * 0.5).round()
	if zoom > 1.0:
		draw_texture_rect(picture, Rect2(corner * ART, picture.get_size() * ART), false)
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(ART, ART))
	draw_texture(picture, corner)
	draw_set_transform(Vector2.ZERO)
	if slung:
		_draw_sling(at)


## Two loops of the cable around the heart that meet in a ring over it: the cable carries
## it, and it shows.
func _draw_sling(at: Vector2) -> void:
	var color: Color = MineActors.cable_color(sim.cable)
	var ring: Vector2 = Vector2(0.0, RING)
	for loop: PackedVector2Array in _sling:
		_strand(at, loop, color)
	_block(at + ring * ART, 3.0, PixelCanvas.OUTLINE)
	_block(at + ring * ART, 2.0, Color("ffd66b"))
	_block(at + ring * ART, 1.0, PixelCanvas.OUTLINE)


## A piece of cable one pixel thick that bends smoothly through the points.
func _strand(at: Vector2, line: PackedVector2Array, color: Color) -> void:
	for part: int in line.size() - 1:
		var long: int = maxi(int(line[part].distance_to(line[part + 1])), 1)
		var before: Vector2 = line[maxi(part - 1, 0)]
		var after: Vector2 = line[mini(part + 2, line.size() - 1)]
		for step: int in long:
			var spot: Vector2 = line[part].cubic_interpolate(
				line[part + 1], before, after, float(step) / float(long)
			)
			var place: Vector2 = ((at / ART) + spot).round() * ART
			draw_rect(Rect2(place, Vector2(2.0, 2.0) * ART), PixelCanvas.OUTLINE)
			var lay: Color = color if step % 3 > 0 else color.darkened(0.35)
			draw_rect(Rect2(place, Vector2(ART, 2.0 * ART if step % 2 == 0 else ART)), lay)


func _block(at: Vector2, half: float, color: Color) -> void:
	var corner: Vector2 = ((at / ART) - Vector2(half, half)).round() * ART
	draw_rect(Rect2(corner, Vector2(half, half) * 2.0 * ART), color)
