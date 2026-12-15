class_name HintBar
extends HBoxContainer
## Row of input hints ("Enter Select", "A Select") that follows the last used device.
## Empty on touch; a HintPanel around it then draws nothing.

var _actions: Array[StringName] = []
var _labels: Array[String] = []


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.input_device_changed.connect(_on_device_changed)
	Events.setting_changed.connect(_on_setting_changed)
	_rebuild()


## actions and labels are parallel lists; labels are translation keys.
func set_hints(actions: Array[StringName], labels: Array[String]) -> void:
	_actions = actions
	_labels = labels
	if is_inside_tree():
		_rebuild()


## Glyph texts currently shown, in order. Used by tests.
func shown_glyphs() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for glyph: String in _glyphs():
		if not glyph.is_empty():
			result.append(glyph)
	return result


## The glyph of every action, "" where none is shown. On a pad the moves are one stick: the
## keys of the d-pad that belong to the same words become a single "LS".
func _glyphs() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var stick: bool = false
	for index: int in _actions.size():
		var action: StringName = _actions[index]
		var glyph: String = InputHints.glyph(action)
		if InputHints.device == InputGlyphs.Device.GAMEPAD and InputGlyphs.on_stick(action):
			glyph = "" if stick else InputGlyphs.STICK
			stick = _labels[index].is_empty() if index < _labels.size() else false
		else:
			stick = false
		result.append(glyph)
	return result


func _on_device_changed(_device: int) -> void:
	_rebuild()


func _on_setting_changed(key: StringName) -> void:
	if key == &"input_bindings" or key == &"":
		_rebuild()


func _rebuild() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var glyphs: PackedStringArray = _glyphs()
	# A key shown for the ones after it (the stick) still gets their word.
	var waiting: bool = false
	for index: int in mini(_actions.size(), _labels.size()):
		var glyph: String = glyphs[index]
		if glyph.is_empty():
			if waiting and not _labels[index].is_empty():
				_word(_labels[index])
				waiting = false
			continue
		waiting = _labels[index].is_empty()
		var cap: PanelContainer = PanelContainer.new()
		cap.theme_type_variation = &"KeycapPanel"
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var cap_label: Label = Label.new()
		cap_label.theme_type_variation = &"KeycapLabel"
		cap_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		cap_label.text = glyph
		cap.add_child(cap_label)
		add_child(cap)
		if _labels[index].is_empty():
			# Keys without a word of their own belong to the next one.
			continue
		_word(_labels[index])
	var panel: Node = get_parent()
	if panel is PanelContainer:
		var holder: PanelContainer = panel
		if holder.theme_type_variation == &"HintPanel":
			holder.self_modulate.a = 0.0 if shown_glyphs().is_empty() else 1.0


func _word(key: String) -> void:
	var text: Label = Label.new()
	text.theme_type_variation = &"DimLabel"
	text.text = key
	add_child(text)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(20.0, 0.0)
	add_child(gap)
