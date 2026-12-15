extends Node
## Tracks which input device the player used last so hints can show the right glyphs.

var device: int = InputGlyphs.Device.KEYBOARD
## The kind of pad that was used last, for the names of its buttons.
var family: InputGlyphs.Family = InputGlyphs.Family.XBOX
## Set while the Mobile autoload sends a key that no keyboard sent (Android back).
var locked: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.is_touchscreen_available() and OS.has_feature("mobile"):
		device = InputGlyphs.Device.TOUCH


func _input(event: InputEvent) -> void:
	if locked:
		return
	var seen: int = InputGlyphs.device_for_event(event)
	if seen == InputGlyphs.Device.GAMEPAD:
		var pad: InputGlyphs.Family = InputGlyphs.family_of(Input.get_joy_name(event.device))
		if pad != family:
			family = pad
			# The same device, other labels: the hints are rebuilt all the same.
			if device == InputGlyphs.Device.GAMEPAD:
				Events.input_device_changed.emit(device)
	if seen >= 0:
		set_device(seen)


func set_device(new_device: int) -> void:
	if new_device == device:
		return
	device = new_device
	Events.input_device_changed.emit(device)


## Glyph text for an action on the current device, for example "Enter" or "A".
func glyph(action: StringName) -> String:
	return InputGlyphs.action_text(action, device, family)
