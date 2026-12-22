class_name ChartSignature
extends VBoxContainer
## What a mine is made of, as six bars in the same order on every chart: open rock, hard
## plates, water, heat, magnets and living rock. Counted in the real mine, so three charts
## can be compared without reading.

enum Part { OPEN, PLATES, WATER, HEAT, MAGNETS, LIVING }

const ICONS: Array[HudIcon.Kind] = [
	HudIcon.Kind.CAVERN,
	HudIcon.Kind.PLATE,
	HudIcon.Kind.WATER,
	HudIcon.Kind.HEAT,
	HudIcon.Kind.MAGNET,
	HudIcon.Kind.LIVING
]
const COLORS: Array[Color] = [
	Color("f4e9d8"),
	Color("b3a391"),
	Color("3f9fd0"),
	Color("ff7a1e"),
	Color("a99aff"),
	Color("e0688a")
]
## Tiles of each part that make an empty and a full bar.
const RANGE: Array[Vector2] = [
	Vector2(640.0, 1380.0),
	Vector2(140.0, 520.0),
	Vector2(0.0, 600.0),
	Vector2(150.0, 300.0),
	Vector2(90.0, 265.0),
	Vector2(0.0, 190.0)
]
const PIPS: int = 8
const ICON_SIZE: float = 30.0
## From here on a part is what the mine is known for, the others step back.
const LOUD: float = 0.7
const QUIET: Color = Color(1.0, 1.0, 1.0, 0.5)

## Room between two bars.
var gap: int = 4

var _bars: Array[GaugeBar] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", gap)
	for part: int in Part.size():
		var row: HBoxContainer = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		row.modulate = QUIET
		add_child(row)
		row.add_child(HudIcon.create(ICONS[part], ICON_SIZE))
		var bar: GaugeBar = GaugeBar.create(COLORS[part], PIPS, 0.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.value = 0.0
		row.add_child(bar)
		_bars.append(bar)


func show_shares(shares: PackedFloat32Array) -> void:
	for part: int in _bars.size():
		_bars[part].value = shares[part]
		var row: Control = _bars[part].get_parent()
		row.modulate = Color.WHITE if shares[part] >= LOUD else QUIET


## 0 nothing .. 1 full of it, for every part. Runs on any thread: only reads the world.
static func measure(world: MineWorld) -> PackedFloat32Array:
	var found: PackedInt32Array = PackedInt32Array()
	found.resize(Part.size())
	for y: int in range(4, MineWorld.HEART_ROW):
		for x: int in range(1, MineWorld.WIDTH - 1):
			var kind: int = world.tile(x, y)
			if kind == Tiles.EMPTY:
				found[Part.OPEN] += 1
			elif kind == Tiles.BEDROCK:
				found[Part.PLATES] += 1
			elif kind == Tiles.MAGNET or kind == Tiles.SPARK:
				found[Part.MAGNETS] += 1
			elif Tiles.is_hot(kind):
				found[Part.HEAT] += 1
	found[Part.WATER] = world.water.size()
	found[Part.OPEN] -= world.water.size()
	var from: int = MineWorld.LIVING_ROW
	if world.nature == NatureTable.LIVING:
		from = MineWorld.LAYER2_ROW
	found[Part.LIVING] = MineWorld.HEART_ROW - from
	var shares: PackedFloat32Array = PackedFloat32Array()
	for part: int in Part.size():
		shares.append(
			clampf(inverse_lerp(RANGE[part].x, RANGE[part].y, float(found[part])), 0.0, 1.0)
		)
	return shares
