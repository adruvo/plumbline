class_name Parts
extends RefCounted
## Small pieces that several screens are built from.


## Darkens what lies behind a screen.
static func dim(screen: Control, amount: float) -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Palette.BACKGROUND_DEEP, amount)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(shade)


static func label(parent: Control, variation: StringName, text: String) -> Label:
	var made: Label = Label.new()
	made.theme_type_variation = variation
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


static func button(parent: Control, text: String, primary: bool) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.custom_minimum_size = Vector2(0.0, 80.0)
	if primary:
		made.theme_type_variation = &"PrimaryButton"
	parent.add_child(made)
	return made


## The money at the top right of a screen. Returns the number.
static func purse(header: Control) -> Label:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"HudPanel"
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	panel.add_child(row)
	row.add_child(HudIcon.create(HudIcon.Kind.COIN, 42.0))
	var money: Label = label(row, &"GoldLabel", "")
	money.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return money
