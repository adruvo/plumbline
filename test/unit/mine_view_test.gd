extends GdUnitTestSuite
## The parts of the view that can be checked without looking: the painted atlas, the
## cable tension the color is made from, particles, gauges and the camera.


func test_atlas_paints_every_tile_kind_differently() -> void:
	var atlas: TileAtlas = TileAtlas.new()
	var size: Vector2i = Vector2i(TileAtlas.COLUMNS, TileAtlas.ROWS) * TileAtlas.CELL
	assert_object(atlas.color_image.get_size()).is_equal(size)
	assert_object(atlas.normal_image.get_size()).is_equal(size)
	var seen: Dictionary[int, bool] = {}
	for kind: int in range(1, Tiles.COUNT):
		var region: Rect2i = Rect2i(TileAtlas.region(kind * TileAtlas.VARIANTS))
		var tile: Image = atlas.color_image.get_region(region)
		assert_bool(tile.is_invisible()).is_false()
		seen[hash(tile.get_data())] = true
	assert_int(seen.size()).is_equal(Tiles.COUNT - 1)
	assert_int(TileAtlas.DROP_CELL).is_less(TileAtlas.COLUMNS * TileAtlas.ROWS)


func test_ore_and_relics_glow_and_plain_rock_does_not() -> void:
	var atlas: TileAtlas = TileAtlas.new()
	assert_float(_glow(atlas, Tiles.DIRT)).is_equal(0.0)
	assert_float(_glow(atlas, Tiles.BEDROCK)).is_equal(0.0)
	for kind: int in [Tiles.COPPER, Tiles.STARGLASS, Tiles.RELIC, Tiles.GAS, Tiles.EMBER]:
		assert_float(_glow(atlas, kind)).is_greater(0.5)


func _glow(atlas: TileAtlas, kind: int) -> float:
	var region: Rect2i = Rect2i(TileAtlas.region(kind * TileAtlas.VARIANTS))
	var strongest: float = 0.0
	for y: int in region.size.y:
		for x: int in region.size.x:
			var pixel: Color = atlas.normal_image.get_pixel(
				region.position.x + x, region.position.y + y
			)
			strongest = maxf(strongest, pixel.a)
	return strongest


func test_atlas_helpers() -> void:
	var cell: float = float(TileAtlas.CELL)
	assert_object(TileAtlas.region(TileAtlas.COLUMNS + 1)).is_equal(Rect2(cell, cell, cell, cell))
	for x: int in range(-3, 4):
		assert_int(TileAtlas.variant_at(x, 7)).is_between(0, TileAtlas.VARIANTS - 1)
	assert_object(TileAtlas.dust_color(Tiles.GOLD)).is_equal(TileAtlas.ore_color(2))
	assert_object(TileAtlas.dust_color(Tiles.DIRT)).is_not_equal(TileAtlas.dust_color(Tiles.SHALE))
	assert_object(TileAtlas.ore_color(99)).is_equal(TileAtlas.ore_color(Tiles.ORE_COUNT - 1))
	# Plain rock is calm, what is worth or dangerous is not.
	assert_float(RockShader.role_of(Tiles.BASALT)).is_equal(RockShader.CALM)
	assert_float(RockShader.role_of(Tiles.RELIC)).is_equal(RockShader.FEATURE)
	# What glows by itself is held back, so the ore is what shines down there.
	assert_float(RockShader.role_of(Tiles.HOTROCK)).is_equal(RockShader.LOUD)
	var deep: float = OreGlow.power(MineWorld.KILN_ROW)
	assert_float(deep).is_greater(OreGlow.power(1) * 2.0)


func test_cable_tension_drives_its_color() -> void:
	var sim: MineSim = MineSim.new(5)
	var actors: MineActors = auto_free(MineActors.new())
	assert_float(actors.tension()).is_equal(0.0)
	actors.sim = sim
	assert_float(actors.tension()).is_equal(0.0)
	assert_float(actors.hook_point(Vector2.ZERO).y).is_less(0.0)
	assert_object(actors.rope_color()).is_equal(MineActors.ROPE_SLACK)
	for step: int in 10:
		sim.rope.move_end(Vector2i(MineWorld.SHAFT_X, step))
	assert_float(actors.tension()).is_equal_approx(0.5, 0.01)
	sim.gear.cable_length = 10.0
	assert_float(actors.tension()).is_equal(1.0)
	assert_object(actors.rope_color()).is_equal(MineActors.ROPE_TAUT)
	sim.cable_cut = true
	assert_float(actors.tension()).is_equal(0.0)


func test_particles_live_and_die_in_a_fixed_buffer() -> void:
	var fx: MineFx = auto_free(MineFx.new())
	add_child(fx)
	fx.burst(Vector2.ZERO, Color.WHITE, MineFx.MAX_PARTICLES + 50, 30.0, 1.0, 0.2)
	fx.float_text(Vector2.ZERO, "+6", Color.WHITE)
	fx._process(0.01)
	assert_int(fx.alive_count()).is_equal(MineFx.MAX_PARTICLES + 1)
	for frame: int in 30:
		fx._process(0.05)
	assert_int(fx.alive_count()).is_equal(0)


## A tile that breaks pops, the bite of the drill flashes, and both are gone a moment later.
func test_hits_leave_a_short_mark() -> void:
	var fx: MineFx = auto_free(MineFx.new())
	add_child(fx)
	fx.pop(Vector2.ZERO, Color.WHITE, true)
	fx.pop(Vector2(4.0, 0.0), Color.WHITE, false)
	assert_int(fx.pop_count()).is_equal(2)
	fx._process(MineFx.POP_SECONDS * 0.6)
	assert_int(fx.pop_count()).is_equal(1)
	fx._process(MineFx.POP_SECONDS)
	assert_int(fx.pop_count()).is_equal(0)


## A word said above the top of the view comes down into the safe part of the screen.
func test_a_rising_word_stays_on_the_screen() -> void:
	var fx: MineFx = auto_free(MineFx.new())
	add_child(fx)
	var screen: Vector2 = fx.get_viewport_rect().size
	var text: Vector2 = Vector2(60.0, 10.0)
	var above: Vector2 = fx.on_screen(Vector2(screen.x * 0.5, -400.0), text)
	assert_float(above.y).is_greater_equal(MineFx.TEXT_MARGIN + text.y - 0.01)
	var beside: Vector2 = fx.on_screen(Vector2(screen.x + 300.0, screen.y * 0.5), text)
	assert_float(beside.x).is_less_equal(screen.x - MineFx.TEXT_MARGIN - text.x * 0.5 + 0.01)
	var inside: Vector2 = Vector2(screen.x * 0.5, screen.y * 0.5)
	assert_vector(fx.on_screen(inside, text)).is_equal_approx(inside, Vector2(0.01, 0.01))


## While a banner is up, a word that would stand across it moves below it.
func test_a_rising_word_keeps_out_of_the_banner() -> void:
	var fx: MineFx = auto_free(MineFx.new())
	add_child(fx)
	var screen: Vector2 = fx.get_viewport_rect().size
	var text: Vector2 = Vector2(60.0, 10.0)
	var at: Vector2 = Vector2(screen.x * 0.5, 80.0)
	fx.keep_out = Rect2(Vector2(screen.x * 0.25, 40.0), Vector2(screen.x * 0.5, 120.0))
	var moved: Vector2 = fx.on_screen(at, text)
	assert_float(moved.y - text.y).is_greater_equal(fx.keep_out.end.y)
	fx.keep_out = Rect2()
	assert_vector(fx.on_screen(at, text)).is_equal_approx(at, Vector2(0.01, 0.01))


## A word said under a HUD panel (the depth in the corner) moves off it toward the middle.
func test_a_rising_word_keeps_off_the_hud_panels() -> void:
	var fx: MineFx = auto_free(MineFx.new())
	add_child(fx)
	var screen: Vector2 = fx.get_viewport_rect().size
	var text: Vector2 = Vector2(60.0, 10.0)
	var left: Rect2 = Rect2(Vector2(20.0, 20.0), Vector2(300.0, 400.0))
	var right: Rect2 = Rect2(Vector2(screen.x - 320.0, 20.0), Vector2(300.0, 200.0))
	fx.panels = [left, right]
	var moved: Vector2 = fx.on_screen(Vector2(120.0, 100.0), text)
	assert_float(moved.x - text.x * 0.5).is_greater_equal(left.end.x)
	moved = fx.on_screen(Vector2(screen.x - 100.0, 100.0), text)
	assert_float(moved.x + text.x * 0.5).is_less_equal(right.position.x)
	var free: Vector2 = Vector2(screen.x * 0.5, 100.0)
	assert_vector(fx.on_screen(free, text)).is_equal_approx(free, Vector2(0.01, 0.01))


## Two words moved under the same banner, or a number rising into a warning, never stand on
## each other: the later one goes under, or above when there is no room under.
func test_rising_words_never_stand_on_each_other() -> void:
	var first: Rect2 = Rect2(Vector2(400.0, 300.0), Vector2(200.0, 40.0))
	var placed: Array[Rect2] = [first]
	var free: Rect2 = Rect2(Vector2(900.0, 300.0), Vector2(120.0, 40.0))
	assert_object(MineFx.stacked(free, placed, 1000.0)).is_equal(free)
	var second: Rect2 = MineFx.stacked(
		Rect2(Vector2(450.0, 310.0), Vector2(80.0, 40.0)), placed, 1000.0
	)
	assert_bool(second.intersects(first)).is_false()
	assert_float(second.position.y).is_greater_equal(first.end.y)
	placed.append(second)
	var third: Rect2 = MineFx.stacked(
		Rect2(Vector2(420.0, 300.0), Vector2(80.0, 40.0)), placed, 1000.0
	)
	for other: Rect2 in placed:
		assert_bool(third.intersects(other)).is_false()
	var low: Rect2 = MineFx.stacked(
		Rect2(Vector2(420.0, 300.0), Vector2(80.0, 40.0)), placed, 380.0
	)
	assert_float(low.end.y).is_less_equal(first.position.y)


func test_gauge_bar_clamps() -> void:
	var bar: GaugeBar = auto_free(GaugeBar.create(Color.RED, 5, 100.0))
	bar.value = 3.0
	assert_float(bar.value).is_equal(1.0)
	bar.value = -1.0
	assert_float(bar.value).is_equal(0.0)
	assert_object(bar.custom_minimum_size).is_equal(Vector2(100.0, 22.0))
	var icon: HudIcon = auto_free(HudIcon.create(HudIcon.Kind.PITON, 40.0))
	assert_int(icon.kind).is_equal(HudIcon.Kind.PITON)
	for kind: int in HudIcon.Kind.values():
		assert_int((HudIcon.ROWS[kind] as Array).size()).is_equal(8)
	# Every upgrade has its own picture in the shop.
	for id: StringName in UpgradeTable.IDS:
		assert_bool(HudIcon.UPGRADES.has(id)).is_true()


func test_view_follows_the_miner_and_redraws_only_changed_chunks() -> void:
	var sim: MineSim = MineSim.new(5)
	var view: MineView = auto_free(MineView.new())
	add_child(view)
	view.bind(sim)
	assert_object(view.miner_position()).is_equal(Vector2(MineWorld.SHAFT_X + 0.5, -0.5))
	view.update_view(0.016, Vector2(1920.0, 1080.0))
	assert_object(view.scale).is_equal(Vector2(view.zoom, view.zoom))
	var on_screen: Vector2 = view.to_screen(view.miner_position())
	assert_float(on_screen.x).is_between(700.0, 1220.0)
	assert_float(on_screen.y).is_between(200.0, 800.0)
	for tick: int in 60:
		sim.step(Vector2i.DOWN, false, false, false)
	assert_int(sim.dirty_cells.size()).is_greater(0)
	view.update_view(0.016, Vector2(1920.0, 1080.0))
	assert_int(sim.dirty_cells.size()).is_equal(0)
	assert_object(view.actors.sim).is_same(sim)
	assert_object(MineView.atlas_texture()).is_same(MineView.atlas_texture())


func test_feedback_counts_ore_and_survives_every_event() -> void:
	var sim: MineSim = MineSim.new(5)
	var view: MineView = auto_free(MineView.new())
	add_child(view)
	view.bind(sim)
	var hud: GameHud = auto_free(GameHud.new())
	hud.sim = sim
	hud.profile = Profile.new()
	add_child(hud)
	var feedback: MineFeedback = MineFeedback.new()
	feedback.sim = sim
	feedback.view = view
	feedback.hud = hud
	feedback.tree = get_tree()
	feedback.voice = VoiceBench.voice(sim, view, hud)
	Audio.register_all(MineSounds.all())
	Settings.set_reduced_motion(true)
	for kind: int in MineSim.Ev.values():
		feedback.handle(Vector4i(kind, MineWorld.SHAFT_X, 3, 2))
	Settings.set_reduced_motion(false)
	assert_int(feedback.ore_dug).is_equal(1)
	# The lamp goes out among them: from there on nothing is told.
	assert_int(feedback.voice.waiting().size()).is_equal(0)
	# With reduced motion the time never stops either.
	assert_bool(HitStop.is_active()).is_false()
	assert_float(feedback.flash).is_greater(0.0)
	hud.refresh(0.016)
	var prompt: Control = hud.find_child("Prompt", true, false)
	hud.set_prompt(&"open_shop", "HINT_SHOP")
	assert_bool(prompt.visible).is_true()
	# Another word on the same key, and no empty box for fingers.
	hud.set_prompt(&"open_shop", "HINT_FINISH")
	assert_str(hud.prompt_label()).is_equal("HINT_FINISH")
	InputHints.set_device(InputGlyphs.Device.TOUCH)
	hud.set_prompt(&"open_shop", "HINT_FINISH")
	assert_bool(prompt.visible).is_false()
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	hud.set_prompt(&"", "")


func test_a_warning_that_is_still_on_screen_is_not_said_twice() -> void:
	var fx: MineFx = auto_free(MineFx.new())
	add_child(fx)
	fx.float_text(Vector2.ZERO, "Cable is hot", Color.WHITE, true)
	fx._process(0.5)
	fx.float_text(Vector2(9.0, 9.0), "Cable is hot", Color.WHITE, true)
	assert_array(Array(fx.texts())).is_equal(["Cable is hot"])
	# Two pieces of ore worth the same are two numbers.
	fx.float_text(Vector2.ZERO, "+6", Color.WHITE)
	fx.float_text(Vector2(9.0, 0.0), "+6", Color.WHITE)
	assert_int(fx.texts().size()).is_equal(3)


func test_a_warning_in_words_is_smaller_than_a_number() -> void:
	var fx: MineFx = auto_free(MineFx.new())
	add_child(fx)
	fx.float_text(Vector2.ZERO, "The gland swells", Color.WHITE, true)
	fx.float_text(Vector2(40.0, 0.0), "+12", Color.WHITE)
	assert_int(fx.text_size_of("The gland swells")).is_equal(MineFx.WORDS_SIZE)
	assert_int(fx.text_size_of("+12")).is_equal(MineFx.NUMBER_SIZE)
	assert_int(MineFx.WORDS_SIZE).is_less(MineFx.NUMBER_SIZE)
	# Drawn at a quarter size under the world zoom of 7: still over the smallest theme font.
	assert_float(float(MineFx.WORDS_SIZE) * 0.25 * 7.0).is_greater_equal(32.0)


func test_every_gauge_says_what_it_counts_and_explains_itself_once() -> void:
	var sim: MineSim = MineSim.new(5)
	var hud: GameHud = auto_free(GameHud.new())
	hud.sim = sim
	hud.profile = Profile.new()
	add_child(hud)
	hud.refresh(0.016)
	var words: Array[String] = []
	for label: Label in hud.find_children("*", "Label", true, false):
		words.append(label.text)
	for word: String in ["GAUGE_AIR", "GAUGE_CABLE", "GAUGE_BAG", "GAUGE_HEAT"]:
		assert_array(words).contains([word])
	var before: int = hud.blockers().size()
	assert_bool(hud.gauge_help_shown()).is_false()
	assert_bool(hud.show_gauge_help()).is_true()
	assert_bool(hud.show_gauge_help()).is_false()
	# The help is a panel like the others: the camera keeps the miner out from under it.
	await await_idle_frame()
	assert_int(hud.blockers().size()).is_equal(before + 1)
	hud.refresh(GameHud.HELP_SECONDS + 0.1)
	assert_bool(hud.gauge_help_shown()).is_false()
	var dial: HudDial = auto_free(HudDial.create(HudDial.Face.AIR, Color.WHITE, "GAUGE_AIR"))
	assert_str(dial.word.text).is_equal("GAUGE_AIR")


func test_pulse_rings_are_not_drawn_under_a_panel() -> void:
	var sim: MineSim = MineSim.new(5)
	var view: MineView = auto_free(MineView.new())
	add_child(view)
	view.bind(sim)
	var stone: Vector2i = Vector2i(10, MineWorld.VAULT_ROW + 4)
	var at: Vector2 = view.to_screen(Vector2(stone) + Vector2(0.5, 0.5))
	view.covered = [Rect2(at - Vector2(20.0, 20.0), Vector2(40.0, 40.0))]
	assert_bool(view.vault.under_panel(stone)).is_true()
	view.covered = [Rect2(at + Vector2(2000.0, 0.0), Vector2(40.0, 40.0))]
	assert_bool(view.vault.under_panel(stone)).is_false()


func test_messages_that_come_together_stand_above_each_other() -> void:
	var fx: MineFx = auto_free(MineFx.new())
	add_child(fx)
	for text: String in ["Sheath held", "Cable is straining", "Cargo dropped"]:
		fx.float_text(Vector2(50.0, 50.0), text, Color.WHITE, true)
	var lines: Array[float] = []
	for text: String in fx.texts():
		lines.append(fx._text_position[fx.text_slot(text)].y)
	lines.sort()
	assert_float(lines[1] - lines[0]).is_greater_equal(MineFx.TEXT_ROOM.y)
	assert_float(lines[2] - lines[1]).is_greater_equal(MineFx.TEXT_ROOM.y)


func test_only_the_chunks_near_the_screen_are_shown() -> void:
	var view: MineView = auto_free(MineView.new())
	add_child(view)
	view.bind(MineSim.new(3, {}))
	view.update_view(0.016, Vector2(1920.0, 1080.0))
	# A new mine is painted a few chunks per frame, nearest first.
	var first: int = 0
	for chunk: Node in view._rock.get_children():
		var early: MineChunk = chunk
		first += 1 if early.visible else 0
	assert_int(first).is_less_equal(RockSheet.PER_FRAME)
	for frame: int in 8:
		view.update_view(0.016, Vector2(1920.0, 1080.0))
	var shown: int = 0
	for chunk: Node in view._rock.get_children():
		var node: MineChunk = chunk
		shown += 1 if node.visible else 0
	# In blocks of eight by eight tiles.
	var block: int = 64 / (MineChunk.SIZE * MineChunk.SIZE)
	assert_int(shown / block).is_between(16, 60)
	assert_int(view._rock.get_child_count() / block).is_greater(150)


func test_a_blast_is_painted_at_once_and_a_far_room_bit_by_bit() -> void:
	var sheet: RockSheet = auto_free(RockSheet.new())
	add_child(sheet)
	sheet.bind(MineSim.new(3, {}), null, PackedByteArray())
	var camera: Vector2 = Vector2(MineWorld.WIDTH * 0.5, 20.0) * MineView.CELL
	for frame: int in 40:
		sheet.follow(camera, 600.0)
	for y: int in range(19, 22):
		for x: int in range(14, 17):
			sheet.redraw_around(Vector2i(x, y))
	sheet.follow(camera, 600.0)
	assert_int(sheet._changed.size()).is_equal(0)
	for x: int in MineWorld.WIDTH:
		for y: int in range(10, 18):
			sheet.redraw_around(Vector2i(x, y))
	var before: int = sheet._changed.size()
	sheet.follow(camera, 600.0)
	assert_int(before - sheet._changed.size()).is_equal(RockSheet.AGAIN_PER_FRAME)
	for frame: int in 8:
		sheet.follow(camera, 600.0)
	assert_int(sheet._changed.size()).is_equal(0)


func test_back_wall_pictures_hang_only_where_they_fit() -> void:
	var placed: int = 0
	for y: int in range(1, 200):
		for x: int in 31:
			var free: int = BackDecor.pick(4, x, y, false, false)
			if free >= 0:
				placed += 1
				assert_int(free).is_between(
					TileAtlas.DECOR_FIRST + 4 * BackDecor.KINDS,
					TileAtlas.DECOR_FIRST + 5 * BackDecor.KINDS - 1
				)
			# A prop between floor and ceiling needs both.
			var prop: int = BackDecor.pick(0, x, y, true, false)
			assert_int(prop).is_not_equal(TileAtlas.DECOR_FIRST)
	assert_int(placed).is_greater(100)
	assert_int(TileAtlas.SEAM_FIRST + 3).is_less(TileAtlas.COLUMNS * TileAtlas.ROWS)


func test_the_back_wall_moves_slower_than_the_rock() -> void:
	var back: BackWall = auto_free(BackWall.new())
	back.follow(Vector2(160.0, 800.0), Vector2(274.0, 154.0))
	var first: Vector2 = back.shift
	back.follow(Vector2(160.0, 1120.0), Vector2(274.0, 154.0))
	var moved: float = back.shift.y - first.y
	assert_float(moved).is_between(320.0 * BackWall.DEPTH - 1.0, 320.0 * BackWall.DEPTH + 1.0)
	# Whole art pixels only, so the wall never shimmers.
	var art: float = back.shift.y * BackWall.ART
	assert_float(absf(art - roundf(art))).is_less(0.01)


func test_ore_flies_into_the_bag() -> void:
	var fx: MineFx = auto_free(MineFx.new())
	add_child(fx)
	fx.seek_target = Vector2(40.0, 40.0)
	fx.seek(Vector2(80.0, 60.0), Color.GOLD, 5)
	assert_int(fx.seeker_count()).is_equal(5)
	for frame: int in 90:
		fx._process(1.0 / 60.0)
	assert_int(fx.seeker_count()).is_equal(0)


func test_every_layer_has_its_own_air() -> void:
	assert_bool(MineMotes.style_at(-40.0) == MineMotes.STYLES[0]).is_true()
	assert_bool(MineMotes.style_at(130.0 * 16.0) == MineMotes.STYLES[4]).is_true()
	assert_int(MineMotes.grain_at(-1)).is_equal(0)
	for layer: int in range(1, 6):
		var row: int = [0, 0, 30, 70, 130, 180][layer]
		assert_int(MineMotes.grain_at(row)).is_equal(layer)


func _settled(view: MineView) -> MineLight:
	for frame: int in 180:
		view.update_view(1.0 / 60.0, Vector2(1920.0, 1080.0))
	return view.light()


## The picture of the light is only worked out where something changes. It has to end up the same
## as one that is read from the start.
func test_the_light_glides_home_and_then_rests() -> void:
	var view: MineView = auto_free(MineView.new())
	add_child(view)
	var sim: MineSim = MineSim.new(3, {})
	view.bind(sim)
	var bot: MineBot = MineBot.new()
	for tick: int in 900:
		bot.decide(sim)
		sim.step(bot.move, bot.reel, false, false)
		if tick % 2 == 0:
			view.update_view(1.0 / 30.0, Vector2(1920.0, 1080.0))
	var light: MineLight = _settled(view)
	assert_int(light.gliding()).is_equal(0)
	var fresh: MineView = auto_free(MineView.new())
	add_child(fresh)
	fresh.bind(sim)
	var again: MineLight = _settled(fresh)
	for y: int in range(0, sim.cell.y + MineLight.WINDOW):
		for x: int in MineWorld.WIDTH:
			assert_vector(light.shown(x, y)).is_equal(again.shown(x, y))


## Damage reads as broken rock: a crack runs in from the edge of the tile and grows with every
## step (a star of legs from the middle read as a spider).
func test_cracks_run_in_from_an_edge_and_grow() -> void:
	var atlas: TileAtlas = TileAtlas.new()
	var before: int = 0
	for stage: int in 3:
		var cell: int = TileAtlas.CRACK_FIRST + stage
		var corner: Vector2i = Vector2i(cell % TileAtlas.COLUMNS, cell / TileAtlas.COLUMNS)
		var dark: int = 0
		var at_edge: bool = false
		for y: int in TileAtlas.CELL:
			for x: int in TileAtlas.CELL:
				var color: Color = atlas.color_image.get_pixelv(
					corner * TileAtlas.CELL + Vector2i(x, y)
				)
				if color.a > 0.8 and color.v < 0.1:
					dark += 1
					at_edge = at_edge or x <= 1
		assert_bool(at_edge).is_true()
		assert_int(dark).is_greater(before)
		before = dark
