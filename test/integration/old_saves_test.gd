extends GameSceneSuite
## A save of every version of the game, whole or broken, opens as a mine that can be dug. The
## files v12_run.json and v12_run_016.json were written by 0.15.0 and 0.16.0 in the middle of
## a dive.

const FOLDER: String = "res://test/fixtures/saves"


func _open(file: String) -> Game:
	var path: String = _dir.path_join("old_" + file)
	DirAccess.copy_absolute(
		ProjectSettings.globalize_path(FOLDER.path_join(file)), ProjectSettings.globalize_path(path)
	)
	Save.use_path(path)
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(12)
	return _game(runner)


func test_every_old_save_opens_and_can_be_played() -> void:
	for file: String in DirAccess.get_files_at(FOLDER):
		var game: Game = await _open(file)
		assert_int(game.sim.state).override_failure_message(file).is_equal(MineSim.State.PLAYING)
		game.store_progress()
		assert_int(Save.save_game()).override_failure_message(file).is_equal(OK)


func test_a_dive_of_the_version_before_goes_on_with_all_it_had() -> void:
	var game: Game = await _open("v12_run.json")
	assert_int(game.profile.money).is_equal(432)
	assert_int(game.profile.total_sold).is_equal(5120)
	assert_array(Array(game.profile.tales_known)).contains([TaleTable.Tale.FLOOD])
	assert_int(game.sim.depth()).is_greater(120)
	assert_int(game.sim.world.seed_value).is_equal(77)
	assert_bool(game.sim.at_base()).is_false()
	assert_int(game.sim.tales.now).is_greater_equal(0)
	assert_int(game.sim.gear.air_ticks).is_greater(0)


## Bought parts that are not sold any more are paid back, relics that are not found any more stay.
func test_a_dive_of_0_21_goes_on_and_gets_its_money_back() -> void:
	var game: Game = await _open("v12_run_021.json")
	assert_int(game.profile.money).is_equal(500 + 60 + 400 + 500 + 900)
	assert_bool(game.profile.levels.has("grease")).is_false()
	assert_int(RelicShelf.open(game.profile).size()).is_equal(4 + RelicShelf.HEART_OPENS)
	assert_array(Array(game.sim.relics)).contains([0, RelicTable.HOOK])
	assert_float(game.sim.gear.value_multiplier).is_greater(1.0)
	assert_int(game.sim.stations).is_equal(1)
	assert_int(game.sim.world.seed_value).is_equal(121)
	assert_bool(PatentRules.can_take(game.sim, 0)).is_true()


## The ground over the Kiln has beds and new rooms since 0.17.0. A mine begun before keeps its own.
func test_a_dive_of_0_16_goes_on_in_the_mine_it_began_in() -> void:
	var game: Game = await _open("v12_run_016.json")
	assert_int(game.profile.money).is_equal(432)
	assert_int(game.sim.world.seed_value).is_equal(91)
	assert_int(game.sim.depth()).is_greater(120)
	assert_bool(game.sim.world.tiles.has(Tiles.CLAY)).is_false()
	assert_bool(game.sim.world.tiles.has(Tiles.SKIN)).is_false()
	for room: Vector4i in game.sim.rooms:
		assert_int(room.x).is_less(RoomTable.SPRING)
	assert_int(game.sim.gear.runner).is_equal(0)
	assert_int(game.sim.runner.count()).is_equal(0)
	assert_that(game.profile.pack).is_equal(Vector2i.ZERO)
	# The mine after it has everything.
	var next: MineWorld = MineWorld.generate_charted(91)
	assert_int(next.bed_plan).is_equal(MineBeds.Plan.THICK)
	var ground: int = 0
	for kind: int in BedTable.GROUND:
		if kind == Tiles.HUMUS or kind == Tiles.SHALE:
			continue
		ground += 1 if next.tiles.has(kind) else 0
	assert_int(ground).is_greater_equal(4)


## A pulled plug writes half a file: the copy before it is taken.
func test_half_a_file_falls_back_to_the_one_before() -> void:
	var path: String = _dir.path_join("half.json")
	var whole: String = FileAccess.get_file_as_string(FOLDER.path_join("v12_run.json"))
	for part: Array in [[path + ".bak", whole], [path, whole.left(whole.length() / 2)]]:
		var file: FileAccess = FileAccess.open(str(part[0]), FileAccess.WRITE)
		file.store_string(str(part[1]))
		file.close()
	Save.use_path(path)
	assert_int(Save.store.last_status).is_equal(SaveStore.Status.RECOVERED_FROM_BACKUP)
	assert_int(Profile.from_dict(Loose.dict(Save.data.get("mine"))).money).is_equal(432)


## The window is closed in the middle of a dive: the next start hangs him where he was.
func test_closing_the_window_in_a_dive_keeps_the_dive() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	_open_shaft(game, 6)
	await _walk_to(runner, &"move_down", Vector2i(X, 4))
	game.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	Save.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	Save.use_path(_dir.path_join("save.json"))
	runner = scene_runner(GAME)
	await runner.simulate_frames(12)
	assert_vector(_game(runner).sim.cell).is_equal(Vector2i(X, 4))
	assert_float(_game(runner).sim.cable_used()).is_equal_approx(5.0, 0.01)
