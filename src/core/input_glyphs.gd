class_name InputGlyphs
extends RefCounted
## Text glyphs for input hints, chosen by the device the player used last.
## Replace the text with icon textures per game if wanted; the lookup stays the same.

enum Device { KEYBOARD, GAMEPAD, TOUCH }
## Which names the face buttons of a pad carry. Godot numbers them by place (A is the bottom
## one), the labels differ: the Steam Deck and Xbox pads say A B X Y, PlayStation pads show
## shapes, Nintendo pads swap the letters.
enum Family { XBOX, PLAYSTATION, NINTENDO }

const STICK_DEADZONE: float = 0.5
const PHONE_KEYS: Array[Key] = [KEY_BACK, KEY_MENU, KEY_VOLUMEDOWN, KEY_VOLUMEUP, KEY_VOLUMEMUTE]
## The left stick, for the moves shown as one key.
const STICK: String = "LS"
## Keys with a name that is a word. The others are letters or signs of the keyboard.
const KEY_WORDS: Dictionary[Key, String] = {
	KEY_SPACE: "INPUT_SPACE",
	KEY_LEFT: "INPUT_LEFT",
	KEY_RIGHT: "INPUT_RIGHT",
	KEY_UP: "INPUT_UP",
	KEY_DOWN: "INPUT_DOWN",
}
const PAD_BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "LS",
	JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_DPAD_UP: "D-Up",
	JOY_BUTTON_DPAD_DOWN: "D-Down",
	JOY_BUTTON_DPAD_LEFT: "D-Left",
	JOY_BUTTON_DPAD_RIGHT: "D-Right",
}

const PLAYSTATION_BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "Cross",
	JOY_BUTTON_B: "Circle",
	JOY_BUTTON_X: "Square",
	JOY_BUTTON_Y: "Triangle",
	JOY_BUTTON_BACK: "Share",
	JOY_BUTTON_START: "Options",
	JOY_BUTTON_LEFT_SHOULDER: "L1",
	JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3",
}
const NINTENDO_BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "B",
	JOY_BUTTON_B: "A",
	JOY_BUTTON_X: "Y",
	JOY_BUTTON_Y: "X",
	JOY_BUTTON_BACK: "-",
	JOY_BUTTON_START: "+",
	JOY_BUTTON_LEFT_SHOULDER: "L",
	JOY_BUTTON_RIGHT_SHOULDER: "R",
}


## The family of a pad from the name the system gives it.
static func family_of(pad_name: String) -> Family:
	var lower: String = pad_name.to_lower()
	for mark: String in ["playstation", "dualsense", "dualshock", "ps4", "ps5", "sony"]:
		if lower.contains(mark):
			return Family.PLAYSTATION
	for mark: String in ["nintendo", "switch", "pro controller", "joy-con"]:
		if lower.contains(mark):
			return Family.NINTENDO
	return Family.XBOX


## Device an event belongs to, or -1 when the event should not switch hints (mouse motion,
## stick noise, the mouse click Godot makes from a touch).
static func device_for_event(event: InputEvent) -> int:
	if event is InputEventKey:
		# Phones send their own buttons as keys; that does not mean a keyboard is there.
		var key: InputEventKey = event
		return -1 if key.keycode in PHONE_KEYS else Device.KEYBOARD
	if event is InputEventJoypadButton:
		return Device.GAMEPAD
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		return Device.GAMEPAD if absf(motion.axis_value) >= STICK_DEADZONE else -1
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		return Device.TOUCH
	if event is InputEventMouseButton:
		return -1 if event.device == InputEvent.DEVICE_ID_EMULATION else Device.KEYBOARD
	return -1


## Short label for one event, for example "Space", "A" or "LS Left".
static func event_text(event: InputEvent, family: Family = Family.XBOX) -> String:
	if event is InputEventKey:
		var key: InputEventKey = event
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if KEY_WORDS.has(code):
			return TranslationServer.translate(KEY_WORDS[code])
		return OS.get_keycode_string(code)
	if event is InputEventJoypadButton:
		var button: InputEventJoypadButton = event
		var fallback: String = "Btn %d" % button.button_index
		var label: String = PAD_BUTTONS.get(button.button_index, fallback)
		if family == Family.PLAYSTATION:
			label = PLAYSTATION_BUTTONS.get(button.button_index, label)
		elif family == Family.NINTENDO:
			label = NINTENDO_BUTTONS.get(button.button_index, label)
		return label
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		var stick: String = "LS" if motion.axis <= JOY_AXIS_LEFT_Y else "RS"
		if motion.axis == JOY_AXIS_TRIGGER_LEFT:
			return ["LT", "L2", "ZL"][family]
		if motion.axis == JOY_AXIS_TRIGGER_RIGHT:
			return ["RT", "R2", "ZR"][family]
		var horizontal: bool = motion.axis == JOY_AXIS_LEFT_X or motion.axis == JOY_AXIS_RIGHT_X
		if horizontal:
			return _stick(stick, "INPUT_LEFT" if motion.axis_value < 0.0 else "INPUT_RIGHT")
		return _stick(stick, "INPUT_UP" if motion.axis_value < 0.0 else "INPUT_DOWN")
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		var word: String = TranslationServer.translate("INPUT_MOUSE")
		return word.format({"number": mouse.button_index})
	return ""


static func _stick(stick: String, way: String) -> String:
	var pattern: String = TranslationServer.translate("INPUT_STICK")
	return pattern.format({"stick": stick, "way": TranslationServer.translate(way)})


## True when the action is bound to a direction of the left stick.
static func on_stick(action: StringName) -> bool:
	if not InputMap.has_action(action):
		return false
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadMotion:
			var motion: InputEventJoypadMotion = event
			if motion.axis == JOY_AXIS_LEFT_X or motion.axis == JOY_AXIS_LEFT_Y:
				return true
	return false


## Glyph of the first binding of an action that matches the device. Empty for touch or
## when nothing is bound.
static func action_text(action: StringName, device: int, family: Family = Family.XBOX) -> String:
	if device == Device.TOUCH or not InputMap.has_action(action):
		return ""
	for event: InputEvent in InputMap.action_get_events(action):
		var is_pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
		if device == Device.GAMEPAD and is_pad:
			return event_text(event, family)
		if device == Device.KEYBOARD and event is InputEventKey:
			return event_text(event)
	return ""
