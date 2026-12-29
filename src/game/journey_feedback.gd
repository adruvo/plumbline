class_name JourneyFeedback
extends RefCounted
## What is seen and heard of the places of a journey. Static functions, called by DeepFeedback.

const STONE: Color = Color("9c9cbc")
const OCHRE: Color = Color("d8a864")
const BRASS: Color = Color("ffd070")
## Pitch of the gongs, the high pair first.
const TONES: PackedFloat32Array = [1.5, 1.2, 1.0]
## What a heart says that does not go on, where it is not that it holds on to the rock.
const SNAGS: Dictionary[int, String] = {
	NatureTable.BURNING: "JOURNEY_SNAG_BURNING",
	NatureTable.LIVING: "JOURNEY_SNAG_LIVING",
}


static func handle(at: Vector2i, value: int, to: MineFeedback) -> void:
	var center: Vector2 = (Vector2(at) + Vector2(0.5, 0.5)) * MineFeedback.CELL
	var sign: int = value % Journey.STEP
	var number: int = value / Journey.STEP
	if sign == Journey.Sign.SNAG:
		Audio.play_sfx_pitched(&"clang", 0.7 if number == 1 else 1.4, -4.0)
		var asks: String = SNAGS.get(to.sim.journey.kind(), "JOURNEY_SNAG")
		to.say(center, asks if number == 1 else "JOURNEY_SNAG_FREE", BRASS)
		return
	if sign == Journey.Sign.STILL_OPEN:
		Audio.play_sfx(&"order")
		to.say(center, "JOURNEY_STILL_OPEN", BRASS)
		to.voice.tip("TIP_JOURNEY_STILL_OPEN")
		return
	if sign == Journey.Sign.SECOND:
		JourneySecondFeedback.handle(number, center, to)
		return
	if PlaceRule.FAILS.has(sign):
		to.place.failed(to)
	match to.sim.journey.kind():
		NatureTable.HOLLOW:
			_swing(sign, number, center, to)
		NatureTable.FAULTED:
			_scales(sign, number, center, to)
		NatureTable.BURNING, NatureTable.LIVING:
			JourneyFeedbackLate.handle(sign, number, center, to)
		_:
			JourneyFeedbackDeep.handle(sign, number, center, to)


static func _swing(sign: int, number: int, center: Vector2, to: MineFeedback) -> void:
	var way: JourneySwing = to.sim.journey
	var cell: Vector2i = Vector2i(center / MineFeedback.CELL)
	var out: Vector2 = Vector2(signf(to.miner_center().x - center.x), -0.3)
	match sign:
		Journey.Sign.BOUNCE:
			Audio.play_sfx_pitched(&"rock_land", 1.5, -12.0)
			to.view.debris.dust(center, 3, STONE, out * 12.0, 8.0)
		Journey.Sign.CRACK:
			Audio.play_sfx(&"wall_crack", 0.08)
			to.view.debris.dust(center, 12, STONE, out * 18.0, 14.0)
			to.view.debris.shatter(center, Tiles.SHALE, 5, out, 0.7, 60.0)
		Journey.Sign.SMASH:
			Audio.play_sfx(&"wall_smash", 0.05)
			to.view.debris.dust(center, 26, STONE, -out * 20.0, 22.0)
			to.view.debris.shatter(center, Tiles.SHALE, 22, -out, 0.8, 110.0)
			to.view.moments.wave(center, STONE, 0.9, 1.2)
		Journey.Sign.PLATE:
			Audio.play_sfx_pitched(&"clang", 1.3, -8.0)
			to.view.debris.sparks(center, 5, out, BRASS)
			to.say(center, "JOURNEY_PLATE", STONE)
		Journey.Sign.BOB:
			Audio.play_sfx_pitched(&"clang", 0.7, -14.0 + 0.7 * float(number))
			to.view.debris.sparks(center, 2 + number / 2, -out, STONE)
		Journey.Sign.GONG when way.place_at(cell) == JourneyBells.PLACE:
			var high: bool = JourneyBells.half_of(cell.y - way.places[JourneyBells.PLACE].y) == 0
			Audio.play_sfx_pitched(&"gong", 1.6 if high else 1.3, -2.0)
			to.view.moments.wave(center, BRASS, 0.8, 1.2)
			to.view.debris.sparks(center, 8, out, BRASS)
		Journey.Sign.GONG, Journey.Sign.PAIR:
			var pair: int = way.pair - (1 if sign == Journey.Sign.PAIR else 0)
			_ring(mini(pair, JourneySwing.PAIRS - 1), center, to)
			if sign == Journey.Sign.PAIR:
				to.light_up(BRASS, 0.25)
				to.view.moments.wave(center, BRASS, 1.3, 1.6)
				to.say(center, "JOURNEY_NEXT_PAIR", BRASS)
		Journey.Sign.OPENS:
			if way.is_hall(number):
				_ring(JourneySwing.PAIRS - 1, center, to)
				announce("JOURNEY_CLOCK_OPEN", "JOURNEY_CLOCK_OPEN_SUB", to)
			else:
				opened(number, center, to)
		Journey.Sign.KNOCK:
			to.hurt(center, BRASS)
			_ring(JourneySwing.PAIRS - 1, center, to)
			to.say(center, "JOURNEY_KNOCKED", Palette.negative())


static func _ring(pair: int, center: Vector2, to: MineFeedback) -> void:
	var side: int = signi(int(center.x / MineFeedback.CELL) - Journey.SHAFT)
	to.view.journey.things.ring(pair, side)
	Audio.play_sfx_pitched(&"gong", TONES[clampi(pair, 0, TONES.size() - 1)], -2.0)
	to.view.debris.sparks(center, 8, Vector2(float(-side), -0.4), BRASS)


static func _scales(sign: int, number: int, center: Vector2, to: MineFeedback) -> void:
	match sign:
		Journey.Sign.PIECE, Journey.Sign.LEAK:
			var pitch: float = 0.7 + 0.9 / (1.0 + 0.2 * float(number))
			Audio.play_sfx_pitched(&"pan", pitch, -5.0 if sign == Journey.Sign.PIECE else -12.0)
			to.view.debris.dust(center + Vector2(0.0, 7.0), 2, OCHRE, Vector2.DOWN * 10.0, 6.0)
		Journey.Sign.LIFTS:
			Audio.play_sfx_pitched(&"rock_land", 1.7, -8.0)
			to.view.debris.dust(center + Vector2(0.0, 7.0), 4, OCHRE, Vector2.UP * 10.0, 6.0)
		Journey.Sign.LEVEL:
			Audio.play_sfx(&"level")
			to.say(center, "JOURNEY_LEVEL", Palette.gold())
		Journey.Sign.HALF:
			Audio.play_sfx(&"clang")
			Audio.play_sfx_pitched(&"level", 0.75, -3.0)
			to.view.moments.wave(center, OCHRE, 1.0, 1.4)
			to.view.journey.things.jolt()
			to.say(center, "JOURNEY_HALF" if number < 2 else "JOURNEY_BOTH", Palette.gold())
		Journey.Sign.OPENS:
			if not to.sim.journey.is_hall(number):
				Audio.play_sfx(&"split")
				opened(number, center, to)
		Journey.Sign.RIDE:
			Audio.play_sfx(&"beam")
			to.light_up(OCHRE, 0.3)
			to.view.debris.dust(center, 24, OCHRE, Vector2.UP * 14.0, 60.0)
		Journey.Sign.RUBBLE:
			if number == 0:
				Audio.play_sfx_pitched(&"wobble", 1.4, -6.0)
				to.view.debris.dust(center, 5, OCHRE, Vector2.DOWN * 30.0, 8.0)
				return
			Audio.play_sfx(&"rock_land", 0.1)
			to.view.debris.dust(center, 10, OCHRE, Vector2.UP * 16.0, 14.0)
			to.view.journey.things.jolt()


static func opened(number: int, center: Vector2, to: MineFeedback) -> void:
	Audio.play_sfx(&"order")
	to.view.actors.cheer(0.9)
	to.view.moments.wave(center, BRASS, 1.1, 1.6)
	var words: String = "JOURNEY_OPEN_%s" % NatureTable.IDS[to.sim.journey.kind()].to_upper()
	to.say(center, words, Palette.gold())
	if number == 0:
		to.voice.tip("TIP_JOURNEY_%s" % NatureTable.IDS[to.sim.journey.kind()].to_upper())


static func announce(title: String, sub: String, to: MineFeedback) -> void:
	Audio.play_sfx(&"station")
	to.light_up(BRASS, 0.4)
	var root: Node = to.tree.root
	to.voice.banner(root.tr(title), root.tr(sub), BRASS, MineVoice.Rank.RULE)
