class_name Parts
extends RefCounted
## Small pieces that several screens are built from.


## Darkens what lies behind a screen.
static func dim(screen: Control, amount: float) -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Palette.BACKGROUND_DEEP, amount)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(shade)


## The table of the winch house under a page of the main menu.
static func table(screen: Control) -> void:
	var under: WorkshopView = WorkshopView.new()
	under.is_table = true
	under.dim = 0.4
	screen.add_child(under)


## A list inside a scroll, with room for the ring round the focused card: a scroll cuts off
## whatever reaches past its edge.
static func ringed(list: Container) -> MarginContainer:
	var room: MarginContainer = MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 6)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(list)
	return room


## Things that come onto a page one after another, each with a small drop of its own size.
static func cascade(things: Array[Control], step: float = 0.03) -> void:
	if Juice.reduced_motion:
		return
	for at: int in things.size():
		var thing: Control = things[at]
		thing.modulate.a = 0.0
		thing.pivot_offset = thing.size * 0.5
		thing.scale = Vector2(0.9, 0.9)
		var tween: Tween = thing.create_tween().set_parallel()
		var wait: float = float(at) * step
		tween.tween_property(thing, "modulate:a", 1.0, 0.12).set_delay(wait)
		(
			tween
			. tween_property(thing, "scale", Vector2.ONE, 0.26)
			. set_delay(wait)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)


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
