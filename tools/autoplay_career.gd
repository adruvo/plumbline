extends "res://tools/autoplay_lodes.gd"
## A whole career with one device alone, from the first launch to the heart: "career_pad" with
## a pad, "career_touch" with fingers on the controls of a phone. The bot decides where to dig,
## but every step, every button of every page goes in as an event of that device. A button the
## d-pad cannot walk to, or one that is not on the screen under a finger, is a failure.

const MOST_MINUTES: float = 60.0
## Seconds of real time one trip may take.
const TRIP_SECONDS: float = 200.0
const SIDES: Dictionary[int, JoyButton] = {
	SIDE_LEFT: JOY_BUTTON_DPAD_LEFT,
	SIDE_TOP: JOY_BUTTON_DPAD_UP,
	SIDE_RIGHT: JOY_BUTTON_DPAD_RIGHT,
	SIDE_BOTTOM: JOY_BUTTON_DPAD_DOWN,
}

## True while the tour plays with fingers alone: the actions that are held, and by which finger.
var _touch_only: bool = false
var _touch_held: Dictionary[StringName, int] = {}
var _wheel: Vector2i = Vector2i.ZERO
var _seconds: float = 0.0
var _sends: int = 0
var _strikes: int = 0
var _mines: int = 1


func _whole_career(device: String) -> void:
	_pad_only = device == "pad"
	_touch_only = device == "touch"
	TouchControls.force_visible = _touch_only
	await _expect_scene("MainMenu")
	await _wait(0.6)
	var menu: Node = get_tree().current_scene
	menu.call("_open_first_launch")
	await _wait(0.6)
	await _shot("first_launch")
	await _choose(menu.find_child("Back", true, false) as Button)
	await _wait(0.6)
	await _choose(menu.find_child("Play", true, false) as Button)
	await _wait(1.6)
	var next_shot: float = 0.0
	while _seconds < MOST_MINUTES * 60.0 and not _failed:
		await _expect_scene("Game")
		var game: Game = _game()
		if game == null:
			break
		if game.overlay() != null:
			await _answer(game)
			continue
		if game.sim.state != MineSim.State.PLAYING:
			await _wait(0.2)
			continue
		var began: int = game.sim.ticks
		await _one_trip(game)
		_seconds += float(game.sim.ticks - began) / 60.0
		if _seconds >= next_shot:
			next_shot = _seconds + 60.0
			await _shot("minute_%02d_row%d" % [int(_seconds / 60.0), game.sim.max_depth])
		if game.sim.state == MineSim.State.WON:
			await _wait(4.0)
			await _shot("heart_up")
			var told: String = "%s, the heart is up after %.1f minutes, %d mines, %d bags sent"
			print("AUTOPLAY CAREER: " + told % [device, _seconds / 60.0, _mines, _sends])
			print("AUTOPLAY CAREER: %d strikes, %d coins" % [_strikes, game.profile.money])
			await _leave_the_end(game)
			return
		if game.sim.state == MineSim.State.LOST:
			await _wait(3.0)
			await _leave_the_end(game)
			continue
		if not _failed:
			await _visit_the_shop(game)
	_check(false, "a whole career ends with the heart")


## Out with the bot and home again, through the device.
func _one_trip(game: Game) -> void:
	var dives: int = game.sim.dives
	var sent: int = game.sim.tally.get("sent", 0)
	var struck: int = game.sim.tally.get("strikes", 0)
	Engine.time_scale = FAST
	var stop: Callable = func() -> bool:
		var over: bool = game.sim.state != MineSim.State.PLAYING or game.sim.dives > dives
		return over or (game.overlay() != null and not game.overlay() is RelicPopup)
	_check(await _bot_play(stop, TRIP_SECONDS, _call_for_harness.bind(game)), "a trip ends")
	if game.sim.state == MineSim.State.PLAYING and game.overlay() == null:
		await _climb_out(game)
	Engine.time_scale = 1.0
	_release_all()
	var words: String = "minute %.1f, dive %d, row %d, %d coins, carries the heart: %s, %s"
	var now: MineSim = game.sim
	var told: Array = [now.ticks / 3600.0, now.dives, now.max_depth, game.profile.money]
	told.append_array([now.carries_heart, now.tally])
	print("AUTOPLAY TRIP: " + words % told)
	_sends += game.sim.tally.get("sent", 0) - sent
	_strikes += game.sim.tally.get("strikes", 0) - struck


## With the heart on the cable the keeper sends a harness down: one press, held for a frame.
func _call_for_harness(game: Game) -> void:
	var asks: bool = game.sim.carries_heart and not game.sim.tally.has("harness")
	var offered: bool = asks and not game.hud.prompt_label().is_empty()
	_set_action(&"open_shop", offered and game.sim.ticks % 20 < 10)


## A page that asks something: charts, the cable, two relics.
func _answer(game: Game) -> void:
	var page: Control = game.overlay()
	await _wait(0.6)
	if page is ChartScreen:
		var charts: ChartScreen = page
		await _choose(charts.card(0))
	elif page is CableScreen:
		var cables: CableScreen = page
		await _choose(cables.card(CableTable.LINE))
		if is_instance_valid(cables) and game.overlay() == cables:
			# On a phone the first touch shows a cable, the button under the text takes it.
			var take: Button = cables.find_child("Take", true, false) as Button
			await _choose(take if take != null else cables.card(CableTable.LINE))
	elif page is RelicPopup:
		var chest: RelicPopup = page
		await _choose(chest.continue_button())
	elif page is ShopScreen:
		await _close(game)
	await _wait(0.6)
	_check(not is_instance_valid(page) or game.overlay() != page, "a page is answered")


func _visit_the_shop(game: Game) -> void:
	await _wait(0.4)
	if game.overlay() != null or not _standing_at_base(game):
		return
	if _pad_only:
		await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	else:
		var touch: TouchControls = game.find_child("TouchControls", true, false) as TouchControls
		var door: TouchKey = touch.button(&"open_shop")
		_check(door.is_visible_in_tree(), "the way into the shop is under the thumb")
		await _tap(door.center())
	await _wait(0.6)
	var shop: ShopScreen = game.overlay() as ShopScreen
	_check(shop != null, "the shop opens")
	if shop == null:
		return
	var copy: Profile = Profile.from_dict(game.profile.to_dict())
	for id: StringName in ShopAdvice.shop(copy):
		await _choose(shop.card(id))
	_check(game.profile.money == copy.money, "everything is bought by hand")
	if game.sim.empty_dives >= Career.GIVE_UP_DIVES and shop.new_mine_button().visible:
		_mines += 1
		Game.forced_seed += 1
		await _choose(shop.new_mine_button())
		await _wait(0.5)
		var dialog: ConfirmDialog = shop.find_child("ConfirmDialog", true, false) as ConfirmDialog
		_check(dialog != null, "a new mine asks first")
		if dialog != null:
			await _choose(dialog.confirm_button())
		await _wait(1.8)
		return
	await _close(game)


func _close(game: Game) -> void:
	if _pad_only:
		await _pad(JOY_BUTTON_B)
	else:
		await _choose(game.overlay().find_child("Close", true, false) as Button)
	await _wait(0.4)
	_check(game.overlay() == null, "the page closes")


func _leave_the_end(game: Game) -> void:
	var end: RunEndScreen = game.overlay() as RunEndScreen
	_check(end != null, "the descent has an end page")
	if end == null:
		return
	# After the heart its way up is shown first.
	for second: int in 90:
		if end.is_inside_tree() and end.again_button().is_visible_in_tree():
			break
		await _wait(1.0)
	await _wait(1.0)
	await _shot("end")
	_mines += 1
	Game.forced_seed += 1
	await _choose(end.again_button())
	await _wait(1.8)


## Presses a button the way this device does it.
func _choose(target: Button) -> void:
	_check(target != null and target.is_visible_in_tree(), "there is something to press")
	if target == null or not target.is_visible_in_tree():
		return
	if not _pad_only:
		await _show_whole(target)
		var middle: Vector2 = target.get_global_rect().get_center()
		var seen: bool = get_viewport().get_visible_rect().has_point(middle)
		_check(seen, "%s is on the screen" % target.name)
		await _tap(middle)
		return
	var began: int = Time.get_ticks_usec()
	var way: Array[int] = _way_to(target)
	FrameWatch.exclude(began)
	var focus: Control = get_viewport().gui_get_focus_owner()
	_check(focus == target or not way.is_empty(), "the d-pad reaches %s" % target.name)
	for side: int in way:
		await _pad(SIDES[side])
	focus = get_viewport().gui_get_focus_owner()
	_check(focus == target, "the d-pad stands on %s" % target.name)
	await _pad(JOY_BUTTON_A)


## A page that scrolls is pushed with the finger until the button is in sight.
func _show_whole(target: Control) -> void:
	var node: Node = target.get_parent()
	while node != null and not node is ScrollContainer:
		node = node.get_parent()
	if node == null:
		return
	var page: ScrollContainer = node
	for push: int in 12:
		var box: Rect2 = page.get_global_rect()
		var at: Vector2 = target.get_global_rect().get_center()
		if box.has_point(at):
			return
		var by: float = clampf(box.get_center().y - at.y, -box.size.y * 0.4, box.size.y * 0.4)
		await _swipe(box.get_center() - Vector2(0.0, by * 0.5), Vector2(0.0, by))


## The presses of the d-pad that lead from where the focus is to a control, by the ways the
## engine itself would go.
func _way_to(target: Control) -> Array[int]:
	var start: Control = get_viewport().gui_get_focus_owner()
	var ways: Dictionary[Control, Array] = {}
	if start == null or start == target:
		return []
	ways[start] = []
	var open: Array[Control] = [start]
	while not open.is_empty():
		var from: Control = open.pop_front()
		for side: int in SIDES:
			# A slider and a row of choices keep left and right for themselves.
			if not from is BaseButton and (side == SIDE_LEFT or side == SIDE_RIGHT):
				continue
			var to: Control = from.find_valid_focus_neighbor(side as Side)
			if to == null or ways.has(to):
				continue
			var way: Array = ways[from].duplicate()
			way.append(side)
			ways[to] = way
			if to == target:
				var steps: Array[int] = []
				steps.assign(way)
				return steps
			open.append(to)
	return []


func _take_relic(page: RelicPopup) -> void:
	if _touch_only and page != null:
		await _choose(page.continue_button())
	else:
		await super(page)


func _set_action(action: StringName, pressed: bool) -> void:
	if not _touch_only:
		super(action, pressed)
		return
	var game: Game = get_tree().current_scene as Game
	if game == null:
		return
	var touch: TouchControls = game.find_child("TouchControls", true, false) as TouchControls
	if touch == null or (pressed and not touch.listens):
		return
	for way: Vector2i in DIRECTIONS:
		if DIRECTIONS[way] == action:
			_steer(touch, way, pressed)
			return
	if _touch_held.has(action) == pressed:
		return
	var key: TouchKey = touch.button(action)
	if pressed:
		if not key.is_visible_in_tree():
			return
		_touch_held[action] = 1 + _touch_held.size()
		_finger(_touch_held[action], key.center(), true)
	else:
		_finger(_touch_held[action], key.center(), false)
		_touch_held.erase(action)


## The left thumb rests on the wheel and is pushed to one side of it.
func _steer(touch: TouchControls, way: Vector2i, pressed: bool) -> void:
	var middle: Vector2 = touch.button(&"").center()
	if pressed and _wheel != way:
		var at: Vector2 = middle + Vector2(way) * TouchControls.PAD * 0.34
		if _wheel == Vector2i.ZERO:
			_finger(0, at, true)
		else:
			var drag: InputEventScreenDrag = InputEventScreenDrag.new()
			drag.position = get_viewport().get_screen_transform() * at
			Input.parse_input_event(drag)
		_wheel = way
	elif not pressed and _wheel == way:
		_finger(0, middle, false)
		_wheel = Vector2i.ZERO


func _finger(number: int, at: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = number
	event.pressed = pressed
	event.position = get_viewport().get_screen_transform() * at
	Input.parse_input_event(event)


func _tap(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		_finger(0, at, pressed)
		await _wait(0.06)
	await _wait(0.12)


func _swipe(from: Vector2, by: Vector2) -> void:
	_finger(0, from, true)
	for step: int in 8:
		await _wait(0.02)
		var drag: InputEventScreenDrag = InputEventScreenDrag.new()
		drag.position = get_viewport().get_screen_transform() * (from + by * float(step + 1) / 8.0)
		drag.relative = get_viewport().get_screen_transform().basis_xform(by / 8.0)
		Input.parse_input_event(drag)
	_finger(0, from + by, false)
	await _wait(0.3)
