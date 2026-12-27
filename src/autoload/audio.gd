extends Node
## Plays sounds through pooled players on the SFX and UI buses; music is a MusicPlayer.
## Buttons get hover and click sounds automatically. No game rules here.

## What a phone does with its vibrator next to a sound.
const HAPTICS: Dictionary[StringName, Haptics.Kind] = {
	&"boom": Haptics.Kind.HEAVY,
	&"hurt": Haptics.Kind.HEAVY,
	&"cut": Haptics.Kind.HEAVY,
	&"rock_land": Haptics.Kind.MEDIUM,
	&"piton": Haptics.Kind.LIGHT,
	&"clang": Haptics.Kind.LIGHT,
	&"buy": Haptics.Kind.LIGHT,
	&"sold": Haptics.Kind.LIGHT,
	&"relic": Haptics.Kind.MEDIUM,
	&"win": Haptics.Kind.HEAVY,
}
const SFX_PLAYERS: int = 12
const UI_PLAYERS: int = 4
## Loud sounds that push the music down: how far (0..1) and for how many seconds.
const DUCKS: Dictionary[StringName, Vector2] = {
	&"boom": Vector2(0.6, 0.7),
	&"cut": Vector2(0.75, 1.2),
	&"rift": Vector2(0.6, 1.0),
	&"rumble": Vector2(0.4, 1.6),
	&"torn": Vector2(0.7, 1.0),
	&"blackout": Vector2(0.9, 1.6),
	&"win": Vector2(0.8, 1.4),
	&"relic": Vector2(0.6, 1.0),
	&"chest": Vector2(0.5, 1.2),
	&"station": Vector2(0.6, 1.2),
	&"layer": Vector2(0.4, 0.8),
	&"morning": Vector2(0.4, 1.5),
	&"low_air": Vector2(0.25, 0.15),
}
## Seconds of silence before the program ends.
const LEAVE_SECONDS: float = 0.12

var music: MusicPlayer = MusicPlayer.new()

var _streams: Dictionary[StringName, AudioStream] = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ui_players: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _next_ui: int = 0
var _ui_quiet_until_msec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	_ensure_bus(&"Music")
	_ensure_bus(&"SFX")
	_ensure_bus(&"UI")
	for index: int in SFX_PLAYERS:
		_sfx_players.append(_make_player(&"SFX"))
	for index: int in UI_PLAYERS:
		_ui_players.append(_make_player(&"UI"))
	music.name = "Music"
	add_child(music)
	# Without a sound device (servers, CI) nobody hears it, so nothing is rendered.
	if AudioServer.get_driver_name() != "Dummy":
		music.setup(MusicBook.themes())
	# Placeholder sounds generated in code. Register real streams over the same names.
	register(&"ui_hover", SfxSynth.hover())
	register(&"ui_click", SfxSynth.click())
	register(&"ui_confirm", SfxSynth.confirm())
	register(&"ui_back", SfxSynth.back())
	register(&"ui_error", SfxSynth.error())
	register(&"pickup", SfxSynth.pickup())
	get_tree().node_added.connect(_on_node_added)
	MineSounds.prepare()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		leave()


## Ends the program once everything is silent: the mixer lets go of a sound a moment after it was
## stopped, and one it still holds at the end is a leak.
func leave() -> void:
	for player: AudioStreamPlayer in get_tree().root.find_children(
		"*", "AudioStreamPlayer", true, false
	):
		player.stop()
	await get_tree().create_timer(LEAVE_SECONDS, true, false, true).timeout
	get_tree().quit()


func _exit_tree() -> void:
	MineSounds.all()
	MineSounds.yard()


func register(sound: StringName, stream: AudioStream) -> void:
	_streams[sound] = stream


func has_sound(sound: StringName) -> bool:
	return _streams.has(sound)


func play_sfx(sound: StringName, pitch_variation: float = 0.0) -> void:
	_next_sfx = _play(_sfx_players, _next_sfx, sound, pitch_variation)
	if HAPTICS.has(sound):
		Haptics.play(HAPTICS[sound])
	_make_room(sound)


## Plays at an exact pitch (ore streaks climb a scale) and volume.
func play_sfx_pitched(sound: StringName, pitch: float, volume_db: float = 0.0) -> void:
	if not _streams.has(sound):
		return
	var player: AudioStreamPlayer = _sfx_players[_next_sfx]
	player.stream = _streams[sound]
	player.pitch_scale = clampf(pitch, 0.1, 4.0)
	player.volume_db = volume_db
	player.play()
	_next_sfx = (_next_sfx + 1) % _sfx_players.size()
	_make_room(sound)


## Registers a whole set of streams, for example MineSounds.all().
func register_all(streams: Dictionary[StringName, AudioStreamWAV]) -> void:
	for sound: StringName in streams:
		_streams[sound] = streams[sound]


func stream_of(sound: StringName) -> AudioStream:
	return _streams.get(sound)


func play_ui(sound: StringName) -> void:
	if Time.get_ticks_msec() < _ui_quiet_until_msec:
		return
	_next_ui = _play(_ui_players, _next_ui, sound, 0.0)


## Silences UI sounds briefly, used when a screen moves focus by itself.
func quiet_ui(seconds: float = 0.15) -> void:
	_ui_quiet_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)


func _make_room(sound: StringName) -> void:
	if DUCKS.has(sound):
		music.duck(DUCKS[sound].x, DUCKS[sound].y)


func _play(
	players: Array[AudioStreamPlayer], next: int, sound: StringName, pitch_variation: float
) -> int:
	if not _streams.has(sound):
		push_warning("Unknown sound: %s" % sound)
		return next
	var player: AudioStreamPlayer = players[next]
	player.stream = _streams[sound]
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.volume_db = 0.0
	player.play()
	return (next + 1) % players.size()


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _ensure_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, &"Master")


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node
		# A button that moved to another parent is added a second time.
		if button.pressed.is_connected(play_ui.bind(&"ui_click")):
			return
		button.focus_entered.connect(play_ui.bind(&"ui_hover"))
		button.mouse_entered.connect(play_ui.bind(&"ui_hover"))
		button.pressed.connect(play_ui.bind(&"ui_click"))
