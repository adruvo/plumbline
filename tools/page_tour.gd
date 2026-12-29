extends Node
## Opens every page of PageBook at every size, in every language and with words two fifths
## longer, and says what PageLook finds wrong. With a folder it also saves pictures (then not
## headless).
##
##   godot --headless --path . res://tools/page_tour.tscn -- [--size=1920x1080]
##       [--lang=en, sk, long, a language of the trial like pt_BR, or trial for all of them]
##       [--only=find] [--shots=E:/somewhere]

## Name of a size, its units and whether it is a phone. A window of 1280x720, 1920x1080 or
## 2560x1440 always has 1920x1080 units, with the largest text it has 1280x720.
const ROOMS: Array[Array] = [
	["1920x1080", Vector2i(1920, 1080), false],
	["1280x800", Vector2i(1920, 1200), false],
	["1920x1080 large text", Vector2i(1280, 720), false],
	["1280x800 large text", Vector2i(1280, 800), false],
	["390x844 window", Vector2i(1920, 4155), false],
	["540x960 window", Vector2i(1920, 3413), false],
	["phone 844x390", Vector2i(2337, 1080), true],
	["phone 960x540", Vector2i(1920, 1080), true],
	["phone 844x390 large text", Vector2i(1558, 720), true],
	["phone 960x540 large text", Vector2i(1280, 720), true],
]
const TONGUES: PackedStringArray = ["en", "sk", "long"]

var _shots: String = ""
var _room: SubViewport
var _where: String = ""
var _looked: int = 0
var _wrong: int = 0
var _told: Dictionary[String, int] = {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments: PackedStringArray = DevTools.user_arguments()
	_shots = DevTools.argument(arguments, "--shots")
	var only: String = DevTools.argument(arguments, "--only")
	var size: String = DevTools.argument(arguments, "--size")
	var tongue: String = DevTools.argument(arguments, "--lang")
	Juice.reduced_motion = true
	for kind: Array in ROOMS:
		if not size.is_empty() and kind[0] != size:
			continue
		for words: String in _tongues(tongue):
			await _look_at(kind, words, only)
	for line: String in _told:
		print("%3d x %s" % [_told[line], line])
	print("Looked at %d pages, %d of them wrong" % [_looked, _wrong])
	PageWords.drop_long()
	PageWords.drop_trials()
	get_tree().quit(1 if _wrong > 0 else 0)


static func _tongues(asked: String) -> PackedStringArray:
	if asked == "trial":
		return PageWords.trial_languages()
	return TONGUES if asked.is_empty() else PackedStringArray([asked])


func _look_at(kind: Array, words: String, only: String) -> void:
	var units: Vector2i = kind[1]
	var is_phone: bool = kind[2]
	_where = "%s, %s" % [kind[0], words]
	Mobile.pretend_phone(is_phone)
	if words == "long":
		PageWords.use_long()
	elif words in PageWords.trial_languages():
		PageWords.use_trial(words)
	else:
		TranslationServer.set_locale(words)
	_room = SubViewport.new()
	_room.size = units
	_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_room)
	await PageBook.turn(_room, _told_of, only)
	_room.queue_free()
	await get_tree().process_frame


func _told_of(name: String, step: int, wrong: PackedStringArray) -> void:
	_looked += 1
	_wrong += 1 if not wrong.is_empty() else 0
	for line: String in wrong:
		var said: String = "%s | %s | %s" % [_where, name, line]
		_told[said] = _told.get(said, 0) + 1
	if _shots.is_empty():
		return
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var file: String = "%s_%s_%02d.png" % [_where.replace(", ", "_"), name, step]
	_room.get_texture().get_image().save_png(_shots.path_join(file.replace(" ", "_")))
