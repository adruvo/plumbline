class_name VaultView
extends Node2D
## What the Magnet Vault does to the cable, drawn over the rock: field lines that hold the
## cable, the rings and pull of the pulse stones, arcs along spark veins.

const CELL: float = 16.0
const REACH: Vector2i = Vector2i(16, 12)
## Above this height of the camera there is nothing of it.
const FROM: float = (MineWorld.LAYER4_ROW - 14) * CELL
const FIELD: Color = Color("9a86ff")
const PULL: Color = Color("ffb35c")
const ARC: Color = Color("7df9ff")
## World units from a pulse stone to its outer ring.
const RING_REACH: float = 26.0
## How strong a tile glows into its surroundings, 0..255.
const GLOW: Dictionary[int, float] = {
	Tiles.HOTROCK: 150.0,
	Tiles.MAGMA: 150.0,
	Tiles.MAGNET: 74.0,
	Tiles.SPARK: 96.0,
	Tiles.PULSE: 110.0,
	Tiles.GLAND: 90.0,
	Tiles.BUD: 40.0,
	Tiles.CAUL: 46.0,
	Tiles.NEST: 26.0,
}

var sim: MineSim
var view: MineView
var clock: float = 0.0
## 1 right after a shock ran down the cable.
var shock: float = 0.0

var _last_clock: float = 0.0
## See _find_veins.
var _veins: Array[Vector4i] = []
var _veins_around: Vector2i = Vector2i.MAX
var _veins_rock: int = -1
var _veins_of: MineSim


static func glow_of(kind: int) -> float:
	return GLOW.get(kind, 0.0)


func _draw() -> void:
	if sim == null or view == null or view.camera.y < FROM:
		return
	shock = move_toward(shock, 0.0, clampf(clock - _last_clock, 0.0, 0.1) * 3.0)
	_last_clock = clock
	var middle: Vector2i = Vector2i((view.camera / CELL).floor())
	_draw_grip()
	_draw_sparks(middle)
	_draw_pulses(middle)
	if shock > 0.0 and not sim.cable_cut:
		_draw_shock()


func _near(middle: Vector2i, cell: Vector2i) -> bool:
	return absi(cell.x - middle.x) <= REACH.x and absi(cell.y - middle.y) <= REACH.y


## Bowed lines from the magnet rock to every tile of cable it holds.
func _draw_grip() -> void:
	for cell: Vector2i in sim.held_cells:
		var center: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
		for dir: Vector2i in MineSim.DIRS:
			if sim.world.tile(cell.x + dir.x, cell.y + dir.y) != Tiles.MAGNET:
				continue
			var face: Vector2 = center + Vector2(dir) * 8.0
			var side: Vector2 = Vector2(dir).orthogonal()
			for line: int in range(-1, 2):
				var phase: float = fposmod(clock * 1.8 + float(cell.x + cell.y * 3) * 0.3, 1.0)
				var from: Vector2 = face + side * float(line) * 5.0
				var to: Vector2 = center + side * float(line) * 1.6
				var color: Color = Color(FIELD, 0.35 + 0.4 * (1.0 - absf(float(line))))
				draw_line(from, to, color, 0.8, true)
				draw_circle(from.lerp(to, phase), 0.9, Color(FIELD.lightened(0.5), 0.9))


## Small arcs that jump between the vein and the open cells beside it.
func _draw_sparks(middle: Vector2i) -> void:
	if middle != _veins_around or sim.world.changes != _veins_rock or sim != _veins_of:
		_find_veins(middle)
	var beat: int = int(clock * 14.0) * 31
	for vein: Vector4i in _veins:
		var seed_value: int = beat + vein.x * 7 + vein.y * 13
		if seed_value % 5 < 2 or Juice.reduced_motion:
			var dir: Vector2 = Vector2(vein.z, vein.w)
			var face: Vector2 = (Vector2(vein.x, vein.y) + Vector2(0.5, 0.5)) * CELL + dir * 8.0
			LampGlow.draw(self, face, 7.0, Color(ARC, 0.3))
			_jagged(face, face + dir * 7.0, seed_value, 2.4)


## Every open side of a spark vein on screen: the vein and the way out of it. Kept until the
## camera or the rock moves, walking the whole screen every frame was the dearest thing in it.
func _find_veins(middle: Vector2i) -> void:
	_veins_around = middle
	_veins_rock = sim.world.changes
	_veins_of = sim
	_veins.clear()
	var tiles: PackedByteArray = sim.world.tiles
	var low: Vector2i = (middle - REACH).max(Vector2i.ZERO)
	var high: Vector2i = (middle + REACH).min(
		Vector2i(MineWorld.WIDTH, MineWorld.HEIGHT) - Vector2i.ONE
	)
	for y: int in range(low.y, high.y + 1):
		var row: int = y * MineWorld.WIDTH
		var at: int = tiles.find(Tiles.SPARK, row + low.x)
		while at >= 0 and at <= row + high.x:
			var x: int = at - row
			for dir: Vector2i in MineSim.DIRS:
				if not sim.world.is_solid(x + dir.x, y + dir.y):
					_veins.append(Vector4i(x, y, dir.x, dir.y))
			at = tiles.find(Tiles.SPARK, at + 1)


func _jagged(from: Vector2, to: Vector2, seed_value: int, swing: float) -> void:
	var side: Vector2 = (to - from).orthogonal().normalized()
	var steps: int = clampi(int(from.distance_to(to) / 2.5), 2, 60)
	var last: Vector2 = from
	var line: PackedVector2Array = PackedVector2Array()
	for step: int in range(1, steps + 1):
		var wave: float = float(posmod(seed_value * (step + 3) * 17, 11) - 5) / 5.0
		var next: Vector2 = from.lerp(to, float(step) / float(steps))
		if step < steps:
			next += side * wave * swing
		line.append(last)
		line.append(next)
		last = next
	draw_multiline(line, Color(ARC, 0.9), 0.9)


func _draw_shock() -> void:
	var line: PackedVector2Array = sim.rope.polyline()
	for at: int in line.size() - 1:
		var seed_value: int = int(clock * 24.0) * 13 + at * 5
		_jagged(line[at] * CELL, line[at + 1] * CELL, seed_value, 4.0 * shock)


## True when the rings of this stone would lie under a HUD panel. They show through its
## glass and read as part of the HUD, so the stone only glows there.
func under_panel(stone: Vector2i) -> bool:
	var reach: float = (RING_REACH + CELL) * view.zoom
	var center: Vector2 = view.to_screen(Vector2(stone) + Vector2(0.5, 0.5))
	var rings: Rect2 = Rect2(center - Vector2(reach, reach), Vector2(reach, reach) * 2.0)
	for panel: Rect2 in view.covered:
		if panel.intersects(rings):
			return true
	return false


## Humming: rings run inwards, faster and faster. Pulling: streaks race to the stone. The streaks of
## all stones go out in one call: line by line they were the
## dearest thing on the screen.
func _draw_pulses(middle: Vector2i) -> void:
	var streaks: PackedVector2Array = PackedVector2Array()
	var tones: PackedColorArray = PackedColorArray()
	for stone: Vector2i in sim.pulses:
		if not _near(middle, stone):
			continue
		var center: Vector2 = (Vector2(stone) + Vector2(0.5, 0.5)) * CELL
		var phase: int = MineMagnets.pulse_phase(sim, stone)
		if phase == 0:
			LampGlow.draw(self, center, 14.0, Color(PULL, 0.18))
			continue
		var speed: float = 1.4 if phase == 1 else 3.2
		if under_panel(stone):
			# The pull toward the miner is still drawn: it is out in the open.
			LampGlow.draw(self, center, 14.0, Color(PULL, 0.18))
		else:
			LampGlow.draw(self, center, 30.0, Color(PULL, 0.35 if phase == 1 else 0.6))
			for ring: int in 3:
				var t: float = fposmod(clock * speed + float(ring) / 3.0, 1.0)
				var radius: float = lerpf(RING_REACH, 7.0, t)
				draw_arc(center, radius, 0.0, TAU, 24, Color(PULL, 0.75 * t), 1.1, true)
		var color: Color = Color(PULL, 0.3 if phase == 1 else 0.85)
		for cell: Vector2i in MineMagnets.pull_cells(sim, stone):
			var toward: Vector2 = Vector2((stone - cell).sign())
			var side: Vector2 = toward.orthogonal() * 4.5
			var start: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * CELL - toward * 8.0 - side
			var long: Vector2 = toward * (3.0 if phase == 1 else 6.0)
			for streak: int in 3:
				var run: float = fposmod(clock * speed * 1.3 + float(streak) * 0.37, 1.0)
				var from: Vector2 = start + toward * (run * CELL) + side * float(streak)
				streaks.append(from)
				streaks.append(from + long)
				tones.append(color)
	if not streaks.is_empty():
		draw_multiline_colors(streaks, tones, 0.9)
