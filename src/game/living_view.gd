class_name LivingView
extends Node2D
## What moves in the Living Rock, drawn over the tiles: holes that close, glands that swell,
## valves, and the heart, in its chamber or on the cable.

const CELL: float = 16.0
const REACH: Vector2i = Vector2i(16, 12)
const FLESH_DARK: Color = Color("5a1a2c")
const FLESH: Color = Color("b8465c")
const FLESH_LIGHT: Color = Color("f09a9c")
const ACID: Color = Color("cdf04a")
const HEART_DARK: Color = Color("6b0f26")
const HEART: Color = Color("d8283f")
const HEART_LIGHT: Color = Color("ff8a78")
const HEART_ITEM: int = RoomTable.Item.HEART
const HEART_GLOW: Color = Color(1.0, 0.25, 0.22)

var sim: MineSim
var view: MineView
var clock: float = 0.0
## 1 right after a beat, fades within the beat. The shader glows with it.
var beat: float = 0.0

var _last_clock: float = 0.0
var _hang: Vector2 = Vector2(0.0, 4.0)


func _draw() -> void:
	if sim == null or view == null:
		return
	beat = move_toward(beat, 0.0, clampf(clock - _last_clock, 0.0, 0.1) * 1.7)
	_last_clock = clock
	var middle: Vector2i = Vector2i((view.camera / CELL).floor())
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
	elif sim.carries_heart:
		# It hangs under him. With rock under his boots it lies at his side.
		var below: bool = sim.world.is_solid(sim.cell.x, sim.cell.y + 1)
		var wanted: Vector2 = Vector2(-13.0 * view.actors.miner.flip, 1.0)
		_hang = _hang.lerp(wanted if below else Vector2(0.0, 19.0), 0.12)
		_draw_heart(view.miner_position() * CELL + _hang, 0.82)
	elif sim.items.get(MineWorld.index(sim.heart_home.x, sim.heart_home.y), -1) == HEART_ITEM:
		if _near(middle, sim.heart_home):
			_draw_home()


func _near(middle: Vector2i, cell: Vector2i) -> bool:
	return absi(cell.x - middle.x) <= REACH.x and absi(cell.y - middle.y) <= REACH.y


func _seen(cell: Vector2i) -> float:
	if not MineWorld.in_grid(cell.x, cell.y):
		return 0.0
	var lit: float = float(sim.light.light_at(cell.x, cell.y)) / 255.0
	return clampf(lit + (0.4 if sim.light.is_explored(cell.x, cell.y) else 0.0), 0.0, 1.0)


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


## The heart on its way up, on one straight cable from the tower to the winch below.
func _draw_ride(at: Vector2) -> void:
	var top: Vector2 = Vector2(at.x, -3.2 * CELL)
	var bottom: Vector2 = Vector2(at.x, float(sim.anchor.y) * CELL)
	for ring: int in 3:
		var trail: Color = Color(HEART_GLOW, 0.05 + 0.05 * beat)
		draw_line(at, at + Vector2(0.0, 90.0 - 24.0 * float(ring)), trail, 5.0 + 7.0 * float(ring))
	draw_line(at, bottom, Color(HEART_DARK, 0.5), 1.2, true)
	var points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var base: Color = MineActors.cable_color(sim.cable)
	var from: float = maxf(top.y, at.y - 330.0)
	for step: int in 56:
		points.append(Vector2(at.x, lerpf(from, at.y - 11.0, float(step) / 55.0)))
		colors.append(base.lerp(HEART_LIGHT, float(step) / 80.0 + 0.2 * beat))
	if at.y - 11.0 > from:
		RopePainter.paint(self, sim.cable, points, colors, 0.0)
	_draw_heart(at, 1.25)


## The heart on the floor of its chamber, hanging in its vessels.
func _draw_home() -> void:
	var at: Vector2 = (Vector2(sim.heart_home) + Vector2(0.5, 0.5)) * CELL + Vector2(0.0, -4.0)
	for vessel: int in 6:
		var lean: float = float(vessel) - 2.5
		var from: Vector2 = at + Vector2(lean * 2.4, -7.0)
		var to: Vector2 = at + Vector2(lean * 19.0, -74.0 - absf(lean) * 3.0)
		var last: Vector2 = from
		for step: int in range(1, 9):
			var t: float = float(step) / 8.0
			var next: Vector2 = from.lerp(to, t)
			next.x += sin(t * 5.0 + float(vessel) + clock * 0.7) * 3.0 * t
			draw_line(last, next, HEART_DARK, 3.4 - 1.6 * t, true)
			draw_line(last, next, HEART.darkened(0.25), 1.8 - t, true)
			last = next
	_draw_heart(at, 1.15)


func _draw_heart(at: Vector2, size: float) -> void:
	var swell: float = 1.0 + 0.16 * beat + 0.03 * sin(clock * 3.0)
	var scale_now: float = size * swell
	LampGlow.draw(self, at, 58.0 * size, Color(HEART_GLOW, 0.3 + 0.35 * beat))
	LampGlow.draw(self, at, 24.0 * size, Color(1.0, 0.6, 0.4, 0.25 + 0.4 * beat))
	var parts: Array[Vector3] = [
		Vector3(-4.0, -3.0, 6.4),
		Vector3(4.2, -2.6, 5.8),
		Vector3(0.4, 2.2, 6.8),
		Vector3(1.0, 6.6, 4.4),
		Vector3(1.6, 9.4, 2.4)
	]
	for part: Vector3 in parts:
		draw_circle(
			at + Vector2(part.x, part.y) * scale_now, (part.z + 1.1) * scale_now, HEART_DARK
		)
	var body: Color = HEART.lerp(HEART_LIGHT, 0.45 * beat)
	for part: Vector3 in parts:
		draw_circle(at + Vector2(part.x, part.y) * scale_now, part.z * scale_now, body)
	for part: Vector3 in parts.slice(0, 2):
		var shine: Vector2 = at + Vector2(part.x - 1.8, part.y - 1.8) * scale_now
		draw_circle(shine, part.z * 0.36 * scale_now, HEART_LIGHT)
	for vein: int in 3:
		var from: Vector2 = at + Vector2(float(vein) * 3.4 - 3.6, -3.0) * scale_now
		var to: Vector2 = at + Vector2(float(vein) * 1.6 - 0.6, 7.0) * scale_now
		draw_line(from, from.lerp(to, 0.5) + Vector2(1.2, 0.0), HEART_DARK, 0.9, true)
		draw_line(from.lerp(to, 0.5) + Vector2(1.2, 0.0), to, HEART_DARK, 0.7, true)
	for stem: float in [-3.0, 0.6, 3.8]:
		var root: Vector2 = at + Vector2(stem, -7.5) * scale_now
		draw_line(root, root + Vector2(stem * 0.3, -4.5) * scale_now, HEART_DARK, 3.6, true)
		draw_line(root, root + Vector2(stem * 0.3, -4.0) * scale_now, body, 2.0, true)
