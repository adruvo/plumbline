extends GdUnitTestSuite
## What the music does in the mine: MineMusic, and the themes it asks MusicBook and MineScore
## for.


func _mine() -> MineSim:
	return MineSim.new(4, {"cable": 5, "tank": 5}, null, CableTable.LINE)


func test_every_layer_has_its_own_theme_and_the_heart_comes_first() -> void:
	assert_int(MineScore.themes().size()).is_equal(MusicBook.MINE.size())
	var sim: MineSim = _mine()
	assert_str(String(MineMusic.theme_of(sim, false))).is_equal("yard")
	var rows: PackedInt32Array = [
		8, MineWorld.LAYER2_ROW + 2, MineWorld.KILN_ROW + 2, MineWorld.VAULT_ROW + 2, 175
	]
	for layer: int in rows.size():
		sim.cell.y = rows[layer]
		assert_str(String(MineMusic.theme_of(sim, false))).is_equal(String(MusicBook.MINE[layer]))
	assert_str(String(MineMusic.theme_of(sim, true))).is_equal("heart")
	sim.cell.y = 8
	sim.carries_heart = true
	assert_str(String(MineMusic.theme_of(sim, false))).is_equal("heart")


func test_danger_is_only_heard_when_there_is_some() -> void:
	var sim: MineSim = _mine()
	sim.cell.y = 20
	for level: float in MineMusic.danger(sim).values():
		assert_float(level).is_equal(0.0)
	sim.air = float(sim.gear.air_ticks) * 0.05
	assert_float(MineMusic.danger(sim)[&"air"]).is_greater(0.9)
	sim.heat = 0.95
	assert_float(MineMusic.danger(sim)[&"strain"]).is_greater(0.9)
	sim.cable_cut = true
	assert_float(MineMusic.danger(sim)[&"strain"]).is_equal(0.0)
	sim.tales.hunter.mood = MineHunter.Mood.SEEK
	var seeks: float = MineMusic.danger(sim)[&"hunter"]
	sim.tales.hunter.mood = MineHunter.Mood.LUNGE
	assert_float(MineMusic.danger(sim)[&"hunter"]).is_greater(seeks)
	sim.cell = sim.anchor
	assert_float(MineMusic.danger(sim)[&"air"]).is_equal(0.0)


## Made to be heard for hours: the tune is a guest, and sometimes there is nothing at all.
func test_the_tune_is_there_less_than_half_of_the_time() -> void:
	assert_float(MineMusic.share_of(1)).is_between(0.2, 0.45)
	assert_float(MineMusic.share_of(2)).is_between(0.2, 0.5)
	var quiet: int = 0
	for plan: Vector3 in MineMusic.PLAN:
		quiet += 1 if plan == Vector3.ZERO else 0
	assert_int(quiet).is_greater_equal(2)
	for theme: MusicTheme in MineScore.themes():
		var minutes: float = float(theme.round_bars()) * theme.bar_seconds / 60.0
		assert_float(minutes).override_failure_message(String(theme.id)).is_greater(30.0)


func test_danger_and_the_way_home_push_the_tune_back() -> void:
	var calm: Dictionary[StringName, float] = MineMusic.levels(1, 0.0, 0.0)
	assert_float(calm[&"tune"]).is_equal(1.0)
	assert_float(calm[&"home"]).is_equal(0.0)
	assert_float(MineMusic.levels(1, 1.0, 0.0)[&"tune"]).is_less(0.2)
	assert_float(MineMusic.levels(4, 0.0, 1.0)[&"bed"]).is_greater(0.5)
	assert_float(MineMusic.levels(4, 0.0, 1.0)[&"home"]).is_equal(1.0)
	assert_float(MineMusic.levels(0, 0.0, 0.0, true)[&"pull"]).is_equal(1.0)


func test_it_can_listen_to_a_mine_without_a_sound_device() -> void:
	var music: MineMusic = MineMusic.new()
	var sim: MineSim = _mine()
	for step: int in 30:
		music.listen(0.1, sim, false, true)
	music.end(0.1, false)
	music.end(9.0, false)
	music.end(0.1, true)
	MineMusic.rest(MusicBook.MENU, 0.0)
	assert_object(Audio.music).is_not_null()
	Audio.music.stop(0.0)
