class_name MineProps
extends Node2D
## What stands, lies and flows in the mine behind the miner: water, lava, steam, the items
## of the set pieces, the lower winch, the broken cable end and the air of each layer
## (dust, drips, embers).

const CELL: float = 16.0
const ART: float = MinerPainter.ART
## Cells around the camera that are drawn.
const REACH: Vector2i = Vector2i(16, 12)
const MOTES: int = 46
const WATER: Color = Color("2f86b8")
const WATER_TOP: Color = Color("8fe3ff")
const LAVA: Color = Color("ff7a1e")
const LAVA_HOT: Color = Color("ffe08a")
const STEAM: Color = Color("e6eef2")
const METAL: Color = Color("c3ccd6")
const METAL_DARK: Color = Color("57616c")
const WOOD: Color = Color("6b4426")
const BRASS: Color = Color("e0b43c")

var sim: MineSim
var view: MineView
var clock: float = 0.0


func _draw() -> void:
	if sim == null or view == null:
		return
	var middle: Vector2i = Vector2i((view.camera / CELL).floor())
	for number: int in MineWorld.STATIONS.size():
		_draw_station(number)
	_draw_items(middle)
	_draw_water(middle)
	_draw_lava(middle)
	_draw_vents(middle)
	_draw_stump()
	_draw_motes()


func _seen(key: int) -> float:
	var lit: float = float(sim.light.lit[key]) / 255.0
	return clampf(lit + (0.45 if sim.light.explored[key] == 1 else 0.0), 0.0, 1.0)


func _near(middle: Vector2i, cell: Vector2i) -> bool:
	return absi(cell.x - middle.x) <= REACH.x and absi(cell.y - middle.y) <= REACH.y


func _draw_water(middle: Vector2i) -> void:
	for key: int in sim.water:
		var cell: Vector2i = MineWorld.cell_of(key)
		if not _near(middle, cell):
			continue
		var at: Vector2 = Vector2(cell) * CELL
		var below: int = key + MineWorld.WIDTH
		if not sim.world.is_solid(cell.x, cell.y + 1) and not sim.water.has(below):
			_draw_stream(at, _seen(key))
			continue
		var top: float = 0.0
		var surface: bool = not sim.water.has(key - MineWorld.WIDTH)
		surface = surface and not sim.world.is_solid(cell.x, cell.y - 1)
		if surface:
			top = 4.0 + sin(clock * 2.0 + float(cell.x) * 1.1)
		# Shaded from corner to corner, so a pool is one body and not a row of boxes.
		var corners: PackedVector2Array = PackedVector2Array(
			[
				at + Vector2(0.0, top),
				at + Vector2(CELL, top),
				at + Vector2(CELL, CELL),
				at + Vector2(0.0, CELL)
			]
		)
		var colors: PackedColorArray = PackedColorArray(
			[
				_water_color(cell),
				_water_color(cell + Vector2i(1, 0)),
				_water_color(cell + Vector2i(1, 1)),
				_water_color(cell + Vector2i(0, 1))
			]
		)
		draw_polygon(corners, colors)
		if surface:
			var line: Color = WATER_TOP.darkened(0.6 * (1.0 - _seen(key)))
			draw_rect(Rect2(at + Vector2(0.0, top), Vector2(CELL, 1.0)), line)
			draw_rect(Rect2(at + Vector2(0.0, top + 1.0), Vector2(CELL, 1.5)), Color(line, 0.3))
		var glint: float = fposmod(clock * 4.0 + float(key % 13) * 3.0, 22.0)
		if glint < CELL - 3.0:
			draw_rect(Rect2(at + Vector2(glint, 9.0), Vector2(3.0, 1.0)), Color(1, 1, 1, 0.12))


## The color of the water at the upper left corner of a cell, from the four cells around it.
func _water_color(corner: Vector2i) -> Color:
	var light: float = 0.0
	var deep: float = 0.0
	for side: Vector2i in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
		var cell: Vector2i = corner + side
		if not MineWorld.in_grid(cell.x, cell.y):
			continue
		var key: int = MineWorld.index(cell.x, cell.y)
		light = maxf(light, _seen(key))
		deep += 0.25 if sim.water.has(key) else 0.0
	var color: Color = WATER.darkened(0.15 + 0.5 * (1.0 - light))
	color.a = lerpf(0.5, 0.72, deep)
	return color


## Water on its way down: a few thin threads instead of a block.
func _draw_stream(at: Vector2, light: float) -> void:
	var color: Color = WATER_TOP.darkened(0.2 + 0.5 * (1.0 - light))
	for thread: int in 4:
		var x: float = 2.0 + float(thread) * 3.6
		var shift: float = fposmod(clock * 46.0 + float(thread) * 5.0, 6.0)
		draw_rect(Rect2(at + Vector2(x, 0.0), Vector2(1.6, CELL)), Color(color, 0.4))
		for drop: int in 3:
			var y: float = fposmod(shift + float(drop) * 6.0, CELL - 3.0)
			draw_rect(Rect2(at + Vector2(x, y), Vector2(1.2, 3.0)), Color(color, 0.75))


func _draw_lava(middle: Vector2i) -> void:
	for key: int in sim.lava:
		var cell: Vector2i = MineWorld.cell_of(key)
		if not _near(middle, cell):
			continue
		var at: Vector2 = Vector2(cell) * CELL
		# It darkens while it sets, so the moment it turns to rock can be read.
		var life: float = clampf(float(sim.lava[key]) / float(MineFluids.LAVA_TICKS), 0.0, 1.0)
		var body: Color = Color("4a1a10").lerp(Color.WHITE, clampf(life * 1.6, 0.0, 1.0))
		var open_above: bool = not sim.lava.has(key - MineWorld.WIDTH)
		open_above = open_above and not sim.world.is_solid(cell.x, cell.y - 1)
		LampGlow.draw(self, at + Vector2(8.0, 6.0), 34.0, Color(1.0, 0.42, 0.1, 0.34 * life))
		var picture: ImageTexture = LavaArt.frame(clock, 0)
		if not open_above:
			draw_texture_rect(picture, Rect2(at, Vector2(CELL, CELL)), false, body)
			continue
		# The surface heaves in steps of a few art pixels, with a white hot skin on it.
		var step: float = CELL / 7.0
		for column: int in 7:
			var x: float = at.x + float(column) * step
			var wave: float = sin(clock * 1.7 + x * 0.16) + 0.6 * sin(clock * 2.9 + x * 0.41)
			var top: float = roundf((3.4 + wave * 0.9) / ART) * ART
			var source: Rect2 = Rect2(float(column) * 4.0, top / ART, 4.0, 28.0 - top / ART)
			var place: Rect2 = Rect2(x, at.y + top, step, CELL - top)
			draw_texture_rect_region(picture, place, source, body)
			draw_rect(Rect2(x, at.y + top, step, ART), Color(LAVA_HOT, life))
			draw_rect(Rect2(x, at.y + top + ART, step, ART), Color(LAVA, life))
		for ember: int in 3:
			var age: float = fposmod(clock * 0.5 + float((key * 7 + ember * 31) % 19) / 19.0, 1.0)
			var x: float = 2.0 + float((key * 5 + ember * 11) % 12) + sin(age * 7.0) * 1.5
			var spot: Vector2 = ((at + Vector2(x, 3.0 - age * 20.0)) / ART).floor() * ART
			draw_rect(Rect2(spot, Vector2(ART, ART)), Color(LAVA_HOT, (1.0 - age) * life))


func _draw_vents(middle: Vector2i) -> void:
	for vent: Vector2i in sim.vents:
		if not _near(middle, vent) or sim.world.tile(vent.x, vent.y) != Tiles.VENT:
			continue
		var phase: int = MineFluids.vent_phase(sim, vent)
		if phase == 0:
			continue
		var center: Vector2 = (Vector2(vent) + Vector2(0.5, 0.5)) * CELL
		for dir: Vector2i in MineSim.DIRS:
			if sim.world.is_solid(vent.x + dir.x, vent.y + dir.y):
				continue
			if phase == 1:
				_draw_puffs(center, Vector2(dir), 1.1, 5, 0.5)
				continue
			var reach: int = 0
			while reach < MineFluids.VENT_REACH:
				var next: Vector2i = vent + dir * (reach + 1)
				if sim.world.is_solid(next.x, next.y):
					break
				reach += 1
			_draw_puffs(center, Vector2(dir), float(reach), 8 + reach * 5, 0.75)


func _draw_puffs(center: Vector2, dir: Vector2, cells: float, count: int, strength: float) -> void:
	var side: Vector2 = dir.orthogonal()
	for puff: int in count:
		var t: float = fposmod(float(puff) / float(count) + clock * 1.9, 1.0)
		var sway: float = sin(float(puff) * 2.4 + clock * 5.0) * (1.5 + 5.0 * t)
		var at: Vector2 = center + dir * (8.0 + t * cells * CELL) + side * sway
		var color: Color = STEAM
		color.a = strength * (1.0 - t * 0.75)
		LampGlow.draw(self, at, 5.0 + 7.5 * t, color)


func _draw_items(middle: Vector2i) -> void:
	for key: int in sim.items:
		var cell: Vector2i = MineWorld.cell_of(key)
		if not _near(middle, cell):
			continue
		var seen: float = _seen(key)
		if seen < 0.05 or sim.items[key] == RoomTable.Item.HEART:
			continue
		var at: Vector2 = Vector2(cell) * CELL + Vector2(8.0, 15.0)
		LampGlow.draw(self, at - Vector2(0.0, 5.0), 13.0, Color(1.0, 0.85, 0.5, 0.25 * seen))
		_draw_item(sim.items[key], at, 0.6 * (1.0 - seen))
		var blink: float = maxf(sin(clock * 3.0 + float(cell.x)), 0.0)
		draw_rect(Rect2(at + Vector2(3.0, -11.0), Vector2(1.0, 1.0)), Color(1, 1, 1, blink * seen))


## at is the middle of the floor under the item.
func _draw_item(item: int, at: Vector2, dark: float) -> void:
	match item:
		RoomTable.Item.AIR:
			_box(at, -3.0, -9.0, 6.0, 9.0, Color("3f9fd0").darkened(dark))
			_box(at, -3.0, -9.0, 2.0, 9.0, Color("8fdcff").darkened(dark))
			_box(at, -3.0, -5.0, 6.0, 1.0, Color("e9f7ff").darkened(dark))
			_box(at, -1.0, -11.0, 2.0, 2.0, METAL.darkened(dark))
		RoomTable.Item.SPARE_CABLE:
			_box(at, -6.0, -8.0, 2.0, 8.0, WOOD.darkened(dark))
			_box(at, 4.0, -8.0, 2.0, 8.0, WOOD.darkened(dark))
			_box(at, -4.0, -7.0, 8.0, 6.0, MineActors.ROPE_SLACK.darkened(dark + 0.15))
			for turn: int in 4:
				_box(at, -4.0 + float(turn) * 2.0, -7.0, 1.0, 6.0, Color("4f9a8b").darkened(dark))
		RoomTable.Item.DYNAMITE:
			for stick: int in 3:
				var red: Color = Color("d8383c") if stick != 1 else Color("a8262b")
				_box(at, -4.0 + float(stick) * 3.0, -7.0, 2.0, 7.0, red.darkened(dark))
			_box(at, -4.0, -4.0, 8.0, 1.0, Color("d9c9a3").darkened(dark))
			_box(at, 0.0, -10.0, 1.0, 3.0, Color("d9c9a3").darkened(dark))
		RoomTable.Item.PITONS:
			for pin: int in 2:
				var x: float = -5.0 + float(pin) * 6.0
				_box(at, x, -9.0, 5.0, 2.0, BRASS.darkened(dark))
				_box(at, x + 2.0, -7.0, 1.0, 7.0, METAL.darkened(dark))
		RoomTable.Item.PATCH:
			# A drum of new cable on a splicing bench.
			_box(at, -8.0, -4.0, 16.0, 2.0, WOOD.darkened(dark))
			_box(at, -7.0, -2.0, 2.0, 2.0, WOOD.darkened(dark + 0.2))
			_box(at, 5.0, -2.0, 2.0, 2.0, WOOD.darkened(dark + 0.2))
			_box(at, -4.0, -11.0, 8.0, 7.0, MineActors.cable_color(sim.cable).darkened(dark))
			for turn: int in 3:
				_box(at, -3.0 + float(turn) * 3.0, -11.0, 1.0, 7.0, METAL_DARK.darkened(dark))
		RoomTable.Item.STRONGBOX:
			_box(at, -6.0, -8.0, 12.0, 8.0, METAL_DARK.darkened(dark))
			_box(at, -6.0, -8.0, 12.0, 2.0, METAL.darkened(dark))
			_box(at, -5.0, -5.0, 10.0, 1.0, BRASS.darkened(dark))
			_box(at, -1.0, -6.0, 3.0, 3.0, BRASS.darkened(dark))


func _box(at: Vector2, x: float, y: float, width: float, height: float, color: Color) -> void:
	draw_rect(Rect2(at + Vector2(x, y), Vector2(width, height)), color)


## The old winch of a lower hall: dark until the first miner gets there.
func _draw_station(number: int) -> void:
	var place: Vector2i = MineWorld.STATIONS[number]
	if absf(view.camera.y / CELL - float(place.y)) > 16.0:
		return
	var runs: bool = sim.stations > number
	var at: Vector2 = (Vector2(place) + Vector2(0.5, 1.0)) * CELL
	var dark: float = 0.0 if runs else 0.55
	if runs:
		LampGlow.draw(self, at + Vector2(0.0, -22.0), 62.0, Color(1.0, 0.75, 0.4, 0.3))
	for side: float in [-1.0, 1.0]:
		_box(at, side * 20.0 - 2.0, -38.0, 4.0, 38.0, WOOD.darkened(dark))
		_box(at, side * 20.0 - 2.0, -38.0, 1.0, 38.0, WOOD.lightened(0.2).darkened(dark))
		_box(at, side * 20.0 - 4.0, -2.0, 8.0, 2.0, METAL_DARK.darkened(dark))
	_box(at, -25.0, -42.0, 50.0, 4.0, WOOD.lightened(0.08).darkened(dark))
	_box(at, -25.0, -42.0, 50.0, 1.0, WOOD.lightened(0.3).darkened(dark))
	var hub: Vector2 = at + Vector2(0.0, -33.0)
	draw_circle(hub, 7.0, METAL_DARK.darkened(dark))
	draw_circle(hub, 5.0, MineActors.cable_color(sim.cable).darkened(dark + 0.2))
	draw_circle(hub, 2.0, METAL.darkened(dark))
	var turn: float = clock * 5.0 if sim.reeling and sim.anchor == place else 0.4
	for spoke: int in 4:
		var arm: Vector2 = Vector2.RIGHT.rotated(turn + float(spoke) * TAU / 4.0)
		draw_line(hub, hub + arm * 7.0, METAL.darkened(dark), 1.0)
	if sim.anchor == place and not sim.cable_cut and not MineActors.runs_off_the_drum(sim):
		# From the drum down to where the line of the sim begins.
		var start: Vector2 = (Vector2(place) + Vector2(0.5, 0.5)) * CELL
		draw_line(hub, start, Color(0.02, 0.02, 0.03, 0.8), 2.2, true)
		draw_line(hub, start, MineActors.cable_color(sim.cable), 1.1, true)
	for side: float in [-1.0, 1.0]:
		var lamp: Vector2 = at + Vector2(side * 14.0, -36.0)
		_box(lamp, -1.0, -2.0, 3.0, 2.0, METAL_DARK.darkened(dark))
		var glow: Color = MineActors.LAMP if runs else Color("3a302a")
		_box(lamp, -1.0, 0.0, 3.0, 3.0, glow)
		if runs:
			LampGlow.draw(self, lamp + Vector2(0.5, 1.5), 12.0, Color(1.0, 0.85, 0.5, 0.5))


## The end that is left hanging after a cut, when it can be tied again.
func _draw_stump() -> void:
	if sim.stump == null or view.moments.holds_stump():
		return
	var line: PackedVector2Array = sim.stump.polyline()
	for at: int in line.size():
		line[at] *= CELL
	if line.size() < 2:
		return
	var color: Color = MineActors.cable_color(sim.cable)
	draw_polyline(line, Color(0.02, 0.02, 0.03, 0.8), 2.3, true)
	draw_polyline(line, color, 1.15, true)
	var tip: Vector2 = line[line.size() - 1]
	var pulse: float = 0.5 + 0.5 * sin(clock * 5.0)
	draw_circle(tip, 5.0 + 2.0 * pulse, Color(color, 0.14 + 0.12 * pulse))
	for strand: int in 3:
		var sway: float = sin(clock * 3.0 + float(strand)) * 1.2
		draw_line(tip, tip + Vector2(float(strand - 1) * 2.0 + sway, 4.0), color, 0.7)


## Dust under the meadow, drips in the shale, embers in the Kiln. Positions come from the
## clock alone, so nothing is stored.
func _draw_motes() -> void:
	var layer: int = MineWorld.layer_of(sim.cell.y) if sim.cell.y >= 0 else 0
	if layer == 0 or Juice.reduced_motion:
		return
	var span: Vector2 = Vector2(300.0, 180.0)
	for mote: int in MOTES:
		var base: Vector2 = Vector2(
			float((mote * 7919) % 997) / 997.0, float((mote * 6007) % 991) / 991.0
		)
		var speed: float = 0.6 + float(mote % 5) * 0.25
		var drift: Vector2 = Vector2(sin(clock * 0.4 * speed + float(mote)) * 6.0, 0.0)
		var length: float = 1.0
		match layer:
			1:
				drift.y = clock * 2.0 * speed
			2:
				drift = Vector2(0.0, clock * 95.0 * speed)
				length = 4.0
			5:
				# Spores that float up and sway.
				drift.y = -clock * 5.0 * speed
				drift.x *= 2.6
			4:
				# Iron dust on its way along the field.
				drift = Vector2(clock * 9.0 * speed, sin(clock * 0.7 * speed + float(mote)) * 9.0)
			_:
				drift.y = -clock * 11.0 * speed
				drift.x *= 2.0
		var at: Vector2 = base * span + drift - view.camera
		at = Vector2(fposmod(at.x, span.x), fposmod(at.y, span.y)) + view.camera - span * 0.5
		var cell: Vector2i = Vector2i((at / CELL).floor())
		if not MineWorld.in_grid(cell.x, cell.y) or sim.world.is_solid(cell.x, cell.y):
			continue
		var lit: float = _seen(MineWorld.index(cell.x, cell.y))
		match layer:
			1:
				draw_rect(Rect2(at.floor(), Vector2.ONE), Color(1.0, 0.85, 0.6, 0.28 * lit))
			2:
				if mote % 3 == 0:
					var drop: Rect2 = Rect2(at.floor(), Vector2(1.0, length))
					draw_rect(drop, Color(0.6, 0.9, 1.0, 0.4 * lit))
			5:
				var pulse: float = 0.5 + 0.5 * sin(clock * 1.4 * speed + float(mote))
				var spore: Color = Color(1.0, 0.66, 0.72, (0.12 + 0.3 * pulse) * lit)
				draw_rect(Rect2(at.floor(), Vector2(1.5, 1.5)), spore)
			4:
				var spark: float = 0.5 + 0.5 * sin(clock * 3.0 * speed + float(mote) * 1.7)
				var dust: Color = Color(0.62, 0.66, 1.0, 0.12 + 0.4 * spark * lit)
				draw_rect(Rect2(at.floor(), Vector2(2.0, 1.0)), dust)
			_:
				var glow: float = 0.5 + 0.5 * sin(clock * 4.0 * speed + float(mote))
				var color: Color = Color(1.0, 0.5 + 0.3 * glow, 0.2, 0.25 + 0.5 * glow)
				draw_rect(Rect2(at.floor(), Vector2.ONE), color)
