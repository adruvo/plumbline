class_name MineProps
extends Node2D
## What stands, lies and flows in the mine behind the miner: lava, steam, the items
## of the set pieces, the lower winch and the broken cable end.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
## Cells around the camera that are drawn.
const REACH: Vector2i = Vector2i(16, 12)
const LAVA: Color = Color("ff7a1e")
const LAVA_HOT: Color = Color("ffe08a")
const STEAM: Color = Color("e6eef2")

var sim: MineSim
var view: MineView
var clock: float = 0.0

var _stump: LooseLine = LooseLine.new()


func _init() -> void:
	add_child(_stump)


func _draw() -> void:
	if sim == null or view == null:
		return
	var middle: Vector2i = Vector2i((view.camera / CELL).floor())
	for number: int in MineWorld.STATIONS.size():
		_draw_station(MineWorld.STATIONS[number], sim.stations > number)
		PatentView.paint(self, number)
	if sim.world.has_landing:
		_draw_station(MineWorld.LANDING, sim.landing)
	_draw_items(middle)
	_draw_lava(middle)
	_draw_vents(middle)
	_draw_stump()
	view.moments.paint_chest_light(self)


func _seen(key: int) -> float:
	var lit: float = float(sim.light.lit[key]) / 255.0
	return clampf(lit + (0.45 if sim.light.explored[key] == 1 else 0.0), 0.0, 1.0)


func _near(middle: Vector2i, cell: Vector2i) -> bool:
	return absi(cell.x - middle.x) <= REACH.x and absi(cell.y - middle.y) <= REACH.y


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
		if sim.items[key] == RoomTable.Item.CURIO:
			_draw_curio(cell, seen)
			continue
		var at: Vector2 = Vector2(cell) * CELL + Vector2(8.0, 15.0)
		LampGlow.draw(self, at - Vector2(0.0, 5.0), 13.0, Color(1.0, 0.85, 0.5, 0.25 * seen))
		_draw_item(sim.items[key], at, 0.6 * (1.0 - seen))
		var blink: float = maxf(sin(clock * 3.0 + float(cell.x)), 0.0)
		draw_rect(Rect2(at + Vector2(3.0, -11.0), Vector2(1.0, 1.0)), Color(1, 1, 1, blink * seen))


## It sticks in the ground until he digs there, a corner of it in the light.
func _draw_curio(cell: Vector2i, seen: float) -> void:
	var middle: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
	var picture: ImageTexture = GroundArt.curio(MineItems.curio_at(sim, cell))
	var wide: Vector2 = picture.get_size() * ART
	var corner: Vector2 = ((middle - wide * 0.5) / ART).round() * ART
	LampGlow.draw(self, middle, 11.0, Color(1.0, 0.92, 0.7, 0.22 * seen))
	draw_texture_rect(
		picture, Rect2(corner, wide), false, Color.WHITE.darkened(0.55 * (1.0 - seen))
	)


## at is the middle of the floor under the item.
func _draw_item(item: int, at: Vector2, dark: float) -> void:
	var art: FindArt = FindArt.shared()
	match item:
		RoomTable.Item.AIR:
			_stand(art.tank, at, dark)
		RoomTable.Item.SPARE_CABLE:
			_stand(art.spool, at, dark, MineActors.cable_color(sim.cable))
		RoomTable.Item.DYNAMITE:
			_stand(art.powder, at, dark)
		RoomTable.Item.PITONS:
			_stand(art.spikes, at, dark)
		RoomTable.Item.PATCH:
			_stand(art.bench, at, dark)
			var top: Vector2 = at - Vector2(ART * 2.0, float(art.bench.get_height() - 2) * ART)
			_stand(art.spool, top, dark, MineActors.cable_color(sim.cable))
		RoomTable.Item.STRONGBOX, RoomTable.Item.CHEST:
			_stand(art.strongbox, at, dark)
		RoomTable.Item.RUNNER:
			_hang(UpgradeTable.RUNNER, at, dark)
		RoomTable.Item.PACK:
			_stand(GroundArt.pack(), at, dark)
		RoomTable.Item.IRONS:
			_stand(RigArt.irons(), at, dark)
		RoomTable.Item.FORK:
			_hang(UpgradeTable.FORK, at, dark)


## A tool as it is painted for the shop, on a nail at the height of his chest.
func _hang(id: StringName, at: Vector2, dark: float) -> void:
	_stand(Emblem.part(id), at - Vector2(0.0, 1.0), dark)


## Draws a picture on the floor, on the grid of the tiles. at is the middle of its lower edge.
func _stand(picture: Texture2D, at: Vector2, dark: float, tint: Color = Color.WHITE) -> void:
	var wide: Vector2 = picture.get_size() * ART
	var corner: Vector2 = ((at - Vector2(wide.x * 0.5, wide.y)) / ART).round() * ART
	draw_texture_rect(picture, Rect2(corner, wide), false, tint.darkened(dark))


## The old winch of a lower hall: dark until the first miner gets there.
func _draw_station(place: Vector2i, runs: bool) -> void:
	if absf(view.camera.y / CELL - float(place.y)) > 16.0:
		return
	var at: Vector2 = (Vector2(place) + Vector2(0.5, 1.0)) * CELL
	var dark: float = 0.0 if runs else 0.55
	if runs:
		LampGlow.draw(self, at + Vector2(0.0, -22.0), 62.0, Color(1.0, 0.75, 0.4, 0.3))
	var art: FindArt = FindArt.shared()
	var size: Vector2 = Vector2(FindArt.STATION) * ART
	var corner: Vector2 = ((at - Vector2(size.x * 0.5, size.y - ART)) / ART).round() * ART
	draw_texture_rect(art.station, Rect2(corner, size), false, Color.WHITE.darkened(dark))
	_stand(TaleArt.tube(), at + Vector2(KeeperSays.TUBE.x * CELL + 5.0, -8.0), dark)
	var wheels: Array[ImageTexture] = SurfaceArt.shared().wheels
	var out: float = sim.cable_used() if sim.anchor == place else 0.0
	var wheel: ImageTexture = wheels[posmod(floori(out * 5.0), wheels.size())]
	var hub: Vector2 = corner + (Vector2(FindArt.HUB) + Vector2(0.5, 0.5)) * ART
	var wide: Vector2 = wheel.get_size() * ART
	draw_texture_rect(wheel, Rect2(hub - wide * 0.5, wide), false, Color.WHITE.darkened(dark))
	if sim.anchor == place and not sim.cable_cut and not RigView.runs_off_the_drum(sim):
		# From the wheel down to where the line of the sim begins.
		var start: Vector2 = (Vector2(place) + Vector2(0.5, 0.5)) * CELL
		RopePainter.paint(self, sim.cable, PackedVector2Array([hub, start]), _rope_colors())
	if not runs:
		return
	for lamp: Vector2i in FindArt.LAMPS:
		var glass: Rect2 = Rect2(corner + Vector2(lamp) * ART, Vector2(4.0, 5.0) * ART)
		draw_rect(glass, MineActors.LAMP)
		LampGlow.draw(self, glass.get_center(), 14.0, Color(1.0, 0.85, 0.5, 0.5))


func _rope_colors() -> PackedColorArray:
	var color: Color = MineActors.cable_color(sim.cable)
	return PackedColorArray([color, color])


## The end that is left hanging after a cut, when it can be tied again.
func _draw_stump() -> void:
	_stump.show_line(sim.stump, view.moments.stump_moves(), sim.cable, view.moments.stump_line)
	if sim.stump == null:
		return
	# A ring with a knot where the ends can be tied together.
	var tip: Vector2 = view.moments.stump_end()
	var pulse: float = 0.5 + 0.5 * sin(clock * 5.0)
	var color: Color = MineActors.cable_color(sim.cable)
	draw_circle(tip, 5.0 + pulse, Color(color, 0.12 + 0.1 * pulse))
	draw_arc(tip, 5.5 + pulse, 0.0, TAU, 20, Color(color, 0.4 + 0.35 * pulse), 0.8, true)
	for side: float in [-1.0, 1.0]:
		draw_arc(tip + Vector2(side * 1.3, 0.0), 1.7, 0.0, TAU, 12, Color(color, 0.8), 0.8, true)
