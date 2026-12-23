extends "res://tools/autoplay_charts.gd"
## The ground over the Kiln: every bed with a tunnel through it, and the grottos and old
## workings that lie in them.

const BED_SEEDS: PackedInt32Array = [4, 21, 35]
const BED_ROWS: PackedInt32Array = [2, 7, 12, 17, 22, 31, 38, 46, 54]
const SIDE_TUNNEL: int = 5


func _ground(only: String) -> void:
	if only != "rooms":
		await _bed_shots()
	if only != "beds":
		await _rooms(range(RoomTable.SPRING, RoomTable.BUNKER))


## One shaft straight down, and a tunnel to both sides at every row of BED_ROWS.
func _bed_shots() -> void:
	for world_seed: int in BED_SEEDS:
		for row: int in BED_ROWS:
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
			await _leave_to_menu()
