extends Node
## Changes scenes behind the cage door and hosts the global overlay (door, toasts).
## Knows scene paths, nothing about game rules.

signal scene_changed(path: String)

const HIDDEN_FRAMES: int = 5
const MAIN_MENU: String = "res://src/ui/main_menu/main_menu.tscn"
const GAME: String = "res://src/game/game.tscn"
const FADE_SECONDS: float = 0.26
const OVERLAY_LAYER: int = 100

var is_transitioning: bool = false

var _layer: CanvasLayer
var _doors: LiftDoors
var _toast: Toast


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = OVERLAY_LAYER
	add_child(_layer)
	_toast = Toast.new()
	_layer.add_child(_toast)
	_doors = LiftDoors.new()
	_doors.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_doors)
	Events.toast_requested.connect(_toast.show_message)
	Events.feat_earned.connect(_toast.show_feat)
	DevTools.attach_if_requested(self)


## While a mine runs it is asked before a medal comes up. An empty Callable for nobody.
func hold_medals(asks: Callable) -> void:
	_toast.may_praise = asks


func go_to_menu() -> void:
	go_to(MAIN_MENU)


## The mine is dug while the screen fades.
func go_to_game() -> void:
	if not is_transitioning:
		DescentStart.dig_early()
	go_to(GAME)


## Shuts the door, swaps the scene, opens it. Calls made during a transition are ignored.
func go_to(path: String) -> void:
	if is_transitioning:
		return
	is_transitioning = true
	var root: Window = get_tree().root
	root.gui_disable_input = true
	_doors.mouse_filter = Control.MOUSE_FILTER_STOP
	# Read while the screen fades, so that the swap has nothing to wait for.
	var asked: Error = ResourceLoader.load_threaded_request(path)
	await _shut(1.0)
	get_tree().paused = false
	await _swap(path, asked)
	# The first pictures of a scene take longest to draw. They stay behind the black screen.
	for frame: int in HIDDEN_FRAMES:
		await get_tree().process_frame
		FrameWatch.note(FrameWatch.SCENE)
	await _shut(0.0)
	_doors.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.gui_disable_input = false
	is_transitioning = false
	scene_changed.emit(path)


## The swap is spread over three frames behind the black screen, so that none of them is
## long: the new scene is built, then the old one is freed, then the new one starts.
func _swap(path: String, asked: Error) -> void:
	var tree: SceneTree = get_tree()
	var began: int = Time.get_ticks_usec()
	var scene: PackedScene = null
	if asked == OK:
		scene = ResourceLoader.load_threaded_get(path)
	FrameWatch.span("load", began)
	var fresh: Node = null
	if scene != null:
		began = Time.get_ticks_usec()
		fresh = scene.instantiate()
		FrameWatch.span("instance", began)
	FrameWatch.note(FrameWatch.SCENE)
	if fresh == null:
		push_error("Cannot open scene %s" % path)
		return
	await tree.process_frame
	began = Time.get_ticks_usec()
	tree.unload_current_scene()
	FrameWatch.span("free old", began)
	FrameWatch.note(FrameWatch.SCENE)
	await tree.process_frame
	began = Time.get_ticks_usec()
	tree.root.add_child(fresh)
	tree.current_scene = fresh
	FrameWatch.span("start new", began)
	FrameWatch.note(FrameWatch.SCENE)
	# What the new scene left for the end of the frame (layout, deferred calls) is measured too.
	_after_start.call_deferred(Time.get_ticks_usec())


func _after_start(since_usec: int) -> void:
	FrameWatch.span("deferred", since_usec)


## Text of the toast on screen, "" when none is shown.
func toast_text() -> String:
	return _toast.current_text()


## The toast on screen or waiting for room, then the ones after it.
func toasts_pending() -> PackedStringArray:
	return _toast.pending()


func quit_game() -> void:
	Settings.save()
	Save.save_game()
	Platform.backend.shutdown()
	Audio.leave()


func _shut(closed: float) -> void:
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var seconds: float = FADE_SECONDS * (0.5 if Juice.reduced_motion else 1.0)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if closed > 0.5 else Tween.EASE_OUT)
	tween.tween_property(_doors, "closed", closed, seconds)
	await tween.finished
