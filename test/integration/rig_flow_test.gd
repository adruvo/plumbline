extends GameSceneSuite
## The rigging in the real game: one key ties a line, hangs ore on it and unties it, one press
## does one thing, and what is tied is there again after a restart.


func _hanging(runner: GdUnitSceneRunner) -> Game:
	var game: Game = _game(runner)
	game.sim.levels.merge({"pitons": 2, "rig": 3, "cable": 4, "bag": 3}, true)
	game.sim.gear = Loadout.from_levels(game.sim.levels, game.sim.relics, game.sim.cable)
	game.sim.pitons_left = 5
	_open_shaft(game, 9)
	await _walk_to(runner, &"move_down", Vector2i(X, 8))
	return game


func _press(runner: GdUnitSceneRunner) -> void:
	await _key(runner, KEY_SHIFT)
	await _ticks(runner, 20)


func test_one_key_ties_weighs_and_unties_and_says_so() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = await _hanging(runner)
	await _press(runner)
	assert_int(game.sim.pitons_left).is_equal(4)
	assert_bool(game.sim.rigging.is_empty()).is_true()
	assert_int(RigHands.press_does(game.sim)).is_equal(RigHands.Press.TIE)
	await _press(runner)
	assert_int(game.sim.rigging.lines.size()).is_equal(1)
	game.sim.cargo[0] = 9
	await _press(runner)
	assert_bool(game.sim.rigging.lines[0].has_weight()).is_true()
	await _press(runner)
	assert_bool(game.sim.rigging.is_empty()).is_true()
	assert_int(game.sim.cargo[0]).is_equal(9)


func test_a_line_is_there_again_after_a_restart() -> void:
	var game: Game = await _hanging(await _start())
	game.sim.rope.place_piton()
	RigHands.tie(game.sim)
	assert_int(game.sim.rigging.lines.size()).is_equal(1)
	var used: float = game.sim.cable_used()
	game.store_progress()
	game = _game(await _start())
	assert_int(game.sim.rigging.lines.size()).is_equal(1)
	assert_float(game.sim.cable_used()).is_equal_approx(used, 0.6)


## Every sign has its picture and its sound: none of them stops the game.
func test_every_sign_can_be_shown() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = await _hanging(runner)
	for sign_of: int in MineRigging.Sign.size():
		(
			assert_bool(
				game.feedback._rig.handle(Vector4i(MineSim.Ev.RIG, X, 8, sign_of), game.feedback)
			)
			. is_true()
		)
	for piece: int in range(1, RigTable.LAST + 1):
		game.feedback._rig.handle(Vector4i(MineSim.Ev.RIG_FOUND, X, 8, piece), game.feedback)
	assert_bool(game.feedback._rig.handle(Vector4i.ZERO, game.feedback)).is_false()
	for sound: StringName in RigSounds.layers():
		assert_bool(MineSounds.all().has(sound)).override_failure_message(sound).is_true()
	await runner.simulate_frames(3)
