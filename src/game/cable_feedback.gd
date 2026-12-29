class_name CableFeedback
extends RefCounted
## What the player sees and hears of the two tools that use the cable, the runner and the tuning
## hammer, and of the small finds for the shelf at home. Beside MineFeedback, which hands it
## every event first.

const TONE: Color = Color("9fe4ff")
## Tiles of cable over which the tone gets lower.
const LOW: float = 90.0
const REFUSED_TICKS: int = 30

var _refused_at: int = -100


## True when the event was one of these.
func handle(event: Vector4i, to: MineFeedback) -> bool:
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * MineFeedback.CELL
	match event.x:
		MineSim.Ev.RUNNER:
			_on_runner(event.w, center, to)
			return true
		MineSim.Ev.FORK:
			_on_fork(event.w, center, to)
			return true
		MineSim.Ev.POCKET:
			_on_pocket(event.w, center, to)
			return true
		MineSim.Ev.SOLD:
			# The bag came up without him: he is told, the show at the winch stays away.
			if Vector2i(event.y, event.z) == to.sim.cell or to.sim.at_base():
				return false
			to.say_amount("+%d" % event.w)
			return true
		MineSim.Ev.ITEM:
			if event.w == RoomTable.Item.CURIO:
				_on_curio(Vector2i(event.y, event.z), center, to)
				return true
			if event.w == RoomTable.Item.PACK:
				_on_pack(center, to)
				return true
			if event.w == RoomTable.Item.RUNNER:
				to.voice.tip("TIP_RUNNER", MinerHands.SEND)
			elif event.w == RoomTable.Item.FORK:
				to.voice.tip("TIP_FORK", MinerHands.STRIKE)
		MineSim.Ev.ROOM:
			if event.w == RoomTable.BUNKER and to.sim.gear.runner > 0:
				to.voice.tip("TIP_BUNKER", MinerHands.SEND)
	return false


## Something in a bed of the Living Rock answered the drill.
func _on_pocket(kind: int, center: Vector2, to: MineFeedback) -> void:
	var tone: Color = Color("a8f0cc")
	var sound: StringName = &"pocket_air"
	var words: String = "GAME_POCKET_AIR"
	match kind:
		Tiles.KNOT:
			tone = Color("b8c4ff")
			sound = &"pocket_light"
			words = "GAME_POCKET_LIGHT"
		Tiles.RESIN:
			tone = Color("ffc04a")
			sound = &"pocket_resin"
			words = "GAME_POCKET_RESIN"
			to.voice.tip("TIP_POCKET_RESIN")
	Audio.play_sfx(sound)
	to.view.fx.burst(center, tone, 18, 80.0, -0.1, 0.8)
	to.say(center, words, tone)


func _on_pack(center: Vector2, to: MineFeedback) -> void:
	Audio.play_sfx(&"curio")
	to.view.actors.cheer(0.9)
	to.view.moments.wave(center, Palette.gold(), 1.0, 1.4)
	var worth: int = to.sim.tally.get(EndlessRules.PACK, 0)
	var about: String = tr("GAME_PACK_TEXT").format({"count": worth})
	to.voice.banner(tr("GAME_PACK"), about, Palette.gold())


func _on_runner(sign_of: int, center: Vector2, to: MineFeedback) -> void:
	match sign_of:
		MineRunner.Sign.SENT:
			Audio.play_sfx(&"runner_send")
			to.view.actors.pluck(0.7)
			to.view.fx.burst(center, Palette.gold(), 8, 60.0, 0.2, 0.4)
			to.voice.tip("TIP_RUNNER_SENT")
		MineRunner.Sign.BEND:
			Audio.play_sfx_pitched(&"runner_roll", randf_range(0.92, 1.1), -10.0)
		MineRunner.Sign.HOME:
			Audio.play_sfx_pitched(&"runner_home", 1.0, 0.0 if to.sim.at_base() else -5.0)
		MineRunner.Sign.LOST:
			Audio.play_sfx(&"runner_lost")
			to.view.fx.burst(center, Palette.gold(), 20, 90.0, 1.0, 0.8)
			to.say(center, "GAME_RUNNER_LOST", Palette.gold())
		MineRunner.Sign.REFUSED:
			_refuse(MineRunner.refusal(to.sim), center, to)


func _on_fork(sign_of: int, center: Vector2, to: MineFeedback) -> void:
	match sign_of:
		MineFork.Sign.STRUCK:
			var deep: float = clampf(to.sim.rope.length() / LOW, 0.0, 1.0)
			Audio.play_sfx_pitched(&"strike", lerpf(1.35, 0.7, deep))
			to.view.actors.pluck(1.0)
			to.view.actors.knock()
			to.view.fx.burst(center - Vector2(0.0, 8.0), TONE, 10, 70.0, 0.0, 0.5)
		MineFork.Sign.ANSWER:
			to.view.fx.pop(center, TONE, true)
			Audio.play_sfx_pitched(&"ore", randf_range(1.35, 1.6), -14.0)
			to.voice.tip("TIP_FORK_ORE")
		MineFork.Sign.OPENED:
			Audio.play_sfx(&"skin_open")
			to.view.fx.burst(center, LivingTiles.FLESH, 22, 90.0, 0.3, 0.8)
			to.say(center, "GAME_SKIN_OPEN", TONE)
			to.voice.tip("TIP_SKIN_OPEN")
		MineFork.Sign.CLOSED:
			to.near_sound(&"skin_shut", center, 1.0, -8.0)
		MineFork.Sign.REFUSED:
			_refuse(MineFork.refusal(to.sim), center, to)


## Says why a tool does not do its work now. On top of a winch nobody needs it.
func _refuse(key: String, center: Vector2, to: MineFeedback) -> void:
	if key.is_empty() or to.sim.at_base() or to.sim.ticks - _refused_at < REFUSED_TICKS:
		return
	_refused_at = to.sim.ticks
	Audio.play_ui(&"ui_error")
	to.reply(center, key, Palette.TEXT_DIM)


func _on_curio(cell: Vector2i, center: Vector2, to: MineFeedback) -> void:
	var curio: int = MineItems.curio_at(to.sim, cell)
	if curio < 0:
		return
	Audio.play_sfx(&"curio")
	to.view.fx.burst(center, Palette.lamp(), 14, 60.0, -0.1, 0.8)
	var is_new: bool = not to.hud.profile.curios.has(curio)
	var here: int = to.sim.tally.get(CurioTable.TALLY + CurioTable.IDS[curio], 0)
	var words: String = tr(CurioTable.name_key(curio))
	if is_new and here == 1:
		words = Phrase.named(tr("GAME_CURIO_NEW"), words)
	to.say(center, CurioTable.name_key(curio), Palette.lamp(), words)
	to.voice.tip("TIP_CURIO")
