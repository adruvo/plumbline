class_name ShopCard
extends Button
## One part on the wall of the winch house. Three things are told apart before a word is read:
## a lit board with a gold price can be bought, a dark one with a bar that fills up waits for
## money, and a board with a tick is done. The board itself says which group the part is of.

const CARD: Vector2 = Vector2(252.0, 262.0)
const CARD_PHONE: Vector2 = Vector2(230.0, 254.0)
const ICON: float = 96.0
const ICON_PHONE: float = 80.0
## The bar of savings. Beside the large picture of a first shop it has no more room than this.
const BAR: Vector2 = Vector2(88.0, 10.0)
## Size of the name, and the smallest a long one may get.
const TITLE: int = 31
const TITLE_PHONE: int = 34
const TITLE_LEAST: int = 24
const WORDS_PHONE: float = 78.0
const HOVER: Color = Color(1.16, 1.14, 1.1)

var id: StringName = &""

var _icon: Emblem
var _title: Label
var _pips: GaugeBar
var _coin: HudIcon
var _cost: Label
var _change: Label
var _saved: GaugeBar
## The word why this one, on a plate over the edge of the board.
var _tag: PanelContainer
var _tag_text: Label


static func create(part: StringName) -> ShopCard:
	var card: ShopCard = ShopCard.new()
	card.id = part
	card.name = "Card_%s" % part
	card.theme_type_variation = &"CardButton"
	card._build()
	return card


## Words about a part on a phone: two lines, and room for both from the start, so no card moves
## when the words change.
static func two_lines(words: Label) -> void:
	words.add_theme_font_size_override("font_size", 28)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.max_lines_visible = 2
	words.custom_minimum_size.y = WORDS_PHONE
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _build() -> void:
	var phone: bool = PhonePage.active()
	custom_minimum_size = CARD_PHONE if phone else CARD
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	var middle: HBoxContainer = HBoxContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_theme_constant_override("separation", 12)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_icon = Emblem.create(Emblem.part(id), ICON_PHONE if phone else ICON)
	middle.add_child(_icon)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	_title = Parts.label(box, &"AccentLabel", UpgradeTable.name_key(id))
	_title.uppercase = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(middle)
	var facts: VBoxContainer = VBoxContainer.new()
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 5)
	middle.add_child(facts)
	var top: int = UpgradeTable.max_level(id)
	_pips = GaugeBar.create(ShelfBox.light_of(UpgradeTable.group(id)), top, 140.0)
	_pips.custom_minimum_size = Vector2(17.0 * float(top), 14.0)
	_pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	facts.add_child(_pips)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	# A phone has the height: the price stands on a line of its own there, in large figures.
	var shelf: BoxContainer = facts
	if phone:
		shelf = box
	shelf.add_child(row)
	_coin = HudIcon.create(HudIcon.Kind.COIN, 34.0 if phone else 30.0)
	row.add_child(_coin)
	_cost = Parts.label(row, &"GoldLabel", "")
	_cost.name = "Cost"
	_cost.add_theme_font_size_override("font_size", 44 if phone else 38)
	_saved = GaugeBar.create(Palette.gold(), 1, BAR.x)
	_saved.custom_minimum_size = BAR
	_saved.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	facts.add_child(_saved)
	_change = Parts.label(box, &"", "")
	_change.name = "Change"
	_change.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_change.add_theme_font_size_override("font_size", 30 if phone else 27)
	_change.clip_text = true
	_change.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_build_tag()


func _build_tag() -> void:
	_tag = PanelContainer.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.visible = false
	add_child(_tag)
	_tag_text = Parts.label(_tag, &"AccentLabel", "")
	_tag_text.uppercase = true
	_tag_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_text.add_theme_font_size_override("font_size", 29 if PhonePage.active() else 25)


## A long name is set smaller, in Slovak three of the ten are, and never cut.
func _fit_title() -> void:
	var words: String = tr(UpgradeTable.name_key(id)).to_upper()
	var font: Font = _title.get_theme_font(&"font")
	var tall: int = TITLE_PHONE if PhonePage.active() else TITLE
	var room: float = custom_minimum_size.x - 34.0
	while tall > TITLE_LEAST:
		if font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x <= room:
			break
		tall -= 1
	_title.add_theme_font_size_override("font_size", tall)


## change: what the next level brings, as words. advice: the one part worth having most.
func fill(profile: Profile, change: String, advice: ShopAdvice) -> void:
	var maxed: bool = profile.is_maxed(id)
	var pays: bool = profile.can_buy(id)
	var price: int = profile.next_cost(id)
	_pips.value = float(profile.level(id)) / float(maxi(UpgradeTable.max_level(id), 1))
	_fit_title()
	_change.text = change
	_coin.visible = not maxed
	_saved.visible = not maxed and not pays
	_saved.value = clampf(float(profile.money) / float(maxi(price, 1)), 0.0, 1.0)
	_saved.color = Palette.gold().darkened(0.25)
	_cost.auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_INHERIT if maxed else Node.AUTO_TRANSLATE_MODE_DISABLED
	)
	_cost.text = "SHOP_MAX" if maxed else str(price)
	_dress(pays, maxed)
	_tag.visible = advice.id == id
	# The numbers are in the big pictures below, he stands on this one.
	_change.self_modulate.a = 0.0 if _tag.visible else 1.0
	if _tag.visible:
		_tag_text.text = advice.tag_key()
		var kind: MaterialBox.Kind = (
			MaterialBox.Kind.ENAMEL if advice.buy else MaterialBox.Kind.BRASS
		)
		_tag.add_theme_stylebox_override("panel", MaterialBox.create(kind, 14.0, 5.0))
		var ink: Color = Palette.ACCENT_TEXT if advice.buy else Palette.gold()
		_tag_text.add_theme_color_override("font_color", ink)
		_place_tag()


func _dress(pays: bool, maxed: bool) -> void:
	var of: int = UpgradeTable.group(id)
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var tone: Color = Color.WHITE if state == &"normal" else HOVER
		add_theme_stylebox_override(state, ShelfBox.create(of, pays, tone))
	var ink: Color = Palette.TEXT if pays else Palette.TEXT_DIM
	_title.add_theme_color_override("font_color", ink)
	_change.add_theme_color_override("font_color", ink)
	var price: Color = Palette.gold() if pays else Palette.TEXT_DIM
	_cost.add_theme_color_override("font_color", ShelfBox.light_of(of) if maxed else price)
	_coin.modulate.a = 1.0 if pays else 0.45
	_icon.modulate = Color.WHITE if pays or maxed else Color(0.62, 0.6, 0.62)


## Along the foot of the board, over the words of the change.
func _place_tag() -> void:
	_tag.anchor_left = 0.0
	_tag.anchor_right = 1.0
	_tag.anchor_top = 1.0
	_tag.anchor_bottom = 1.0
	_tag.offset_left = 4.0
	_tag.offset_right = -4.0
	_tag.offset_top = -46.0
	_tag.offset_bottom = -2.0
