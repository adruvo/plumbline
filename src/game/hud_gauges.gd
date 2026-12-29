class_name HudGauges
extends HBoxContainer
## The instruments at the top left: the depth on its counter, then a brass dial for the air,
## the cable, the bag, and further down for the heat and the strands of a worn cable. They
## stand in one row above the band the miner moves in, so he never has to make room for them.

const AIR_COLOR: Color = Color("4db4ea")
const BAG_COLOR: Color = Color("e8964c")
const LEGEND_STEP: float = 2.2
const LEGEND_KEYS: Array[String] = ["HELP_GAUGE_AIR", "HELP_GAUGE_CABLE", "HELP_GAUGE_BAG"]
## Room for the words under the instruments.
const WORDS: float = 28.0

var depth: DepthCounter
var record: Label
var shift: Label
var air: HudDial
var cable: HudDial
var bag: HudDial
var heat: HudDial
var fray: HudDial
## The note under the instrument it is about, on the first dive.
var legend: PanelContainer

var _legend_text: Label
var _legend_pin: ColorRect
var _legend_left: float = 0.0
var _legend_step: int = -1
var _cache: Dictionary[StringName, String] = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 14)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", -4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	depth = DepthCounter.new()
	column.add_child(depth)
	record = Parts.label(column, &"DialWord", "")
	shift = Parts.label(column, &"DialWord", "")
	for line: Label in [record, shift]:
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	shift.add_theme_color_override("font_color", Palette.lamp())
	shift.visible = false
	air = _dial(HudDial.Face.AIR, AIR_COLOR, "GAUGE_AIR")
	cable = _dial(HudDial.Face.DRUM, MineActors.ROPE_SLACK, "GAUGE_CABLE")
	bag = _dial(HudDial.Face.BAG, BAG_COLOR, "GAUGE_BAG")
	heat = _dial(HudDial.Face.FIRE, Color.WHITE, "GAUGE_HEAT")
	fray = _dial(HudDial.Face.STRANDS, MineActors.cable_color(CableTable.HEMP), "GAUGE_FRAY")
	_build_legend()


func _dial(face: HudDial.Face, tint: Color, caption: String) -> HudDial:
	var dial: HudDial = HudDial.create(face, tint, caption)
	add_child(dial)
	return dial


## The note stands outside of the row: it may not push the instruments about.
func _build_legend() -> void:
	var free: Control = Control.new()
	free.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(free)
	legend = PanelContainer.new()
	legend.name = "GaugeHelp"
	legend.theme_type_variation = &"HudPanel"
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Flat enough to end above the band the miner moves in, or the camera would dodge it.
	legend.add_theme_stylebox_override(
		"panel", MaterialBox.create(MaterialBox.Kind.BRASS, 20.0, 6.0)
	)
	legend.visible = false
	free.add_child(legend)
	_legend_text = Parts.label(legend, &"TipLabel", "")
	_legend_text.add_theme_font_size_override("font_size", 22 if Mobile.is_phone() else 26)
	_legend_pin = ColorRect.new()
	_legend_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend_pin.color = Color("d8a648")
	_legend_pin.size = Vector2(6.0, 16.0)
	_legend_pin.visible = false
	free.add_child(_legend_pin)


## Reads everything off the sim. words: name every instrument, for whoever is new here.
func refresh(sim: MineSim, best: int, mode: String, words: bool) -> void:
	depth.depth = sim.depth()
	_show(record, &"record", tr("GAME_RECORD").format({"depth": best}) if best > 0 else "")
	shift.visible = not mode.is_empty()
	_show(shift, &"shift", mode)
	_refresh_air(sim)
	_refresh_cable(sim)
	_refresh_bag(sim)
	heat.visible = sim.deepest_layer >= 3 or sim.heat > 0.01
	heat.value = sim.heat
	heat.alarm = sim.heat > MineCable.WARM
	_show(heat.number, &"heat", "%d%%" % roundi(sim.heat * 100.0))
	_refresh_strands(sim)
	air.word.visible = words
	cable.word.visible = words or cable.word.text != "GAUGE_CABLE"
	bag.word.visible = words
	heat.word.visible = words or heat.alarm
	fray.word.visible = true


## One after the other they light up and hop on their mounts.
func arrive() -> void:
	if Juice.reduced_motion:
		return
	var delay: float = 0.9
	for part: Control in [depth, air, cable, bag]:
		part.modulate.a = 0.0
		var tween: Tween = part.create_tween()
		tween.tween_interval(delay)
		tween.tween_property(part, "modulate:a", 1.0, 0.12)
		tween.tween_callback(Audio.play_sfx_pitched.bind(&"piton", 0.7 + delay * 0.3, -14.0))
		if part is HudDial:
			var dial: HudDial = part
			tween.tween_callback(dial.nudge.bind(1.6))
		delay += 0.22


func start_legend() -> bool:
	if _legend_left > 0.0:
		return false
	_legend_left = LEGEND_STEP * float(LEGEND_KEYS.size())
	_legend_step = -1
	legend.visible = true
	_advance_legend(0.0)
	return true


func is_explaining() -> bool:
	return _legend_left > 0.0


func _advance_legend(delta: float) -> void:
	_legend_left -= delta
	if _legend_left <= 0.0:
		# Hidden at once: a panel that is fading still keeps the camera away.
		legend.visible = false
		_legend_pin.visible = false
		return
	var all: float = LEGEND_STEP * float(LEGEND_KEYS.size())
	var step: int = clampi(int((all - _legend_left) / LEGEND_STEP), 0, LEGEND_KEYS.size() - 1)
	var dials: Array[HudDial] = [air, cable, bag]
	if step != _legend_step:
		_legend_step = step
		_legend_text.text = LEGEND_KEYS[step]
		dials[step].nudge(1.6)
		Juice.fade_in(legend, 0.15)
	# Every frame: the row is not laid out yet in the first one.
	legend.reset_size()
	var free: Control = legend.get_parent()
	if Mobile.is_phone():
		# Larger there: under the row it would reach into the band the miner moves in.
		legend.position = Vector2(10.0, 30.0)
		_legend_pin.visible = false
		return
	var from: Vector2 = dials[step].position - free.position
	from.x += HudDial.PLATE.x * 0.5
	from.y += dials[step].custom_minimum_size.y + WORDS
	legend.position = from + Vector2(-46.0, 8.0)
	_legend_pin.position = from + Vector2(-3.0, -2.0)
	_legend_pin.visible = true


## Call every frame with the time that passed. The legend waits while big words are up.
func advance(delta: float, waits: bool = false) -> void:
	if _legend_left <= 0.0:
		return
	if waits:
		legend.visible = false
		_legend_pin.visible = false
		_legend_step = -1
	else:
		legend.visible = true
		_advance_legend(delta)
	# The note hangs where the words are, any lower it would reach the miner: it takes their place.
	for dial: HudDial in [air, cable, bag, heat, fray]:
		dial.word.self_modulate.a = 0.0 if legend.visible else 1.0


func _show(label: Label, key: StringName, text: String) -> void:
	if _cache.get(key, "") == text and label.text == text:
		return
	_cache[key] = text
	label.text = text


func _refresh_air(sim: MineSim) -> void:
	var left: float = sim.air_fraction()
	air.value = left
	# The mark is the air the winch needs to bring him home from here.
	var home: float = MineAir.way_home(sim) * 60.0 / float(maxi(sim.gear.air_ticks, 1))
	air.mark = home
	air.alarm = (left < 0.3 or left < home * 1.15) and not sim.at_base()
	air.color = AIR_COLOR.lerp(Palette.negative(), clampf((0.35 - left) / 0.12, 0.0, 1.0))
	_show(air.number, &"air", "%d s" % ceili(sim.air / float(Loadout.TICKS_PER_SECOND)))


func _refresh_cable(sim: MineSim) -> void:
	cable.face = HudDial.Face.DRUM
	cable.word.text = "GAUGE_CABLE"
	if sim.carries_heart:
		# Not how much is left but how much it still bears.
		cable.face = HudDial.Face.STRAIN
		cable.word.text = "GAUGE_STRAIN"
		cable.value = sim.tension
		cable.mark = MineHeart.edge(sim)
		cable.alarm = sim.tension > cable.mark
		cable.color = Palette.gold().lerp(Palette.negative(), sim.tension)
		_show(cable.number, &"cable", "%d%%" % roundi(sim.tension * 100.0))
		return
	cable.mark = -1.0
	if sim.cable_cut:
		cable.value = 0.0
		cable.alarm = true
		_show(cable.number, &"cable", tr("GAME_CABLE_CUT"))
		return
	var strain: float = MineCable.strain(sim, sim.cable_used())
	if strain > 0.0:
		# A stretched spring line: a needle that climbs into the red.
		cable.face = HudDial.Face.STRAIN
		cable.word.text = "GAUGE_STRETCH"
		cable.value = strain
		cable.alarm = true
		cable.color = Palette.negative()
		var over: int = ceili(sim.cable_used() - MineCable.limit(sim))
		_show(cable.number, &"cable", "+%d m" % over)
		return
	var left: float = sim.cable_left() / MineCable.limit(sim)
	cable.value = left
	cable.turn = snappedf(sim.cable_used() * 0.5, 0.1)
	cable.alarm = left < 0.1 and not sim.at_base()
	cable.color = MineActors.cable_color(sim.cable).lerp(
		Palette.negative(), clampf((0.25 - left) / 0.15, 0.0, 1.0)
	)
	_show(cable.number, &"cable", "%d m" % floori(sim.cable_left()))


func _refresh_bag(sim: MineSim) -> void:
	var load_share: float = float(sim.cargo_count()) / float(maxi(sim.gear.bag_size, 1))
	bag.value = load_share
	bag.color = BAG_COLOR if load_share < 1.0 else Palette.gold()
	_show(bag.number, &"bag", "%d/%d" % [sim.cargo_count(), sim.gear.bag_size])


func _refresh_strands(sim: MineSim) -> void:
	fray.visible = sim.gear.fray > 0.0 or sim.gear.brittle > 0
	fray.color = MineActors.cable_color(sim.cable)
	if sim.gear.brittle > 0:
		# A brittle cable: how many bends hang on it, and how near it is to cracking.
		var most: int = sim.gear.brittle
		var bends: int = 0 if sim.cable_cut else sim.rope.corner_count()
		var over: bool = bends > most
		fray.word.text = "GAUGE_BENDS"
		fray.value = sim.strand.stress if over else float(bends) / float(most) * 0.8
		fray.alarm = over or sim.strand.stress > MineStrand.CRACK_WARN
		_show(fray.number, &"fray", "%d/%d" % [bends, most])
		return
	fray.word.text = "GAUGE_FRAY"
	fray.value = sim.fray
	fray.alarm = sim.fray > MineCable.FRAY_WARN
	_show(fray.number, &"fray", "%d%%" % roundi(sim.fray * 100.0))
