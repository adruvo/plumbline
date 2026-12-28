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


## Puts a box of pictures and words into a card. A card is a button, and a button stays as low as
## it is told whatever lies in it: with this it is never smaller than its box, and a row or a grid
## makes the cards beside it as tall. A last line that fell out below its card was the most
## visible fault the game ever had.
static func into_card(card: Button, box: Container, margin: float) -> void:
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	box.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(margin)
	)
	var least: Vector2 = card.custom_minimum_size
	var grow: Callable = func() -> void:
		var need: Vector2 = box.get_combined_minimum_size() + Vector2.ONE * 2.0 * margin
		card.custom_minimum_size = least.max(need)
	box.minimum_size_changed.connect(grow)
	grow.call()


## A text that wraps breaks a word in two when it is wider than the line: this one asks for the
## room of its longest word instead.
static func whole_words(text: Label) -> void:
	var words: String = text.atr(text.text)
	words = words.to_upper() if text.uppercase else words
	var font: Font = text.get_theme_font(&"font")
	var size: int = text.get_theme_font_size(&"font_size")
	var wide: float = 0.0
	for word: String in words.replace("\n", " ").split(" ", false):
		wide = maxf(wide, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x)
	text.custom_minimum_size.x = maxf(text.custom_minimum_size.x, ceilf(wide) + 1.0)


## Gives rows on several cards the height of the tallest one, so what comes under them begins on
## one line.
static func level(rows: Array[Container]) -> void:
	var even: Callable = func() -> void:
		var tall: float = 0.0
		for row: Container in rows:
			for child: Node in row.get_children():
				tall = maxf(tall, (child as Control).get_combined_minimum_size().y)
		for row: Container in rows:
			row.custom_minimum_size.y = tall
	# Of what is in them: a row that was told its height does not say that its words need less.
	for row: Container in rows:
		for child: Node in row.get_children():
			(child as Control).minimum_size_changed.connect(even)
	even.call()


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
