class_name DemoOutlook
extends HBoxContainer
## The seven hearts side by side on the last page of the demo: the one he brought up in full light,
## the six of the full game waiting behind it.

const PICTURE: float = 84.0
const WAITING: Color = Color(0.62, 0.6, 0.7)


func _init() -> void:
	name = "DemoOutlook"
	add_theme_constant_override("separation", 6)
	for heart: int in HeartTable.COUNT:
		_add_heart(heart)


func _add_heart(heart: int) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	add_child(box)
	var won: bool = heart == NatureTable.PLAIN
	var picture: TextureRect = TextureRect.new()
	picture.texture = GreatWinchArt.large_heart(heart)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = PICTURE
	picture.modulate = Color.WHITE if won else WAITING
	box.add_child(picture)
	var title: Label = Parts.label(box, &"DimLabel", HeartTable.name_key(heart))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 100.0
	title.add_theme_font_size_override("font_size", 22)
	var tone: Color = HeartTable.COLORS[heart].lightened(0.25)
	title.add_theme_color_override("font_color", tone if won else tone.darkened(0.2))


## What the full game has on top of the demo, counted from the tables so it is never wrong.
static func promise() -> String:
	var more: Dictionary = {
		"hearts": HeartTable.COUNT - 1,
		"cables": CableTable.COUNT - DemoRules.DEMO_CABLES,
		"contracts": ContractTable.count() - DemoRules.DEMO_CONTRACTS
	}
	return TranslationServer.translate("DEMO_TEXT").format(more)
