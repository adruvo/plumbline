class_name LettersAhead
extends Control
## Draws the letters of the HUD with their dark rims once, where nobody sees them and one kind
## a frame: the first nameplate or tip would else stop the mine while all of them are drawn.

static var _drawn: Dictionary[StringName, bool] = {}

## Kind of label and its size.
var _sizes: Dictionary[StringName, int] = {}
var _label: Label


static func create(sizes: Dictionary[StringName, int]) -> LettersAhead:
	var made: LettersAhead = LettersAhead.new()
	made._sizes = sizes
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.modulate.a = 0.0
	return made


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _label != null:
		_label.queue_free()
		_label = null
	for kind: StringName in _sizes:
		if not _drawn.has(kind):
			_drawn[kind] = true
			_show(kind)
			return
	queue_free()


func _show(kind: StringName) -> void:
	_label = Label.new()
	_label.theme_type_variation = kind
	_label.add_theme_font_size_override("font_size", _sizes[kind])
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.text = UiArt.LETTERS
	# Both lines of the nameplate write in capitals only.
	_label.uppercase = kind != &"TipLabel"
	add_child(_label)
