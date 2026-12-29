class_name GameMood
extends Control
## The feeling around the descent: the edge of the screen (danger, gas, heat, flashes),
## the winch motor, the low air beeps and the sound of the layer the miner is in.

const VIGNETTE_CODE: String = """
shader_type canvas_item;
uniform float danger = 0.0;
uniform float gas = 0.0;
uniform float heat = 0.0;
uniform float wet = 0.0;
uniform vec3 flash_color = vec3(1.0);
uniform float flash = 0.0;
uniform float lamp_out = 0.0;
uniform float gloom = 0.0;

void fragment() {
	vec2 offset = UV - vec2(0.5);
	float edge = smoothstep(0.35, 0.85, length(offset * vec2(1.0, 0.8)) * 1.5);
	float rim = edge * smoothstep(0.1, 0.9, abs(offset.x) * 2.0);
	vec3 color = mix(vec3(0.0), vec3(0.42, 0.03, 0.03), danger * smoothstep(0.75, 1.0, edge));
	color = mix(color, vec3(0.45, 0.6, 0.1), gas * 0.6);
	color = mix(color, vec3(0.05, 0.35, 0.6), wet * 0.5);
	color = mix(color, vec3(1.0, 0.38, 0.05), heat * 0.7);
	float alpha = edge * (0.28 + 0.25 * danger + 0.3 * gas + 0.12 * wet) + rim * 0.35 * heat;
	color = mix(color, flash_color, flash);
	// A blow colors the edge of the picture. The mine in the middle stays as it is.
	alpha = max(alpha, flash * 0.45 * edge);
	// The lamp goes out: darkness closes in on the miner in the middle of the screen.
	float reach = mix(1.25, 0.06, lamp_out);
	float dark = smoothstep(reach, reach + 0.3, length(offset * vec2(1.78, 1.0)) * 1.4);
	color = mix(color, vec3(0.02, 0.0, 0.0), dark);
	// Air runs out: the dark comes in from all sides long before the lamp dies.
	float near_black = gloom * smoothstep(0.20, 0.62, length(offset * vec2(1.35, 1.0)));
	color *= 1.0 - 0.6 * near_black * (1.0 - flash);
	COLOR = vec4(color, max(max(alpha, near_black * 0.88), dark * 0.93 * lamp_out));
}
"""
const LOOPS: Array[StringName] = MineSounds.AMBIENT
const SILENT_DB: float = -60.0
## The blackout closes in a little faster than the end card comes (DescentEnd.WAIT).
const LAMP_OUT_SECONDS: float = 1.9

static var _shader: Shader

var sim: MineSim
var feedback: MineFeedback
var voice: MineVoice

var _material: ShaderMaterial
var _reel_player: AudioStreamPlayer
var _grind_player: AudioStreamPlayer
var _loops: Array[AudioStreamPlayer] = []
var _feet: MinerFeet = MinerFeet.new()
## Something new is rising in the yard.
var _is_building: bool = false
var _beep: float = 0.0
var _danger: float = 0.0
var _heat: float = 0.0
var _wet: float = 0.0
## 0 while the lamp burns, 1 when a blackout has closed in.
var _lamp_out: float = 0.0
var _keeper: KeeperSays
var _music: MineMusic = MineMusic.new()


func _ready() -> void:
	name = "Mood"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette: ColorRect = ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Parsed once per launch, not with every new mine.
	if _shader == null:
		_shader = Shader.new()
		_shader.code = VIGNETTE_CODE
	_material = ShaderMaterial.new()
	_material.shader = _shader
	vignette.material = _material
	add_child(vignette)
	_keeper = KeeperSays.new()
	_keeper.may_speak = func() -> bool: return voice.is_free()
	_keeper.began.connect(func(words: String, seconds: float) -> void: voice.hear(words, seconds))
	add_child(_keeper)
	_reel_player = _player(&"reel", Settings.BUS_SFX, -9.0)
	_grind_player = _player(&"grind", Settings.BUS_SFX, SILENT_DB)
	for loop: StringName in LOOPS:
		var player: AudioStreamPlayer = _player(loop, Settings.BUS_SFX, SILENT_DB)
		player.play()
		_loops.append(player)


## Stops the winch at once, for menus.
func hush() -> void:
	_reel_player.stop()
	_grind_player.stop()


## The old man says something: the other voices wait.
func keeper_talks() -> bool:
	return _keeper.is_talking()


## The bubble of the old man, no word may lie under it.
func keeper_area() -> Array[Rect2]:
	var area: Array[Rect2] = []
	if _keeper.visible:
		area.append(_keeper.get_global_rect())
	return area


func update(delta: float, playing: bool) -> void:
	_update_winch(playing)
	_update_loops(delta)
	if playing:
		_feet.sim = sim
		_feet.listen()
	_update_yard()
	_keeper.refresh(delta, feedback.view, feedback.hud, not playing)
	if sim.state == MineSim.State.PLAYING:
		_music.listen(delta, sim, feedback.view.heart_room.is_near(), playing)
	else:
		_music.end(delta, sim.state == MineSim.State.WON)
	if feedback.view.heart_room.take_first_look():
		feedback.see_the_heart()
	var air: float = sim.air_fraction()
	var below: bool = not sim.at_base()
	var danger: float = clampf((0.3 - air) / 0.3, 0.0, 1.0) if below else 0.0
	if sim.state == MineSim.State.LOST:
		danger = 1.0
	_danger = move_toward(_danger, danger, delta * 1.5)
	if playing and sim.carries_heart and HunterPack.holds(sim):
		if sim.gear.fork > 0.0:
			voice.warn("TIP_HEART_HELD", MinerHands.STRIKE)
		else:
			voice.warn("TIP_HEART_HELD_PULL", &"action_primary")
	if danger > 0.0 and playing:
		voice.tip("TIP_AIR")
		_beep -= delta
		if _beep <= 0.0:
			_beep = lerpf(1.1, 0.35, danger)
			Audio.play_sfx_pitched(&"low_air", 1.0 + danger * 0.3, -6.0)
			if danger > 0.4:
				# His own heart, louder than the beeper at the end.
				Audio.play_sfx_pitched(&"heartbeat", 1.15, lerpf(-14.0, 0.0, danger))
	_heat = move_toward(_heat, clampf((sim.heat - 0.35) / 0.65, 0.0, 1.0), delta)
	var lost: bool = sim.state == MineSim.State.LOST
	_lamp_out = move_toward(_lamp_out, 1.0 if lost else 0.0, delta / LAMP_OUT_SECONDS)
	_material.set_shader_parameter("lamp_out", _dark(_lamp_out))
	var moments: MineMoments = feedback.view.moments
	moments.dread = _danger if playing else 0.0
	moments.lost = lost
	# The instruments go dark before he does.
	feedback.hud.hush(lost and _lamp_out < 1.0)
	feedback.hud.modulate.a = 1.0 - smoothstep(0.1, 0.5, _lamp_out)
	_material.set_shader_parameter("danger", _danger)
	_material.set_shader_parameter("gloom", _danger)
	feedback.view.lamp_power = lamp_power(_danger)
	_material.set_shader_parameter("heat", _heat)
	_material.set_shader_parameter("gas", 1.0 if sim.in_gas() and below else 0.0)
	_wet = move_toward(_wet, 1.0 if sim.in_water() else 0.0, delta * 3.0)
	_material.set_shader_parameter("wet", _wet)
	feedback.flash = move_toward(feedback.flash, 0.0, delta * 2.2)
	_material.set_shader_parameter("flash", feedback.flash)
	var tint: Color = feedback.flash_color
	_material.set_shader_parameter("flash_color", Vector3(tint.r, tint.g, tint.b))


## How far the dark has closed in. It comes once, without a flicker.
static func _dark(share: float) -> float:
	return smoothstep(0.0, 0.85, share)


## How strong the headlamp burns with this much danger from the air. It only dims: a lamp that
## stuttered made the whole picture flicker.
static func lamp_power(danger: float) -> float:
	return 1.0 - 0.5 * danger


func _update_winch(playing: bool) -> void:
	var winching: bool = playing and sim.reeling and sim.move_left > 0
	if winching and not _reel_player.playing:
		_reel_player.play()
	elif not winching and _reel_player.playing:
		_reel_player.stop()
	if winching:
		var speed: float = 12.0 / float(maxi(sim.move_total, 2))
		_reel_player.pitch_scale = clampf(0.7 + speed * 0.5, 0.6, 1.8)
	_update_grind(winching)


## The bends that slow the winch grind while it pulls, louder for every one of them.
func _update_grind(winching: bool) -> void:
	var bends: int = 0 if sim.cable_cut else sim.rope.corner_count()
	var grinding: bool = winching and bends > 0
	if grinding and not _grind_player.playing:
		_grind_player.play()
	elif not grinding and _grind_player.playing:
		_grind_player.stop()
	if grinding:
		_grind_player.volume_db = grind_db(bends)
		var speed: float = 12.0 / float(maxi(sim.move_total, 2))
		_grind_player.pitch_scale = clampf(0.75 + speed * 0.35, 0.7, 1.4)


## How loud the bends grind: one is heard under the motor, five or more as loud as it.
static func grind_db(bends: int) -> float:
	return -19.0 + 2.5 * float(clampi(bends, 1, 5) - 1)


## What is new in the yard is hammered together where it can be seen.
func _update_yard() -> void:
	var growing: bool = feedback.view.surface.yard.is_growing()
	if growing and not _is_building:
		Audio.play_sfx_pitched(&"built", 1.0, -6.0)
	_is_building = growing


## Fades from the sound of one layer to the next.
func _update_loops(delta: float) -> void:
	var layer: int = clampi(MineWorld.layer_of(sim.cell.y), 1, LOOPS.size()) - 1
	var deep: float = clampf(float(sim.depth()) / 12.0, 0.0, 1.0)
	for loop: int in _loops.size():
		var wanted: float = lerpf(-36.0, -17.0, deep) if loop == layer else SILENT_DB
		var speed: float = 30.0 if loop == layer else 18.0
		_loops[loop].volume_db = move_toward(_loops[loop].volume_db, wanted, delta * speed)


func _player(sound: StringName, bus: StringName, volume_db: float) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = Audio.stream_of(sound)
	player.bus = bus
	player.volume_db = volume_db
	add_child(player)
	return player
