extends "res://tools/autoplay.gd"
## The shots of the trailer, played in the real game with the real keys and filmed one by one with
## --write-movie. Everything before and after a shot is black, so tools/build_trailer.gd finds it.
## Mines are built the same way on every run; what happens in them is the game.
## Run all of it: tools\trailer.cmd <folder outside the repository>
## "photos" plays the same shots with everything a player sees on the screen and takes the pictures
## for the shop page: tools\shop_shots.cmd <folder> [sk]

const Art := preload("res://tools/store/store_art.gd")
const BLACK_FRAMES: int = 12
const FPS: float = 60.0
const KIT: Dictionary = {
	"cable": 7, "drill": 5, "tank": 5, "winch": 3, "bag": 4, "lamp": 4, "pitons": 3, "dynamite": 2
}
const SIZE: Vector2i = Vector2i(1920, 1080)
## The pictures of the shop page: name, shot, the second of it, and the money he has then.
const PHOTOS: Array[Array] = [
	["1_corners", "hook", 2.4, 310],
	["2_mole", "mole", 1.4, 85],
	["3_yard", "yard", 6.5, 1240],
	["4_vault", "vault", 1.6, 540],
	["5_eel", "eel", 1.4, 30],
	["6_hearts", "heart6", 0.15, 7150],
	["7_living", "living", 1.6, 415],
	["8_heart_home", "home", 3.7, 3075],
]
## The way of the first shot, corner by corner.
const CORNERS: Array[Vector2i] = [
	Vector2i(0, 17),
	Vector2i(5, 0),
	Vector2i(0, 2),
	Vector2i(-5, 0),
	Vector2i(0, 2),
	Vector2i(5, 0),
	Vector2i(0, 2),
	Vector2i(-4, 0),
	Vector2i(0, 2),
	Vector2i(4, 0),
	Vector2i(0, 1)
]
const HOME_ROW: int = 5
const WORDS: Dictionary[String, Dictionary] = {
	"en":
	{
		"bends": "Your cable bends around every corner.",
		"home": "It is the only way home.",
		"cut": "Rock cuts it.",
		"beast": "Beasts hold on to it.",
		"hearts": "Seven mines. Seven hearts.",
	},
	"sk":
	{
		"bends": "Lano sa ohne okolo každého rohu.",
		"home": "Je to jediná cesta domov.",
		"cut": "Skala ho pretne.",
		"beast": "Zvery sa ho držia.",
		"hearts": "Sedem baní. Sedem sŕdc.",
	}
}

var _cover: ColorRect
var _words: Label
## Words of this shot as from, to, text.
var _captions: Array[Array] = []
## True while the bot plays the shot, else the cues do.
var _by_bot: bool = false
var _keeps_air: bool = true
## How much closer than in play the picture is: a trailer is watched in a small window.
var _near: float = 1.3
var _folder: String = ""
## Name of the picture that is due, and the second of its shot. Empty while a film is made.
var _photo: String = ""
var _photo_at: float = 0.0
var _photo_money: int = 0


func _tour() -> void:
	# The project starts in a smaller window, and a frame around it would take from the height.
	get_window().borderless = true
	get_window().size = SIZE
	get_window().position = DisplayServer.screen_get_position(get_window().current_screen)
	_build_cover()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	await _wait(1.2)
	if argument != "photos":
		await _play(argument)
		# A film is not made in real time: a late frame is the disk, and nobody sees it.
		if OS.has_feature("movie"):
			_watch.hitches.clear()
		return
	_folder = DevTools.argument(DevTools.user_arguments(), "--out")
	_cover.visible = false
	for photo: Array in PHOTOS:
		_photo = photo[0]
		_photo_at = photo[2]
		_photo_money = photo[3]
		_captions.clear()
		_by_bot = false
		_near = 1.3
		var shot: String = photo[1]
		await _play(shot)
		if photo != PHOTOS[-1]:
			await _leave_to_menu()


func _play(shot: String) -> void:
	match shot:
		"hook":
			await _shot_hook()
		"start":
			await _shot_start()
		"blast":
			await _shot_blast()
		"cut":
			await _shot_cut()
		"mole":
			await _shot_beast(HunterTable.Kind.MOLE, 2.7)
		"eel":
			await _shot_beast(HunterTable.Kind.EEL, 2.7)
		"kiln":
			await _shot_beast(HunterTable.Kind.SALAMANDER, 2.7)
		"crab":
			await _shot_beast(HunterTable.Kind.CRAB, 2.7)
		"vault":
			await _shot_played(60, 2, MineWorld.VAULT_ROW + 12, 2.7)
		"living":
			await _shot_played(83, 3, MineWorld.LIVING_ROW + 15, 2.7)
		"haul":
			await _shot_haul()
		"yard":
			await _shot_yard()
		"home":
			await _shot_home()
		"title":
			await _shot_title()
		_:
			await _shot_heart(shot.trim_prefix("heart").to_int())


func _build_cover() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_words = Label.new()
	_words.theme_type_variation = &"HeaderLabel"
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.add_theme_font_size_override("font_size", 76)
	_words.add_theme_constant_override("outline_size", 22)
	_words.add_theme_color_override("font_outline_color", Color("0a0710"))
	_words.add_theme_color_override("font_color", Color("fff3d6"))
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_words.offset_top = -190.0
	_words.offset_bottom = -70.0
	_words.modulate.a = 0.0
	layer.add_child(_words)
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_cover)


func _caption(from: float, to: float, key: String) -> void:
	var language: String = "sk" if TranslationServer.get_locale().begins_with("sk") else "en"
	_captions.append([from, to, WORDS[language][key]])


## Shows this many seconds. cues: second, action, pressed; done in the order they stand in.
func _roll(seconds: float, cues: Array[Array] = []) -> void:
	var game: Game = get_tree().current_scene as Game
	if not _photo.is_empty():
		seconds = _photo_at
		if game != null:
			game.view.moments._base_zoom = game.view.zoom * minf(_near, 1.0)
			game.profile.money = _photo_money
			game.hud._shown_money = float(_photo_money)
	elif game != null:
		game.hud.visible = false
		game.view.moments._base_zoom = game.view.zoom * _near
	for frame: int in BLACK_FRAMES:
		await get_tree().process_frame
	_cover.visible = false
	if game != null:
		_bot = MineBot.new()
	var next: int = 0
	var thought: int = -1
	for frame: int in roundi(seconds * FPS):
		var now: float = float(frame) / FPS
		while next < cues.size():
			var due: float = cues[next][0]
			if now < due:
				break
			var action: StringName = cues[next][1]
			var pressed: bool = cues[next][2]
			_set_action(action, pressed)
			next += 1
		if _photo.is_empty():
			_show_words(now)
		if game != null:
			if _keeps_air:
				game.sim.air = float(game.sim.gear.air_ticks)
			if _by_bot and game.sim.ticks != thought:
				thought = game.sim.ticks
				_bot.decide(game.sim)
			if _by_bot:
				_apply(_bot.move, _bot.reel, _bot.piton and thought % 6 < 3, _bot.dynamite)
		await get_tree().process_frame
	if not _photo.is_empty():
		await RenderingServer.frame_post_draw
		var began: int = Time.get_ticks_usec()
		var picture: Image = get_viewport().get_texture().get_image()
		_check(picture.get_size() == SIZE, "%s is %s" % [_photo, picture.get_size()])
		picture.save_png("%s/%s.png" % [_folder, _photo])
		FrameWatch.exclude(began)
		FrameWatch.note("~screenshot")
		_release_all()
		return
	_release_all()
	_cover.visible = true
	for frame: int in BLACK_FRAMES:
		await get_tree().process_frame


func _show_words(now: float) -> void:
	_words.modulate.a = 0.0
	for line: Array in _captions:
		var from: float = line[0]
		var to: float = line[1]
		if now < from or now > to:
			continue
		_words.text = line[2]
		_words.modulate.a = clampf(minf(now - from, to - now) / 0.2, 0.0, 1.0)


## A mine with this way dug in it and the miner at its end, his cable round every corner.
func _way_mine(seed_value: int, station: int, turns: Array[Vector2i]) -> MineSim:
	var began: int = Time.get_ticks_usec()
	var sim: MineSim = MineSim.new(seed_value, KIT, null, CableTable.LINE)
	sim.goal_layer = 9
	if station > 0:
		sim.begin_at_station(station)
	var way: Array[Vector2i] = []
	var at: Vector2i = sim.anchor
	for turn: Vector2i in turns:
		for step: int in absi(turn.x) + absi(turn.y):
			at += turn.sign()
			way.append(at)
	for cell: Vector2i in way:
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				var beside: Vector2i = cell + Vector2i(x, y)
				if MineWorld.in_grid(beside.x, beside.y) and beside.y > sim.anchor.y + 2:
					if not sim.world.is_solid(beside.x, beside.y):
						sim.world.set_tile(
							beside.x,
							beside.y,
							HUNT_ROCK[clampi(MineWorld.layer_of(beside.y), 1, 5) - 1]
						)
	for cell: Vector2i in way:
		sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	for cell: Vector2i in way:
		_step_to(sim, cell)
	sim.rocks.clear()
	sim.wobbles.clear()
	sim.events.clear()
	FrameWatch.exclude(began)
	return sim


## The cable lies round every corner he dug, and it takes him back the way he came.
func _shot_hook() -> void:
	var sim: MineSim = _way_mine(43, 0, CORNERS)
	for down: int in range(1, 3):
		sim.world.set_tile(sim.cell.x, sim.cell.y + down, Tiles.GOLD)
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	_near = 0.92
	_caption(0.2, 2.4, "bends")
	await _roll(
		5.2,
		[
			[0.0, &"move_down", true],
			[0.5, &"move_down", false],
			[0.6, &"action_primary", true],
		]
	)


## The bot goes on digging where it is.
func _shot_played(seed_value: int, station: int, depth: int, seconds: float) -> void:
	var sim: MineSim = _played(seed_value, station, depth)
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	_by_bot = true
	await _roll(seconds)


## A stick of dynamite in good ground, and up out of its way.
func _shot_blast() -> void:
	var turns: Array[Vector2i] = [Vector2i(0, 29), Vector2i(3, 0), Vector2i(0, 5)]
	var sim: MineSim = _way_mine(47, 0, turns)
	sim.water.clear()
	for x: int in range(-2, 3):
		for y: int in range(1, 4):
			var at: Vector2i = sim.cell + Vector2i(x, y)
			if sim.world.is_solid(at.x, at.y) and (x + y) % 2 == 0:
				sim.world.set_tile(at.x, at.y, Tiles.GOLD)
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	# After a timer the game has read its keys of this frame already: a tap now would be lost.
	await get_tree().process_frame
	_set_action(&"use_dynamite", true)
	for frame: int in 4:
		await get_tree().process_frame
	_set_action(&"use_dynamite", false)
	await _hold(&"action_primary", 0.15)
	await _wait(0.9)
	await _roll(2.7, [[1.6, &"move_down", true]])


## He digs under a boulder and on; it comes down on the cable behind him.
func _shot_cut() -> void:
	var turns: Array[Vector2i] = [Vector2i(0, 30), Vector2i(2, 0)]
	var sim: MineSim = _way_mine(44, 0, turns)
	var cell: Vector2i = sim.cell
	sim.world.set_tile(cell.x + 1, cell.y - 1, Tiles.BOULDER)
	sim.world.set_tile(cell.x + 1, cell.y, Tiles.CLAY)
	for x: int in range(2, 4):
		sim.world.set_tile(cell.x + x, cell.y, Tiles.EMPTY)
	for y: int in range(1, 6):
		sim.world.set_tile(cell.x + 3, cell.y + y, Tiles.EMPTY)
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	game.sim.sheath_left = 0
	_caption(0.5, 2.5, "cut")
	await _roll(
		2.7, [[0.0, &"move_right", true], [0.5, &"move_right", false], [0.5, &"move_down", true]]
	)


## A beast comes and takes hold of the cable over him.
func _shot_beast(kind: int, seconds: float) -> void:
	var sim: MineSim = _hunt_mine(kind)
	if kind == HunterTable.Kind.MOLE:
		sim = _way_mine(HUNT_SEED, 0, CORNERS)
		sim.tales.open = true
		sim.tales.trip = 7
		sim.away = 20
		sim.tales.hunter.sleep_at(sim.cell + Vector2i(-5, -3), kind, kind)
	else:
		_give_ground(sim, kind)
	var game: Game = await _hunt_with(sim)
	if game == null:
		return
	_near = 1.0
	var beast: MineHunter = game.sim.tales.hunter
	await _hunt_until(game, func() -> bool: return beast.mood == MineHunter.Mood.LUNGE, 20.0, true)
	if kind == HunterTable.Kind.SALAMANDER:
		var near: Callable = func() -> bool: return beast.gap_to(game.sim.cell) <= 9
		await _hunt_until(game, near, 12.0, false)
	else:
		if kind == HunterTable.Kind.MOLE:
			_caption(0.2, 2.4, "beast")
	await _roll(seconds)


## The plain rock of the staged shaft gets back what grows in this layer, but no holes.
func _give_ground(sim: MineSim, kind: int) -> void:
	var grown: MineWorld = MineWorld.generate_career(HUNT_SEED + 8, NatureTable.PLAIN)
	for x: int in range(1, MineWorld.WIDTH - 1):
		for y: int in range(sim.cell.y - 14, sim.cell.y + 12):
			var tile: int = grown.tile(x, y)
			if sim.world.tile(x, y) != HUNT_ROCK[kind - 1] or tile == Tiles.BOULDER:
				continue
			if grown.is_solid(x, y):
				sim.world.set_tile(x, y, tile)


## One of the seven hearts in its chamber, and his hand on it.
func _shot_heart(heart: int) -> void:
	var game: Game = await _in_the_chamber(heart, 3)
	if game != null:
		if heart == 1:
			_caption(0.2, 1.8, "hearts")
		await _roll(2.0, [[0.1, &"move_down", true]])


func _in_the_chamber(heart: int, above: int) -> Game:
	var world: MineWorld = MineWorld.generate_career(HUNT_SEED + heart, heart)
	var sim: MineSim = MineSim.new(world.seed_value, HEART_KIT, world)
	sim.goal_layer = DemoRules.LAST_LAYER
	sim.gifts = PackedInt32Array([HeartTable.Gift.UNDER])
	sim.begin_at_station(3)
	var home: Vector2i = sim.heart_home
	for y: int in range(sim.anchor.y, home.y):
		sim.world.set_tile(home.x, y, Tiles.EMPTY)
	sim.cell = home + Vector2i(0, -above)
	sim.prev_cell = sim.cell
	sim.water.clear()
	MineCable.restring(sim, MineWorld.HEART_STATION)
	var game: Game = await _hunt_with(sim)
	if game != null:
		await _wait(0.8)
	return game


## The heavy heart on his cable, up and up.
func _shot_haul() -> void:
	var game: Game = await _in_the_chamber(NatureTable.PLAIN, 1)
	if game == null:
		return
	_set_action(&"move_down", true)
	for frame: int in 120:
		if game.sim.carries_heart:
			break
		await get_tree().process_frame
	_release_all()
	await _wait(0.5)
	await _roll(5.2, [[0.2, &"action_primary", true]])


## Home with a full bag, and what all of it was for.
func _shot_yard() -> void:
	var owner: Profile = yard_profile("master")
	# He has earned them all: no banner lies over the yard.
	owner.feats.assign(AchievementTable.IDS)
	var game: Game = await _yard_game(owner)
	_near = 1.0
	if game == null:
		return
	await _wait(0.6)
	await _hold(&"move_down", 0.8)
	game.sim.cargo[0] = 4
	game.sim.cargo[1] = 4
	await _roll(4.0, [[0.0, &"action_primary", true], [1.2, &"action_primary", false]])


## Down from the yard, and the winch turns over him.
func _shot_start() -> void:
	var owner: Profile = yard_profile("rich")
	owner.feats.assign(AchievementTable.IDS)
	var game: Game = await _yard_game(owner)
	_near = 1.0
	if game == null:
		return
	await _wait(0.6)
	await _roll(2.7, [[1.0, &"move_down", true]])


## The last metres with the heart: it comes up into the yard on the turning winch.
func _shot_home() -> void:
	var owner: Profile = yard_profile("master")
	owner.feats.assign(AchievementTable.IDS)
	var sim: MineSim = MineSim.new(4, owner.levels.duplicate(), null, CableTable.LINE)
	sim.max_depth = MineWorld.HEART_ROW
	sim.deepest_layer = 5
	for y: int in HOME_ROW + 1:
		sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
		_step_to(sim, Vector2i(MineWorld.SHAFT_X, y))
	sim.heart = HeartRule.of(sim)
	sim.carries_heart = true
	var game: Game = await _continue_with(sim, owner)
	_near = 1.0
	if game == null:
		return
	_caption(0.4, 3.0, "home")
	await _roll(5.2, [[0.3, &"action_primary", true], [3.0, &"action_primary", false]])


## The name is let down on its cable into the key picture, and the heart in it beats.
func _shot_title() -> void:
	var began: int = Time.get_ticks_usec()
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 110
	add_child(layer)
	var still: TextureRect = _picture(layer, Art.paint("haul", SIZE, 6, false, 0.2))
	var swollen: TextureRect = _picture(layer, Art.paint("haul", SIZE, 6, false, 1.0))
	var title: TextureRect = _picture(layer, Art.logo(Vector2i(1152, 648), 6))
	swollen.visible = false
	FrameWatch.exclude(began)
	var rest: Vector2 = Vector2(48.0, 200.0)
	title.position = rest - Vector2(0.0, 900.0)
	await _wait(0.5)
	var fall: Tween = create_tween()
	fall.tween_interval(float(BLACK_FRAMES) / FPS + 0.2)
	fall.tween_property(title, "position", rest, 1.0).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	var pulse: Tween = create_tween().set_loops()
	pulse.tween_interval(0.95)
	pulse.tween_property(swollen, "visible", true, 0.0)
	pulse.tween_interval(0.3)
	pulse.tween_property(swollen, "visible", false, 0.0)
	await _roll(5.2)
	pulse.kill()
	still.queue_free()


func _picture(layer: CanvasLayer, image: Image) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = ImageTexture.create_from_image(image)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(rect)
	return rect
