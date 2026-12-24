extends "res://tools/autoplay_charts.gd"
## The ground over the Kiln and the Living Rock: every bed with a tunnel through it, and the
## grottos and old workings that lie in them.

const BED_SEEDS: PackedInt32Array = [4, 21, 35]
const BED_ROWS: PackedInt32Array = [2, 7, 12, 17, 22, 31, 38, 46, 54]
## A mine has three of the five living beds: together these two have all of them.
const LIVING_SEEDS: PackedInt32Array = [4, 21]
const LIVING_ROWS: PackedInt32Array = [181, 188, 195, 202, 209]
const SIDE_TUNNEL: int = 5


func _ground(only: String) -> void:
	if only.is_empty() or only == "beds":
		await _bed_shots(BED_SEEDS, BED_ROWS)
	if only.is_empty() or only == "living":
		await _bed_shots(LIVING_SEEDS, LIVING_ROWS)
	if only.is_empty() or only == "rooms":
		await _rooms(range(RoomTable.SPRING, RoomTable.BUNKER))


## One shaft straight down, and a tunnel to both sides at every row of BED_ROWS.
func _bed_shots(seeds: PackedInt32Array, rows: PackedInt32Array) -> void:
	for world_seed: int in seeds:
		for row: int in rows:
			var began: int = Time.get_ticks_usec()
			var world: MineWorld = MineWorld.generate_charted(world_seed)
			for side: int in range(-SIDE_TUNNEL, SIDE_TUNNEL + 1):
				for high: int in 2 if absi(side) > 2 else 1:
					world.set_tile(MineWorld.SHAFT_X + side, row - high, Tiles.EMPTY)
			var sim: MineSim = _brought_to(world, Vector2i(MineWorld.SHAFT_X, row), CableTable.LINE)
			FrameWatch.exclude(began)
			var game: Game = await _continue_with(sim, _old_hand())
			if game == null:
				return
			await _wait(0.5)
			await _shot("bed_%d_row%d" % [world_seed, row])
			_measure_the_contrast(game)
			await _leave_to_menu()


## How much lighter the rock beside a tunnel is than the wall in it, both as the eye weighs
## them: what tells open space from ground without any color.
func _measure_the_contrast(game: Game) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var sums: Vector2 = Vector2.ZERO
	var counts: Vector2 = Vector2.ZERO
	var from: Vector2i = game.sim.cell
	for dy: int in range(-3, 4):
		for dx: int in range(-5, 6):
			var cell: Vector2i = from + Vector2i(dx, dy)
			var open: bool = not game.sim.world.is_solid(cell.x, cell.y)
			if absi(dx) < 2 or (not open and not _is_open_beside(game.sim.world, cell)):
				continue
			var at: Vector2 = game.view.to_screen(Vector2(cell) + Vector2(0.5, 0.5))
			var light: float = _light_around(image, get_viewport().get_screen_transform() * at)
			sums += Vector2(light, 0.0) if open else Vector2(0.0, light)
			counts += Vector2(1.0, 0.0) if open else Vector2(0.0, 1.0)
	var wall: float = sums.x / maxf(counts.x, 1.0)
	var rock: float = sums.y / maxf(counts.y, 1.0)
	var ratio: float = (rock + 0.05) / (wall + 0.05)
	print("AUTOPLAY CONTRAST: wall %.3f rock %.3f ratio %.2f" % [wall, rock, ratio])


func _is_open_beside(world: MineWorld, cell: Vector2i) -> bool:
	for way: Vector2i in MineSim.DIRS:
		if not world.is_solid(cell.x + way.x, cell.y + way.y):
			return true
	return false


func _light_around(image: Image, at: Vector2) -> float:
	var sum: float = 0.0
	for y: int in range(-12, 13, 4):
		for x: int in range(-12, 13, 4):
			var spot: Vector2i = Vector2i(at) + Vector2i(x, y)
			spot = spot.clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE)
			sum += image.get_pixelv(spot).get_luminance()
	return sum / 49.0
